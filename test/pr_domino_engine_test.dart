import 'dart:math';

import 'package:domino_pr/engine/domino_bot.dart';
import 'package:domino_pr/engine/pr_domino_engine.dart';
import 'package:domino_pr/models/domino_tile.dart';
import 'package:domino_pr/models/game_state.dart';
import 'package:domino_pr/models/pr_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PRDominoEngine — Puerto Rican Rules', () {
    test('Double-6 opens first hand and play rotates counter-clockwise', () {
      final engine = PRDominoEngine(random: Random(42));
      final lobby = engine.createLobbyState(
        rules: PRRulesConfig.clasico200(),
        hostName: 'Arnaldo',
      );
      final state = engine.startNewMatch(lobby);

      final opener = state.currentTurnSeat;
      expect(
        state.seats[opener].hand.any((t) => t.isDoubleSix),
        isTrue,
      );

      // Only 6-6 is legal on turn 1 of hand 1.
      final legal = engine.legalMovesForSeat(state, opener);
      expect(legal.length, 1);
      expect(legal.first.tile, const DominoTile(6, 6));

      final afterFirst = engine.playTile(
        state,
        seatIndex: opener,
        tile: const DominoTile(6, 6),
        end: BoardEnd.right,
      );
      expect(afterFirst.board.length, 1);
      expect(afterFirst.currentTurnSeat, (opener + 3) % 4);
    });

    test('Detects Capicú and awards +25 in Clásico 200 (+100 + premio in Ponceño 500)', () {
      final engine = PRDominoEngine(random: Random(1));
      final base = engine.createLobbyState(
        rules: PRRulesConfig.ponceno500(),
        hostName: 'Arnaldo',
      );

      // Construct active state where board ends are 3 (left) and 5 (right),
      // and Seat 0 has final non-double tile [3|5] -> Capicú!
      final playing = base.copyWith(
        phase: MatchPhase.playing,
        handNumber: 1,
        currentTurnSeat: 0,
        board: const [
          PlacedTile(
            tile: DominoTile(3, 5),
            leftValue: 3,
            rightValue: 5,
            playedBySeat: 1,
            moveIndex: 0,
          ),
        ],
        seats: [
          base.seats[0].copyWith(hand: const [DominoTile(3, 5)], tileCount: 1),
          base.seats[1].copyWith(hand: const [DominoTile(6, 4)], tileCount: 1),
          base.seats[2].copyWith(hand: const [DominoTile(2, 1)], tileCount: 1),
          base.seats[3].copyWith(hand: const [DominoTile(5, 5)], tileCount: 1),
        ],
      );

      final finished = engine.playTile(
        playing,
        seatIndex: 0,
        tile: const DominoTile(3, 5),
        end: BoardEnd.left,
      );

      expect(finished.phase, MatchPhase.handFinished);
      expect(finished.lastHandSummary, isNotNull);
      expect(finished.lastHandSummary!.finishType, HandFinishType.capicu);
      // Remaining pips: (6+4) + (2+1) + (5+5) = 23.
      // Bonuses in Ponceño 500 Hand 1: Capicú (+100) + Premio Hand 1 (+25) = 125.
      expect(finished.lastHandSummary!.pipPoints, 23);
      expect(finished.lastHandSummary!.bonusPoints, 125);
      expect(finished.teamAScore, 148);
    });

    test('Detects Chuchazo when closing with 0-0', () {
      final engine = PRDominoEngine(random: Random(2));
      final base = engine.createLobbyState(
        rules: PRRulesConfig.clasico200(),
        hostName: 'Arnaldo',
      );

      final playing = base.copyWith(
        phase: MatchPhase.playing,
        handNumber: 2,
        currentTurnSeat: 2,
        board: const [
          PlacedTile(
            tile: DominoTile(0, 4),
            leftValue: 0,
            rightValue: 4,
            playedBySeat: 3,
            moveIndex: 0,
          ),
        ],
        seats: [
          base.seats[0].copyWith(hand: const [DominoTile(1, 1)], tileCount: 1),
          base.seats[1].copyWith(hand: const [DominoTile(6, 6)], tileCount: 1),
          base.seats[2].copyWith(hand: const [DominoTile(0, 0)], tileCount: 1),
          base.seats[3].copyWith(hand: const [DominoTile(2, 3)], tileCount: 1),
        ],
      );

      final finished = engine.playTile(
        playing,
        seatIndex: 2,
        tile: const DominoTile(0, 0),
        end: BoardEnd.left,
      );

      expect(finished.lastHandSummary!.finishType, HandFinishType.chuchazo);
      // Remaining pips: 2 + 12 + 5 = 19. Chuchazo bonus in Clásico 200 = 25.
      expect(finished.teamAScore, 44);
    });

    test('Awards Pase Corrido (+25) when all 3 other players pass consecutively', () {
      final engine = PRDominoEngine(random: Random(3));
      final base = engine.createLobbyState(
        rules: PRRulesConfig.clasico200(),
        hostName: 'Arnaldo',
      );

      // Seat 0 just played a tile leaving ends 6 and 6; seats 3, 2, 1 cannot play,
      // while Seat 0 still holds [6|1] so Seat 0 gets Pase Corrido!
      var state = base.copyWith(
        phase: MatchPhase.playing,
        handNumber: 1,
        currentTurnSeat: 3,
        lastPlaySeat: 0,
        consecutivePasses: 0,
        board: const [
          PlacedTile(
            tile: DominoTile(6, 6),
            leftValue: 6,
            rightValue: 6,
            playedBySeat: 0,
            moveIndex: 0,
          ),
        ],
        seats: [
          base.seats[0].copyWith(hand: const [DominoTile(6, 1)], tileCount: 1),
          base.seats[1].copyWith(hand: const [DominoTile(2, 3)], tileCount: 1),
          base.seats[2].copyWith(hand: const [DominoTile(1, 4)], tileCount: 1),
          base.seats[3].copyWith(hand: const [DominoTile(0, 5)], tileCount: 1),
        ],
      );

      state = engine.passTurn(state, seatIndex: 3);
      expect(state.currentTurnSeat, 2);
      state = engine.passTurn(state, seatIndex: 2);
      expect(state.currentTurnSeat, 1);
      state = engine.passTurn(state, seatIndex: 1);

      expect(state.currentTurnSeat, 0);
      expect(state.teamAScore, 25);
      expect(state.lastEvent?.title, contains('PASE CORRIDO'));
    });

    test('Resolves Tranque to team with fewer pips and detects Tranque tie', () {
      final engine = PRDominoEngine(random: Random(4));
      final base = engine.createLobbyState(
        rules: PRRulesConfig.clasico200(),
        hostName: 'Arnaldo',
      );

      // Nobody holds a 6 -> 3 passes leading back to Seat 0 who also has no 6 -> immediate Tranque!
      var state = base.copyWith(
        phase: MatchPhase.playing,
        handNumber: 1,
        currentTurnSeat: 3,
        lastPlaySeat: 0,
        board: const [
          PlacedTile(
            tile: DominoTile(6, 6),
            leftValue: 6,
            rightValue: 6,
            playedBySeat: 0,
            moveIndex: 0,
          ),
        ],
        seats: [
          // Team A pips: (1+1) + (0+2) = 4
          base.seats[0].copyWith(hand: const [DominoTile(1, 1)], tileCount: 1),
          // Team B pips: (4+5) + (3+4) = 16
          base.seats[1].copyWith(hand: const [DominoTile(4, 5)], tileCount: 1),
          base.seats[2].copyWith(hand: const [DominoTile(0, 2)], tileCount: 1),
          base.seats[3].copyWith(hand: const [DominoTile(3, 4)], tileCount: 1),
        ],
      );

      state = engine.passTurn(state, seatIndex: 3);
      state = engine.passTurn(state, seatIndex: 2);
      state = engine.passTurn(state, seatIndex: 1);

      expect(state.phase, MatchPhase.handFinished);
      expect(state.lastHandSummary!.finishType, HandFinishType.tranque);
      expect(state.lastHandSummary!.winningTeam, 0);
      // All remaining pips on table: 4 + 16 = 20
      expect(state.teamAScore, 20);
    });

    test('Redacts other players hands during active play via viewForSeat', () {
      final engine = PRDominoEngine(random: Random(9));
      final lobby = engine.createLobbyState(
        rules: PRRulesConfig.clasico200(),
        hostName: 'Arnaldo',
      );
      final state = engine.startNewMatch(lobby);
      final viewSeat2 = state.viewForSeat(2);

      expect(viewSeat2.seats[2].hand.length, 7);
      expect(viewSeat2.seats[0].hand, isEmpty);
      expect(viewSeat2.seats[0].tileCount, 7);
      expect(viewSeat2.seats[1].hand, isEmpty);
      expect(viewSeat2.seats[3].hand, isEmpty);
    });

    test('Full bot match plays cleanly to 200 points without stalling', () {
      final engine = PRDominoEngine(random: Random(2026));
      const bot = DominoBot();
      var state = engine.startNewMatch(
        engine.createLobbyState(
          rules: PRRulesConfig.clasico200(),
          hostName: 'Bot Sur',
        ),
      );

      var safetySteps = 0;
      while (state.phase != MatchPhase.matchFinished && safetySteps < 2000) {
        safetySteps++;
        if (state.phase == MatchPhase.handFinished) {
          state = engine.dealNextHand(state);
          continue;
        }
        final seat = state.currentTurnSeat;
        final move = bot.chooseMove(engine, state, seat);
        if (move != null) {
          state = engine.playTile(
            state,
            seatIndex: seat,
            tile: move.tile,
            end: move.end,
          );
        } else {
          state = engine.passTurn(state, seatIndex: seat);
        }
      }

      expect(state.phase, MatchPhase.matchFinished);
      expect(state.matchWinnerTeam, isNotNull);
      expect(
        max(state.teamAScore, state.teamBScore),
        greaterThanOrEqualTo(200),
      );
      expect(state.history, isNotEmpty);
    });
  });
}
