import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/domino_tile.dart';
import '../../models/theme_config.dart';
import '../theme/pr_theme.dart';
import 'domino_board_layout.dart';
import 'domino_tile_widget.dart';

/// Authentic Puerto Rican wooden domino table supporting preset table themes
/// AND custom user gallery photos, with guaranteed zero tile collisions.
class DominoBoardWidget extends StatelessWidget {
  const DominoBoardWidget({
    super.key,
    required this.board,
    required this.canChooseEnds,
    required this.leftMatchesSelected,
    required this.rightMatchesSelected,
    required this.onChooseEnd,
    this.themeSelection = const AppThemeSelection(),
  });

  final List<PlacedTile> board;
  final bool canChooseEnds;
  final bool leftMatchesSelected;
  final bool rightMatchesSelected;
  final void Function(BoardEnd end) onChooseEnd;
  final AppThemeSelection themeSelection;

  @override
  Widget build(BuildContext context) {
    final tableSpec = themeSelection.tableSpec;
    final useCustomPhoto = themeSelection.tableThemeId ==
            TableThemeId.fotoPropia &&
        themeSelection.hasCustomTablePhoto &&
        File(themeSelection.customTablePhotoPath!).existsSync();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 0.92,
          colors: [tableSpec.feltCenter, tableSpec.feltMid, tableSpec.feltEdge],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: tableSpec.frameWood,
          width: 5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            if (useCustomPhoto) ...[
              Positioned.fill(
                child: Image.file(
                  File(themeSelection.customTablePhotoPath!),
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(
                    alpha: themeSelection.tablePhotoDim,
                  ),
                ),
              ),
            ],
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _TableFeltPainter(accentColor: tableSpec.accentLine),
                ),
              ),
            ),
            if (board.isEmpty)
              _buildEmptyTable(tableSpec)
            else
              Column(
                children: [
                  _buildEndsHeader(),
                  Expanded(
                    child: InteractiveViewer(
                      minScale: 0.65,
                      maxScale: 2.4,
                      boundaryMargin: const EdgeInsets.all(24),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: _buildCrossCanvas(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyTable(TableThemeSpec tableSpec) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.28),
              border: Border.all(
                color: tableSpec.accentLine.withValues(alpha: 0.55),
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.star_rounded,
              size: 32,
              color: tableSpec.accentLine.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Mesa lista pa\' tirar',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.94),
              fontSize: 16,
              fontWeight: FontWeight.w800,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'La doble seis va al centro en cruz',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 12,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEndsHeader() {
    final leftVal = board.first.leftValue;
    final rightVal = board.last.rightValue;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 2),
      child: Row(
        children: [
          _EndTargetChip(
            label: 'IZQ',
            value: leftVal,
            active: canChooseEnds && leftMatchesSelected,
            onTap: canChooseEnds && leftMatchesSelected
                ? () => onChooseEnd(BoardEnd.left)
                : null,
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${board.length}/28',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.88),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
          _EndTargetChip(
            label: 'DER',
            value: rightVal,
            active: canChooseEnds && rightMatchesSelected,
            onTap: canChooseEnds && rightMatchesSelected
                ? () => onChooseEnd(BoardEnd.right)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCrossCanvas() {
    final layout = DominoBoardLayout.compute(board);
    final placements = layout.placements;
    final tileSpec = themeSelection.tileSpec;

    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (final p in placements) {
      minX = math.min(minX, p.left);
      maxX = math.max(maxX, p.right);
      minY = math.min(minY, p.top);
      maxY = math.max(maxY, p.bottom);
    }

    if (canChooseEnds && leftMatchesSelected && layout.leftTip != null) {
      minX = math.min(minX, layout.leftTip!.cx - 28);
      maxX = math.max(maxX, layout.leftTip!.cx + 28);
      minY = math.min(minY, layout.leftTip!.cy - 22);
      maxY = math.max(maxY, layout.leftTip!.cy + 22);
    }
    if (canChooseEnds && rightMatchesSelected && layout.rightTip != null) {
      minX = math.min(minX, layout.rightTip!.cx - 28);
      maxX = math.max(maxX, layout.rightTip!.cx + 28);
      minY = math.min(minY, layout.rightTip!.cy - 22);
      maxY = math.max(maxY, layout.rightTip!.cy + 22);
    }

    const pad = 26.0;
    final contentW = math.max(220.0, (maxX - minX) + pad * 2);
    final contentH = math.max(180.0, (maxY - minY) + pad * 2);
    final offsetX = -minX + (contentW - (maxX - minX)) / 2;
    final offsetY = -minY + (contentH - (maxY - minY)) / 2;

    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: contentW,
        height: contentH,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final p in placements)
              Positioned(
                left: p.left + offsetX,
                top: p.top + offsetY,
                child: DominoTileWidget(
                  firstValue: p.firstVal,
                  secondValue: p.secondVal,
                  isHorizontal: p.isHorizontal,
                  unitSize: DominoBoardLayout.defaultUnit,
                  highlighted: p.isLatest,
                  tileTheme: tileSpec,
                ),
              ),
            if (canChooseEnds && leftMatchesSelected && layout.leftTip != null)
              Positioned(
                left: layout.leftTip!.cx + offsetX - 24,
                top: layout.leftTip!.cy + offsetY - 16,
                child: _DropTipBadge(
                  label: 'IZQ',
                  onTap: () => onChooseEnd(BoardEnd.left),
                ),
              ),
            if (canChooseEnds &&
                rightMatchesSelected &&
                layout.rightTip != null)
              Positioned(
                left: layout.rightTip!.cx + offsetX - 24,
                top: layout.rightTip!.cy + offsetY - 16,
                child: _DropTipBadge(
                  label: 'DER',
                  onTap: () => onChooseEnd(BoardEnd.right),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TableFeltPainter extends CustomPainter {
  const _TableFeltPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final insetRect = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final linePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(insetRect, const Radius.circular(12)),
      linePaint,
    );

    final center = Offset(size.width / 2, size.height / 2);
    final crossPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - 54, center.dy),
      Offset(center.dx + 54, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 54),
      Offset(center.dx, center.dy + 54),
      crossPaint,
    );
    canvas.drawCircle(
      center,
      34,
      linePaint..color = accentColor.withValues(alpha: 0.12),
    );
  }

  @override
  bool shouldRepaint(covariant _TableFeltPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

class _EndTargetChip extends StatelessWidget {
  const _EndTargetChip({
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int value;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? PRTheme.goldAccent
              : Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                active ? Colors.white : Colors.white.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$label: ',
              style: TextStyle(
                color: active ? PRTheme.prNavy : Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '$value',
              style: TextStyle(
                color: active ? PRTheme.prNavy : PRTheme.goldAccent,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropTipBadge extends StatelessWidget {
  const _DropTipBadge({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: PRTheme.goldAccent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: PRTheme.goldAccent.withValues(alpha: 0.65),
              blurRadius: 10,
            ),
          ],
        ),
        child: Text(
          '+ $label',
          style: const TextStyle(
            color: PRTheme.prNavy,
            fontWeight: FontWeight.w900,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
