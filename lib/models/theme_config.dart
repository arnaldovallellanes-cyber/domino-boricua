import 'package:material_ui/material_ui.dart';

/// Preset visual themes for the domino table surface and wooden frame.
enum TableThemeId {
  marquesinaClasica,
  banderaBoricua,
  viejoSanJuan,
  playaRincon,
  nocheElegante,
  fotoPropia,
}

/// Preset visual styles for the domino tiles and tile backs.
enum TileThemeId {
  marfilClasico,
  ebanoDorado,
  nacarBoricua,
  caobaArtesanal,
}

@immutable
class TableThemeSpec {
  const TableThemeSpec({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.feltCenter,
    required this.feltMid,
    required this.feltEdge,
    required this.frameWood,
    required this.rackTop,
    required this.rackBottom,
    required this.rackBorder,
    required this.accentLine,
    required this.scaffoldBg,
  });

  final TableThemeId id;
  final String name;
  final String subtitle;
  final Color feltCenter;
  final Color feltMid;
  final Color feltEdge;
  final Color frameWood;
  final Color rackTop;
  final Color rackBottom;
  final Color rackBorder;
  final Color accentLine;
  final Color scaffoldBg;

  static const List<TableThemeSpec> presets = [
    TableThemeSpec(
      id: TableThemeId.marquesinaClasica,
      name: 'Marquesina Clásica',
      subtitle: 'Fieltro verde esmeralda y caoba de PR',
      feltCenter: Color(0xFF177652),
      feltMid: Color(0xFF0E4D36),
      feltEdge: Color(0xFF0A3827),
      frameWood: Color(0xFF5A3724),
      rackTop: Color(0xFF42281B),
      rackBottom: Color(0xFF28170F),
      rackBorder: Color(0xFF7B4E36),
      accentLine: Color(0xFFF4C542),
      scaffoldBg: Color(0xFF2B1B14),
    ),
    TableThemeSpec(
      id: TableThemeId.banderaBoricua,
      name: 'Orgullo Boricua',
      subtitle: 'Azul real profundo con acentos rojo y estrella',
      feltCenter: Color(0xFF113E8A),
      feltMid: Color(0xFF0B295E),
      feltEdge: Color(0xFF071B40),
      frameWood: Color(0xFF8B1E1B),
      rackTop: Color(0xFF152A52),
      rackBottom: Color(0xFF0A1730),
      rackBorder: Color(0xFFDA291C),
      accentLine: Color(0xFFFFFFFF),
      scaffoldBg: Color(0xFF08142B),
    ),
    TableThemeSpec(
      id: TableThemeId.viejoSanJuan,
      name: 'Viejo San Juan',
      subtitle: 'Adoquín azul colonial y madera cálida',
      feltCenter: Color(0xFF2A586E),
      feltMid: Color(0xFF1B3C4E),
      feltEdge: Color(0xFF112836),
      frameWood: Color(0xFF8C4A2F),
      rackTop: Color(0xFF5D3422),
      rackBottom: Color(0xFF3A1F14),
      rackBorder: Color(0xFFD98A4E),
      accentLine: Color(0xFFF7D07A),
      scaffoldBg: Color(0xFF291A14),
    ),
    TableThemeSpec(
      id: TableThemeId.playaRincon,
      name: 'Playa de Rincón',
      subtitle: 'Turquesa Caribe y madera clara de palma',
      feltCenter: Color(0xFF0E7C86),
      feltMid: Color(0xFF085763),
      feltEdge: Color(0xFF053C45),
      frameWood: Color(0xFF9E7442),
      rackTop: Color(0xFF6B4E2B),
      rackBottom: Color(0xFF44311B),
      rackBorder: Color(0xFFE3B977),
      accentLine: Color(0xFFFFE082),
      scaffoldBg: Color(0xFF0B2B33),
    ),
    TableThemeSpec(
      id: TableThemeId.nocheElegante,
      name: 'Noche de Casino',
      subtitle: 'Obsidiana mate con líneas de oro',
      feltCenter: Color(0xFF262B36),
      feltMid: Color(0xFF191D26),
      feltEdge: Color(0xFF0F1218),
      frameWood: Color(0xFF453928),
      rackTop: Color(0xFF212530),
      rackBottom: Color(0xFF12151C),
      rackBorder: Color(0xFFC8A14A),
      accentLine: Color(0xFFF4C542),
      scaffoldBg: Color(0xFF0D1016),
    ),
    TableThemeSpec(
      id: TableThemeId.fotoPropia,
      name: 'Tu Foto',
      subtitle: 'Usa una foto de tu galería como mesa',
      feltCenter: Color(0xFF1A3A32),
      feltMid: Color(0xFF102420),
      feltEdge: Color(0xFF091614),
      frameWood: Color(0xFF5A3724),
      rackTop: Color(0xFF332017),
      rackBottom: Color(0xFF1E120C),
      rackBorder: Color(0xFFF4C542),
      accentLine: Color(0xFFF4C542),
      scaffoldBg: Color(0xFF18120F),
    ),
  ];

  static TableThemeSpec byId(TableThemeId id) =>
      presets.firstWhere((p) => p.id == id, orElse: () => presets.first);
}

@immutable
class TileThemeSpec {
  const TileThemeSpec({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.faceTop,
    required this.faceMid,
    required this.faceBottom,
    required this.borderColor,
    required this.dividerColor,
    required this.pinLight,
    required this.pinMid,
    required this.pinDark,
    required this.backPrimary,
    required this.backSecondary,
    required this.coloredPips,
    required this.monochromePipColor,
  });

  final TileThemeId id;
  final String name;
  final String subtitle;
  final Color faceTop;
  final Color faceMid;
  final Color faceBottom;
  final Color borderColor;
  final Color dividerColor;
  final Color pinLight;
  final Color pinMid;
  final Color pinDark;
  final Color backPrimary;
  final Color backSecondary;
  final bool coloredPips;
  final Color monochromePipColor;

  Color pipColorFor(int value) {
    if (!coloredPips) return monochromePipColor;
    return switch (value) {
      1 => const Color(0xFFDA291C),
      2 => const Color(0xFF1D4ED8),
      3 => const Color(0xFF15803D),
      4 => const Color(0xFF8B2E12),
      5 => const Color(0xFF6D28D9),
      6 => const Color(0xFF161A20),
      _ => const Color(0xFF161A20),
    };
  }

  static const List<TileThemeSpec> presets = [
    TileThemeSpec(
      id: TileThemeId.marfilClasico,
      name: 'Marfil Clásico PR',
      subtitle: 'Hueso tradicional, pintas de color y pin bronce',
      faceTop: Color(0xFFFFFDF6),
      faceMid: Color(0xFFFAF5E8),
      faceBottom: Color(0xFFEFE6D2),
      borderColor: Color(0xFFD8CCB4),
      dividerColor: Color(0xFF8C7E68),
      pinLight: Color(0xFFFFE699),
      pinMid: Color(0xFFC89B2B),
      pinDark: Color(0xFF7A5912),
      backPrimary: Color(0xFF0050F0),
      backSecondary: Color(0xFF0A2463),
      coloredPips: true,
      monochromePipColor: Color(0xFF161A20),
    ),
    TileThemeSpec(
      id: TileThemeId.ebanoDorado,
      name: 'Ébano y Oro',
      subtitle: 'Fichas negras pulidas con pintas doradas',
      faceTop: Color(0xFF2B2F3A),
      faceMid: Color(0xFF1B1E26),
      faceBottom: Color(0xFF12141A),
      borderColor: Color(0xFF5A4E34),
      dividerColor: Color(0xFFC89B2B),
      pinLight: Color(0xFFFFF0B8),
      pinMid: Color(0xFFD4A437),
      pinDark: Color(0xFF6B4F10),
      backPrimary: Color(0xFF1E1E24),
      backSecondary: Color(0xFF0A0A0E),
      coloredPips: false,
      monochromePipColor: Color(0xFFF6D265),
    ),
    TileThemeSpec(
      id: TileThemeId.nacarBoricua,
      name: 'Nácar Boricua',
      subtitle: 'Blanco perlado con pintas azul real y dorso rojo',
      faceTop: Color(0xFFFFFFFF),
      faceMid: Color(0xFFF2F6FF),
      faceBottom: Color(0xFFE1E9FA),
      borderColor: Color(0xFFB4C6E7),
      dividerColor: Color(0xFFDA291C),
      pinLight: Color(0xFFFFFFFF),
      pinMid: Color(0xFF0050F0),
      pinDark: Color(0xFF09235C),
      backPrimary: Color(0xFFDA291C),
      backSecondary: Color(0xFF7D1410),
      coloredPips: false,
      monochromePipColor: Color(0xFF0A2A66),
    ),
    TileThemeSpec(
      id: TileThemeId.caobaArtesanal,
      name: 'Caoba Artesanal',
      subtitle: 'Madera cálida tallada con pintas marfil',
      faceTop: Color(0xFF6E432C),
      faceMid: Color(0xFF56321F),
      faceBottom: Color(0xFF3E2214),
      borderColor: Color(0xFF9C6949),
      dividerColor: Color(0xFFE6C896),
      pinLight: Color(0xFFFFE8B0),
      pinMid: Color(0xFFD1A04B),
      pinDark: Color(0xFF694715),
      backPrimary: Color(0xFF472818),
      backSecondary: Color(0xFF26140B),
      coloredPips: false,
      monochromePipColor: Color(0xFFFFF4DC),
    ),
  ];

  static TileThemeSpec byId(TileThemeId id) =>
      presets.firstWhere((p) => p.id == id, orElse: () => presets.first);
}

@immutable
class AppThemeSelection {
  const AppThemeSelection({
    this.tableThemeId = TableThemeId.marquesinaClasica,
    this.tileThemeId = TileThemeId.marfilClasico,
    this.customTablePhotoPath,
    this.customTileBackPhotoPath,
    this.tablePhotoDim = 0.35,
  });

  final TableThemeId tableThemeId;
  final TileThemeId tileThemeId;
  final String? customTablePhotoPath;
  final String? customTileBackPhotoPath;

  /// Dark overlay opacity (0.0 .. 0.75) over custom table photo so tiles remain crisp.
  final double tablePhotoDim;

  TableThemeSpec get tableSpec => TableThemeSpec.byId(tableThemeId);
  TileThemeSpec get tileSpec => TileThemeSpec.byId(tileThemeId);

  bool get hasCustomTablePhoto =>
      customTablePhotoPath != null && customTablePhotoPath!.isNotEmpty;

  bool get hasCustomTileBackPhoto =>
      customTileBackPhotoPath != null && customTileBackPhotoPath!.isNotEmpty;

  AppThemeSelection copyWith({
    TableThemeId? tableThemeId,
    TileThemeId? tileThemeId,
    String? customTablePhotoPath,
    bool clearTablePhoto = false,
    String? customTileBackPhotoPath,
    bool clearTileBackPhoto = false,
    double? tablePhotoDim,
  }) {
    return AppThemeSelection(
      tableThemeId: tableThemeId ?? this.tableThemeId,
      tileThemeId: tileThemeId ?? this.tileThemeId,
      customTablePhotoPath: clearTablePhoto
          ? null
          : (customTablePhotoPath ?? this.customTablePhotoPath),
      customTileBackPhotoPath: clearTileBackPhoto
          ? null
          : (customTileBackPhotoPath ?? this.customTileBackPhotoPath),
      tablePhotoDim: tablePhotoDim ?? this.tablePhotoDim,
    );
  }

  Map<String, dynamic> toJson() => {
        'tableThemeId': tableThemeId.name,
        'tileThemeId': tileThemeId.name,
        'customTablePhotoPath': customTablePhotoPath,
        'customTileBackPhotoPath': customTileBackPhotoPath,
        'tablePhotoDim': tablePhotoDim,
      };

  factory AppThemeSelection.fromJson(Map<String, dynamic> json) {
    final tableName =
        json['tableThemeId'] as String? ?? TableThemeId.marquesinaClasica.name;
    final tileName =
        json['tileThemeId'] as String? ?? TileThemeId.marfilClasico.name;
    return AppThemeSelection(
      tableThemeId: TableThemeId.values.firstWhere(
        (e) => e.name == tableName,
        orElse: () => TableThemeId.marquesinaClasica,
      ),
      tileThemeId: TileThemeId.values.firstWhere(
        (e) => e.name == tileName,
        orElse: () => TileThemeId.marfilClasico,
      ),
      customTablePhotoPath: json['customTablePhotoPath'] as String?,
      customTileBackPhotoPath: json['customTileBackPhotoPath'] as String?,
      tablePhotoDim:
          ((json['tablePhotoDim'] as num?)?.toDouble() ?? 0.35).clamp(0.0, 0.75),
    );
  }
}
