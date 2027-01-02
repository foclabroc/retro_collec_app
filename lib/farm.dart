import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'arcade.dart';
import 'cab_games.dart';
import 'cards.dart';
import 'game.dart';
import 'server.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Le Village (02/01/2027, ex-Voisinage) : la ferme 16 bits de chaque joueur.
// Ce fichier : données (FarmInfo, FarmBoard, kFarmCrops) et dessin (drawFarm).
// Pages : farm_page.dart ; grille du village : neighbors.dart.
// Tout se décide sur le serveur (sql/2027-01-02_village_fermes.sql) : heure, gains,
// limites. Ici on n'affiche que ce qu'il renvoie. Scène logique : 240 × 252.
// ═══════════════════════════════════════════════════════════════════════════

const kFarmW = 240.0, kFarmH = 252.0;

/// Police des menus de la ferme (fournie dans assets/google_fonts)
TextStyle vt(double size, {Color color = const Color(0xFFF6F4FF), bool bold = false}) =>
    GoogleFonts.vt323(fontSize: size, height: 1.1, color: color, fontWeight: FontWeight.w400, shadows: bold ? [Shadow(color: color, offset: const Offset(0.7, 0))] : null);

// ─── Graines ──────────────────────────────────────────────────────────────
class FarmCrop {
  final String id, unit; // coins / frag / px / packs / carts
  final int price, mins, n, max;
  final bool steal;
  const FarmCrop(this.id, this.price, this.mins, this.unit, this.n, this.steal, this.max);

  factory FarmCrop.of(Map<String, dynamic> m) => FarmCrop(m['c'] as String, (m['p'] as num).toInt(), (m['m'] as num).toInt(), m['u'] as String,
      (m['n'] as num).toInt(), m['s'] == true, (m['mx'] as num? ?? 99).toInt());

  String get name => switch (id) {
        'coin' => t('Piécette', 'Coinbud'),
        'sun' => t('Joyflor', 'Joybloom'),
        'frag' => t('Cristalline', 'Crystalline'),
        'pix' => t('Pixelotte', 'Pixelroot'),
        'pack' => t('Boosterier', 'Booster tree'),
        'cart' => t('Cartouchier', 'Cartridge bush'),
        _ => id,
      };
  String get gain => '${fmt(n)} ${farmUnit(unit, n)}';
}

/// Mêmes valeurs que rc__farm_crops ; remplacées par celles du serveur dès la première ferme ouverte
Map<String, FarmCrop> kFarmCrops = {
  for (final c in const [
    FarmCrop('coin', 10, 60, 'coins', 20, true, 99),
    FarmCrop('sun', 40, 480, 'coins', 100, true, 99),
    FarmCrop('frag', 30, 360, 'frag', 15, true, 99),
    FarmCrop('pix', 80, 1440, 'px', 2, false, 99),
    FarmCrop('pack', 60, 1440, 'packs', 1, false, 2),
    FarmCrop('cart', 250, 2880, 'carts', 1, false, 1),
  ])
    c.id: c
};

String farmUnit(String u, int n) => switch (u) {
      'coins' => n > 1 ? t('pièces', 'coins') : t('pièce', 'coin'),
      'px' => n > 1 ? 'pixels' : 'pixel',
      'frag' => n > 1 ? 'fragments' : 'fragment',
      'packs' => n > 1 ? t('paquets', 'packs') : t('paquet', 'pack'),
      _ => n > 1 ? t('cartouches', 'cartridges') : t('cartouche', 'cartridge'),
    };

Color farmUnitColor(String u) => switch (u) {
      'coins' => const Color(0xFFFFD34D),
      'px' => const Color(0xFF56E1E8),
      'frag' => const Color(0xFFD98CFF),
      'packs' => const Color(0xFFFF4D6D),
      _ => const Color(0xFFD6D9EA),
    };

/// « 2 h 05 », « 12 min », « 40 s »
String farmDur(int s) {
  if (s < 60) return '${math.max(1, s)} s';
  final m = s ~/ 60;
  if (m < 60) return '$m min';
  return '${m ~/ 60} h${m % 60 > 0 ? ' ${(m % 60).toString().padLeft(2, '0')}' : ''}';
}

// ─── Données d'une ferme ──────────────────────────────────────────────────
class FarmPlot {
  final String c;
  final DateTime ready; // à l'heure du téléphone, calculé depuis les secondes restantes du serveur
  final int mins, stolen;
  final bool watered, helped, robbed;
  FarmPlot(this.c, this.ready, this.mins, this.watered, this.helped, this.robbed, this.stolen);
  int get left => ready.difference(DateTime.now()).inSeconds;
  bool get ripe => left <= 0;
  double get progress => (1 - left / (mins * 60)).clamp(0.0, 1.0);
  bool get canRob => !robbed && left <= -3600 && (kFarmCrops[c]?.steal ?? false);
}

class FarmInfo {
  final String? rawName;
  final int own;
  final DateTime? guard;
  final List<FarmPlot?> plots;
  const FarmInfo({this.rawName, this.own = 6, this.guard, required this.plots});
  static FarmInfo empty() => FarmInfo(plots: List.filled(12, null));

  factory FarmInfo.of(Map<String, dynamic> m) {
    final now = DateTime.now();
    final l = List<FarmPlot?>.filled(12, null);
    for (final x in (m['plots'] as List? ?? const [])) {
      final k = (x['k'] as num).toInt();
      if (k < 0 || k > 11) continue;
      l[k] = FarmPlot(x['c'] as String, now.add(Duration(seconds: (x['l'] as num).toInt())), (x['m'] as num).toInt(), x['w'] == true, x['h'] == true,
          x['t'] == true, (x['x'] as num? ?? 0).toInt());
    }
    final g = (m['guard'] as num? ?? 0).toInt();
    return FarmInfo(rawName: m['name'] as String?, own: (m['own'] as num? ?? 6).toInt(), guard: g > 0 ? now.add(Duration(seconds: g)) : null, plots: l);
  }

  bool get guarded => guard != null && guard!.isAfter(DateTime.now());
  String nameFor(String player) => rawName ?? t('Ferme de $player', '$player\'s farm');
  int get toWater => plots.where((p) => p != null && !p.ripe && !p.helped).length;
  int get toRob => plots.where((p) => p != null && p.canRob).length;
  int get ripe => plots.where((p) => p != null && p.ripe).length;
}

/// Toutes les fermes du village (rc_farm_board), lues avec le classement
class FarmBoard {
  static final _m = <String, FarmInfo>{};
  static FarmInfo of(String pid) => _m[pid] ?? FarmInfo.empty();
  static void put(String pid, FarmInfo f) => _m[pid] = f;

  static Future<void> load() async {
    try {
      final r = await RcServer.farmBoard();
      _m
        ..clear()
        ..addEntries(r.map((x) => MapEntry(x['pid'] as String? ?? '', FarmInfo.of(Map<String, dynamic>.from(x['farm'] as Map)))));
    } catch (_) {}
  }
}

// ─── Images des bornes (petites : 180 px de haut suffisent) ───────────────
final _cabImg = <String, ui.Image>{};
final _cabWait = <String, Future<void>>{};
final farmArt = ValueNotifier<int>(0); // une image ou la police est arrivée : on redessine

void _loadCab(String asset) {
  _cabWait[asset] ??= () async {
    try {
      final b = await rootBundle.load(asset);
      final c = await ui.instantiateImageCodec(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes), targetWidth: 150);
      _cabImg[asset] = (await c.getNextFrame()).image;
      farmArt.value++;
    } catch (_) {}
  }();
}

// ─── Sprites ──────────────────────────────────────────────────────────────
const _pal = {
  'g': Color(0xFF3FAE49), 'G': Color(0xFF1F7A3D), 'l': Color(0xFF9BE564), 'y': Color(0xFFFFD34D), 'o': Color(0xFFD98A1C), 'w': Color(0xFFFFFFFF),
  'c': Color(0xFF56E1E8), 'C': Color(0xFF2488C9), 'v': Color(0xFFD98CFF), 'V': Color(0xFF8A45D6), 'b': Color(0xFF9A6238), 'B': Color(0xFF643A22),
  'r': Color(0xFFFF4D6D), 'R': Color(0xFFB3243F), 'k': Color(0xFF23213B), 's': Color(0xFFD6D9EA), 'S': Color(0xFF8C8FB3), 'n': Color(0xFFFF9A3D),
};
const _ink = Color(0xFF1A1033);

const _sp = <String, List<String>>{
'sprout': ['ll...ll','.lg.gl.','..gGg..','...G...'],'mid': ['...l....','l.lgl..l','lgggGggl','.lgGGgG.','..ggGG..','...gG...'],
 'tree1': ['...llll...','.llggggl..','lggggggGG.','.ggGgGGG..','...gbG....','....bB....','....bB....'],
 'tree2': ['.....llll.....','...llggggll...','.llggggggggGG.','lgggggggggggGG','.gggGggggGgGG.','..GGgggGGGGG..','....GGbBGG....','......bB......','......bB......','......bB......','.....bbBB.....'],
 'coin': ['..yyyy..','.ywyyyo.','ywyooyyo','ywyoyyyo','ywyoyyyo','ywyooyyo','.yyyyyo.','..oooo..','...g....','l..g..l.','.lgGgl..','...G....'],
 'sun': ['..rrrr..','.rwwrrR.','.rwrrrR.','.rrrrRR.','..rRRR..','...sS...','...sS...','.l.sS.l.','llgsSgll','kkkkkkkk','kyykkcck','kkkkkkkk'],
 'frag': ['...ww...','..wvvV..','.wvwvvV.','wvwvvvVV','vvvvvVVV','.vvvVVV.','..vvVV..','...vV...','...g....','l..g..l.','.lgGgl..','...G....'],
 'pix': ['wwc.wwc.wwc','wcC.wcC.wcC','cCC.cCC.cCC','...........','wwc.wwv.wwc','wcC.wvV.wcC','cCC.vVV.cCC','...........','wwc.wwc.wwc','wcC.wcC.wcC','cCC.cCC.cCC','.....g.....','.l...g...l.','..lggGggl..'],
 'pack': ['......lllll.......','...lllgggggll.....','..lgggssssgggGG...','.lggggrrrrgsssGG..','lgsssgrwwrgcwcgGG.','lgywygrwwrgcwcgGG.','ggywygrrrrgcccGGG.','.gyyygssssgsssGG..','..ssSGGGGgGGGGG...','...GGGGbBBGGG.....','.......bBB........','.......bBB........','.......bBB........','......bbBBB.......'],
 'cart': ['.ssssssssssss.','ssssssssssssSS','sskkkkkkkkkkSS','sskyyynnrrrkSS','sskyynwwrrvkSS','sskynnwwrvvkSS','sskkkkkkkkkkSS','ssssssssssssSS','sSsSsSsSsSsSSS','sskyykyykyykSS','.l.gGggGgGg.l.','llggGGggGGggll','..l.ggGGgg.l..'],
 'bot': ['...yyyyyy...','..yyyyyyyo..','oyyyyyyyyyoo','.ssssssssSS.','.skkkkkkkkS.','.skckkkkckS.','.skckkkkckS.','.skkkkkkkkS.','.sssssssSSS.','..rrrrrrrR..','.srrywrrrRS.','.s.rrrrrR.S.','...kk..kk...','...kk..kk...'],
  'botw': ['...yyyyyy...', '..yyyyyyyo..', 'oyyyyyyyyyoo', '.ssssssssSS.', '.skkkkkkkkS.', '.skckkkkckS.', '.skckkkkckS.', '.skkkkkkkkS.', '.sssssssSSS.', '..rrrrrrrR..', '.srrywrrrRS.', '.s.rrrrrR.S.', '...kk.......', '.......kk...'],
  'heart': ['.rr.rr.', 'rwrrrrR', 'rrrrrrR', '.rrrrR.', '..rrR..', '...R...'],
  'drop': ['..k..', '.kck.', 'kcwck', 'kcCck', '.kkk.'],
};

final _sprites = <String, ui.Image>{};

/// Sprite avec contour sombre, gardé en image (1 pixel = 1 pixel)
ui.Image _sprite(String id) => _sprites[id] ??= () {
      final m = _sp[id]!;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      final p = Paint()..isAntiAlias = false;
      for (final ink in [true, false]) {
        for (var j = 0; j < m.length; j++) {
          final r = m[j];
          for (var i = 0; i < r.length; i++) {
            if (r[i] == '.') continue;
            final x = i + 1.0, y = j + 1.0;
            if (ink) {
              p.color = _ink;
              c.drawRect(Rect.fromLTWH(x - 1, y, 3, 1), p);
              c.drawRect(Rect.fromLTWH(x, y - 1, 1, 3), p);
            } else {
              p.color = _pal[r[i]]!;
              c.drawRect(Rect.fromLTWH(x, y, 1, 1), p);
            }
          }
        }
      }
      return rec.endRecording().toImageSync(m[0].length + 2, m.length + 2);
    }();

/// Icône d'une graine (menus)
class CropIcon extends StatelessWidget {
  final String id;
  final double size;
  const CropIcon(this.id, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size, child: RawImage(image: _sprite(id), fit: BoxFit.contain, filterQuality: FilterQuality.none));
}

// ─── Scène ────────────────────────────────────────────────────────────────
class FarmFx {
  double x, y, vx, vy;
  int life;
  final Color c;
  FarmFx(this.x, this.y, this.vx, this.vy, this.life, this.c);
}

/// Haut à gauche de la parcelle [k] (40 × 40)
Offset farmPlotAt(int k) => Offset(32 + (k % 4) * 44, 100 + (k ~/ 4) * 48);

/// Zones à toucher du haut de la ferme
const kFarmSpots = <String, Rect>{
  'cab': Rect.fromLTWH(6, 8, 44, 74),
  'sign': Rect.fromLTWH(58, 2, 124, 20),
  'box': Rect.fromLTWH(188, 44, 26, 42),
  'house': Rect.fromLTWH(86, 24, 70, 54),
};

/// Ce qui est touché : numéro de parcelle, nom d'une zone, ou null
Object? farmHit(Offset p) {
  for (final e in kFarmSpots.entries) {
    if (e.value.inflate(3).contains(p)) return e.key;
  }
  for (var k = 0; k < 12; k++) {
    if ((farmPlotAt(k) & const Size(40, 40)).inflate(2).contains(p)) return k;
  }
  return null;
}

class _Pen {
  final Canvas c;
  final _p = Paint()..isAntiAlias = false;
  final _ip = Paint()..filterQuality = FilterQuality.none;
  _Pen(this.c);
  void q(num x, num y, num w, num h, Color col) => c.drawRect(Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w.toDouble(), h.toDouble()), _p..color = col);
  void box(double x, double y, double w, double h, Color col, Color hi, Color lo) {
    q(x - 1, y, w + 2, h, _ink);
    q(x, y - 1, w, h + 2, _ink);
    q(x, y, w, h, col);
    q(x, y, w, 2, hi);
    q(x, y + h - 2, w, 2, lo);
  }

  /// Sprite centré sur [cx], pieds sur [by]
  void spr(String id, double cx, double by, {double k = 1}) {
    final im = _sprite(id);
    final w = im.width * k, h = im.height * k;
    c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
        Rect.fromLTWH((cx - w / 2).roundToDouble(), (by - h + k).roundToDouble(), w, h), _ip);
  }

  static final _txt = <String, TextPainter>{};
  void txt(String s, double x, double y, double size, Color col, [double? maxW]) {
    final key = '$s|$size|${col.toARGB32()}|${farmArt.value}';
    if (_txt.length > 400) _txt.clear();
    final tp = _txt[key] ??= TextPainter(text: TextSpan(text: s, style: vt(size, color: col)), maxLines: 1, textDirection: TextDirection.ltr)..layout();
    final z = maxW != null && tp.width > maxW ? maxW / tp.width : 1.0;
    c.save();
    c.translate(x, y);
    c.scale(z, 1);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
  }
}

/// Dessine la ferme dans un espace de 240 × 252. [time] en secondes (0 = image fixe).
void drawFarm(Canvas canvas, {required FarmInfo f, required FloorData d, required double time, int unread = 0, Object? sel, Offset? bot, bool walk = false, List<FarmFx> fx = const []}) {
  final n = _Pen(canvas);
  final me = d.me, on = d.online || d.me;
  final g = on
      ? const [Color(0xFF2A9A5F), Color(0xFF258D57), Color(0xFF4CC274), Color(0xFF1C7448)]
      : const [Color(0xFF2B3A78), Color(0xFF26336C), Color(0xFF4A5DB0), Color(0xFF1B2552)];
  int tk(double hz) => (time * hz).floor();
  // herbe en damier
  for (var j = 0; j < 16; j++) {
    for (var i = 0; i < 15; i++) {
      final x = i * 16, y = j * 16, h = (i * 7 + j * 13) % 11;
      n.q(x, y, 16, 16, g[(i + j).isOdd ? 0 : 1]);
      if (h == 3) {
        n.q(x + 5, y + 7, 1, 3, g[2]);
        n.q(x + 7, y + 6, 1, 4, g[2]);
        n.q(x + 9, y + 8, 1, 2, g[2]);
      } else if (h == 7) {
        n.q(x + 10, y + 4, 2, 2, g[3]);
        n.q(x + 4, y + 11, 2, 2, g[3]);
      }
    }
  }
  // chemin
  n.q(0, 80, 240, 12, const Color(0xFFD9B77A));
  n.q(0, 80, 240, 1, const Color(0xFF8F6A3C));
  n.q(0, 91, 240, 1, const Color(0xFF8F6A3C));
  for (var i = 0; i < 12; i++) {
    n.q(i * 21 + 5, 83 + (i * 5) % 6, 4, 2, const Color(0xFFB8935A));
  }
  _house(n, 88, 38, tk(2).isOdd);
  _pad(n, 160, 64);
  _cab(n, d, time);
  _mailbox(n, me ? unread : 0, tk(2).isOdd);
  // panneau au nom de la ferme
  const wood = Color(0xFF643A22);
  n.q(70, 20, 3, 18, wood);
  n.q(168, 20, 3, 18, wood);
  n.box(60, 4, 120, 16, const Color(0xFF9A6238), const Color(0xFFC98A55), wood);
  n.txt(f.nameFor(d.name), 120, 12, 13, const Color(0xFFFFF8DC), 114);
  for (final (x, y) in const [(222.0, 20.0), (10.0, 240.0), (222.0, 146.0)]) {
    n.spr('heart', x + 3.5, y + 6 + (tk(2).isOdd ? 1 : 0));
  }
  for (var k = 0; k < 12; k++) {
    _plot(n, f, k, me, time);
  }
  if (f.guarded) _scarecrow(n, 16, 184, tk(2).isOdd);
  // nuit : le joueur n'est pas là
  if (!on) {
    n.q(0, 0, kFarmW, kFarmH, const Color(0x660A0E3A));
    n.q(93, 64, 11, 5, const Color(0xFFFFE48A));
    n.q(129, 64, 11, 5, const Color(0xFFFFE48A));
    n.txt('z', 166, 40.0 - tk(2) % 3, 11, Colors.white);
    n.txt('z', 172, 33.0 - tk(2) % 3, 8, Colors.white);
  }
  // curseur
  if (sel != null) {
    final r = (sel is int ? farmPlotAt(sel) & const Size(40, 40) : kFarmSpots[sel]!).inflate(2.0 + tk(3) % 2);
    for (final (x, y, sx, sy) in [(r.left, r.top, 0, 0), (r.right, r.top, 1, 0), (r.left, r.bottom, 0, 1), (r.right, r.bottom, 1, 1)]) {
      n.q(x - sx * 8, y - sy * 3, 8, 3, Colors.white);
      n.q(x - sx * 3, y - sy * 8, 3, 8, Colors.white);
    }
  }
  if (bot != null) {
    final st = walk && tk(8).isOdd;
    n.q(bot.dx - 6, bot.dy, 13, 2, const Color(0x881A1033));
    n.spr(st ? 'botw' : 'bot', bot.dx, bot.dy + (st ? -1 : 0));
  }
  for (final p in fx) {
    n.q(p.x, p.y, 3, 3, p.c);
    n.q(p.x, p.y, 1, 1, Colors.white);
  }
}

/// La grange est une console à cartouche
void _house(_Pen n, double x, double y, bool blink) {
  const k = Color(0xFF23213B);
  n.box(x + 18, y, 28, 14, const Color(0xFF6C6A8F), const Color(0xFFA7A4CF), const Color(0xFF4A4870));
  n.box(x + 21, y + 3, 22, 8, const Color(0xFFFFD34D), Colors.white, const Color(0xFFFF9A3D));
  n.q(x + 24, y + 6, 16, 2, const Color(0xFFB3243F));
  n.box(x, y + 13, 64, 27, const Color(0xFFD6D9EA), Colors.white, const Color(0xFF8C8FB3));
  n.q(x, y + 19, 64, 3, const Color(0xFFB3243F));
  n.q(x + 12, y + 13, 40, 3, k);
  n.box(x + 25, y + 25, 14, 15, const Color(0xFF4A2A5E), const Color(0xFF8A45D6), k);
  n.q(x + 36, y + 32, 1, 2, const Color(0xFFFFD34D));
  n.q(x + 5, y + 26, 13, 7, k);
  n.q(x + 6, y + 27, 11, 5, blink ? const Color(0xFF56E1E8) : const Color(0xFF8FF2F5));
  n.q(x + 46, y + 26, 5, 5, const Color(0xFFFF4D6D));
  n.q(x + 54, y + 26, 5, 5, const Color(0xFF3FAE49));
  n.q(x + 46, y + 34, 13, 2, const Color(0xFF8C8FB3));
}

void _pad(_Pen n, double x, double y) {
  n.box(x, y, 30, 13, const Color(0xFF6C6A8F), const Color(0xFFA7A4CF), const Color(0xFF4A4870));
  n.q(x + 4, y + 5, 7, 3, _ink);
  n.q(x + 6, y + 3, 3, 7, _ink);
  n.q(x + 13, y + 7, 4, 2, _ink);
  n.q(x + 19, y + 6, 4, 4, const Color(0xFFFF4D6D));
  n.q(x + 24, y + 4, 4, 4, const Color(0xFFFFD34D));
}

void _scarecrow(_Pen n, double x, double y, bool w) {
  n.q(x - 1, y - 10, 3, 10, const Color(0xFF9A6238));
  n.box(x - 9, y - 27, 18, 14, const Color(0xFF4A4870), const Color(0xFFA7A4CF), const Color(0xFF23213B));
  n.q(x - 7, y - 25, 14, 9, const Color(0xFF0B1030));
  const l = Color(0xFF9BE564);
  n.q(x - 5, y - 23, 3, 3, l);
  n.q(x + 2, y - 23, 3, 3, l);
  n.q(x - 4, y - 18 + (w ? 1 : 0), 8, 1, l);
  n.q(x - 5, y - 31, 1, 4, const Color(0xFFD6D9EA));
  n.q(x + 4, y - 31, 1, 4, const Color(0xFFD6D9EA));
  n.box(x - 12, y - 11, 24, 3, const Color(0xFFFF4D6D), const Color(0xFFFF8FA3), const Color(0xFFB3243F));
}

void _mailbox(_Pen n, int unread, bool blink) {
  const x = 194.0, y = 52.0;
  n.q(x + 6, y + 14, 4, 20, const Color(0xFF9A6238));
  n.q(x + 9, y + 14, 1, 20, const Color(0xFF643A22));
  n.box(x, y, 17, 13, const Color(0xFF2488C9), const Color(0xFF6FC0F0), const Color(0xFF17598A));
  n.box(x + 2, y + 3, 6, 8, const Color(0xFF0B1030), const Color(0xFF16205C), const Color(0xFF0B1030));
  n.q(x + 3, y + 5, 4, 3, Colors.white);
  final up = unread > 0;
  n.q(x + 17, up ? y - 7 : y + 4, 2, up ? 12 : 3, const Color(0xFFD6D9EA));
  n.q(x + 18, up ? y - 7 : y + 4, 5, 4, const Color(0xFFFF4D6D));
  if (up) {
    final yy = y - 11 + (blink ? 1 : 0);
    n.box(x + 1, yy, 10, 8, const Color(0xFFFF4D6D), const Color(0xFFFF8FA3), const Color(0xFFB3243F));
    n.txt(unread > 9 ? '9+' : '$unread', x + 6, yy + 4, 9, Colors.white, 9);
  }
}

/// La borne du joueur : son habillage, son jeu et son record de la semaine
void _cab(_Pen n, FloorData d, double time) {
  const x = 7.0, y = 9.0, w = 42.0, h = 69.0;
  n.q(x + 2, y + h - 3, w, 4, const Color(0x661A1033));
  final skin = kFloorThemes[d.theme];
  final im = _cabImg[skin.asset];
  if (im == null) {
    _loadCab(skin.asset);
  } else {
    n.c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), const Rect.fromLTWH(x, y, w, h),
        Paint()..filterQuality = FilterQuality.medium);
  }
  const a = x + w * .135, b = y + h * .19, sw = w * .73, sh = h * .305, cx = a + sw / 2;
  n.c.drawRect(const Rect.fromLTWH(a, b, sw, sh), Paint()..color = const Color(0xFF050714));
  final busy = d.busy;
  final game = kCabGames[d.cabGame ?? 'snake'] ?? kCabGames['snake']!;
  if (busy) {
    n.txt(d.solo ? 'SOLO' : 'IN GAME', cx, b + 10, 9, const Color(0xFFFFB347), sw - 2);
  } else if ((time / 2.5).floor().isOdd || time == 0) {
    n.txt('RECORD', cx, b + 4, 7, const Color(0xFF9BE564), sw - 2);
    n.txt(d.cabRec == null ? t('À TOI !', 'YOUR TURN') : (d.cabRecName ?? '?'), cx, b + 10.5, 7, Colors.white, sw - 2);
    n.txt(d.cabRec == null ? '----' : fmt(d.cabRec!), cx, b + 17, 8, const Color(0xFFFFD34D), sw - 2);
  } else {
    n.txt(game.name, cx, b + 4, 7, const Color(0xFF56E1E8), sw - 2);
    final k = (time * 5).floor();
    n.c.save();
    n.c.clipRect(const Rect.fromLTWH(a, b, sw, sh));
    if (game.id == 'snake') {
      for (var i = 0; i < 5; i++) {
        n.q(a + 2 + (k + i * 2) % 24, b + 13, 2, 2, const Color(0xFF9BE564));
      }
      n.q(a + 25, b + 13, 2, 2, const Color(0xFFFF4D6D));
    } else if (game.id == 'bricks') {
      for (var i = 0; i < 10; i++) {
        n.q(a + 2 + (i % 5) * 5, b + 8 + (i ~/ 5) * 3, 4, 2, i < 5 ? const Color(0xFFFF4D6D) : const Color(0xFFFFD34D));
      }
      n.q(a + 5 + k % 16, b + 18, 7, 2, Colors.white);
      n.q(a + 4 + (k * 2) % 20, b + 15 - k % 3, 2, 2, const Color(0xFF56E1E8));
    } else {
      for (var i = 0; i < 4; i++) {
        n.q(a + 3 + i * 7, b + 7 + (k * 2 + i * 9) % 13, 3, 3, const Color(0xFFFF4D6D));
      }
      n.q(a + 6 + k % 15, b + 17, 4, 3, const Color(0xFF56E1E8));
    }
    n.c.restore();
  }
  n.txt(d.name, x + w / 2, y + h * .06, 6, Colors.white, w * .76);
}

void _plot(_Pen n, FarmInfo f, int k, bool me, double time) {
  final o = farmPlotAt(k), x = o.dx, y = o.dy;
  int tk(double hz, [double s = 0]) => (time * hz + s).floor();
  if (k >= f.own) {
    if (k == f.own && me) {
      // caisse à cadenas : prochaine parcelle à acheter
      const b = Color(0xFF643A22);
      n.box(x + 8, y + 8, 24, 24, const Color(0xFF9A6238), const Color(0xFFC98A55), b);
      n.q(x + 8, y + 18, 24, 2, b);
      n.q(x + 19, y + 8, 2, 24, b);
      n.box(x + 15, y + 17, 10, 8, const Color(0xFFFFD34D), Colors.white, const Color(0xFFD98A1C));
      n.q(x + 17, y + 12, 6, 1, _ink);
      n.q(x + 17, y + 13, 1, 4, _ink);
      n.q(x + 22, y + 13, 1, 4, _ink);
      n.q(x + 19, y + 20, 2, 3, b);
    } else {
      n.q(x, y, 40, 40, const Color(0x26000000));
      for (var i = 0; i < 5; i++) {
        const c = Color(0x66FFFFFF);
        n.q(x + i * 8 + 2, y, 4, 1, c);
        n.q(x + i * 8 + 2, y + 39, 4, 1, c);
        n.q(x, y + i * 8 + 2, 1, 4, c);
        n.q(x + 39, y + i * 8 + 2, 1, 4, c);
      }
    }
    return;
  }
  final p = f.plots[k];
  final wet = p != null && (p.watered || p.helped);
  n.box(x, y, 40, 40, wet ? const Color(0xFF5A3350) : const Color(0xFF8D5636), wet ? const Color(0xFF764768) : const Color(0xFFB57648),
      wet ? const Color(0xFF3D2138) : const Color(0xFF643A22));
  for (var r = 0; r < 4; r++) {
    n.q(x + 3, y + 8 + r * 8, 34, 2, wet ? const Color(0xFF472740) : const Color(0xFF754529));
    for (var c = 0; c < 4; c++) {
      n.q(x + 5 + c * 9 + (r % 2) * 4, y + 5 + r * 8, 2, 1, wet ? const Color(0xFF9A6D8E) : const Color(0xFFC98F5C));
    }
  }
  if (p == null) return;
  final ripe = p.ripe, pr = p.progress;
  final b = ripe ? tk(3, k * .7) % 2 : 0;
  final base = y + (ripe ? 35 : 31);
  if (p.c == 'pack' || p.c == 'cart') {
    final id = p.c == 'cart' ? (pr < .5 ? 'sprout' : ripe ? 'cart' : 'mid') : (pr < .3 ? 'sprout' : pr < .6 ? 'tree1' : !ripe ? 'tree2' : 'pack');
    n.spr(id, x + 20, base + 3 - b, k: 2);
  } else {
    final id = pr < .35 && !ripe ? 'sprout' : !ripe ? 'mid' : (_sp.containsKey(p.c) ? p.c : 'mid');
    for (var i = 0; i < 4; i++) {
      final back = i < 2, right = i.isOdd;
      n.spr(id, x + (right ? 29 : 11), base + (back ? (ripe ? -17 : -15) : (ripe ? 1 : 0)) - (ripe ? ((right == back) ? 1 - b : b) : 0));
    }
  }
  if (ripe) {
    final e = tk(4, k * 3.0) % 6;
    if (e < 4) {
      final sx = x + 4 + e * 10, sy = y + 4 + (e * 7) % 12;
      n.q(sx - 2, sy, 5, 1, Colors.white);
      n.q(sx, sy - 2, 1, 5, Colors.white);
    }
  } else {
    n.q(x + 4, y + 34, 32, 4, _ink);
    final full = (7 * pr).round();
    for (var i = 0; i < 7; i++) {
      n.q(x + 6 + i * 4, y + 35, 3, 2, i < full ? (pr > .7 ? const Color(0xFF9BE564) : const Color(0xFFFFD34D)) : const Color(0xFF4A2F52));
    }
    if (!(me ? p.watered : p.helped)) n.spr('drop', x + 35.5, y + 7 + tk(2) % 2);
  }
}

// ─── Miniature du village (image fixe, redessinée seulement si la ferme change) ───
class FarmThumb extends StatefulWidget {
  final FarmInfo f;
  final FloorData d;
  final int unread;
  const FarmThumb({super.key, required this.f, required this.d, this.unread = 0});
  @override
  State<FarmThumb> createState() => _FarmThumbState();
}

class _FarmThumbState extends State<FarmThumb> {
  ui.Image? _img;

  @override
  void initState() {
    super.initState();
    farmArt.addListener(_redraw);
    _draw();
  }

  @override
  void didUpdateWidget(covariant FarmThumb old) {
    super.didUpdateWidget(old);
    String key(FarmThumb w) => '${w.d.theme}|${w.d.online}|${w.d.busy}|${w.d.solo}|${w.d.name}|${w.d.cabRec}|${w.d.cabRecName}|${w.unread}';
    if (!identical(old.f, widget.f) || key(old) != key(widget)) _draw();
  }

  @override
  void dispose() {
    farmArt.removeListener(_redraw);
    _img?.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(_draw);
  }

  void _draw() {
    const z = 1.75;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)..scale(z);
    drawFarm(c, f: widget.f, d: widget.d, time: 0, unread: widget.unread);
    final pic = rec.endRecording();
    final old = _img;
    _img = pic.toImageSync((kFarmW * z).round(), (kFarmH * z).round());
    pic.dispose();
    old?.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
      aspectRatio: kFarmW / kFarmH, child: RawImage(image: _img, fit: BoxFit.fill, filterQuality: FilterQuality.medium));
}

bool _fontAsked = false;

/// La police du panneau arrive un peu après : on redessine alors les miniatures
void farmFontReady() {
  if (_fontAsked) return;
  _fontAsked = true;
  GoogleFonts.pendingFonts([GoogleFonts.vt323()]).then((_) => farmArt.value++).catchError((_) => farmArt.value++);
}
