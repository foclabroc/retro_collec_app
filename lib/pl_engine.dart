import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'game.dart';
import 'retro_theme.dart';
import 'rj_engine.dart' show RjRng;

// ═══════════════════════════════════════════════════════════════════════════
// Pile de jaquettes (27/12) : une boîte de jeu glisse, on la pose, ce qui dépasse est coupé.
//  · Monde 360 × 560, hauteurs en unités (une boîte = kPlBox).
//  · Sens et vitesse de chaque boîte tirés de la graine du serveur (RjRng) : les mêmes pour tous.
//  · La boîte qui glisse est une fonction du temps (pas de pas de calcul) : même jeu à 30 ou 120 images / s,
//    et les spectateurs la recalculent à partir de l'instant de la dernière pose.
//  · Les jaquettes viennent de la collection du joueur (décor seulement, sans effet sur la partie).
//  · Plafond du serveur : 3 + 3 boîtes par seconde (rc_rj_score, rc_pl_solo_end) → garder _kVMax sous 375.
// ═══════════════════════════════════════════════════════════════════════════

const kPlW = 360.0, kPlH = 560.0;
const kPlDuration = 3600; // garde-fou, comme les autres jeux
const kPlBox = 26.0, kPlBase = 190.0, kPlX0 = 170.0;
const _kR = 125.0; // débattement de part et d'autre de la pile
const _kTol = 5.0; // écart toléré pour une pose parfaite
const _kGrow = 12.0; // élargissement dès la 3e parfaite de suite
const _kVMax = 360.0;
const _dx = 16.0, _dy = 30.0, _ground = 478.0;
const kPlColor = Color(0xFFFF7EB0);

/// Une boîte posée : bord gauche, largeur, partie gardée de la jaquette (a → b), n° d'ordre, instant de la pose
class PlBox {
  final double x, w, a, b, at;
  final int n;
  const PlBox(this.x, this.w, this.n, {this.a = 0, this.b = 1, this.at = -9});
}

/// Suite des boîtes de la partie
class PlWorld {
  final RjRng _rng;
  final List<(double, int)> _s = [];
  PlWorld(int seed) : _rng = RjRng(seed);

  (double k, int dir) step(int i) {
    while (_s.length <= i) {
      final k = 0.88 + _rng.nextDouble() * 0.24;
      _s.add((k, _rng.nextBool() ? 1 : -1));
    }
    return _s[i];
  }

  /// Vitesse de la boîte i (0 = la première à poser)
  double speed(int i) => min(_kVMax, (130 + min(i, 60) * 2.7 + max(0, i - 60) * 0.6) * step(i).$1);

  /// Bord gauche de la boîte i, [dt] secondes après la pose précédente ([px] = bord gauche du dessus de la pile)
  double xAt(int i, double px, double dt) {
    final p = (speed(i) * max(0.0, dt)) % (4 * _kR);
    return px + step(i).$2 * (p < 2 * _kR ? p - _kR : 3 * _kR - p);
  }
}

/// Effet : morceau qui tombe, étincelles ou texte
class PlFx {
  final double t0, x, y;
  final PlBox? box; // morceau
  final double vx, vr;
  final String? text;
  final List<(double, double, double, double)>? bits; // x, y, vx, vy
  const PlFx(this.t0, this.x, this.y, {this.box, this.vx = 0, this.vr = 0, this.text, this.bits});
}

/// La pile du joueur
class PlHero {
  final PlWorld world;
  final List<PlBox> boxes = [const PlBox(kPlX0 - kPlBase / 2, kPlBase, 0)];
  final List<PlFx> fx = [];
  void Function(String)? onSfx;
  int combo = 0, perfect = 0;
  bool dead = false;
  double t0 = 0; // départ de la boîte qui glisse
  PlHero(this.world);

  int get score => boxes.length - 1;
  double curX(double t) => world.xAt(score, boxes.last.x, t - t0);

  /// Pose la boîte à l'instant [t] ; faux si elle rate la pile
  bool drop(double t) {
    if (dead || t - t0 < 0.08) return true; // double appui
    final i = score, p = boxes.last, x = curX(t), w = p.w, n = i + 1, y = n * kPlBox;
    final d = x - p.x;
    fx.removeWhere((f) => t - f.t0 > 2);
    if (d.abs() <= _kTol) {
      combo++;
      perfect++;
      var nw = w, nx = p.x;
      if (combo >= 3 && w < kPlBase) {
        nw = min(kPlBase, w + _kGrow);
        nx = (nx - (nw - w) / 2).clamp(kPlX0 - kPlBase / 2 - 40, kPlX0 + kPlBase / 2 + 40 - nw).toDouble();
      }
      boxes.add(PlBox(nx, nw, n, at: t));
      final r = Random();
      fx.removeWhere((f) => f.text != null);
      fx.add(PlFx(t, nx + nw / 2, y + 92, text: combo > 1 ? '${plT('PARFAIT', 'PERFECT')} x$combo' : plT('PARFAIT', 'PERFECT')));
      fx.add(PlFx(t, 0, 0, bits: [for (var k = 0; k < 14; k++) (nx + r.nextDouble() * nw, y + r.nextDouble() * kPlBox, (r.nextDouble() - 0.5) * 160, 60 + r.nextDouble() * 120)]));
      onSfx?.call(combo >= 3 ? 'spring' : 'coin');
    } else {
      combo = 0;
      final l = max(x, p.x), r = min(x + w, p.x + w);
      if (r - l < 4) {
        dead = true;
        final dir = d > 0 ? 1.0 : -1.0;
        fx.add(PlFx(t, x, y, box: PlBox(x, w, n), vx: 30 * dir, vr: 1.5 * dir));
        onSfx?.call('hurt');
        return false;
      }
      double f(double z) => (z - x) / w;
      boxes.add(PlBox(l, r - l, n, a: f(l), b: f(r), at: t));
      fx.add(d > 0
          ? PlFx(t, r, y, box: PlBox(r, x + w - r, n, a: f(r)), vx: 45, vr: 2.2)
          : PlFx(t, x, y, box: PlBox(x, l - x, n, b: f(l)), vx: -45, vr: -2.2));
      onSfx?.call('stomp');
    }
    t0 = t;
    return true;
  }
}

String plT(String fr, String en) => t(fr, en);

/// Pile d'un autre joueur, reçue par le relais (6 dernières boîtes à chaque envoi)
class PlTrack {
  final String name;
  final int side;
  PlTrack(this.name, this.side);
  final Map<int, (double, double)> _b = {};
  int score = 0; // boîtes empilées (relais ou serveur, le plus grand des deux)
  int shown = 0; // boîtes connues par le relais
  bool dead = false;
  double t0 = 0; // dernière pose
  double _lastT = -1;

  /// [b] = [x, l, x, l…] × 10, de la boîte [n − k + 1] à la boîte [n]
  void add(double t, int n, List b, double last, bool d) {
    if (t < _lastT) return;
    _lastT = t;
    final k = b.length ~/ 2;
    for (var i = 0; i < k; i++) {
      _b[n - k + 1 + i] = ((b[2 * i] as num) / 10, (b[2 * i + 1] as num) / 10);
    }
    if (n > shown) shown = n;
    if (n > score) score = n;
    t0 = last;
    if (d) dead = true;
  }

  List<PlBox> get boxes {
    var p = (kPlX0 - kPlBase / 2, kPlBase);
    return [
      for (var i = 0; i <= max(shown, score); i++) () {
        p = _b[i] ?? p;
        return PlBox(p.$1, p.$2, i, at: i == shown ? t0 : -9);
      }()
    ];
  }

  bool get live => shown > 0 && shown == score && !dead;
}

/// Jaquettes de la partie : tirées de la collection du joueur, complétées au hasard
class PlCovers {
  static const _n = 36;
  final List<RcCard> cards = [];
  final List<ui.Image?> imgs = [];
  final Map<(int, int), TextPainter> _txt = {};
  bool _gone = false;

  PlCovers() {
    if (!Catalog.loaded) return;
    final r = Random();
    final mine = [
      for (final id in Game.i.owned.keys)
        if (Catalog.cards[id] case final c? when !c.isSaga) c
    ]..shuffle(r);
    cards.addAll(mine.take(_n));
    if (cards.length < _n) {
      final ids = {for (final c in cards) c.id};
      cards.addAll((Catalog.baseCards.where((c) => !ids.contains(c.id)).toList()..shuffle(r)).take(_n - cards.length));
    }
    imgs.addAll(List.filled(cards.length, null));
    for (var i = 0; i < cards.length; i++) {
      final s = ResizeImage(Catalog.image(cards[i]), width: 200).resolve(ImageConfiguration.empty);
      late final ImageStreamListener l;
      l = ImageStreamListener((info, _) {
        s.removeListener(l);
        if (_gone) return info.dispose();
        imgs[i] = info.image.clone();
        info.dispose();
      }, onError: (_, __) => s.removeListener(l));
      s.addListener(l);
    }
  }

  void dispose() {
    _gone = true;
    for (final i in imgs) {
      i?.dispose();
    }
    for (final p in _txt.values) {
      p.dispose();
    }
  }

  static const _pal = [Color(0xFF26317A), Color(0xFF0F5C4A), Color(0xFFC42B26), Color(0xFF1F5FA6), Color(0xFFC2376F), Color(0xFF343B48), Color(0xFF0B5A78), Color(0xFFB85A17), Color(0xFF4B2F73), Color(0xFF8A2F3A)];
  Color color(int n) => cards.isEmpty ? _pal[n % _pal.length] : _pal[(cards[n % cards.length].id.codeUnits.fold<int>(0, (a, b) => a * 31 + b) & 0xFFFF) % _pal.length];
  ui.Image? image(int n) => imgs.isEmpty ? null : imgs[n % imgs.length];

  /// Titre sur la tranche, à la taille qui tient dans [w] (gardé en mémoire)
  TextPainter? title(int n, double w) {
    if (cards.isEmpty) return null;
    final k = n % cards.length;
    final s = px(cards[k].title.toUpperCase());
    final z = (w / s.length).floor().clamp(7, 11);
    return _txt[(k, z)] ??= TextPainter(
        text: TextSpan(text: s, style: pixelStyle(size: z.toDouble(), color: const Color(0xFFFFF6E0), shadow: false)), textDirection: TextDirection.ltr, maxLines: 1)
      ..layout();
  }
}

/// Dessin du jeu : décor (magasin → toits → nuages → espace), pile, boîte qui glisse, effets, pile adverse en petit
class PlPainter extends CustomPainter {
  final PlWorld world;
  final PlCovers covers;
  final List<PlBox> boxes;
  final double cam, time;
  final double? curX; // boîte qui glisse
  final List<PlFx> fx;
  final List<(int, String, Color)> lines; // hauteur en boîtes, texte, couleur
  final PlTrack? rival;
  final int combo;
  PlPainter({required this.world, required this.covers, required this.boxes, required this.cam, required this.time, this.curX, this.fx = const [], this.lines = const [], this.rival, this.combo = 0});

  static const _sky = [
    (0.0, Color(0xFF4AA6BE), Color(0xFFF6BE78)),
    (420.0, Color(0xFF4AA0D6), Color(0xFFFFCE96)),
    (950.0, Color(0xFF2660B2), Color(0xFF8CCDEC)),
    (1500.0, Color(0xFF0A123A), Color(0xFF343C8C)),
    (2100.0, Color(0xFF040618), Color(0xFF121442)),
  ];
  static final List<(double, double, double, double)> _clouds = () {
    final r = Random(7);
    return [for (var i = 0; i < 14; i++) (r.nextDouble() * 360, 330.0 + i * 70, 0.7 + r.nextDouble() * 0.7, 6 + r.nextDouble() * 8)];
  }();
  static final List<(double, double, double)> _town = () {
    final r = Random(3);
    return [for (var i = 0; i < 12; i++) (i * 34.0 - 10, 60 + r.nextDouble() * 120, 28 + r.nextDouble() * 14)];
  }();
  static final List<Offset> _stars = () {
    final r = Random(5);
    return [for (var i = 0; i < 90; i++) Offset(r.nextDouble() * 360, r.nextDouble() * 560)];
  }();

  static final Map<(String, double, Color), TextPainter> _tp = {};
  static void _text(Canvas c, String s, Offset at, double size, Color col, {double align = 0.5}) {
    if (_tp.length > 200) _tp.clear();
    final p = _tp[(s, size, col)] ??= TextPainter(text: TextSpan(text: px(s), style: pixelStyle(size: size, color: col, shadow: true)), textDirection: TextDirection.ltr)..layout();
    p.paint(c, at - Offset(p.width * align, p.height / 2));
  }

  double _y(double h) => _ground - (h - cam);
  final _p = Paint();
  void _rect(Canvas c, double x, double y, double w, double h, Color col) => c.drawRect(Rect.fromLTWH(x, y, w, h), _p..color = col);
  static Path _poly(List<double> v) {
    final p = Path()..moveTo(v[0], v[1]);
    for (var i = 2; i < v.length; i += 2) {
      p.lineTo(v[i], v[i + 1]);
    }
    return p..close();
  }

  void _cover(Canvas c, int n, Rect dst, {double a = 0, double b = 1, bool full = false}) {
    final im = covers.image(n);
    if (im == null) {
      c.drawRect(dst, Paint()..color = Color.lerp(covers.color(n), Colors.white, 0.18)!);
      return;
    }
    final w = im.width.toDouble(), h = im.height.toDouble();
    // boîte à plat : bande de la jaquette au format 5:3 ; étagère : jaquette entière
    final ih = full ? h : min(h, w * 0.6), top = full ? 0.0 : (h - ih) * 0.35;
    c.drawImageRect(im, Rect.fromLTRB(a * w, top, b * w, top + ih), dst, Paint()..filterQuality = FilterQuality.medium);
  }

  /// Boîte posée à plat ; [y] = bas de la tranche à l'écran
  void _box(Canvas c, PlBox b, double x, double y, {bool top = true}) {
    final w = b.w, col = covers.color(b.n);
    if (top) {
      c.save();
      c.transform(Float64List.fromList([w / 200, 0, 0, 0, -_dx / 120, _dy / 120, 0, 0, 0, 0, 1, 0, x + _dx, y - kPlBox - _dy, 0, 1]));
      _cover(c, b.n, const Rect.fromLTWH(0, 0, 200, 120), a: b.a, b: b.b);
      c.drawRect(const Rect.fromLTWH(0, 0, 200, 120), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0x99FFF6E0));
      c.restore();
    }
    c.drawPath(_poly([x + w, y, x + w + _dx, y - _dy, x + w + _dx, y - _dy - kPlBox, x + w, y - kPlBox]), _p..color = Color.lerp(col, Colors.black, 0.45)!);
    _rect(c, x, y - kPlBox, w, kPlBox, col);
    _rect(c, x, y - kPlBox, w, 2, const Color(0x4DFFFFFF));
    _rect(c, x, y - 2, w, 2, const Color(0x4D000000));
    final mark = b.a < 0.02 && w > 26;
    if (mark) _rect(c, x + 5, y - kPlBox + 5, 6, kPlBox - 10, const Color(0xFFFFF6E0));
    if (w > 34) {
      final tp = covers.title(b.n, w - 24);
      if (tp != null) {
        c.save();
        c.clipRect(Rect.fromLTWH(x + 16, y - kPlBox, w - 20, kPlBox));
        tp.paint(c, Offset(x + 17, y - kPlBox / 2 - tp.height / 2 + 1));
        c.restore();
      }
    }
  }

  void _pile(Canvas c, List<PlBox> l, double Function(double) yOf, int from, int count, {bool pop = false}) {
    for (var i = max(0, from); i < min(l.length, from + count); i++) {
      final b = l[i], n = i + 1 < l.length ? l[i + 1] : null;
      final lift = pop ? max(0.0, 1 - (time - b.at) * 9) * 5 : 0.0;
      _box(c, b, b.x, yOf(i * kPlBox) - min(5.0, lift), top: n == null || n.x > b.x + 1 || n.x + n.w < b.x + b.w - 1);
    }
  }

  void _back(Canvas c) {
    var i = 0;
    while (i < _sky.length - 2 && cam > _sky[i + 1].$1) {
      i++;
    }
    final a = _sky[i], b = _sky[i + 1], k = ((cam - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
    const all = Rect.fromLTWH(0, 0, kPlW, kPlH);
    c.drawRect(all, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(a.$2, b.$2, k)!, Color.lerp(a.$3, b.$3, k)!]).createShader(all));
    final sa = ((cam - 900) / 500).clamp(0.0, 1.0);
    if (sa > 0) {
      for (var s = 0; s < _stars.length; s++) {
        final o = _stars[s], z = s % 3 == 0 ? 2.0 : 1.2;
        _rect(c, o.dx, (o.dy + cam * 0.08) % kPlH, z, z, Colors.white.withOpacity(sa * (0.5 + 0.5 * sin(time * 2 + o.dx))));
      }
    }
    if (cam > 1100) {
      final y = (cam - 1500) * 0.35 + 280;
      if (y < kPlH + 80) {
        c.drawCircle(Offset(80, y), 46, _p..color = const Color(0xFFF2B36B));
        c.drawCircle(Offset(92, y + 10), 34, _p..color = const Color(0x33783228));
        c.save();
        c.translate(80, y);
        c.rotate(-0.3);
        c.drawArc(const Rect.fromLTWH(-74, -14, 148, 28), -0.25, 3.65, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = const Color(0xFFFFE2B0));
        c.restore();
      }
    }
    final ty = kPlH - 40 + (cam - 330) * 0.5;
    if (ty < kPlH + 200 && cam > 60) {
      for (final (x, h, w) in _town) {
        _rect(c, x, ty - h, w, h + 300, const Color(0xFF2B6A80));
        for (var q = 0; q < h - 14; q += 16) {
          for (var z = 5; z < w - 6; z += 10) {
            if ((q * 7 + z * 3 + x.toInt()) % 5 < 2) _rect(c, x + z, ty - h + 8 + q, 4, 6, const Color(0xFFFFD98A));
          }
        }
      }
    }
    final ca = ((1500 - cam) / 400).clamp(0.0, 1.0);
    if (ca > 0) {
      _p.color = Colors.white.withOpacity(ca);
      for (final (x, h, s, v) in _clouds) {
        final y = _ground - (h - cam * 0.6) - 60;
        if (y < -40 || y > kPlH + 40) continue;
        final cx = (x + time * v) % 460 - 50;
        c.drawPath(
            Path()
              ..addOval(Rect.fromCircle(center: Offset(cx, y), radius: 16 * s))
              ..addOval(Rect.fromCircle(center: Offset(cx + 20 * s, y - 8 * s), radius: 20 * s))
              ..addOval(Rect.fromCircle(center: Offset(cx + 42 * s, y), radius: 15 * s))
              ..addRect(Rect.fromLTWH(cx, y, 42 * s, 16 * s)),
            _p);
      }
    }
    // le magasin
    final f = _y(0), r = f - 390;
    if (r > kPlH) return;
    _rect(c, 0, r, kPlW, 400, const Color(0xFF8A2F3A));
    _rect(c, 0, r - 16, kPlW, 16, const Color(0xFF5E1C28));
    _rect(c, 0, r - 22, kPlW, 6, const Color(0xFFC9A06A));
    for (var s = 0; s < 3; s++) {
      final y = f - 88 - s * 84;
      if (y - 60 > kPlH) continue;
      for (var j = 0; j < 11; j++) {
        _cover(c, s * 11 + j, Rect.fromLTWH(6.0 + j * 32, y - 42, 28, 42), full: true);
      }
      _rect(c, 0, y - 60, kPlW, 60, const Color(0x665E1C28));
      _rect(c, 0, y, kPlW, 7, const Color(0xFFC9A06A));
      _rect(c, 0, y + 7, kPlW, 5, const Color(0x40000000));
    }
    _rect(c, 90, r + 18, 180, 34, const Color(0xFFFFE9B8));
    final sign = _tp[('#${t('fr', 'en')}', 13.0, const Color(0xFFC42B26))] ??= TextPainter(
        text: TextSpan(text: px(t('JEUX RÉTRO', 'RETRO GAMES')), style: pixelStyle(size: 13, color: const Color(0xFFC42B26), shadow: false)), textDirection: TextDirection.ltr)
      ..layout();
    sign.paint(c, Offset(180 - sign.width / 2, r + 36 - sign.height / 2));
    _rect(c, 0, f - 14, kPlW, 16, const Color(0xFFD9AE74));
    _rect(c, 0, f + 2, kPlW, 260, const Color(0xFFA87642));
    for (var j = 0; j < 6; j++) {
      _rect(c, j * 68 + 6, f + 14, 4, 220, const Color(0xFF8A5C30));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / kPlW, size.height / kPlH);
    _back(canvas);
    for (final (h, s, col) in lines) {
      final y = _y((h + 1) * kPlBox);
      if (y < 20 || y > kPlH) continue;
      for (var x = 0.0; x < kPlW; x += 14) {
        _rect(canvas, x, y - 1, 8, 2, col.withOpacity(0.8));
      }
      _text(canvas, s, Offset(8, y - 10), 7, col, align: 0);
    }
    _pile(canvas, boxes, _y, (cam / kPlBox).floor() - 5, 30, pop: true);
    if (curX != null) {
      final p = boxes.last, y = _y(boxes.length * kPlBox), x = curX!;
      final l = max(x, p.x), r = min(x + p.w, p.x + p.w);
      if (r > l) canvas.drawPath(_poly([l, y, r, y, r + _dx, y - _dy, l + _dx, y - _dy]), _p..color = const Color(0x4D000000));
      _box(canvas, PlBox(x, p.w, boxes.length), x, y - 9);
    }
    for (final e in fx) {
      final d = time - e.t0;
      if (d < 0) continue;
      if (e.box != null && d < 1.6) {
        final b = e.box!;
        canvas.save();
        canvas.translate(e.x + b.w / 2 + e.vx * d, _y(e.y) - kPlBox / 2 + 450 * d * d);
        canvas.rotate(e.vr * d);
        _box(canvas, b, -b.w / 2, kPlBox / 2);
        canvas.restore();
      } else if (e.bits != null && d < 0.8) {
        for (final (k, (x, y, vx, vy)) in e.bits!.indexed) {
          _rect(canvas, x + vx * d - 2, _y(y + vy * d - 210 * d * d) - 2, 5, 5, (k.isEven ? const Color(0xFFFFC93C) : const Color(0xFFFFF6E0)).withOpacity(1 - d / 0.8));
        }
      } else if (e.text != null && d < 1.1) {
        _text(canvas, e.text!, Offset(e.x.clamp(90, kPlW - 90), _y(e.y) - d * 30), 13, const Color(0xFFFFC93C));
      }
    }
    if (combo >= 2) _text(canvas, combo >= 3 ? t('LA PILE S\'ÉLARGIT', 'PILE GETS WIDER') : t('ENCORE 1 !', '1 MORE!'), const Offset(12, 18), 8, const Color(0xFFFFF6E0), align: 0);
    final rv = rival;
    if (rv != null) {
      const box = Rect.fromLTWH(264, 8, 88, 128);
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(10)), _p..color = const Color(0xE6082A30));
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(box.deflate(3), const Radius.circular(8)));
      canvas.drawRect(box, _p..color = const Color(0xFF2B7F92));
      final l = rv.boxes, c2 = max(0.0, (l.length - 5) * kPlBox);
      canvas.translate(box.center.dx - kPlX0 * 0.32 - 3, box.bottom - 12);
      canvas.scale(0.32);
      _pile(canvas, l, (h) => -(h - c2), (c2 / kPlBox).floor() - 2, 12);
      canvas.restore();
      _text(canvas, '${rv.score}', Offset(box.center.dx, 26), 15, rv.dead ? const Color(0xFFFF8A8C) : const Color(0xFFFFF6E0));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PlPainter old) => true;
}
