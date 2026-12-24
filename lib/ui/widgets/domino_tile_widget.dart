import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../models/theme_config.dart';
import '../theme/pr_theme.dart';

/// Crisp domino tile supporting custom tile themes (Marfil Clásico, Ébano y
/// Oro, Nácar Boricua, Caoba Artesanal) with authentic spinner pin.
class DominoTileWidget extends StatelessWidget {
  const DominoTileWidget({
    super.key,
    required this.firstValue,
    required this.secondValue,
    this.isHorizontal = false,
    this.unitSize = 36,
    this.highlighted = false,
    this.selected = false,
    this.dimmed = false,
    this.tileTheme,
    this.onTap,
  });

  /// Top value when vertical; left value when horizontal.
  final int firstValue;

  /// Bottom value when vertical; right value when horizontal.
  final int secondValue;

  final bool isHorizontal;
  final double unitSize;
  final bool highlighted;
  final bool selected;
  final bool dimmed;
  final TileThemeSpec? tileTheme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final spec = tileTheme ?? TileThemeSpec.byId(TileThemeId.marfilClasico);
    final width = isHorizontal ? unitSize * 2 : unitSize;
    final height = isHorizontal ? unitSize : unitSize * 2;
    final radius = BorderRadius.circular(unitSize * 0.22);
    final pinSize = (unitSize * 0.14).clamp(3.0, 6.0);

    final borderColor = selected
        ? PRTheme.goldAccent
        : highlighted
            ? const Color(0xFF4ADE80)
            : spec.borderColor;

    final tileBox = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: width,
      height: height,
      transform: selected
          ? Matrix4.translationValues(0, -10, 0)
          : Matrix4.identity(),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [spec.faceTop, spec.faceMid, spec.faceBottom],
        ),
        borderRadius: radius,
        border: Border.all(
          color: borderColor,
          width: selected ? 2.6 : (highlighted ? 2.0 : 1.15),
        ),
        boxShadow: [
          BoxShadow(
            color: selected
                ? PRTheme.goldAccent.withValues(alpha: 0.5)
                : Colors.black.withValues(alpha: 0.48),
            blurRadius: selected ? 10 : 4.5,
            offset: const Offset(0, 2.5),
          ),
        ],
      ),
      child: Opacity(
        opacity: dimmed ? 0.45 : 1.0,
        child: Stack(
          alignment: Alignment.center,
          children: [
            isHorizontal
                ? Row(
                    children: [
                      Expanded(child: _PipFace(value: firstValue, spec: spec)),
                      Container(
                        width: 1.4,
                        margin: EdgeInsets.symmetric(vertical: unitSize * 0.14),
                        color: spec.dividerColor,
                      ),
                      Expanded(child: _PipFace(value: secondValue, spec: spec)),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: _PipFace(value: firstValue, spec: spec)),
                      Container(
                        height: 1.4,
                        margin:
                            EdgeInsets.symmetric(horizontal: unitSize * 0.14),
                        color: spec.dividerColor,
                      ),
                      Expanded(child: _PipFace(value: secondValue, spec: spec)),
                    ],
                  ),
            Container(
              width: pinSize,
              height: pinSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -0.3),
                  colors: [spec.pinLight, spec.pinMid, spec.pinDark],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 1,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return tileBox;
    return GestureDetector(
      onTap: onTap,
      child: tileBox,
    );
  }
}

/// Face-down domino back shown on opponents' and partner's wooden racks.
/// Supports both themed backs and custom gallery photo backs!
class DominoBackMini extends StatelessWidget {
  const DominoBackMini({
    super.key,
    this.width = 14,
    this.height = 24,
    this.tileTheme,
    this.customPhotoPath,
  });

  final double width;
  final double height;
  final TileThemeSpec? tileTheme;
  final String? customPhotoPath;

  @override
  Widget build(BuildContext context) {
    final spec = tileTheme ?? TileThemeSpec.byId(TileThemeId.marfilClasico);
    final hasPhoto = customPhotoPath != null &&
        customPhotoPath!.isNotEmpty &&
        File(customPhotoPath!).existsSync();

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [spec.faceTop, spec.faceBottom],
        ),
        borderRadius: BorderRadius.circular(3.5),
        border: Border.all(color: spec.borderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: hasPhoto
              ? Image.file(
                  File(customPhotoPath!),
                  width: width * 0.72,
                  height: height * 0.76,
                  fit: BoxFit.cover,
                )
              : Container(
                  width: width * 0.56,
                  height: height * 0.62,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [spec.backPrimary, spec.backSecondary],
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.star,
                      size: (width < height ? width : height) * 0.42,
                      color: PRTheme.goldAccent,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _PipFace extends StatelessWidget {
  const _PipFace({required this.value, required this.spec});

  final int value;
  final TileThemeSpec spec;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PipPainter(value: value, color: spec.pipColorFor(value)),
      child: const SizedBox.expand(),
    );
  }
}

class _PipPainter extends CustomPainter {
  const _PipPainter({required this.value, required this.color});

  final int value;
  final Color color;

  static const Map<int, List<Offset>> _coords = {
    0: [],
    1: [Offset(0.5, 0.5)],
    2: [Offset(0.26, 0.26), Offset(0.74, 0.74)],
    3: [Offset(0.26, 0.26), Offset(0.5, 0.5), Offset(0.74, 0.74)],
    4: [
      Offset(0.26, 0.26),
      Offset(0.74, 0.26),
      Offset(0.26, 0.74),
      Offset(0.74, 0.74),
    ],
    5: [
      Offset(0.26, 0.26),
      Offset(0.74, 0.26),
      Offset(0.5, 0.5),
      Offset(0.26, 0.74),
      Offset(0.74, 0.74),
    ],
    6: [
      Offset(0.26, 0.22),
      Offset(0.74, 0.22),
      Offset(0.26, 0.5),
      Offset(0.74, 0.5),
      Offset(0.26, 0.78),
      Offset(0.74, 0.78),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final pips = _coords[value] ?? const [];
    if (pips.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    final radius = size.shortestSide * 0.118;

    for (final p in pips) {
      canvas.drawCircle(
        Offset(p.dx * size.width, p.dy * size.height),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PipPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.color != color;
}
