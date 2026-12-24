import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/domino_tile.dart';
import '../theme/pr_theme.dart';
import 'domino_tile_widget.dart';

enum _Dir { east, south, west, north }

class _TilePlacement {
  const _TilePlacement({
    required this.tile,
    required this.cx,
    required this.cy,
    required this.width,
    required this.height,
    required this.isHorizontal,
    required this.firstVal,
    required this.secondVal,
    required this.isLatest,
  });

  final PlacedTile tile;
  final double cx;
  final double cy;
  final double width;
  final double height;
  final bool isHorizontal;
  final int firstVal;
  final int secondVal;
  final bool isLatest;

  double get left => cx - width / 2;
  double get right => cx + width / 2;
  double get top => cy - height / 2;
  double get bottom => cy + height / 2;
}

class _TipSlot {
  const _TipSlot({required this.cx, required this.cy});
  final double cx;
  final double cy;
}

/// Authentic Puerto Rican wooden domino table where the opening tile (6-6) sits
/// at the center as a classic cross/spinner and both arms grow symmetrically
/// outward (Left -> Up -> Right, Right -> Down -> Left), turning 90 degrees at
/// the rails just like a real marquesina table!
class DominoBoardWidget extends StatelessWidget {
  const DominoBoardWidget({
    super.key,
    required this.board,
    required this.canChooseEnds,
    required this.leftMatchesSelected,
    required this.rightMatchesSelected,
    required this.onChooseEnd,
  });

  final List<PlacedTile> board;
  final bool canChooseEnds;
  final bool leftMatchesSelected;
  final bool rightMatchesSelected;
  final void Function(BoardEnd end) onChooseEnd;

  static const double _unit = 28.0;
  static const double _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const RadialGradient(
          center: Alignment.center,
          radius: 0.92,
          colors: [Color(0xFF177652), PRTheme.feltDeep, Color(0xFF0A3827)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF5A3724),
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
      child: Stack(
        children: [
          // Subtle inner gold pinstripe + Puerto Rican star emblem on the felt
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _TableFeltPainter()),
            ),
          ),
          if (board.isEmpty)
            _buildEmptyTable()
          else
            Column(
              children: [
                _buildEndsHeader(),
                Expanded(
                  child: InteractiveViewer(
                    minScale: 0.7,
                    maxScale: 2.2,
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
    );
  }

  Widget _buildEmptyTable() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.22),
              border: Border.all(
                color: PRTheme.goldAccent.withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.star_rounded,
              size: 32,
              color: PRTheme.goldAccent.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Mesa lista pa\' tirar',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'La doble seis va al centro en cruz',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 12,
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
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${board.length}/28',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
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
    final layout = _computeCrossLayout();
    final placements = layout.placements;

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
                  unitSize: _unit,
                  highlighted: p.isLatest,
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

  /// Computes 2D coordinates centered on the opening tile (`moveIndex == 0`).
  ///
  /// Right arm: EAST -> turns SOUTH at rail -> turns WEST along bottom rail.
  /// Left arm:  WEST -> turns NORTH at rail -> turns EAST along top rail.
  /// Doubles always sit perpendicular to the arm, forming the classic PR cross!
  ({
    List<_TilePlacement> placements,
    _TipSlot? leftTip,
    _TipSlot? rightTip,
  }) _computeCrossLayout() {
    final latestMove = board.length - 1;
    var rootIdx = board.indexWhere((t) => t.moveIndex == 0);
    if (rootIdx < 0) rootIdx = board.length ~/ 2;

    final root = board[rootIdx];
    final rootHoriz = !root.isDouble;
    final rootW = rootHoriz ? _unit * 2 : _unit;
    final rootH = rootHoriz ? _unit : _unit * 2;

    final rootPlacement = _TilePlacement(
      tile: root,
      cx: 0,
      cy: 0,
      width: rootW,
      height: rootH,
      isHorizontal: rootHoriz,
      firstVal: root.leftValue,
      secondVal: root.rightValue,
      isLatest: root.moveIndex == latestMove,
    );

    final placements = <_TilePlacement>[rootPlacement];

    // Rail boundaries around center (0,0) keep the cross balanced and compact.
    const maxRightX = _unit * 5.2;
    const maxLeftX = -_unit * 5.2;
    const maxBottomY = _unit * 3.8;
    const maxTopY = -_unit * 3.8;

    // 1. RIGHT ARM (growing outward from rootIdx + 1 .. board.length - 1)
    var prev = rootPlacement;
    var dir = _Dir.east;
    for (var i = rootIdx + 1; i < board.length; i++) {
      final t = board[i];
      if (dir == _Dir.east && prev.right > maxRightX) {
        dir = _Dir.south;
      } else if (dir == _Dir.south && prev.bottom > maxBottomY) {
        dir = _Dir.west;
      } else if (dir == _Dir.west && prev.left < maxLeftX) {
        dir = _Dir.north;
      }
      final next = _placeAlongRightArm(
        t,
        prev: prev,
        dir: dir,
        isLatest: t.moveIndex == latestMove,
      );
      placements.add(next);
      prev = next;
    }
    final rightTip = _tipOffset(prev, dir);

    // 2. LEFT ARM (growing outward from rootIdx - 1 .. 0)
    prev = rootPlacement;
    dir = _Dir.west;
    for (var i = rootIdx - 1; i >= 0; i--) {
      final t = board[i];
      if (dir == _Dir.west && prev.left < maxLeftX) {
        dir = _Dir.north;
      } else if (dir == _Dir.north && prev.top < maxTopY) {
        dir = _Dir.east;
      } else if (dir == _Dir.east && prev.right > maxRightX) {
        dir = _Dir.south;
      }
      final next = _placeAlongLeftArm(
        t,
        prev: prev,
        dir: dir,
        isLatest: t.moveIndex == latestMove,
      );
      placements.add(next);
      prev = next;
    }
    final leftTip = _tipOffset(prev, dir);

    return (
      placements: placements,
      leftTip: leftTip,
      rightTip: rightTip,
    );
  }

  /// For right-arm tiles, [PlacedTile.leftValue] connects to [prev],
  /// and [PlacedTile.rightValue] faces outward in [dir].
  _TilePlacement _placeAlongRightArm(
    PlacedTile t, {
    required _TilePlacement prev,
    required _Dir dir,
    required bool isLatest,
  }) {
    final alongHoriz = dir == _Dir.east || dir == _Dir.west;
    final isHoriz = t.isDouble ? !alongHoriz : alongHoriz;
    final w = isHoriz ? _unit * 2 : _unit;
    final h = isHoriz ? _unit : _unit * 2;

    late final double cx;
    late final double cy;
    late final int first;
    late final int second;

    switch (dir) {
      case _Dir.east:
        cx = prev.right + _gap + w / 2;
        cy = prev.cy;
        first = t.leftValue;
        second = t.rightValue;
      case _Dir.south:
        // Align right edge cleanly on corner turns from EAST -> SOUTH
        cx = prev.isHorizontal ? (prev.right - w / 2) : prev.cx;
        cy = prev.bottom + _gap + h / 2;
        first = t.leftValue;
        second = t.rightValue;
      case _Dir.west:
        cx = prev.left - _gap - w / 2;
        cy = !prev.isHorizontal ? (prev.bottom - h / 2) : prev.cy;
        first = t.rightValue;
        second = t.leftValue;
      case _Dir.north:
        cx = prev.isHorizontal ? (prev.left + w / 2) : prev.cx;
        cy = prev.top - _gap - h / 2;
        first = t.rightValue;
        second = t.leftValue;
    }

    return _TilePlacement(
      tile: t,
      cx: cx,
      cy: cy,
      width: w,
      height: h,
      isHorizontal: isHoriz,
      firstVal: first,
      secondVal: second,
      isLatest: isLatest,
    );
  }

  /// For left-arm tiles, [PlacedTile.rightValue] connects to [prev],
  /// and [PlacedTile.leftValue] faces outward in [dir].
  _TilePlacement _placeAlongLeftArm(
    PlacedTile t, {
    required _TilePlacement prev,
    required _Dir dir,
    required bool isLatest,
  }) {
    final alongHoriz = dir == _Dir.east || dir == _Dir.west;
    final isHoriz = t.isDouble ? !alongHoriz : alongHoriz;
    final w = isHoriz ? _unit * 2 : _unit;
    final h = isHoriz ? _unit : _unit * 2;

    late final double cx;
    late final double cy;
    late final int first;
    late final int second;

    switch (dir) {
      case _Dir.west:
        cx = prev.left - _gap - w / 2;
        cy = prev.cy;
        first = t.leftValue;
        second = t.rightValue;
      case _Dir.north:
        // Align left edge cleanly on corner turns from WEST -> NORTH
        cx = prev.isHorizontal ? (prev.left + w / 2) : prev.cx;
        cy = prev.top - _gap - h / 2;
        first = t.leftValue;
        second = t.rightValue;
      case _Dir.east:
        cx = prev.right + _gap + w / 2;
        cy = !prev.isHorizontal ? (prev.top + h / 2) : prev.cy;
        first = t.rightValue;
        second = t.leftValue;
      case _Dir.south:
        cx = prev.isHorizontal ? (prev.right - w / 2) : prev.cx;
        cy = prev.bottom + _gap + h / 2;
        first = t.rightValue;
        second = t.leftValue;
    }

    return _TilePlacement(
      tile: t,
      cx: cx,
      cy: cy,
      width: w,
      height: h,
      isHorizontal: isHoriz,
      firstVal: first,
      secondVal: second,
      isLatest: isLatest,
    );
  }

  _TipSlot _tipOffset(_TilePlacement tip, _Dir dir) {
    return switch (dir) {
      _Dir.east => _TipSlot(cx: tip.right + 28, cy: tip.cy),
      _Dir.west => _TipSlot(cx: tip.left - 28, cy: tip.cy),
      _Dir.south => _TipSlot(cx: tip.cx, cy: tip.bottom + 24),
      _Dir.north => _TipSlot(cx: tip.cx, cy: tip.top - 24),
    };
  }
}

class _TableFeltPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final insetRect = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final linePaint = Paint()
      ..color = PRTheme.goldAccent.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(insetRect, const Radius.circular(14)),
      linePaint,
    );

    // Subtle cross-axis table centerlines reminiscent of traditional PR domino tables
    final center = Offset(size.width / 2, size.height / 2);
    final crossPaint = Paint()
      ..color = PRTheme.goldAccent.withValues(alpha: 0.07)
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
    canvas.drawCircle(center, 34, linePaint..color = PRTheme.goldAccent.withValues(alpha: 0.1));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
              : Colors.black.withValues(alpha: 0.36),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                active ? Colors.white : Colors.white.withValues(alpha: 0.22),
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
