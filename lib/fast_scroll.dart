import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'game.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Curseur « ascenseur » : poignée à droite de toutes les longues listes
// verticales de l'appli, à glisser pour défiler vite. Posé une seule fois, par
// le comportement de défilement de MaterialApp (rien à ajouter dans les pages).
// ═══════════════════════════════════════════════════════════════════════════

class RcScrollBehavior extends MaterialScrollBehavior {
  const RcScrollBehavior();

  // web : la souris peut aussi faire défiler en glissant (listes, carrousels)
  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) =>
      axisDirectionToAxis(details.direction) == Axis.horizontal ? child : FastScroll(reverse: details.direction == AxisDirection.up, child: child);
}

/// Haut de la piste : laisse libre ce qui est en haut de la liste (onglets, boutons à droite)
class FastScrollInset extends InheritedWidget {
  final double top;
  const FastScrollInset({super.key, required this.top, required super.child});
  static double of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<FastScrollInset>()?.top ?? 6;
  @override
  bool updateShouldNotify(FastScrollInset old) => old.top != top;
}

class FastScroll extends StatefulWidget {
  final Widget child;
  final bool reverse;
  const FastScroll({super.key, required this.child, this.reverse = false});
  @override
  State<FastScroll> createState() => _FastScrollState();
}

class _FastScrollState extends State<FastScroll> {
  static const _h = 54.0; // hauteur de la poignée
  final _pos = ValueNotifier<double?>(null); // 0 → 1 ; null = liste courte, pas de poignée
  final _active = ValueNotifier<bool>(false);
  ScrollPosition? _sp;
  Timer? _idle;
  bool _drag = false;
  double _grab = 0;

  @override
  void dispose() {
    _idle?.cancel();
    _pos.dispose();
    _active.dispose();
    super.dispose();
  }

  void _wake() {
    _active.value = true;
    _idle?.cancel();
    _idle = Timer(const Duration(milliseconds: 1200), () {
      if (mounted && !_drag) _active.value = false;
    });
  }

  void _read(ScrollMetrics m, BuildContext? ctx, bool moved) {
    if (m.axis != Axis.vertical || !m.hasContentDimensions || !m.hasViewportDimension) return;
    if (ctx != null && ctx.mounted) _sp = Scrollable.maybeOf(ctx)?.position;
    final desk = switch (Theme.of(context).platform) { TargetPlatform.windows || TargetPlatform.macOS || TargetPlatform.linux => true, _ => false };
    final len = m.maxScrollExtent - m.minScrollExtent;
    // seulement les vraies listes (pas les champs de texte ni les petites fenêtres) d'au moins deux écrans (ordinateur : dès que ça défile)
    final long = len.isFinite && m.viewportDimension >= 220 && len > m.viewportDimension * (desk ? 0.1 : 1);
    void set() {
      if (!mounted || _drag) return;
      final v = long ? ((m.pixels - m.minScrollExtent) / len).clamp(0.0, 1.0) : null;
      _pos.value = v == null ? null : (widget.reverse ? 1 - v : v);
      if (moved && v != null) _wake();
    }

    // jamais de reconstruction pendant la mise en page
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => set());
    } else {
      set();
    }
  }

  void _move(double y, double track) {
    final sp = _sp;
    if (sp == null || !sp.hasContentDimensions || track <= _h) return;
    final f = ((y - _grab) / (track - _h)).clamp(0.0, 1.0);
    _pos.value = f;
    final v = widget.reverse ? 1 - f : f;
    sp.jumpTo(sp.minScrollExtent + v * (sp.maxScrollExtent - sp.minScrollExtent));
  }

  void _end() {
    _drag = false;
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    final inset = FastScrollInset.of(context);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) {
        if (n.depth == 0) _read(n.metrics, n.context, false);
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth == 0) _read(n.metrics, n.context, n is ScrollUpdateNotification);
          return false;
        },
        child: Stack(fit: StackFit.passthrough, children: [
          widget.child,
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: 30,
            child: LayoutBuilder(builder: (context, box) {
              final top = inset.clamp(0.0, box.maxHeight * 0.4);
              final track = box.maxHeight - top - 6;
              return ValueListenableBuilder<double?>(
                valueListenable: _pos,
                builder: (context, p, _) {
                  if (p == null || track <= _h) return const SizedBox.shrink();
                  final y = p * (track - _h);
                  return Stack(children: [
                    Positioned(
                      top: top + y,
                      right: 0,
                      width: 30,
                      height: _h,
                      child: ExcludeSemantics(
                        child: MouseRegion(
                          cursor: SystemMouseCursors.grab,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            dragStartBehavior: DragStartBehavior.down,
                            onVerticalDragStart: (d) {
                              _drag = true;
                              _grab = d.localPosition.dy;
                              _idle?.cancel();
                              _active.value = true;
                            },
                            // position du doigt dans la piste (la poignée bouge avec lui)
                            onVerticalDragUpdate: (d) => _move((this.context.findRenderObject() as RenderBox).globalToLocal(d.globalPosition).dy - top, track),
                            onVerticalDragEnd: (_) => _end(),
                            onVerticalDragCancel: () {
                              if (_drag) _end();
                            },
                            child: ValueListenableBuilder<bool>(valueListenable: _active, builder: (_, on, __) => _Thumb(on)),
                          ),
                        ),
                      ),
                    ),
                  ]);
                },
              );
            }),
          ),
        ]),
      ),
    );
  }
}

/// Fine et discrète au repos, plus large avec les flèches quand on défile
class _Thumb extends StatelessWidget {
  final bool on;
  const _Thumb(this.on);
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerRight,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: on ? 24 : 9,
          height: double.infinity,
          margin: const EdgeInsets.only(right: 2),
          clipBehavior: Clip.hardEdge,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? kGold : kGold.withOpacity(0.7),
            borderRadius: BorderRadius.circular(on ? 12 : 5),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 5)],
          ),
          child: on ? const OverflowBox(maxWidth: 24, child: Icon(Icons.unfold_more_rounded, size: 22, color: Color(0xFF2A1800))) : null,
        ),
      );
}
