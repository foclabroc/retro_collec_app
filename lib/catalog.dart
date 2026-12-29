import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show SynchronousFuture, TargetPlatform, consolidateHttpClientResponseBytes, defaultTargetPlatform, kIsWeb;
import 'package:flutter/painting.dart';

import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game.dart';
import 'da_list.dart';
import 'db_list.dart';
import 'op_list.dart';
import 'wc_list.dart';
import 'pk_list.dart';
import 'web_img_stub.dart' if (dart.library.js_interop) 'web_img_web.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Catalogue des cartes : catalog.json + images, hébergés sur GitHub Pages
// (dépôt foclabroc/retro_collec_assets, généré par retro_collec_export.py).
// Les images sont téléchargées UNE fois par console (packs/<console>.zip) et
// gardées dans le stockage interne de l'appli ; seuls les packs modifiés
// (empreinte « hash » différente) sont retéléchargés.
// Version web : rien n'est téléchargé d'avance, chaque image est lue en ligne
// (cache du navigateur) directement sur GitHub Pages.
// ═══════════════════════════════════════════════════════════════════════════

const kAssetsBase = 'https://foclabroc.github.io/retro_collec_assets/';

/// Série « Pokémon » : images hébergées sur le serveur de l'utilisateur (001.jpg … 285.jpg, voir selfhost/pk_prepare.ps1)
const kPkBase = 'https://foclabroc.duckdns.org/pk/';

/// Série « Dessins animés » : images hébergées sur le serveur de l'utilisateur (2/01.jpg … 2/80.jpg)
const kDaBase = 'https://foclabroc.duckdns.org/da/';

/// Série « Dragon Ball » : images hébergées sur le serveur de l'utilisateur (001.jpg … 200.jpg)
const kDbBase = 'https://foclabroc.duckdns.org/db/';

/// Série « Coupe du monde » : images hébergées sur le serveur de l'utilisateur (NNN.jpg = numéro Panini)
const kWcBase = 'https://foclabroc.duckdns.org/wc/';

/// Série « One Piece » : sous-dossier de pk (D:\pixeltrade\pk\op) : rien à ajouter dans Caddy ni dans la sauvegarde de nuit
const kOpBase = 'https://foclabroc.duckdns.org/pk/op/';

/// Séries à part (cartes en plein cadre, images sur le serveur maison, onglet dédié) : Pokémon, Dessins animés, Dragon Ball, Coupe du monde
const kSeriesBase = {'pk': kPkBase, 'da': kDaBase, 'db': kDbBase, 'wc': kWcBase, 'op': kOpBase};
bool isSeriesSys(String? sys) => sys == 'pk' || sys == 'da' || sys == 'db' || sys == 'wc' || sys == 'op';

/// Groupe d'une carte One Piece (code dans `dev`)
String opGroupName(String code) {
  final g = kOpGroups[code];
  return g == null ? code : t(g.$1, g.$2);
}

/// Nom du pays d'une carte Coupe du monde (code dans `dev`), avec ou sans drapeau
String wcCountryName(String code, {bool flag = true}) {
  final c = kWcCountries[code];
  if (c == null) return code;
  return flag ? '${c.$3} ${t(c.$1, c.$2)}' : t(c.$1, c.$2);
}

// (hors de RcCard : dans la classe, « num » désigne le champ et non le type)
int _int(dynamic v) => (v as num).toInt();

class RcCard {
  final String id, sys, title, dev, pub, genre, img, desc, genreEn, descEn;
  final String? shot;
  final String? saga; // carte de saga : id de kSagas ('mario', 'sonic', 'zelda', 'pokemon', 're', 'castlevania', 'kirby', 'sf', 'crash', 'dk', 'mk', 'ff', 'megaman', 'tetris', 'rayman', 'pacman', 'metroid', 'disney', 'starwars'), sinon null
  final String? baseSys; // carte de saga : console de la carte d'origine (images)
  final String? base; // carte de saga : id de la carte d'origine
  final int num, rarity;
  final int? year;
  const RcCard({
    required this.id,
    required this.sys,
    required this.num,
    required this.title,
    required this.year,
    required this.dev,
    required this.pub,
    required this.genre,
    required this.rarity,
    required this.img,
    required this.shot,
    required this.desc,
    this.genreEn = '',
    this.descEn = '',
    this.saga,
    this.baseSys,
    this.base,
  });

  bool get isSaga => saga != null;
  /// Fusion possible : ni carte de saga, ni série à part (Pokémon, Dessins animés, Dragon Ball)
  bool get canFuse => saga == null && !isSeriesSys(sys);

  /// Version saga d'une carte : même jeu et même jaquette, rangée dans l'album de la saga
  RcCard sagaCopy(String sagaId, int n) => RcCard(
        id: 'sg_${sagaId}_${n.toString().padLeft(2, '0')}',
        sys: 'sg_$sagaId',
        num: n,
        title: title,
        year: year,
        dev: dev,
        pub: pub,
        genre: genre,
        rarity: 3,
        img: img,
        shot: shot,
        desc: desc,
        genreEn: genreEn,
        descEn: descEn,
        saga: sagaId,
        baseSys: sys,
        base: id,
      );

  /// Genre et description dans la langue du téléphone (français par défaut).
  String get genreL => !rcFrench && genreEn.isNotEmpty ? genreEn : genre;
  String get descL => !rcFrench && descEn.isNotEmpty ? descEn : desc;

  factory RcCard.fromJson(Map<String, dynamic> j) => RcCard(
        id: j['id'] as String,
        sys: j['s'] as String,
        num: _int(j['n']),
        title: j['t'] as String? ?? '',
        year: j['y'] == null ? null : _int(j['y']),
        dev: j['dv'] as String? ?? '',
        pub: j['p'] as String? ?? '',
        genre: j['g'] as String? ?? '',
        rarity: j['r'] == null ? 0 : _int(j['r']),
        img: j['img'] as String,
        shot: j['shot'] as String?,
        desc: j['d'] as String? ?? '',
        genreEn: j['ge'] as String? ?? '',
        descEn: j['de'] as String? ?? '',
      );
}

class RcSystem {
  final String id, name, pack, hash, shotsPack, shotsHash;
  final int count, size, shotsSize;
  const RcSystem(this.id, this.name, this.count, this.pack, this.hash, this.size, this.shotsPack, this.shotsHash,
      this.shotsSize);

  factory RcSystem.fromJson(Map<String, dynamic> j) => RcSystem(
        j['id'] as String,
        j['name'] as String,
        (j['count'] as num).toInt(),
        j['pack'] as String,
        j['hash'] as String,
        (j['size'] as num? ?? 0).toInt(),
        j['shots_pack'] as String? ?? '',
        j['shots_hash'] as String? ?? '',
        (j['shots_size'] as num? ?? 0).toInt(),
      );

  /// Nom court pour le haut des cartes.
  String get short => switch (id) {
        'mastersystem' => 'Master System',
        'megadrive' => 'Mega Drive',
        'snes' => 'Super Nintendo',
        'n64' => 'Nintendo 64',
        'psx' => 'PlayStation',
        'gba' => 'GB Advance',
        'gbc' => 'GB Color',
        'ps2' => 'PlayStation 2',
        'gamecube' => 'GameCube',
        'gamegear' => 'Game Gear',
        '3ds' => '3DS',
        'amigacd32' => 'Amiga CD32',
        'amiga1200' => 'Amiga 1200',
        'gb' => 'Game Boy',
        'atari2600' => 'Atari 2600',
        'colecovision' => 'ColecoVision',
        'wiiu' => 'Wii U',
        _ => name,
      };
}

/// Une saga : 10 cartes choisies sur plusieurs consoles, en version holo (SQL : patch_sagas.sql)
class RcSaga {
  final String id, name;
  final Color color, accent, dark;
  final List<String> bases; // les 10 cartes d'origine, dans l'ordre de l'album
  final List<String> best; // les 3 cartes de l'affiche (gauche, droite, centre)
  const RcSaga(this.id, this.name, this.color, this.accent, this.dark, this.bases, this.best);
  String get sys => 'sg_$id';
  String get logo => 'assets/sagas/$id.webp';
}

const kSagas = [
  RcSaga('mario', 'Mario', Color(0xFFD8312B), Color(0xFFFFD23B), Color(0xFF4A0A0C),
      ['nes_081', 'nes_085', 'snes_074', 'snes_073', 'n64_078', 'n64_043', 'gamecube_089', 'gba_052', 'switch_085', 'switch_087'],
      ['nes_085', 'snes_074', 'n64_078']),
  RcSaga('sonic', 'Sonic', Color(0xFF1F5FD1), Color(0xFFFFD84A), Color(0xFF06164A),
      ['megadrive_078', 'mastersystem_078', 'megadrive_079', 'megadrive_075', 'gamegear_074', 'gamegear_073', 'gba_083', 'gba_084', 'switch_073', 'switch_074'],
      ['megadrive_079', 'megadrive_075', 'megadrive_078']),
  RcSaga('zelda', 'Zelda', Color(0xFF2F8F4E), Color(0xFFF3D77A), Color(0xFF0B2612),
      ['nes_093', 'nes_100', 'snes_092', 'n64_083', 'n64_082', 'gbc_088', 'gamecube_095', 'gba_096', 'switch_094', 'switch_097'],
      ['snes_092', 'switch_094', 'n64_083']),
  RcSaga('pokemon', 'Pokémon', Color(0xFFE0A100), Color(0xFF3DD9FF), Color(0xFF3A2400),
      ['gbc_062', 'gbc_061', 'n64_058', 'n64_057', 'gba_073', 'gba_071', 'gba_072', 'gamecube_063', 'switch_065', 'switch_056'],
      ['gbc_061', 'gba_071', 'gbc_062']),
  RcSaga('re', 'Resident Evil', Color(0xFF9E1B1B), Color(0xFF7BE07F), Color(0xFF1C0505),
      ['psx_064', 'psx_065', 'psx_066', 'n64_065', 'gbc_071', 'gamecube_073', 'gamecube_067', 'gamecube_071', 'ps2_038', 'switch_067'],
      ['psx_065', 'gamecube_071', 'psx_064']),
  RcSaga('castlevania', 'Castlevania', Color(0xFF5B2A86), Color(0xFFE8C26A), Color(0xFF14061F),
      ['nes_013', 'nes_014', 'nes_015', 'snes_069', 'megadrive_009', 'psx_020', 'n64_011', 'gba_014', 'gba_013', 'ps2_008'],
      ['nes_013', 'gba_013', 'psx_020']),
  RcSaga('kirby', 'Kirby', Color(0xFFE8679C), Color(0xFFFFE066), Color(0xFF4A0F2A),
      ['gb_042', 'nes_045', 'snes_028', 'snes_029', 'n64_040', 'gba_049', 'gba_048', '3ds_008', 'switch_023', 'switch_022'],
      ['nes_045', 'switch_022', 'gb_042']),
  RcSaga('sf', 'Street Fighter', Color(0xFFD9441C), Color(0xFFFFC23D), Color(0xFF2A0A04),
      ['snes_061', 'megadrive_083', 'snes_083', 'amigacd32_037', 'gb_084', 'psx_075', 'dreamcast_038', 'gbc_079', 'gba_092', 'psp_085'],
      ['megadrive_083', 'psx_075', 'snes_061']),
  RcSaga('crash', 'Crash Bandicoot', Color(0xFFE8701E), Color(0xFF3DD9FF), Color(0xFF2A1203),
      ['psx_024', 'psx_025', 'psx_026', 'psx_028', 'gba_016', 'gba_015', 'ps2_009', 'gamecube_014', 'xbox_010', 'psp_008'],
      ['psx_024', 'psx_025', 'psx_028']),
  RcSaga('dk', 'Donkey Kong', Color(0xFF8B4A1C), Color(0xFFFFD23B), Color(0xFF241005),
      ['colecovision_010', 'atari7800_015', 'nes_020', 'snes_010', 'snes_011', 'gb_026', 'n64_021', 'gba_057', 'wii_016', 'wiiu_007'],
      ['snes_010', 'wiiu_007', 'n64_021']),
  RcSaga('mk', 'Mortal Kombat', Color(0xFFC9A227), Color(0xFFFF4D4D), Color(0xFF1A1405),
      ['mastersystem_052', 'megadrive_052', 'snes_040', 'gb_059', 'gamegear_058', 'snes_097', 'n64_049', 'dreamcast_024', 'psp_055', 'wii_053'],
      ['snes_040', 'megadrive_052', 'n64_049']),
  RcSaga('ff', 'Final Fantasy', Color(0xFF2B5DAA), Color(0xFFE8E8F8), Color(0xFF07142E),
      ['psx_038', 'psx_039', 'psx_037', 'gba_034', 'gba_032', 'ps2_015', 'gamecube_029', 'psp_010', 'psp_015', 'wii_020'],
      ['psx_038', 'psp_010', 'psx_037']),
  RcSaga('megaman', 'Mega Man', Color(0xFF1E6FD9), Color(0xFF6FE3FF), Color(0xFF071A3D),
      ['nes_053', 'nes_054', 'nes_055', 'gb_051', 'snes_035', 'megadrive_047', 'saturn_022', 'gba_062', 'psp_047', 'wii_050'],
      ['nes_054', 'gba_062', 'snes_035']),
  RcSaga('tetris', 'Tetris', Color(0xFF7A3FC9), Color(0xFF41E0A0), Color(0xFF1A0B33),
      ['gb_091', 'nes_090', 'gb_092', 'snes_090', 'n64_084', 'gbc_083', 'gba_094', 'wii_085', '3ds_060', 'switch_093'],
      ['nes_090', 'switch_093', 'gb_091']),
  RcSaga('rayman', 'Rayman', Color(0xFFE8821E), Color(0xFFB06AE8), Color(0xFF2A1405),
      ['psx_063', 'n64_063', 'gbc_068', 'gba_081', 'gba_080', 'xbox_033', 'wii_069', 'wii_068', 'wiiu_026', '3ds_035'],
      ['wii_068', 'wiiu_026', 'psx_063']),
  RcSaga('pacman', 'Pac-Man', Color(0xFFE8B10F), Color(0xFF2E5BFF), Color(0xFF0A0F2E),
      ['atari7800_031', 'atari2600_061', 'nes_064', 'gb_066', 'lynx_024', 'amiga1200_121', 'gbc_058', 'gba_070', 'gamecube_126', 'switch_049'],
      ['gba_070', 'switch_049', 'atari7800_031']),
  RcSaga('metroid', 'Metroid', Color(0xFFD9601E), Color(0xFF7CFFB0), Color(0xFF2A0F05),
      ['nes_059', 'gb_056', 'snes_076', 'gba_068', 'gba_067', 'gamecube_050', 'gamecube_051', 'wii_052', '3ds_020', 'switch_036'],
      ['gamecube_050', 'switch_036', 'snes_076']),
  RcSaga('disney', 'Disney', Color(0xFF1E5FB8), Color(0xFFFFD86B), Color(0xFF07163A),
      ['mastersystem_017', 'nes_025', 'nes_124', 'megadrive_001', 'megadrive_041', 'snes_094', 'gbc_094', 'gba_047', 'psp_035', 'wii_015'],
      ['megadrive_041', 'mastersystem_017', 'megadrive_001']),
  RcSaga('starwars', 'Star Wars', Color(0xFF3A3F4A), Color(0xFFFFE81F), Color(0xFF0A0A0F),
      ['atari2600_091', 'colecovision_042', 'snes_080', 'gamegear_082', 'n64_077', 'n64_075', 'gamecube_088', 'xbox_039', 'ps2_079', 'psp_039'],
      ['gamecube_088', 'n64_075', 'snes_080']),
  RcSaga('batman', 'Batman', Color(0xFF2B2F3A), Color(0xFFFFD23B), Color(0xFF0A0A10),
      ['amstradcpc_009', 'nes_006', 'lynx_003', 'gb_012', 'snes_091', 'gamegear_104', 'gamecube_003', 'xbox360_097', 'ps3_013', 'windows_024'],
      ['nes_006', 'ps3_013', 'windows_024']),
  RcSaga('assassin', 'Assassin\'s Creed', Color(0xFF7A1F24), Color(0xFFF2F2F2), Color(0xFF160608),
      ['xbox360_006', 'xbox360_008', 'psp_003', 'xbox360_007', 'xbox360_010', 'ps3_008', 'ps3_009', 'windows_017', 'windows_016', 'windows_018'],
      ['xbox360_006', 'windows_018', 'xbox360_008']),
  RcSaga('bomberman', 'Bomberman', Color(0xFF2F7FD6), Color(0xFFFFD23B), Color(0xFF0A1F3D),
      ['gb_122', 'nes_126', 'snes_067', 'megadrive_046', 'saturn_030', 'neogeo_042', 'n64_007', 'psx_111', 'gba_009', 'gamecube_007'],
      ['n64_007', 'saturn_030', 'snes_067']),
  RcSaga('spiderman', 'Spider-Man', Color(0xFF2456B0), Color(0xFFFF4B4B), Color(0xFF07122B),
      ['mastersystem_081', 'gamegear_135', 'snes_059', 'megadrive_081', 'gbc_074', 'gamecube_084', 'psp_077', 'wii_079', 'windows_122', 'windows_123'],
      ['snes_059', 'windows_122', 'windows_123']),
  RcSaga('metalgear', 'Metal Gear', Color(0xFF4B5A3C), Color(0xFF7BE07F), Color(0xFF10160B),
      ['nes_058', 'psx_053', 'gbc_050', 'xbox_024', 'psp_048', 'ps3_097', 'psp_049', 'ps3_098', 'ps3_096', 'windows_127'],
      ['gbc_050', 'ps3_097', 'psx_053']),
  RcSaga('tekken', 'Tekken', Color(0xFF2C3E8C), Color(0xFFFF5A3C), Color(0xFF080C22),
      ['psx_080', 'psx_081', 'ps2_046', 'ps2_044', 'ps2_045', 'psp_090', 'ps3_137', '3ds_059', 'ps3_138', 'windows_176'],
      ['ps2_045', 'windows_176', 'psx_081']),
  RcSaga('gta', 'Grand Theft Auto', Color(0xFF3F7F4F), Color(0xFFFFB03B), Color(0xFF0C1E12),
      ['msdos_041', 'gbc_026', 'ps2_024', 'ps2_023', 'gba_040', 'ps2_022', 'psp_027', 'psp_028', 'xbox360_076', 'windows_090'],
      ['ps2_023', 'windows_090', 'ps2_022']),
  RcSaga('asterix', 'Astérix', Color(0xFF1F78C1), Color(0xFFFFD23B), Color(0xFF06203A),
      ['atari2600_005', 'mastersystem_007', 'nes_112', 'mastersystem_008', 'gamegear_003', 'gb_108', 'gamecube_101', 'ps2_003', 'ps2_053', 'switch_008'],
      ['mastersystem_007', 'switch_008', 'gamecube_101']),
  RcSaga('tombraider', 'Tomb Raider', Color(0xFF2E7C7A), Color(0xFFE8B36A), Color(0xFF07201F),
      ['saturn_042', 'psx_088', 'psx_089', 'gbc_090', 'gbc_091', 'gamecube_034', 'psp_093', 'windows_191', 'windows_160', 'windows_163'],
      ['psx_088', 'windows_160', 'saturn_042']),
  RcSaga('nfs', 'Need for Speed', Color(0xFFC25A12), Color(0xFFFFE066), Color(0xFF2A1003),
      ['msdos_060', 'psx_057', 'psx_056', 'gamecube_059', 'ps2_071', 'ps2_032', 'ps2_031', 'gamecube_057', 'ps3_104', 'windows_137'],
      ['ps2_071', 'windows_137', 'ps2_031']),
];

RcSaga? sagaById(String? id) {
  for (final s in kSagas) {
    if (s.id == id) return s;
  }
  return null;
}

/// Saga d'une « console » sg_<saga> (null pour une vraie console)
RcSaga? sagaOfSys(String? sys) => sys != null && sys.startsWith('sg_') ? sagaById(sys.substring(3)) : null;

class Catalog {
  Catalog._();

  static String version = '';
  static List<RcSystem> systems = [];
  static Map<String, RcCard> cards = {};

  /// Total à collectionner : toutes les cartes + une full art possible par épique / légendaire des consoles
  /// (le full art compte comme une carte à part, onglet Full art). Même règle que `rc__rescore` (champ `cards`).
  static int get total => cards.length + cards.values.where((c) => !c.isSaga && !isSeriesSys(c.sys) && c.rarity >= 3).length;
  static Map<String, List<RcCard>> bySys = {};
  static late String dir; // dossier local des images

  static List<RcSystem> sagaSystems = []; // albums des sagas (pas dans « systems » : ce ne sont pas des consoles)
  /// Série Pokémon (barre de progression des profils)
  static RcSystem get pkSet => RcSystem('pk', 'Pokémon', (bySys['pk'] ?? const <RcCard>[]).length, '', '', 0, '', '', 0);
  /// Série Dessins animés (barre de progression des profils)
  static RcSystem get daSet => RcSystem('da', t('Dessins animés', 'Cartoons'), (bySys['da'] ?? const <RcCard>[]).length, '', '', 0, '', '', 0);
  /// Série Dragon Ball (barre de progression des profils)
  static RcSystem get dbSet => RcSystem('db', 'Dragon Ball', (bySys['db'] ?? const <RcCard>[]).length, '', '', 0, '', '', 0);
  /// Série Coupe du monde (barre de progression des profils)
  static RcSystem get wcSet => RcSystem('wc', t('Coupe du monde', 'World Cup'), (bySys['wc'] ?? const <RcCard>[]).length, '', '', 0, '', '', 0);
  /// Série One Piece (barre de progression des profils)
  static RcSystem get opSet => RcSystem('op', 'One Piece', (bySys['op'] ?? const <RcCard>[]).length, '', '', 0, '', '', 0);

  static bool get loaded => cards.isNotEmpty;
  static RcSystem? system(String id) {
    for (final s in systems) {
      if (s.id == id) return s;
    }
    for (final s in sagaSystems) {
      if (s.id == id) return s;
    }
    if (id == 'pk') return pkSet;
    if (id == 'da') return daSet;
    if (id == 'db') return dbSet;
    if (id == 'wc') return wcSet;
    if (id == 'op') return opSet;
    return null;
  }

  /// Cartes des consoles seulement (sans les cartes de saga)
  static Iterable<RcCard> get baseCards => cards.values.where((c) => !c.isSaga);

  /// Version web : adresse en ligne, avec l'empreinte du pack pour suivre les mises à jour
  static String _url(String path, String sys) => '$kAssetsBase$path?h=${system(sys)?.hash ?? version}';

  /// Web : retire du cache du navigateur les images des anciennes versions des packs
  static Future<void> _pruneWeb() => webPruneImages((u) {
        final uri = Uri.tryParse(u);
        if (uri == null) return false;
        final seg = uri.pathSegments;
        final i = seg.indexOf('retro_collec_assets');
        if (i < 0 || seg.length < i + 3) return false;
        final sys = seg[i + 1] == 'shots' ? (seg.length > i + 2 ? seg[i + 2] : '') : seg[i + 1];
        return uri.queryParameters['h'] == (system(sys)?.hash ?? version);
      });

  /// Jaquette de la carte (fichier local sur Android, image en ligne sur le web)
  static ImageProvider image(RcCard c) => isSeriesSys(c.sys)
      ? (kIsWeb ? CachedWebImage('${kSeriesBase[c.sys]}${c.img}') : _seriesImage(c.sys, c.img))
      : kIsWeb ? CachedWebImage(_url(c.img, c.baseSys ?? c.sys)) : FileImage(File('$dir/${c.img}')) as ImageProvider;

  /// Android : image d'une série (Pokémon, Dessins animés) gardée sur le disque (téléchargée une seule fois),
  /// sinon en ligne le temps de la copie
  static ImageProvider _seriesImage(String sys, String img) {
    final f = File('$dir/$sys/$img');
    if (f.existsSync()) return FileImage(f);
    return _SeriesNetImage(sys, img);
  }

  /// Un seul téléchargement par image à la fois (affichage + préchargement partagent le même)
  static final Map<String, Future<Uint8List?>> _dl = {};

  /// Image d'une série : fichier local, sinon téléchargée (3 essais, 20 s chacun) puis gardée sur le disque
  static Future<Uint8List?> seriesBytes(String sys, String img) {
    final f = File('$dir/$sys/$img');
    if (f.existsSync()) return f.readAsBytes();
    final k = '$sys/$img';
    return _dl[k] ??= () async {
      try {
        final base = kSeriesBase[sys];
        if (base == null) return null;
        for (var i = 0; i < 3; i++) {
          try {
            final r = await http.get(Uri.parse('$base$img')).timeout(const Duration(seconds: 20));
            if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) {
              try {
                await f.parent.create(recursive: true);
                await f.writeAsBytes(r.bodyBytes, flush: true);
              } catch (_) {}
              return r.bodyBytes;
            }
          } catch (_) {}
          await Future.delayed(Duration(seconds: 1 + i * 2));
        }
        return null;
      } finally {
        _dl.remove(k);
      }
    }();
  }

  /// Prépare les images de ces cartes avant de les montrer (ouverture d'un paquet) : sans ça, les images
  /// des séries (serveur maison) n'arrivent qu'au retournement de la carte, qui reste noire un instant.
  /// Android : téléchargées sur le disque ; web : récupérées et décodées en cache.
  static void warmImages(Iterable<RcCard> cs) {
    if (!kIsWeb) {
      seriesFetchIds([for (final c in cs) if (isSeriesSys(c.sys)) c.id]);
      return;
    }
    for (final c in cs) {
      final s = image(c).resolve(ImageConfiguration.empty);
      late final ImageStreamListener l;
      l = ImageStreamListener((_, __) => s.removeListener(l), onError: (_, __) => s.removeListener(l));
      s.addListener(l);
    }
  }

  /// Télécharge à l'avance les images Pokémon (Android ; le web a son cache)
  static Future<void> pkFetch(Iterable<String> imgs) => seriesFetch('pk', imgs);

  /// Télécharge à l'avance les images des séries de ces cartes (pk_…, da_…), d'après leurs id
  static void seriesFetchIds(Iterable<String> ids) {
    for (final sys in kSeriesBase.keys) {
      seriesFetch(sys, [for (final id in ids) if (id.startsWith('${sys}_')) cards[id]?.img ?? '']..removeWhere((e) => e.isEmpty));
    }
  }

  /// Télécharge à l'avance les images d'une série (Android ; le web a son cache)
  static Future<void> seriesFetch(String sys, Iterable<String> imgs) async {
    if (kIsWeb || kSeriesBase[sys] == null) return;
    // 4 à la fois : les cartes d'un paquet arrivent ensemble sans saturer une connexion lente
    final todo = [for (final img in imgs) if (!File('$dir/$sys/$img').existsSync()) img];
    for (var i = 0; i < todo.length; i += 4) {
      await Future.wait([for (final img in todo.skip(i).take(4)) seriesBytes(sys, img)]);
    }
  }

  /// Capture d'écran du jeu, ou null si absente (pas encore téléchargée sur Android)
  static ImageProvider? shot(RcCard c) {
    final s = c.shot;
    if (s == null) return null;
    if (kIsWeb) return CachedWebImage(_url(s, c.baseSys ?? c.sys));
    final f = File('$dir/$s');
    return f.existsSync() ? FileImage(f) : null;
  }

  static bool hasShot(RcCard c) => kIsWeb ? c.shot != null : shot(c) != null;

  static Future<void> _init() async {
    if (kIsWeb) return;
    final base = await getApplicationSupportDirectory();
    dir = '${base.path}/rc';
    await Directory(dir).create(recursive: true);
  }

  static void _parse(String txt) {
    final j = jsonDecode(txt) as Map<String, dynamic>;
    version = j['version']?.toString() ?? '';
    systems = [for (final s in j['systems'] as List) RcSystem.fromJson(Map<String, dynamic>.from(s as Map))];
    final list = [for (final c in j['cards'] as List) RcCard.fromJson(Map<String, dynamic>.from(c as Map))];
    cards = {for (final c in list) c.id: c};
    bySys = {};
    for (final c in list) {
      (bySys[c.sys] ??= []).add(c);
    }
    // cartes de saga : copies des cartes d'origine, rangées dans « sg_<saga> »
    sagaSystems = [];
    for (final sg in kSagas) {
      final l = <RcCard>[];
      for (var i = 0; i < sg.bases.length; i++) {
        final b = cards[sg.bases[i]];
        if (b != null) l.add(b.sagaCopy(sg.id, i + 1));
      }
      if (l.isEmpty) continue;
      for (final c in l) {
        cards[c.id] = c;
      }
      bySys[sg.sys] = l;
      sagaSystems.add(RcSystem(sg.sys, 'Saga ${sg.name}', l.length, '', '', 0, '', '', 0));
    }
    for (final l in bySys.values) {
      l.sort((a, b) => a.num.compareTo(b.num));
    }
    // série Pokémon : cartes construites ici (serveur : saga = 'pk'), rangées dans « pk »
    final pk = <RcCard>[
      for (var i = 0; i < kPkList.length; i++)
        RcCard(
          id: 'pk_${(i + 1).toString().padLeft(3, '0')}',
          sys: 'pk',
          num: i + 1,
          title: kPkList[i][1],
          year: null,
          dev: kPkList[i][2],
          pub: '',
          genre: '',
          rarity: (kPkList[i].length > 3 ? kPkList[i][3] == 'B' : i + 1 >= 152) ? 4 : 3, // 4 = brillante
          img: '${(i + 1).toString().padLeft(3, '0')}.jpg',
          shot: null,
          desc: '',
        ),
    ];
    for (final c in pk) {
      cards[c.id] = c;
    }
    bySys['pk'] = pk;
    // série Dessins animés : même principe (serveur : saga = 'da'), rangées dans « da »
    final da = <RcCard>[
      for (var i = 0; i < kDaList.length; i++)
        RcCard(
          id: 'da_${(i + 1).toString().padLeft(3, '0')}',
          sys: 'da',
          num: i + 1,
          title: kDaList[i].$1,
          year: kDaList[i].$2,
          dev: '',
          pub: '',
          genre: '',
          rarity: kDaRare.contains(i + 1) ? 4 : 3,
          // sous-dossier « 2/ » : images refaites sans rognage (nouveau chemin = cache Android / navigateur renouvelé)
          img: '2/${(i + 1).toString().padLeft(2, '0')}.jpg',
          shot: null,
          desc: kDaList[i].$3,
        ),
    ];
    for (final c in da) {
      cards[c.id] = c;
    }
    bySys['da'] = da;
    // série Dragon Ball : même principe (serveur : saga = 'db'), rangées dans « db »
    // (dev = numéro de la carte, pub = Part 1 à 10 ; rareté du jeu : 2 commune, 3 rare, 4 holo toujours brillante)
    final db = <RcCard>[
      for (var i = 0; i < kDbList.length; i++)
        RcCard(
          id: 'db_${kDbList[i].$1.toString().padLeft(3, '0')}',
          sys: 'db',
          num: i + 1, // place dans la liste (regroupée par personnage)
          title: kDbList[i].$2,
          year: null,
          dev: kDbList[i].$3,
          pub: kDbList[i].$4,
          genre: '',
          rarity: kDbList[i].$5,
          img: '${kDbList[i].$1.toString().padLeft(3, '0')}.jpg',
          shot: null,
          desc: '',
        ),
    ];
    for (final c in db) {
      cards[c.id] = c;
    }
    bySys['db'] = db;
    // série Coupe du monde : même principe (serveur : saga = 'wc'), rangées dans « wc »
    // (dev = code du pays (kWcCountries), pub = catégorie Panini ; rareté : 2 commune, 3 rare, 4 légendaire toujours brillante)
    final wc = <RcCard>[
      for (var i = 0; i < kWcList.length; i++)
        RcCard(
          id: 'wc_${kWcList[i].$1.toString().padLeft(3, '0')}',
          sys: 'wc',
          num: i + 1, // place dans la liste (regroupée par pays)
          title: kWcList[i].$2,
          year: null,
          dev: kWcList[i].$3,
          pub: kWcList[i].$4,
          genre: '',
          rarity: kWcList[i].$5,
          img: '${kWcList[i].$1.toString().padLeft(3, '0')}.jpg',
          shot: null,
          desc: '',
        ),
    ];
    for (final c in wc) {
      cards[c.id] = c;
    }
    bySys['wc'] = wc;
    // série One Piece : même principe (serveur : saga = 'op'), rangées dans « op »
    // (dev = groupe (kOpGroups), pub = prime en berrys, vide si aucune ; rareté : 2 commune, 3 rare, 4 légendaire toujours brillante)
    final op = <RcCard>[
      for (var i = 0; i < kOpList.length; i++)
        RcCard(
          id: 'op_${(i + 1).toString().padLeft(3, '0')}',
          sys: 'op',
          num: i + 1,
          title: kOpList[i].$1,
          year: null,
          dev: kOpList[i].$2,
          pub: kOpList[i].$3 > 0 ? '${kOpList[i].$3}' : '',
          genre: '',
          rarity: kOpList[i].$4,
          img: '${(i + 1).toString().padLeft(3, '0')}.jpg',
          shot: null,
          desc: '',
        ),
    ];
    for (final c in op) {
      cards[c.id] = c;
    }
    bySys['op'] = op;
  }

  /// Charge le catalogue déjà téléchargé. Faux si rien en local (premier lancement).
  static Future<bool> loadLocal() async {
    if (kIsWeb) return false; // web : catalogue relu en ligne à chaque lancement
    await _init();
    final f = File('$dir/catalog.json');
    if (!await f.exists()) return false;
    try {
      _parse(await f.readAsString());
      // toutes les jaquettes doivent être là (sinon téléchargement incomplet)
      final prefs = await SharedPreferences.getInstance();
      for (final s in systems) {
        if (prefs.getString('rc_pack_${s.id}') != s.hash) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<int>> _get(String url, {void Function(int got, int total)? progress}) async {
    if (kIsWeb) {
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 40));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode} $url');
      return r.bodyBytes;
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close();
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode} $url');
      return await consolidateHttpClientResponseBytes(res,
          onBytesReceived: progress == null ? null : (got, total) => progress(got, total ?? -1));
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> _extract(List<int> zip) async {
    final archive = ZipDecoder().decodeBytes(zip);
    for (final f in archive) {
      if (!f.isFile) continue;
      final out = File('$dir/${f.name}');
      await out.parent.create(recursive: true);
      await out.writeAsBytes(f.content as List<int>, flush: false);
    }
  }

  /// Met le catalogue à jour : télécharge catalog.json puis les packs de jaquettes
  /// modifiés. [progress] reçoit (fraction 0..1, texte). Lève une exception hors ligne.
  static Future<void> update({void Function(double, String)? progress}) async {
    await _init();
    final prefs = await SharedPreferences.getInstance();
    // web : même adresse que le préchargement de index.html (téléchargé en parallèle du moteur Flutter,
    // puis gardé en cache par le navigateur et revalidé par GitHub Pages)
    final txt = utf8.decode(await _get(kIsWeb ? '${kAssetsBase}catalog.json' : '${kAssetsBase}catalog.json?t=${DateTime.now().millisecondsSinceEpoch}'));
    if (kIsWeb) {
      progress?.call(0.5, '');
      _parse(txt);
      progress?.call(1, '');
      Future(_pruneWeb);
      return;
    }
    final j = jsonDecode(txt) as Map<String, dynamic>;
    final remote = [for (final s in j['systems'] as List) RcSystem.fromJson(Map<String, dynamic>.from(s as Map))];
    final todo = [for (final s in remote) if (prefs.getString('rc_pack_${s.id}') != s.hash) s];
    final totalBytes = todo.fold<int>(0, (a, s) => a + (s.size > 0 ? s.size : 1));
    var doneBytes = 0;
    for (final s in todo) {
      final bytes = await _get('$kAssetsBase${s.pack}?h=${s.hash}', progress: (got, _) {
        progress?.call(totalBytes == 0 ? 1 : (doneBytes + got) / totalBytes, s.name);
      });
      await _extract(bytes);
      await prefs.setString('rc_pack_${s.id}', s.hash);
      doneBytes += s.size > 0 ? s.size : 1;
    }
    await File('$dir/catalog.json').writeAsString(txt);
    _parse(txt);
    progress?.call(1, '');
  }

  /// Captures d'écran (fiches des jeux) : téléchargées en arrière-plan, sans bloquer le jeu.
  static Future<void> updateShots() async {
    if (kIsWeb) return; // web : captures lues en ligne
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final s in systems) {
        if (s.shotsPack.isEmpty || prefs.getString('rc_shots_${s.id}') == s.shotsHash) continue;
        final bytes = await _get('$kAssetsBase${s.shotsPack}?h=${s.shotsHash}');
        await _extract(bytes);
        await prefs.setString('rc_shots_${s.id}', s.shotsHash);
      }
    } catch (_) {
      // réessayé au prochain lancement
    }
  }

  /// Vérifie si le catalogue en ligne a changé ; vrai si une mise à jour a été appliquée.
  /// Hors ligne : ne fait rien (on garde le catalogue local).
  static Future<bool> refreshInBackground({void Function(double, String)? progress}) async {
    try {
      final txt = utf8.decode(await _get('${kAssetsBase}catalog.json?t=${DateTime.now().millisecondsSinceEpoch}')
          .timeout(const Duration(seconds: 20)));
      final v = (jsonDecode(txt) as Map)['version']?.toString() ?? '';
      if (v == version) return false;
      await update(progress: progress);
      return true;
    } catch (_) {
      return false;
    }
  }
}


/// Image web gardée dans le Cache Storage du navigateur (voir web_img_web.dart) ;
/// sinon (cache indisponible) téléchargée comme une image réseau normale.
class CachedWebImage extends ImageProvider<CachedWebImage> {
  final String url;
  const CachedWebImage(this.url);

  @override
  Future<CachedWebImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture<CachedWebImage>(this);

  @override
  ImageStreamCompleter loadImage(CachedWebImage key, ImageDecoderCallback decode) {
    final job = _WebJob();
    return _CountedCompleter(job, codec: _load(decode, job), scale: 1, debugLabel: url);
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode, _WebJob job) async {
    await _WebQueue.enter(job); // défilement rapide : lève une erreur si la carte n'est plus à l'écran
    try {
      return await _fetch(decode).timeout(const Duration(seconds: 30)); // une image bloquée ne garde pas sa place
    } finally {
      _WebQueue.leave();
    }
  }

  Future<ui.Codec> _fetch(ImageDecoderCallback decode) async {
    var bytes = await webCachedBytes(url);
    if (bytes == null) {
      final r = await http.get(Uri.parse(url));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode} $url');
      bytes = r.bodyBytes;
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) => other is CachedWebImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

/// Image demandée sur le web : [users] = nombre d'écoutes (le cache d'images de Flutter en garde une
/// jusqu'à la fin du chargement, donc 1 seule = plus aucune carte à l'écran ne l'attend)
class _WebJob {
  int users = 0;
  final turn = Completer<void>();
}

class _CountedCompleter extends MultiFrameImageStreamCompleter {
  final _WebJob job;
  _CountedCompleter(this.job, {required super.codec, required super.scale, super.debugLabel});

  @override
  void addListener(ImageStreamListener listener) {
    job.users++;
    super.addListener(listener);
  }

  @override
  void removeListener(ImageStreamListener listener) {
    job.users--;
    super.removeListener(listener);
    if (job.users <= 1) _WebQueue.dropped(job);
  }
}

/// Peu d'images décodées à la fois, la dernière demandée d'abord (= celles à l'écran). Une carte déjà
/// sortie de l'écran quand vient son tour est abandonnée. Sans ça, un long défilement (échanges,
/// curseur) décodait des centaines d'images d'un coup : Safari iOS manquait de mémoire et rechargeait la page.
class _WebQueue {
  static final _wait = <_WebJob>[];
  static int _busy = 0;
  static final int _max = lowMemWeb ? 10 : 16;

  static Future<void> enter(_WebJob j) async {
    await Future<void>.delayed(Duration.zero); // laisse les cartes s'abonner
    if (_busy < _max) {
      _busy++;
      return;
    }
    _wait.add(j);
    return j.turn.future;
  }

  /// Plus personne à l'écran ne l'attend : sortie de la file tout de suite (sauf si elle est redemandée entre-temps)
  static void dropped(_WebJob j) {
    if (!_wait.contains(j)) return;
    Future<void>.delayed(Duration.zero, () {
      if (j.users <= 1 && _wait.remove(j)) j.turn.completeError(StateError('image plus à l\'écran'));
    });
  }

  static void leave() {
    while (_wait.isNotEmpty) {
      final j = _wait.removeLast();
      if (j.users > 1) {
        j.turn.complete(); // garde la place
        return;
      }
      j.turn.completeError(StateError('image plus à l\'écran'));
    }
    _busy--;
  }
}

/// Safari (iPhone, iPad, Mac) : la page est rechargée par le système si elle prend trop de mémoire
final bool lowMemWeb = kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS);

/// Web : moins d'images gardées décodées sur Safari (100 Mo par défaut, copiées en plus dans la carte graphique)
void limitWebImages() {
  if (!lowMemWeb) return;
  PaintingBinding.instance.imageCache
    ..maximumSizeBytes = 32 << 20
    ..maximumSize = 250;
}

/// Image d'une série pas encore sur le disque (Android) : attend le téléchargement partagé de
/// [Catalog.seriesBytes] (avec nouveaux essais) au lieu d'un second téléchargement sans nouvel essai.
/// En cas d'échec, l'image sort du cache : le prochain affichage réessaie.
class _SeriesNetImage extends ImageProvider<_SeriesNetImage> {
  final String sys, img;
  const _SeriesNetImage(this.sys, this.img);

  @override
  Future<_SeriesNetImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_SeriesNetImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final b = await Catalog.seriesBytes(sys, img);
    if (b == null || b.isEmpty) {
      PaintingBinding.instance.imageCache.evict(this);
      throw StateError('image $sys/$img indisponible');
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(b));
  }

  @override
  bool operator ==(Object other) => other is _SeriesNetImage && other.sys == sys && other.img == img;

  @override
  int get hashCode => Object.hash(sys, img);
}
