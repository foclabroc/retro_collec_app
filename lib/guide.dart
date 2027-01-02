import 'cartouches.dart';
import 'package:flutter/material.dart';

import 'arcade.dart';

import 'farm.dart';
import 'game.dart';
import 'cards.dart';
import 'layout.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Guide du jeu : comment marchent le score, les paquets, la Bourse, les duels…
// Ouvert depuis le menu latéral (GuideMenuTile). Valeurs reprises du serveur
// (sql/schema) ; chances et prix lus en direct (rcLive, kPackPrice) quand ils
// existent. Si une règle change côté serveur, mettre ce texte à jour.
// ═══════════════════════════════════════════════════════════════════════════

class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final sections = _sections();
    return MaxWidth(
      child: Scaffold(
        appBar: AppBar(title: Text(t('Guide du jeu', 'Game guide'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
              child: Text(
                t('Tout ce qu\'il faut savoir pour compléter ta collection. Touche un thème pour l\'ouvrir.',
                    'Everything you need to complete your collection. Tap a topic to open it.'),
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
            ),
            for (final s in sections) _SectionCard(s),
          ],
        ),
      ),
    );
  }
}

class _Section {
  final String icon, title;
  final List<Widget> body;
  const _Section(this.icon, this.title, this.body);
}

class _SectionCard extends StatelessWidget {
  final _Section s;
  const _SectionCard(this.s);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: kPanel, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white12)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: kGold,
          collapsedIconColor: Colors.white54,
          leading: Text(s.icon, style: const TextStyle(fontSize: 22)),
          title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          children: s.body,
        ),
      ),
    );
  }
}

// ─── Petits blocs de texte ────────────────────────────────────────────────
Widget _p(String s) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(s, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.4)),
    );

Widget _b(String s) => Padding(
      padding: const EdgeInsets.only(bottom: 5, left: 2),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(top: 1), child: Text('•  ', style: TextStyle(color: kGold, fontWeight: FontWeight.w900))),
        Expanded(child: Text(s, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.35))),
      ]),
    );

Widget _h(String s) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 6),
      child: Text(s, style: const TextStyle(color: kGold, fontWeight: FontWeight.w800, fontSize: 13.5)),
    );

/// Tableau simple : en-tête + lignes
Widget _table(List<String> head, List<List<String>> rows, {List<Color?>? rowColors}) {
  TableRow row(List<String> cells, {bool header = false, Color? color}) => TableRow(
        decoration: header ? BoxDecoration(color: Colors.white.withOpacity(0.06)) : null,
        children: [
          for (var i = 0; i < cells.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(cells[i],
                  textAlign: i == 0 ? TextAlign.left : TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: header || i == 0 ? FontWeight.w800 : FontWeight.w600,
                    color: header ? Colors.white70 : (i == 0 ? color ?? Colors.white : Colors.white),
                  )),
            ),
        ],
      );
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.white12), borderRadius: BorderRadius.circular(10)),
        child: Table(
          border: TableBorder.symmetric(inside: const BorderSide(color: Colors.white10)),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            row(head, header: true),
            for (var r = 0; r < rows.length; r++) row(rows[r], color: rowColors?[r]),
          ],
        ),
      ),
    ),
  );
}

String _price(String k) => '${kPackPrice[k] ?? kPackBase[k] ?? 0}';

// ─── Contenu ──────────────────────────────────────────────────────────────
List<_Section> _sections() {
  const pts = [1, 2, 5, 15, 50];
  final rar = [for (var r = 0; r < 5; r++) rarityName(r)];
  final rarColors = <Color?>[for (var r = 0; r < 5; r++) kRarityLight[r]];

  return [
    _Section('🃏', t('Les cartes', 'Cards'), [
      _p(t('Chaque carte est la jaquette d\'un jeu rétro, rangée par console. Touche une carte débloquée pour voir sa fiche (description, studio, année, capture).',
          'Each card is a retro game box art, sorted by console. Tap an unlocked card to see its details (description, studio, year, screenshot).')),
      _h(t('5 raretés', '5 rarities')),
      _table(
        [t('Rareté', 'Rarity'), t('Chance', 'Chance')],
        [
          [rar[0], '60 %'],
          [rar[1], '26 %'],
          [rar[2], '10 %'],
          [rar[3], '3,2 %'],
          [rar[4], '0,8 %'],
        ],
        rowColors: rarColors,
      ),
      _h(t('4 finitions', '4 finishes')),
      _b(t('Normale : la carte de base.', 'Normal: the basic card.')),
      _b(t('Brillante : reflet holographique (≈ ${livePct('holo')} par carte).', 'Holo: holographic shine (≈ ${livePct('holo')} per card).')),
      _b(t('Dorée : cadre or (≈ ${livePct('gold')}).', 'Gold: golden frame (≈ ${livePct('gold')}).')),
      _b(t('Full art : illustration pleine carte, seulement sur les épiques et légendaires (≈ ${livePct('fullart')}).',
          'Full art: full-card artwork, epic and legendary only (≈ ${livePct('fullart')}).')),
      _h(t('Sagas', 'Sagas')),
      _p(t('Des cartes spéciales de grandes séries (Mario, Sonic, Zelda, Pokémon, Resident Evil, Castlevania) peuvent sortir des paquets (≈ ${livePct('saga')}). Elles ont leur propre album.',
          'Special cards from big series (Mario, Sonic, Zelda, Pokémon, Resident Evil, Castlevania) can drop from packs (≈ ${livePct('saga')}). They have their own album.')),
    ]),
    _Section('🏆', t('Le score et le classement', 'Score and ranking'), [
      _p(t('Ton score mesure la valeur de ta collection. Chaque carte possédée rapporte des points selon sa rareté, multipliés par sa finition.',
          'Your score measures how valuable your collection is. Each card you own scores points by rarity, multiplied by its finish.')),
      _table(
        [t('Rareté', 'Rarity'), t('Points', 'Points')],
        [for (var r = 0; r < 5; r++) [rar[r], '${pts[r]}']],
        rowColors: rarColors,
      ),
      _table(
        [t('Finition', 'Finish'), t('Multiplicateur', 'Multiplier')],
        [
          [finishName(0), '×1'],
          [finishName(1), '×1'],
          [finishName(2), '×3'],
          [finishName(3), '×6'],
          [finishName(4), '×4'],
        ],
      ),
      _b(t('Chaque carte compte une fois par finition : 3 exemplaires normaux d\'une même carte ne rapportent pas plus qu\'un seul. Le full art compte comme une carte à part, rangée seulement dans l\'onglet Full art : une normale + une full art ne font pas un doublon. Les doublons ne servent pas au score, mais à échanger, vendre, recycler ou fusionner.',
          'Each card counts once per finish: 3 normal copies of the same card score no more than one. Full art counts as a separate card, only in the Full art tab: a normal + a full art are not a duplicate. Duplicates don\'t add to the score, but you can trade, sell, recycle or fuse them.')),
      _b(t('Exemple : une légendaire dorée = 50 × 3 = 150 points. Si tu as aussi la version normale, +50.',
          'Example: a gold legendary = 50 × 3 = 150 points. If you also own the normal one, +50.')),
      _b(t('Le classement montre les joueurs qui ont ouvert au moins un paquet et sont venus dans les 7 derniers jours.',
          'The ranking shows players who opened at least one pack and played in the last 7 days.')),
    ]),
    _Section('📦', t('Les paquets', 'Packs'), [
      _b(t('Paquet gratuit : un toutes les 6 heures (3 heures avec la cartouche Turbo gratuit).', 'Free pack: one every 6 hours (3 hours with the Free turbo cartridge).')),
      _b(t('Mixte (${_price('mixte')} pièces) : 5 cartes de toutes les consoles.', 'Mixed (${_price('mixte')} coins): 5 cards from every console.')),
      _b(t('Console (${_price('console')} pièces) : 5 cartes de la console de ton choix.', 'Console (${_price('console')} coins): 5 cards from the console you pick.')),
      _b(t('Premium (${_price('premium')} pièces) : 5 cartes, dont la dernière au moins rare (5 % de légendaire, 20 % d\'épique).',
          'Premium (${_price('premium')} coins): 5 cards, the last one at least rare (5% legendary, 20% epic).')),
      _b(t('Mystère (${_price('mystery')} pièces) : 3, 5 ou 8 cartes au hasard.', 'Mystery (${_price('mystery')} coins): 3, 5 or 8 random cards.')),
      _b(t('Lot de 5 paquets mixtes (25 cartes) : gratuit chaque samedi.', '5 mixed packs bundle (25 cards): free every Saturday.')),
      _b(t('Cadeau du dimanche : 1 booster Pokémon, 1 Dessins animés, 1 Dragon Ball, 1 Coupe du monde et 1 One Piece offerts chaque dimanche, à récupérer dans Paquets (ils arrivent dans tes cadeaux).', 'Sunday gift: 1 Pokémon, 1 Cartoons, 1 Dragon Ball, 1 World Cup and 1 One Piece booster free every Sunday, claim it in Packs (they go to your gifts).')),
      _b(t('Boosters spéciaux en pixels : étoile 15, console spéciale 25, or 40, Dessins animés 70 (5 cartes Dessins animés), Pokémon 100 (5 cartes Pokémon).', 'Special boosters for pixels: star 15, special console 25, gold 40, Cartoons 70 (5 cartoon cards), Pokémon 100 (5 Pokémon cards).')),
      _b(t('Série Dessins animés : 80 pochettes des années 80/90, très très rares dans les paquets (≈ ${livePct('da')} par carte), les 13 plus cultes sont toujours brillantes. Onglet « Animés » de la Collection.',
          'Cartoons set: 80 covers from the 80s/90s, very very rare in packs (≈ ${livePct('da')} per card), the 13 cult classics are always shiny. "Cartoons" tab in the Collection.')),
      _b(t('Série Dragon Ball : 556 cartes du jeu de cartes français (Parts 1 à 10), dont les 7 Dragon Balls légendaires, rares dans les paquets (≈ ${livePct('db')} par carte). Booster Dragon Ball à ${kPackPrice['dragonball']} pièces : 8 cartes différentes (5 communes, 2 rares, au moins une holo). Les holos sont toujours brillantes. Onglet « DBZ » de la Collection.',
          'Dragon Ball set: 556 cards from the French card game (Parts 1 to 10), including the 7 legendary Dragon Balls, rare in packs (≈ ${livePct('db')} per card). Dragon Ball booster for ${kPackPrice['dragonball']} coins: 8 different cards (5 commons, 2 rares, at least one holo). Holos are always shiny. "DBZ" tab in the Collection.')),
      _b(t('Série Coupe du monde : 580 joueurs des cartes Panini de la Coupe du monde 2026, rangés par pays (48 pays) dans l\'onglet « Foot » de la Collection, rares dans les paquets (≈ ${livePct('wc')} par carte). Booster Coupe du monde à ${kPackPrice['football']} pièces : 8 joueurs différents (5 communs, au moins une légendaire). Les légendaires sont toujours brillantes.',
          'World Cup set: 580 players from the 2026 World Cup Panini cards, sorted by country (48 countries) in the "Football" tab of the Collection, rare in packs (≈ ${livePct('wc')} per card). World Cup booster for ${kPackPrice['football']} coins: 8 different players (5 commons, at least one legendary). Legendaries are always shiny.')),
      _b(t('Série One Piece : 150 cartes « Avis de recherche » avec la prime de chaque personnage, dans l\'onglet « One Piece » de la Collection, rares dans les paquets (≈ ${livePct('op')} par carte). Booster One Piece à ${kPackPrice['onepiece']} pièces : 8 cartes différentes (5 communes, au moins une légendaire). Les légendaires sont toujours brillantes.',
          'One Piece set: 150 "Wanted" cards with each character\'s bounty, in the "One Piece" tab of the Collection, rare in packs (≈ ${livePct('op')} per card). One Piece booster for ${kPackPrice['onepiece']} coins: 8 different cards (5 commons, at least one legendary). Legendaries are always shiny.')),
      _b(t('Garantie : après 30 paquets sans épique ni légendaire, le suivant en contient forcément une.',
          'Pity: after 30 packs without an epic or legendary, the next one is guaranteed to have one.')),
      _p(t('Les prix peuvent baisser pendant les événements (promos affichées dans la boutique).', 'Prices can drop during events (promos shown in the shop).')),
    ]),
    _Section('🪙', t('Pièces et pixels', 'Coins and pixels'), [
      _h(t('Gagner des pièces', 'Earning coins')),
      _b(t('Connexion du jour : +50 pièces, +200 tous les 7 jours d\'affilée.', 'Daily login: +50 coins, +200 every 7 days in a row.')),
      _b(t('Pioche du jour (Bonus) : 5 cartes face cachée, tu en choisis une (pas de seconde chance), une fois par jour. Défi express : une mission du jour avec une petite récompense.', 'Daily draw (Bonus): 5 face-down cards, pick one (no second chance), once a day. Express challenge: a daily mission with a small reward.')),
      _b(t('Roue de la fortune (Bonus) : un tour gratuit toutes les 12 h, une carte Pokémon peut sortir, roue dorée le 7e jour de série.', 'Wheel of fortune (Bonus): one free spin every 12 h, a Pokémon card can drop, golden wheel on the 7th day of your streak.')),
      _b(t('Gamedle : devine le jeu du jour, de 100 pièces (1er essai) à 20.', 'Gamedle: guess the game of the day, from 100 coins (1st try) down to 20.')),
      _b(t('Quiz : 5 pièces par bonne réponse, jusqu\'à 100 par jour.', 'Quiz: 5 coins per right answer, up to 100 a day.')),
      _b(t('Paliers de collection par console : 25 %, 50 %, 75 %, 100 % → 100, 250, 500, 2 000 pièces. Sagas : 50 % et 100 % → 100 et 500 pièces (+2 pixels).',
          'Collection milestones per console: 25%, 50%, 75%, 100% → 100, 250, 500, 2,000 coins. Sagas: 50% and 100% → 100 and 500 coins (+2 pixels).')),
      _b(t('Le recyclage ne donne pas de pièces : il donne des fragments de full art (voir « Doublons »).', 'Recycling gives no coins: it gives full art fragments (see "Duplicates").')),
      _b(t('Vendre à la Bourse, gagner des duels, réussir les défis et les événements.', 'Selling on the Exchange, winning duels, completing challenges and events.')),
      _h(t('Pixels', 'Pixels')),
      _p(t('Monnaie rare : 1 pixel par duel gagné, et dans certaines récompenses (défis, trophées, paliers, coffre). Ils achètent les boosters spéciaux.',
          'Rare currency: 1 pixel per duel won, and in some rewards (challenges, trophies, milestones, chest). They buy special boosters.')),
    ]),
    _Section('♻️', t('Doublons : recycler, fusionner, fabriquer', 'Duplicates: recycle, fuse, craft'), [
      _b(t('Recycler : un doublon rapporte des fragments de full art (commune 2, peu commune 5, rare 20, épique 60, légendaire 200), ×3 en brillante, ×10 en dorée, ×15 en Platine, ×30 en full art. Le recyclage ne donne plus de pièces.',
          'Recycle: a duplicate gives full art fragments (common 2, uncommon 5, rare 20, epic 60, legendary 200), ×3 holo, ×10 gold, ×15 Platinum, ×30 full art. Recycling no longer gives coins.')),
      _b(t('Fabriquer une full art : 1 500 fragments pour une épique, 4 000 pour une légendaire (cartes de console, une seule fois par carte), depuis l\'onglet Full art de la Collection (touche une case vide) ou la fiche de la carte.',
          'Craft a full art: 1,500 fragments for an epic, 4,000 for a legendary (console cards, once per card), from the Full art tab of the Collection (tap an empty slot) or the card page.')),
      _b(t('Fusionner : 5 exemplaires normaux → 1 brillant ; 3 brillants → 1 doré.       La full art s\'obtient en paquet ou se fabrique avec des fragments.',
                'Fuse: 5 normal copies → 1 holo; 3 holo → 1 gold. Full art comes from packs or is crafted with fragments.')),
            _p(t('Fragments : ils ne s\'obtiennent que par le recyclage, se voient sur le raccourci ♻ de la Collection et sur la fiche des cartes épiques / légendaires. Une full art déjà possédée ne se refabrique pas ; les cartes de saga n\'ont pas de full art fabricable.',
                'Fragments: only earned by recycling, shown on the ♻ shortcut in the Collection and on epic / legendary card pages. An owned full art cannot be crafted again; saga cards have no craftable full art.')),
      _b(t('Fabriquer une carte manquante : commune 50, peu commune 150, rare 500, épique 1 500, légendaire 5 000 pièces.',
          'Craft a missing card: common 50, uncommon 150, rare 500, epic 1,500, legendary 5,000 coins.')),
    ]),
    _Section('💿', t('Série Platine', 'Platinum set'), [
      _b(t('Finir une console à 100 % débloque sa série Platine : les mêmes cartes, sur une plaque de platine brossé. Une seule version par carte, sans brillante ni dorée.',
          'Completing a console to 100% unlocks its Platinum set: the same cards on a brushed platinum plate. One version per card, no holo or gold.')),
      _b(t('Une fois débloquée, chaque carte de cette console tirée dans un paquet a 10 % de chances de sortir en Platine.',
          'Once unlocked, each card of that console drawn in a pack has a 10% chance to come out Platinum.')),
      _b(t('Fabriquer une Platine : touche une case vide de ta série Platine. Une seule fois par carte, en fragments : commune ${fmt(platineCost(0))}, peu commune ${fmt(platineCost(1))}, rare ${fmt(platineCost(2))}, épique ${fmt(platineCost(3))}, légendaire ${fmt(platineCost(4))}.',
          'Craft a Platinum card: tap an empty slot in your Platinum set. Once per card, in fragments: common ${fmt(platineCost(0))}, uncommon ${fmt(platineCost(1))}, rare ${fmt(platineCost(2))}, epic ${fmt(platineCost(3))}, legendary ${fmt(platineCost(4))}.')),
      _b(t('Dans la Collection, le bouton Normale / Platine en tête de la console montre ta série Platine. Une Platine compte comme une carte à part (pas un doublon de la normale), vaut ×4 au classement et se recycle (×15).',
          'In the Collection, the Normal / Platinum switch at the top of the console shows your Platinum set. A Platinum card counts as a separate card (not a duplicate of the normal one), is worth ×4 in the ranking and can be recycled (×15).')),
      _b(t('À la Bourse, une Platine ne s\'achète (et ne se reçoit en échange) que si sa console est débloquée. Série Platine complète : 5 000 pièces et le trophée Platine (1, 5, 15 séries).',
          'At the Exchange, a Platinum card can only be bought (or received in a trade) if its console is unlocked. Full Platinum set: 5,000 coins and the Platinum trophy (1, 5, 15 sets).')),
      _b(t('Pas de Platine pour les sagas ni pour Pokémon, Dessins animés et Dragon Ball.', 'No Platinum for sagas, Pokémon, Cartoons or Dragon Ball.')),
    ]),
    _Section('💱', t('Bourse, échanges et cadeaux', 'Exchange, trades and gifts'), [
      _b(t('Bourse : mets en vente jusqu\'à 12 cartes au prix que tu veux (1 à 99 999 pièces). Tu es payé dès qu\'un joueur achète.',
          'Exchange: list up to 12 cards at the price you want (1 to 99,999 coins). You get paid as soon as someone buys.')),
      _b(t('Achat groupé : « ☑ Plusieurs » ou appui long pour acheter jusqu\'à 30 cartes d\'un coup, au prix maximum que tu fixes.',
          'Bulk buy: “☑ Several” or long press to buy up to 30 cards at once, at a max price you set.')),
      _b(t('Échanges : propose jusqu\'à 5 cartes contre 5 cartes à un autre joueur. Il accepte ou refuse.',
          'Trades: offer up to 5 cards for 5 cards to another player. They accept or decline.')),
      _b(t('Cadeaux : offre jusqu\'à 3 paquets gratuits par jour à d\'autres joueurs (un par joueur et par jour). Ça ne te coûte rien !',
          'Gifts: give up to 3 free packs a day to other players (one per player per day). It costs you nothing!')),
      _b(t('Village → cartes manquantes : trouve qui a en double les cartes qu\'il te manque.', 'Village → missing cards: find who has duplicates of the cards you\'re missing.')),
      _p(t('Un nouveau compte peut utiliser la Bourse, les cadeaux et les échanges 24 h après sa création.',
          'A new account can use the Exchange, gifts and trades 24 h after it was created.')),
    ]),
    _Section('🕹', t('Cartouches bonus', 'Bonus cartridges'), [
      _p(t('Environ 1 paquet sur ${livePctN('bonus')} cache une cartouche en plus de ses cartes, 2 fois plus dans les paquets d\'une console que tu as finie à 100 %. Garde-la autant que tu veux, puis insère-la dans la console en haut de l\'onglet Paquets.',
          'About 1 pack in ${livePctN('bonus')} hides a cartridge on top of its cards, twice as often in packs of a system you completed to 100%. Keep it as long as you like, then insert it in the console at the top of the Packs tab.')),
      for (final e in kCarts.entries) if (!goldCart(e.key)) _b('${e.value.name} : ${e.value.desc} (${e.value.time}).'),
      _b(t('Cartouches dorées, très rares : Pixels, Chance, Duels et Recyclage en ×3, ou paquets à -75 %.', 'Golden cartridges, very rare: Pixels, Luck, Duels and Recycling ×3, or packs at -75%.')),
      _b(t('Une cartouche comptée en paquets n\'est usée que par les paquets où elle sert.', 'A cartridge counted in packs is only used up by packs it applies to.')),
      _b(t('Une seule cartouche à la fois. Le temps ne se met pas en pause, et une cartouche éjectée est perdue.', 'One cartridge at a time. The timer cannot be paused, and an ejected cartridge is lost.')),
      _b(t('Pas de cumul avec un événement : c\'est le plus fort des deux qui compte. Impossible d\'insérer une cartouche que l\'événement en cours rendrait inutile. Les cartouches ne se vendent pas et ne s\'échangent pas.', 'No stacking with an event: the stronger one counts. You can\'t insert a cartridge that a running event would make useless. Cartridges cannot be sold or traded.')),
    ]),
    _Section('⚔️', t('Duels (Salle de jeux)', 'Duels (Game room)'), [
      _p(t('Défie un joueur au 4 en ligne ou à Console Wars (bataille navale avec des consoles), en direct ou en tour par tour.',
          'Challenge a player to Connect 4 or Console Wars (battleship with consoles), live or turn by turn.')),
      _b(t('Victoire : +150 pièces et +1 pixel. Défaite ou égalité : +10 pièces.', 'Win: +150 coins and +1 pixel. Loss or draw: +10 coins.')),
      _b(t('Gains limités à 4 duels par jour contre le même joueur, et pas avec un compte créé depuis moins d\'un jour (parties amicales ensuite).',
          'Rewards are limited to 4 duels a day against the same player, and not with an account less than a day old (friendly games after that).')),
      _b(t('Certains événements multiplient les gains des duels.', 'Some events multiply duel rewards.')),
      _b(t('Regarde les duels en direct des autres (👁) et envoie des réactions.', 'Watch other players\' live duels (👁) and send reactions.')),
      _b(t('🏃 Course de jaquettes : saute (↑) et glisse (↓, reste appuyé pour glisser plus longtemps, ↓ en l\'air pour plonger) pour éviter les obstacles, sans limite de temps, le plus loin gagne. Mêmes obstacles pour tous.',
          '🏃 Cover Run: jump (↑) and slide (↓, hold to slide longer, ↓ in the air to dive) to dodge obstacles, no time limit, farthest wins. Same obstacles for everyone.')),
      _b(t('📚 Pile de jaquettes : touche l\'écran pour poser la boîte qui glisse, ce qui dépasse est coupé. 3 poses parfaites de suite et la pile s\'élargit. Mêmes vitesses pour tous, la pile la plus haute gagne. Solo du jour et duels avec les mêmes lots et gains que la course.',
          '📚 Cover Stack: tap to drop the sliding box, anything sticking out is cut off. 3 perfect drops in a row and the pile gets wider. Same speeds for everyone, the tallest pile wins. Daily solo and duels with the same prizes and rewards as Cover Run.')),
      _b(t('Course solo du jour : même parcours pour tous, lots à 500 + 2 pixels / 300 + 1 / 100 pour les 3 meilleures distances (versés le lendemain). En duel : mêmes gains que les autres jeux, avec le fantôme de l\'adversaire.',
          'Daily solo run: same course for everyone, prizes 500 + 2 pixels / 300 + 1 / 100 for the 3 best distances (paid next day). Duels: same rewards as other games, with your opponent\'s ghost.')),
    ]),
    _Section('🏆', t('Tournois', 'Tournaments'), [
      _p(t('Tous les soirs (heure de Paris), deux tournois gratuits de 16 places : Pile de jaquettes à 19 h 30 et Rétro Jump à 20 h (quelques minutes plus tard si un inscrit joue encore dans le premier). Inscris-toi dans la Salle de jeux avant le début. L\'admin peut aussi en organiser d\'autres.',
          'Every evening (Paris time), two free 16-spot tournaments: Cover Stack at 7:30 pm and Rétro Jump at 8 pm (a few minutes later if someone signed up is still playing the first one). Sign up in the Game room before it starts. The admin can also run others.')),
      _b(t('Tous les matchs se jouent en direct, à élimination directe : 1 manche, finale en 2 manches gagnantes. Un match nul se rejoue.',
          'All matches are live knockout games: 1 round, final best of 3. A draw is replayed.')),
      _b(t('Sois connecté à l\'heure : quand ton match commence, touche « Jouer ». Absent au bout de 3 minutes = forfait (les deux absents : tirage au sort).',
          'Be online on time: when your match starts, tap "Play". Not there after 3 minutes = forfeit (both missing: random draw).')),
      _b(t('Inscription gratuite ou payante : les mises forment une cagnotte pour le vainqueur (ou 70 % / 30 % avec le finaliste), en plus des lots.',
          'Free or paid entry: fees make a pot for the winner (or 70% / 30% with the runner-up), on top of the prizes.')),
      _b(t('Pas de gains par partie : les lots (1er, 2e, demi-finalistes) arrivent à la fin. Trophée « Champion » pour les tournois gagnés.',
          'No reward per game: prizes (1st, 2nd, semi-finalists) come at the end. "Champion" trophy for tournaments won.')),
      _b(t('Moins de 2 inscrits : tournoi annulé et mises rendues. Tu peux te désinscrire (remboursé) jusqu\'au début.',
          'Fewer than 2 players: tournament cancelled and fees refunded. You can leave (refunded) until it starts.')),
    ]),
    _Section('🎯', t('Défis, trophées et événements', 'Challenges, trophies and events'), [
      _b(t('Défis de la semaine : 6 défis chaque lundi, les mêmes pour tous. Fais-les tous pour ouvrir le coffre (pièces, 2 pixels, paquet premium).',
          'Weekly challenges: 6 challenges every Monday, the same for everyone. Do them all to open the chest (coins, 2 pixels, premium pack).')),
      _b(t('Trophées : bronze, argent, or, avec une récompense à chaque palier. Choisis-en 3 à montrer sur ton profil et ta borne.',
          'Trophies: bronze, silver, gold, with a reward at each tier. Pick 3 to show on your profile and arcade cabinet.')),
      _b(t('Événements : promos, chances doublées, défis à paliers… pendant un temps limité (menu → Événements).',
          'Events: promos, boosted odds, tiered challenges… for a limited time (menu → Events).')),
    ]),
    _Section('🌱', t('Village et ferme', 'Village and farm'), [
      _b(t('Village : une ferme par joueur venu dans les 7 derniers jours, dans l\'ordre du classement. Herbe verte : il est en ligne. Ferme de nuit : il est parti.',
          'Village: one farm per player seen in the last 7 days, in ranking order. Green grass: online. Night farm: away.')),
      for (final c in kFarmCrops.values)
        _b(t('${c.name} : ${fmt(c.price)} pièces, pousse en ${farmDur(c.mins * 60)}, donne ${c.gain}${c.max < 12 ? ' (${c.max} à la fois)' : ''}.',
            '${c.name}: ${fmt(c.price)} coins, grows in ${farmDur(c.mins * 60)}, gives ${c.gain}${c.max < 12 ? ' (${c.max} at a time)' : ''}.')),
      _b(t('Arroser : 15 % de temps en moins, une fois par toi et une fois par un voisin. Arroser chez un voisin rapporte 5 pièces (5 par jour, 2 par ferme).',
          'Watering: 15% less time, once by you and once by a neighbor. Watering a neighbor\'s plant earns 5 coins (5 a day, 2 per farm).')),
      _b(t('Voler : 20 % d\'une récolte mûre depuis plus d\'1 h (3 vols par jour, 1 par ferme, 1 par plante). Pixelottes, Boosteriers et Cartouchiers ne se volent pas.',
          'Stealing: 20% of a crop ripe for more than 1 h (3 a day, 1 per farm, 1 per plant). Pixelroots, Booster trees and Cartridge bushes can\'t be stolen.')),
      _b(t('Épouvantail : 50 pièces pour 24 h. Il attrape un voleur sur deux, qui te paie jusqu\'à 10 pièces.', 'Scarecrow: 50 coins for 24 h. It catches one thief in two, who pays you up to 10 coins.')),
      _b(t('Récolte dorée : 1 plante sur 20 rapporte double (pièces, fragments ou pixels). Parcelles : 6 au départ, 12 au maximum.',
          'Golden harvest: 1 plant in 20 gives double (coins, fragments or pixels). Plots: 6 to start, 12 max.')),
      _b(t('Panneau : touche le tien pour donner un nom à ta ferme (un changement par jour). Boîte aux lettres : touche celle d\'un voisin pour lui laisser un message (3 par jour et par joueur).',
          'Sign: tap yours to name your farm (one change a day). Mailbox: tap a neighbor\'s to leave them a message (3 a day per player).')),
      _b(t('Aider, voler et écrire : possibles 24 h après la création du compte.', 'Helping, stealing and writing: available 24 h after creating your account.')),
    ]),
    _Section('🏘️', t('Bornes, messages et parrainage', 'Cabinets, messages and referral'), [
      _b(t('Habillages de borne (Village → Jeu & style) : ${kFloorThemes.length} styles, débloqués avec le nombre de cartes de ta collection (de 0 à ${kFloorThemes.last.need} cartes).',
          'Cabinet skins (Village → Game & style): ${kFloorThemes.length} styles, unlocked by the number of cards in your collection (from 0 to ${kFloorThemes.last.need} cards).')),
      _b(t('Bornes jouables : tape la borne d\'une ferme pour jouer à son mini-jeu (Snake, Casse-briques ou Esquive), gratuitement. Battre le record d\'une borne rapporte 20 pièces (une fois par jour et par borne, pas sur la tienne). Records remis à zéro chaque lundi.',
          'Playable cabinets: tap a farm\'s cabinet to play its mini-game (Snake, Brick breaker or Dodge) for free. Beating a cabinet\'s record earns 20 coins (once a day per cabinet, not on yours). Records reset every Monday.')),
      _b(t('Ta borne : choisis son jeu (Ma borne → Jeu de ma borne ; changer de jeu remet son record à zéro). Tu gagnes 1 pièce par partie d\'un autre joueur (5 par joueur et 30 en tout par jour).',
          'Your cabinet: pick its game (My cabinet → My cabinet\'s game; switching resets its record). You earn 1 coin per game played by someone else (5 per player and 30 in total per day).')),
      _b(t('En ligne : un joueur apparaît en ligne dès qu\'il ouvre le jeu, et disparaît quelques secondes après l\'avoir fermé.',
          'Online: a player shows as online as soon as they open the game, and disappears a few seconds after closing it.')),
      _b(t('Messages : tape @ puis un pseudo pour citer quelqu\'un ; il est prévenu.', 'Messages: type @ then a name to mention someone; they get notified.')),
      _b(t('Parrainage : donne ton code à un ami (à entrer dans les 7 jours suivant son inscription). Quand il a ouvert 5 paquets et joué 2 jours, vous recevez chacun un paquet premium (10 filleuls max).',
          'Referral: give your code to a friend (to enter within 7 days of signing up). Once they open 5 packs and play 2 days, you both get a premium pack (10 referrals max).')),
      _b(t('Mot de passe (Profil) : il te permet de retrouver ton compte sur un autre appareil.', 'Password (Profile): lets you get your account back on another device.')),
    ]),
  ];
}

/// Entrée « Guide du jeu » du menu latéral
class GuideMenuTile extends StatelessWidget {
  final bool compact;
  final VoidCallback? beforeOpen;
  const GuideMenuTile({super.key, this.compact = false, this.beforeOpen});

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF8FD3FF);
    void go() {
      final nav = Navigator.of(context);
      beforeOpen?.call();
      nav.push(MaterialPageRoute(builder: (_) => const GuidePage()));
    }

    if (compact) {
      return Tooltip(
        message: t('Guide du jeu', 'Game guide'),
        child: InkWell(
          onTap: go,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              const Icon(Icons.menu_book, color: blue, size: 20),
              const SizedBox(height: 2),
              Text(t('Guide', 'Guide'), style: const TextStyle(fontSize: 10.5, color: Colors.white60)),
            ]),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: blue.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: go,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: blue.withOpacity(0.5))),
            child: Row(children: [
              const Icon(Icons.menu_book, color: blue, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(t('Guide du jeu', 'Game guide'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
              const Icon(Icons.chevron_right, color: Colors.white38),
            ]),
          ),
        ),
      ),
    );
  }
}
