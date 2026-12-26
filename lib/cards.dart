import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'game.dart';
import 'sagas.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Modèle de carte unique (toutes consoles) : cadre de la couleur de la rareté,
// jaquette entière (jamais recadrée) sur fond flouté, reflet holo qui suit
// l'inclinaison du téléphone, silhouette pour les cartes non possédées.
// ═══════════════════════════════════════════════════════════════════════════

/// Inclinaison du téléphone (-1..1 sur chaque axe), lissée. Un seul capteur pour toutes les cartes.
class Tilt {
  Tilt._();
  static final value = ValueNotifier<Offset>(Offset.zero);
  static StreamSubscription<AccelerometerEvent>? _sub;
  static int _users = 0;
  static Offset? _base; // position « à plat » : celle du téléphone à l'ouverture

  /// Gyroscope activé (réglage du profil, mémorisé).
  static bool enabled = false;
  static const _kPref = 'rc_gyro2'; // nouvelle clé : désactivé par défaut pour tous

  static Future<void> loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      enabled = prefs.getBool(_kPref) ?? false;
    } catch (_) {}
  }

  static Future<void> setEnabled(bool v) async {
    enabled = v;
    if (!v) {
      _stop();
      value.value = Offset.zero;
    } else if (_users > 0) {
      _start();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPref, v);
    } catch (_) {}
  }

  static void acquire() {
    _users++;
    if (enabled && _sub == null) _start();
  }

  static void release() {
    _users = max(0, _users - 1);
    if (_users == 0) _stop();
  }

  static void _start() {
    _base = null;
    value.value = Offset.zero;
    try {
      _sub = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen((e) {
        final raw = Offset(-e.x, e.y);
        // 1re mesure = référence : la carte s'affiche bien à plat, quelle que soit la tenue du téléphone
        final base = _base ??= raw;
        // la référence suit lentement la tenue (si on change de position, la carte se recentre)
        _base = Offset(base.dx + (raw.dx - base.dx) * 0.004, base.dy + (raw.dy - base.dy) * 0.004);
        final target = Offset(((raw.dx - base.dx) / 3.2).clamp(-1.0, 1.0), ((raw.dy - base.dy) / 3.2).clamp(-1.0, 1.0));
        final v = value.value;
        value.value = Offset(v.dx + (target.dx - v.dx) * 0.25, v.dy + (target.dy - v.dy) * 0.25);
      }, onError: (_) {});
    } catch (_) {}
  }

  static void _stop() {
    _sub?.cancel();
    _sub = null;
  }
}

/// Active le capteur d'inclinaison tant que le widget est affiché.
class TiltScope extends StatefulWidget {
  final Widget child;
  const TiltScope({super.key, required this.child});
  @override
  State<TiltScope> createState() => _TiltScopeState();
}

class _TiltScopeState extends State<TiltScope> {
  @override
  void initState() {
    super.initState();
    Tilt.acquire();
  }

  @override
  void dispose() {
    Tilt.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Carte face visible.
class CardView extends StatelessWidget {
  final RcCard card;
  final int finish;
  final bool owned;
  final bool tilt3d; // la carte entière s'incline avec le téléphone (grande carte)
  final Offset? manualTilt; // inclinaison au doigt (prioritaire sur le capteur)
  const CardView({super.key, required this.card, this.finish = 0, this.owned = true, this.tilt3d = false, this.manualTilt});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 5 / 7,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final face = _face(context, w);
        if (!tilt3d) return face;
        return ValueListenableBuilder<Offset>(
          valueListenable: Tilt.value,
          builder: (_, tl, child) {
            final o = manualTilt ?? tl;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(o.dx * 0.5)
                ..rotateX(-o.dy * 0.5),
              child: child,
            );
          },
          child: face,
        );
      }),
    );
  }

  Widget _face(BuildContext context, double w) {
    final r = card.rarity;
    final sys = Catalog.system(card.sys);
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final small = w < 140;
    final img = Catalog.image(card);
    final cacheW = (w * dpr).round().clamp(64, 900);
    final small3 = ResizeImage.resizeIfNeeded((cacheW / 3).round().clamp(32, 300), null, img);
    // carte de saga : cadre holographique avec halo
    if (card.isSaga) {
      return SagaFace(card: card, width: w, cover: ResizeImage.resizeIfNeeded(cacheW, null, img), owned: owned, manualTilt: manualTilt);
    }
    // séries Pokémon / Dessins animés : l'image occupe toute la carte, sans cadre ni ornement
    if (isSeriesSys(card.sys)) {
      // brillante : Pokémon et Dessins animés en rareté 4, Dragon Ball en holo (rareté 4)
      final shiny = finish > 0 && card.rarity >= 4;
      final rr = BorderRadius.circular(w * 0.05);
      final face = ClipRRect(
        borderRadius: rr,
        child: owned
            ? Stack(fit: StackFit.expand, children: [
                Image(
                    image: ResizeImage.resizeIfNeeded(cacheW, null, img),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, __, ___) => Container(
                        color: const Color(0xFF11131D),
                        child: Icon(Icons.image_not_supported, color: Colors.white24, size: w * 0.2))),
                // Pokémon : seulement « brillante » (pas de dorée) et seulement en rareté 4 : reflet holographique + étoiles
                if (shiny)
                  Positioned.fill(child: IgnorePointer(child: HoloSheen(gold: false, manualTilt: manualTilt))),
                if (shiny)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CardSparkle(
                        color: const Color(0xFFE6DDFF),
                        stars: small ? 4 : 9,
                        seed: card.id.hashCode,
                      ),
                    ),
                  ),
              ])
            : Container(
                color: const Color(0xFF26262C),
                alignment: Alignment.center,
                child: Text('?', style: TextStyle(color: Colors.white24, fontSize: w * 0.28, fontWeight: FontWeight.w900))),
      );
      if (card.sys == 'pk') return face;
      // Dessins animés et Dragon Ball : petit contour argenté sur la face avant (doré en rareté 4)
      return DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: rr,
          border: Border.all(
              color: card.rarity >= 4 ? const Color(0xFFF2C14E) : const Color(0xFFB8C2CC), width: max(1.0, w * 0.018)),
        ),
        child: face,
      );
    }
    // série Platine (finition 4, consoles finies à 100 %) : plaque de platine brossé, même look pour toutes les raretés
    if (finish == 4) {
      return PlatineFace(
          card: card,
          width: w,
          owned: owned,
          cover: ResizeImage.resizeIfNeeded(cacheW, null, img),
          backdrop: small3,
          manualTilt: manualTilt);
    }
    // full art (épiques et légendaires) : un tout autre modèle de carte
    if (owned && finish == 3) {
      return FullArtFace(
          card: card,
          width: w,
          cover: ResizeImage.resizeIfNeeded(cacheW, null, img),
          backdrop: ResizeImage.resizeIfNeeded((cacheW / 10).round().clamp(16, 96), null, img),
          manualTilt: manualTilt);
    }

    Widget picture = Image(
        image: ResizeImage.resizeIfNeeded(cacheW, null, img),
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(Icons.image_not_supported, color: Colors.white24, size: w * 0.2));
    if (!owned) {
      picture = Stack(alignment: Alignment.center, children: [
        Opacity(
          opacity: 0.9,
          child: ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF26262C), BlendMode.srcATop), child: picture),
        ),
        Text('?', style: TextStyle(color: Colors.white24, fontSize: w * 0.28, fontWeight: FontWeight.w900)),
      ]);
    }

    final background = owned
        ? (small
            ? Opacity(
                opacity: 0.35,
                child: Image(image: small3, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
              )
            : ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Opacity(
                  opacity: 0.55,
                  child: Image(image: small3, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
                ),
              ))
        : const SizedBox();

    final fs = w / 190; // échelle du texte
    final rad = w * 0.075;
    final frameW = max(3.0, w * 0.045);
    // Cadre : dégradé métallique de la rareté ; arc-en-ciel (brillante) ; or (dorée) ; gris (non possédée)
    final List<Color> frame = !owned
        ? const [Color(0xFF5A5A63), Color(0xFF2E2E36), Color(0xFF4A4A52), Color(0xFF26262C), Color(0xFF5A5A63)]
        : finish == 2
            ? const [Color(0xFFFFF3B0), Color(0xFFD4A017), Color(0xFFFFE082), Color(0xFF8C6A0E), Color(0xFFFFF3B0)]
            : finish == 1
                ? const [Color(0xFFFF8A80), Color(0xFFFFD180), Color(0xFFCCFF90), Color(0xFF80D8FF), Color(0xFFB388FF), Color(0xFFFF8A80)]
                : [kRarityLight[r], kRarityColor[r], kRarityDark[r], kRarityColor[r], kRarityLight[r]];
    final gem = !owned ? const Color(0xFF6A6A72) : (finish == 2 ? const Color(0xFFFFD54F) : kRarityColor[r]);
    final gemLight = !owned ? const Color(0xFF8A8A92) : (finish == 2 ? const Color(0xFFFFF3B0) : kRarityLight[r]);
    final Gradient gradient = finish == 1 && owned
        ? SweepGradient(colors: frame)
        : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: frame);

    Widget diamond(double size, Color c) => Transform.rotate(
          angle: pi / 4,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: c, border: Border.all(color: Colors.black54, width: max(0.6, size * 0.12))),
          ),
        );

    final inner = Container(
      decoration: BoxDecoration(
        color: const Color(0xFF11131D),
        borderRadius: BorderRadius.circular(max(2.0, rad - frameW * 0.7)),
        border: Border.all(color: Colors.black.withOpacity(0.7), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // bandeau du haut façon étiquette de cartouche
        Container(
          height: max(9.0, w * 0.11),
          padding: EdgeInsets.only(left: w * 0.035),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [gem.withOpacity(0.55), gem.withOpacity(0.08)]),
          ),
          child: Row(children: [
            Expanded(
              child: Text((sys?.short ?? card.sys).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 8.5 * fs, fontWeight: FontWeight.w800, letterSpacing: 0.8 * fs)),
            ),
            Container(
              height: double.infinity,
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: w * 0.03),
              color: gem,
              child: Text('#${card.num.toString().padLeft(3, '0')}',
                  style: TextStyle(color: const Color(0xFF11131D), fontSize: 9 * fs, fontWeight: FontWeight.w900)),
            ),
          ]),
        ),
        // fenêtre de la jaquette
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(w * 0.03, w * 0.03, w * 0.03, w * 0.02),
            child: Container(
              decoration: BoxDecoration(
                color: owned ? kRarityDark[r] : const Color(0xFF1B1B22),
                borderRadius: BorderRadius.circular(w * 0.025),
                border: Border.all(color: gem.withOpacity(0.55), width: max(1.0, w * 0.008)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(fit: StackFit.expand, children: [
                background,
                Padding(padding: EdgeInsets.all(w * 0.03), child: picture),
              ]),
            ),
          ),
        ),
        // titre
        Container(
          margin: EdgeInsets.symmetric(horizontal: w * 0.03),
          padding: EdgeInsets.symmetric(horizontal: w * 0.025, vertical: w * 0.012),
          decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), borderRadius: BorderRadius.circular(w * 0.02)),
          child: _CardTitle(owned ? card.title : '???', TextStyle(color: Colors.white, fontSize: 12.5 * fs, fontWeight: FontWeight.w800)),
        ),
        // pied : année + rareté écrite + gemmes + finition
        Padding(
          padding: EdgeInsets.fromLTRB(w * 0.04, w * 0.018, w * 0.035, w * 0.03),
          child: Row(children: [
            Text(owned ? '${card.year ?? ''}' : '',
                style: TextStyle(color: Colors.white54, fontSize: 9.5 * fs, fontWeight: FontWeight.w600)),
            SizedBox(width: w * 0.03),
            const Spacer(),
            if (owned)
              Flexible(
                flex: 6,
                child: Container(
                  padding: EdgeInsets.fromLTRB(w * 0.03, w * 0.008, w * 0.025, w * 0.008),
                  decoration: BoxDecoration(
                    color: finish == 2 ? const Color(0xFF5A4206) : kRarityDark[r],
                    borderRadius: BorderRadius.circular(w * 0.025),
                    border: Border.all(color: gem.withOpacity(0.7), width: max(0.6, w * 0.005)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                      child: Text(
                        rarityName(r) + (finish == 1 ? ' ✦' : finish == 2 ? ' ★' : ''),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: gemLight, fontSize: 9 * fs, fontWeight: FontWeight.w800),
                      ),
                    ),
                    SizedBox(width: w * 0.02),
                    for (var i = 0; i <= r; i++)
                      Padding(
                        padding: EdgeInsets.only(left: w * 0.008),
                        child: diamond(max(3.0, w * 0.028), gemLight),
                      ),
                  ]),
                ),
              )
            else
              for (var i = 0; i <= r; i++)
                Padding(
                  padding: EdgeInsets.only(left: w * 0.012),
                  child: diamond(max(3.0, w * 0.03), const Color(0xFF3A3A42)),
                ),
          ]),
        ),
      ]),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(rad),
        boxShadow: [
          if (!small) BoxShadow(color: Colors.black.withOpacity(0.55), offset: Offset(0, w * 0.025), blurRadius: w * 0.03),
          if (owned && r >= 3 && !small) BoxShadow(color: gem.withOpacity(0.45), blurRadius: w * 0.09),
        ],
      ),
      child: Stack(children: [
        Padding(padding: EdgeInsets.all(frameW), child: inner),
        // reflet sur le cadre (bord supérieur)
        Positioned(
          left: rad,
          right: rad,
          top: frameW * 0.25,
          height: max(1.0, frameW * 0.3),
          child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(color: Colors.white.withOpacity(owned ? 0.45 : 0.15), borderRadius: BorderRadius.circular(2)))),
        ),
        // ornements en losange aux quatre coins
        if (!small) ...[
          Positioned(left: frameW * 0.2, top: frameW * 0.2, child: diamond(frameW * 1.2, frame.first)),
          Positioned(right: frameW * 0.2, top: frameW * 0.2, child: diamond(frameW * 1.2, frame.first)),
          Positioned(left: frameW * 0.2, bottom: frameW * 0.2, child: diamond(frameW * 1.2, frame.first)),
          Positioned(right: frameW * 0.2, bottom: frameW * 0.2, child: diamond(frameW * 1.2, frame.first)),
        ],
        if (owned && finish > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(borderRadius: BorderRadius.circular(rad), child: HoloSheen(gold: finish == 2, manualTilt: manualTilt)),
            ),
          ),
        // cartes animées : légendaires, dorées, épiques brillantes
        if (owned && (r == 4 || finish == 2 || (r == 3 && finish == 1)))
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(rad),
                child: CardSparkle(
                  color: finish == 2 ? const Color(0xFFFFE9A0) : (r == 4 ? const Color(0xFFFFD27A) : const Color(0xFFE6DDFF)),
                  stars: small ? 4 : 9,
                  seed: card.id.hashCode,
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Animation des cartes rares : un éclat lumineux traverse la carte et des
/// étoiles scintillent.
class CardSparkle extends StatefulWidget {
  final Color color;
  final int stars, seed;
  final bool sweep; // éclat diagonal (faux sur une forme non rectangulaire)
  const CardSparkle({super.key, required this.color, this.stars = 8, this.seed = 0, this.sweep = true});
  @override
  State<CardSparkle> createState() => _CardSparkleState();
}

class _CardSparkleState extends State<CardSparkle> with SingleTickerProviderStateMixin {
  late final AnimationController ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: CustomPaint(painter: _SparklePainter(ctl, widget.color, widget.stars, widget.seed, widget.sweep), child: const SizedBox.expand()));
}

class _SparklePainter extends CustomPainter {
  final Animation<double> anim;
  final Color color;
  final int stars, seed;
  final bool sweep;
  _SparklePainter(this.anim, this.color, this.stars, this.seed, this.sweep) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final v = anim.value;
    final w = size.width, h = size.height;
    // éclat diagonal pendant le premier tiers du cycle
    if (sweep && v < 0.35) {
      final p = v / 0.35;
      final x = -w * 0.6 + p * w * 2.2;
      final band = Path()
        ..moveTo(x, 0)
        ..lineTo(x + w * 0.22, 0)
        ..lineTo(x + w * 0.22 - h * 0.45, h)
        ..lineTo(x - h * 0.45, h)
        ..close();
      final fade = sin(p * pi);
      canvas.drawPath(
        band,
        Paint()
          ..shader = LinearGradient(colors: [
            color.withOpacity(0),
            color.withOpacity(0.38 * fade),
            Colors.white.withOpacity(0.55 * fade),
            color.withOpacity(0.38 * fade),
            color.withOpacity(0),
          ]).createShader(Rect.fromLTWH(x - h * 0.45, 0, w * 0.22 + h * 0.45, h))
          ..blendMode = BlendMode.plus,
      );
    }
    // étoiles qui scintillent
    final rnd = Random(seed);
    final paint = Paint()..blendMode = BlendMode.plus;
    for (var i = 0; i < stars; i++) {
      final px = 0.08 + rnd.nextDouble() * 0.84, py = 0.08 + rnd.nextDouble() * 0.84;
      final phase = rnd.nextDouble();
      final a = pow(max(0.0, sin(2 * pi * (v * 2 + phase))), 4).toDouble();
      if (a < 0.02) continue;
      final c = Offset(px * w, py * h);
      final s = w * (0.035 + rnd.nextDouble() * 0.03) * (0.6 + 0.4 * a);
      paint.color = color.withOpacity(0.9 * a);
      final star = Path()
        ..moveTo(c.dx, c.dy - s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s)
        ..close();
      canvas.drawPath(star, paint);
      canvas.drawCircle(c, s * 0.18, Paint()..color = Colors.white.withOpacity(0.9 * a));
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) => old.color != color || old.stars != stars || old.seed != seed;
}

/// Reflet arc-en-ciel (brillante) ou doré, qui glisse selon l'inclinaison.
class HoloSheen extends StatelessWidget {
  final bool gold;
  final Offset? manualTilt;
  const HoloSheen({super.key, this.gold = false, this.manualTilt});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Offset>(
      valueListenable: Tilt.value,
      builder: (_, tl, __) {
        final o = manualTilt ?? tl;
        final shift = (o.dx + o.dy) * 0.9;
        // bande de reflet étroite, mélangée en « overlay » : elle avive la
        // jaquette au lieu de poser un voile laiteux sur toute la carte
        final c = 0.5 + shift * 0.7;
        final stops = [for (final d in const [-0.32, -0.16, 0.0, 0.16, 0.32]) (c + d).clamp(0.0, 1.0)];
        final colors = gold
            ? const [Color(0x00FFE082), Color(0x88FFE082), Color(0xBBFFF8E1), Color(0x88FFB300), Color(0x00FFB300)]
            : const [Color(0x0085B7EB), Color(0x8885B7EB), Color(0xAAFFFFFF), Color(0x88ED93B1), Color(0x00FAC775)];
        return DecoratedBox(
          decoration: BoxDecoration(
            backgroundBlendMode: BlendMode.overlay,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
              stops: stops,
            ),
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Full art (finition 3) : l'écran du jeu en décor, la jaquette dans un cadre
// doré à sa forme (large, carrée ou haute), plaque gravée avec le titre.
// Fixe : seul le brillant (prisme sur la jaquette et le décor, or du cadre)
// suit l'inclinaison du téléphone ou du doigt.
// ═══════════════════════════════════════════════════════════════════════════

const _kGold = [Color(0xFF8A6420), Color(0xFFFFE08A), Color(0xFFB8862E), Color(0xFFFFF3C4), Color(0xFF7A5518)];

/// Carte de la série Platine : plaque de platine brossé, logo de la console gravé en tête,
/// jaquette dans un cadre platine, 5 gemmes dorées (look légendaire pour toutes), reflet qui suit l'inclinaison.
/// Effet de profondeur : le panneau est en creux, la jaquette, le logo et le pied flottent au-dessus et se
/// décalent avec l'inclinaison (téléphone ou doigt) ; sans inclinaison, lent mouvement circulaire.
class PlatineFace extends StatefulWidget {
  final RcCard card;
  final double width;
  final bool owned;
  final ImageProvider cover, backdrop;
  final Offset? manualTilt;
  const PlatineFace(
      {super.key, required this.card, required this.width, required this.owned, required this.cover, required this.backdrop, this.manualTilt});

  static const pt1 = Color(0xFFF4F6F9), pt2 = Color(0xFFC3C9D2), pt3 = Color(0xFF8B94A1), pt4 = Color(0xFF5D6571);
  static const _grey = ColorFilter.matrix([
    0.33, 0.59, 0.11, 0, 40, //
    0.33, 0.59, 0.11, 0, 40,
    0.33, 0.59, 0.11, 0, 40,
    0, 0, 0, 0.9, 0,
  ]);

  @override
  State<PlatineFace> createState() => _PlatineFaceState();
}

class _PlatineFaceState extends State<PlatineFace> with SingleTickerProviderStateMixin {
  // mouvement « au repos » (gyroscope coupé, pas de doigt) : un tour en 7 s
  late final AnimationController idle = AnimationController(vsync: this, duration: const Duration(seconds: 7));

  @override
  void initState() {
    super.initState();
    if (widget.owned) idle.repeat();
  }

  @override
  void didUpdateWidget(PlatineFace old) {
    super.didUpdateWidget(old);
    if (widget.owned && !idle.isAnimating) idle.repeat();
    if (!widget.owned && idle.isAnimating) idle.stop();
  }

  @override
  void dispose() {
    idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([idle, Tilt.value]),
        builder: (context, _) {
          var o = widget.manualTilt ?? Tilt.value.value;
          if (!widget.owned) {
            o = Offset.zero;
          } else if (o.distance < 0.03) {
            final a = idle.value * 2 * pi;
            o = Offset(cos(a) * 0.45, sin(a) * 0.3);
          }
          o = Offset(o.dx.clamp(-1.0, 1.0), o.dy.clamp(-1.0, 1.0));
          return _face(o);
        },
      );

  Widget _face(Offset o) {
    final card = widget.card, owned = widget.owned, cover = widget.cover, backdrop = widget.backdrop, manualTilt = widget.manualTilt;
    const pt1 = PlatineFace.pt1, pt2 = PlatineFace.pt2, pt3 = PlatineFace.pt3, pt4 = PlatineFace.pt4, _grey = PlatineFace._grey;
    final w = widget.width;
    final small = w < 120;
    final rad = w * 0.075;
    final img = Image(
        image: cover,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(Icons.image_not_supported, color: Colors.white24, size: w * 0.2));
    final plate = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(rad),
        gradient: owned
            ? LinearGradient(
                begin: Alignment(-1 + o.dx * 0.35, -1),
                end: Alignment(1 + o.dx * 0.35, 1),
                colors: const [pt1, pt3, pt2, pt1, pt4, pt2, pt1],
                stops: [0, 0.18 + o.dy * 0.06, 0.36, 0.5 + o.dx * 0.08, 0.66, 0.84 - o.dy * 0.06, 1])
            : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6B7079), Color(0xFF3A3E46), Color(0xFF575C65), Color(0xFF2E3138)]),
        boxShadow: [BoxShadow(color: const Color(0x88000000), blurRadius: 10, offset: Offset(-o.dx * 4, 4 - o.dy * 3))],
      ),
      // bord en relief : lumière en haut à gauche (suit l'inclinaison), ombre en bas à droite
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(rad),
        border: Border.all(color: const Color(0x33FFFFFF)),
        gradient: owned
            ? LinearGradient(
                begin: Alignment(-1 + o.dx * 0.5, -1 + o.dy * 0.5),
                end: Alignment(1 + o.dx * 0.5, 1 + o.dy * 0.5),
                colors: const [Color(0x22FFFFFF), Color(0x00FFFFFF), Color(0x00000000), Color(0x26000000)],
                stops: const [0, 0.3, 0.7, 1])
            : null,
      ),
      padding: EdgeInsets.all(w * 0.05),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(max(2.0, rad * 0.6)),
          gradient: RadialGradient(center: Alignment(-o.dx * 0.7, -1 - o.dy * 0.5), radius: 1.3, colors: const [Color(0xFF2E3542), Color(0xFF0C0E13)]),
          border: Border.all(color: const Color(0x66FFFFFF), width: max(0.6, w * 0.007)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // logo de la console, gravé (gris clair)
          Container(
            height: w * 0.15,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: w * 0.1, vertical: w * 0.035),
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x18FFFFFF), Color(0x00FFFFFF)]),
              border: Border(bottom: BorderSide(color: Color(0x22FFFFFF))),
            ),
            child: Transform.translate(
              offset: o * w * 0.022,
              child: Opacity(
                opacity: owned ? 0.92 : 0.4,
                child: owned
                    ? Stack(alignment: Alignment.center, children: [
                        // gravure : ombre en bas, lumière en haut
                        Transform.translate(
                            offset: Offset(0, max(0.8, w * 0.006)),
                            child: ColorFiltered(
                                colorFilter: const ColorFilter.mode(Color(0xCC000000), BlendMode.srcIn),
                                child: ConsoleLogo(card.sys, height: w * 0.08, board: false))),
                        Transform.translate(
                            offset: Offset(0, -max(0.5, w * 0.004)),
                            child: ColorFiltered(
                                colorFilter: const ColorFilter.mode(Color(0x55FFFFFF), BlendMode.srcIn),
                                child: ConsoleLogo(card.sys, height: w * 0.08, board: false))),
                        ColorFiltered(colorFilter: _grey, child: ConsoleLogo(card.sys, height: w * 0.08, board: false)),
                      ])
                    : ColorFiltered(colorFilter: _grey, child: ConsoleLogo(card.sys, height: w * 0.08, board: false)),
              ),
            ),
          ),
          // jaquette dans son cadre platine
          Expanded(
            child: Transform.translate(
             offset: o * w * 0.038,
             child: Container(
              margin: EdgeInsets.fromLTRB(w * 0.07, w * 0.055, w * 0.07, 0),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0B0F),
                borderRadius: BorderRadius.circular(w * 0.03),
                border: Border.all(color: owned ? const Color(0xFFC9CFD8) : const Color(0xFF4A4F58), width: max(1.0, w * 0.01)),
                // ombre portée sur le fond en creux : à l'opposé de l'inclinaison, la jaquette « flotte »
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xCC000000),
                      blurRadius: w * 0.07,
                      spreadRadius: w * 0.005,
                      offset: Offset(-o.dx * w * 0.06, w * 0.03 - o.dy * w * 0.05)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(fit: StackFit.expand, children: [
                if (owned)
                  Opacity(
                    opacity: 0.45,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Image(image: backdrop, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.all(w * 0.02),
                  child: owned
                      ? Transform.translate(offset: o * w * 0.014, child: img)
                      : Stack(alignment: Alignment.center, children: [
                          Opacity(
                            opacity: 0.8,
                            child: ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF22252C), BlendMode.srcATop), child: img),
                          ),
                          Text('?', style: TextStyle(color: Colors.white24, fontSize: w * 0.26, fontWeight: FontWeight.w900)),
                        ]),
                ),
              ]),
             ),
            ),
          ),
          // titre + numéro, gemmes dorées, PLATINE
          Padding(
            padding: EdgeInsets.fromLTRB(w * 0.06, w * 0.04, w * 0.06, w * 0.045),
            child: Transform.translate(
             offset: o * w * 0.012,
             child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (!small)
                Text(owned ? card.title : '???',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: const Color(0xFFF1F3F6),
                        fontSize: w * 0.066,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        shadows: const [Shadow(color: Colors.black, offset: Offset(0, 1))])),
              SizedBox(height: small ? 0 : w * 0.03),
              Row(mainAxisAlignment: small ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween, children: [
                if (!small) Text('#${card.num.toString().padLeft(3, '0')}', style: TextStyle(color: pt2, fontSize: w * 0.048, fontWeight: FontWeight.w700)),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < 5; i++)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: w * 0.012),
                      child: Transform.rotate(
                        angle: pi / 4,
                        child: Container(
                          width: w * 0.04,
                          height: w * 0.04,
                          decoration: BoxDecoration(
                            gradient: owned
                                ? const RadialGradient(center: Alignment(-0.4, -0.4), colors: [Colors.white, Color(0xFFEF9F27), Color(0xFF412402)], stops: [0, 0.55, 1])
                                : null,
                            color: owned ? null : const Color(0xFF3A3F4A),
                            border: Border.all(color: owned ? const Color(0xCCFFFFFF) : const Color(0x33FFFFFF), width: max(0.5, w * 0.004)),
                            boxShadow: owned ? [BoxShadow(color: const Color(0xFFEF9F27).withOpacity(0.7), blurRadius: w * 0.025)] : null,
                          ),
                        ),
                      ),
                    ),
                ]),
                if (!small)
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (b) => LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: const [Colors.white, pt2, pt1, pt3],
                      stops: [0, 0.45 + o.dy * 0.1, 0.55 + o.dy * 0.1, 1],
                    ).createShader(b),
                    child: Text('PLATINE', style: GoogleFonts.pressStart2p(fontSize: w * 0.026, color: Colors.white)),
                  ),
              ]),
            ]),
           ),
          ),
        ]),
      ),
    );
    return Stack(fit: StackFit.expand, children: [
      plate,
      if (owned) ...[
        // brossé : fines rayures du métal sur le cadre (dessinées une fois)
        Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _BrushedPainter(rad, card.id.hashCode))))),
        // biseau : arête claire du côté de la lumière, sombre de l'autre
        Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _BevelPainter(rad, w * 0.05, o)))),
        // point de lumière qui glisse sur le métal avec l'inclinaison
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(rad),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  backgroundBlendMode: BlendMode.softLight,
                  gradient: RadialGradient(
                    center: Alignment(-0.6 - o.dx * 0.9, -0.7 - o.dy * 0.9),
                    radius: 0.9,
                    colors: const [Color(0xCCFFFFFF), Color(0x33FFFFFF), Color(0x00FFFFFF)],
                    stops: const [0, 0.35, 1],
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(borderRadius: BorderRadius.circular(rad), child: _PlatineSheen(manualTilt: manualTilt)),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(child: CardSparkle(color: Colors.white, stars: small ? 3 : 6, seed: card.id.hashCode ^ 0x9A7)),
        ),
      ],
    ]);
  }
}

/// Métal brossé : rayures fines et irrégulières (claires et sombres), seulement sur le cadre
class _BrushedPainter extends CustomPainter {
  final double rad;
  final int seed;
  _BrushedPainter(this.rad, this.seed);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(rad)));
    final inner = Rect.fromLTWH(size.width * 0.05, size.width * 0.05, size.width * 0.9, size.height - size.width * 0.1);
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(inner));
    final rnd = Random(seed);
    final p = Paint()..strokeWidth = 0.6;
    // rayures légèrement penchées, de longueur et d'intensité variables
    for (var x = -size.height * 0.05; x < size.width + size.height * 0.05; x += 0.9 + rnd.nextDouble() * 1.4) {
      final light = rnd.nextBool();
      p.color = (light ? Colors.white : Colors.black).withOpacity(0.04 + rnd.nextDouble() * (light ? 0.12 : 0.09));
      final y0 = rnd.nextDouble() < 0.25 ? rnd.nextDouble() * size.height * 0.6 : 0.0;
      final y1 = rnd.nextDouble() < 0.25 ? size.height * (0.4 + rnd.nextDouble() * 0.6) : size.height;
      canvas.drawLine(Offset(x + y0 * 0.03, y0), Offset(x + y1 * 0.03, y1), p);
    }
  }

  @override
  bool shouldRepaint(_BrushedPainter old) => old.rad != rad || old.seed != seed;
}

/// Biseau du cadre : arête du bord et du panneau, éclairée selon l'inclinaison
class _BevelPainter extends CustomPainter {
  final double rad, inset;
  final Offset o;
  _BevelPainter(this.rad, this.inset, this.o);
  @override
  void paint(Canvas canvas, Size size) {
    final lightA = Alignment(-1 - o.dx * 0.6, -1 - o.dy * 0.6), darkA = Alignment(1 - o.dx * 0.6, 1 - o.dy * 0.6);
    Paint edge(Rect r, double sw, bool inverted) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..shader = LinearGradient(
        begin: lightA,
        end: darkA,
        colors: inverted
            ? const [Color(0x88000000), Color(0x00000000), Color(0x00FFFFFF), Color(0x99FFFFFF)]
            : const [Color(0xDDFFFFFF), Color(0x00FFFFFF), Color(0x00000000), Color(0x99000000)],
        stops: const [0, 0.45, 0.55, 1],
      ).createShader(r);
    final outer = (Offset.zero & size).deflate(0.8);
    canvas.drawRRect(RRect.fromRectAndRadius(outer, Radius.circular(rad)), edge(outer, max(1.2, size.width * 0.012), false));
    // bord du panneau en creux : éclairage inversé
    final inner = Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2).inflate(0.6);
    canvas.drawRRect(RRect.fromRectAndRadius(inner, Radius.circular(max(2.0, rad * 0.6))), edge(inner, max(1.0, size.width * 0.009), true));
  }

  @override
  bool shouldRepaint(_BevelPainter old) => old.o != o || old.rad != rad || old.inset != inset;
}

/// Reflet du platine : bande blanche bleutée qui suit l'inclinaison (ou passe seule de temps en temps)
class _PlatineSheen extends StatefulWidget {
  final Offset? manualTilt;
  const _PlatineSheen({this.manualTilt});
  @override
  State<_PlatineSheen> createState() => _PlatineSheenState();
}

class _PlatineSheenState extends State<_PlatineSheen> with SingleTickerProviderStateMixin {
  late final AnimationController ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 4500))..repeat();

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctl,
      builder: (_, __) => ValueListenableBuilder<Offset>(
        valueListenable: Tilt.value,
        builder: (_, tl, __) {
          final o = widget.manualTilt ?? tl;
          final tilted = o.distance > 0.02;
          // sans inclinaison : un passage toutes les 4,5 s
          final k = ctl.value;
          final c = tilted ? 0.5 + (o.dx + o.dy) * 0.6 : (k < 0.2 ? -0.4 : k > 0.6 ? 1.4 : -0.4 + (k - 0.2) / 0.4 * 1.8);
          final stops = [for (final d in const [-0.2, -0.05, 0.0, 0.05, 0.2]) (c + d).clamp(0.0, 1.0)];
          return DecoratedBox(
            decoration: BoxDecoration(
              backgroundBlendMode: BlendMode.overlay,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: const [Color(0x00FFFFFF), Color(0x99FFFFFF), Color(0xDDE6F0FF), Color(0x99FFFFFF), Color(0x00FFFFFF)],
                stops: stops,
              ),
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class FullArtFace extends StatefulWidget {
  final RcCard card;
  final double width;
  final ImageProvider cover;
  final ImageProvider? backdrop; // jaquette minuscule, agrandie = flou sans filtre coûteux
  final Offset? manualTilt;
  const FullArtFace({super.key, required this.card, required this.width, required this.cover, this.backdrop, this.manualTilt});
  @override
  State<FullArtFace> createState() => _FullArtFaceState();
}

class _FullArtFaceState extends State<FullArtFace> {
  double? _ratio; // largeur / hauteur de la jaquette
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(FullArtFace old) {
    super.didUpdateWidget(old);
    if (old.cover != widget.cover) _resolve();
  }

  void _resolve() {
    final st = widget.cover.resolve(createLocalImageConfiguration(context));
    if (_stream?.key == st.key) return;
    if (_listener != null) _stream?.removeListener(_listener!);
    _listener = ImageStreamListener((info, _) {
      final r = info.image.width / max(1, info.image.height);
      info.dispose();
      if (mounted && r != _ratio) setState(() => _ratio = r);
    }, onError: (_, __) {});
    _stream = st..addListener(_listener!);
  }

  @override
  void dispose() {
    if (_listener != null) _stream?.removeListener(_listener!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    final w = widget.width, h = w * 7 / 5;
    final small = w < 140;
    final rad = w * 0.075;
    final shot = Catalog.shot(c);
    final sys = Catalog.system(c.sys);

    // cadre à la forme de la jaquette, cadre + plaque centrés en hauteur
    final ratio = _ratio ?? 0.75;
    final pad = w * 0.035;
    final maxW = w * (ratio > 1.1 ? 0.80 : ratio > 0.9 ? 0.70 : 0.66), maxH = h * 0.56;
    var fw = maxW, fh = (fw - 2 * pad) / ratio + 2 * pad;
    if (fh > maxH) {
      fh = maxH;
      fw = (fh - 2 * pad) * ratio + 2 * pad;
    }
    final plaqueH = small ? 0.0 : w * 0.17, gap = small ? 0.0 : w * 0.045;
    final top = h * 0.08 + (h * 0.82 - (fh + gap + plaqueH)) / 2;

    Widget tilted(Widget Function(Offset o) b) => ValueListenableBuilder<Offset>(
          valueListenable: Tilt.value,
          builder: (_, tl, __) => b(widget.manualTilt ?? tl),
        );
    LinearGradient gold(Offset o, {double turn = 0.75}) => LinearGradient(
          colors: _kGold,
          stops: const [0, 0.25, 0.5, 0.7, 1],
          transform: GradientRotation(turn + o.dx * 1.0),
        );

    return RepaintBoundary(
      child: ClipRRect(
      borderRadius: BorderRadius.circular(rad),
      child: Stack(fit: StackFit.expand, children: [
        // décor : l'écran du jeu (gros pixels), sinon la jaquette floutée
        if (shot != null)
          Image(
              image: ResizeImage.resizeIfNeeded((w * MediaQuery.of(context).devicePixelRatio).round().clamp(64, 700), null, shot),
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
              errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF14183A)))
        else
          Image(
              image: widget.backdrop ?? widget.cover,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF14183A))),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(center: Alignment(0, -0.2), radius: 0.9, colors: [Color(0x1A000000), Color(0x80000000)], stops: [0.45, 1]),
          ),
        ),
        tilted((o) => CustomPaint(painter: _PrismPainter(o, stripe: w * 0.022, alpha: 0.28))),
        // cadre doré + jaquette gravée en prisme
        Positioned(
          left: (w - fw) / 2,
          top: top,
          width: fw,
          height: fh,
          child: tilted((o) => Container(
                padding: EdgeInsets.all(pad),
                decoration: BoxDecoration(
                  gradient: gold(o),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.65), blurRadius: w * 0.06, offset: Offset(0, w * 0.03))],
                ),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(border: Border.all(color: const Color(0xFF3A2A0A), width: max(1.0, w * 0.008))),
                  child: Stack(fit: StackFit.expand, children: [
                    Image(image: widget.cover, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF111111))),
                    CustomPaint(painter: _PrismPainter(o, stripe: w * 0.014, alpha: 0.5)),
                  ]),
                ),
              )),
        ),
        if (!small)
          Positioned(
            left: w * 0.16,
            right: w * 0.16,
            top: top + fh + gap,
            height: plaqueH,
            child: tilted((o) => Container(
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: w * 0.03),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: const [Color(0xFFA07A2C), Color(0xFFFFE08A), Color(0xFFFFF6D0), Color(0xFFFFE08A), Color(0xFFA07A2C)],
                      stops: const [0, 0.4, 0.5, 0.6, 1],
                      transform: GradientRotation(o.dx * 1.4),
                    ),
                    borderRadius: BorderRadius.circular(w * 0.015),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: w * 0.04, offset: Offset(0, w * 0.02))],
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(c.title,
                          maxLines: 1,
                          style: GoogleFonts.playfairDisplay(fontSize: w * 0.06, fontWeight: FontWeight.w700, color: const Color(0xFF3A2408), height: 1.1)),
                    ),
                    Text('${(sys?.name ?? c.sys).toLowerCase()}${c.year != null ? ', ${c.year}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.playfairDisplay(fontSize: w * 0.042, fontStyle: FontStyle.italic, color: const Color(0xFF3A2408))),
                  ]),
                )),
          ),
        // étiquette « FULL ART » et rareté
        Positioned(
          top: w * 0.035,
          right: w * 0.035,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: w * 0.025, vertical: w * 0.012),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(w * 0.02),
              gradient: const LinearGradient(colors: [Color(0xFFFF4FD8), Color(0xFFFFD166), Color(0xFF3EE6FF)]),
            ),
            child: Text(small ? '★★' : '★★ FULL ART', style: TextStyle(fontSize: max(7.0, w * 0.034), fontWeight: FontWeight.w900, color: const Color(0xFF14062B))),
          ),
        ),
        if (!small)
          Positioned(
            bottom: w * 0.035,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: w * 0.03, vertical: w * 0.012),
                decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(w * 0.02)),
                child: Text('${rarityName(c.rarity).toUpperCase()} ★★',
                    style: TextStyle(fontSize: w * 0.032, fontWeight: FontWeight.w900, color: const Color(0xFFFFD98A), letterSpacing: 0.5)),
              ),
            ),
          ),
        // bord doré fin et reflet qui suit l'inclinaison
        IgnorePointer(
          child: Padding(
            padding: EdgeInsets.all(w * 0.018),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xB3FFE08A), width: max(1.0, w * 0.009)),
                borderRadius: BorderRadius.circular(rad * 0.8),
              ),
            ),
          ),
        ),
        IgnorePointer(child: HoloSheen(manualTilt: widget.manualTilt)),
      ]),
    ));
  }
}

/// Reflet arc-en-ciel doux (effet prisme, sans rayures) qui glisse avec l'inclinaison.
class _PrismPainter extends CustomPainter {
  final Offset tilt;
  final double stripe, alpha;
  _PrismPainter(this.tilt, {required this.stripe, required this.alpha});

  static const _colors = [Color(0xFFFF4FD8), Color(0xFFFFD166), Color(0xFF3EE6FF), Color(0xFF78FFA0)];

  @override
  void paint(Canvas canvas, Size size) {
    // reflet doux (sans lignes) : un large dégradé arc-en-ciel fondu qui glisse avec l'inclinaison
    final shift = (tilt.dx * 0.6 + tilt.dy * 0.3).clamp(-0.6, 0.6);
    final a = alpha * 0.55;
    final p = Paint()
      ..blendMode = BlendMode.softLight
      ..shader = LinearGradient(
        begin: Alignment(-1.2 + shift, -1),
        end: Alignment(1.2 + shift, 1),
        colors: [
          _colors[0].withOpacity(0),
          _colors[0].withOpacity(a),
          _colors[1].withOpacity(a),
          _colors[2].withOpacity(a),
          _colors[3].withOpacity(a),
          _colors[3].withOpacity(0),
        ],
        stops: const [0, 0.2, 0.4, 0.6, 0.8, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, p);
  }

  @override
  bool shouldRepaint(covariant _PrismPainter old) => old.tilt != tilt || old.stripe != stripe || old.alpha != alpha;
}

/// Dos de carte (ouverture des paquets).
class CardBack extends StatelessWidget {
  final Color? aura; // halo de la couleur de la rareté (suspense)
  final double glow; // 0..1 pulsation
  final String? series; // dos propre à une série : 'pk' Pokémon, 'da' Dessins animés, 'db' Dragon Ball (sinon dos habituel)
  final bool platine; // carte Platine encore de dos : liseré de platine qui scintille (se devine au fond du tas)
  const CardBack({super.key, this.aura, this.glow = 0, this.series, this.platine = false});

  @override
  Widget build(BuildContext context) {
    if (platine) return _PlatineBack(back: CardBack(aura: aura, glow: glow, series: series));
    return AspectRatio(
      aspectRatio: 5 / 7,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final r = BorderRadius.circular(w * 0.07);
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0D1B4D),
            borderRadius: r,
            boxShadow: aura == null
                ? null
                : [BoxShadow(color: aura!.withOpacity(0.25 + 0.5 * glow), blurRadius: w * (0.06 + 0.12 * glow), spreadRadius: w * 0.01)],
          ),
          // Dos des cartes : salle d'arcade « Pixel Trade » (assets/card_back.jpg)
          foregroundDecoration: aura != null
              ? BoxDecoration(borderRadius: r, border: Border.all(color: aura!.withOpacity(0.6 + 0.4 * glow), width: w * 0.03))
              : series == 'db' || series == 'wc' || series == 'op' // dos Dragon Ball : petit contour orange ; Coupe du monde : vert
                  ? BoxDecoration(
                      borderRadius: r,
                      border: Border.all(color: switch (series) { 'wc' => const Color(0xFF4CC36B), 'op' => const Color(0xFFE8B848), _ => const Color(0xFFFF8F3A) }, width: max(1.5, w * 0.022)))
                  : null,
          child: ClipRRect(
            borderRadius: r,
            child: Image.asset(
              switch (series) { 'pk' => 'assets/card_back_pk.jpg', 'da' => 'assets/card_back_da.jpg', 'db' => 'assets/card_back_db.jpg', 'wc' => 'assets/card_back_wc.jpg', 'op' => 'assets/card_back_op.jpg', _ => 'assets/card_back.jpg' },
              fit: BoxFit.cover,
              width: w,
              height: w * 7 / 5,
              cacheWidth: (w * MediaQuery.of(context).devicePixelRatio).round().clamp(64, 640),
              errorBuilder: (_, __, ___) => Center(
                child: Text('RC', style: TextStyle(color: const Color(0xFF7F77DD), fontSize: w * 0.22, fontWeight: FontWeight.w900)),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Dos d'une carte Platine : le dos habituel serti dans un liseré de platine brossé, reflet qui passe
class _PlatineBack extends StatefulWidget {
  final Widget back;
  const _PlatineBack({required this.back});
  @override
  State<_PlatineBack> createState() => _PlatineBackState();
}

class _PlatineBackState extends State<_PlatineBack> with SingleTickerProviderStateMixin {
  late final AnimationController ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 5 / 7,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, r = BorderRadius.circular(w * 0.07);
          return AnimatedBuilder(
            animation: ctl,
            builder: (_, child) {
              final k = ctl.value;
              final c = -0.3 + k * 1.6; // la bande lumineuse traverse le liseré
              return Container(
                decoration: BoxDecoration(
                  borderRadius: r,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: const [PlatineFace.pt3, PlatineFace.pt1, Colors.white, PlatineFace.pt1, PlatineFace.pt4, PlatineFace.pt2],
                    stops: [0, (c - 0.12).clamp(0.0, 1.0), c.clamp(0.0, 1.0), (c + 0.12).clamp(0.0, 1.0), 0.85, 1],
                  ),
                  boxShadow: [BoxShadow(color: Colors.white.withOpacity(0.18 + 0.2 * sin(k * 2 * pi).abs()), blurRadius: w * 0.08)],
                ),
                padding: EdgeInsets.all(w * 0.034),
                child: child,
              );
            },
            child: ClipRRect(borderRadius: BorderRadius.circular(w * 0.05), child: widget.back),
          );
        }),
      );
}

/// Petite pastille de pièces.
class CoinChip extends StatelessWidget {
  final int coins;
  const CoinChip(this.coins, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: const Color(0xFF412402), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.monetization_on, color: Color(0xFFFAC775), size: 16),
          const SizedBox(width: 4),
          Text(fmt(coins), style: const TextStyle(color: Color(0xFFFAC775), fontWeight: FontWeight.w700)),
        ]),
      );
}

String fmt(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}

/// Ligne de petites cartes (échanges, vitrine).
class MiniCards extends StatelessWidget {
  final List<(String, int)> items;
  final double width;
  const MiniCards(this.items, {super.key, this.width = 54});
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return Text(t('rien', 'nothing'), style: const TextStyle(color: Colors.white38));
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final (id, f) in items)
        if (Catalog.cards[id] != null) SizedBox(width: width, child: CardView(card: Catalog.cards[id]!, finish: f)),
    ]);
  }
}

/// Logo officiel d'une console (assets/logos/<id>.png) sur un panneau clair ou sombre
/// selon les couleurs du logo. Si le logo manque : le nom de la console.
const _kDarkBoardLogos = {'n64', 'neogeo', 'nes', 'psx', 'gba', 'gamecube', 'ps2', '3ds', 'dreamcast', 'atari7800', 'amigacd32', 'lynx', 'supervision', 'saturn', 'wii', 'wiiu', 'ps3', 'xbox360', 'amstradcpc', 'msdos'};

class ConsoleLogo extends StatelessWidget {
  final String sys;
  final double height;
  final bool board; // panneau autour du logo
  const ConsoleLogo(this.sys, {super.key, this.height = 36, this.board = true});

  @override
  Widget build(BuildContext context) {
    final saga = sagaOfSys(sys);
    if (saga != null) return SagaLogo(saga, height: height);
    final dark = _kDarkBoardLogos.contains(sys);
    final img = Image.asset(
      'assets/logos/$sys.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => Text(Catalog.system(sys)?.name ?? sys,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: height * 0.45, color: dark || !board ? Colors.white : Colors.black87)),
    );
    if (!board) return img;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: height * 0.25, vertical: height * 0.12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF15151C) : const Color(0xFFF4F2EA),
        borderRadius: BorderRadius.circular(height * 0.2),
        border: Border.all(color: dark ? const Color(0xFF3A3A44) : const Color(0xFFBDB9AD), width: 1.5),
      ),
      child: img,
    );
  }
}


/// Grande carte de la fiche : suit l'inclinaison du téléphone et se tourne
/// entièrement au doigt (on voit le dos) ; elle reste dans la position où on la lâche.
/// Double-tap : remise de face.
class SpinCard extends StatefulWidget {
  final RcCard card;
  final int finish;
  final bool owned;
  const SpinCard({super.key, required this.card, this.finish = 0, this.owned = true});
  @override
  State<SpinCard> createState() => _SpinCardState();
}

class _SpinCardState extends State<SpinCard> with SingleTickerProviderStateMixin {
  double rotY = 0, rotX = 0;
  late final AnimationController ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..addListener(() {
      final v = Curves.easeOutCubic.transform(ctl.value);
      setState(() {
        rotY = _fromY + (_toY - _fromY) * v;
        rotX = _keepX ? _fromX : _fromX * (1 - v);
      });
    });
  double _fromY = 0, _toY = 0, _fromX = 0;
  bool _keepX = false;

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  /// Fin du geste : la carte continue sur sa lancée puis s'arrête là où elle est (de face, de dos ou de biais).
  void _glide(double velocity) {
    _fromY = rotY;
    _fromX = rotX;
    _keepX = true;
    _toY = rotY + velocity * 0.0022;
    ctl.duration = Duration(milliseconds: (300 + velocity.abs() * 0.5).clamp(300, 1400).round());
    ctl.forward(from: 0);
  }

  /// Double-tap : remise de face, à plat.
  void _reset() {
    _fromY = rotY;
    _fromX = rotX;
    _keepX = false;
    _toY = (rotY / (2 * pi)).roundToDouble() * 2 * pi;
    ctl.duration = const Duration(milliseconds: 600);
    ctl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (_) => ctl.stop(),
      onPanUpdate: (d) => setState(() {
        rotY -= d.delta.dx * 0.013; // signe inversé : glisser à droite fait tourner la carte vers la droite
        rotX = (rotX - d.delta.dy * 0.009).clamp(-0.8, 0.8);
      }),
      onPanEnd: (d) => _glide(-d.velocity.pixelsPerSecond.dx),
      onDoubleTap: _reset,
      child: ValueListenableBuilder<Offset>(
        valueListenable: Tilt.value,
        builder: (_, tl, __) {
          final ay = rotY + tl.dx * 0.5;
          final ax = rotX - tl.dy * 0.5;
          final back = cos(ay) < 0;
          final sheen = Offset((sin(ay) * 1.6).clamp(-1.0, 1.0), (-sin(ax) * 1.6).clamp(-1.0, 1.0));
          final face = back
              ? Transform(alignment: Alignment.center, transform: Matrix4.identity()..rotateY(pi), child: CardBack(series: isSeriesSys(widget.card.sys) ? widget.card.sys : null))
              : CardView(card: widget.card, finish: widget.finish, owned: widget.owned, manualTilt: sheen);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateX(ax)
              ..rotateY(ay),
            child: face,
          );
        },
      ),
    );
  }
}


/// Titre de la carte : sur une ligne s'il tient, sinon un peu plus petit,
/// sinon sur deux lignes (les titres longs restent lisibles en entier).
class _CardTitle extends StatelessWidget {
  final String text;
  final TextStyle style;
  const _CardTitle(this.text, this.style);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      bool fits(TextStyle st, int lines) {
        final tp = TextPainter(
          text: TextSpan(text: text, style: st),
          maxLines: lines,
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout(maxWidth: box.maxWidth);
        final ok = !tp.didExceedMaxLines;
        tp.dispose();
        return ok;
      }

      final size = style.fontSize ?? 12;
      if (fits(style, 1)) return Text(text, maxLines: 1, style: style);
      final smaller = style.copyWith(fontSize: size * 0.85);
      if (fits(smaller, 1)) return Text(text, maxLines: 1, style: smaller);
      return Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: style.copyWith(fontSize: size * 0.78, height: 1.12));
    });
  }
}
