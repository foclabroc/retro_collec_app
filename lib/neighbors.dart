import 'package:flutter/material.dart';

import 'audio.dart';
import 'cab_games.dart';
import 'connect4.dart';
import 'cards.dart';
import 'duel_watch.dart';
import 'farm.dart';
import 'farm_page.dart';
import 'game.dart';
import 'packs.dart';
import 'arcade.dart';
import 'live_events.dart';
import 'missing.dart';
import 'main.dart';
import 'notifs.dart';
import 'profile.dart';
import 'server.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Village (ex-Voisinage, 02/01/2027) : une ferme par joueur, classées par score.
// Toucher une ferme l'ouvre (farm_page.dart) : champ, borne jouable, boîte aux lettres,
// fiche du joueur. 🎁 : offrir un paquet.
// ═══════════════════════════════════════════════════════════════════════════

/// Offre le paquet du jour à un joueur (avec confirmation). Vrai si offert.
Future<bool> giftPack(BuildContext context, String pid, String name) async {
  if (!Notifs.i.canGift) {
    toast(t('Tu as déjà offert tes 3 paquets aujourd\'hui, reviens demain !', 'You already gave your 3 packs today, come back tomorrow!'));
    return false;
  }
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(t('Offrir un paquet ?', 'Give a pack?')),
      content: Text(t('$name recevra un paquet de 5 cartes à ouvrir. C\'est gratuit pour toi : 3 paquets par jour, un par joueur (il t\'en reste ${Notifs.i.giftsLeft}).',
          '$name will receive a 5-card pack to open. It\'s free for you: 3 packs a day, one per player (${Notifs.i.giftsLeft} left).')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('Annuler', 'Cancel'))),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: const Color(0xFF2A1800)),
          onPressed: () => Navigator.pop(ctx, true),
          icon: const Icon(Icons.card_giftcard),
          label: Text(t('Offrir', 'Give')),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await RcServer.gift(pid);
    kGiftedToday.add(pid);
    RcAudio.sfx('powerup');
    toast(t('🎁 Paquet offert à $name !', '🎁 Pack given to $name!'));
    await Notifs.i.refresh();
    return true;
  } catch (e) {
    toast(errText(e));
    Notifs.i.refresh();
    return false;
  }
}

class NeighborsScreen extends StatefulWidget {
  const NeighborsScreen({super.key});
  @override
  State<NeighborsScreen> createState() => NeighborsScreenState();
}

/// Le village : la ferme de chaque joueur (sa borne, son panneau, ses plantes), classées par score.
class NeighborsScreenState extends State<NeighborsScreen> {
  static NeighborsScreenState? current;
  static String? pendingPid; // ferme à ouvrir dès que le village est chargé (liste « En ligne » du menu)
  List<Map<String, dynamic>>? rows;
  Map<String, dynamic>? mine; // moi si je ne suis pas dans les 100 premiers
  String query = '';
  bool searching = false;
  String filter = ''; // '' / water / rob
  String? error;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    current = this;
    load();
  }

  @override
  void dispose() {
    if (current == this) current = null;
    scroll.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final q = query.trim();
      final side = Future.wait([CabBoard.load(), FarmBoard.load()]); // bornes et fermes, en même temps
      final r = q.isEmpty ? await RcServer.board() : await _search(q);
      final me = r.where((p) => p['pid'] == Game.i.pid).firstOrNull;
      if (me != null) {
        Game.i.house = me['house'] as String? ?? Game.i.house;
        if (q.isEmpty) mine = null;
      } else if (q.isEmpty) {
        mine = await RcServer.myFloor().catchError((_) => null);
        if (mine != null) Game.i.house = mine!['house'] as String? ?? Game.i.house;
      }
      await side;
      if (!mounted || q != query.trim()) return;
      setState(() {
        rows = r;
        error = null;
      });
      final p = pendingPid;
      if (p != null && q.isEmpty) {
        pendingPid = null;
        WidgetsBinding.instance.addPostFrameCallback((_) => goTo(p));
      }
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    }
  }

  /// Recherche par pseudo (serveur) ou par nom de ferme (classement déjà chargé)
  Future<List<Map<String, dynamic>>> _search(String q) async {
    final r = await RcServer.find(q);
    final board = await RcServer.board();
    final k = q.toLowerCase();
    final rank = {for (var i = 0; i < board.length; i++) board[i]['pid']: i + 1};
    final seen = {for (final p in r) p['pid']};
    return [
      for (final p in r) {...p, 'rank': p['rank'] ?? rank[p['pid']]},
      for (final p in board)
        if (!seen.contains(p['pid']) && FarmBoard.of(p['pid'] as String).nameFor(p['name'] as String? ?? '?').toLowerCase().contains(k)) {...p, 'rank': rank[p['pid']]},
    ];
  }

  /// Fermes seulement (temps réel : quelqu'un a planté, arrosé, récolté…)
  Future<void> loadFarms() async {
    await FarmBoard.load();
    if (mounted) setState(() {});
  }

  List<FloorData> get _floors {
    final ranked = query.trim().isEmpty;
    final list = [for (var i = 0; i < (rows ?? const []).length; i++) FloorData.of(rows![i], rank: ranked ? i + 1 : null)];
    if (ranked && mine != null && !list.any((f) => f.me)) list.add(FloorData.of(mine!));
    return list;
  }

  /// Joueur du village (null s'il n'y est pas)
  FloorData? floorOf(String pid) => _floors.where((f) => f.pid == pid).firstOrNull;

  /// Ouvre la ferme d'un joueur
  void goTo(String pid) {
    final f = floorOf(pid);
    if (f != null) _open(f);
  }

  Future<void> _open(FloorData f) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => FarmPage(d: f)));
    if (mounted) setState(() {});
  }

  void goMe() => _open(_floors.where((f) => f.me).firstOrNull ?? FarmPage.mine());

  Future<void> _editTheme() async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const FloorThemePage()));
    if (ok == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    farmFontReady();
    return ListenableBuilder(
      listenable: Listenable.merge([Game.i, Notifs.i]),
      builder: (context, _) {
        return Column(children: [
          TabHeader(t('Village', 'Village'), icon: 'neighbors', actions: [
            if (Notifs.i.gifts > 0)
              IconButton(
                tooltip: t('Mes cadeaux', 'My gifts'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GiftsPage())),
                icon: countBadge(Notifs.i.gifts, const Icon(Icons.card_giftcard, color: kGold)),
              ),
            IconButton(
              tooltip: t('Chercher', 'Search'),
              onPressed: () => setState(() => searching = true),
              icon: const Icon(Icons.search),
            ),
          ]),
          // raccourcis sous le titre (le titre garde toute sa taille)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Row(children: [
              _onlineButton(),
              const SizedBox(width: 6),
              for (final (icon, label, onTap) in <(IconData, String, VoidCallback)>[
                (Icons.agriculture, t('Ma ferme', 'My farm'), () => goMe()),
                (Icons.tune, t('Jeu & style', 'Game & style'), () => _editTheme()),
                (Icons.person, t('Profil', 'Profile'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyProfilePage()))),
              ]) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Colors.black.withOpacity(0.25),
                    ),
                    onPressed: onTap,
                    icon: Icon(icon, size: 16),
                    label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
                if (icon != Icons.person) const SizedBox(width: 6),
              ],
            ]),
          ),
          // mes cartes manquantes chez les voisins
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  side: const BorderSide(color: kGold),
                  foregroundColor: kGold,
                  backgroundColor: Colors.black.withOpacity(0.25),
                ),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MissingFinderPage())),
                icon: const Icon(Icons.travel_explore, size: 18),
                label: Text(t('Trouver mes cartes manquantes chez les voisins', 'Find my missing cards at neighbors'),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          // filtres de la ferme + cadeaux du jour
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Row(children: [
              for (final (id, icon, label) in [('water', Icons.water_drop, t('À arroser', 'To water')), ('rob', Icons.back_hand, t('À voler', 'To steal'))]) ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    backgroundColor: filter == id ? kGold : Colors.black.withOpacity(0.25),
                    foregroundColor: filter == id ? const Color(0xFF2A1800) : null,
                  ),
                  onPressed: () => setState(() => filter = filter == id ? '' : id),
                  icon: Icon(icon, size: 15),
                  label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 6),
              ],
              const Spacer(),
              Icon(Icons.card_giftcard, size: 16, color: Notifs.i.canGift ? kGold : Colors.white38),
              const SizedBox(width: 4),
              Text(
                Notifs.i.canGift ? t('${Notifs.i.giftsLeft} à offrir', '${Notifs.i.giftsLeft} to give') : t('0 à offrir', '0 to give'),
                style: TextStyle(color: Notifs.i.canGift ? kGold : Colors.white38, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ]),
          ),
          if (searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        searching = false;
                        query = '';
                      });
                      load();
                    },
                  ),
                  hintText: t('Chercher une ferme ou un joueur', 'Search a farm or a player'),
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0x33000000),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                onChanged: (v) {
                  query = v;
                  load();
                },
              ),
            ),
          Expanded(child: _village()),
        ]);
      },
    );
  }

  /// « 🟢 3 en ligne » : la liste des joueurs connectés (défier, aller à leur ferme)
  Widget _onlineButton() {
    final on = _floors.where((f) => f.online && !f.me).toList();
    const teal = Color(0xFF5DCAA5);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        visualDensity: VisualDensity.compact,
        side: const BorderSide(color: teal, width: 1.5),
        backgroundColor: teal.withOpacity(0.14),
        foregroundColor: const Color(0xFF9FE0C4),
      ),
      onPressed: () => _onlineSheet(context, on, goTo),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: teal, boxShadow: [BoxShadow(color: teal, blurRadius: 6)])),
        const SizedBox(width: 6),
        Text('${on.length}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
      ]),
    );
  }

  Widget _village() {
    if (error != null) {
      return Center(child: TextButton(onPressed: load, child: Text('$error\n${t('Réessayer', 'Retry')}', textAlign: TextAlign.center)));
    }
    if (rows == null) return const Center(child: CircularProgressIndicator(color: kGold));
    final all = _floors;
    final me = all.where((f) => f.me).firstOrNull;
    final list = [
      // ma ferme épinglée en premier, puis tout le classement (moi compris, à ma place)
      if (me != null && filter.isEmpty && query.trim().isEmpty) (me, true),
      for (final f in all)
        if (filter.isEmpty || (!f.me && (filter == 'water' ? FarmBoard.of(f.pid).toWater : FarmBoard.of(f.pid).toRob) > 0)) (f, false),
    ];
    return LayoutBuilder(builder: (context, box) {
      final cols = (box.maxWidth / 185).floor().clamp(2, 7);
      const gap = 10.0;
      final w = (box.maxWidth - 24 - gap * (cols - 1)) / cols;
      return RefreshIndicator(
        onRefresh: load,
        child: list.isEmpty
            ? ListView(children: [
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(t('Aucune ferme ici pour le moment.', 'No farm here right now.'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
                ),
              ])
            : GridView.builder(
                controller: scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols, crossAxisSpacing: gap, mainAxisSpacing: gap, mainAxisExtent: (w - 14) * kFarmH / kFarmW + 14 + 156),
                itemCount: list.length,
                itemBuilder: (_, i) => FarmTile(
                  key: ValueKey('${list[i].$1.pid}${list[i].$2}'),
                  d: list[i].$1,
                  pinned: list[i].$2,
                  onTap: () => _open(list[i].$1),
                  onGift: list[i].$1.me
                      ? null
                      : () => giftPack(context, list[i].$1.pid, list[i].$1.name).then((_) {
                            if (mounted) setState(() {});
                          }),
                ),
              ),
      );
    });
  }
}

/// Une ferme du village : miniature (de nuit si le joueur est parti), nom, rang, score, cartes, pièces, pixels
class FarmTile extends StatelessWidget {
  final FloorData d;
  final bool pinned;
  final VoidCallback onTap;
  final VoidCallback? onGift;
  const FarmTile({super.key, required this.d, required this.onTap, this.onGift, this.pinned = false});

  @override
  Widget build(BuildContext context) {
    final f = FarmBoard.of(d.pid);
    final r = d.rank;
    const dim = Color(0xFFB3AEE6), ink = Color(0xFFF6F4FF), green = Color(0xFF9BE564);
    final edge = !pinned && r != null && r <= 3
        ? const [Color(0xFFFFD34D), Color(0xFFD6D9EA), Color(0xFFD98A5A)][r - 1]
        : d.me
            ? const Color(0xFF4CC274)
            : const Color(0xFF35327A);
    final gifted = kGiftedToday.contains(d.pid);
    final status = d.busy
        ? (d.solo ? t('en solo', 'playing solo') : t('en partie', 'in a game'))
        : d.online
            ? t('en ligne', 'online')
            : lastSeenShort(d.seenAt);
    Widget line(List<InlineSpan> s, [Color c = dim]) =>
        Text.rich(TextSpan(children: s), maxLines: 1, overflow: TextOverflow.ellipsis, style: vt(18, color: c));
    return Material(
      color: d.me ? const Color(0xFF1C4A3C) : const Color(0xFF1E1C4A),
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: edge, width: 4)),
          padding: const EdgeInsets.all(3),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Stack(children: [
              FarmThumb(f: f, d: d, unread: d.me ? Notifs.i.farmMail : 0),
              if (onGift != null && (Notifs.i.canGift || gifted))
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Material(
                    color: gifted ? const Color(0xAA35327A) : const Color(0xFFC2376F),
                    child: InkWell(
                      onTap: gifted ? null : onGift,
                      child: SizedBox(
                          width: 36, height: 32, child: Icon(gifted ? Icons.check : Icons.card_giftcard, size: 18, color: gifted ? Colors.white60 : Colors.white)),
                    ),
                  ),
                ),
            ]),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(5, 5, 3, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(f.nameFor(d.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: vt(21, color: kGold, bold: true)),
                  line([TextSpan(text: '${r == null ? '' : 'n° $r · '}${d.me ? t('Toi', 'You') : d.name}')]),
                  Row(children: [
                    Container(width: 9, height: 9, margin: const EdgeInsets.only(right: 5), color: d.busy ? const Color(0xFFFFB347) : d.online ? green : const Color(0xFF5A577E)),
                    Expanded(child: line([TextSpan(text: status)], d.online ? green : dim)),
                  ]),
                  line([TextSpan(text: '${fmt(d.score)} points')], ink),
                  line([TextSpan(text: '${t('${fmt(d.cards)} cartes', '${fmt(d.cards)} cards')}, ${pctOf(d.cards)}')], ink),
                  Row(children: [
                    Container(width: 9, height: 9, color: const Color(0xFFFFD34D)),
                    const SizedBox(width: 5),
                    Flexible(child: line([TextSpan(text: fmt(d.coins))], ink)),
                    const SizedBox(width: 12),
                    Container(width: 9, height: 9, color: const Color(0xFF56E1E8)),
                    const SizedBox(width: 5),
                    Flexible(child: line([TextSpan(text: fmt(d.pixels))], ink)),
                  ]),
                  if (d.me)
                    line([
                      TextSpan(
                          text: f.ripe > 0
                              ? t('${f.ripe} à récolter', '${f.ripe} to harvest')
                              : Notifs.i.farmMail > 0
                                  ? t('${Notifs.i.farmMail} message(s)', '${Notifs.i.farmMail} message(s)')
                                  : t('Ta ferme', 'Your farm'))
                    ], green)
                  else
                    line([
                      if (f.toWater > 0) TextSpan(text: t('${f.toWater} à arroser ', '${f.toWater} to water '), style: vt(18, color: green)),
                      if (f.toRob > 0) TextSpan(text: t('${f.toRob} à voler', '${f.toRob} to steal'), style: vt(18, color: const Color(0xFFFF8FA3))),
                    ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Choix du jeu pour défier un joueur en ligne (depuis sa ferme)
Future<void> showChallenge(BuildContext context, FloorData f) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: kBg,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: _OnlineRow(
            f: f,
            open: true,
            onFloor: () => Navigator.pop(ctx),
          ),
        ),
      ),
    );

/// Mon profil (réglages compris), ouvert depuis le Voisinage
class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(t('Mon profil', 'My profile')),
        ),
        body: const ProfileScreen(embedded: true),
      );
}

/// Une ligne de la liste « En ligne » : défier (4 en ligne ou Console Wars) ou aller à sa ferme
class _OnlineRow extends StatefulWidget {
  final FloorData f;
  final VoidCallback onFloor;
  final bool open; // choix du jeu déjà déplié
  const _OnlineRow({required this.f, required this.onFloor, this.open = false});
  @override
  State<_OnlineRow> createState() => _OnlineRowState();
}

class _OnlineRowState extends State<_OnlineRow> {
  late bool pick = widget.open;

  void _challenge(DuelKind kind) {
    final f = widget.f;
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(MaterialPageRoute(builder: (_) => Connect4Lobby(kind: kind, inviteOnOpen: (f.pid, f.name, f.avatar))));
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.f;
    const rich = true; // parties gratuites : tout le monde peut être défié
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF5DCAA5)),
            child: avatarWidget(f.avatar, size: 36),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
              f.busy
                  ? Text(f.solo ? t('🎮 En solo', '🎮 Playing solo') : t('⚔ En partie', '⚔ In a game'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFFFFB347)))
                  : Text(
                      rich
                          ? t('${f.rank == null ? '' : '#${f.rank} · '}${f.score} pts', '${f.rank == null ? '' : '#${f.rank} · '}${f.score} pts')
                          : t('Moins de 50 pièces : ne peut pas être défié', 'Under 50 coins: can\'t be challenged'),
                      style: const TextStyle(fontSize: 11.5, color: Colors.white60)),
            ]),
          ),
          f.solo
              ? FilledButton(
                  onPressed: null,
                  style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: Text(t('🎮 En solo', '🎮 Solo'), style: const TextStyle(fontWeight: FontWeight.w900)),
                )
              : f.busy
              ? FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF7B3DFF), foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                  onPressed: () {
                    final nav = Navigator.of(context);
                    final ctx = HomeShellState.current?.context ?? context;
                    nav.pop();
                    watchPlayer(ctx, f.pid);
                  },
                  child: Text(t('👁 Regarder', '👁 Watch'), style: const TextStyle(fontWeight: FontWeight.w900)),
                )
              : FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: const Color(0xFF2A1800), visualDensity: VisualDensity.compact),
                  onPressed: rich ? () => setState(() => pick = !pick) : null,
                  child: Text(t('⚔ Défier', '⚔ Challenge'), style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
          const SizedBox(width: 6),
          OutlinedButton(
            style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: widget.onFloor,
            child: Text(widget.open ? t('Fermer', 'Close') : t('Ferme', 'Farm')),
          ),
        ]),
        if (pick)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 48),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC3202E), foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                onPressed: () => _challenge(kC4Duel),
                child: Text(t('🔴 4 en ligne', '🔴 Connect 4'), style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1C7ED6), foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                onPressed: () => _challenge(kBsDuel),
                child: const Text('🚢 Console Wars', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E9E6A), foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                onPressed: () => _challenge(kRjDuel),
                child: const Text('🚀 Rétro Jump', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE08A1E), foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                onPressed: () => _challenge(kRnDuel),
                child: Text('🏃 ${t('Course', 'Cover Run')}', style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC2376F), foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                onPressed: () => _challenge(kPlDuel),
                child: Text('📚 ${t('Pile', 'Cover Stack')}', style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ]),
          ),
      ]),
    );
  }
}

/// Joueurs en ligne (gardés 60 s pour ne pas recharger la salle à chaque ouverture du menu)
class OnlineNow {
  static DateTime? _at;
  static List<FloorData>? _list;
  static List<FloorData>? get cached => _list;

  static Future<List<FloorData>> get({bool force = false}) async {
    if (!force && _list != null && _at != null && DateTime.now().difference(_at!) < const Duration(seconds: 15)) return _list!;
    final r = await RcServer.board();
    _list = [for (var i = 0; i < r.length; i++) FloorData.of(r[i], rank: i + 1)].where((f) => f.online && !f.me).toList();
    _at = DateTime.now();
    return _list!;
  }
}

/// Liste « En ligne » ouverte depuis le panneau latéral ; « Ferme » ouvre sa ferme au Village
Future<void> showOnlinePlayers(BuildContext context) async {
  List<FloorData> on;
  try {
    on = await OnlineNow.get(force: true);
  } catch (e) {
    toast(errText(e));
    return;
  }
  if (!context.mounted) return;
  _onlineSheet(context, on, (pid) {
    final n = NeighborsScreenState.current;
    HomeShellState.current?.goTo(5);
    if (n != null && n.rows != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => n.goTo(pid));
    } else {
      NeighborsScreenState.pendingPid = pid;
    }
  });
}

/// Case « Joueurs en ligne » du panneau latéral (nombre de connectés, liste au toucher)
class OnlineMenuTile extends StatefulWidget {
  final bool compact; // barre latérale étroite (tablette)
  final VoidCallback? beforeOpen; // fermer le menu avant d'ouvrir la liste
  const OnlineMenuTile({super.key, this.compact = false, this.beforeOpen});
  @override
  State<OnlineMenuTile> createState() => _OnlineMenuTileState();
}

class _OnlineMenuTileState extends State<OnlineMenuTile> {
  int? n = OnlineNow.cached?.length;

  @override
  void initState() {
    super.initState();
    // le nombre arrive avec le ping des duels (toutes les 10-20 s) ; la liste complète seulement au départ
    DuelWatch.i.addListener(_ping);
    if (DuelWatch.i.online != null) {
      n = DuelWatch.i.online;
    } else {
      OnlineNow.get().then((l) {
        if (mounted && DuelWatch.i.online == null) setState(() => n = l.length);
      }).catchError((_) {});
    }
  }

  void _ping() {
    final v = DuelWatch.i.online;
    if (v != null && v != n && mounted) setState(() => n = v);
  }

  @override
  void dispose() {
    DuelWatch.i.removeListener(_ping);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF5DCAA5);
    final dot = Container(
        width: 10, height: 10, decoration: const BoxDecoration(shape: BoxShape.circle, color: teal, boxShadow: [BoxShadow(color: teal, blurRadius: 6)]));
    void open() {
      final ctx = HomeShellState.current?.context ?? context;
      widget.beforeOpen?.call();
      showOnlinePlayers(ctx);
    }

    if (widget.compact) {
      return Tooltip(
        message: t('Joueurs en ligne', 'Online players'),
        child: InkWell(
          onTap: open,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                dot,
                const SizedBox(width: 5),
                Text(n == null ? '…' : '$n', style: const TextStyle(fontWeight: FontWeight.w900, color: teal)),
              ]),
              const SizedBox(height: 2),
              Text(t('En ligne', 'Online'), style: const TextStyle(fontSize: 10.5, color: Colors.white60)),
            ]),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Material(
        color: teal.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: open,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: teal.withOpacity(0.6))),
            child: Row(children: [
              dot,
              const SizedBox(width: 10),
              Expanded(child: Text(t('Joueurs en ligne', 'Online players'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5))),
              Text(n == null ? '…' : '$n', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: teal)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Colors.white38),
            ]),
          ),
        ),
      ),
    );
  }
}

void _onlineSheet(BuildContext context, List<FloorData> on, void Function(String pid) goTo) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF12173F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _OnlineSheet(on: on, goTo: goTo),
    );
  }

/// Liste « En ligne » qui se met à jour en direct (arrivées, départs, parties commencées / finies)
class _OnlineSheet extends StatefulWidget {
  final List<FloorData> on;
  final void Function(String pid) goTo;
  const _OnlineSheet({required this.on, required this.goTo});
  @override
  State<_OnlineSheet> createState() => _OnlineSheetState();
}

class _OnlineSheetState extends State<_OnlineSheet> {
  late List<FloorData> on = widget.on;

  @override
  void initState() {
    super.initState();
    LiveEvents.online.addListener(_reload);
  }

  @override
  void dispose() {
    LiveEvents.online.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      final l = await OnlineNow.get(force: true);
      if (mounted) setState(() => on = l);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext ctx) {
    final goTo = widget.goTo;
    return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 10),
            Text(t('🟢 En ligne maintenant', '🟢 Online now'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 8),
            // duels en direct à regarder
            WatchList(header: (n) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(t('👁 Duels en direct', '👁 Live duels'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFFCDB4FF))),
                )),
            if (on.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(t('Personne d\'autre en ligne pour l\'instant', 'Nobody else online right now'), style: const TextStyle(color: Colors.white54)),
              ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final f in on) _OnlineRow(f: f, onFloor: () {
                  Navigator.pop(ctx);
                  goTo(f.pid);
                }),
              ]),
            ),
            const SizedBox(height: 6),
            Text(t('Connectés il y a moins d\'1 min · « Défier » lance un défi en direct (gratuit, le gagnant gagne 150 pièces)',
                    'Seen less than 1 min ago · « Challenge » sends a live challenge (free, the winner gets 150 coins)'),
                style: const TextStyle(color: Colors.white54, fontSize: 11.5)),
          ]),
        ),
    );
  }
}
