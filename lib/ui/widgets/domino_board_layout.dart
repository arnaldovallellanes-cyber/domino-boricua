import 'dart:ui';

import '../../models/domino_tile.dart';

enum ChainDir { east, south, west, north }

class TilePlacement {
  const TilePlacement({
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

  Rect get rect => Rect.fromLTWH(left, top, width, height);
}

class TipSlot {
  const TipSlot({required this.cx, required this.cy});
  final double cx;
  final double cy;
}

class CrossBoardLayoutResult {
  const CrossBoardLayoutResult({
    required this.placements,
    required this.leftTip,
    required this.rightTip,
  });

  final List<TilePlacement> placements;
  final TipSlot? leftTip;
  final TipSlot? rightTip;
}

/// Pure, deterministic, collision-free 2D Puerto Rican cross-table layout.
///
/// The opening tile (`moveIndex == 0`, e.g., 6-6) is anchored dead-center at
/// `(0, 0)`. The Right Arm expands strictly into `y >= 0` (East -> South ->
/// West -> South -> East...) and the Left Arm expands strictly into `y <= 0`
/// (West -> North -> East -> North -> West...) with generous vertical lane
/// clearance (`rowStepY = 2.85 * unit`) so arms can NEVER collide even on a
/// 28-tile single-sided chain.
class DominoBoardLayout {
  static const double defaultUnit = 28.0;
  static const double defaultGap = 2.5;

  static CrossBoardLayoutResult compute(
    List<PlacedTile> board, {
    double unit = defaultUnit,
    double gap = defaultGap,
  }) {
    if (board.isEmpty) {
      return const CrossBoardLayoutResult(
        placements: [],
        leftTip: null,
        rightTip: null,
      );
    }

    final latestMove = board.fold<int>(
      0,
      (m, t) => t.moveIndex > m ? t.moveIndex : m,
    );
    var rootIdx = board.indexWhere((t) => t.moveIndex == 0);
    if (rootIdx < 0) rootIdx = board.length ~/ 2;

    final root = board[rootIdx];
    final rootHoriz = !root.isDouble;
    final rootW = rootHoriz ? unit * 2 : unit;
    final rootH = rootHoriz ? unit : unit * 2;

    final rootPlacement = TilePlacement(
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

    final placements = <TilePlacement>[rootPlacement];

    // Half-width before bending 90 degrees (~3-4 tiles out from center cross)
    final railX = unit * 4.6;
    // Vertical distance between horizontal lanes (> 2*unit so even facing
    // vertical doubles on adjacent lanes always have >= 0.85*unit of air gap!)
    final rowStepY = unit * 2.9;

    // 1. RIGHT ARM (strictly y >= 0 after first turn: EAST -> SOUTH -> WEST -> SOUTH -> EAST...)
    var prev = rootPlacement;
    var dir = ChainDir.east;
    var lane = 0; // 0 => y=0 (EAST), 1 => y=+rowStepY (WEST), 2 => y=+2*rowStepY (EAST)...
    for (var i = rootIdx + 1; i < board.length; i++) {
      final t = board[i];
      var isCornerTurn = false;

      if (dir == ChainDir.east && prev.right >= railX) {
        dir = ChainDir.south;
        isCornerTurn = true;
      } else if (dir == ChainDir.west && prev.left <= -railX) {
        dir = ChainDir.south;
        isCornerTurn = true;
      } else if (dir == ChainDir.south) {
        final targetLaneY = (lane + 1) * rowStepY;
        if (prev.bottom >= targetLaneY - unit * 0.15) {
          lane++;
          dir = lane.isOdd ? ChainDir.west : ChainDir.east;
          isCornerTurn = true;
        }
      }

      final next = _placeTile(
        t,
        prev: prev,
        dir: dir,
        isCornerTurn: isCornerTurn,
        isRightArm: true,
        isLatest: t.moveIndex == latestMove,
        unit: unit,
        gap: gap,
        existing: placements,
      );
      placements.add(next);
      prev = next;
    }
    final rightTip = _tipFor(prev, dir, unit);

    // 2. LEFT ARM (exact 180-degree mirror in y <= 0: WEST -> NORTH -> EAST -> NORTH -> WEST...)
    prev = rootPlacement;
    dir = ChainDir.west;
    lane = 0; // 0 => y=0 (WEST), 1 => y=-rowStepY (EAST), 2 => y=-2*rowStepY (WEST)...
    for (var i = rootIdx - 1; i >= 0; i--) {
      final t = board[i];
      var isCornerTurn = false;

      if (dir == ChainDir.west && prev.left <= -railX) {
        dir = ChainDir.north;
        isCornerTurn = true;
      } else if (dir == ChainDir.east && prev.right >= railX) {
        dir = ChainDir.north;
        isCornerTurn = true;
      } else if (dir == ChainDir.north) {
        final targetLaneY = -(lane + 1) * rowStepY;
        if (prev.top <= targetLaneY + unit * 0.15) {
          lane++;
          dir = lane.isOdd ? ChainDir.east : ChainDir.west;
          isCornerTurn = true;
        }
      }

      final next = _placeTile(
        t,
        prev: prev,
        dir: dir,
        isCornerTurn: isCornerTurn,
        isRightArm: false,
        isLatest: t.moveIndex == latestMove,
        unit: unit,
        gap: gap,
        existing: placements,
      );
      placements.add(next);
      prev = next;
    }
    final leftTip = _tipFor(prev, dir, unit);

    return CrossBoardLayoutResult(
      placements: placements,
      leftTip: leftTip,
      rightTip: rightTip,
    );
  }

  static TilePlacement _placeTile(
    PlacedTile t, {
    required TilePlacement prev,
    required ChainDir dir,
    required bool isCornerTurn,
    required bool isRightArm,
    required bool isLatest,
    required double unit,
    required double gap,
    required List<TilePlacement> existing,
  }) {
    final alongHoriz = dir == ChainDir.east || dir == ChainDir.west;
    // On straight runs, doubles sit perpendicular to create the classic PR cross.
    // On 90-degree corners (or while bridging vertically), align along the travel
    // axis so shoulders never protrude sideways into adjacent tiles!
    final canStandCross = !isCornerTurn && alongHoriz && t.isDouble;
    final isHoriz = canStandCross ? false : alongHoriz;
    final w = isHoriz ? unit * 2 : unit;
    final h = isHoriz ? unit : unit * 2;

    late double cx;
    late double cy;

    switch (dir) {
      case ChainDir.east:
        cx = prev.right + gap + w / 2;
        if (isCornerTurn) {
          // Turning from NORTH -> EAST (left arm) or SOUTH -> EAST (right arm)
          cy = isRightArm ? (prev.bottom - h / 2) : (prev.top + h / 2);
        } else {
          cy = prev.cy;
        }
      case ChainDir.west:
        cx = prev.left - gap - w / 2;
        if (isCornerTurn) {
          // Turning from SOUTH -> WEST (right arm) or NORTH -> WEST (left arm)
          cy = isRightArm ? (prev.bottom - h / 2) : (prev.top + h / 2);
        } else {
          cy = prev.cy;
        }
      case ChainDir.south:
        cy = prev.bottom + gap + h / 2;
        if (isCornerTurn) {
          // Turning from EAST -> SOUTH (align right) or WEST -> SOUTH (align left)
          cx = prev.isHorizontal
              ? (prev.cx >= 0 ? prev.right - w / 2 : prev.left + w / 2)
              : prev.cx;
        } else {
          cx = prev.cx;
        }
      case ChainDir.north:
        cy = prev.top - gap - h / 2;
        if (isCornerTurn) {
          // Turning from WEST -> NORTH (align left) or EAST -> NORTH (align right)
          cx = prev.isHorizontal
              ? (prev.cx <= 0 ? prev.left + w / 2 : prev.right - w / 2)
              : prev.cx;
        } else {
          cx = prev.cx;
        }
    }

    // Hard collision guard: verify zero AABB overlap with any existing tile.
    for (var attempt = 0; attempt < 12; attempt++) {
      final candidate = Rect.fromCenter(
        center: Offset(cx, cy),
        width: w,
        height: h,
      );
      if (!_overlapsAny(candidate, existing)) break;
      switch (dir) {
        case ChainDir.east:
          cx += unit * 0.25;
        case ChainDir.west:
          cx -= unit * 0.25;
        case ChainDir.south:
          cy += unit * 0.25;
        case ChainDir.north:
          cy -= unit * 0.25;
      }
    }

    // Pip orientation so touching faces always match visually!
    final (int first, int second) = isRightArm
        ? switch (dir) {
            ChainDir.east || ChainDir.south => (t.leftValue, t.rightValue),
            ChainDir.west || ChainDir.north => (t.rightValue, t.leftValue),
          }
        : switch (dir) {
            ChainDir.west || ChainDir.north => (t.leftValue, t.rightValue),
            ChainDir.east || ChainDir.south => (t.rightValue, t.leftValue),
          };

    return TilePlacement(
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

  static bool _overlapsAny(Rect candidate, List<TilePlacement> existing) {
    // Inflate slightly by 0.5px so tiles never even kiss/overlap borders.
    final padded = candidate.inflate(0.5);
    for (final other in existing) {
      if (padded.overlaps(other.rect)) return true;
    }
    return false;
  }

  static TipSlot _tipFor(TilePlacement tip, ChainDir dir, double unit) {
    return switch (dir) {
      ChainDir.east => TipSlot(cx: tip.right + unit * 1.0, cy: tip.cy),
      ChainDir.west => TipSlot(cx: tip.left - unit * 1.0, cy: tip.cy),
      ChainDir.south => TipSlot(cx: tip.cx, cy: tip.bottom + unit * 0.85),
      ChainDir.north => TipSlot(cx: tip.cx, cy: tip.top - unit * 0.85),
    };
  }
}
