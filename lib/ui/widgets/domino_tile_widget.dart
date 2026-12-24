import 'package:material_ui/material_ui.dart';

import '../theme/pr_theme.dart';

/// Crisp bone-ivory domino tile with authentic Double-6 pip geometry.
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
    final radius = BorderRadius.circular(unitSize * 0.2);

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
          ? Matrix4.translationValues(0, -8, 0)
          : Matrix4.identity(),
      decoration: BoxDecoration(
        color: PRTheme.ivoryTile,
        borderRadius: radius,
        border: Border.all(
          color: borderColor,
          width: selected ? 2.6 : (highlighted ? 2.0 : 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: selected
                ? PRTheme.goldAccent.withValues(alpha: 0.45)
                : Colors.black.withValues(alpha: 0.42),
            blurRadius: selected ? 10 : 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Opacity(
        opacity: dimmed ? 0.45 : 1.0,
        child: isHorizontal
            ? Row(
                children: [
                  Expanded(child: _PipFace(value: firstValue)),
                  Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: const Color(0xFF9E927E),
                  ),
                  Expanded(child: _PipFace(value: secondValue)),
                ],
              )
            : Column(
                children: [
                  Expanded(child: _PipFace(value: firstValue)),
                  Container(
                    height: 1.5,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    color: const Color(0xFF9E927E),
                  ),
                  Expanded(child: _PipFace(value: secondValue)),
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

/// Face-down domino back shown for opponents/partner tile counts.
class DominoBackMini extends StatelessWidget {
  const DominoBackMini({super.key, this.width = 14, this.height = 24});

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
          colors: [Color(0xFF1D4ED8), Color(0xFF102A6B)],
        ),
        borderRadius: BorderRadius.circular(3.5),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 0.8),
      ),
      child: Center(
        child: Icon(
          Icons.star,
          size: width * 0.55,
          color: PRTheme.goldAccent.withValues(alpha: 0.85),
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
        4 => const Color(0xFF7C2D12),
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
    final radius = size.shortestSide * 0.115;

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
