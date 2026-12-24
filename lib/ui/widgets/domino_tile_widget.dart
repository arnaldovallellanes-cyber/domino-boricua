import 'package:material_ui/material_ui.dart';

import '../theme/pr_theme.dart';

/// Crisp bone-ivory domino tile with authentic Double-6 pip geometry and a
/// classic brass center spinner pin like Puerto Rican tournament sets.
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
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final width = isHorizontal ? unitSize * 2 : unitSize;
    final height = isHorizontal ? unitSize : unitSize * 2;
    final radius = BorderRadius.circular(unitSize * 0.22);
    final pinSize = (unitSize * 0.14).clamp(3.0, 6.0);

    final borderColor = selected
        ? PRTheme.goldAccent
        : highlighted
            ? const Color(0xFF4ADE80)
            : PRTheme.ivoryBorder;

    final tileBox = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: width,
      height: height,
      transform: selected
          ? Matrix4.translationValues(0, -10, 0)
          : Matrix4.identity(),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFDF6), PRTheme.ivoryTile, Color(0xFFEFE6D2)],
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
                      Expanded(child: _PipFace(value: firstValue)),
                      Container(
                        width: 1.4,
                        margin: EdgeInsets.symmetric(vertical: unitSize * 0.14),
                        color: const Color(0xFF8C7E68),
                      ),
                      Expanded(child: _PipFace(value: secondValue)),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: _PipFace(value: firstValue)),
                      Container(
                        height: 1.4,
                        margin:
                            EdgeInsets.symmetric(horizontal: unitSize * 0.14),
                        color: const Color(0xFF8C7E68),
                      ),
                      Expanded(child: _PipFace(value: secondValue)),
                    ],
                  ),
            // Authentic brass spinner pin at the center of the divider
            Container(
              width: pinSize,
              height: pinSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  center: Alignment(-0.3, -0.3),
                  colors: [Color(0xFFFFE699), Color(0xFFC89B2B), Color(0xFF7A5912)],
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
class DominoBackMini extends StatelessWidget {
  const DominoBackMini({
    super.key,
    this.width = 14,
    this.height = 24,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFAF3E0), Color(0xFFE5D8BC)],
        ),
        borderRadius: BorderRadius.circular(3.5),
        border: Border.all(color: const Color(0xFFB5A482), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: width * 0.56,
          height: height * 0.62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [PRTheme.prBlue, Color(0xFF0A2463)],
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
    );
  }
}

class _PipFace extends StatelessWidget {
  const _PipFace({required this.value});

  final int value;

  Color get _pipColor => switch (value) {
        1 => PRTheme.prRed,
        2 => const Color(0xFF1D4ED8),
        3 => const Color(0xFF15803D),
        4 => const Color(0xFF8B2E12),
        5 => const Color(0xFF6D28D9),
        6 => PRTheme.pipInk,
        _ => PRTheme.pipInk,
      };

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PipPainter(value: value, color: _pipColor),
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
