import 'dart:math';

import 'package:domino_pr/engine/domino_bot.dart';
import 'package:domino_pr/engine/pr_domino_engine.dart';
import 'package:domino_pr/models/domino_tile.dart';
import 'package:domino_pr/models/game_state.dart';
import 'package:domino_pr/models/pr_rules.dart';
import 'package:domino_pr/ui/widgets/domino_board_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void _assertZeroOverlaps(List<PlacedTile> board, String label) {
  final layout = DominoBoardLayout.compute(board);
  final placements = layout.placements;
  expect(placements.length, board.length, reason: '$label tile count mismatch');

  for (var i = 0; i < placements.length; i++) {
    for (var j = i + 1; j < placements.length; j++) {
      final a = placements[i].rect;
      final b = placements[j].rect;
      expect(
        a.overlaps(b),
        isFalse,
        reason:
            '$label: Tile #${placements[i].tile.moveIndex} ($a) collided with '
            'Tile #${placements[j].tile.moveIndex} ($b)',
      );
    }
  }
}

void main() {
  group('DominoBoardLayout — Zero Collision Guarantee', () {
    test('Zero overlaps across 200 full simulated Puerto Rican hands', () {
      const bot = DominoBot();

      for (var seed = 1; seed <= 200; seed++) {
        final engine = PRDominoEngine(random: Random(seed));
        var state = engine.startNewMatch(
          engine.createLobbyState(
            rules: PRRulesConfig.clasico200(),
            hostName: 'Test',
          ),
        );

        var steps = 0;
        while (state.phase == MatchPhase.playing && steps < 60) {
          steps++;
          final seat = state.currentTurnSeat;
          final move = bot.chooseMove(engine, state, seat);
          if (move != null) {
            state = engine.playTile(
              state,
              seatIndex: seat,
              tile: move.tile,
              end: move.end,
            );
            _assertZeroOverlaps(state.board, 'seed=$seed move=${state.moveCount}');
          } else {
            state = engine.passTurn(state, seatIndex: seat);
          }
        }
      }
    });

    test('Zero overlaps when all 28 tiles extend on the RIGHT arm only (including all 7 doubles)', () {
      final board = <PlacedTile>[
        const PlacedTile(
          tile: DominoTile(6, 6),
          leftValue: 6,
          rightValue: 6,
          playedBySeat: 0,
          moveIndex: 0,
        ),
      ];
      // Build a 28-tile synthetic chain alternating doubles and non-doubles rightwards.
      for (var i = 1; i < 28; i++) {
        final isDbl = i % 4 == 0;
        final prevVal = board.last.rightValue;
        final nextVal = isDbl ? prevVal : (prevVal + 1) % 7;
        board.add(
          PlacedTile(
            tile: DominoTile(prevVal, nextVal),
            leftValue: prevVal,
            rightValue: nextVal,
            playedBySeat: i % 4,
            moveIndex: i,
          ),
        );
      }
      _assertZeroOverlaps(board, '28-tile all-right stress test');
    });

    test('Zero overlaps when all 28 tiles extend on the LEFT arm only (including all 7 doubles)', () {
      final board = <PlacedTile>[
        const PlacedTile(
          tile: DominoTile(6, 6),
          leftValue: 6,
          rightValue: 6,
          playedBySeat: 0,
          moveIndex: 0,
        ),
      ];
      for (var i = 1; i < 28; i++) {
        final isDbl = i % 4 == 0;
        final prevVal = board.first.leftValue;
        final nextVal = isDbl ? prevVal : (prevVal + 1) % 7;
        board.insert(
          0,
          PlacedTile(
            tile: DominoTile(nextVal, prevVal),
            leftValue: nextVal,
            rightValue: prevVal,
            playedBySeat: i % 4,
            moveIndex: i,
          ),
        );
      }
      _assertZeroOverlaps(board, '28-tile all-left stress test');
    });
  });
}
