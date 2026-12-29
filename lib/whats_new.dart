import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game.dart';
import 'retro_theme.dart';
import 'update_check.dart';

// ═══════════════════════════════════════════════════════════════════════════
// « Quoi de neuf » : résumé des nouveautés de la version, affiché à chaque
// lancement jusqu'à ce que le joueur coche « Ne plus afficher ».
// À chaque version : mettre à jour _kNews (la clé dépend de kRetroCollecVersion).
// ═══════════════════════════════════════════════════════════════════════════

const _kNews = <(String, String, String)>[
  ('🕹', '8 nouvelles cartouches bonus : Rayons X (vois la meilleure rareté de chaque booster avant de choisir), Anti-doublon, Aimant Platine, Brillance ×3, Aimant à sagas, Carte en plus, Turbo gratuit (un paquet gratuit toutes les 3 h) et Tournée générale (un paquet offert à tous les joueurs en ligne !)',
      '8 new bonus cartridges: X-ray (see the best rarity in each booster before picking), No duplicates, Platinum magnet, Shine ×3, Saga magnet, Extra card, Free turbo (a free pack every 3 h) and Round for everyone (a pack for every online player!)'),
  ('🌟', 'Cartouches dorées, très rares : Pixels, Chance, Duels ou Recyclage en ×3, ou paquets à -75 %',
      'Golden cartridges, very rare: Pixels, Luck, Duels or Recycling ×3, or packs at -75%'),
  ('#', 'Aussi depuis la 1.0.66', 'Also since 1.0.66'),
  ('🕹', 'Cartouches bonus : environ 1 paquet sur 30 cache une cartouche en plus des cartes (2 fois plus dans les paquets d\'une console finie à 100 %). Pixels ×2, Moitié prix, Chance ×2, Duels ×2 ou Recyclage ×2 : insère-la dans la console, en haut de l\'onglet Paquets, quand tu veux. Une seule à la fois, et une cartouche éjectée est perdue !',
      'Bonus cartridges: about 1 pack in 30 hides a cartridge on top of its cards (twice as often in packs of a system completed to 100%). Pixels ×2, Half price, Luck ×2, Duels ×2 or Recycling ×2: insert it in the console, at the top of the Packs tab, whenever you like. One at a time, and an ejected cartridge is lost!'),
  ('#', 'Aussi depuis la 1.0.65', 'Also since 1.0.65'),
  ('📚', 'Nouveau jeu dans la Salle de jeux : Pile de jaquettes ! Pose tes boîtes de jeux l\'une sur l\'autre, ce qui dépasse est coupé, et monte du magasin jusqu\'à l\'espace. Solo du jour avec lots pour les 3 premiers, et duel en direct',
      'New game in the Game room: Cover Stack! Drop your game boxes on top of each other, anything sticking out is cut off, and climb from the shop to outer space. Daily solo with prizes for the top 3, and live duels'),
  ('#', 'Aussi depuis la 1.0.64', 'Also since 1.0.64'),
  ('🛠', 'Un paquet d\'une nouvelle série ouvert avec une ancienne version prévient et propose la mise à jour, au lieu de paraître vide. Prime des consoles agrandies : message plus clair',
      'Opening a pack from a new set with an old version now warns you and offers the update instead of looking empty. Clearer message for the expanded systems bonus'),
  ('#', 'Aussi depuis la 1.0.63', 'Also since 1.0.63'),
  ('☠', 'Nouvelle série One Piece : 150 avis de recherche avec la prime de chaque personnage, un onglet dans la Collection, un booster à 400 pièces (8 cartes, au moins une légendaire) et le trophée « Roi des pirates ». Un booster One Piece s\'ajoute au cadeau du dimanche',
      'New One Piece set: 150 wanted posters with each character\'s bounty, a tab in the Collection, a 400-coin booster (8 cards, at least one legendary) and the "Pirate King" trophy. The Sunday gift now includes a One Piece booster'),
  ('↕', 'Curseur à droite des longues listes : glisse-le pour défiler très vite',
      'Slider on the right of long lists: drag it to scroll really fast'),
  ('🔎', 'Bouton « Possédées » partout : consoles, sagas, albums, Mes cartes, Bourse et albums des voisins',
      '"Owned" button everywhere: systems, sagas, albums, My cards, Market and neighbors\' albums'),
  ('#', 'Aussi depuis la 1.0.62', 'Also since 1.0.62'),
  ('📚', '10 nouvelles sagas : Batman, Assassin\'s Creed, Bomberman, Spider-Man, Metal Gear, Tekken, Grand Theft Auto, Astérix, Tomb Raider et Need for Speed (10 cartes chacune), et le trophée Sagas en or demande maintenant les 29 sagas',
      '10 new sagas: Batman, Assassin\'s Creed, Bomberman, Spider-Man, Metal Gear, Tekken, Grand Theft Auto, Asterix, Tomb Raider and Need for Speed (10 cards each); the Sagas trophy gold now needs all 29 sagas'),
  ('⚡', '100 nouvelles cartes Pokémon : tout Johto, de Germignon à Celebi, dont 36 brillantes. La série passe à 285 cartes, et l\'or du trophée Dresseur aussi',
      '100 new Pokémon cards: all of Johto, from Chikorita to Celebi, 36 of them shiny. The series now has 285 cards, and so does the Trainer trophy gold'),
  ('#', 'Aussi depuis la 1.0.61', 'Also since 1.0.61'),
  ('🎮', '4 nouvelles consoles, 500 cartes : PlayStation 3 (150), Xbox 360 (150) et deux ordinosaures, Amstrad CPC (100) et MS-DOS (100), avec 40 full art possibles et leur série Platine',
      '4 new systems, 500 cards: PlayStation 3 (150), Xbox 360 (150) and two computer dinosaurs, Amstrad CPC (100) and MS-DOS (100), with 40 possible full arts and their Platinum sets'),
  ('🏆', 'Trophée « Console complète » : l\'or demande maintenant les 34 consoles',
      '"Full system" trophy: gold now needs all 34 systems'),
  ('#', 'Aussi depuis la 1.0.60', 'Also since 1.0.60'),
  ('🖥', 'Nouvelle console : PC Windows, 200 cartes de grands jeux PC (GTA V, The Witcher 3, Elden Ring, Cyberpunk 2077, Half-Life 2…), avec 16 full art possibles et sa série Platine',
      'New system: PC Windows, 200 cards of big PC games (GTA V, The Witcher 3, Elden Ring, Cyberpunk 2077, Half-Life 2…), with 16 possible full arts and its Platinum set'),
  ('#', 'Aussi depuis la 1.0.59', 'Also since 1.0.59'),
  ('🖼', 'Android : les cartes Coupe du monde, Dragon Ball, Pokémon et Dessins animés ne restent plus noires à l\'ouverture d\'un booster',
      'Android: World Cup, Dragon Ball, Pokémon and Cartoon cards no longer stay black when opening a booster'),
  ('#', 'Aussi depuis la 1.0.58', 'Also since 1.0.58'),
  ('🎡', 'Roue de la fortune : gains revus, 100 pièces minimum (jusqu\'à 800, et 2 000 en roue dorée)',
      'Wheel of fortune: prizes reworked, 100 coins minimum (up to 800, and 2,000 on the golden wheel)'),
  ('🎁', 'Cadeau du dimanche : un booster Coupe du monde en plus (4 boosters chaque dimanche)',
      'Sunday gift: one more World Cup booster (4 boosters every Sunday)'),
  ('#', 'Aussi depuis la 1.0.57', 'Also since 1.0.57'),
  ('🔧', 'Échanges : un doublon de Platine n\'est plus annoncé à tort comme ton dernier exemplaire',
      'Trades: a duplicate Platinum card is no longer wrongly flagged as your last copy'),
  ('#', 'Aussi depuis la 1.0.56', 'Also since 1.0.56'),
  ('⚽', 'Nouvel onglet « Foot » dans la Collection : 580 joueurs de la Coupe du monde 2026 rangés par pays (48 pays), avec leur booster Coupe du monde à 400 pièces (8 joueurs, au moins une légendaire) et un nouveau trophée',
      'New "Football" tab in the Collection: 580 World Cup 2026 players sorted by country (48 countries), with a World Cup booster for 400 coins (8 players, at least one legendary) and a new trophy'),
  ('💿', 'Cartes Platine plus belles (métal brossé, biseaux, logo gravé, reflets) et une Platine se devine au fond du tas : liseré de platine qui scintille au dos, toujours en dernière carte',
      'Nicer Platinum cards (brushed metal, bevels, engraved logo, highlights), and a Platinum card can be spotted at the bottom of the stack: a shimmering platinum edge on its back, always the last card'),
  ('📚', '7 nouvelles sagas : Mega Man, Tetris, Rayman, Pac-Man, Metroid, Disney et Star Wars (10 cartes chacune), et le trophée Sagas en or demande maintenant les 19 sagas',
      '7 new sagas: Mega Man, Tetris, Rayman, Pac-Man, Metroid, Disney and Star Wars (10 cards each); the Sagas trophy gold now needs all 19 sagas'),
  ('#', 'Aussi depuis la 1.0.54', 'Also since 1.0.54'),
  ('💿', 'Série Platine : finis une console à 100 % pour débloquer sa série Platine, les mêmes cartes sur une plaque de platine brossé (bouton Normale / Platine en tête de la console)',
      'Platinum set: complete a console to 100% to unlock its Platinum set, the same cards on a brushed platinum plate (Normal / Platinum switch at the top of the console)'),
  ('🎴', 'Platine : 10 % de chances par carte de la console dans tes paquets, ×4 au classement, 5 000 pièces pour une série Platine complète et un nouveau trophée',
      'Platinum: 10% chance per card of that console in your packs, ×4 in the ranking, 5,000 coins for a full Platinum set and a new trophy'),
  ('⚡', 'Le compteur de fusions ne compte plus les cartes Pokémon, Dessins animés et Dragon Ball (elles ne se fusionnent pas)',
      'The fusion counter no longer counts Pokémon, Cartoons and Dragon Ball cards (they can\'t be fused)'),
  ('#', 'Aussi depuis la 1.0.53', 'Also since 1.0.53'),
  ('🤝', 'Échanges : la valeur de recyclage de chaque carte et les totaux en fragments sont visibles pendant la préparation',
      'Trades: each card\'s recycling value and the totals in fragments are visible while preparing an offer'),
  ('#', 'Aussi depuis la 1.0.52', 'Also since 1.0.52'),
  ('🎁', 'Cadeau de mise à jour : 3 boosters Pokémon, 3 boosters Dessins animés et 3 boosters Dragon Ball dans tes cadeaux',
      'Update gift: 3 Pokémon boosters, 3 Cartoons boosters and 3 Dragon Ball boosters in your gifts'),
  ('🎮', '863 nouvelles cartes de consoles (3 163 au total) : jusqu\'à 50 de plus sur 23 consoles, avec de nouvelles épiques et légendaires à transformer en full art',
      '863 new console cards (3,163 in total): up to 50 more on 23 consoles, with new epics and legendaries to turn into full arts'),
  ('🏅', 'Consoles agrandies : 2 000 pièces quand tu atteins l\'ancien nombre de cartes (si tu ne les avais pas déjà eues), puis encore 2 000 à 100 % de la nouvelle série',
      'Bigger consoles: 2,000 coins when you reach the old number of cards (if you hadn\'t got them yet), then another 2,000 at 100% of the new set'),
  ('#', 'Aussi depuis la 1.0.51', 'Also since 1.0.51'),
  ('📚', 'Collection : le haut de l\'écran (onglets, infos, filtres) revient dès que tu remontes un peu, plus besoin de remonter toute la liste',
      'Collection: the top of the screen (tabs, info, filters) comes back as soon as you scroll up a little'),
  ('★', 'Une full art est une carte à part partout : une normale + une full art ne comptent plus comme un doublon (Bourse, ventes, échanges)',
      'A full art is a separate card everywhere: a normal + a full art no longer count as a duplicate (Exchange, sales, trades)'),
  ('#', 'Aussi depuis la 1.0.50', 'Also since 1.0.50'),
  ('★', 'Full art moins chères : 1 500 fragments pour une épique, 4 000 pour une légendaire (au lieu de 3 000 / 10 000)',
      'Cheaper full arts: 1,500 fragments for an epic, 4,000 for a legendary (instead of 3,000 / 10,000)'),
  ('#', 'Aussi depuis la 1.0.49', 'Also since 1.0.49'),
  ('🔎', 'Pokémon, Animés, Dragon Ball : touche une carte manquante pour l\'acheter à la Bourse ou la demander en échange',
      'Pokémon, Cartoons, Dragon Ball: tap a missing card to buy it on the Exchange or ask for it in a trade'),
  ('🐉', 'Dragon Ball : 356 cartes de plus (556 au total), rangées par personnage, avec 45 nouveaux personnages et les 7 Dragon Balls en légendaires brillantes',
      'Dragon Ball: 356 more cards (556 in total), sorted by character, with 45 new characters and the 7 Dragon Balls as shiny legendaries'),
  ('#', 'Aussi depuis la 1.0.48', 'Also since 1.0.48'),
  ('☀️', 'Cadeau du dimanche : chaque dimanche, 1 booster Pokémon, 1 Dessins animés et 1 Dragon Ball offerts (Paquets)',
      'Sunday gift: every Sunday, 1 Pokémon, 1 Cartoons and 1 Dragon Ball booster for free (Packs)'),
  ('🏅', '7 nouveaux trophées : Téléspectateur, Guerrier Z, Super Saiyan, Fidèle du dimanche, Sur le podium, Trésor, Fan de séries',
      '7 new trophies: Cartoon fan, Z Fighter, Super Saiyan, Sunday regular, On the podium, Treasure, Set fan'),
  ('🏆', 'Actualité › Tops : 6 classements de plus (score, séries, boosters, trophées, Rétro Jump, Course de jaquettes)',
      'News › Tops: 6 more rankings (score, sets, boosters, trophies, Rétro Jump, Cover Run)'),
  ('×2', 'Pastille ×N sur les cartes en double des onglets Pokémon, Animés, Dragon Ball et Full art ; chances à jour en bas de Paquets',
      '×N badge on duplicate cards in the Pokémon, Cartoons, Dragon Ball and Full art tabs; updated odds at the bottom of Packs'),
  ('🎁', 'Booster offert : il s\'ouvre maintenant dans son vrai emballage (Dragon Ball, Pokémon, Dessins animés)',
      'Gifted booster: it now opens in its real wrapper (Dragon Ball, Pokémon, Cartoons)'),
  ('#', 'Aussi depuis la 1.0.47', 'Also since 1.0.47'),
  ('🐉', 'Booster Dragon Ball : nouveau visuel et 8 cartes (5 communes, 2 rares, au moins une holo brillante)',
      'Dragon Ball booster: new artwork and 8 cards (5 commons, 2 rares, at least one shiny holo)'),
  ('⚡', 'Ouverture des paquets : les cartes s\'affichent tout de suite au retournement (plus d\'écran noir)',
      'Pack opening: cards show right away when flipped (no more black card)'),
  ('🗂️', 'Collection : onglets plus grands, sur deux lignes',
      'Collection: bigger tabs, on two rows'),
  ('#', 'Aussi depuis la 1.0.46', 'Also since 1.0.46'),
  ('🐉', 'Nouvel onglet « DBZ » dans la Collection : 200 cartes Dragon Ball du jeu de cartes français (Goku, Vegeta, Gohan, Freezer, Cell et 100 autres personnages), rares dans les paquets',
      'New "DBZ" tab in the Collection: 200 Dragon Ball cards from the French card game (Goku, Vegeta, Gohan, Frieza, Cell and 100 other characters), rare in packs'),
  ('🛒', 'Nouveau booster Dragon Ball dans la boutique : 400 pièces, 8 cartes dont au moins une holo (toujours brillante)',
      'New Dragon Ball booster in the shop: 400 coins, 8 cards with at least one holo (always shiny)'),
  ('#', 'Aussi depuis la 1.0.45', 'Also since 1.0.45'),
  ('🖼️', 'Cartes Dessins animés : les pochettes s\'affichent en entier (plus de titres coupés), avec un fin contour argent, ou doré pour les cultes',
      'Cartoon cards: covers now show in full (no more cut titles), with a thin silver frame, or gold for the cult classics'),
  ('#', 'Aussi depuis la 1.0.44', 'Also since 1.0.44'),
  ('📺', 'Nouvel onglet « Animés » dans la Collection : 80 cartes Dessins animés des années 80/90 (Goldorak, Ulysse 31, Tintin, Les Simpson…), très très rares dans les paquets',
      'New "Cartoons" tab in the Collection: 80 cartoon cards from the 80s/90s, very very rare in packs'),
  ('✨', 'Les 13 dessins animés les plus cultes sortent toujours brillants',
      'The 13 cult classic cartoons always come out shiny'),
  ('📺', 'Nouveau booster Dessins animés : 5 cartes, 70 pixels dans la boutique (peut aussi être offert en récompense)',
      'New Cartoons booster: 5 cards, 70 pixels in the shop (can also be given as a reward)'),
  ('#', 'Aussi depuis la 1.0.43', 'Also since 1.0.43'),
  ('🏃', 'Course de jaquettes refaite : un magasin de jeux rétro la nuit (étagères pleines de jaquettes, néons, sol ciré), et ton coureur est maintenant une cartouche !',
      'Cover Run remade: a retro game shop at night (shelves full of covers, neon signs, polished floor), and your runner is now a cartridge!'),
  ('🎮', 'Course plus jouable : vue plus grosse qui recule avec la vitesse, appui un peu en avance gardé, glisse tant que tu restes appuyé, ↓ en l\'air pour plonger, flèche d\'alerte quand un obstacle arrive vite',
      'Easier to play: bigger view that zooms out with speed, slightly early taps are kept, slide as long as you hold, ↓ in the air to dive, warning arrow when an obstacle comes fast'),
  ('🎨', 'Le choix du booster Pokémon montre bien 6 couleurs différentes',
      'The Pokémon booster choice now shows 6 different colours'),
  ('#', 'Aussi depuis la 1.0.42', 'Also since 1.0.42'),
  ('🏆', 'Actualité : nouvel onglet « Tops » avec les meilleurs joueurs (paquets ouverts, pièces gagnées, victoires de duels, Bourse, cadeaux envoyés, cartes) sur aujourd\'hui, 7 ou 30 jours',
      'News: new "Tops" tab with the best players (packs opened, coins earned, duel wins, Market, gifts sent, cards) for today, 7 or 30 days'),
  ('#', 'Aussi depuis la 1.0.41', 'Also since 1.0.41'),
  ('🔴', 'Nouveau booster Pokémon : 5 cartes Pokémon, 100 pixels dans la boutique (peut aussi être offert en récompense)',
      'New Pokémon booster: 5 Pokémon cards, 100 pixels in the shop (can also be given as a reward)'),
  ('⚡', 'Collection : le bouton « fusions » n\'affiche plus que les cartes fusionnables, avec deux nouveaux filtres « Fusion normales ×5 » et « Fusion brillantes ×3 »',
      'Collection: the "fusions" button now only shows cards you can fuse, with two new filters "Fuse normal ×5" and "Fuse holo ×3"'),
  ('⚡', 'Bonus : la Pioche du jour se rouvre à minuit sans quitter l\'onglet, et le Défi express avance en direct',
      'Bonus: the Daily draw reopens at midnight without leaving the tab, and the Express challenge progresses live'),
  ('🏆', '7 nouveaux trophées : Pioche chanceuse, Éclair (défis express), Roue de la fortune, Dresseur (Pokémon), Supporter (réactions de l\'Actu), Artisan (fabrication) et Fan de sagas',
      '7 new trophies: Lucky draw, Lightning (express challenges), Wheel of fortune, Trainer (Pokémon), Supporter (News reactions), Crafter and Saga fan'),
  ('#', 'Aussi depuis la 1.0.40', 'Also since 1.0.40'),
  ('🃏', 'Bonus : « Pioche du jour » (5 cartes face cachée, tu en choisis une, pas de seconde chance, toutes les cartes sauf Pokémon) et « Défi express » (une mission du jour, récompense à récupérer)',
      'Bonus: "Daily draw" (5 face-down cards, pick one, no second chance, any card except Pokémon) and "Express challenge" (a daily mission, reward to claim)'),
  ('👏', 'Actu : deux nouvelles réactions, « Merci » 🙏 et « Bravo » 🎉',
      'News: two new reactions, "Thanks" 🙏 and "Bravo" 🎉'),
  ('🗑', 'Messages : appui long sur ton message pour le supprimer',
      'Messages: long-press your message to delete it'),
  ('🔎', 'Collection : bouton « Possédées » sur les onglets Pokémon et Full art',
      'Collection: "Owned" button on the Pokémon and Full art tabs'),
  ('✨', 'Full art : reflet arc-en-ciel plus doux, sans lignes colorées qui traversent la carte',
      'Full art: softer rainbow shine, no coloured lines across the card'),
  ('🤝', 'Échanges : plus de « ta dernière tu ne l\'auras plus » à tort sur une carte que tu as en double',
      'Trades: no more wrong "you won\'t have it anymore" on a card you own twice'),
  ('#', 'Aussi depuis la 1.0.39', 'Also since 1.0.39'),
  ('🎡', 'Roue de la fortune : un tour toutes les 12 h, gains doublés (jusqu\'à 600 pièces, 2 000 en or) et une nouvelle case POKÉMON : la carte t\'attend dans « Cartes à ranger »',
      'Wheel of fortune: one spin every 12 h, doubled prizes (up to 600 coins, 2,000 when golden) and a new POKÉMON slot: the card waits in your card stock'),
  ('📅', 'Défis de la semaine plus longs : objectifs plus hauts et récompenses plus grosses (200 à 300 pièces)',
      'Longer weekly challenges: higher goals and bigger rewards (200 to 300 coins)'),
  ('🃏', 'Cartes Pokémon : effet brillant et étoiles dès la 152 (« Basic » avant), et affichage instantané (images gardées sur l\'appareil)',
      'Pokémon cards: shiny effect and stars from #152 ("Basic" before), and instant display (images kept on the device)'),
  ('🤝', 'Échanges : les cartes que tu proposes sortent de ton stock tant que l\'échange est en attente (rendues si annulé ou refusé)',
      'Trades: cards you offer leave your stock while the trade is pending (returned if cancelled or declined)'),
  ('🎮', 'Voisinage : un joueur en solo (Rétro Jump, Course) s\'affiche « En solo » au lieu de « Regarder », et le statut se met à jour en direct',
      'Neighborhood: a player in a solo run shows "Playing solo" instead of "Watch", updated live'),
  ('#', 'Aussi depuis la 1.0.38', 'Also since 1.0.38'),
  ('🏃', 'Course de jaquettes : plus de limite de temps, ça dure jusqu\'à ta chute et la vitesse augmente doucement. Rétro Jump : plus de limite de 2 minutes non plus',
      'Cover Run: no more time limit, it lasts until you fall and the speed slowly keeps rising. Retro Jump: no 2-minute limit either'),
  ('🕹️', 'Snake : virages plus faciles (swipe plus sensible, joystick plus stable, virages enchaînés mieux pris en compte)',
      'Snake: easier turns (more sensitive swipe, steadier joystick, chained turns handled better)'),
  ('#', 'Aussi depuis la 1.0.37', 'Also since 1.0.37'),
  ('🕹️', 'Snake : un joystick tactile remplace les flèches. Course de jaquettes : boutons « Sauter » et « Glisser » en bas de l\'écran',
      'Snake: a touch joystick replaces the arrows. Cover Run: "Jump" and "Slide" buttons at the bottom of the screen'),
  ('#', 'Aussi depuis la 1.0.36', 'Also since 1.0.36'),
  ('🃏', 'Le nombre de cartes Pokémon apparaît maintenant dans les profils (séries et comparaison entre joueurs)',
      'The number of Pokémon cards now shows in profiles (sets and player comparison)'),
  ('#', 'Aussi depuis la 1.0.35', 'Also since 1.0.35'),
  ('🛠', 'Correction : changer d\'avatar ou de pseudo ne bloque plus quand une carte de la vitrine n\'est plus possédée',
      'Fix: changing avatar or name no longer fails when a showcase card is no longer owned'),
  ('#', 'Aussi depuis la 1.0.34', 'Also since 1.0.34'),
  ('🃏', 'Les cartes Pokémon s\'affichent en plein cadre, avec leur propre dos de carte',
      'Pokémon cards now show full frame, with their own card back'),
  ('⚡', 'Fiche Pokémon épurée (nom, Bourse, Vitrine) et nouvelle ligne Pokémon dans la progression de la Collection',
      'Cleaner Pokémon card page (name, Exchange, Showcase) and a new Pokémon line in the Collection progress'),
  ('#', 'Aussi depuis la 1.0.33', 'Also since 1.0.33'),
  ('🃏', 'Nouvel onglet « Pokémon » dans la Collection : 185 cartes très très rares à trouver dans les paquets',
      'New "Pokémon" tab in the Collection: 185 very very rare cards to find in packs'),
  ('✨', 'À partir de la carte 152, les cartes Pokémon sortent toujours brillantes',
      'From card 152 on, Pokémon cards always come out shiny'),
  ('#', 'Aussi depuis la 1.0.32', 'Also since 1.0.32'),
  ('🏃', 'Nouveau jeu dans la Salle de jeux : la Course de jaquettes ! Saute et glisse pour aller le plus loin possible',
      'New game in the Game room: Cover Run! Jump and slide to go as far as you can'),
  ('🥇', 'Course solo du jour (même parcours pour tous, lots pour les 3 meilleurs) et duels en direct avec le fantôme de l\'adversaire',
      'Daily solo run (same course for everyone, prizes for the top 3) and live duels with your opponent\'s ghost'),
  ('#', 'Aussi depuis la 1.0.31', 'Also since 1.0.31'),
  ('★★', 'Onglet Full art : touche une carte que tu n\'as pas pour ouvrir la page « Fabriquer » et la fabriquer avec tes fragments',
      'Full art tab: tap a card you don\'t have to open the "Craft" page and craft it with your fragments'),
  ('🔢', 'Ton compteur de fragments est affiché en haut de l\'onglet Full art',
      'Your fragment counter is shown at the top of the Full art tab'),
  ('#', 'Aussi depuis la 1.0.30', 'Also since 1.0.30'),
  ('♻', 'Le recyclage ne donne plus de pièces mais des fragments de full art (mêmes quantités qu\'avant)',
      'Recycling no longer gives coins but full art fragments (same amounts as before)'),
  ('★', 'Une full art coûte 3 000 fragments (épique) ou 10 000 (légendaire)',
      'A full art costs 3,000 fragments (epic) or 10,000 (legendary)'),
  ('#', 'Aussi depuis la 1.0.29', 'Also since 1.0.29'),
  ('🎮', '6 nouvelles consoles : Atari 2600 et Wii (100 cartes), ColecoVision, Saturn, Wii U et Xbox (50 cartes) : 400 cartes de plus à collectionner',
      '6 new systems: Atari 2600 and Wii (100 cards), ColecoVision, Saturn, Wii U and Xbox (50 cards): 400 more cards to collect'),
  ('📚', '4 nouvelles sagas en cartes holo : Crash Bandicoot, Donkey Kong, Mortal Kombat et Final Fantasy (10 cartes chacune)',
      '4 new holo sagas: Crash Bandicoot, Donkey Kong, Mortal Kombat and Final Fantasy (10 cards each)'),
  ('🏆', 'Trophées : l\'or de « Console complète » demande les 29 consoles, celui de « Sagas » les 12 sagas',
      'Trophies: "Full system" gold needs all 29 systems, "Sagas" gold all 12 sagas'),
  ('#', 'Aussi depuis la 1.0.28', 'Also since 1.0.28'),
  ('★', 'Les full art comptent comme des cartes à part, seulement dans l\'onglet Full art, et s\'ajoutent au total',
      'Full arts count as separate cards, only in the Full art tab, and add to the total'),
  ('📦', '« Ouvrir un autre » propose le même paquet que celui que tu viens d\'ouvrir', '"Open another" offers the same pack you just opened'),
];

String get _prefKey => 'rc_news_hide_$kRetroCollecVersion';

/// Affiche le résumé si le joueur ne l'a pas masqué pour cette version.
Future<void> maybeShowWhatsNew(BuildContext context) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_prefKey) ?? false) return;
    if (!context.mounted) return;
    final hide = await showDialog<bool>(context: context, builder: (_) => const _WhatsNewDialog());
    if (hide == true) await prefs.setBool(_prefKey, true);
  } catch (_) {}
}

class _WhatsNewDialog extends StatefulWidget {
  const _WhatsNewDialog();
  @override
  State<_WhatsNewDialog> createState() => _WhatsNewDialogState();
}

class _WhatsNewDialogState extends State<_WhatsNewDialog> {
  bool _hide = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF14183A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kGold, width: 1.5)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
      title: Column(children: [
        Text(px(t('NOUVEAUTÉS', 'WHAT\'S NEW')), style: pixelStyle(size: 15), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text('Pixel Trade v$kRetroCollecVersion',
            style: const TextStyle(color: Colors.white60, fontSize: 12), textAlign: TextAlign.center),
      ]),
      contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(children: [
                for (final (i, n) in _kNews.indexed)
                  if (n.$1 == '#')
                    // intertitre (nouveautés d'une version précédente)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                      child: Text(px(t(n.$2, n.$3).toUpperCase()), style: pixelStyle(size: 8, color: Colors.white54, shadow: false)),
                    )
                  else
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: i == 0 ? kGold.withAlpha(46) : Colors.white.withAlpha(13),
                      borderRadius: BorderRadius.circular(10),
                      border: i == 0 ? Border.all(color: kGold.withAlpha(153)) : null,
                    ),
                    child: Row(children: [
                      Text(n.$1, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(t(n.$2, n.$3),
                            style: TextStyle(
                                fontSize: 13.5,
                                height: 1.25,
                                color: i == 0 ? kGold : Colors.white,
                                fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w500)),
                      ),
                    ]),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 4),
          CheckboxListTile(
            value: _hide,
            onChanged: (v) => setState(() => _hide = v ?? false),
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: kGold,
            title: Text(t('Ne plus afficher', 'Don\'t show again'), style: const TextStyle(fontSize: 13.5)),
          ),
        ]),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        ElevatedButton(onPressed: () => Navigator.pop(context, _hide), child: Text(t('C\'est parti !', 'Let\'s go!'))),
      ],
    );
  }
}
