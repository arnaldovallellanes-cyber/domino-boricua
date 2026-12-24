import 'package:flutter/foundation.dart';

/// Which open end of the domino chain a tile is played on.
enum BoardEnd {
  left,
  right,
}

/// An immutable double-six domino tile.
@immutable
class DominoTile {
  const DominoTile(this.a, this.b)
      : assert(a >= 0 && a <= 6),
        assert(b >= 0 && b <= 6);

  /// First half value (0..6).
  final int a;

  /// Second half value (0..6).
  final int b;

  /// Canonical unique identifier such as "6-6" or "0-3".
  String get id {
    final low = a <= b ? a : b;
    final high = a <= b ? b : a;
    return '$low-$high';
  }

  bool get isDouble => a == b;

  bool get isDoubleSix => a == 6 && b == 6;

  bool get isDoubleBlank => a == 0 && b == 0;

  int get pipSum => a + b;

  bool matches(int value) => a == value || b == value;

  int otherEnd(int value) {
    if (a == value) return b;
    if (b == value) return a;
    throw ArgumentError('Tile $id does not match $value');
  }

  /// Generates the full standard Puerto Rican Double-6 set (28 tiles).
  static List<DominoTile> fullDoubleSixSet() {
    final tiles = <DominoTile>[];
    for (var i = 0; i <= 6; i++) {
      for (var j = i; j <= 6; j++) {
        tiles.add(DominoTile(i, j));
      }
    }
    return tiles;
  }

  Map<String, dynamic> toJson() => {'a': a, 'b': b};

  factory DominoTile.fromJson(Map<String, dynamic> json) => DominoTile(
        (json['a'] as num).toInt(),
        (json['b'] as num).toInt(),
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DominoTile && id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => '[$a|$b]';
}

/// A domino tile placed on the table with an explicit left-to-right orientation.
@immutable
class PlacedTile {
  const PlacedTile({
    required this.tile,
    required this.leftValue,
    required this.rightValue,
    required this.playedBySeat,
    required this.moveIndex,
  });

  final DominoTile tile;

  /// Value facing toward the left end of the chain.
  final int leftValue;

  /// Value facing toward the right end of the chain.
  final int rightValue;

  final int playedBySeat;
  final int moveIndex;

  bool get isDouble => tile.isDouble;

  Map<String, dynamic> toJson() => {
        'tile': tile.toJson(),
        'leftValue': leftValue,
        'rightValue': rightValue,
        'playedBySeat': playedBySeat,
        'moveIndex': moveIndex,
      };

  factory PlacedTile.fromJson(Map<String, dynamic> json) => PlacedTile(
        tile: DominoTile.fromJson(json['tile'] as Map<String, dynamic>),
        leftValue: (json['leftValue'] as num).toInt(),
        rightValue: (json['rightValue'] as num).toInt(),
        playedBySeat: (json['playedBySeat'] as num).toInt(),
        moveIndex: (json['moveIndex'] as num).toInt(),
      );
}
