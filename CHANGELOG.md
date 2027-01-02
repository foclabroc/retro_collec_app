# Pixel Trade — Changelog

## v1.0.72

_Version 1.0.72+73. Pas de cadeau de version. Avant l'appli : `sql/2027-01-02_village_fermes.sql`._

- 🌱 Le Village remplace le Voisinage : une ferme 16 bits par joueur, dans l'ordre du classement (herbe verte = en ligne, nuit = parti)
- 6 graines : pièces, fragments, pixels, paquet mixte, cartouche bonus ; 6 à 12 parcelles ; arrosage ; récolte dorée
- 🥷 Aider (+5 pièces) ou voler (20 %) ses voisins ; épouvantail ; journal des visites
- 🕹️ La borne de chacun est dans sa ferme, jouable comme avant
- Nom de ferme personnalisable ; ✉️ boîte aux lettres pour les messages perso (signaler, bloquer)
- Notifications Android : récoltes prêtes, courrier reçu
- Tout est calculé par le serveur (heure, gains, limites), deux nouvelles alertes dans l'outil admin

## v1.0.71

_Version 1.0.71+72. Pas de cadeau de version. Avant l'appli : `sql/2027-01-02_fabriquer_platine.sql`._

- ✦ Fabriquer une Platine avec des fragments (console finie à 100 %, une fois par carte) : 100 / 250 / 600 / 1 500 / 4 000 selon la rareté, depuis une case vide de la série Platine

## v1.0.70

_Version 1.0.70+71. Pas de cadeau de version. SQL : `sql/2026-12-31_cartouche_evenement.sql`._

- 🕹 Cartouche refusée (et gardée) si un événement du même type, aussi fort ou plus fort, est en cours

## v1.0.69

_Version 1.0.69+70. Pas de cadeau de version. SQL : `sql/2026-12-30_tournoi_auto.sql` puis `sql/2026-12-30_tournoi_pile.sql`._

- 🏆 Deux tournois gratuits tous les soirs (heure de Paris), 16 places : Pile de jaquettes à 19 h 30, Rétro Jump à 20 h (repoussé de 20 min au plus si un inscrit joue encore dans le premier)
- 📚 Tournois de Pile de jaquettes (appli 1.0.69 minimum pour s'inscrire)

## v1.0.68

_Version 1.0.68+69. Pas de SQL ni de cadeau de version._

- 📱 Web : 10 images chargées à la fois sur Safari (16 ailleurs), cartes déjà sorties de l'écran abandonnées, cache d'images limité à 32 Mo sur Safari, fond « Mur de cartes » décodé en petit (page rechargée par iOS pendant les longs défilements)
- 🤝 Échange en préparation gardé 1 h sur l'appareil et proposé à la reprise après un rechargement

## v1.0.67

_Version 1.0.67+68. Pas de cadeau de version. Avant l'appli : `sql/2026-12-29_cartouches_bonus_2.sql`._

- 🕹 8 cartouches bonus de plus : Rayons X (3 paquets), Anti-doublon (5 paquets console), Aimant Platine (25 % au lieu de 10 %, 10 paquets de consoles finies), Brillance ×3, Aimant à sagas ×3 (10 paquets), Carte en plus (5 paquets), Turbo gratuit (3 h au lieu de 6, 24 h), Tournée générale (un paquet mixte à tous les joueurs en ligne, immédiat, Actu)
- 🌟 Cartouches dorées : Pixels / Chance / Duels / Recyclage ×3, paquets à -75 %
- Toujours 1 paquet sur 30 ; les cartouches fortes sont plus rares (Tournée générale et dorées : 1 cartouche sur 50 chacune)

## v1.0.66

_Version 1.0.66+67. Pas de cadeau de version. Avant l'appli : `sql/2026-12-27_cartouches_bonus.sql`._

- 🕹 Cartouches bonus : 1 paquet sur 30 (réglable), 2 fois plus dans les paquets d'une console finie ; Pixels ×2 (24 h), Moitié prix (10 paquets, 15 h), Chance ×2 (10 paquets), Duels ×2 (24 h), Recyclage ×2 (1 h) ; une seule active à la fois, éjecter = perdue, ni vente ni échange
- 🏷 Les promos d'événement s'affichent aussi sur les boosters Dragon Ball, Coupe du monde et One Piece ; les gains de duel et de recyclage affichés tiennent compte des événements ×2

## v1.0.65

_Version 1.0.65+66. Pas de cadeau de version. Avant l'appli : `sql/2026-12-27_pile_de_jaquettes.sql`._

- 📚 Nouveau jeu « Pile de jaquettes » (en plus de la course) : empilement à un doigt avec les jaquettes de sa collection, solo du jour (500 + 2 pixels / 300 + 1 / 100) et duel en direct (mêmes gains que les autres duels), spectateurs, Actu, Tops, trophée « Sur le podium », outil admin

## v1.0.64

_Version 1.0.64+65. Pas de SQL ni de cadeau de version._

- 🛠 Paquet contenant des cartes inconnues de la version installée : fenêtre « Mise à jour nécessaire » (avant : paquet vide, cartes gagnées sans le dire)
- 🏅 Prime « ancienne série complète » : message plus clair (« cap des 100 cartes atteint sur 150 »)

## v1.0.63

_Version 1.0.63+64. Pas de cadeau de version. Avant l'appli : images dans `D:\pixeltrade\pk\op`, puis `sql/2026-12-26_serie_one_piece.sql`._

- ☠ Série « One Piece » : 150 cartes « Avis de recherche » (`op_001` à `op_150`), onglet, booster `onepiece` (400 pièces, 8 cartes), trophée « Roi des pirates » (20 / 75 / 150), récompenses et outil admin ; + 1 booster One Piece dans le cadeau du dimanche
- ↕ Curseur « ascenseur » à droite de toutes les longues listes verticales (`fast_scroll.dart`, posé par `RcScrollBehavior`)
- 🔎 Bouton « Possédées » (`OwnedChip`) sur Consoles, Sagas, albums de console et de saga, Mes cartes, Bourse, album d'un voisin
- Compteurs de la Collection : toujours sur la série entière, même filtrée

## v1.0.62

_Version 1.0.62+63. Pas de cadeau de version. SQL avant l'appli : `sql/2026-12-26_sagas_10.sql`, `sql/2026-12-26_pokemon_johto.sql`._

- 📚 10 sagas : Batman, Assassin's Creed, Bomberman, Spider-Man, Metal Gear, Tekken, Grand Theft Auto, Astérix, Tomb Raider, Need for Speed (`kSagas`, logos `assets/sagas/<id>.webp`) ; 29 sagas, 290 cartes
- 🏆 Trophée Sagas : or à 29 sagas
- ⚡ 100 cartes Pokémon de Johto (`pk_186` à `pk_285`, n° 152 à 251), 36 brillantes ; série à 285 cartes, or du trophée Dresseur à 285 ; brillante = rareté 4 (plus « dès la 152 »)

## v1.0.61

_Version 1.0.61+62. Pas de cadeau de version. SQL : `sql/2026-12-26_consoles_ps3_xbox360_cpc_msdos.sql`, après `retro_collec_assets` et avant l'appli._

- 🎮 4 consoles, 500 cartes : PlayStation 3 `ps3` (150), Xbox 360 `xbox360` (150), Amstrad CPC `amstradcpc` (100), MS-DOS `msdos` (100) ; descriptions FR et EN ; 34 consoles, 3863 cartes
- 🏆 Trophée Console complète : or à 34 consoles

## v1.0.60

_Version 1.0.60+61. Pas de cadeau de version. SQL : `sql/2026-12-26_console_pc_windows.sql`, après `retro_collec_assets` et avant l'appli._

- 🖥 Console PC Windows (`windows`) : 200 cartes (112 / 48 / 24 / 12 / 4), jaquettes et captures de Steam, descriptions FR et EN ; 30 consoles, 3363 cartes
- 🏆 Trophée Console complète : or à 30 consoles

## v1.0.59

_Version 1.0.59+60. Pas de SQL ni de cadeau._

- 🖼 Android : images des séries (Coupe du monde, Dragon Ball, Pokémon, Animés) téléchargées une seule fois avec 3 essais (cartes noires à l'ouverture sur connexion lente)

## v1.0.58

_Version 1.0.58+59. Pas de cadeau de version. SQL : `sql/2026-11-26_dimanche_foot.sql`, `sql/2026-11-26_borne_prime_retour.sql`, `sql/2026-11-26_roue_gains.sql` (lancés)._

- 🎡 Roue : gains 100 / 200 / 120 / 300 / 150 / 800 (dorée ×2, JACKPOT 2 000), réglables dans l'outil admin web (`sql/2026-11-26_roue_gains.sql`, lancé)

- 🎁 Cadeau du dimanche + 1 booster Coupe du monde (`sql/2026-11-26_dimanche_foot.sql`, lancé par Claude via l'outil SQL : `rc_sunday_claim`) ; textes de la tuile (4 boosters), du toast, de la notification Android, du Guide et du Quoi de neuf.
- 🕹 Prime des bornes : retour aux anciennes règles (`sql/2026-11-26_borne_prime_retour.sql`, lancé par Claude via l'outil SQL) : +20 pièces dès qu'on bat le record de la semaine d'une borne, une fois par jour et par borne, sans limite de bornes. Guide et Quoi de neuf remis.

## v1.0.57
_Version 1.0.57+58. Pas de cadeau de version, pas de nouveau SQL._

- 🔧 Préparer un échange avec un doublon de Platine n'affiche plus « c'est ton dernier exemplaire » (`trades.dart` : la Platine se compte avec les Platine) ; textes « en Platine » / « Il te manque cette Platine » à la Bourse (`market.dart`).
- 🕹 Prime des bornes resserrée (`sql/2026-11-25_borne_prime.sql`, lancé par Claude via l'outil SQL le 25/11) : `rc_cab_end` ne paie plus que si le record battu était celui d'un autre joueur (pas de record vide ni le sien), et au plus 10 bornes par jour (`cab_prime_max`). Repéré chez un joueur (~85 bornes payées par jour, 50 000 pièces en un mois). Guide à jour.

## v1.0.56
_Version 1.0.56+57. Pas de cadeau de version. SQL : `sql/2026-11-25_serie_coupe_du_monde.sql` (100 % ASCII, lancé le 25/11)._

- ⚽ Série « Coupe du monde » (`wc`) : 580 joueurs des cartes Panini Adrenalyn XL FIFA World Cup 2026 (images centraldacopa.app, 600×840, `kWcBase` = `foclabroc.duckdns.org/wc/`, dans `D:\pixeltrade\wc`), 48 pays (`kWcCountries`, `lib/wc_list.dart` : numéro Panini, joueur, pays, catégorie, rareté ; dev = pays, pub = catégorie). Onglet « ⚽ Foot » (`mode` 6 de `library.dart`) : un dossier par pays (`_WcCountryTile`) → `WcCountryPage`. Rareté commune 2 / rare 3 / légendaire 4 toujours brillante. Booster `football` 400 pièces, 8 cartes (`rc__draw_wc`), tirage rare `wc` 0,15 % (`rc__saga_roll`), récompenses `packs.football` / `cards.wc`, trophée Sélectionneur 50 / 200 / 580, admin appli + web. Visuels `booster_wc.webp`, `card_back_wc.jpg` faits ici. Sans images sur le site : 27 Limited Edition / Momentum (non reprises).
- 💿 Platine plus soignée (`PlatineFace`) : métal brossé fin et irrégulier (`_BrushedPainter`, dessiné une fois), dégradé qui suit l'inclinaison, biseaux éclairés (`_BevelPainter`), point de lumière mobile, logo gravé, PLATINE en métal. Ouverture : Platine toujours en dernière carte, dos serti de platine qui scintille (`CardBack(platine:)`, visible dans le tas), révélation comme une légendaire en argenté (« Platine ! », `_Pulled.fx` / `color`).

## v1.0.55
_Version 1.0.55+56. Pas de cadeau de version. SQL : `sql/2026-11-25_sagas_7.sql`._

- 📚 7 sagas (25/11, `sql/2026-11-25_sagas_7.sql`) : Mega Man, Tetris, Rayman, Pac-Man, Metroid, Disney, Star Wars (`kSagas`, logos `assets/sagas/<id>.webp` : logos-titres de libretro-thumbnails, Disney fourni par l'utilisateur) ; trophées Sagas 1 / 5 / 19 et Fan de sagas 25 / 100 / 250.

## v1.0.54
_Version 1.0.54+55. Pas de cadeau de version. SQL : `sql/2026-11-24_serie_platine.sql`, `sql/2026-11-24_admin_platine.sql` (relançable, 100 % ASCII) à lancer AVANT de pousser. Après l'APK : passer `min_version` à 1.0.54 (une APK 1.0.53 rangerait les Platine dans la case full art)._

- 💿 Série Platine (finition 4) : une console finie à 100 % (palier 100) débloque sa série Platine, mêmes cartes, une seule version par carte. Groupe à part comme la full art (`rc__fam`), ne compte ni dans les consoles ni dans le nombre de cartes.
- 🎴 Tirage : `rc__platine_mark` dans `rc_open_choice`, 10 % par carte de console (hors full art) des consoles débloquées ; jamais ailleurs (roue, pioche, cadeaux de cartes). `rc__give` refuse une Platine (« platine verrouillee ») à qui n'a pas débloqué la console : Bourse, achat groupé, échanges, admin.
- 🏆 Score ×4 (`rc__rescore`), recyclage ×15 (`rc__recycle_value`, `recycleValue`), série Platine complète : 5 000 pièces une fois (palier 200 de `rc__milestones`, événement `platine_done`), palier 100 d'une console renvoie `platine: true` ; trophée `platine` (1 / 5 / 15, `rc__tpool`, `rc__tn`, `trophies.dart`).
- 🖼️ Appli : `PlatineFace` (`cards.dart`, platine brossé, logo de console gravé, 5 gemmes dorées pour toutes les raretés, reflet qui suit l'inclinaison ; effet de profondeur : panneau en creux, jaquette / logo / pied qui flottent et se décalent avec l'inclinaison, ombre portée mobile, lent mouvement circulaire si pas d'inclinaison), `CardView` finition 4 ; bouton `PlatineSwitch` Normale / Platine en tête de console (`album.dart`, `CardGrid(platine:)`), plaque ✦N sur les affiches de consoles (`library.dart`) ; tableaux possédés sur 5 finitions (`kFinishes` = 5, `parseOwned`, `qGroup` / `qDupeOf` / `qDupe`) ; `Game.platineOpen / hasPlatine / platineIn / platineDone` ; Bourse : achat bloqué si la console n'est pas débloquée ; messages de déblocage et de série complète (`main.dart`, récap du paquet `packs.dart`) ; Guide (section Série Platine, ×4, ×15).
- ⚡ Compteur ⚡ et filtres « Fusions » sans les cartes Pokémon, Dessins animés et Dragon Ball (`RcCard.canFuse`).

## v1.0.53
_Version 1.0.53+54. Pas de cadeau de version. Pas de SQL._

- 🤝 Échanges : valeur de recyclage de chaque carte et totaux en fragments pour les cartes données et reçues pendant la préparation ; libellés des échanges corrigés en fragments.

## v1.0.52
_Version 1.0.52+53. Cadeau de version : 3 boosters Pokémon + 3 Dessins animés + 3 Dragon Ball (ligne `1.0.52` de `rc_upgrade_gifts`, posée le 15/11 via l'outil SQL, comptes créés avant 11 h 24). Catalogue du 15/11 déjà en ligne pour toutes les versions ; SQL : `sql/2026-11-15_cartes_reserve.sql`, à lancer après la mise en ligne de `retro_collec_assets`._

- 🎮 863 cartes de plus (3163 au total) tirées des réserves de la borne : +50 pour 14 consoles, moins pour GameCube (41), PS2 (35), Lynx (25), Switch (21), 3DS / Supervision (11), SG-1000 (9), Atari 7800 (8), Dreamcast (2) ; rien pour les 6 consoles du 29/10 (pas de réserve). 16 légendaires et 52 épiques de plus, donc 68 full art possibles en plus. Numéros à la suite, aucune carte existante modifiée. Descriptions anglaises vides.
- 🏅 Texte de la prime « ancienne série complète » (palier 99 de `rc__milestones`, champ `old` de l'événement) dans la fenêtre de bienvenue (`main.dart`) et le récapitulatif du paquet (`packs.dart`), au lieu de « Série X à 67 % ».

## v1.0.51
_Version 1.0.51+52. Pas de cadeau de version. SQL : `sql/2026-11-14_full_art_pas_en_double.sql`._

- ★ Full art = carte à part partout (14/11) : une normale + une full art ne font plus 2 exemplaires. `Game.qtyG(card, f)` (groupe de la finition) remplace `Game.qty(card)` pour : « Tu en as N » de la fiche Bourse (+ « en full art »), avertissement « Dernier exemplaire » à la vente (Bourse et album), échanges (dernier exemplaire, « Il t'en restera », « Tu en as déjà »), tri par quantité des consoles, tri « doublons » du profil comparé ; serveur : `rc_card_owners` (« Demander en échange ») ne compte que normale / brillante / dorée.
- 📚 Collection : tout le haut flottant (`SliverFloatingHeader` dans `library.dart` : onglets, ligne d'info + tri, fragments / « Possédées ») dans un panneau opaque avec ombre : il part quand on descend et revient dès qu'on remonte un peu, sans remonter toute la liste.

## v1.0.50
_Version 1.0.50+51. Pas de cadeau de version. SQL : `sql/2026-11-08_full_art_moins_cher.sql`._

- ★ Full art moins chères : `rc__fragment_cost` = 1 500 (épique) / 4 000 (légendaire) au lieu de 3 000 / 10 000 ; même table dans l'appli (`fragmentCost`, `game.dart`) et dans le Guide.

## v1.0.49
_Version 1.0.49+50. Pas de cadeau de version. SQL : `sql/2026-11-07_dragon_ball_556.sql` (après ceux de la 1.0.48). Images : `db_cartes_2.zip` (201 à 556) dans `D:\pixeltrade\db`._

- 🔎 Cases vides des onglets Pokémon / Animés / Dragon Ball cliquables (`_PkSlot` → `openCardDetail`, navigation sur toute la série) : fiche avec Acheter / Échanger (`_BoursePanel`) et texte « pas encore débloquée » propre aux séries (`album.dart`) ; petit contour orange au dos des cartes Dragon Ball (`CardBack`, `series == 'db'`).
- 🐉 Dragon Ball : 556 cartes (`sql/2026-11-07_dragon_ball_556.sql`, noms en `U&''` : passe sans casse avec psql) : 349 persos de plus (`db_201` … `db_549`) et les 7 Dragon Balls légendaires brillantes (`db_550` … `db_556`, D-123 à D-129 de la Part 10) ; liste regroupée par personnage, anciennes cartes comprises (`kDbList` = (numéro, nom, D-xxx, Part, rareté), `num` = place dans la liste, l'identifiant ne change pas) ; images `db_cartes_2.zip` (201 à 556) dans `D:\pixeltrade\db` ; trophées Guerrier Z 50 / 200 / 556 et Super Saiyan 10 / 50 / 146.

## v1.0.48
_Version 1.0.48+49. Pas de cadeau de version. SQL, dans l'ordre : `sql/2026-11-06_cadeau_emballage.sql`, `sql/2026-11-07_tops_plus.sql`, `sql/2026-11-07_cadeau_dimanche.sql`, `sql/2026-11-07_trophees_7.sql`._

- ☀️ Cadeau du dimanche : `rc_sunday_claim(device, sig '|sunday')` (une fois par dimanche, `rc_players.sunday_got`, `rc__sunday()`) → 3 cadeaux « Cadeau du dimanche · … » (pokemon, cartoon, dragonball) via `rc__grant` ; `rc_notifs.sunday` → `Notifs.sunday` : tuile `_SundayTile` dans Paquets (`_claimSunday`), pastille de l'onglet Paquets, `Notifs.total`, notification Android n° 9 dès 9 h (`push.dart`, état `sunDay`), Guide.
- 🏅 7 trophées (39) : `cartoon`, `dragonball`, `dbholo`, `podium` (`rc_rj_wins` + `rc_rn_wins`), `score`, `boosters` (`rc_pack_log`) lus en direct dans `rc__tn` ; `sunday` compté par `rc__tbump` dans `rc_sunday_claim`.
- 🏆 Tops : `score`, `series` (cartes pk / da / db), `boosters` (période), `trophies` (paliers), `rj` / `rn` (meilleur solo de la période) dans `rc_tops` ; affichés seulement si le serveur les renvoie (`feed.dart`).
- ×N sur les cartes en double des onglets Pokémon / Animés / Dragon Ball (`_PkSlot`) et Full art (`_FullArtSlot`) via `_withCount` (`library.dart`).
- Paquets : chances par carte recalculées avec l'événement `rare_x` (`Events.rareMult`, l'écran écoute `Events.i`), chances saga / pk / da / db, rappel des garanties.

- 🎁 Cadeau : le booster offert s'ouvre dans son vrai emballage. Le serveur renvoie `gk` (type réel du cadeau) dans `rc_open_choice`, `rc_pending_get` et `rc_pick` ; `_PackOpeningPageState._art` = `result['gk'] ?? kind` pour la face / le dos du booster ; `Game.autoPickGift` garde `gk`.

## v1.0.47
_Version 1.0.47+48. Pas de cadeau de version. SQL : `sql/2026-11-06_booster_db_8.sql` (booster Dragon Ball à 8 cartes)._

- 🐉 Booster Dragon Ball : nouveaux visuels face / dos (fournis par l'utilisateur, détourés, pleine hauteur 440×856 : côtés rognés de 20 px et tassés de 9 % pour que le déchirement prenne le haut du booster) ; 8 cartes (`rc__draw_db` : 5 communes, 1 rare, 1 rare ou holo à 30 %, 1 holo).
- ⚡ Ouverture : images des cartes préchargées dès le choix du booster (`Catalog.warmImages`, appelé par `_load` de `packs.dart` : disque sur Android, cache décodé sur le web) : plus de carte noire au retournement.
- 🗂️ Collection : onglets sur deux lignes de 3 (`_seg`), « 🐉 Dragon Ball » en entier.

## v1.0.46
_Version 1.0.46+47. Pas de cadeau de version. SQL : `sql/2026-11-06_serie_dragon_ball.sql`. Images : `db_cartes.zip` dézippé dans `D:\pixeltrade\db` (+ Caddy `handle /db/*`)._

- 🐉 Série « Dragon Ball » : onglet « 🐉 DBZ » dans la Collection (`mode` 5, même grille que Pokémon), 200 cartes personnages `db_001` … `db_200` (`sys` = `saga` = `db`) du jeu « Cartes À Jouer Et À Collectionner » français (Parts 1 à 10, images de dbzcollection.fr), liste `lib/db_list.dart` (nom, numéro D-xxx, Part, rareté) ; rareté du jeu : commune → 2, rare → 3, holo → 4 toujours brillante ; fiche : Série / Numéro / Rareté ; contour argent / or comme Dessins animés. Tirage rare par `rc__saga_roll` (réglage en direct `db`, 0,15 %). Images (**non versionnées**) : `kDbBase = https://foclabroc.duckdns.org/db/` (`001.jpg` … `200.jpg`, 600×840 sans rognage).
- 🛒 Booster « Dragon Ball » (`dragonball`) : **400 pièces** dans la boutique (`rc__pack_price`), 8 cartes db différentes (`rc__draw_db` : 5 communes, 1 rare, 1 rare ou holo à 30 %, 1 holo ; `sql/2026-11-06_booster_db_8.sql`, d'abord 12 cartes), aussi en récompense / cadeau admin (`packs.dragonball`, `cards.db`) ; images `assets/booster_db.webp` / `booster_db_back.webp` (dos du booster à l'ouverture, `_specialBoosterBack`), dos de carte `assets/card_back_db.jpg` (fournis par l'utilisateur).

## v1.0.45
_Version 1.0.45+46. Pas de cadeau de version. Pas de SQL. Images : `dessins_animes_da_v2.zip` dézippé dans `D:\pixeltrade\da` (sous-dossier `2`)._

- 🖼️ Cartes Dessins animés : pochettes entières (plus de rognage : image complète sur fond flou quand le format diffère), servies depuis `da/2/` pour renouveler le cache ; fin contour argent (rareté 3) / or (rareté 4) sur la face avant.

## v1.0.44
_Version 1.0.44+45. Pas de cadeau de version. SQL : `sql/2026-11-04_serie_dessins_animes.sql` (lancé ; titres et booster relancés par Claude via l'outil SQL, psql Windows ayant cassé les accents)._

- 📺 Série « Dessins animés » : onglet « 📺 Animés » dans la Collection (`mode` 4, même grille que Pokémon), 80 cartes `da_001` … `da_080` (`sys` = `saga` = `da`, liste `lib/da_list.dart` (titre, année de première diffusion, description, affichées sur la fiche de la carte possédée), rareté 4 et toujours brillantes pour les 13 de `kDaRare`, rareté 3 sinon), tirage très rare par `rc__saga_roll` (réglage en direct `da`, 0,15 % par carte de paquet, hors tirage des sagas). Images (pochettes fournies par l'utilisateur, **non versionnées**) sur son serveur : `kDaBase = https://foclabroc.duckdns.org/da/` (`01.jpg` … `80.jpg`, 600×840, Caddy `handle /da/*`). Code des séries mis en commun : `isSeriesSys`, `kSeriesBase`, `Catalog.seriesFetch` / `seriesFetchIds`, `Catalog.daSet` (profils, comparaison, nom des paliers).
- 🎨 Collection : onglets en couleur et opaques (« ⚡ Pokémon »), tableau de bord large qui ne déborde plus sur les onglets. Prix du booster : `sql/2026-11-04_booster_da_70.sql`.
- 📺 Booster « Dessins animés » (`cartoon`) : 70 pixels (placé avant le Pokémon dans la boutique), 5 cartes da, aussi en récompense / cadeau admin (`packs.cartoon`, `cards.da`) ; image `assets/booster_da.webp` (fournie par l'utilisateur, 440×856, coins transparents) ; dos de carte propre `assets/card_back_da.jpg` (`CardBack(series:)` remplace `CardBack(pk:)`). Outil admin web : booster, carte, réglage `da`, cartes da en plein cadre.
## v1.0.43
_Version 1.0.43+44. Pas de cadeau de version. Pas de SQL._

- 🏃 Course de jaquettes refaite (maquette validée le 3/11) : rendu « Rayon de jeux » (`RnPainter`, `rn_engine.dart` : étagères en parallaxe mises en cache par segment, néons, sol ciré avec reflets, premier plan, vignette), héros cartouche en pixel art (`_heroPic`, en cache par pose / couleur), zoom 34 → 24 px/m selon la vitesse, flèche d'alerte, « OUF ! » au frôlement, annonce tous les 100 m, traînée, poussière et débris (`RnFx`, porté par `RnHero.fx`). Badge « bêta test » retiré.
- 🎮 Jouabilité : appui gardé 0,15 s, glisse tenue (`RnHero.hold`, doigt / bouton / ↓ restés appuyés), plongeon en l'air. Mêmes obstacles et mêmes plafonds serveur.
- 🎨 Choix du booster Pokémon : 6 couleurs (filtre de couleur appliqué).

## v1.0.42
_Version 1.0.42+43. Pas de cadeau de version. SQL : `sql/2026-11-03_tops.sql` (lancé)._

- 🏆 Actualité : onglets « 📰 Actualité » / « 🏆 Tops » (`TopsView` dans `feed.dart`) : 6 classements (10 premiers, joueurs bloqués exclus) sur 1, 7 ou 30 jours via `rc_tops(p_days)` (public, sans signature) ; outil admin web étape 2 en ligne.

## v1.0.41
_Version 1.0.41+42. Pas de cadeau de version. SQL : voir ci-dessous (lancés)._

- 🔴 Booster Pokémon : 100 pixels, 5 cartes Pokémon (brillantes dès la 152), aussi en récompense / cadeau admin (`pokemon` dans `kRewardPacks`, `rc__rw_clean`, `rc__grant`) : `sql/2026-11-02_booster_pokemon.sql` (à lancer). Image `assets/booster_pokemon.webp` à déposer par l'utilisateur.
- 🏆 7 trophées (+ `react` 10/50/200 lu en direct, `craft` 5/25/100, `sagacards` 25/75/156 lu en direct) : `pioche` 5/30/100, `express` 5/30/100, `wheel` 10/50/200, `pokemon` 10/50/185 (lu en direct dans `rc__tn`) : `sql/2026-11-02_trophees_pioche_express_roue_pokemon.sql` (à lancer après `_pioche_express.sql`).
- ⚡ Bonus : Pioche du jour rouverte à minuit (tuile rafraîchie), Défi express en direct (déclencheur `rc_express_rt` → `prog`, dans `sql/2026-11-01_pioche_express.sql` à relancer).
- ⚡ Collection : « fusions » = seulement les cartes fusionnables (5 normales ou 3 brillantes, hors sagas) ; filtres « Fusion normales ×5 » et « Fusion brillantes ×3 » (`CardFilter.show` 6 / 7 / 8).

## v1.0.40
_Version 1.0.40+41. Pas de cadeau de version. SQL (dans l'ordre, après ceux de la 1.0.39) : `sql/2026-11-01_actu_reactions_merci_bravo.sql`, `_chat_supprimer.sql`, `_pioche_express.sql`._

- 🃏 Bonus : « Pioche du jour » (1 / jour, 5 cartes face cachée, 1 choisie, toutes retournées, sans Pokémon ni sagas) ; « Défi express » (mission du jour commune, suivie par `rc__wbump` → `rc__xbump`, récompense à récupérer).
- 👏 Actu : réactions « Merci » et « Bravo » (5 réactions).
- 🗑 Messages : suppression de son propre message (appui long).
- 🔎 Collection : filtre « Possédées » (Pokémon, Full art).
- ✨ Full art : reflet doux sans lignes colorées.
- 🤝 Échanges : détail corrigé (« dernière carte » seulement si vraiment réservée).

## v1.0.39
_Version 1.0.39+40. Pas de cadeau de version. SQL : `sql/2026-11-01_roue_12h_pokemon.sql`, `_defis_semaine_plus_longs.sql`, `_board_solo.sql` puis `_echange_cartes_reservees.sql` (à lancer)._

- 🎡 Roue de la fortune : un tour toutes les 12 h, gains doublés (600 max, JACKPOT 2 000 en or), 9e case « Pokémon » (carte au hasard dans « Cartes à ranger »). Roue en or seulement au 1er tour du jour de série multiple de 7.
- 📅 Défis de la semaine : objectifs ~2,5x plus hauts, récompenses 200 à 300 pièces.
- 🤝 Échanges : cartes proposées sorties du stock tant que l'échange est en attente (`held`, rendues si annulé / refusé / échoué).
- 🎮 Voisinage : « En solo » (borne « SOLO », bouton grisé) au lieu de « Regarder » pour un joueur en solo ; début / fin de solo envoyés en temps réel.
- 🃏 Pokémon : brillante avec effet dès la 152, « Basic » avant (pas de dorée ni de fusion) ; images gardées sur le disque (Android) pour un affichage instantané.

## v1.0.38
_Version 1.0.38+39. Pas de cadeau de version. SQL : `sql/2026-10-30_course_sans_limite.sql` (à lancer)._

- 🏃 Course de jaquettes : plus de limite de 2 min (fin à la chute, garde-fou d'1 h). Vitesse : +0,1 m/s par seconde jusqu'à 22 m/s, puis +0,02 m/s par seconde jusqu'à 36 m/s. Plafond serveur 100 + 40 m/s.
- 🚀 Rétro Jump : plus de limite de 2 min non plus (duel, tournoi), chrono en temps écoulé.
- 🕹️ Snake : swipe plus sensible (10 px), joystick avec hystérésis et zone morte réduite, 3 virages en attente au lieu de 2.
- 💾 Sauvegarde de nuit complète (`selfhost/sauvegarde.ps1`) : base entière, rôles, réglages, images Pokémon, copie vers un autre disque.

## v1.0.37
_Version 1.0.37+38. Pas de cadeau de version. SQL : `sql/2026-10-30_admin_pokemon.sql`._

- 🛠️ Admin : « Carte Pokémon au hasard » dans les récompenses / cadeaux, et réglage « Pokémon (%) » dans les réglages en direct.
- 🕹️ Snake : joystick tactile à la place des 4 flèches.
- 🏃 Course de jaquettes : boutons « Sauter » et « Glisser » côte à côte en bas.

## v1.0.36
_Version 1.0.36+37. Pas de cadeau de version. SQL : voir ci-dessous._

- 🃏 Ligne « Pokémon » (possédées/185) dans « Mes séries » / « Ses séries » et dans la comparaison entre joueurs.

## v1.0.35
_Version 1.0.35+36. Pas de cadeau de version. SQL : `sql/2026-10-30_profil_vitrine.sql` (à lancer)._

- 🛠 Changer d'avatar / de pseudo ne dit plus « Carte de vitrine non possédée » : les cartes qu'on n'a plus sont retirées de la vitrine (`rc_set_profile` + appli).

## v1.0.34
_Version 1.0.34+35. Pas de cadeau de version. SQL : voir ci-dessous._

- 🃏 Cartes Pokémon en plein cadre (image seule, sans cadre) avec leur dos bleu (`assets/card_back_pk.jpg`).
- ⚡ Fiche Pokémon épurée : nom, Bourse, Vitrine. Ligne « Pokémon » dans la progression de la Collection.

## v1.0.33
_Version 1.0.33+34. Pas de cadeau de version. SQL : `sql/2026-10-30_serie_pokemon.sql` (lancé avant la mise en ligne)._

- 🃏 **Onglet Pokémon** dans la Collection : 185 cartes (`pk_001` … `pk_185`), tirage très très rare (0,15 % par carte de paquet, réglage `pk`).
- ✨ Dès la carte 152 : toujours brillantes. Images hébergées sur le serveur (`kPkBase`).

## v1.0.32
_Version 1.0.32+33. Pas de cadeau de version. SQL : `sql/2026-10-30_course_jaquettes.sql` (à lancer avant la mise en ligne)._

- 🏃 **Course de jaquettes** (bêta test, Salle de jeux) : runner saut / glisse, 2 minutes, mêmes obstacles pour tous (graine serveur), distance en mètres. Réutilise les duels Rétro Jump (`rc_rj.kind` = `jump` / `run`).
- 🥇 **Solo du jour** : classement, lots 500 + 2 ▦ / 300 + 1 ▦ / 100 (`rc_rn_*`). **Duel en direct** avec fantôme, spectateurs, tournoi non géré. Seules les appli ≥ 1.0.32 reçoivent les défis de course.
- Actu : `rn` / `rndraw` / `rnsolo`. Guide et « Nouveautés » à jour.

## v1.0.31
_Version 1.0.31+32. Pas de cadeau de version. Pas de nouveau SQL (toujours `sql/2026-10-30_fragments_full_art.sql`)._

- ★★ **Fabriquer depuis l'onglet Full art** : toucher une case vide ouvre la page « Fabriquer » (aperçu, coût, solde, bouton).
- 🔢 **Compteur de fragments** en haut de l'onglet Full art.

## v1.0.30
_Version 1.0.30+31. Pas de cadeau de version. SQL : `sql/2026-10-30_fragments_full_art.sql`._

- ♻ **Fragments de full art** : `rc_recycle` / `rc_recycle_dupes` donnent des fragments (`rc_players.fragments`, même table `rc__recycle_value`, `recycle_x` gardé) et plus de pièces ; `rc_me` les renvoie.
- ★★ **Fabriquer une full art** : `rc_craft_full` (finition 3, épique / légendaire de console hors saga, une fois par carte) pour `rc__fragment_cost` = 3 000 / 10 000 fragments ; bouton sur la fiche de la carte, compteur sur le raccourci ♻ de la Collection, Guide à jour. Fabriquer une carte normale reste en pièces.

## v1.0.29
_Version 1.0.29+30. Pas de cadeau de version. SQL : `sql/2026-10-29_consoles_2600_coleco_saturn_wii_wiiu_xbox.sql`, puis `sql/2026-10-29_sagas_crash_dk_mk_ff.sql`._

- 🎮 **6 consoles** (400 cartes) tirées des gamelists de `E:\roms` sur le mini PC : Atari 2600 (100), Wii (100), ColecoVision, Saturn, Wii U, Xbox (50). Rareté par la note du gamelist (100 : 55/25/12/6/2, 50 : 28/12/6/3/1), numéros par ordre alphabétique ; jeux adultes et « -presentation- » exclus ; genres normalisés + traduits, descriptions anglaises vides. Dépôt `retro_collec_assets` : jaquettes 300×400, captures (titleshots) 480×360, packs, `catalog.json`. Appli : `assets/consoles` + `assets/logos`, `kConsoleBrand` / `kConsoleYear` / `kConsoleAccent`, `short`, `_kDarkBoardLogos` (saturn, wii, wiiu), trophée `consoles` or = 29 (`rc__tpool`), README.
- 📚 **4 sagas** : Crash Bandicoot (`crash`), Donkey Kong (`dk`), Mortal Kombat (`mk`), Final Fantasy (`ff`), 10 cartes holo chacune (`kSagas`, cartes serveur `sg_<id>_NN`), logos `assets/sagas/<id>.webp` (FF : liseré bleu nuit pour fond clair) ; trophée `sagas` or = 12 (`rc__tpool`, `trophies.dart`), README.

## v1.0.28
_Version 1.0.28+29. Pas de cadeau de version. SQL : `sql/2026-10-29_full_art_carte_a_part.sql`._

- ★ **Full art = carte à part** : `rc__is_new(device, card, finish)` (groupe normal / brillant / doré, ou full art) pour « Nouvelle ! » et le défi « nouvelles cartes » (`rc_open`, `rc_pick`, `rc_stock_take`, `rc_wheel`, `rc_craft`, `rc_market_buy`, `rc__market_buy1`) ; `rc_recycle` garde 1 exemplaire de chaque groupe ; full art hors des consoles : `rc__milestones`, `rc__rescore` (`cards`, recalculé pour tous), `rc_missing_finder`, `rc_market_groups` (manquantes par groupe). Appli : `qBase` / `qGroup` / `qDupeOf` / `qDupe`, `Game.has` (sans full art) / `hasF`, `bestFinish(full: false)` dans les grilles de console, filtre « Full art » retiré des consoles (raccourci ★★ → onglet Full art), doublons par groupe (Collection, Vente, Échanges, bouton Recycler), Bourse / échanges « manquante » par groupe, Guide.
- 📦 « Ouvrir un autre » : même catégorie que le paquet ouvert (paquets à pixels payés en pixels, `sconsole` avec sa console ; lot de 5 terminé → « Racheter un lot de 5 » via `rc_buy_lot`, gratuit le samedi).

## v1.0.27
_Version 1.0.27+28. Cadeau : celui de la 1.0.23 pour ceux qui ne l'ont pas eu (`sql/2026-10-27_cadeau_1027.sql`)._

- 🛠 Carte « Solo du jour » : colonne des boutons Jouer / Scores à largeur fixe (`SizedBox(width: 112)`), le texte s'affichait lettre par lettre.

## v1.0.26
_Version 1.0.26+27. Cadeau : celui de la 1.0.23 pour ceux qui ne l'ont pas eu (`sql/2026-10-27_cadeau_1026.sql`)._

- 🏆 **Tournois Rétro Jump** (`sql/2026-10-27_rj_tournoi.sql`) : `rc_tour.game` accepte `rj` (`rc_admin_tour_save`, formulaire admin), manches en duel Rétro Jump (`rc__tour_game` : départ 8 s, 2 min), sans gains par manche (`rc__rj_finish`), égalité rejouée, absents des deux côtés → tirage au sort (`rc__rj_settle`), réglées par `rc__tour_tick`, comptées par `rc_rj_tour` → `rc__tour_game_done` ; ouverture auto (`TourWatch._openGame` → `rjState`), note du tournoi dans `RjGamePage`.
- 🎯 Partie solo : pas de fenêtre de défi pendant la partie (`DuelWatch.inGame`), joueur compté « en partie » pendant au plus 3 min (`rc__duel_busy` lit `rc_rj_runs`), fin envoyée même à 0 en quittant ; bouton « 🏆 Scores » dans la carte Solo du jour.
- ⚔ Joueurs en ligne (Voisinage) : bouton « 🚀 Rétro Jump » à côté de 4 en ligne / Console Wars.

## v1.0.25
_Version 1.0.25+26. Cadeau : celui de la 1.0.23 pour ceux qui ne l'ont pas eu (`sql/2026-10-27_cadeau_1025.sql`)._

- 🚀 **Rétro Jump solo du jour** (`sql/2026-10-27_rj_solo.sql`, `lib/rj_solo.dart`) : parcours du jour (`rc_rj_day.seed`), parties illimitées (`rc_rj_runs`, plafond 60 + 70 pts/s, 3 s entre deux départs, 300 par jour), meilleur score du jour (`rc_rj_best`), 3 premiers payés le lendemain (`rc__rj_solo_pay` : 500 + 2 ▦ / 300 + 1 ▦ / 100, `rc_rj_wins`, Actu `rjsolo`), historique (`rc_rj_solo_winners`). Carte « Solo du jour » dans le salon Rétro Jump (`DuelKind.header`), `RjSoloPage`, `RjSoloRunPage`, `RjWinnersPage`.
- 🛡️ Défi en direct refusé si l'un des deux est déjà en partie en direct (invitation et acceptation, 4 en ligne / Console Wars / Rétro Jump).
- 🚀 Héros Rétro Jump : la fusée (`rjDrawRocket`) remplace le robot.

## v1.0.24
_Version 1.0.24+25. Pas de cadeau de version._

- 🤖 **Duel Rétro Jump en direct** (`sql/2026-10-27_duel_retro_jump.sql`, `lib/rj_engine.dart`, `lib/rj_duel.dart`) : 3e jeu de la Salle de jeux, en direct seulement. Même parcours pour les deux (graine du serveur, `RjRng` mulberry32 identique Android / JS / Wasm), monde fixe 360 × 640, sans bonus, 2 min, le plus haut gagne (gains du 4 en ligne). Fantôme de l'adversaire par le relais (`rjpos`, ≈ 10 / s, `LiveLink.play` / `sendPos` / `positions`), hauteur au serveur toutes les 2 s (`rc_rj_score`, plafond 70 pts/s), déconnexion = tombé après 20 s. Spectateurs, réactions, Actu, journal admin, « En partie » partout (`rc__duel_busy`). Défis seulement vers les appli qui connaissent le jeu (`rc_players.rj_ok`, `rc_duel_ping(…, p_rj)`). **Relais à mettre à jour** (`selfhost/rc-realtime/server.js`).

## v1.0.23
_Version 1.0.23+24._

- 🕹️ **Bornes jouables** (`sql/2026-10-27_bornes_jouables.sql`, `lib/cab_games.dart`) : chaque borne du Voisinage lance un mini-jeu choisi par son propriétaire (Snake, Casse-briques, Esquive) ; écran de la borne en mode démo (jeu + record de la semaine / avatar, 3 s chacun) ; page de la borne `CabinetPage` (jouer, records de la semaine, profil, stats si c'est la mienne) ; partie `CabPlayPage` (`MiniGameView`, 60 pas / s, 340 × 440 logiques) ; choix du jeu `MyCabGamePicker` dans « Ma borne : jeu et habillage ». Record battu = +20 pièces (1 fois par jour et par borne, pas la sienne) ; propriétaire +1 pièce par partie d'un autre (5 par joueur, 30 par jour) ; records remis à zéro le lundi et au changement de jeu ; score impossible pour la durée refusé. Temps réel : `me` {k: cabrec} (toast au propriétaire), `rc_all` `cab`.
- 🎨 7 habillages de borne (`assets/arcade/*.webp`, `sql/2026-10-27_bornes_habillages.sql` : `rc_set_house`) : Game Boy 1 300, Bonbons 1 400, Forêt enchantée 1 500, Pirate 1 600, Égypte 1 700, Cyberpunk 1 800, Noël 1 900 cartes.
- 🎁 Cadeau de version : 600 pièces + 1 booster premium (`sql/2026-10-27_cadeau_1023.sql`, comptes créés avant le 27/10 9 h).
- 🎮 4 consoles : Game Boy et Amiga 1200 (100 cartes), Lynx et Supervision (50 cartes) → 23 consoles, 1 900 cartes ; sagas Kirby et Street Fighter (`sql/2026-10-27_consoles_gb_amiga1200_lynx_supervision_sagas.sql`) ; trophées or : 23 consoles, 8 sagas.
- ★★ Collection : onglet Full art (`library.dart`, `fullArtCards`, `_FullArtSlot`) ; icône des sagas 📚.
- 🔒 Limite d'inscriptions / connexions par IP : IPv6 comptée par /64 (`sql/2026-10-27_ip_v6_64.sql`, `rc__ip_key`).
- 🛠 `setState` après `await` protégés par `mounted` (13 endroits).
- ⭐ Paquets premium (achetés ou reçus en cadeau) et paquet gratuit comptés dans les défis et le trophée Premium (`sql/2026-10-27_premium_defis.sql` : `rc_pending.gk`, `rc_pick`).
- 🃏 Cartes de récompense dans un stock « Cartes à ranger » (`sql/2026-10-27_stock_cartes.sql` : `rc_card_stock`, `rc_stock_list`, `rc_stock_take`, `rc__grant`, `rc_notifs.cards`) ; page `CardStockPage` (`packs.dart`).
- 🚀 Full art allégé (`cards.dart`) : prisme en un dessin, fond sans flou, capture réduite, couche en cache.
- ⚔ Défi accepté : `DuelWatch.watchOut` ouvre la partie hors du salon.
- 🔄 Échange : filtre « Qu'il n'a pas » ; `Game.i.sync()` sur les événements temps réel trade / sale / gift.

## v1.0.22
_Version 1.0.22+23._

- 🏅 Paliers de collection gagnés affichés dans le récapitulatif du paquet (`_milestones`, `packs.dart`).
- ♻️ **Recyclage rééquilibré** (`sql/2026-10-23_recyclage.sql`) : 2 / 5 / 20 / 60 / 200 pièces au lieu de 5 / 15 / 50 / 150 / 500
  (× 3 brillante, × 10 dorée, × 30 full art inchangés). Un paquet mixte recyclé valait ≈ 135 pièces pour 100 payées.
- ✨ Full art plus fréquentes : réglage en direct `fullart` = 3 % des épiques / légendaires (au lieu de 0,2 % : aucune n'était encore sortie). Valeur par défaut de l'appli (`rcLive`) et de l'admin passée à 3.

## v1.0.21
_Version 1.0.21+22._

- ⚡ **Déchirer et tout voir** : bouton sous le paquet à déchirer → toutes les cartes d'un coup (récapitulatif).
- 🏆 Tournois : fenêtre de félicitations pour le podium (lots, cagnotte), paquets des lots nommés « Tournoi X · … »
  (`sql/2026-10-22_tournois_suite.sql`), score des manches vu de son côté, plus de « Voir le plateau » en partie de tournoi.
- Pas de fenêtre de défi pendant l'ouverture d'un paquet ni pendant un match de tournoi (montrée juste après).
- Corrigé : case « Paquet entamé » fantôme (« Ouvrir un autre », réponses en retard, erreurs prises pour « déjà ouvert ») ;
  messages du chat affichés en double après un envoi.

## v1.0.20
_Version 1.0.20+21._

- 🏆 **Tournois** (Salle de jeux) : créés par l'admin (4 en ligne ou Console Wars, 4 / 8 / 16 places, inscription gratuite
  ou payante avec cagnotte 100 % ou 70 / 30, lots pour le 1er, le 2e et les demi-finalistes), arbre tiré au sort avec
  exemptés, matchs en direct (1 manche, finale en 2 manches gagnantes, nul rejoué), forfait après 3 min d'absence,
  arbre en direct avec matchs à regarder, podium, annonce dans l'Actu (`sql/2026-10-22_tournois.sql`).
- Fenêtre « Ton match commence ! », ouverture automatique de chaque partie, rappel 10 min avant le début.
- Trophée **Champion** (1 / 3 / 10 tournois gagnés), section Tournois dans le Guide.

## v1.0.19
_Version 1.0.19+20._

- 📖 **Guide du jeu** (menu latéral) : cartes, raretés, finitions, calcul du score, paquets, pièces et pixels, doublons,
  Bourse, échanges, cadeaux, duels, défis, trophées, voisinage, parrainage.
- **Temps réel instantané** : en ligne dès l'ouverture du jeu, hors ligne quelques secondes après la fermeture (présence tenue
  par le relais), événements sans attente, reconnexion plus rapide, moins de vérifications en arrière-plan.
- **Spectateurs visibles** (👁 N) et **réactions en direct** des spectateurs pendant les duels.
- **Voisinage → « Trouver mes cartes manquantes »** : voisins qui les ont en double, filtre par console, échange préparé.
- **Pseudos décorés** : emojis et symboles affichés (24 caractères) ; connexion et @mentions sur les lettres et chiffres.
- **Messages** : `@tous` de l'admin prévient tous les joueurs.
- **Sécurité** : 5 comptes par jour et par connexion, Bourse / cadeaux / échanges 24 h après la création d'un compte,
  cadeaux de version réservés aux comptes existants, blocage des connexions ratées par adresse, relais limité par adresse.
- **Web plus rapide** : WebAssembly, police intégrée, jaquettes gardées dans le cache du navigateur.
- Admin : courriers et cadeaux de l'admin dans le Journal.

## v1.0.18
_Version 1.0.18+19._

- 🎁 **Cadeau de mise à jour** : 600 pièces, 8 pixels et 1 booster premium (dans Paquets → Cadeaux reçus), une fois par joueur (`rc_upgrade_gift`).
- **5 nouvelles consoles** : 3DS, SG-1000, Dreamcast, Atari 7800 et Amiga CD32, 50 cartes chacune (1600 cartes, 19 séries),
  descriptions en français et en anglais ; trophée « Console complète » en 1 / 5 / 19.
- **Temps réel partout** : messages, notifications, échanges, ventes, Bourse, Actu, événements, défis, trophées, profils et
  collections ouverts, joueurs qui arrivent ou partent.
- **Mode spectateur** : regarder les duels en direct des autres (salon « À regarder », liste En ligne, borne IN GAME).
- **Onglet « Salle de jeux »** : 4 en ligne et Console Wars sortis de Bonus, bouton « Jeux en cours ».
- **Profil** : Ma borne / Thème / Musique en haut ; « Mes séries » en déroulant, « Ses séries » sur le profil des autres.

## v1.0.17
- Bascule sur le serveur maison (`api.foclabroc.duckdns.org`), message « Serveur indisponible » / « Pas de connexion au serveur ».

## v1.0.16
- Thème « Mur de cartes » par défaut, 13 thèmes plus doux, cadeau de mise à jour (500 pièces).

## v1.0.15
_Version 1.0.15+16._

- **Thèmes refaits** : 12 nouveaux fonds colorés (Envahisseurs, Blocs, Cerise, Mandarine, Lagon, Raisin, Citron,
  Menthe, Corail, Ciel, Bonbon, Rétro gris). Motif fixe ou animation lente ; les fonds fixes ne sont plus redessinés en continu.
- **Sagas Resident Evil et Castlevania** : 2 nouvelles sagas de cartes holo, avec leurs albums et logos dans la Collection.
- **Bourse : achat groupé** : sélection de plusieurs cartes et achat en une fois (`rc_market_buy_many`).
- **Bornes illuminées** au Voisinage : halo, fronton, écran qui pulse, reflet, lueur au sol.
- **Trophées** : tous dans un déroulant au profil (fermé par défaut, doré s'il y a des paliers à récupérer) ;
  trophée Sagas en 1 / 3 / 6 (or = les 6 sagas), paliers déjà gagnés conservés.
- **Serveur moins sollicité** : `rc_me` ne renvoie la collection que si elle a changé, vérifications coupées
  en arrière-plan / onglet caché, défis vérifiés toutes les 20 s au repos.
- **Admin** : journal d'activité des joueurs (Outils → Activité).
- **Joueurs en ligne** : en ligne = vu il y a moins de 75 s (au lieu de 10 min), compteur du menu mis à jour toutes les 10-20 s ;
  « ⚔ En partie » dans la liste et IN GAME sur la borne pendant un duel en direct (bouton Défier grisé) ;
  salon des duels rechargé si le joueur défié est parti.

## v1.0.14
_Version 1.0.14+15._

- **Pastille trophées** : une pastille sur le profil (menu) signale les paliers de trophées à récupérer.
- **Pièces et pixels des autres joueurs** de nouveau visibles : sous leur borne au Voisinage et en haut de leur profil.
- **Musique « Aucune »** (Profil → Musique) : coupe toute la musique, les bruitages restent. Le bouton son de l'écran titre suit le réglage son, plus la musique seule.

## v1.0.13
_Version 1.0.13+14._

- **Trophées** : 24 trophées à 3 paliers (bronze, argent, or) au profil : paquets, cartes, consoles et sagas complètes,
  jours de connexion, épiques, légendaires, brillantes, dorées, Full art, fusions, recyclage, duels joués et gagnés, cadeaux,
  ventes, achats, échanges, Gamedle (et du premier coup), quiz, défis de la semaine, coffres, paquets premium.
  Chaque palier se récupère (100, 300, puis 800 pièces + 3 pixels). 3 trophées en vitrine, visibles sur le profil
  et sous l'écran de la borne : les meilleurs automatiquement, ou ceux qu'on choisit. L'historique déjà joué est repris.
- **Défis de la semaine tournants** : chaque lundi, 6 défis tirés au hasard (les mêmes pour tous) parmi 12 :
  paquets, cadeaux (remplace le recyclage), échanges, duels gagnés, Gamedle, épique, duels joués, nouvelles cartes,
  quiz, ventes à la Bourse, paquet gratuit plusieurs jours, paquets premium.
- **Nouveaux avatars : 30 personnages de jeux vidéo** (Mario, Luigi, Peach, Bowser, Yoshi, Toad, Link, Samus, Kirby, Sonic, Tails,
  Fox, Donkey Kong, Lara Croft, Deadpool…), détourés (fond transparent). Ils remplacent les 18 anciens
  (les joueurs gardent leur numéro d'avatar, seule l'image change).
  Sur l'écran des bornes, l'avatar flotte sans fond (va-et-vient et légère bascule, plus calme si la borne est éteinte).
  Au profil, l'avatar passe dans un carré arrondi au dégradé de couleurs tiré au hasard, qui pulse.
- Cartes de saga : un nom trop long passe sur 2 lignes (police un peu réduite) au lieu d'être coupé.
- **Voisinage : la salle « Pixel Arcade »** remplace l'immeuble. Chaque joueur a sa borne d'arcade : pseudo sur le fronton,
  avatar et score à l'écran (allumé avec PLAYING qui clignote s'il est en ligne, OFFLINE sinon), pseudo qui défile s'il est trop long, 🎁 pour offrir un paquet, badge 1P sur la sienne.
  Podium pour les 3 premiers (projecteur sur le n°1), puis rangées de 3 bornes ; comptoir en bas (cadeaux, recherche).
- **16 habillages de borne** dessinés (pierre, brique, bois, lierre, néon, art déco, verre, château, japonais, arcade, spatial,
  sous-marin, plage, neige, Halloween, or), mêmes paliers de cartes que les anciens thèmes d'étage (rien à changer côté serveur).
- **4 en ligne : nouvelle grille** façon borne d'arcade : double cadre néon (cyan et rose), rivets, reflet vitré,
  pieds ; trous creusés ; pion fantôme translucide avec flèche dorée qui bouge et colonne surlignée en doré ;
  à la victoire, les 4 pions clignotent et un trait lumineux les relie.
- **Paquets : vue en mosaïque** (stock, paquet gratuit en grand, boutique en grille) ; les pièces et pixels du bandeau
  ouvrent la boutique / les boosters Pixels. Un paquet entamé (choix du booster quitté) reste dans le stock et se reprend
  d'un toucher ; plus d'erreur « aucun booster à choisir ».
- **Retour Android** : chaque appui ouvre ou ferme le panneau latéral.
- **Notifications Android** : icône du jeu (silhouette blanche dans la barre d'état, icône en couleur dans la notification).
- **Sagas** : cartes numérotées (#01…#10), sagas dans les filtres de console (Bourse, échanges) et dans les séries du profil.
- **Duels** : message quand l'adversaire répond à ton défi ; Entrée envoie le défi / la revanche.
- **Bourse** : nouvelles ventes mises en avant dans « Vendre » (pastille rouge) ; sur PC / écran large, acheter une carte
  ne ferme plus l'écran principal.
- **Profil** : dernière connexion connue (au jour près) quand l'heure exacte manque.
- **Web** : la musique repart bien du début à la fin du morceau.
- **Voisinage** : bouton cadeau des bornes en icône ; sur le web, moquette qui ne déborde plus sur le menu et projecteur du
  podium en faisceau flou.
- **Page admin** (réservée aux admins) : comptes, liens suspects, stats cliquables, chat signalé, courrier et cadeau ciblé,
  sondage, événements, bandeau, maintenance, réglages en direct, version minimale, offres de la Bourse, recherche de carte, journal.

## v1.0.12
_Version 1.0.12+13._

- **Duels : messages** — un petit mot avec un défi ou une revanche (phrase toute faite ou texte de 60 caractères,
  filtré comme le chat), affiché dans la fenêtre « X te défie ! » et dans le salon ; réponses rapides de l'invité
  (« J'arrive ! », « Dans 5 minutes »…, ou texte), vues par celui qui attend. SQL : patch_duels_messages.sql.
- **Duels : réactions en grand** au milieu du plateau avec le nom, boutons plus gros, phrases rapides en partie
  (« Bien joué ! », « Oups 😅 », « GG 🤝 », « Pas mal ! »).
- **4 en ligne** : les pions posés remplissent tout le trou (avant : trop petits), pion fantôme plus grand.
- **Bonus / Jeux** : pastilles qui pulsent (à toi de jouer, invitations, tour de roue), halo rouge, cases mises à jour en direct.
- **Menu** plus compact (tout tient sur un écran) ; **Collection** : tableau de bord replié par défaut, flèche pour le déplier.

## v1.0.11
_Version 1.0.11+12._

- **Sagas** (Collection : sélecteur « 🎮 Consoles | 🌈 Sagas ») : Mario, Sonic, Zelda et Pokémon, 10 cartes chacune.
  Une carte de saga est une version holographique (cadre arc-en-ciel qui tourne, halo de la couleur de la saga, logo,
  reflet holo qui suit le doigt, numéro) d'une carte existante ; elle va uniquement dans l'album de sa saga. Chaque
  carte tirée dans un paquet a 3,2 % de chance d'être une carte de saga (aussi rare qu'une épique). Ni fabrication ni
  fusion. Affiches animées (logo, éventail des 3 meilleures cartes). Paliers : 5/10 → 100 pièces, 10/10 → 500 pièces
  + 2 pixels ; nouvelles « carte de saga » et « saga complète » dans les Actualités. SQL : patch_sagas.sql.
- **Profil d'un voisin** : rubriques « 🎯 Il a, tu n'as pas » (ses doubles d'abord, toucher = demander en échange) et
  « 🔁 Tu as, il n'a pas » (toucher = lui proposer la carte), avec « Tout voir » ; les séries deviennent « Vous deux,
  console par console » (ta barre et la sienne, la plus avancée en vert).
- **Actualités : réactions** 👏 🔥 😮 sous chaque nouvelle (une par joueur, toucher la même l'enlève). Pastille sur
  Actualités quand d'autres joueurs réagissent à tes exploits. SQL : patch_social.sql.
- **Parrainage** (case sous « Partager ») : ton code PT-XXXXXX, ajouté au message de partage ; le filleul l'entre à
  l'inscription ou pendant sa première semaine ; quand il a ouvert 5 paquets et joué 2 jours différents, vous recevez
  chacun un paquet premium dans le stock. 10 filleuls au plus. SQL : patch_social.sql.
- **Défis de la semaine** (nouvel onglet « Défis » dans le menu, sous Paquets) : 6 défis du lundi au dimanche (ouvrir
  10 paquets, recycler 30 doublons, 3 échanges/achats/ventes, gagner 2 duels qui rapportent, réussir 3 Gamedle,
  obtenir une carte épique ou mieux). Bouton « Récupérer 150 🪙 » quand un défi est fini, pastille dans le menu.
  Les 6 récupérés : coffre de 500 pièces + 2 pixels + 1 paquet premium dans le stock. Remplacent les missions du jour
  (retirées de l'onglet Paquets). SQL : patch_defis_semaine.sql.
- **Voisinage** : la tour n'affiche plus les joueurs absents depuis plus de 7 jours (ils reviennent dès qu'ils se
  reconnectent).
- **Collection** : les affiches des consoles sont animées (rayons qui tournent, console qui flotte, lueur, reflet,
  bandeau, barre qui se remplit, étoiles sur les séries complètes) et n'ont plus la trame de points.
- **Titres des onglets** : majuscules pixel blanches avec un halo et un soulignement de la couleur du thème, et l'icône
  de l'onglet dans une pastille lumineuse (sur les écrans assez larges). Le titre rétrécit si la place manque : pièces
  et pixels gardent toujours leur taille.
- **Partager ce jeu à tes amis** : case en bas du panneau latéral (sous Joueurs en ligne). Sur Android, ouvre la fenêtre
  de partage du téléphone (SMS, WhatsApp, Messenger…) avec le lien du dernier APK et celui de la version web de test,
  plus ton pseudo ; sur le web, le texte est copié pour le coller dans un message.
- **Vitrine** : un « + » dans chaque case vide ouvre mes cartes, de la plus rare à la moins rare (dans leur meilleure
  finition) pour en ajouter une ; maintenir une carte puis la faire glisser sur une autre case change l'ordre.
- **Bourse, autres onglets revus** dans le style du magasin :
  - Vendre : « En vente » en grille (prix sur la carte, bouton rouge « Retirer » sous chaque carte, avec confirmation)
    et « Vendues récemment » à part (tampon VENDUE, acheteur, total sur 7 jours) ; recherche dans le choix des cartes.
  - Échanges : pastilles Reçus / Envoyés / Terminés, échanges en cartes compactes (tu donnes ⇄ tu reçois, écart de
    valeur, Détail / Refuser / Accepter).
  - Historique : bilan total (gagné, dépensé, échanges), pastilles Tout / Ventes / Achats / Échanges, regroupé par
    jour, « Voir plus » par pages de 50 (SQL : rc_history_page dans patch_bourse_magasin.sql).
- **Bourse, nouveau magasin** : recherche par nom, filtres en pastilles (Manquantes d'un toucher ; console, rareté,
  finition et tri dans une fenêtre), rubriques « 🎯 Il te manque », « 💰 Bonnes affaires » (au moins 20 % sous le prix
  moyen payé sur 30 jours) et « 🔥 Nouveautés » (du jour), puis la grille de toutes les cartes en vente avec le prix
  sur chaque carte et le nombre d'offres. SQL : patch_bourse_magasin.sql.
- **Bourse** : dans la liste des offres d'une carte, la carte s'affiche en entier (image et titre) même quand on ne l'a pas,
  dans la finition de l'offre la moins chère (avant : silhouette grise et « #023 »).
- **Bourse** : toucher la carte dans la liste des offres l'ouvre en grand (on peut la faire tourner au doigt).
- **Full art comptées** : nouveau raccourci « ★★ full art » dans Collection (ouvre la liste filtrée) et case « full art »
  dans les statistiques, à côté des brillantes et des dorées.
- Titres pixel restants sans majuscules accentuées (fin de partie du 4 en ligne « DEFAITE », intertitres des événements).

## v1.0.10
- **4 en ligne et Console Wars gratuits** : plus de mise. Le gagnant gagne 150 pièces + 1 pixel, le perdant 10 pièces
  de consolation (match nul au 4 en ligne : 10 chacun). On peut défier tout le monde, même sans pièces.
  Anti-triche : gains seulement contre un joueur inscrit depuis au moins un jour, et 4 parties payées par jour
  contre le même adversaire ; au-delà, partie amicale (sans gains).
  Le joueur est prévenu avant de jouer : « 🤝 Amicale » dans la liste des joueurs avec la raison, confirmation avant
  d'envoyer le défi, et rappel dans la fenêtre d'attente, la fenêtre de défi reçu et pendant la partie.
  SQL : patch_duels_gratuits.sql.
- **Joueurs en ligne dans le menu** : une case « 🟢 Joueurs en ligne · N » en bas du panneau latéral ouvre la liste
  des connectés (Défier, Étage).
- **Ordre des consoles** : menu déroulant à côté de « Mes consoles » (les plus complètes, les moins complètes,
  les plus anciennes, les plus récentes, nom, ordre habituel), mémorisé.
- **Accents dans les titres en police pixel** : « ÉVÉNEMENTS » s'affichait « éVéNEMENTS » (la police n'a pas de
  majuscules accentuées) ; les titres pixel passent sans accent sur les majuscules.
- **Écran de connexion** : au premier lancement, « CONNEXION » (pseudo + mot de passe, ou code de sauvegarde),
  et en dessous « NOUVEAU JOUEUR » pour créer son profil (pseudo, mot de passe, avatar).
- **Nouvelle icône**, plus visible : trois boosters (rouge, or, vert) en éventail et le logo PIXEL TRADE de l'écran titre, sur fond bleu vif.
- **Game Boy Color** : la carte de la console montrait une Game Boy classique, c'est maintenant une vraie Game Boy Color.
- **Cartes Full Art** (nouvelle finition, épiques et légendaires seulement) : 0,2 % de chance sur chaque épique
  ou légendaire tirée. L'écran du jeu en décor, la jaquette dans un cadre doré à sa forme (large, carrée, haute),
  plaque gravée avec le titre ; fixe, seul le brillant (prisme, or) suit l'inclinaison. Compte 6× au classement
  (le double d'une dorée), recyclage 30×. Filtre « Full art ★★ » dans les cartes, actu « X a obtenu Y en full art ».
  SQL : patch_fullart.sql (à lancer après la sortie de l'APK).
- **Actualités enrichies** : victoires et matchs nuls au 4 en ligne et à Console Wars (avec la mise et l'abandon),
  échanges conclus (avec la plus belle carte), ventes de la Bourse (épique ou mieux), paquets offerts, nouveaux joueurs,
  séries de connexion (7, 30, 100, 365 jours), paquets ouverts (100e, 250e, 500e…), séries à 50 %.
  Filtres (Tout, Duels, Cartes, Échanges, Joueurs), intertitres Aujourd'hui / Hier, deux avatars pour les duels.
  SQL : patch_actu_plus.sql.
- **Son** : un seul bouton 🔊 (écran titre, profil, 4 en ligne) coupe ou remet la musique et les bruitages ensemble,
  et le réglage est gardé au redémarrage de l'appli (avant, les bruitages se rallumaient).

## v1.0.9
- **Étages de la Pixel Tower revus** : le rang à gauche (médailles or, argent, bronze pour le podium) au lieu du numéro
  d'étage, plus d'ascenseur ni de fenêtre de droite : la plaque prend toute la largeur et le pseudo s'affiche en entier
  (il rétrécit s'il est très long). « En ligne » ou « vu 02:19 » sur le balcon, sous l'avatar. Plaque sur 3 lignes :
  pseudo · points, % de collection et sa barre · cartes et pièces. Bouton « 🎁 Offrir » (« Offert ✓ » après).
- **Événements, nouveau look** : l'événement phare en grande affiche (émoji animé, décor, compte à rebours, bouton
  « Récupérer » qui brille), frise des 14 prochains jours, une carte par événement avec son étiquette (cadeau, effet, défi),
  défis en piste avec des coffres à ouvrir, terminés réduits à une ligne.
  Chaque événement a son décor animé, réglable depuis le serveur : l'émoji (chauves-souris, flocons, ballons, pixels…)
  et son mouvement (traverse, chute, montée, pluie, feu d'artifice).
  Les 5 prochains événements sont toujours visibles en entier (titre, texte, récompense) avec leur compte à rebours
  à la seconde, mais verrouillés (« 🔒 Disponible le 24/10 à 00:00 ») jusqu'à leur début.
- **Nouveaux thèmes** : 10 thèmes plus épurés remplacent les 15 anciens (Minuit, Arcade, Game Boy, Océan, Or, Couchant,
  Forêt, Ardoise, Prune, Néon). Fond en dégradé, lueur de la couleur du thème et motif discret qui défile lentement
  (étoiles, grille, vagues, lucioles…). Les boutons, barres et titres prennent la couleur du thème.
  Le titre de l'onglet devient « Collection ».
- **Paquets en stock** : le lot de 5 ouvre le 1er paquet, puis « Déchirer le suivant (3 en stock) ». Si on quitte l'écran,
  les paquets restants vont dans « 📦 En stock » en haut de l'onglet Paquets (avec les cadeaux reçus).
- **Collection triée** : les consoles s'affichent de la plus complétée à la moins complétée.
- **Nouvelles musiques** : 8 nouveaux morceaux moins chiptune (Pixel Quest, Block World, Level Up, Game On, Retro Wave,
  Lo-fi Gaming, Study Time, Game Show), au même volume. Musique et thème sont en « Aléatoire » par défaut :
  un morceau et un thème différents à chaque lancement (on peut toujours en choisir un fixe dans les réglages).
- **Bourse, échanges en détail** : toucher un échange (ou « Voir le détail ») ouvre une page avec les cartes en grand,
  leur rareté et finition, « ✨ Nouvelle pour toi » ou « Tu en as déjà 2 », « ⚠ Ta dernière » pour celles que tu donnes,
  la valeur de chaque côté, et les boutons Accepter / Refuser. Toucher une carte ouvre sa fiche.
- **Joueurs en ligne** : bouton 🟢 en haut du Voisinage avec la liste des connectés, « Défier » (4 en ligne ou
  Console Wars, grisé sous 50 pièces) et « Étage » pour descendre jusqu'à eux.

## v1.0.8
- **Dernière connexion des joueurs** : sur la plaque de chaque étage du Voisinage (« vu à 14:32 », « vu hier », « vu le 12/10 », ou « en ligne »)
  et sur le profil (« Dernière connexion : aujourd'hui à 14:32 (il y a 3 h) »).
- **Défis reçus** (4 en ligne, Console Wars) : un défi en direct s'affiche dans une fenêtre, où que tu sois dans l'appli
  (adversaire, jeu, mise, compte à rebours de 2 min), avec Accepter (la partie s'ouvre), Refuser ou Plus tard.
  Invitations tour par tour et parties où c'est ton tour : pastille sur « Bonus / Jeux » dans le menu, et notification
  appli fermée. Vérification légère toutes les 10 s, seulement appli ouverte.
- On ne peut défier qu'un joueur qui a au moins 50 pièces (« Sans pièces » dans la liste des joueurs).

## v1.0.7
- **4 en ligne** (onglet renommé « Bonus / Jeux ») : défie un autre joueur, 50 pièces de mise chacun,
  le gagnant remporte 100 pièces + 1 pixel (match nul : mises rendues). Section **En direct** (joueurs en ligne, 1 minute par coup)
  et **Tour par tour** (24 h par coup) ; délai dépassé = abandon. Coups vérifiés par le serveur.
  Salon façon borne d'arcade : tes stats (victoires, défaites, série, gain), joueurs en ligne avec leur bilan,
  miniatures des parties tour par tour, meilleurs joueurs de la semaine, résultats avec **Revanche**,
  attente du défi avec compte à rebours. En partie : chronos autour des avatars, pion qui vise la colonne,
  dernier coup entouré, **réactions** 👍😮😂🔥👏 vues par l'adversaire, sons (coupables), règles, et écran de fin
  avec trophée, pièces qui défilent et confettis.
- **Console Wars** (Bonus / Jeux) : bataille navale à 2 avec une flotte de consoles (Neo Geo, PlayStation, Mega Drive,
  NES, Game Boy) sur une grille 8 × 8. Même salon que le 4 en ligne (En direct : 2 min pour placer, 30 s par tir ;
  Tour par tour : 24 h), 50 pièces chacun, le gagnant rafle 100 + 1 pixel. Placement en glissant les consoles,
  toucher pour les tourner (côte à côte permis), ou au hasard. Radar avec balayage et viseur, touché = on rejoue,
  explosions, flammes, gerbes d'eau, épaves des consoles coulées, réactions, sons et écran de fin.
  La flotte adverse n'est jamais envoyée au téléphone avant d'être coulée.
- **Écran titre revu** : trois cartes en éventail (halos épique et rare qui pulsent, carte dorée qui flotte),
  logo avec reflet, ciel étoilé et sol néon. Le panneau du joueur affiche aussi les pixels et les nouvelles
  (paquet gratuit prêt ou dans combien de temps, 4 en ligne à toi de jouer, cadeaux reçus).
- La **musique démarre dès l'écran titre** (sur le web, à la première touche), avec un bouton son en haut à droite.
- **Bourse** : les 4 onglets deviennent des carrés de couleur avec leur icône (Acheter vert, Vendre orange,
  Échanges bleu, Historique violet).
- **Version web** : les bruitages marchent enfin (quiz, roue, 4 en ligne…), les mêmes que sur Android.
- **Événements** (menu) : fêtes, défis et annonces mis en ligne directement depuis le serveur, sans mise à jour
  de l'appli, avec une pastille sur le menu quand un nouvel événement arrive. Trois sortes :
  - **annonces** avec cadeau à récupérer (pièces, pixels) et bouton « Y aller » vers un onglet ;
  - **événements à effet** : pixels doublés à l'ouverture des boosters, paquet gratuit plus fréquent… ;
  - **défis** : objectif suivi par le serveur (boosters ouverts, parties de 4 en ligne gagnées, Gamedle trouvés)
    avec des paliers de récompenses et une barre de progression.
  Les événements à venir restent mystérieux : ni nom ni contenu, seulement le compte à rebours.
- **Notifications appli fermée** plus fiables : au premier lancement, si l'économie de batterie d'Android endort l'appli,
  un écran explique les 2 réglages à faire (batterie « Aucune restriction », démarrage automatique sur Xiaomi, Oppo,
  Realme, Huawei, Samsung…) avec un bouton qui ouvre directement chaque réglage. Dans les Réglages, la ligne
  « Notifications appli fermée » indique la dernière vérification faite en arrière-plan.
- Gamedle : en tapant un nom de jeu, le champ remonte en haut de l'écran et la liste des propositions n'est plus cachée par le clavier.
- Voisinage : plaque des joueurs plus large (toutes les infos visibles) ; la fenêtre de gauche laisse la place au balcon.
- Voisinage : titre lisible, raccourcis « Mon étage », « Mon thème » et « Profil » sous le titre.

## v1.0.6
- **Pixels** : chaque booster ouvert rapporte 1 pixel, quel que soit le paquet (tout le monde part de zéro).
  Les pixels s'échangent contre des **boosters spéciaux** :
  - **Booster Étoile** (15 pixels) : 5 cartes dont une épique ou mieux ;
  - **Booster Console+** (25 pixels) : la console de ton choix, une rare ou mieux et une brillante garanties ;
  - **Booster Rétro d'or** (40 pixels) : une légendaire… ou une carte dorée garantie.
  Ils passent aussi par le choix parmi 6 boosters, et chacun des 6 respecte la garantie.
- Boutique : une ligne « Boosters Pixels » avec sa jauge ouvre le sous-menu des boosters spéciaux
  (il se ferme en glissant vers le bas).
- Compteur de pixels à côté des pièces, en haut de chaque onglet et dans le menu.
- Récap d'ouverture : « +1 pixel » et ton total.
- **Voisinage en immeuble** : la « Pixel Tower », un immeuble en pierre où chaque joueur a son étage selon le classement
  (le n°1 au penthouse). Fenêtres allumées et mention « en ligne » pour les joueurs connectés, balcons fleuris, ascenseur à grille,
  plaque avec score, % de collection, cartes et pièces. Le hall donne accès aux cadeaux et à la recherche.
- **Thème de mon étage** (à la place de la maison) : 16 thèmes (pierre, brique, bois, lierre, néon, art déco, verre,
  château, japonais, arcade, spatial, sous-marin, plage, neige, Halloween, or), débloqués au nombre de cartes.
- Fiche d'une carte : les boutons de fusion (brillante, dorée) restent visibles, grisés avec le compte (ex. 3/5).
- Collection : toucher une rareté du tableau de bord affiche tes cartes de cette rareté.
- Correction : les titres des onglets ne sont plus coupés (« Ma collect… »), ils se réduisent pour tenir.

## v1.0.5
- **Nouveau dos des cartes** : une salle d'arcade aux couleurs de Pixel Trade, et l'icône de l'appli assortie.
- **10 nouveaux thèmes animés** (Réglages > Thème) : Synthwave, Galaxie, Pixel ciel, Salle d'arcade, Terminal,
  Océan, Donjon, Blocs, Aurore et Circuit — des fonds bien visibles, avec un aperçu animé dans le choix du thème,
  et un choix « Aléatoire » qui change de thème à chaque lancement.
- **Fiche d'une carte** : flèches ‹ › (ou glisser l'écran, ou flèches du clavier) pour passer à la carte
  possédée précédente / suivante, dans l'ordre de l'album ou de la liste d'où on vient (filtres et tri compris).
- **Ouverture des paquets** : le paquet s'ouvre aussi de dos. Ouvert de dos, les cartes sortent de dos
  (on les retourne une à une) ; ouvert de face, elles sortent déjà de face.
- **Choix du booster** : à chaque paquet, 6 boosters de couleurs différentes tournent en cercle et tu en choisis un.
  Chaque booster a son propre contenu ; après l'ouverture, on te montre la plus belle carte que tu as ratée
  et dans quel booster elle était. Si l'appli se ferme avant le choix, il t'attend au retour.
  Les paquets cadeaux, eux, arrivent dans un booster de couleur au hasard.
- **Paquet gratuit toutes les 6 heures** (au lieu d'un par jour), avec un compte à rebours dans la boutique.
- Titres longs : le nom de la carte se réduit ou passe sur deux lignes au lieu d'être coupé.
- Bourse : le nom du vendeur (le moins cher s'il y en a plusieurs) dans la liste des cartes à acheter.
- Bonus : la roue de la fortune passe dans une case, comme Gamedle et le quiz (elle s'ouvre en plein écran).
- Version web plus rapide à lancer : le catalogue se télécharge pendant le chargement et reste en cache.
- Correction : « Cadeau suivant » ouvre bien le cadeau suivant (on retombait sur la liste vide des cadeaux).

## v1.0.4
- **Gamedle** (onglet Bonus) : le jeu du jour, le même pour tout le monde. 6 essais : la jaquette pixelisée
  se précise à chaque essai, et chaque proposition indique si la console, l'année (⬆️ ⬇️) et le genre
  correspondent. Console donnée d'entrée, puis un indice de plus à chaque erreur (année, genre,
  développeur, initiales du titre) et, après 2 erreurs, un joker « 4 propositions ».
  Jusqu'à 100 pièces, résultat à partager en émojis.
- **Actualités** (menu) : les exploits des joueurs — légendaire ou dorée obtenue, série complétée, Gamedle trouvé.
- **Roue en or** : tous les 7 jours de connexion d'affilée, gains en pièces doublés, cartes meilleures
  et case **JACKPOT** (1000 pièces + une légendaire).
- La roue fait la fête : confettis selon le lot, la roue tremble pour les gros gains, vrai bouton « SUPER ! ».
- Correctif : les cases « CARTE » et « RARE » de la roue renvoyaient une erreur.
- **Mode tablette** (et PC en version web) : menu toujours visible à gauche, tableau de bord sur une ligne,
  plus de colonnes, fiche de la carte et offres de la Bourse affichées à côté de la liste.
  Sur téléphone, rien ne change (toujours en portrait). Réglages › **Affichage** pour forcer un mode
  (le mode tablette s'essaie aussi sur téléphone, en paysage).
- **Version web** : https://foclabroc.github.io/retro_collec_app/ (musique en mp3 sur iPhone / Safari).
- APK compilé par GitHub Actions (onglet Actions › APK Android), signé avec la même clé.

## v1.0.3
- 🎁 **Cadeau : 800 pièces offertes** à tous les joueurs (une seule fois, au premier lancement de la v1.0.3).
- Écran **Nouveautés** au lancement, avec « Ne plus afficher ».
- **4 nouvelles consoles** : PSP, Game Gear, GameCube et PS2 (50 cartes).
- Nouvelle rubrique **Bourse** (remplace Marché et Échanges) : Acheter · Vendre · Échanges · Historique.
  - Marché **groupé par carte** : prix le plus bas et nombre de lots, offres triées du moins cher au plus cher ;
    tri récents / moins chers / plus rares.
  - **Historique** : ventes, achats et échanges terminés, avec le bilan des pièces.
- Encadré **Bourse sur chaque carte** : « 3 en vente dès 40 → Acheter », Vendre, et **Échanger** (liste des joueurs
  qui l'ont en double, échange pré-rempli en une touche).
- **Voisinage** en parcelles : une **maison par joueur**, **12 maisons** à choisir (chalet, cottage, gîte d'hiver,
  ryokan, villa, dôme, manoir, château…), certaines débloquées par la collection (100 à 700 cartes).
- **Paquets cadeaux** : jusqu'à **3 paquets à offrir par jour** (un par joueur). En haut de l'onglet Paquets,
  « Cadeaux reçus » ouvre la **liste des donateurs** (pseudo, date) avec un bouton Ouvrir pour chaque paquet.
- **Lot de 5 paquets mixtes** (500 pièces) : **gratuit chaque samedi** ; les paquets du lot s'ouvrent un par un.
- **Fusion** : 5 exemplaires normaux d'une carte → 1 brillante, 3 brillantes → 1 dorée (depuis la fiche de la carte).
- **Notifications Android**, même appli fermée (environ toutes les 15 min) : paquet cadeau reçu, carte vendue,
  proposition d'échange, mention dans les messages, paquet gratuit du jour, lot gratuit du samedi.
  Désactivables dans les réglages.
- **Ma collection** repensée : tableau de bord (progression, raretés, raccourcis, dernières cartes) et consoles
  en **posters rétro**.
- **Filtres et tri** dans les albums (bouton ⚙) : possédées, manquantes, doublons, brillantes, dorées, rareté, genre ;
  tri par numéro, rareté, année, nom ou exemplaires. **Recherche** dans toutes ses cartes (🔍 dans Collection).
- **Thèmes d'interface** (réglages) : Rétro bleu, Game Boy, Néon, Coucher de soleil, Arcade noir.
- Menu latéral accessible depuis n'importe quel écran (glisser depuis le bord gauche).
- **Nouveaux boosters « Booster Retrogaming »** (recto et verso) : à l'ouverture, fais tourner le paquet avec ton doigt
  comme une carte, puis glisse le long du pointillé en haut pour le déchirer.
- **18 nouveaux avatars** en pixel art (chevalier, mage, ninja, robot, viking…).
- **5 nouvelles musiques** chiptune : Pixel Town, Night Arcade, Treasure Hunt, Chill Cartridge, Boss Rush.
- Correctif : retour arrière pendant l'achat d'un paquet → le paquet n'est plus perdu (résumé des cartes).

## v1.0.2
- Nouvel onglet **Bonus** : roue de la fortune (un tour gratuit par jour : pièces ou carte) et quiz rétro.
- Nouvel onglet **Voisinage** : tous les joueurs (classement, recherche), leur profil, leurs statistiques et leur album ;
  **offre un paquet** à un joueur chaque jour. Mon profil et les réglages sont accessibles en haut de l'onglet.
- **Paquet mystère** (120 pièces) : 3, 5 ou… 8 cartes !
- **Paquets cadeaux** reçus des autres joueurs, à ouvrir dans l'onglet Paquets.
- **Cartes animées** : éclat lumineux et étoiles sur les légendaires, les dorées et les épiques brillantes.
- **Statistiques** de collection : complétion par rareté, brillantes / dorées, valeur, cartes les plus précieuses.
- Vente facilitée : vendre depuis le Marché, vente groupée des doublons, prix conseillé ; 12 lots en vente.
- Notifications dans l'appli : pastilles sur les onglets, message quand une carte est vendue ou un paquet offert.
- **Messages** : chat entre joueurs (120 caractères, 1 message / 10 s), mentions **@pseudo** avec notification,
  filtre de gros mots, liens et numéros masqués, appui long pour signaler un message.
- **Menu latéral** à gauche (bouton ☰ ou glisser depuis le bord) : toutes les rubriques avec leurs pastilles, profil en haut.
- Cartes brillantes et boosters plus éclatants (reflet holo sans voile terne).
- Choix de la musique dans les réglages (Good Morning, Shop, Mountain) ; gyroscope désactivé par défaut.

## v1.0.1
- Nouveau : **Quiz rétro** (onglet Paquets) — devine le jeu à partir de sa capture d'écran, 10 questions,
  12 secondes par question, combos. 5 pièces par bonne réponse, jusqu'à 100 pièces par jour.

## v1.0.0
- 10 séries de 100 cartes (Master System, NES, Super Nintendo, Nintendo 64, PlayStation,
  Game Boy Advance, Mega Drive, Game Boy Color, Switch, Neo Geo), 5 raretés, finitions brillante et dorée.
- Paquets : gratuit chaque jour, mixte, console, premium ; épique garantie au 30e paquet.
- Ouverture animée : déchirer le paquet, suspense selon la rareté, effets épique / légendaire, reflet holo au gyroscope.
- Album par console, fiche de chaque jeu (capture, année, développeur, éditeur, genre, description).
- Recyclage des doublons, fabrication d'une carte précise, paliers de série récompensés.
- Marché entre joueurs, échanges (5 cartes contre 5), profils publics avec vitrine et collection, classement.
- Missions du jour et bonus de connexion.
- Écran de bienvenue (pseudo, avatar), compte protégé par mot de passe, code de sauvegarde.
- Confirmation avant l'achat d'un paquet, choix de la console en grille.
- Français / English (automatique ou au choix), fiches des jeux traduites.
- Catalogue des cartes vérifié à chaque lancement (nouvelles cartes, textes).
