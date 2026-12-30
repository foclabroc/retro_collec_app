part of 'connect4.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Pile de jaquettes (27/12) : empilement à un doigt, sans limite de temps.
//  · Duel en direct : parties `rc_rj` avec kind 'pile' (code client 'pl'), mêmes boîtes et mêmes vitesses,
//    la pile la plus haute gagne ; pile de l'adversaire en direct par LiveLink.sendPos (événement rjpos).
//  · Solo du jour : rc_pl_solo_* (mêmes lots que Rétro Jump et la course).
//  · Moteur et dessin : pl_engine.dart. SQL : sql/2026-12-27_pile_de_jaquettes.sql.
// ═══════════════════════════════════════════════════════════════════════════

String plBoxes(int n) => t('$n boîte${n > 1 ? 's' : ''}', '$n box${n == 1 ? '' : 'es'}');

final kPlDuel = DuelKind(
  code: 'pl',
  title: 'PILE DE JAQUETTES',
  liveSub: 'mêmes boîtes, mêmes vitesses · la pile la plus haute gagne',
  turnSub: '',
  list: () async => (await RcServer.rjList()).where((g) => g['kind'] == 'pile').toList(),
  online: () => RcServer.rjOnline('pile'),
  top: () => RcServer.rjTop('pile'),
  stats: () => RcServer.rjStats('pile'),
  invite: RcServer.plInvite,
  answer: RcServer.rjAnswer,
  thumb: (g) => const SizedBox(width: 40),
  page: (g) => PlGamePage(initial: g),
  liveOnly: true,
  header: const RjSoloCard(game: 'pl'),
);

/// Case de la Salle de jeux
class CoverPileTile extends StatefulWidget {
  const CoverPileTile({super.key});
  @override
  State<CoverPileTile> createState() => _CoverPileTileState();
}

class _CoverPileTileState extends State<CoverPileTile> {
  int invites = 0, online = 0;
  int _lastBadge = -1;

  @override
  void initState() {
    super.initState();
    _load();
    DuelWatch.i.addListener(_onWatch);
  }

  @override
  void dispose() {
    DuelWatch.i.removeListener(_onWatch);
    super.dispose();
  }

  void _onWatch() {
    final b = DuelWatch.i.live.length;
    if (b == _lastBadge) return;
    _lastBadge = b;
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([kPlDuel.list(), RcServer.rjOnline('pile')]);
      if (!mounted) return;
      setState(() {
        invites = r[0].where((g) => g['status'] == 'invite' && g['side'] == 2).length;
        online = r[1].length;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    const c = kPlColor;
    return Material(
      color: kPanel,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => Connect4Lobby(kind: kPlDuel)));
          _load();
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(colors: [c.withOpacity(0.14), Colors.transparent]),
            boxShadow: [BoxShadow(color: invites > 0 ? const Color(0xFFE24B4A).withOpacity(0.6) : c.withOpacity(0.2), blurRadius: 18, spreadRadius: -6)],
          ),
          foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: c.withOpacity(0.7), width: 2)),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(width: 100, height: 92, child: CustomPaint(painter: _PlThumbPainter())),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(t('Pile de jaquettes', 'Cover Stack'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 3),
                    Text(t('Empile tes jeux le plus haut possible : solo du jour avec lots, ou duel en direct ($kDuelWin pièces + 1 pixel)',
                            'Stack your games as high as you can: daily solo with prizes, or live duel ($kDuelWin coins + 1 pixel)'),
                        style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    if (online > 0) ...[
                      const SizedBox(height: 4),
                      Text(t('$online en ligne', '$online online'), style: const TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w800)),
                    ],
                    if (invites > 0) ...[
                      const SizedBox(height: 6),
                      PulsePill(t('⚔ $invites défi${invites > 1 ? 's' : ''}', '⚔ $invites challenge${invites > 1 ? 's' : ''}')),
                    ],
                  ]),
                ),
              ),
              const Padding(padding: EdgeInsets.only(right: 12), child: Center(child: Icon(Icons.play_arrow_rounded, color: c, size: 32))),
            ]),
          ),
        ),
      ),
    );
  }
}

class _PlThumbPainter extends CustomPainter {
  const _PlThumbPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(all, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4AA0D6), Color(0xFFFFCE96)]).createShader(all));
    const l = [(22.0, 54.0, Color(0xFF26317A)), (24.0, 52.0, Color(0xFFC42B26)), (24.0, 47.0, Color(0xFF0F5C4A)), (28.0, 43.0, Color(0xFFB85A17)), (44.0, 43.0, Color(0xFFC2376F))];
    for (final (i, (x, w, c)) in l.indexed) {
      final y = size.height - 8 - i * 13 - (i == 4 ? 5 : 0);
      if (i >= 3) {
        canvas.drawPath(Path()..addPolygon([Offset(x, y - 12), Offset(x + 7, y - 22), Offset(x + w + 7, y - 22), Offset(x + w, y - 12)], true), Paint()..color = Color.lerp(c, Colors.white, 0.45)!);
      }
      canvas.drawPath(Path()..addPolygon([Offset(x + w, y), Offset(x + w + 7, y - 10), Offset(x + w + 7, y - 22), Offset(x + w, y - 12)], true), Paint()..color = Color.lerp(c, Colors.black, 0.45)!);
      canvas.drawRect(Rect.fromLTWH(x, y - 12, w, 12), Paint()..color = c);
      canvas.drawRect(Rect.fromLTWH(x + 3, y - 9, 3, 6), Paint()..color = const Color(0xFFFFF6E0));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Appui n'importe où (ou espace / entrée / ↓) = poser
class PlInput extends StatelessWidget {
  final VoidCallback? onDrop;
  final Widget child;
  const PlInput({super.key, required this.onDrop, required this.child});

  @override
  Widget build(BuildContext context) => Focus(
        autofocus: true,
        onKeyEvent: (_, e) {
          final k = e.logicalKey;
          if (k != LogicalKeyboardKey.space && k != LogicalKeyboardKey.enter && k != LogicalKeyboardKey.arrowDown) return KeyEventResult.ignored;
          if (onDrop == null) return KeyEventResult.ignored; // partie finie : Entrée va aux boutons
          if (e is KeyDownEvent) onDrop!();
          return KeyEventResult.handled;
        },
        child: Listener(behavior: HitTestBehavior.opaque, onPointerDown: onDrop == null ? null : (_) => onDrop!(), child: child),
      );
}

double _plCam(double cam, int boxes, double dt) => cam + (max(0.0, (boxes - 5) * kPlBox) - cam) * min(1.0, dt * 6);

// ─── La partie en duel ─────────────────────────────────────────────────────

class PlGamePage extends StatefulWidget {
  final Map<String, dynamic> initial;
  final bool watch;
  const PlGamePage({super.key, required this.initial, this.watch = false});
  @override
  State<PlGamePage> createState() => _PlGamePageState();
}

class _PlGamePageState extends State<PlGamePage> with SingleTickerProviderStateMixin {
  late Map<String, dynamic> g = widget.initial;
  late final PlWorld world = PlWorld(_i(g['seed'], 1));
  late final PlHero hero = PlHero(world)..onSfx = RcAudio.sfx;
  final covers = PlCovers();
  final Map<int, PlTrack> tracks = {};
  Duration _skew = Duration.zero;
  Ticker? _ticker;
  double simT = 0, _nextPos = 0, _nextScore = 2, _cam = 0;
  bool _started = false, _finalSent = false, _resultShown = false, _timeUp = false;
  int _lastCount = 99;
  Timer? _poll;
  StreamSubscription? _rt, _pos;
  WatchCtl? _wctl;

  int get id => _i(g['id']);
  bool get watch => widget.watch;
  int get side => watch ? 1 : _i(g['side'], 1);
  int get oppSide => 3 - side;
  bool get playing => g['status'] == 'playing';
  Map get opp => g['opp'] as Map? ?? const {};
  Map get me => g['me'] as Map? ?? const {};
  String get oppName => opp['name'] as String? ?? '?';
  String get meName => watch ? me['name'] as String? ?? '?' : Game.i.name;

  /// Secondes depuis le départ (heure du serveur)
  double get _now {
    final s = DateTime.tryParse(g['start_at'] as String? ?? '');
    if (s == null) return -9;
    return DateTime.now().add(_skew).difference(s).inMicroseconds / 1e6;
  }

  @override
  void initState() {
    super.initState();
    _setSkew();
    tracks[side] = PlTrack(meName, side);
    tracks[oppSide] = PlTrack(oppName, oppSide);
    if (playing) _wctl = WatchCtl('rj', id, spectator: watch);
    if (watch) {
      LiveLink.i.watch('rj', id);
    } else {
      LiveLink.i.play('rj', id);
      DuelWatch.i.inGame++;
    }
    _pos = LiveLink.i.positions.listen(_onPos);
    _rt = LiveLink.i.events.listen((e) {
      if (e['game'] == 'rj' && _i(e['gid']) == id) _refresh();
    });
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _refresh());
    _ticker = createTicker(_onTick)..start();
    if (g['status'] == 'done') WidgetsBinding.instance.addPostFrameCallback((_) => _showResult());
    _refresh();
  }

  @override
  void dispose() {
    if (watch) {
      LiveLink.i.unwatch();
    } else {
      LiveLink.i.unplay();
      DuelWatch.i.inGame--;
      if (playing && !hero.dead && !_finalSent && _started) RcServer.rjScore(id, hero.score, true).catchError((_) => <String, dynamic>{});
    }
    _ticker?.dispose();
    _poll?.cancel();
    _rt?.cancel();
    _pos?.cancel();
    _wctl?.dispose();
    covers.dispose();
    super.dispose();
  }

  void _setSkew() {
    final now = DateTime.tryParse(g['now'] as String? ?? '');
    if (now != null) _skew = now.difference(DateTime.now());
  }

  Future<void> _refresh() async {
    try {
      final n = watch ? await RcServer.rjWatch(id) : await RcServer.rjState(id);
      if (mounted) _apply(n);
    } catch (_) {}
  }

  void _apply(Map<String, dynamic> n) {
    final wasPlaying = playing;
    final old = _skew;
    g = n;
    _setSkew();
    // l'heure du serveur sert au départ ; ensuite l'horloge ne doit plus bouger (la boîte sauterait)
    if (_started) _skew = old;
    final o = tracks[oppSide]!;
    o.score = max(o.score, _i(n['h_opp']));
    if (n['dead_opp'] == true) o.dead = true;
    if (watch) {
      tracks[1]!.score = max(tracks[1]!.score, _i(n['h_me']));
      if (n['dead_me'] == true) tracks[1]!.dead = true;
    }
    if (mounted) setState(() {});
    if (wasPlaying && !playing) _showResult();
  }

  void _onPos(Map<String, dynamic> p) {
    final s = _i(p['s']);
    if ((s != 1 && s != 2) || p['b'] is! List) return;
    if (!watch && s == side) return;
    tracks[s]!.add(_i(p['t']) / 1000, _i(p['sc']), p['b'] as List, _i(p['l']) / 1000, p['d'] == 1);
  }

  void _onTick(Duration _) {
    if (!mounted) return;
    final now = _now;
    if (!_started) {
      final left = (-now).ceil();
      if (left != _lastCount && left >= 0 && left <= 3 && playing) {
        _lastCount = left;
        RcAudio.sfx(left == 0 ? 'powerup' : 'tier');
      }
      if (now >= 0 && playing) {
        _started = true;
        simT = now;
        hero.t0 = now;
        _nextPos = now;
        _nextScore = now + 2;
      }
      setState(() {});
      return;
    }
    final dt = (now - simT).clamp(0.0, 0.1);
    simT = now;
    if (!watch && !hero.dead && !_timeUp && playing) {
      if (simT >= _nextPos) _sendPos();
      if (now >= kPlDuration) {
        _timeUp = true;
        _finish();
      } else if (simT >= _nextScore) {
        _nextScore = simT + 2;
        RcServer.rjScore(id, hero.score, false).then((n) {
          if (mounted) _apply(n);
        }).catchError((_) {});
      }
    }
    _cam = _plCam(_cam, watch ? tracks[1]!.score + 1 : hero.boxes.length, dt);
    setState(() {});
  }

  void _drop() {
    if (!_started || hero.dead || _timeUp || !playing) return;
    hero.drop(simT); // instant de la dernière image : ce qu'on voit est ce qu'on pose
    _sendPos();
    if (hero.dead) _finish();
  }

  void _sendPos() {
    _nextPos = simT + 0.5;
    final l = hero.boxes, last = l.length > 6 ? l.sublist(l.length - 6) : l;
    LiveLink.i.sendPos({
      's': side,
      't': (simT * 1000).round(),
      'l': (hero.t0 * 1000).round(),
      'sc': hero.score,
      'd': hero.dead ? 1 : 0,
      'b': [for (final b in last) ...[(b.x * 10).round(), (b.w * 10).round()]],
    });
  }

  Future<void> _finish() async {
    if (_finalSent) return;
    _finalSent = true;
    if (hero.dead) {
      RcAudio.lose();
      _sendPos();
    }
    for (var k = 0; k < 4; k++) {
      try {
        final n = await RcServer.rjScore(id, hero.score, true);
        if (mounted) _apply(n);
        return;
      } catch (_) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }
  }

  Future<void> _showResult() async {
    if (_resultShown || !mounted) return;
    _resultShown = true;
    final w = (g['winner'] as num?)?.toInt();
    if (watch) {
      RcAudio.sfx(w == 0 ? 'shield' : 'powerup');
      setState(() {});
      return;
    }
    if (w == side) {
      RcAudio.win();
    } else if (w == 0) {
      RcAudio.sfx('shield');
    } else if (!hero.dead) {
      RcAudio.lose();
    }
    Game.i.sync();
    Map<String, dynamic> stats = {};
    try {
      stats = await RcServer.rjStats('pile');
    } catch (_) {}
    if (!mounted) return;
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final again = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => _ResultDialog(g: g, side: side, stats: stats),
    );
    if (!mounted) return;
    if (again == true) {
      Navigator.of(context).pop({'pid': opp['pid'], 'name': opp['name'], 'avatar': _i(opp['avatar']), 'mode': 'live'});
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<bool> _confirmQuit() async {
    if (watch || !playing || hero.dead || _timeUp || !_started) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Abandonner ?', 'Give up?')),
        content: Text(t('Ta pile s\'arrêtera à ${plBoxes(hero.score)}.', 'Your pile will stop at ${plBoxes(hero.score)}.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('Continuer', 'Keep playing'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('Abandonner', 'Give up'))),
        ],
      ),
    );
    if (ok == true) {
      hero.dead = true;
      await _finish();
    }
    return ok == true;
  }

  Widget _chip(String name, int av, int score, Color c, {bool dead = false, bool right = false}) {
    final children = [
      _avatar(av, size: 30, ring: c),
      const SizedBox(width: 6),
      Flexible(
        child: Column(crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
          Text('${dead ? '💀 ' : ''}$score', style: pixelStyle(size: 12, color: c, shadow: false)),
        ]),
      ),
    ];
    return Expanded(child: Row(mainAxisAlignment: right ? MainAxisAlignment.end : MainAxisAlignment.start, children: right ? children.reversed.toList() : children));
  }

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final oppTr = tracks[oppSide]!, meTr = tracks[side]!;
    final w = (g['winner'] as num?)?.toInt();
    final done = g['status'] == 'done';
    final myScore = watch ? meTr.score : hero.score;
    final myDead = watch ? meTr.dead : hero.dead;
    final boxes = watch ? meTr.boxes : hero.boxes;
    double? curX;
    if (_started && playing && !_timeUp) {
      if (!watch && !hero.dead) curX = hero.curX(simT);
      if (watch && meTr.live) curX = world.xAt(meTr.score, boxes.last.x, simT - 0.15 - meTr.t0);
    }
    String? banner;
    if (!_started && playing) {
      final c = (-now).ceil();
      banner = c > 3 ? t('Prêt ?', 'Ready?') : c > 0 ? '$c' : 'GO !';
    } else if (done && watch) {
      banner = w == 0 ? t('Égalité !', 'Tie!') : '🏆 ${w == 1 ? meName : oppName}';
    } else if (!watch && hero.dead && !done) {
      banner = oppTr.dead ? t('En attente du résultat…', 'Waiting for the result…') : t('Pile finie : ${plBoxes(hero.score)} !\n$oppName doit faire mieux', 'Pile over: ${plBoxes(hero.score)}!\n$oppName must beat it');
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit() && mounted) Navigator.of(context).pop();
      },
      child: WatchLayer(
        ctl: _wctl,
        child: Scaffold(
          backgroundColor: const Color(0xFF07051A),
          appBar: AppBar(
            title: Text(t('PILE DE JAQUETTES', 'COVER STACK'), style: pixelStyle(size: 12)),
            actions: [WatchersChip(_wctl), const SizedBox(width: 6)],
          ),
          body: SafeArea(
            top: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                child: Row(children: [
                  _chip(watch ? meName : t('Toi', 'You'), watch ? _i(me['avatar']) : Game.i.avatar, myScore, _kGoldHi, dead: myDead),
                  _chip(oppName, _i(opp['avatar']), oppTr.score, kPlColor, dead: oppTr.dead, right: true),
                ]),
              ),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: kPlW / kPlH,
                    child: PlInput(
                      onDrop: watch || hero.dead || !playing ? null : _drop,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(fit: StackFit.expand, children: [
                          CustomPaint(
                            painter: PlPainter(
                              world: world,
                              covers: covers,
                              boxes: boxes,
                              cam: _cam,
                              time: simT,
                              curX: curX,
                              fx: watch ? const [] : hero.fx,
                              combo: watch || hero.dead ? 0 : hero.combo,
                              rival: oppTr,
                              lines: [if (oppTr.score > 0) (oppTr.score, '${oppTr.dead ? '🏁 ' : ''}${oppTr.name}', kPlColor)],
                            ),
                          ),
                          if (banner != null)
                            Center(
                              child: Container(
                                margin: const EdgeInsets.all(20),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(14)),
                                child: Text(px(banner), textAlign: TextAlign.center, style: pixelStyle(size: banner.length <= 4 ? 30 : 12, color: Colors.white, shadow: false).copyWith(height: 1.6)),
                              ),
                            ),
                          if (!_started && playing && !watch) _plHint(),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
              if (duelTour(g))
                Padding(padding: const EdgeInsets.only(bottom: 6, top: 2), child: Text(duelTourNote(g), textAlign: TextAlign.center, style: const TextStyle(color: kGold, fontSize: 11.5, fontWeight: FontWeight.w800)))
              else if (watch && duelFriendly(g))
                Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(duelFriendlyText, style: const TextStyle(color: Colors.white54, fontSize: 11.5))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Mode d'emploi pendant le compte à rebours
Widget _plHint() => Positioned(
      left: 12,
      right: 12,
      bottom: 14,
      child: Text(
        t('Touche l\'écran (ou espace) pour poser la boîte. Ce qui dépasse est coupé.\n3 parfaites de suite : la pile s\'élargit !',
            'Tap the screen (or space) to drop the box. Anything sticking out is cut off.\n3 perfects in a row: the pile gets wider!'),
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700, shadows: [Shadow(color: Colors.black, blurRadius: 4), Shadow(color: Colors.black, blurRadius: 8)]),
      ),
    );

// ─── Une partie solo ───────────────────────────────────────────────────────

class PlSoloRunPage extends StatefulWidget {
  final Map<String, dynamic> start; // {run, seed, day, best}
  const PlSoloRunPage({super.key, required this.start});
  @override
  State<PlSoloRunPage> createState() => _PlSoloRunPageState();
}

class _PlSoloRunPageState extends State<PlSoloRunPage> with SingleTickerProviderStateMixin {
  late Map<String, dynamic> st = widget.start;
  late PlWorld world;
  late PlHero hero;
  final covers = PlCovers();
  Ticker? _ticker;
  Duration? _t0; // instant du « GO » (temps du ticker)
  double simT = -3, _cam = 0;
  int _lastCount = 99;
  bool _sent = false;
  Map<String, dynamic>? _result;
  List<Map> _top = [];

  int get best => _i(st['best']);

  @override
  void initState() {
    super.initState();
    DuelWatch.i.inGame++; // pas de fenêtre de défi pendant la partie
    _reset();
    _ticker = createTicker(_onTick)..start();
    RcServer.soloBoard('pl').then((b) {
      if (mounted) setState(() => _top = ((b['top'] as List?) ?? const []).cast<Map>().take(3).toList());
    }).catchError((_) {});
  }

  void _reset() {
    world = PlWorld(_i(st['seed'], 1));
    hero = PlHero(world)..onSfx = RcAudio.sfx;
    simT = -3;
    _cam = 0;
    _t0 = null;
    _lastCount = 99;
    _sent = false;
    _result = null;
  }

  @override
  void dispose() {
    DuelWatch.i.inGame--;
    _ticker?.dispose();
    covers.dispose();
    // quitter en cours : la hauteur atteinte compte, et je ne suis plus « en partie »
    if (!_sent) RcServer.soloEnd('pl', _i(st['run']), hero.score).catchError((_) => <String, dynamic>{});
    super.dispose();
  }

  void _onTick(Duration el) {
    if (!mounted) return;
    _t0 ??= el + const Duration(seconds: 3);
    final now = (el - _t0!).inMicroseconds / 1e6;
    final dt = (now - simT).clamp(0.0, 0.1);
    simT = now;
    final c = now < 0 ? (-now).ceil() : 0;
    if (c != _lastCount) {
      _lastCount = c;
      RcAudio.sfx(c == 0 ? 'powerup' : 'tier');
    }
    if (now >= kPlDuration && !hero.dead) {
      hero.dead = true;
      _end();
    }
    _cam = _plCam(_cam, hero.boxes.length, dt);
    setState(() {});
  }

  void _drop() {
    if (simT < 0 || hero.dead) return;
    hero.drop(simT);
    if (hero.dead) _end();
  }

  Future<void> _end() async {
    if (_sent) return;
    _sent = true;
    RcAudio.lose();
    for (var k = 0; k < 3; k++) {
      try {
        final r = await RcServer.soloEnd('pl', _i(st['run']), hero.score);
        if (!mounted) return;
        if (r['record'] == true) RcAudio.win();
        setState(() => _result = r);
        return;
      } catch (_) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    if (mounted) setState(() => _result = {'score': hero.score, 'error': true});
  }

  Future<void> _again() async {
    try {
      final s = await RcServer.soloStart('pl');
      if (!mounted) return;
      setState(() {
        st = s;
        _reset();
      });
    } catch (e) {
      toast(errText(e));
    }
  }

  Widget _resultBox() {
    final r = _result!;
    final rank = r['rank'], rec = r['record'] == true;
    return Center(
      child: Container(
        margin: const EdgeInsets.all(22),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        decoration: BoxDecoration(color: const Color(0xEE141A4C), borderRadius: BorderRadius.circular(16), border: Border.all(color: kPlColor, width: 1.5)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(rec ? t('NOUVEAU RECORD !', 'NEW BEST!') : t('PILE FINIE !', 'PILE OVER!'), style: pixelStyle(size: 12, color: rec ? _kGoldHi : Colors.white, shadow: false)),
          const SizedBox(height: 10),
          Text('${_i(r['score'])}', style: pixelStyle(size: 26, color: Colors.white, shadow: false)),
          Text(t('boîtes empilées · ${hero.perfect} parfaite${hero.perfect > 1 ? 's' : ''}', 'boxes stacked · ${hero.perfect} perfect'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          if (r['error'] == true)
            Text(t('Score pas envoyé (réseau)', 'Score not sent (network)'), style: const TextStyle(color: Color(0xFFFF8A95)))
          else
            Text(
              rank != null ? t('Ton meilleur : ${r['best']} · ${rank}e sur ${r['players']}', 'Your best: ${r['best']} · #$rank of ${r['players']}') : t('Ton meilleur : ${r['best']}', 'Your best: ${r['best']}'),
              style: const TextStyle(color: Colors.white70),
            ),
          const SizedBox(height: 12),
          Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 8, children: [
            OutlinedButton(onPressed: () => Navigator.of(context).pop(r['error'] == true ? null : r), child: Text(t('Classement', 'Ranking'))),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: kPlColor, foregroundColor: const Color(0xFF3A0A20)),
              onPressed: _again,
              icon: const Icon(Icons.replay),
              label: Text(t('Rejouer', 'Play again'), style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = simT < 0 ? (-simT).ceil() : 0;
    return Scaffold(
      backgroundColor: const Color(0xFF07051A),
      appBar: AppBar(
        title: Text(t('SOLO DU JOUR', 'DAILY SOLO'), style: pixelStyle(size: 12)),
        actions: [
          Center(child: Text('${hero.score}', style: pixelStyle(size: 16, color: kPlColor, shadow: false))),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: AspectRatio(
            aspectRatio: kPlW / kPlH,
            child: PlInput(
              onDrop: hero.dead ? null : _drop,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(fit: StackFit.expand, children: [
                  CustomPaint(
                    painter: PlPainter(
                      world: world,
                      covers: covers,
                      boxes: hero.boxes,
                      cam: _cam,
                      time: simT,
                      curX: simT >= 0 && !hero.dead ? hero.curX(simT) : null,
                      fx: hero.fx,
                      combo: hero.dead ? 0 : hero.combo,
                      lines: [
                        for (var k = 0; k < _top.length; k++)
                          if (_top[k]['me'] != true) (_i(_top[k]['score']), '${_kPlaceIcons[k]} ${_top[k]['name']} ${_top[k]['score']}', k == 0 ? _kGoldHi : Colors.white),
                        if (best > 0) (best, t('🏁 Ton record $best', '🏁 Your best $best'), kPlColor),
                      ],
                    ),
                  ),
                  if (count > 0)
                    Center(child: Text('$count', style: pixelStyle(size: 34, color: Colors.white)))
                  else if (simT < 0.6)
                    Center(child: Text('GO !', style: pixelStyle(size: 30, color: _kGoldHi))),
                  if (count > 0) _plHint(),
                  if (hero.dead && _result == null) const Center(child: CircularProgressIndicator(color: kPlColor)),
                  if (_result != null) _resultBox(),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
