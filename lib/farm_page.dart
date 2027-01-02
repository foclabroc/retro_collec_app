import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'arcade.dart';
import 'audio.dart';
import 'cab_games.dart';
import 'cards.dart';
import 'cartouches.dart';
import 'connect4.dart';
import 'farm.dart';
import 'game.dart';
import 'live_events.dart';
import 'main.dart';
import 'neighbors.dart';
import 'notifs.dart';
import 'profile.dart';
import 'server.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Page d'une ferme (la mienne ou celle d'un voisin) : la scène animée en haut, un
// panneau de menu dessous (ou à droite sur grand écran). Toucher une parcelle, la
// borne (mini-jeu), le panneau (nom / joueur) ou la boîte aux lettres.
// ═══════════════════════════════════════════════════════════════════════════

const _kBg = Color(0xFF121130), _kPan = Color(0xFF1E1C4A), _kPan2 = Color(0xFF35327A), _kInk = Color(0xFFF6F4FF);
const _kDim = Color(0xFFB3AEE6), _kYel = Color(0xFFFFD34D), _kRed = Color(0xFFC42A4A), _kCy = Color(0xFF56E1E8), _kGreen = Color(0xFF9BE564);

/// Bouton en relief façon jeu 16 bits
class FarmButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color, ink;
  final bool on;
  final double pad;
  const FarmButton(this.label, this.onTap, {super.key, this.color = _kPan2, this.ink = _kInk, this.on = false, this.pad = 12});
  const FarmButton.gold(this.label, this.onTap, {super.key, this.pad = 12})
      : color = _kYel,
        ink = const Color(0xFF2B1A00),
        on = false;

  @override
  Widget build(BuildContext context) {
    final c = on ? _kInk : color;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null ? 0.42 : 1,
        child: Material(
          color: c,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: EdgeInsets.symmetric(horizontal: pad, vertical: 8),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0x44FFFFFF), width: 3),
                  left: BorderSide(color: Color(0x44FFFFFF), width: 3),
                  right: BorderSide(color: Color(0x77000000), width: 3),
                  bottom: BorderSide(color: Color(0x77000000), width: 3),
                ),
              ),
              child: Text(label, textAlign: TextAlign.center, style: vt(21, color: on ? _kBg : ink, bold: color == _kYel || on)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cadre de menu (double bordure blanche)
class FarmPanel extends StatelessWidget {
  final List<Widget> children;
  const FarmPanel({super.key, required this.children});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        color: const Color(0xFF0A0A14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
          decoration: BoxDecoration(color: _kPan, border: Border.all(color: _kInk, width: 3)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );
}

class FarmPage extends StatefulWidget {
  final FloorData d;
  final bool mail; // ouvrir directement la boîte aux lettres
  const FarmPage({super.key, required this.d, this.mail = false});

  /// Ma ferme (données du joueur connecté)
  static FloorData mine() => FloorData.of({'pid': Game.i.pid, 'name': Game.i.name, 'house': Game.i.house});

  @override
  State<FarmPage> createState() => FarmPageState();
}

class FarmPageState extends State<FarmPage> {
  static FarmPageState? current;
  late FloorData d = widget.d;
  late FarmInfo f = FarmBoard.of(d.pid);
  Map<String, dynamic>? v; // dernière réponse du serveur (limites du jour)
  String? error;
  String tab = 'farm'; // farm / mail / log (ma ferme)
  Object sel = 'sign';
  bool busy = false;
  List<Map<String, dynamic>>? mails, log;
  final _msg = TextEditingController(), _name = TextEditingController();

  // animation de la scène
  final _frame = ValueNotifier<int>(0);
  final _clock = Stopwatch()..start();
  Offset _bot = const Offset(120, 92);
  final _fx = <FarmFx>[];
  final _rnd = math.Random();
  Timer? _anim, _tick;
  StreamSubscription<String>? _sub;
  String? _pop;
  int _popN = 0;

  bool get me => d.me;

  @override
  void initState() {
    super.initState();
    current = this;
    farmFontReady();
    if (me) {
      final r = f.plots.indexWhere((p) => p != null && p.ripe);
      sel = r >= 0 ? r : 0;
      if (widget.mail) {
        sel = 'box';
        tab = 'mail';
        _loadMails();
      }
    } else if (widget.mail) {
      sel = 'box';
    }
    _bot = _target;
    _load();
    _anim = Timer.periodic(const Duration(milliseconds: 85), (_) => _step());
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _visible && f.plots.any((p) => p != null)) setState(() {});
    });
    _sub = LiveEvents.farm.listen((pid) {
      if (pid == d.pid && !busy) _load();
    });
  }

  @override
  void dispose() {
    if (current == this) current = null;
    _anim?.cancel();
    _tick?.cancel();
    _sub?.cancel();
    _frame.dispose();
    _msg.dispose();
    _name.dispose();
    super.dispose();
  }

  bool get _visible => ModalRoute.of(context)?.isCurrent ?? true;

  Offset get _target => sel is int
      ? farmPlotAt(sel as int) + const Offset(20, 50)
      : Offset({'cab': 44.0, 'sign': 120.0, 'box': 192.0, 'house': 120.0}[sel] ?? 120, 92);

  bool get _walking => (_target - _bot).distance > 2;

  void _step() {
    if (!mounted || !_visible) return;
    final t0 = _target, dx = t0.dx - _bot.dx, dy = t0.dy - _bot.dy;
    const sp = 8.0;
    if (dx.abs() > 1) {
      _bot = Offset(_bot.dx + dx.sign * math.min(sp, dx.abs()), _bot.dy);
    } else if (dy.abs() > 1) {
      _bot = Offset(_bot.dx, _bot.dy + dy.sign * math.min(sp, dy.abs()));
    }
    _fx.removeWhere((p) => --p.life <= 0);
    for (final p in _fx) {
      p.x += p.vx;
      p.y += p.vy;
      p.vy += .35;
    }
    _frame.value++;
  }

  void _boom(int k, Color c) {
    final o = farmPlotAt(k);
    for (var i = 0; i < 12; i++) {
      _fx.add(FarmFx(o.dx + 20, o.dy + 18, (_rnd.nextDouble() - .5) * 7, -2 - _rnd.nextDouble() * 3, 12, c));
    }
  }

  void _say(String s) {
    final n = ++_popN;
    setState(() => _pop = s);
    Timer(const Duration(milliseconds: 1700), () {
      if (mounted && n == _popN) setState(() => _pop = null);
    });
  }

  void _apply(Map<String, dynamic> r) {
    v = r;
    error = null;
    f = FarmInfo.of(r);
    FarmBoard.put(d.pid, f);
    final c = r['crops'];
    if (c is List && c.isNotEmpty) kFarmCrops = {for (final x in c) x['c'] as String: FarmCrop.of(Map<String, dynamic>.from(x as Map))};
    final m = r['me'];
    if (m is Map) {
      Game.i.coins = (m['coins'] as num? ?? Game.i.coins).toInt();
      Game.i.pixels = (m['pixels'] as num? ?? Game.i.pixels).toInt();
      Game.i.fragments = (m['fragments'] as num? ?? Game.i.fragments).toInt();
    }
  }

  Future<void> reload() => _load();

  Future<void> _load() async {
    try {
      final r = await RcServer.farmGet(d.pid);
      if (mounted) setState(() => _apply(r));
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    }
  }

  /// Une action : bloquée pendant l'appel, réponse du serveur affichée telle quelle
  Future<void> _do(Future<Map<String, dynamic>> Function() call, void Function(Map<String, dynamic> r) ok) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final r = await call();
      if (!mounted) return;
      setState(() => _apply(r));
      ok(r);
      Game.i.sync();
    } catch (e) {
      toast(errText(e));
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // ─── actions ───
  void _plant(FarmCrop c) {
    final k = sel as int;
    _do(() => RcServer.farmPlant(k, c.id), (_) {
      RcAudio.sfx('jump');
      _say(c.name);
      final e = f.plots.indexWhere((p) => p == null);
      if (e >= 0 && e < f.own) setState(() => sel = e);
    });
  }

  void _water() {
    final k = sel as int;
    _do(() => RcServer.farmWater(d.pid, k), (_) {
      RcAudio.sfx('spring');
      _boom(k, _kCy);
      _say(me ? t('-15 % de temps', '-15% time') : t('Merci ! +5 pièces', 'Thanks! +5 coins'));
    });
  }

  void _harvest(int k) {
    final old = f;
    _do(() => RcServer.farmHarvest(k), (r) async {
      RcAudio.sfx('powerup');
      for (var i = 0; i < 12; i++) {
        final p = old.plots[i];
        if (p != null && f.plots[i] == null) _boom(i, farmUnitColor(kFarmCrops[p.c]?.unit ?? 'coins'));
      }
      final g = Map<String, dynamic>.from(r['got'] as Map? ?? const {});
      final parts = [
        for (final u in const ['coins', 'frag', 'px', 'packs'])
          if ((g[u] as num? ?? 0) > 0) '+${fmt((g[u] as num).toInt())} ${farmUnit(u, (g[u] as num).toInt())}',
      ];
      final carts = (g['carts'] as List? ?? const []).cast<String>();
      if (parts.isNotEmpty) _say('${g['gold'] == true ? t('Dorée ! ', 'Golden! ') : ''}${parts.join('  ')}');
      if ((g['packs'] as num? ?? 0) > 0) toast(t('🎁 Ton paquet t\'attend dans tes cadeaux (onglet Paquets)', '🎁 Your pack is waiting in your gifts (Packs tab)'));
      Notifs.i.refresh();
      for (final c in carts) {
        if (mounted) await showCartFound(context, c);
      }
    });
  }

  void _steal() {
    final k = sel as int;
    _do(() => RcServer.farmSteal(d.pid, k), (r) {
      final s = Map<String, dynamic>.from(r['steal'] as Map? ?? const {});
      final n = (s['n'] as num? ?? 0).toInt();
      if (s['caught'] == true) {
        RcAudio.sfx('hurt');
        _say(t('Attrapé ! -$n pièces', 'Caught! -$n coins'));
      } else {
        RcAudio.sfx('coin');
        final u = s['u'] as String? ?? 'coins';
        _boom(k, farmUnitColor(u));
        _say(t('Chipé ! +$n ${farmUnit(u, n)}', 'Swiped! +$n ${farmUnit(u, n)}'));
      }
    });
  }

  void _buy() => _do(() => RcServer.farmBuy(f.own), (_) {
        RcAudio.sfx('tier');
        _say(t('Nouvelle parcelle', 'New plot'));
      });

  void _guard() => _do(RcServer.farmGuard, (_) {
        RcAudio.sfx('shield');
        _say(t('Épouvantail posé', 'Scarecrow up'));
      });

  void _rename() => _do(() => RcServer.farmName(_name.text.trim()), (_) {
        RcAudio.sfx('tier');
        FocusScope.of(context).unfocus();
        _say(t('Panneau repeint', 'Sign repainted'));
        NeighborsScreenState.current?.load();
      });

  void _send() => _do(() => RcServer.farmMailSend(d.pid, _msg.text.trim()), (_) {
        RcAudio.sfx('tier');
        _msg.clear();
        FocusScope.of(context).unfocus();
        _say(t('Message envoyé', 'Message sent'));
      });

  Future<void> _loadMails() async {
    try {
      final r = await RcServer.farmMails();
      if (!mounted) return;
      setState(() => mails = r);
      v?['unread'] = 0;
      Notifs.i.refresh();
    } catch (e) {
      toast(errText(e));
    }
  }

  Future<void> _mailAct(int id, String act) async {
    try {
      await RcServer.farmMailAct(id, act);
      if (act == 'report') toast(t('Message signalé à l\'admin', 'Message reported to the admin'));
      await _loadMails();
    } catch (e) {
      toast(errText(e));
    }
  }

  Future<void> _loadLog() async {
    try {
      final r = await RcServer.farmLog();
      if (mounted) setState(() => log = r);
    } catch (e) {
      toast(errText(e));
    }
  }

  void _tap(Object k) {
    if (k == 'house') k = 'sign';
    RcAudio.sfx('stomp');
    setState(() {
      sel = k;
      tab = k == 'box' && me ? 'mail' : 'farm';
    });
    if (k == 'cab') {
      _openCab();
    } else if (k == 'box' && me) {
      _loadMails();
    } else if (k is int && me && k < f.own && (f.plots[k]?.ripe ?? false)) {
      _harvest(k);
    }
  }

  /// La borne, comme avant : page de la borne (jouer, records), ou regarder son duel en direct
  Future<void> _openCab() async {
    if (d.busy && !d.solo) {
      watchPlayer(context, d.pid);
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CabinetPage(f: d)));
    if (!mounted) return;
    final c = CabBoard.of(d.pid);
    setState(() => d = (me ? FarmPage.mine() : d).withCab(c?['game'] as String?, (c?['rec'] as num?)?.toInt(), c?['rec_name'] as String?));
  }

  // ─── affichage ───
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final scene = _scene();
    final panel = Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_wallet(), const SizedBox(height: 10), if (me) _tabs(), _menu()]),
    );
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(f.nameFor(d.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: vt(25, color: _kYel, bold: true)),
          Text(me ? t('Ma ferme', 'My farm') : '${d.name} · ${_status(d)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: vt(17, color: _kDim)),
        ]),
      ),
      body: SafeArea(
        child: wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Center(child: scene)),
                SizedBox(width: 400, child: SingleChildScrollView(child: panel)),
              ])
            : SingleChildScrollView(child: Column(children: [scene, panel])),
      ),
    );
  }

  static String _status(FloorData d) => d.busy
      ? (d.solo ? t('en solo', 'playing solo') : t('en partie', 'in a game'))
      : d.online
          ? t('en ligne', 'online')
          : lastSeenShort(d.seenAt);

  Widget _scene() => Padding(
        padding: const EdgeInsets.all(10),
        child: AspectRatio(
          aspectRatio: kFarmW / kFarmH,
          child: LayoutBuilder(builder: (_, box) {
            return Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF0A0A14), width: 5)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: GestureDetector(
                  onTapUp: (e) {
                    final z = kFarmW / (box.maxWidth - 10);
                    final k = farmHit(e.localPosition * z);
                    if (k != null) _tap(k);
                  },
                  child: Stack(fit: StackFit.expand, children: [
                    RepaintBoundary(child: CustomPaint(painter: _ScenePainter(this))),
                    const IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _Crt()))),
                    if (_pop != null)
                      IgnorePointer(
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey(_popN),
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 1600),
                          builder: (_, a, child) => Align(
                            alignment: Alignment(0, -0.1 - 0.25 * a),
                            child: Opacity(opacity: (a < .1 ? a * 10 : a > .8 ? (1 - a) * 5 : 1.0).clamp(0.0, 1.0).toDouble(), child: child),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(_pop!,
                                textAlign: TextAlign.center,
                                style: vt(32, color: _kYel, bold: true).copyWith(shadows: const [
                                  Shadow(color: Color(0xFF1A1033), offset: Offset(2, 2)),
                                  Shadow(color: Color(0xFF1A1033), offset: Offset(-2, 2)),
                                  Shadow(color: Color(0xFF1A1033), offset: Offset(2, -2)),
                                  Shadow(color: Color(0xFF1A1033), offset: Offset(-2, -2)),
                                ])),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
            );
          }),
        ),
      );

  Widget _coin(Color c, int n, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, color: c),
        const SizedBox(width: 6),
        Text('${fmt(n)} $label', style: vt(20, bold: true)),
      ]);

  Widget _wallet() => Wrap(spacing: 16, runSpacing: 4, children: [
        for (final (u, n) in [('coins', Game.i.coins), ('px', Game.i.pixels), ('frag', Game.i.fragments)]) _coin(farmUnitColor(u), n, farmUnit(u, n)),
      ]);

  Widget _tabs() {
    final n = (v?['unread'] as num? ?? 0).toInt();
    Widget b(String id, String label) => Expanded(
          child: FarmButton(label, () {
            setState(() {
              tab = id;
              if (id == 'mail') sel = 'box';
              if (id == 'farm' && sel is! int) sel = 0;
            });
            if (id == 'mail') _loadMails();
            if (id == 'log') _loadLog();
          }, on: tab == id, pad: 2),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        b('farm', t('Champ', 'Field')),
        const SizedBox(width: 6),
        b('mail', n > 0 ? t('Courrier ($n)', 'Mail ($n)') : t('Courrier', 'Mail')),
        const SizedBox(width: 6),
        b('log', t('Journal', 'Log')),
      ]),
    );
  }

  Text _small(String s, {Color c = _kDim}) => Text(s, style: vt(19, color: c));
  Widget get _gap => const SizedBox(height: 8);
  Widget _h(String s) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(s, style: vt(26, color: _kYel, bold: true)));

  Widget _menu() {
    if (v == null) {
      return FarmPanel(children: [
        if (error == null)
          const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator(color: _kYel)))
        else ...[_small(error!, c: const Color(0xFFFF8FA3)), _gap, FarmButton(t('Réessayer', 'Retry'), _load)],
      ]);
    }
    if (me && tab == 'mail') return _mailbox();
    if (me && tab == 'log') return _logView();
    if (sel is int) return me ? _myPlot(sel as int) : _theirPlot(sel as int);
    if (sel == 'box') return _write();
    return me ? _mySign() : _player();
  }

  Widget _row(String id, String title, String sub, String right, {VoidCallback? onTap}) => Opacity(
        opacity: onTap == null && right.endsWith('p.') ? 0.45 : 1,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              CropIcon(id),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: vt(23, bold: true)),
                  _small(sub),
                ]),
              ),
              Text(right, style: vt(23, color: _kYel, bold: true)),
            ]),
          ),
        ),
      );

  List<Widget> _plotInfo(FarmPlot p) {
    final c = kFarmCrops[p.c];
    final left = p.left;
    return [
      _row(
          p.c,
          c?.name ?? p.c,
          p.ripe
              ? (p.stolen > 0 ? t('Mûre (20 % déjà volés)', 'Ripe (20% already stolen)') : t('Mûre, prête à récolter', 'Ripe, ready to harvest'))
              : t('Prête dans ${farmDur(left)}', 'Ready in ${farmDur(left)}'),
          c?.gain ?? ''),
      if (!p.ripe)
        Container(
          height: 14,
          padding: const EdgeInsets.all(3),
          color: const Color(0xFF0A0A14),
          child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: p.progress, child: const ColoredBox(color: _kCy)),
        ),
      _gap,
    ];
  }

  Widget _myPlot(int k) {
    final ripe = f.ripe, p = k < f.own ? f.plots[k] : null;
    final price = (v?['price'] as num?)?.toInt();
    return FarmPanel(children: [
      if (ripe > 1) ...[FarmButton.gold(t('Tout récolter ($ripe)', 'Harvest all ($ripe)'), busy ? null : () => _harvest(-1)), _gap],
      if (k >= f.own) ...[
        if (k == f.own && price != null)
          FarmButton.gold(t('Acheter la parcelle : ${fmt(price)} pièces', 'Buy the plot: ${fmt(price)} coins'), busy || Game.i.coins < price ? null : _buy)
        else
          _small(t('Achète d\'abord la parcelle au cadenas.', 'Buy the padlocked plot first.')),
      ] else if (p == null) ...[
        Text(t('Que planter ici ?', 'What to plant here?'), style: vt(23, bold: true)),
        for (final c in kFarmCrops.values)
          _row(
            c.id,
            c.name,
            t('${farmDur(c.mins * 60)} · donne ${c.gain}', '${farmDur(c.mins * 60)} · gives ${c.gain}') + (c.max < 12 ? t(' · ${c.max} max', ' · max ${c.max}') : ''),
            '${fmt(c.price)} p.',
            onTap: busy || Game.i.coins < c.price || f.plots.where((x) => x?.c == c.id).length >= c.max ? null : () => _plant(c),
          ),
      ] else ...[
        ..._plotInfo(p),
        p.ripe
            ? FarmButton.gold(t('Récolter', 'Harvest'), busy ? null : () => _harvest(k))
            : FarmButton.gold(p.watered ? t('Déjà arrosée', 'Already watered') : t('Arroser : 15 % de temps en moins', 'Water: 15% less time'),
                busy || p.watered ? null : _water),
      ],
      _gap,
      f.guarded
          ? _small(t('Épouvantail actif encore ${farmDur(f.guard!.difference(DateTime.now()).inSeconds)}',
              'Scarecrow active for ${farmDur(f.guard!.difference(DateTime.now()).inSeconds)} more'))
          : FarmButton(t('Poser un épouvantail 24 h : 50 pièces', 'Put up a scarecrow for 24 h: 50 coins'), busy || Game.i.coins < 50 ? null : _guard),
    ]);
  }

  Widget _theirPlot(int k) {
    final p = k < f.own ? f.plots[k] : null;
    if (p == null) {
      return FarmPanel(children: [
        _small(k < f.own ? t('Parcelle vide. Touche une plante.', 'Empty plot. Tap a plant.') : t('Parcelle pas encore achetée.', 'Plot not bought yet.')),
      ]);
    }
    final helps = (v!['helps'] as num).toInt(), here = (v!['helps_here'] as num).toInt(), steals = (v!['steals'] as num).toInt();
    final done = v!['robbed'] == true;
    final crop = kFarmCrops[p.c];
    final String note;
    final Widget b;
    if (p.ripe) {
      b = FarmButton(t('Voler 20 %', 'Steal 20%'), busy || !p.canRob || done || steals <= 0 ? null : _steal, color: _kRed);
      note = crop?.steal != true
          ? t('Cette récolte ne se vole pas.', 'This crop can\'t be stolen.')
          : p.robbed
              ? t('Quelqu\'un s\'est déjà servi.', 'Someone already helped themselves.')
              : !p.canRob
                  ? t('Mûre depuis moins d\'1 h : trop tôt pour voler.', 'Ripe for less than 1 h: too early to steal.')
                  : done
                      ? t('Tu as déjà volé cette ferme aujourd\'hui.', 'You already stole from this farm today.')
                      : steals <= 0
                          ? t('Plus de vol possible aujourd\'hui.', 'No steal left today.')
                          : t('Encore $steals vol(s) possible(s) aujourd\'hui.', '$steals steal(s) left today.') +
                              (f.guarded ? t(' Attention à l\'épouvantail !', ' Beware of the scarecrow!') : '');
    } else {
      b = FarmButton.gold(p.helped ? t('Déjà arrosée par un voisin', 'Already watered by a neighbor') : t('Arroser : +5 pièces', 'Water: +5 coins'),
          busy || p.helped || helps <= 0 || here <= 0 ? null : _water);
      note = here <= 0
          ? t('2 arrosages maximum par ferme et par jour.', '2 waterings max per farm per day.')
          : helps <= 0
              ? t('Plus d\'arrosage possible aujourd\'hui.', 'No watering left today.')
              : t('Encore $helps arrosage(s) possible(s) aujourd\'hui.', '$helps watering(s) left today.');
    }
    return FarmPanel(children: [..._plotInfo(p), b, _gap, _small(note)]);
  }

  Widget _mySign() {
    final ok = v?['rename'] != false;
    if (_name.text.isEmpty) _name.text = f.nameFor(d.name).characters.take(24).toString();
    return FarmPanel(children: [
      _h(t('Nom de ma ferme', 'My farm\'s name')),
      _field(_name, 24, t('Visible par tout le village', 'Visible to the whole village')),
      FarmButton.gold(ok ? t('Repeindre le panneau', 'Repaint the sign') : t('Déjà changé aujourd\'hui', 'Already changed today'), busy || !ok ? null : _rename),
      _gap,
      Row(children: [
        Expanded(child: FarmButton(t('Ma borne', 'My cabinet'), () => _tap('cab'))),
        const SizedBox(width: 8),
        Expanded(
          child: FarmButton(t('Jeu et habillage', 'Game and skin'), () async {
            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FloorThemePage()));
            if (mounted) setState(() => d = FarmPage.mine());
          }),
        ),
      ]),
    ]);
  }

  Widget _field(TextEditingController c, int max, String hint, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          controller: c,
          maxLength: max,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 6,
          style: vt(22),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: vt(20, color: _kDim),
            counterStyle: vt(17, color: _kDim),
            filled: true,
            fillColor: const Color(0xFF0A0A14),
            isDense: true,
            border: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: _kPan2, width: 3)),
            enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: _kPan2, width: 3)),
            focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: _kCy, width: 3)),
          ),
        ),
      );

  Widget _stat(String v, String l) => Expanded(
        child: Container(
          margin: const EdgeInsets.all(3),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          color: _kBg,
          child: Column(children: [
            FittedBox(child: Text(v, style: vt(25, color: _kCy, bold: true))),
            FittedBox(child: _small(l)),
          ]),
        ),
      );

  Widget _player() {
    final gifted = kGiftedToday.contains(d.pid);
    return FarmPanel(children: [
      _h(d.name),
      _small(_status(d), c: d.online ? _kGreen : _kDim),
      const SizedBox(height: 6),
      Row(children: [
        _stat(d.rank == null ? '-' : 'n° ${d.rank}', t('classement', 'rank')),
        _stat(fmt(d.score), 'points'),
        _stat(fmt(d.cards), t('cartes', 'cards')),
      ]),
      Row(children: [
        _stat(pctOf(d.cards), t('collection', 'collection')),
        _stat(fmt(d.coins), t('pièces', 'coins')),
        _stat(fmt(d.pixels), 'pixels'),
      ]),
      const SizedBox(height: 6),
      for (final pair in [
        [
          FarmButton.gold(d.busy && !d.solo ? t('Regarder sa partie', 'Watch the game') : t('Jouer à sa borne', 'Play their cabinet'), () => _tap('cab')),
          FarmButton(t('Lui écrire', 'Write'), () => _tap('box')),
        ],
        [
          FarmButton(t('Son profil', 'Profile'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerProfilePage(pid: d.pid)))),
          FarmButton(gifted ? t('Paquet offert', 'Pack given') : t('Offrir un paquet', 'Give a pack'),
              gifted ? null : () => giftPack(context, d.pid, d.name).then((_) => mounted ? setState(() {}) : null)),
        ],
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: pair[0]), const SizedBox(width: 8), Expanded(child: pair[1])]),
          ),
        ),
      FarmButton(t('Défier', 'Challenge'), d.online && !d.busy ? () => showChallenge(context, d) : null),
      _gap,
      _small(t('${f.toWater} à arroser, ${f.toRob} à voler. Touche une plante.', '${f.toWater} to water, ${f.toRob} to steal. Tap a plant.')),
    ]);
  }

  Widget _write() {
    final n = (v?['mails'] as num? ?? 0).toInt();
    return FarmPanel(children: [
      _h(t('Écrire à ${d.name}', 'Write to ${d.name}')),
      _field(_msg, 200, t('Ton message', 'Your message'), lines: 3),
      FarmButton.gold(t('Envoyer', 'Send'), busy || n <= 0 || _msg.text.trim().isEmpty ? null : _send),
      _gap,
      _small(n <= 0
          ? t('Limite du jour atteinte.', 'Daily limit reached.')
          : t('Glissé dans sa boîte aux lettres. Encore $n message(s) possible(s) aujourd\'hui.', 'Dropped in their mailbox. $n message(s) left today.')),
    ]);
  }

  static String _ago(String? iso) {
    final d = DateTime.tryParse(iso ?? '')?.toLocal();
    if (d == null) return '';
    final m = DateTime.now().difference(d).inMinutes;
    if (m < 1) return t('à l\'instant', 'just now');
    if (m < 60) return t('il y a $m min', '$m min ago');
    if (m < 1440) return t('il y a ${m ~/ 60} h', '${m ~/ 60} h ago');
    return t('il y a ${m ~/ 1440} j', '${m ~/ 1440} d ago');
  }

  /// Répondre : la ferme de l'expéditeur, boîte aux lettres ouverte
  Future<void> _reply(String pid) async {
    final n = NeighborsScreenState.current?.floorOf(pid);
    if (n == null) {
      toast(t('Ce joueur n\'est plus au village (absent depuis plus de 7 jours)', 'This player left the village (away for more than 7 days)'));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => FarmPage(d: n, mail: true)));
  }

  Widget _mailbox() {
    final l = mails;
    return FarmPanel(children: [
      _h(t('Ma boîte aux lettres', 'My mailbox')),
      if (l == null)
        const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(color: _kYel)))
      else if (l.isEmpty)
        _small(t('Aucun message. Passe chez un voisin et touche sa boîte aux lettres pour lui écrire.',
            'No message. Visit a neighbor and tap their mailbox to write to them.'))
      else
        for (final m in l)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: _kPan2, width: 2))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                avatarWidget((m['avatar'] as num? ?? 0).toInt(), size: 26),
                const SizedBox(width: 8),
                Expanded(child: Text(m['name'] as String? ?? '?', maxLines: 1, overflow: TextOverflow.ellipsis, style: vt(23, color: _kCy, bold: true))),
                _small('${_ago(m['at'] as String?)}${m['new'] == true ? t(' · nouveau', ' · new') : ''}', c: m['new'] == true ? _kGreen : _kDim),
              ]),
              Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(m['msg'] as String? ?? '', style: vt(22))),
              Row(children: [
                Expanded(child: FarmButton(t('Répondre', 'Reply'), () => _reply(m['pid'] as String? ?? ''), pad: 2)),
                const SizedBox(width: 6),
                Expanded(child: FarmButton(t('Supprimer', 'Delete'), () => _mailAct((m['id'] as num).toInt(), 'del'), pad: 2)),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: _kDim),
                  tooltip: t('Plus', 'More'),
                  onSelected: (a) => _mailAct((m['id'] as num).toInt(), a),
                  itemBuilder: (_) => [
                    if (m['reported'] != true) PopupMenuItem(value: 'report', child: Text(t('Signaler à l\'admin', 'Report to the admin'))),
                    m['blocked'] == true
                        ? PopupMenuItem(value: 'unblock', child: Text(t('Débloquer ce joueur', 'Unblock this player')))
                        : PopupMenuItem(value: 'block', child: Text(t('Bloquer ce joueur', 'Block this player'))),
                  ],
                ),
              ]),
            ]),
          ),
    ]);
  }

  Widget _logView() {
    final l = log;
    String line(Map<String, dynamic> a) {
      final n = (a['n'] as num? ?? 0).toInt(), who = a['name'] ?? '?', c = kFarmCrops[a['c']]?.name ?? '';
      final q = '$n ${farmUnit(a['u'] as String? ?? 'coins', n)}';
      return switch ((a['kind'], a['mine'] == true)) {
        ('help', true) => t('Tu as arrosé $c chez $who : +$q', 'You watered $c at $who\'s: +$q'),
        ('help', _) => t('$who a arrosé : $c', '$who watered: $c'),
        ('steal', true) => t('Tu as pris $q à $who', 'You took $q from $who'),
        ('steal', _) => t('$who t\'a pris $q : $c', '$who took $q from you: $c'),
        ('caught', true) => t('L\'épouvantail de $who t\'a attrapé : -$q', '$who\'s scarecrow caught you: -$q'),
        _ => t('Ton épouvantail a attrapé $who : +$q', 'Your scarecrow caught $who: +$q'),
      };
    }

    return FarmPanel(children: [
      _h(t('Journal', 'Log')),
      if (l == null)
        const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(color: _kYel)))
      else if (l.isEmpty)
        _small(t('Rien pour l\'instant : les passages des voisins s\'afficheront ici.', 'Nothing yet: neighbors\' visits will show here.'))
      else
        for (final a in l)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(line(a), style: vt(21)), _small(_ago(a['at'] as String?))]),
          ),
    ]);
  }
}

class _ScenePainter extends CustomPainter {
  final FarmPageState s;
  _ScenePainter(this.s) : super(repaint: Listenable.merge([s._frame, farmArt]));
  @override
  void paint(Canvas c, Size z) {
    c.save();
    c.clipRect(Offset.zero & z);
    c.scale(z.width / kFarmW, z.height / kFarmH);
    drawFarm(c,
        f: s.f,
        d: s.d,
        time: s._clock.elapsedMilliseconds / 1000 + 0.01,
        unread: (s.v?['unread'] as num? ?? 0).toInt(),
        sel: s.sel,
        bot: s._bot,
        walk: s._walking,
        fx: s._fx);
    c.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter o) => true;
}

/// Lignes d'écran et coins sombres
class _Crt extends CustomPainter {
  const _Crt();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = const Color(0x24000000);
    for (var y = 0.0; y < s.height; y += 4) {
      c.drawRect(Rect.fromLTWH(0, y + 2, s.width, 2), p);
    }
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const RadialGradient(radius: 0.85, colors: [Color(0x00000000), Color(0x00000000), Color(0x88000000)], stops: [0, .62, 1])
              .createShader(Offset.zero & s));
  }

  @override
  bool shouldRepaint(_Crt o) => false;
}
