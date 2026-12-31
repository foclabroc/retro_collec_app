import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'audio.dart';
import 'events.dart';
import 'game.dart';
import 'layout.dart';
import 'main.dart';
import 'notifs.dart';
import 'retro_theme.dart';
import 'server.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Cartouches bonus (27/12) : effets personnels trouvés dans les paquets (1 sur 30, en plus des cartes).
//  · La console n'a qu'une fente : une seule cartouche active à la fois, tous types confondus.
//  · Éjecter = perdue. Ni vente ni échange. Tout est calculé par le serveur (rc__bonus_*),
//    l'état arrive avec rc_notifs (« bonus »).
//  · CartConsole : en haut de l'onglet Paquets (boutique comprise) ; CartLed : voyant des autres onglets.
//  · 29/12 : 8 effets de plus et les dorées (« luck3 » : même effet que « luck », plus fort).
// SQL : sql/2026-12-27_cartouches_bonus.sql, puis 2026-12-29_cartouches_bonus_2.sql. Maquette : artifact « Cartouches bonus ».
// ═══════════════════════════════════════════════════════════════════════════

class CartDef {
  final String fr, en, big, descFr, descEn;
  final Color color;
  final int? hours, packs;
  const CartDef(this.fr, this.en, this.big, this.descFr, this.descEn, this.color, {this.hours, this.packs});
  String get name => t(fr, en);
  String get desc => t(descFr, descEn);

  /// « 24 h », « 10 paquets », « 10 paquets, dans les 15 h »
  String get time => hours == null && packs == null ? t('tout de suite', 'right away') : [
        if (packs != null) t('$packs paquets', '$packs packs'),
        if (hours != null) packs != null ? t('dans les $hours h', 'within $hours h') : '$hours h',
      ].join(', ');
}

/// Mêmes durées que rc_bonus_start (serveur)
const kCarts = <String, CartDef>{
  'pix': CartDef('Pixels ×2', 'Pixels ×2', 'x2', '2 pixels par paquet ouvert au lieu d\'1', '2 pixels per opened pack instead of 1', Color(0xFF4FD8FF), hours: 24),
  'half': CartDef('Moitié prix', 'Half price', '-50%', 'Paquets payés en pièces à moitié prix (hors lot de 5)', 'Coin packs at half price (not the bundle of 5)', Color(0xFFFFBF3F), hours: 15, packs: 10),
  'luck': CartDef('Chance ×2', 'Luck ×2', 'x2', 'Épiques et légendaires 2 fois plus fréquentes (hors boosters de séries)', 'Epics and legendaries twice as frequent (not in set boosters)', Color(0xFF6FE07A), packs: 10),
  'duel': CartDef('Duels ×2', 'Duels ×2', 'x2', 'Pièces de duel doublées', 'Duel coins doubled', Color(0xFFFF7A6B), hours: 24),
  'rec': CartDef('Recyclage ×2', 'Recycling ×2', 'x2', 'Fragments doublés quand tu recycles', 'Double fragments when you recycle', Color(0xFFC79BFF), hours: 1),
  'holo': CartDef('Brillance ×3', 'Shine ×3', 'x3', 'Cartes brillantes et dorées 3 fois plus fréquentes (hors boosters de séries)', 'Holo and gold cards 3 times as frequent (not in set boosters)', Color(0xFFFFE066), packs: 10),
  'saga': CartDef('Aimant à sagas', 'Saga magnet', 'x3', 'Cartes de saga 3 fois plus fréquentes (hors boosters de séries)', 'Saga cards 3 times as frequent (not in set boosters)', Color(0xFFFF8AC4), packs: 10),
  'free': CartDef('Turbo gratuit', 'Free turbo', '3h', 'Un paquet gratuit toutes les 3 heures', 'A free pack every 3 hours', Color(0xFF45E0B8), hours: 24),
  'six': CartDef('Carte en plus', 'Extra card', '+1', 'Une carte de plus dans chaque paquet', 'One more card in every pack', Color(0xFF8FB4FF), packs: 5),
  'miss': CartDef('Anti-doublon', 'No duplicates', 'NEW', 'Au moins une carte qui te manque dans chaque paquet console', 'At least one card you are missing in every system pack', Color(0xFFB6F05A), packs: 5),
  'xray': CartDef('Rayons X', 'X-ray', 'X', 'Tu vois la meilleure rareté cachée dans chacun des 6 boosters avant de choisir (hors cadeaux)', 'See the best rarity hidden in each of the 6 boosters before picking (not gifts)', Color(0xFF5CF2F2), packs: 3),
  'plat': CartDef('Aimant Platine', 'Platinum magnet', '25%', '25 % de Platine par carte au lieu de 10 %, dans les paquets d\'une console finie à 100 %', '25% Platinum per card instead of 10%, in packs of a system completed to 100%', Color(0xFFD5DEEE), packs: 10),
  'party': CartDef('Tournée générale', 'Round for everyone', 'ALL', 'Un paquet mixte offert à tous les joueurs en ligne, toi compris, avec ton nom dans l\'Actu', 'A mixed pack for every online player, you included, with your name in the News', Color(0xFFFF9D5C)),
  // Dorées : mêmes effets, plus forts
  'pix3': CartDef('Pixels ×3', 'Pixels ×3', 'x3', '3 pixels par paquet ouvert au lieu d\'1', '3 pixels per opened pack instead of 1', _kGoldCart, hours: 24),
  'half3': CartDef('Prix cassés', 'Rock-bottom prices', '-75%', 'Paquets payés en pièces à -75 % (hors lot de 5)', 'Coin packs at -75% (not the bundle of 5)', _kGoldCart, hours: 15, packs: 10),
  'luck3': CartDef('Chance ×3', 'Luck ×3', 'x3', 'Épiques et légendaires 3 fois plus fréquentes (hors boosters de séries)', 'Epics and legendaries 3 times as frequent (not in set boosters)', _kGoldCart, packs: 10),
  'duel3': CartDef('Duels ×3', 'Duels ×3', 'x3', 'Pièces de duel triplées', 'Duel coins tripled', _kGoldCart, hours: 24),
  'rec3': CartDef('Recyclage ×3', 'Recycling ×3', 'x3', 'Fragments triplés quand tu recycles', 'Triple fragments when you recycle', _kGoldCart, hours: 1),
};

const _kGoldCart = Color(0xFFFFD24A);

/// Cartouche dorée (« luck3 »)
bool goldCart(String? k) => k != null && k.endsWith('3');

class Carts extends ChangeNotifier {
  Carts._();
  static final Carts i = Carts._();

  Map<String, int> inv = {};
  String? act; // cartouche dans la console
  DateTime? end; // fin (heure de l'appareil, calculée depuis les secondes restantes)
  int? packs; // paquets restants
  bool ready = false; // le serveur connaît les cartouches
  Timer? _off;

  int get total => inv.values.fold(0, (a, b) => a + b);
  bool on(String k) => act == k && (end == null || end!.isAfter(DateTime.now())) && (packs == null || packs! > 0);

  /// 1 = rien, 2 = cartouche [k] active, 3 = sa version dorée
  int mult(String k) => on(k) ? 2 : (on('${k}3') ? 3 : 1);

  void apply(dynamic m) {
    if (m is! Map) return;
    ready = true;
    inv = {
      for (final e in (m['inv'] as Map? ?? const {}).entries)
        if (kCarts.containsKey(e.key)) e.key as String: (e.value as num).toInt()
    };
    final a = m['act'] as Map?;
    final old = act;
    act = kCarts.containsKey(a?['k']) ? a!['k'] as String : null;
    final s = (a?['secs'] as num?)?.toInt();
    end = act == null || s == null ? null : DateTime.now().add(Duration(seconds: s));
    packs = act == null ? null : (a?['packs'] as num?)?.toInt();
    if (old != null && act == null && !_ejecting) toast(t('Bonus terminé : ${kCarts[old]!.name}', 'Bonus over: ${kCarts[old]!.name}'), color: const Color(0xFF3C3489));
    _off?.cancel();
    if (end != null) {
      _off = Timer(end!.difference(DateTime.now()) + const Duration(seconds: 1), () => apply({'inv': inv, 'act': null}));
    }
    setCartPrice(const {2: 50, 3: 75}[mult('half')] ?? 0);
    freePackHours = on('free') ? 3 : 6;
    notifyListeners();
  }

  bool _ejecting = false;

  /// Renvoie le nombre de joueurs servis pour la Tournée générale
  Future<int> start(String k) async {
    final r = await RcServer.bonusStart(k);
    apply(r);
    RcAudio.sfx('powerup');
    if (k == 'free') Game.i.sync(); // heure du prochain paquet gratuit
    if (k == 'party') Notifs.i.refresh(); // mon propre cadeau
    return (r['party'] as num?)?.toInt() ?? 0;
  }

  Future<void> eject() async {
    _ejecting = true;
    try {
      apply(await RcServer.bonusEject());
      RcAudio.sfx('break');
    } finally {
      _ejecting = false;
    }
  }

  /// Temps / paquets restants : « 9 paquets · 14:59:58 »
  String get left {
    final e = end;
    String two(int n) => n.toString().padLeft(2, '0');
    final d = e == null ? Duration.zero : e.difference(DateTime.now());
    final s = max(0, d.inSeconds);
    return [
      if (packs != null) t('$packs paquet${packs! > 1 ? 's' : ''}', '$packs pack${packs! > 1 ? 's' : ''}'),
      if (e != null) '${s ~/ 3600}:${two(s % 3600 ~/ 60)}:${two(s % 60)}',
    ].join(' · ');
  }

  /// Ce qui reste, de 0 à 1
  double get frac {
    final c = kCarts[act];
    if (c == null) return 0;
    var f = 1.0;
    if (end != null && c.hours != null) f = min(f, end!.difference(DateTime.now()).inSeconds / (c.hours! * 3600));
    if (packs != null && c.packs != null) f = min(f, packs! / c.packs!);
    return f.clamp(0.0, 1.0);
  }

  // multiplicateurs affichés : le plus fort entre l'événement en cours et la cartouche (comme le serveur)
  int get duelMult => max(Events.i.effect('duel_x').toInt(), mult('duel'));
  int get recycleMult => max(Events.i.effect('recycle_x').toInt(), mult('rec'));
  double get rareMult => max(Events.i.rareMult, mult('luck').toDouble());

  /// Vrai si un événement en cours, aussi fort ou plus fort, rend la cartouche [k] inutile (pas de cumul ;
  /// même règle que rc__bonus_useless : le serveur refuse de l'insérer)
  bool useless(String k) {
    final e = Events.i, x = goldCart(k) ? 3 : 2;
    return switch (goldCart(k) ? k.substring(0, k.length - 1) : k) {
      'pix' => e.pixelMult >= x,
      'luck' => e.rareMult >= x,
      'duel' => e.effect('duel_x') >= x,
      'rec' => e.effect('recycle_x') >= x,
      'holo' => e.effect('holo_x') >= 3,
      'free' => e.list.any((v) => v['live'] == true && v['kind'] == 'effect' && v['effect'] == 'free_fast' && (v['effect_value'] as num? ?? 3) <= 3),
      'half' => eventPromoMin >= (x == 3 ? 75 : 50),
      _ => false,
    };
  }
}

// ─── Dessin ────────────────────────────────────────────────────────────────

/// Cartouche (190 × 216) ; [k] null = face cachée
class CartArt extends StatelessWidget {
  final String? k;
  final double width;
  final bool dim;
  const CartArt(this.k, {super.key, this.width = 90, this.dim = false});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: dim ? 0.35 : 1,
        child: CustomPaint(size: Size(width, width * 216 / 190), painter: _CartPainter(k, dim)),
      );
}

class _CartPainter extends CustomPainter {
  final String? k;
  final bool grey;
  _CartPainter(this.k, this.grey);

  static const _ink = Color(0xFF14172A);

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 190);
    final p = Paint();
    void rr(double x, double y, double w, double h, double r, Color col) => c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), p..color = col);
    rr(20, 180, 150, 36, 6, const Color(0xFF2C304A));
    final gold = goldCart(k) && !grey; // coque dorée
    rr(4, 0, 182, 186, 10, gold ? const Color(0xFFC48A1C) : const Color(0xFF3B4060));
    c.drawRect(const Rect.fromLTWH(4, 150, 182, 36), p..color = gold ? const Color(0xFF8F5F0E) : const Color(0xFF2C304A));
    c.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(4, 0, 182, 14), topLeft: const Radius.circular(10), topRight: const Radius.circular(10)), p..color = gold ? const Color(0xFFFFE28A) : const Color(0xFF5A618C));
    rr(12, 22, 7, 120, 3, const Color(0xFF23273D));
    rr(171, 22, 7, 120, 3, const Color(0xFF23273D));
    for (var i = 0; i < 9; i++) {
      c.drawRect(Rect.fromLTWH(32 + i * 14.4, 194, 9, 18), p..color = const Color(0xFFD9A93C));
    }
    final d = kCarts[k];
    if (d == null) {
      rr(27, 18, 136, 150, 8, _ink);
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(36, 27, 118, 132), const Radius.circular(4)), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFFFFBF3F));
      _text(c, '?', const Offset(97, 93), 46, const Color(0xFFFFBF3F), 0.5);
      return;
    }
    final col = grey ? const Color(0xFF9AA0B8) : d.color;
    final label = RRect.fromRectAndRadius(const Rect.fromLTWH(27, 18, 136, 150), const Radius.circular(8));
    c.drawRRect(label, p..color = col);
    c.save();
    c.clipRRect(label);
    c.drawPath(Path()..addPolygon(const [Offset(27, 118), Offset(163, 78), Offset(163, 168), Offset(27, 168)], true), p..color = _ink);
    c.drawPath(Path()..addPolygon(const [Offset(27, 109), Offset(163, 69), Offset(163, 78), Offset(27, 118)], true), p..color = Colors.white);
    c.restore();
    c.save();
    c.translate(62, 57);
    c.scale(1.15);
    _icon(c, goldCart(k) ? k!.substring(0, k!.length - 1) : k!);
    c.restore();
    _text(c, d.big, const Offset(155, 137), d.big.length > 2 ? 20 : (d.big.length > 1 ? 30 : 34), col, 1);
  }

  static void _text(Canvas c, String s, Offset at, double size, Color col, double align) {
    final tp = TextPainter(text: TextSpan(text: s, style: pixelStyle(size: size, color: col, shadow: false)), textDirection: TextDirection.ltr)..layout();
    tp.paint(c, at - Offset(tp.width * align, tp.height / 2));
    tp.dispose();
  }

  static void _icon(Canvas c, String k) {
    final f = Paint()..color = _ink;
    Paint s(double w) => Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    switch (k) {
      case 'pix':
        c.drawRect(const Rect.fromLTWH(-11, -22, 22, 44), f);
        c.drawRect(const Rect.fromLTWH(-22, -11, 44, 22), f);
        c.drawRect(const Rect.fromLTWH(-9, -9, 9, 9), Paint()..color = Colors.white);
      case 'half':
        c.drawPath(Path()..addPolygon(const [Offset(-24, -4), Offset(-4, -24), Offset(20, -24), Offset(20, 0), Offset(0, 20)], true), f);
        c.drawCircle(const Offset(11, -15), 4, Paint()..color = Colors.white);
      case 'luck':
        for (final o in const [Offset(-10, -10), Offset(10, -10), Offset(-10, 9), Offset(10, 9)]) {
          c.drawCircle(o, 11, f);
        }
        c.drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(4, 14, 12, 23),
            s(5));
      case 'duel':
        for (final (a, b) in const [
          (Offset(-20, -20), Offset(14, 14)),
          (Offset(20, -20), Offset(-14, 14)),
          (Offset(4, 20), Offset(20, 4)),
          (Offset(-4, 20), Offset(-20, 4)),
          (Offset(14, 14), Offset(22, 22)),
          (Offset(-14, 14), Offset(-22, 22)),
        ]) {
          c.drawLine(a, b, s(6));
        }
      case 'rec':
        const r = Rect.fromLTWH(-18, -18, 36, 36);
        c.drawArc(r, 2.8, 2.3, false, s(7));
        c.drawArc(r, -0.34, 2.3, false, s(7));
        c.drawPath(Path()..addPolygon(const [Offset(4, -25), Offset(22, -20), Offset(10, -6)], true), f);
        c.drawPath(Path()..addPolygon(const [Offset(-4, 25), Offset(-22, 20), Offset(-10, 6)], true), f);
      case 'holo':
        Path star(double r, Offset o) => Path()
          ..moveTo(o.dx, o.dy - r)
          ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
          ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
          ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
          ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r);
        c.drawPath(star(24, const Offset(-3, 3)), f);
        c.drawPath(star(11, const Offset(17, -16)), f);
      case 'saga': // aimant
        c.drawArc(const Rect.fromLTWH(-17, -9, 34, 34), 0, pi, false, s(10)..strokeCap = StrokeCap.butt);
        c.drawRect(const Rect.fromLTWH(-22, -10, 10, 19), f);
        c.drawRect(const Rect.fromLTWH(12, -10, 10, 19), f);
        c.drawRect(const Rect.fromLTWH(-22, -22, 10, 9), Paint()..color = Colors.white);
        c.drawRect(const Rect.fromLTWH(12, -22, 10, 9), Paint()..color = Colors.white);
      case 'plat': // gemme
        c.drawPath(Path()..addPolygon(const [Offset(-13, -20), Offset(13, -20), Offset(24, -6), Offset(0, 23), Offset(-24, -6)], true), f);
        c.drawPath(Path()..addPolygon(const [Offset(-9, -15), Offset(3, -15), Offset(-6, -7), Offset(-16, -7)], true), Paint()..color = Colors.white);
      case 'free': // chronomètre
        c.drawCircle(const Offset(0, 4), 18, s(6));
        c.drawRect(const Rect.fromLTWH(-6, -26, 12, 7), f);
        c.drawLine(const Offset(0, 4), const Offset(0, -6), s(5));
        c.drawLine(const Offset(0, 4), const Offset(7, 8), s(5));
      case 'six': // cartes + 1
        c.save();
        c.rotate(-0.25);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -20, 26, 38), const Radius.circular(4)), s(4));
        c.restore();
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -18, 28, 40), const Radius.circular(4)), f);
        c.drawLine(const Offset(8, -6), const Offset(8, 10), s(4.5)..color = Colors.white);
        c.drawLine(const Offset(0, 2), const Offset(16, 2), s(4.5)..color = Colors.white);
      case 'miss': // deux cartes, une barrée
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-24, -14, 20, 30), const Radius.circular(3)), s(4));
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, -14, 20, 30), const Radius.circular(3)), f);
        c.drawLine(const Offset(-27, 21), const Offset(-1, -19), s(5));
      case 'xray': // oeil
        c.drawPath(
            Path()
              ..moveTo(-26, 0)
              ..quadraticBezierTo(0, -28, 26, 0)
              ..quadraticBezierTo(0, 28, -26, 0),
            f);
        c.drawCircle(Offset.zero, 9, Paint()..color = Colors.white);
        c.drawCircle(Offset.zero, 4.5, f);
      case 'party': // cadeau
        c.drawRect(const Rect.fromLTWH(-20, -4, 40, 26), f);
        c.drawRect(const Rect.fromLTWH(-24, -13, 48, 10), f);
        c.drawRect(const Rect.fromLTWH(-3, -13, 6, 35), Paint()..color = Colors.white);
        c.drawOval(const Rect.fromLTWH(-17, -25, 16, 11), s(4));
        c.drawOval(const Rect.fromLTWH(1, -25, 16, 11), s(4));
    }
  }

  @override
  bool shouldRepaint(covariant _CartPainter old) => old.k != k || old.grey != grey;
}

/// Se redessine toutes les secondes tant qu'une cartouche tourne (compte à rebours)
class _Live extends StatefulWidget {
  final Widget Function(BuildContext) builder;
  const _Live(this.builder);
  @override
  State<_Live> createState() => _LiveState();
}

class _LiveState extends State<_Live> {
  late final Timer _t = Timer.periodic(const Duration(seconds: 1), (_) {
    if (mounted && Carts.i.end != null) setState(() {});
  });
  @override
  void initState() {
    super.initState();
    _t;
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Carts.i, builder: (c, _) => widget.builder(c));
}

void openCarts(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartPage()));

/// La console : la cartouche active dans la fente, ce qu'il reste, la réserve
class CartConsole extends StatelessWidget {
  final bool page; // en tête de « Mes cartouches » : bouton Éjecter au lieu de l'accès à la page
  const CartConsole({super.key, this.page = false});

  @override
  Widget build(BuildContext context) => _Live((context) {
        final c = Carts.i, d = kCarts[c.act];
        if (!c.ready) return const SizedBox.shrink();
        const ink = Color(0xFF2B3047);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Stack(children: [
            if (d != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(c.act),
                    tween: Tween(begin: -30, end: 0),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.elasticOut,
                    builder: (_, y, child) => Transform.translate(offset: Offset(0, y), child: child),
                    child: ClipRect(child: Align(alignment: Alignment.topCenter, heightFactor: 0.5, child: CartArt(c.act, width: 84))),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(top: d != null ? 38 : 0),
              child: Material(
                color: const Color(0xFFDFE2EA),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12), bottom: Radius.circular(18)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: page ? null : () => openCarts(context),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 130, height: 8, decoration: const BoxDecoration(color: Color(0xFF1A1D2B), borderRadius: BorderRadius.vertical(bottom: Radius.circular(8)))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 10, 8),
                      child: Row(children: [
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: d != null ? const Color(0xFFFF3B3B) : const Color(0xFF8B8FA3),
                            boxShadow: [if (d != null) const BoxShadow(color: Color(0x80FF3B3B), blurRadius: 6, spreadRadius: 2)],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(d?.name ?? t('Console à bonus', 'Bonus console'), style: const TextStyle(color: ink, fontWeight: FontWeight.w900, fontSize: 14)),
                            Text(
                                d != null
                                    ? c.left
                                    : c.total > 0
                                        ? t('Insère une cartouche pour l\'activer', 'Insert a cartridge to use it')
                                        : t('Des cartouches se cachent dans les paquets', 'Cartridges hide inside packs'),
                                style: const TextStyle(color: Color(0xFF555B78), fontSize: 12, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                        if (page)
                          TextButton(
                            onPressed: d == null ? null : () => _eject(context),
                            style: TextButton.styleFrom(foregroundColor: const Color(0xFFC2263A)),
                            child: Text(t('Éjecter', 'Eject'), style: const TextStyle(fontWeight: FontWeight.w900)),
                          )
                        else ...[
                          if (c.total > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: const Color(0xFF3B4060), borderRadius: BorderRadius.circular(10)),
                              child: Text(t('${c.total} en réserve', '${c.total} in stock'), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                            ),
                          const Icon(Icons.chevron_right, color: Color(0xFF555B78)),
                        ],
                      ]),
                    ),
                    if (d != null) LinearProgressIndicator(value: c.frac, minHeight: 5, color: const Color(0xFFC2263A), backgroundColor: const Color(0xFFB9BED0)),
                  ]),
                ),
              ),
            ),
          ]),
        );
      });

  static Future<void> _eject(BuildContext context) async {
    final d = kCarts[Carts.i.act];
    if (d == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Éjecter la cartouche ?', 'Eject the cartridge?')),
        content: Text(t('« ${d.name} » sera perdue : il lui reste ${Carts.i.left}.', '"${d.name}" will be lost: ${Carts.i.left} left.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('Garder', 'Keep it'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC2263A), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Éjecter et perdre', 'Eject and lose')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Carts.i.eject();
    } catch (e) {
      toast(errText(e));
    }
  }
}

/// Petit voyant dans l'en-tête des autres onglets (seulement si une cartouche tourne)
class CartLed extends StatelessWidget {
  const CartLed({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Carts.i,
        builder: (context, _) {
          final c = Carts.i, d = kCarts[c.act];
          if (d == null) return const SizedBox.shrink();
          return Tooltip(
            message: '${d.name} · ${c.left}',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => openCarts(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Stack(clipBehavior: Clip.none, children: [
                  CartArt(c.act, width: 22),
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFF3B3B), boxShadow: [BoxShadow(color: Color(0x99FF3B3B), blurRadius: 5, spreadRadius: 1)]),
                    ),
                  ),
                ]),
              ),
            ),
          );
        },
      );
}

/// Confirme puis insère ; vrai si la cartouche tourne
String get cartUselessText => t('Un événement du même type est déjà en cours : garde ta cartouche pour après', 'An event of the same kind is already running: keep your cartridge for later');

Future<bool> insertCart(BuildContext context, String k) async {
  await Events.i.refresh();
  if (!context.mounted) return false;
  if (Carts.i.useless(k)) {
    toast(cartUselessText);
    return false;
  }
  final d = kCarts[k]!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(d.name, textAlign: TextAlign.center),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        CartArt(k, width: 100),
        const SizedBox(height: 14),
        Text(
            k == 'party'
                ? t('${d.desc}.\nElle sert une fois, tout de suite, sans prendre la fente.', '${d.desc}.\nUsed once, right away, without taking the slot.')
                : t('${d.desc}.\nDurée : ${d.time}. Le bonus démarre tout de suite et ne se met pas en pause.', '${d.desc}.\nLasts: ${d.time}. The bonus starts right away and cannot be paused.'),
            textAlign: TextAlign.center),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('Plus tard', 'Later'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(k == 'party' ? t('Offrir', 'Treat them') : t('Insérer', 'Insert'), style: const TextStyle(fontWeight: FontWeight.w900))),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    final n = await Carts.i.start(k);
    if (k == 'party') toast(t('🎉 Tournée générale : $n paquet${n > 1 ? 's' : ''} offert${n > 1 ? 's' : ''} !', '🎉 Round for everyone: $n pack${n > 1 ? 's' : ''} given!'), color: const Color(0xFF3C3489));
    return true;
  } catch (e) {
    toast(errText(e));
    return false;
  }
}

/// « Mes cartouches » : la console et la réserve
class CartPage extends StatefulWidget {
  const CartPage({super.key});
  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  bool busy = false;

  Future<void> _insert(String k) async {
    setState(() => busy = true);
    await insertCart(context, k);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => MaxWidth(
        max: 640,
        child: Scaffold(
          appBar: AppBar(title: Text(t('Mes cartouches', 'My cartridges'))),
          body: ListenableBuilder(
            listenable: Carts.i,
            builder: (context, _) {
              final c = Carts.i;
              return ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 24), children: [
                const CartConsole(page: true),
                Text(
                    c.act != null
                        ? t('La fente est occupée : une seule cartouche à la fois. Attends la fin du bonus, ou éjecte-la (elle sera perdue).',
                            'The slot is taken: one cartridge at a time. Wait for the bonus to end, or eject it (it will be lost).')
                        : t('Environ 1 paquet sur ${livePctN('bonus')} cache une cartouche, 2 fois plus dans les paquets d\'une console que tu as finie. Garde-les autant que tu veux.',
                            'About 1 pack in ${livePctN('bonus')} hides a cartridge, twice as often in packs of a system you completed. Keep them as long as you like.'),
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.4)),
                const SizedBox(height: 12),
                LayoutBuilder(builder: (context, box) {
                  final w = (box.maxWidth - 10 * ((box.maxWidth >= 520 ? 3 : 2) - 1)) / (box.maxWidth >= 520 ? 3 : 2);
                  return Wrap(spacing: 10, runSpacing: 10, children: [for (final e in [
                    // celles que j'ai (ou qui tourne) d'abord
                    ...kCarts.entries.where((e) => (c.inv[e.key] ?? 0) > 0 || c.act == e.key),
                    ...kCarts.entries.where((e) => (c.inv[e.key] ?? 0) == 0 && c.act != e.key),
                  ])
                    SizedBox(width: w, height: 280, child: _slot(e.key, e.value))]);
                }),
              ]);
            },
          ),
        ),
      );

  Widget _slot(String k, CartDef d) {
    final c = Carts.i, n = c.inv[k] ?? 0, on = c.act == k;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
      decoration: BoxDecoration(color: kPanel, borderRadius: BorderRadius.circular(14), border: Border.all(color: n > 0 || on ? d.color.withOpacity(0.7) : Colors.white12, width: 1.5)),
      child: Column(children: [
        Row(children: [
          const SizedBox(width: 30),
          Expanded(child: Center(child: CartArt(k, width: 78, dim: n == 0 && !on))),
          SizedBox(width: 30, height: 80, child: Text('×$n', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: n > 0 ? Colors.white : Colors.white38))),
        ]),
        const SizedBox(height: 6),
        Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w900, color: n > 0 || on ? d.color : Colors.white54)),
        const SizedBox(height: 2),
        Expanded(child: Text('${d.desc}\n${d.time}', textAlign: TextAlign.center, overflow: TextOverflow.fade, style: const TextStyle(color: Colors.white60, fontSize: 11.5, height: 1.3))),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: d.color, foregroundColor: const Color(0xFF14172A), padding: const EdgeInsets.symmetric(horizontal: 6)),
            onPressed: n == 0 || (c.act != null && k != 'party') || c.useless(k) || busy ? null : () => _insert(k),
            child: Text(
                on
                    ? t('En cours', 'Running')
                    : n == 0
                        ? t('Aucune', 'None')
                        : c.act != null && k != 'party'
                            ? t('Fente occupée', 'Slot taken')
                            : c.useless(k)
                            ? t('Événement en cours', 'Event running')
                            : k == 'party' ? t('Offrir', 'Treat them') : t('Insérer', 'Insert'),
                maxLines: 1,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
          ),
        ),
      ]),
    );
  }
}

/// Cartouche trouvée dans un paquet : face cachée, on la retourne, puis Ranger ou Activer
Future<void> showCartFound(BuildContext context, String k) async {
  if (!kCarts.containsKey(k)) return;
  RcAudio.sfx('logo');
  await showGeneralDialog<void>(
    context: context,
    barrierColor: const Color(0xE6060A1E),
    barrierDismissible: false,
    transitionDuration: const Duration(milliseconds: 350),
    transitionBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: child)),
    pageBuilder: (_, __, ___) => _CartFound(k),
  );
}

class _CartFound extends StatefulWidget {
  final String k;
  const _CartFound(this.k);
  @override
  State<_CartFound> createState() => _CartFoundState();
}

class _CartFoundState extends State<_CartFound> with SingleTickerProviderStateMixin {
  late final AnimationController flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  bool open = false;

  @override
  void dispose() {
    flip.dispose();
    super.dispose();
  }

  Future<void> _flip() async {
    if (open) return;
    setState(() => open = true);
    RcAudio.sfx('powerup');
    await flip.forward();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final d = kCarts[widget.k]!;
    final shown = flip.isCompleted;
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(px(shown ? d.name.toUpperCase().replaceAll('×', 'x') : t('UNE CARTOUCHE BONUS !', 'A BONUS CARTRIDGE!')),
                  textAlign: TextAlign.center, style: pixelStyle(size: 14, color: shown ? d.color : kGold)),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: _flip,
                child: AnimatedBuilder(
                  animation: flip,
                  builder: (_, __) {
                    final a = Curves.easeInOutBack.transform(flip.value) * pi;
                    final front = a > pi / 2;
                    return Container(
                      decoration: BoxDecoration(boxShadow: [BoxShadow(color: (front ? d.color : kGold).withOpacity(0.45), blurRadius: 60, spreadRadius: 4)]),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateY(front ? a - pi : a),
                        child: CartArt(front ? widget.k : null, width: 190),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              if (!shown)
                Text(t('Touche-la pour la retourner', 'Tap it to flip it'), style: const TextStyle(color: Colors.white70))
              else ...[
                SizedBox(width: 320, child: Text('${d.desc}.\n${d.time}.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, height: 1.4))),
                const SizedBox(height: 18),
                Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.center, children: [
                  OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(t('Ranger', 'Store'))),
                  if (Carts.i.act == null || widget.k == 'party')
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: d.color, foregroundColor: const Color(0xFF14172A)),
                      onPressed: () async {
                        if (await insertCart(context, widget.k) && context.mounted) Navigator.of(context).pop();
                      },
                      child: Text(widget.k == 'party' ? t('Offrir', 'Treat them') : t('Activer', 'Use now'), style: const TextStyle(fontWeight: FontWeight.w900)),
                    ),
                ]),
                if (Carts.i.act != null && widget.k != 'party') ...[
                  const SizedBox(height: 10),
                  Text(t('La fente est occupée : elle ira dans Mes cartouches.', 'The slot is taken: it goes to My cartridges.'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
