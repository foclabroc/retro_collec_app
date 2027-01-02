import 'dart:math' show Random, sin, pi, min;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'catalog.dart';
import 'retro_theme.dart';
import 'server.dart';

// ═══════════════════════════════════════════════════════════════════════════
// État du joueur (copie locale de ce que renvoie le serveur) + réglages communs
// ═══════════════════════════════════════════════════════════════════════════

/// Langue : réglage 'auto' (langue du téléphone), 'fr' ou 'en'.
bool rcFrench = true;
String rcLang = 'auto';
String t(String fr, String en) => rcFrench ? fr : en;

/// Clé d'un pseudo (comme rc__name_key côté serveur) : lettres et chiffres seulement, en minuscules.
/// Sert à la connexion, aux doublons et aux @mentions (« 🎮Foc labroc👾 » → « foclabroc »).
String nameKey(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// Incrémenté à chaque changement de langue : l'appli se reconstruit entièrement.
final rcLangChanged = ValueNotifier<int>(0);

void _applyLang() {
  final phoneFr = WidgetsBinding.instance.platformDispatcher.locale.languageCode.toLowerCase() == 'fr';
  rcFrench = rcLang == 'fr' || (rcLang == 'auto' && phoneFr);
}

Future<void> loadLang() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString('rc_lang') ?? 'auto';
    rcLang = const ['auto', 'fr', 'en'].contains(v) ? v : 'auto';
  } catch (_) {}
  _applyLang();
}

Future<void> setLang(String lang) async {
  rcLang = lang;
  _applyLang();
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('rc_lang', lang);
  } catch (_) {}
  rcLangChanged.value++;
}

// Raretés : 0 commune … 4 légendaire
const kRarityColor = [Color(0xFF888780), Color(0xFF639922), Color(0xFF378ADD), Color(0xFF9C8CFF), Color(0xFFEF9F27)];
const kRarityDark = [Color(0xFF444441), Color(0xFF173404), Color(0xFF042C53), Color(0xFF26215C), Color(0xFF412402)];
const kRarityLight = [Color(0xFFD3D1C7), Color(0xFFC0DD97), Color(0xFFB5D4F4), Color(0xFFCECBF6), Color(0xFFFAC775)];
String rarityName(int r) => [
      t('Commune', 'Common'),
      t('Peu commune', 'Uncommon'),
      t('Rare', 'Rare'),
      t('Épique', 'Epic'),
      t('Légendaire', 'Legendary'),
    ][r.clamp(0, 4)];

// Finitions : 0 normale, 1 brillante, 2 dorée, 3 full art (épiques et légendaires)
const kFinishes = 5; // normale, brillante, dorée, full art, Platine
/// Cartes Pokémon : « Basic » (rareté 3) et « Brillante » (rareté 4), jamais dorée
String finishNameFor(RcCard c, int f) => c.sys == 'pk' && f == 0 ? 'Basic' : finishName(f);

String finishName(int f) => [t('Normale', 'Normal'), t('Brillante', 'Holo'), t('Dorée', 'Gold'), t('Full art', 'Full art'), t('Platine', 'Platinum')][f.clamp(0, 4)];

/// Nombre total d'exemplaires (toutes finitions)
int qSum(List<int> q) => q.fold(0, (a, b) => a + b);

/// Le full art (finition 3) compte comme une carte à part : normale, brillante et dorée sont des versions
/// d'une même carte, mais une normale + une full art ne font pas un doublon.
/// Vrai si un exemplaire de finition [f] a un autre exemplaire dans son groupe (normal/brillant/doré, ou full art).
bool qDupeOf(List<int> q, int f) => q.length < 4 ? qSum(q) > 1 : (f >= 3 ? (f < q.length ? q[f] : 0) > 1 : q[0] + q[1] + q[2] > 1);

/// Au moins un doublon (dans un groupe ou l'autre)
bool qDupe(List<int> q) => qDupeOf(q, 0) || qDupeOf(q, 3) || qDupeOf(q, 4);

/// Exemplaires normaux / brillants / dorés (ceux qui comptent dans les consoles ; le full art a son propre onglet)
int qBase(List<int> q) => q.length < 4 ? qSum(q) : q[0] + q[1] + q[2];

/// Exemplaires du groupe de la finition [f] (full art à part)
int qGroup(List<int> q, int f) => q.length < 4 ? qSum(q) : (f >= 3 ? (f < q.length ? q[f] : 0) : q[0] + q[1] + q[2]);

/// Meilleure finition possédée (full art > dorée > brillante > normale) ;
/// [full] faux : sans le full art (grilles des consoles, le full art n'est que dans son onglet)
int bestFinish(List<int>? q, {bool full = true}) {
  if (q == null) return 0;
  for (var f = full ? q.length - 1 : min(q.length - 1, 2); f > 0; f--) {
    if (q[f] > 0) return f;
  }
  return 0;
}

// Mêmes valeurs que le SQL (rc__recycle_value, rc__craft_cost, rc__pack_price)
/// Pièces données par le recyclage (même table que rc__recycle_value côté serveur, baissée le 23/10)
int recycleValue(int r, int f) => const [2, 5, 20, 60, 200][r] * const [1, 3, 10, 30, 15][f];
int craftCost(int r) => const [50, 150, 500, 1500, 5000][r];
/// Fragments pour fabriquer une full art (épique / légendaire), même valeurs que rc__fragment_cost
int fragmentCost(int r) => r == 3 ? 1500 : 4000; // même table que rc__fragment_cost (baissée le 8/11)
/// Fragments pour fabriquer une Platine (console finie), mêmes valeurs que rc__platine_cost
int platineCost(int r) => const [100, 250, 600, 1500, 4000][r];
/// Boosters spéciaux payés en pixels (1 pixel par booster ouvert)
const kSpecialPrice = {'star': 15, 'sconsole': 25, 'gold': 40, 'cartoon': 70, 'pokemon': 100};
final kPackPrice = <String, int>{'free': 0, 'mixte': 100, 'console': 150, 'premium': 400, 'mystery': 120, 'dragonball': 400, 'football': 400, 'onepiece': 400, 'gift': 0, 'lot': 0};

/// Réglages en direct (page admin → rc_config « live ») : chances en %, coffre des défis.
final rcLive = <String, num>{'saga': 3.2, 'holo': 5, 'gold': 0.5, 'fullart': 3, 'pk': 0.15, 'da': 0.15, 'db': 0.15, 'wc': 0.15, 'op': 0.15, 'chest_coins': 500, 'chest_pixels': 2, 'bonus': 30};

/// Applique les réglages reçus du serveur (prix des paquets compris)
void applyLive(dynamic m) {
  if (m is! Map) return;
  // promos en cours (effet d'événement) : % de réduction par paquet
  final promo = m['promo'] is Map ? m['promo'] as Map : const {};
  for (final k in _kPromoKinds) {
    final p = promo[k];
    _eventPromo[k] = p is num ? p.toInt().clamp(0, 90) : 0;
  }
  for (final k in const ['mixte', 'console', 'premium', 'mystery']) {
    final v = m[k];
    if (v is num) kPackBase[k] = v.toInt();
  }
  _prices();
  for (final k in rcLive.keys.toList()) {
    final v = m[k];
    if (v is num) rcLive[k] = v;
  }
}

const _kPromoKinds = ['mixte', 'console', 'premium', 'mystery', 'dragonball', 'football', 'onepiece', 'lot'];
final _eventPromo = <String, int>{};

/// Plus petite promo d'événement sur les paquets en pièces (0 si l'un d'eux n'est pas en promo)
int get eventPromoMin => ['mixte', 'console', 'premium'].map((k) => _eventPromo[k] ?? 0).reduce((a, b) => a < b ? a : b);

int _cut = 0; // cartouche Moitié prix active : 50 %, dorée 75 % (Carts)

/// Heures entre deux paquets gratuits (3 avec la cartouche Turbo gratuit), posé par Carts
int freePackHours = 6;

/// Prix affichés, même calcul que le serveur (rc__price_for) : la meilleure des deux réductions,
/// événement ou cartouche ; le lot de 5 n'a pas la cartouche
void _prices() {
  for (final k in _kPromoKinds) {
    final e = _eventPromo[k] ?? 0;
    kPackPromo[k] = k != 'lot' && _cut > e ? _cut : e;
    if (kPackBase.containsKey(k)) kPackPrice[k] = kPackBase[k]! * (100 - kPackPromo[k]!) ~/ 100;
  }
}

void setCartPrice(int pct) {
  _cut = pct;
  _prices();
}

/// Réglage en direct entier (« 1 paquet sur N »)
int livePctN(String k) => (rcLive[k] ?? 0).round();

/// Chance en texte : « 3,2 % » / « 3.2% »
String livePct(String k) {
  final v = rcLive[k] ?? 0;
  final s = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return t('${s.replaceAll('.', ',')} %', '$s%');
}

int liveInt(String k) => (rcLive[k] ?? 0).toInt();
const kLotPrice = 500; // lot de 5 paquets mixtes (gratuit le samedi)

/// Prix de base des paquets (avant promo) et promos en cours (%), venus du serveur
final kPackBase = <String, int>{'mixte': 100, 'console': 150, 'premium': 400, 'mystery': 120, 'dragonball': 400, 'football': 400, 'onepiece': 400};
final kPackPromo = <String, int>{};

/// Prix du lot de 5 paquets, promo comprise
int get lotPrice => kLotPrice * (100 - (kPackPromo['lot'] ?? 0)) ~/ 100;

const kGold = Color(0xFFEF9F27);
// Couleurs de fond selon le thème d'interface choisi (retro_theme.dart)
Color get kBg => rcTheme.bg; // fond des feuilles et dialogues
Color get kPanel => rcTheme.panel; // panneaux semi-transparents sur le fond animé
Color get kPanel2 => rcTheme.panel2;

/// Avatars : 30 images (assets/avatars/avatar_NN.webp, 256 × 256, détourées, fond transparent).
/// 00-19 : Bowser Jr, Bowser, Cappy, Deadpool, Dragon, Donkey Kong, Eggman, Fleur de feu, Kirby, Lara Croft,
/// Licorne, Link BotW, Link, Link Cartoon, Luigi, Mario chat, Mario, Samus, Champignon, Peach.
/// 20-29 : Sonic, Inkling, Super étoile, Fox, Tails, Tom Nook, Capitaine Toad, Toad, Toadette, Yoshi.
/// La couleur sert de liseré autour de l'avatar. Ne pas réordonner (index stocké côté serveur).
const kAvatars = <Color>[
  Color(0xFF8BC34A), Color(0xFFE8A33A), Color(0xFFE8E8F0), Color(0xFFC8202A), Color(0xFFD64032), Color(0xFF8A4A20),
  Color(0xFFD9202A), Color(0xFFF28A20), Color(0xFFF28AB0), Color(0xFF6A5040), Color(0xFFB07AE8), Color(0xFF3BA7E8),
  Color(0xFF3E8A28), Color(0xFF6CBF3A), Color(0xFF2E9A3A), Color(0xFFF2C230), Color(0xFFD9202A), Color(0xFFE8763A),
  Color(0xFFD9202A), Color(0xFFF28AB0), Color(0xFF2E5ED8), Color(0xFF5ADC3A), Color(0xFFF2C230), Color(0xFFC8783A),
  Color(0xFFF2A030), Color(0xFF8A5A2B), Color(0xFFF2C230), Color(0xFFD9202A), Color(0xFFED6AA8), Color(0xFF4EBF3A),
];

String avatarAsset(int a) => 'assets/avatars/avatar_${(a.abs() % kAvatars.length).toString().padLeft(2, '0')}.webp';

/// Image de l'avatar seule, sans fond (détourée).
Widget avatarImage(int a, {double size = 40}) => Image.asset(
      avatarAsset(a),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => Icon(Icons.person, color: kAvatars[a.abs() % kAvatars.length], size: size * 0.6),
    );

/// Avatar sans fond qui flotte doucement (écran des bornes) : léger va-et-vient, bascule et respiration.
/// Chaque borne part avec une phase et une vitesse différentes ; plus calme si la borne est éteinte.
class AvatarFloat extends StatefulWidget {
  final int avatar;
  final double size;
  final bool on;
  const AvatarFloat(this.avatar, {super.key, required this.size, this.on = true});
  @override
  State<AvatarFloat> createState() => _AvatarFloatState();
}

class _AvatarFloatState extends State<AvatarFloat> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 2400 + Random().nextInt(900)))
    ..value = Random().nextDouble()
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final k = widget.on ? 1.0 : 0.35;
    return SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: _c,
        child: avatarImage(widget.avatar, size: s),
        builder: (_, child) {
          final t = _c.value * 2 * pi;
          return Transform.translate(
            offset: Offset(0, sin(t) * s * 0.045 * k),
            child: Transform.rotate(
              angle: sin(t + pi / 2) * 0.035 * k,
              child: Transform.scale(scale: 1 + sin(t * 2) * 0.015 * k, child: child),
            ),
          );
        },
      ),
    );
  }
}

/// Avatar du profil : carré arrondi, dégradé de couleurs tirées au hasard qui pulse.
class AvatarPulseSquare extends StatefulWidget {
  final int avatar;
  final double size;
  const AvatarPulseSquare(this.avatar, {super.key, this.size = 64});
  @override
  State<AvatarPulseSquare> createState() => _AvatarPulseSquareState();
}

class _AvatarPulseSquareState extends State<AvatarPulseSquare> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  static final _rnd = Random();
  late final double _h = _rnd.nextDouble() * 360;
  late final Color _a = HSVColor.fromAHSV(1, _h, 0.75, 0.95).toColor();
  late final Color _b = HSVColor.fromAHSV(1, (_h + 50 + _rnd.nextDouble() * 70) % 360, 0.85, 0.55).toColor();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final r = BorderRadius.circular(s * 0.18);
    return AnimatedBuilder(
      animation: _c,
      child: ClipRRect(borderRadius: r, child: avatarImage(widget.avatar, size: s * 0.92)),
      builder: (_, child) {
        final v = Curves.easeInOut.transform(_c.value);
        return Container(
          width: s,
          height: s,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color.lerp(_a, Colors.white, 0.2 * v)!, Color.lerp(_b, _a, 0.25 * v)!],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.25 + 0.35 * v), width: 1.5),
            boxShadow: [BoxShadow(color: _a.withOpacity(0.25 + 0.35 * v), blurRadius: s * (0.12 + 0.18 * v), spreadRadius: s * 0.02 * v)],
          ),
          child: child,
        );
      },
    );
  }
}

Widget avatarWidget(int a, {double size = 40}) {
  final i = a.abs() % kAvatars.length;
  final color = kAvatars[i];
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: color, width: size >= 40 ? 2 : 1.5),
    ),
    child: ClipOval(
      child: Image.asset(
        avatarAsset(i),
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium, // images lissées
        errorBuilder: (_, __, ___) => Icon(Icons.person, color: color, size: size * 0.55),
      ),
    ),
  );
}

/// Objet possédé : une carte dans une finition
class Owned {
  final String card;
  final int finish, qty;
  const Owned(this.card, this.finish, this.qty);
}

/// Liste [[carte, finition, qté], …] → map carte → [qté normale, brillante, dorée, full art, Platine]
Map<String, List<int>> parseOwned(dynamic raw) {
  final out = <String, List<int>>{};
  if (raw is! List) return out;
  for (final e in raw) {
    if (e is! List || e.length < 3) continue;
    final q = out[e[0] as String] ??= [0, 0, 0, 0, 0];
    q[(e[1] as num).toInt().clamp(0, 4)] = (e[2] as num).toInt();
  }
  return out;
}

class Game extends ChangeNotifier {
  Game._();
  static final Game i = Game._();

  bool ready = false;
  String pid = '', name = '', showcase = '';
  String house = ''; // maison du Voisinage (chargée avec le Voisinage)
  int avatar = 0, coins = 0, score = 0, cards = 0, packs = 0, pity = 0, streak = 0;
  bool free = false;
  int pixels = 0; // 1 par booster ouvert, échangeables contre des boosters spéciaux
  int fragments = 0; // fragments de full art (recyclage), échangeables contre une full art
  DateTime? freeAt; // prochain paquet gratuit (toutes les 6 h) ; null = inconnu (ancien serveur : minuit)
  Map<String, dynamic> missions = {};
  Set<String> milestones = {};
  Map<String, List<int>> owned = {};
  String? ownedHash; // empreinte serveur de [owned] (rc_me ne renvoie la collection que si elle a changé)

  /// Événements à afficher (bonus de connexion, missions, paliers…)
  final events = StreamController<Map<String, dynamic>>.broadcast();

  int qty(String card, [int? finish]) {
    final q = owned[card];
    if (q == null) return 0;
    return finish == null ? qSum(q) : q[finish];
  }

  /// Exemplaires du groupe de la finition [f] : full art (3) ou normale / brillante / dorée (0-2)
  int qtyG(String card, int f) => qGroup(owned[card] ?? const [], f);

  /// Carte possédée dans les consoles : normale, brillante ou dorée (le full art compte à part, voir [hasF])
  bool has(String card) => qBase(owned[card] ?? const []) > 0;

  /// Possédée dans le groupe de la finition [f] (full art, ou normale / brillante / dorée)
  bool hasF(String card, int f) => qGroup(owned[card] ?? const [], f) > 0;

  int ownedIn(String sys) => (Catalog.bySys[sys] ?? const []).where((c) => has(c.id)).length;

  int get dupes {
    var n = 0;
    for (final q in owned.values) {
      for (final x in q) {
        if (x > 1) n += x - 1;
      }
    }
    return n;
  }

  /// Cartes dont on peut fusionner des exemplaires (5 normales ou 3 brillantes)
  int get fusable => owned.entries.where((e) => (Catalog.cards[e.key]?.canFuse ?? false) && (e.value[0] >= 5 || e.value[1] >= 3)).length;

  /// Exemplaires brillants et dorés
  int get holoCount => owned.values.fold(0, (a, q) => a + q[1]);
  int get goldCount => owned.values.fold(0, (a, q) => a + q[2]);
  int get fullArtCount => owned.values.fold(0, (a, q) => a + q[3]);
  int get platineCount => owned.values.fold(0, (a, q) => a + (q.length > 4 ? q[4] : 0));

  // ── Série Platine (finition 4) : débloquée par une console finie à 100 % ──
  /// Platine de la console [sys] débloquée (palier 100 d'une console, pas d'une saga ni d'une série)
  bool platineOpen(String sys) => milestones.contains('$sys:100') && sagaOfSys(sys) == null && !isSeriesSys(sys);
  /// Platine possédée pour cette carte
  bool hasPlatine(String card) => (owned[card]?.length ?? 0) > 4 && owned[card]![4] > 0;
  /// Cartes Platine possédées dans la console [sys]
  int platineIn(String sys) => (Catalog.bySys[sys] ?? const []).where((c) => hasPlatine(c.id)).length;
  /// Série Platine finie (prime de 5 000 pièces touchée)
  bool platineDone(String sys) => milestones.contains('$sys:200');
  /// Consoles dont la Platine est débloquée
  int get platineOpenCount => milestones.where((m) => m.endsWith(':100') && platineOpen(m.substring(0, m.length - 4))).length;

  // ── Dernières cartes obtenues (mémorisées sur le téléphone) ──
  final recent = <(String, int)>[];
  bool _recentLoaded = false;

  Future<void> loadRecent() async {
    if (_recentLoaded) return;
    _recentLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final x in prefs.getStringList('rc_recent') ?? const <String>[]) {
        final p = x.split(':');
        if (p.length == 2) recent.add((p[0], int.tryParse(p[1]) ?? 0));
      }
      notifyListeners();
    } catch (_) {}
  }

  void addRecent(String card, int f) {
    recent.removeWhere((e) => e.$1 == card && e.$2 == f);
    recent.insert(0, (card, f));
    if (recent.length > 12) recent.removeRange(12, recent.length);
    SharedPreferences.getInstance().then((p) => p.setStringList('rc_recent', [for (final (c, f) in recent) '$c:$f'])).catchError((_) => true);
  }

  int get dupesValue {
    var v = 0;
    owned.forEach((id, q) {
      final c = Catalog.cards[id];
      if (c == null) return;
      for (var f = 0; f < kFinishes; f++) {
        if (q[f] > 1) v += recycleValue(c.rarity, f) * (q[f] - 1);
      }
    });
    return v;
  }

  List<(String, int)> get showcaseItems => parseItems(showcase);

  void _apply(Map<String, dynamic> m) {
    pid = m['pid'] as String? ?? pid;
    name = m['name'] as String? ?? name;
    avatar = (m['avatar'] as num? ?? avatar).toInt();
    coins = (m['coins'] as num? ?? coins).toInt();
    score = (m['score'] as num? ?? score).toInt();
    cards = (m['cards'] as num? ?? cards).toInt();
    packs = (m['packs'] as num? ?? packs).toInt();
    pity = (m['pity'] as num? ?? pity).toInt();
    streak = (m['streak'] as num? ?? streak).toInt();
    free = m['free'] as bool? ?? free;
    pixels = (m['pixels'] as num? ?? pixels).toInt();
    fragments = (m['fragments'] as num? ?? fragments).toInt();
    final fi =  (m['free_in'] as num?)?.toInt();
    freeAt = fi == null || free ? null : DateTime.now().add(Duration(seconds: fi));
    showcase = m['showcase'] as String? ?? showcase;
    if (m['missions'] is Map) missions = Map<String, dynamic>.from(m['missions'] as Map);
    if (m['milestones'] is List) {
      milestones = {for (final x in m['milestones'] as List) if (x is List) '${x[0]}:${x[1]}'};
    }
    if (m.containsKey('owned')) {
      owned = parseOwned(m['owned']);
      Catalog.seriesFetchIds(owned.keys);
      ownedHash = m['oh'] as String?; // empreinte valable seulement si elle vient avec la collection
    }
  }

  final _pending = <Map<String, dynamic>>[]; // événements reçus avant l'écran principal (écran titre)

  void emit(dynamic evs) {
    if (evs is! List) return;
    for (final e in evs) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      if (events.hasListener) {
        events.add(m);
      } else {
        _pending.add(m);
      }
    }
  }

  /// Événements en attente (bonus de connexion…), à afficher en arrivant sur l'écran principal.
  List<Map<String, dynamic>> drainPending() {
    final l = List<Map<String, dynamic>>.from(_pending);
    _pending.clear();
    return l;
  }

  /// Recharge tout depuis le serveur. Lève RcError hors ligne.
  Future<void> refresh() async {
    final m = await RcServer.me(have: ownedHash);
    _apply(m);
    ready = true;
    notifyListeners();
    emit(m['events']);
  }

  /// Rafraîchit sans lever d'erreur (après une action).
  Future<void> sync() async {
    try {
      await refresh();
    } catch (_) {}
  }

  Future<Map<String, dynamic>> openPack(String kind, [String? sys]) async {
    final r = await RcServer.open(kind, sys);
    if (kind == 'free') free = false;
    _applyPack(r);
    return r;
  }

  bool _choiceOk = true; // faux si le serveur n'a pas encore patch_choix_booster.sql

  /// Achat avec choix parmi 6 boosters : renvoie {choose: 6, kind, sys, resumed…},
  /// ou directement les cartes (comme [openPack]) si le serveur n'est pas à jour.
  Future<Map<String, dynamic>> openChoice(String kind, [String? sys]) async {
    if (_choiceOk) {
      try {
        final r = await RcServer.openChoice(kind, sys);
        coins = (r['coins'] as num? ?? coins).toInt();
        pixels = (r['pixels'] as num? ?? pixels).toInt();
        if (kind == 'free' && r['resumed'] != true) {
          free = false;
          freeAt = DateTime.now().add(Duration(hours: freePackHours));
        }
        notifyListeners();
        return autoPickGift(r);
      } on RcError catch (e) {
        if (!'$e'.contains('Could not find the function')) rethrow;
        _choiceOk = false;
      }
    }
    return openPack(kind, sys);
  }

  /// Paquet cadeau : pas de choix, un booster de couleur au hasard.
  Future<Map<String, dynamic>> autoPickGift(Map<String, dynamic> r) async {
    if (r['choose'] != null && r['cards'] == null && r['kind'] == 'gift') {
      final p = await pickPack(Random().nextInt(6));
      return {...p, if (p['gk'] == null && r['gk'] != null) 'gk': r['gk']}; // vrai type du cadeau (emballage)
    }
    return r;
  }

  /// Booster choisi (0 à 5) : ses cartes arrivent dans la collection.
  Future<Map<String, dynamic>> pickPack(int choice) async {
    final r = await RcServer.pick(choice);
    _applyPack(r);
    return r;
  }

  /// Achat payé mais booster pas encore choisi (appli fermée entre les deux), ou null.
  /// strict : une erreur (réseau, serveur) remonte au lieu de passer pour « pas de paquet ».
  Future<Map<String, dynamic>?> pendingChoice({bool strict = false}) async {
    if (!_choiceOk) return null;
    try {
      return await RcServer.pending();
    } catch (_) {
      if (strict) rethrow;
      return null;
    }
  }

  void _applyPack(Map<String, dynamic> r) {
    coins = (r['coins'] as num? ?? coins).toInt();
    pixels = (r['pixels'] as num? ?? pixels).toInt();
    pity = (r['pity'] as num? ?? pity).toInt();
    score = (r['score'] as num? ?? score).toInt();
    packs++;
    for (final c in (r['cards'] as List? ?? const [])) {
      final q = owned[c['c'] as String] ??= [0, 0, 0, 0, 0];
      q[(c['f'] as num).toInt()]++;
    }
    // les meilleures cartes du paquet en tête des « dernières cartes »
    final got = [for (final c in (r['cards'] as List? ?? const [])) (c['c'] as String, (c['f'] as num).toInt(), (c['r'] as num? ?? 0).toInt())]
      ..sort((a, b) => (a.$3 * 4 + a.$2).compareTo(b.$3 * 4 + b.$2));
    for (final (c, f, _) in got) {
      addRecent(c, f);
    }
    notifyListeners();
  }

  Future<int> recycle(String card, int finish, int n) async {
    final r = await RcServer.recycle(card, finish, n);
    await sync();
    emit(r['events']);
    return (r['gain'] as num? ?? 0).toInt();
  }

  Future<(int, int)> recycleDupes() async {
    final r = await RcServer.recycleDupes();
    await sync();
    emit(r['events']);
    return ((r['count'] as num? ?? 0).toInt(), (r['gain'] as num? ?? 0).toInt());
  }

  /// Met à jour pièces et pixels après une récompense
  void setWallet(Map<String, dynamic> r) {
    coins = (r['coins'] as num? ?? coins).toInt();
    pixels = (r['pixels'] as num? ?? pixels).toInt();
    notifyListeners();
  }

  /// Verse les cadeaux uniques du serveur (sans erreur si hors ligne ou patch SQL absent)
  Future<void> claimRewards() async {
    try {
      final r = await RcServer.claim();
      if (r['coins'] != null) coins = (r['coins'] as num).toInt();
      notifyListeners();
      emit(r['events']);
    } catch (_) {}
  }

  /// Fusion d'exemplaires en une finition supérieure ; renvoie la nouvelle finition
  Future<int> fuse(String card, int finish) async {
    final r = await RcServer.fuse(card, finish);
    addRecent(card, finish + 1);
    await sync();
    emit(r['events']);
    return (r['f'] as num? ?? finish + 1).toInt();
  }

  Future<void> craftFull(String card) async {
    final r = await RcServer.craftFull(card);
    fragments = (r['fragments'] as num? ?? fragments).toInt();
    addRecent(card, 3);
    await sync();
    emit(r['events']);
  }

  Future<void> craftPlatine(String card) async {
    final r = await RcServer.craftPlatine(card);
    fragments = (r['fragments'] as num? ?? fragments).toInt();
    addRecent(card, 4);
    await sync();
    emit(r['events']);
  }

  Future<void> craft(String card) async {
    final r = await RcServer.craft(card);
    addRecent(card, 0);
    await sync();
    emit(r['events']);
  }

  Future<void> setProfile({String? newName, int? newAvatar, String? newShowcase}) async {
    // vitrine inchangée : on retire les cartes qu'on n'a plus (vendues, échangées…) pour ne pas bloquer le profil
    String showcaseOk() {
      final used = <String, int>{};
      final keep = <String>[];
      for (final (id, f) in showcaseItems) {
        final k = '$id:$f';
        final n = (used[k] ?? 0) + 1;
        if (n <= qty(id, f)) {
          used[k] = n;
          keep.add(k);
        }
      }
      return keep.join(',');
    }
    final res = await RcServer.setProfile(newName ?? name, newAvatar ?? avatar, newShowcase ?? showcaseOk());
    if (res == 'taken') throw RcError(t('Ce pseudo est déjà pris', 'This name is already taken'));
    if (res == 'showcase') throw RcError(t('Carte de vitrine non possédée', 'Showcase card not owned'));
    name = newName ?? name;
    avatar = newAvatar ?? avatar;
    showcase = newShowcase ?? showcase;
    notifyListeners();
  }

  void setCoins(int c) {
    coins = c;
    notifyListeners();
  }

  void playSound(int rarity) {
    RcAudio.sfx(const ['jump', 'coin', 'tier', 'continue', 'powerup'][rarity.clamp(0, 4)]);
  }
}

/// 'carte:finition,…' → [(carte, finition)]
List<(String, int)> parseItems(String s) => [
      for (final x in s.split(','))
        if (x.trim().isNotEmpty) (x.split(':')[0], int.tryParse(x.split(':').length > 1 ? x.split(':')[1] : '0') ?? 0),
    ];

String itemsToString(List<(String, int)> items) => items.map((e) => '${e.$1}:${e.$2}').join(',');

/// Message d'erreur lisible (serveur ou hors ligne)
String errText(Object e) {
  if (e is RcError) {
    if (e.offline) {
      return e.message == 'serveur indisponible'
          ? t('Serveur indisponible, réessaie dans quelques minutes', 'Server unavailable, try again in a few minutes')
          : t('Pas de connexion au serveur', 'No connection to the server');
    }
    return switch (e.message) {
      'pas assez de pièces' => t('Pas assez de pièces', 'Not enough coins'),
      'farm_limit' => t('Limite du jour atteinte', 'Daily limit reached'),
      'farm_new' => t('Possible 24 h après la création du compte', 'Available 24 h after creating your account'),
      'farm_safe' => t('Ce joueur est nouveau : sa ferme est protégée pendant 24 h', 'This player is new: their farm is protected for 24 h'),
      'farm_wet' => t('Cette plante est déjà arrosée', 'This plant is already watered'),
      'farm_ripe' => t('Cette plante est déjà mûre', 'This plant is already ripe'),
      'farm_unripe' => t('Rien à récolter pour l\'instant', 'Nothing to harvest yet'),
      'farm_empty' => t('Il n\'y a plus rien sur cette parcelle', 'There is nothing left on this plot'),
      'farm_busy' => t('Cette parcelle est déjà plantée', 'This plot is already planted'),
      'farm_max' => t('Tu as déjà le maximum de cette plante', 'You already have the maximum of this plant'),
      'farm_early' => t('Mûre depuis moins d\'1 h : trop tôt pour voler', 'Ripe for less than 1 h: too early to steal'),
      'farm_robbed' => t('Quelqu\'un s\'est déjà servi', 'Someone already helped themselves'),
      'farm_nosteal' => t('Cette récolte ne se vole pas', 'This crop can\'t be stolen'),
      'farm_guard' => t('Ton épouvantail est déjà en place', 'Your scarecrow is already up'),
      'farm_name' => t('Nom refusé : 2 à 24 caractères, sans lien, numéro ni gros mot', 'Name refused: 2 to 24 characters, no link, number or bad word'),
      'farm_name_day' => t('Un seul changement de nom par jour', 'One name change per day'),
      'farm_long' => t('Message trop long (200 caractères max)', 'Message too long (200 characters max)'),
      'farm_blocked' => t('Ce joueur ne reçoit pas tes messages', 'This player does not receive your messages'),
      'farm_bad' => t('Action impossible, la ferme a changé', 'Not possible, the farm has changed'),
      'bonus en cours' => t('La fente est occupée : une seule cartouche à la fois', 'The slot is taken: one cartridge at a time'),
      'Un événement du même type est déjà en cours : garde ta cartouche pour après' =>
        t('Un événement du même type est déjà en cours : garde ta cartouche pour après', 'An event of the same kind is already running: keep your cartridge for later'),
      'aucune cartouche' => t('Tu n\'as plus cette cartouche', 'You don\'t have this cartridge anymore'),
      'platine deja possedee' => t('Tu as déjà cette Platine', 'You already own this Platinum card'),
      'platine verrouillee' => t('🔒 Platine verrouillée : il faut d\'abord finir la console à 100 %', '🔒 Platinum locked: the console must be completed to 100% first'),
      'pas assez de pixels' => t('Pas assez de pixels', 'Not enough pixels'),
      'pas ton tour' => t('Ce n\'est pas ton tour', 'It\'s not your turn'),
      'colonne pleine' => t('Cette colonne est pleine', 'This column is full'),
      'partie terminée' => t('La partie est terminée', 'The game is over'),
      'joueur hors ligne' => t('Ce joueur n\'est plus en ligne', 'This player is no longer online'),
      'partie déjà en cours' => t('Vous avez déjà une partie en cours', 'You already have a game going'),
      'trop de parties' => t('Trop de parties en cours (15 max.)', 'Too many games (15 max)'),
      'tu es déjà en partie' => t('Tu es déjà en partie : finis-la d\'abord', 'You are already in a game: finish it first'),
      'joueur déjà en partie' => t('Ce joueur est déjà en partie', 'This player is already in a game'),
      'trop vite' => t('Doucement : attends quelques secondes', 'Slow down: wait a few seconds'),
      'trop de défis' => t('Trop de défis d\'un coup : attends un peu', 'Too many challenges at once: wait a bit'),
      'joueur à mettre à jour' => t('Ce joueur doit mettre à jour son appli pour jouer à Rétro Jump', 'This player must update the app to play Rétro Jump'),
      'Mets à jour l\'appli (1.0.69) pour t\'inscrire à ce tournoi' => t('Mets à jour l\'appli pour t\'inscrire à ce tournoi', 'Update the app to sign up for this tournament'),
      'invitation expirée' => t('Cette invitation a expiré', 'This invitation has expired'),
      'adversaire sans pièces' => t('Ton adversaire n\'a plus assez de pièces', 'Your opponent doesn\'t have enough coins'),
      'déjà récupéré' => t('Récompense déjà récupérée', 'Reward already claimed'),
      'événement terminé' => t('Cet événement est terminé', 'This event has ended'),
      'flotte invalide' => t('Flotte invalide', 'Invalid fleet'),
      'flotte déjà placée' => t('Ta flotte est déjà placée', 'Your fleet is already placed'),
      'case déjà visée' => t('Tu as déjà tiré sur cette case', 'You already shot this cell'),
      'pas de palier à récupérer' => t('Aucun palier à récupérer pour l\'instant', 'No step to claim yet'),
      'déjà proposé' => t('Tu as déjà proposé ce jeu', 'You already guessed this game'),
      'gamedle terminé' => t('Gamedle terminé : reviens demain !', 'Gamedle over: come back tomorrow!'),
      'pas assez d\'exemplaires' => t('Pas assez d\'exemplaires pour fusionner', 'Not enough copies to fuse'),
      'fusion impossible' => t('Fusion impossible', 'Cannot fuse'),
      'déjà ouvert aujourd\'hui' => t('Paquet gratuit déjà ouvert aujourd\'hui', 'Free pack already opened today'),
      'dernier exemplaire' => t('Tu dois garder au moins un exemplaire', 'You must keep at least one copy'),
      'trop de lots' => t('12 lots maximum en vente', '12 listings maximum'),
      'carte non possédée' => t('Carte non possédée', 'Card not owned'),
      'trop d\'échanges en attente' => t('Trop d\'échanges en attente', 'Too many pending trades'),
      'tu ne possèdes pas ces cartes' => t('Tu ne possèdes plus ces cartes', 'You no longer own these cards'),
      'code invalide' => t('Code invalide : il faut 32 caractères (0-9, A-F)', 'Invalid code: 32 characters needed (0-9, A-F)'),
      'code inconnu' => t('Aucun profil avec ce code', 'No profile with this code'),
      'déjà tourné aujourd\'hui' => t('Roue déjà tournée aujourd\'hui', 'Wheel already spun today'),
      'cadeau déjà offert' => t('Tu as déjà offert tes 3 paquets aujourd\'hui', 'You already gave your 3 packs today'),
      'déjà offert à ce joueur' => t('Tu as déjà offert un paquet à ce joueur aujourd\'hui', 'You already gave this player a pack today'),
      'aucun paquet du lot' => t('Plus de paquet dans ton lot', 'No pack left in your bundle'),
      'pas à toi-même' => t('Tu ne peux pas t\'offrir un paquet', 'You can\'t give yourself a pack'),
      'trop de cadeaux' => t('Ce joueur a déjà 10 paquets cadeaux à ouvrir', 'This player already has 10 gift packs to open'),
      'aucun cadeau' => t('Aucun paquet cadeau', 'No gift pack'),
      'attends un peu' => t('Attends quelques secondes avant d\'écrire à nouveau', 'Wait a few seconds before writing again'),
      'chat interdit' => t('Tu ne peux plus écrire dans les messages', 'You can no longer write messages'),
      'message trop long' => t('Message trop long (120 caractères max)', 'Message too long (120 characters max)'),
      'message vide' => t('Message vide', 'Empty message'),
      'style verrouillé' => t('Ce thème n\'est pas encore débloqué', 'This theme is not unlocked yet'),
      'maison invalide' => t('Thème invalide', 'Invalid theme'),
      'identifiants incorrects' => t('Pseudo ou mot de passe incorrect', 'Wrong name or password'),
      'trop de tentatives' => t('Trop d\'essais : réessaie dans 15 minutes', 'Too many attempts: try again in 15 minutes'),
      'compte trop récent : possible 24 h après la création du compte' =>
        t('Bourse, cadeaux et échanges : possibles 24 h après la création du compte', 'Market, gifts and trades: available 24 h after creating your account'),
      'trop de comptes créés depuis cette connexion, réessaie demain' =>
        t('Trop de comptes créés depuis cette connexion, réessaie demain', 'Too many accounts created from this connection, try again tomorrow'),
      'trop de tentatives' => t('Trop de tentatives, réessaie dans 15 minutes', 'Too many attempts, try again in 15 minutes'),
      _ => e.message,
    };
  }
  return e.toString();
}


/// Pastille rouge qui pulse doucement (« À toi de jouer », « Invitation »…), bien visible sur une case
class PulsePill extends StatefulWidget {
  final String text;
  final Color color;
  const PulsePill(this.text, {super.key, this.color = const Color(0xFFE24B4A)});
  @override
  State<PulsePill> createState() => _PulsePillState();
}

class _PulsePillState extends State<PulsePill> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      c.stop();
    } else if (!c.isAnimating) {
      c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, child) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: widget.color.withOpacity(0.35 + 0.45 * c.value), blurRadius: 6 + 8 * c.value)],
          ),
          child: child,
        ),
        child: Text(widget.text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.3)),
      );
}
