import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../controllers/theme_controller.dart';
import '../../models/domino_tile.dart';
import '../../models/theme_config.dart';
import '../theme/pr_theme.dart';
import '../widgets/domino_board_widget.dart';
import '../widgets/domino_tile_widget.dart';

/// Live-preview Studio for customizing table themes, tile styles, and uploading
/// custom gallery photos for both the table surface and domino tile backs.
class ThemesScreen extends StatelessWidget {
  const ThemesScreen({super.key, required this.themeController});

  final ThemeController themeController;

  static const List<PlacedTile> _previewBoard = [
    PlacedTile(
      tile: DominoTile(3, 6),
      leftValue: 3,
      rightValue: 6,
      playedBySeat: 1,
      moveIndex: 1,
    ),
    PlacedTile(
      tile: DominoTile(6, 6),
      leftValue: 6,
      rightValue: 6,
      playedBySeat: 0,
      moveIndex: 0,
    ),
    PlacedTile(
      tile: DominoTile(6, 5),
      leftValue: 6,
      rightValue: 5,
      playedBySeat: 3,
      moveIndex: 2,
    ),
    PlacedTile(
      tile: DominoTile(5, 5),
      leftValue: 5,
      rightValue: 5,
      playedBySeat: 2,
      moveIndex: 3,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: themeController,
      builder: (context, _) {
        final sel = themeController.selection;
        final hasTablePhoto = sel.hasCustomTablePhoto &&
            File(sel.customTablePhotoPath!).existsSync();
        final hasBackPhoto = sel.hasCustomTileBackPhoto &&
            File(sel.customTileBackPhotoPath!).existsSync();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Temas de Mesa y Fichas'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                // LIVE MINI-TABLE PREVIEW
                const Text(
                  'Vista previa en vivo',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 185,
                  child: DominoBoardWidget(
                    board: _previewBoard,
                    canChooseEnds: false,
                    leftMatchesSelected: false,
                    rightMatchesSelected: false,
                    onChooseEnd: (_) {},
                    themeSelection: sel,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [sel.tableSpec.rackTop, sel.tableSpec.rackBottom],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: sel.tableSpec.rackBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          DominoTileWidget(
                            firstValue: 6,
                            secondValue: 4,
                            unitSize: 28,
                            tileTheme: sel.tileSpec,
                          ),
                          const SizedBox(width: 8),
                          DominoTileWidget(
                            firstValue: 1,
                            secondValue: 3,
                            unitSize: 28,
                            tileTheme: sel.tileSpec,
                          ),
                          const SizedBox(width: 8),
                          DominoTileWidget(
                            firstValue: 0,
                            secondValue: 0,
                            unitSize: 28,
                            highlighted: true,
                            tileTheme: sel.tileSpec,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Text(
                            'Dorso:',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          DominoBackMini(
                            width: 24,
                            height: 40,
                            tileTheme: sel.tileSpec,
                            customPhotoPath: sel.customTileBackPhotoPath,
                          ),
                          const SizedBox(width: 4),
                          DominoBackMini(
                            width: 24,
                            height: 40,
                            tileTheme: sel.tileSpec,
                            customPhotoPath: sel.customTileBackPhotoPath,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (themeController.lastError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: PRTheme.prRed.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: PRTheme.prRed),
                    ),
                    child: Text(themeController.lastError!),
                  ),
                ],

                const SizedBox(height: 22),
                const Text(
                  '1. Estilo de Mesa',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Escoge una mesa boricua o sube tu propia foto desde la galería.',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    for (final preset in TableThemeSpec.presets)
                      _TableThemeCard(
                        spec: preset,
                        selected: sel.tableThemeId == preset.id,
                        customPhotoPath: preset.id == TableThemeId.fotoPropia
                            ? sel.customTablePhotoPath
                            : null,
                        onTap: () {
                          if (preset.id == TableThemeId.fotoPropia &&
                              !hasTablePhoto) {
                            themeController.pickCustomTablePhoto();
                          } else {
                            themeController.setTableTheme(preset.id);
                          }
                        },
                      ),
                  ],
                ),

                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.photo_library_rounded,
                                color: PRTheme.goldAccent),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Foto personalizada para la mesa',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            if (hasTablePhoto)
                              IconButton(
                                tooltip: 'Quitar foto',
                                onPressed:
                                    themeController.clearCustomTablePhoto,
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.white60, size: 20),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: themeController.isPickingPhoto
                                ? null
                                : themeController.pickCustomTablePhoto,
                            icon: const Icon(Icons.add_photo_alternate_rounded),
                            label: Text(
                              hasTablePhoto
                                  ? 'Cambiar foto de galería'
                                  : 'Agregar foto desde tu galería',
                            ),
                          ),
                        ),
                        if (hasTablePhoto) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Text(
                                'Oscurecer fondo:',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              Expanded(
                                child: Slider(
                                  value: sel.tablePhotoDim,
                                  min: 0.0,
                                  max: 0.75,
                                  activeColor: PRTheme.goldAccent,
                                  onChanged: themeController.setTablePhotoDim,
                                ),
                              ),
                              Text(
                                '${(sel.tablePhotoDim * 100).round()}%',
                                style: const TextStyle(
                                  color: PRTheme.goldAccent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 22),
                const Text(
                  '2. Estilo de Fichas',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                ),
                const SizedBox(height: 10),
                for (final tileSpec in TileThemeSpec.presets)
                  _TileThemeRow(
                    spec: tileSpec,
                    selected: sel.tileThemeId == tileSpec.id,
                    onTap: () => themeController.setTileTheme(tileSpec.id),
                  ),

                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.style_rounded,
                                color: PRTheme.goldAccent),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Foto en el dorso de las fichas',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    'Personaliza la parte trasera de tus fichas (ej. bandera, escudo o foto familiar)',
                                    style: TextStyle(
                                      color: Colors.white60,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (hasBackPhoto)
                              IconButton(
                                tooltip: 'Quitar foto de dorso',
                                onPressed:
                                    themeController.clearCustomTileBackPhoto,
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.white60, size: 20),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: themeController.isPickingPhoto
                                ? null
                                : themeController.pickCustomTileBackPhoto,
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: Text(
                              hasBackPhoto
                                  ? 'Cambiar foto del dorso'
                                  : 'Elegir foto para el dorso',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TableThemeCard extends StatelessWidget {
  const _TableThemeCard({
    required this.spec,
    required this.selected,
    required this.customPhotoPath,
    required this.onTap,
  });

  final TableThemeSpec spec;
  final bool selected;
  final String? customPhotoPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = customPhotoPath != null &&
        customPhotoPath!.isNotEmpty &&
        File(customPhotoPath!).existsSync();

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [spec.feltCenter, spec.feltEdge],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? PRTheme.goldAccent : spec.frameWood,
            width: selected ? 3 : 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(
            children: [
              if (hasPhoto)
                Positioned.fill(
                  child: Image.file(
                    File(customPhotoPath!),
                    fit: BoxFit.cover,
                  ),
                ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.12),
                        Colors.black.withValues(alpha: 0.68),
                      ],
                    ),
                  ),
                ),
              ),
              if (spec.id == TableThemeId.fotoPropia && !hasPhoto)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 18),
                    child: Icon(
                      Icons.add_photo_alternate_rounded,
                      size: 30,
                      color: PRTheme.goldAccent,
                    ),
                  ),
                ),
              if (selected)
                const Positioned(
                  top: 8,
                  right: 8,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: PRTheme.goldAccent,
                    child: Icon(Icons.check, size: 14, color: PRTheme.prNavy),
                  ),
                ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      spec.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      spec.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileThemeRow extends StatelessWidget {
  const _TileThemeRow({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  final TileThemeSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected
              ? PRTheme.goldAccent
              : Colors.white.withValues(alpha: 0.08),
          width: selected ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: DominoTileWidget(
          firstValue: 6,
          secondValue: 3,
          unitSize: 22,
          tileTheme: spec,
        ),
        title: Text(
          spec.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          spec.subtitle,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        trailing: selected
            ? const Icon(Icons.check_circle, color: PRTheme.goldAccent)
            : const Icon(Icons.radio_button_unchecked, color: Colors.white24),
      ),
    );
  }
}
