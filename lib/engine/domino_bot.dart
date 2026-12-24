import '../models/domino_tile.dart';
import '../models/game_state.dart';
import 'pr_domino_engine.dart';

/// Strategic AI for Puerto Rican partnership dominoes.
///
/// Heuristics:
/// 1. Immediately play Capicú or Chuchazo when down to 1 tile.
/// 2.shed high-pip doubles early so we aren't caught heavy in a tranque.
/// 3. Favor suits where this bot holds multiple tiles (control of the board).
/// 4. Keep variety of suits open and avoid killing the suit our partner opened.
class DominoBot {
  const DominoBot();

  /// Picks the best legal move for [seatIndex], or null if the bot must pass.
  ValidMove? chooseMove(
    PRDominoEngine engine,
    DominoGameState state,
    int seatIndex,
  ) {
    final legalMoves = engine.legalMovesForSeat(state, seatIndex);
    if (legalMoves.isEmpty) return null;
    if (legalMoves.length == 1) return legalMoves.first;

    final hand = state.seats[seatIndex].hand;
    final suitCounts = List<int>.filled(7, 0);
    for (final tile in hand) {
      suitCounts[tile.a]++;
      if (tile.b != tile.a) {
        suitCounts[tile.b]++;
      }
    }

    final partnerSeat = (seatIndex + 2) % 4;
    final partnerSuits = <int>{};
    for (final placed in state.board) {
      if (placed.playedBySeat == partnerSeat) {
        partnerSuits.add(placed.leftValue);
        partnerSuits.add(placed.rightValue);
      }
    }

    ValidMove bestMove = legalMoves.first;
    var bestScore = -100000.0;

    for (final move in legalMoves) {
      var score = 0.0;
      final tile = move.tile;

      // Shed heavier pips first to reduce tranque risk.
      score += tile.pipSum * 2.4;

      // Strongly prefer shedding doubles before getting trapped with them.
      if (tile.isDouble) {
        score += 12.0 + tile.a * 1.5;
      }

      if (state.board.isNotEmpty) {
        final leftEnd = state.leftEnd!;
        final rightEnd = state.rightEnd!;
        final targetEndValue = move.end == BoardEnd.left ? leftEnd : rightEnd;
        final newOpenEnd = tile.otherEnd(targetEndValue);
        final otherOpenEnd = move.end == BoardEnd.left ? rightEnd : leftEnd;

        // Prefer leaving open an end we have strong follow-up for.
        score += suitCounts[newOpenEnd] * 4.5;

        // Bonus for keeping a partner's preferred suit open.
        if (partnerSuits.contains(newOpenEnd)) {
          score += 3.0;
        }
        if (partnerSuits.contains(otherOpenEnd)) {
          score += 2.0;
        }

        // If 2 tiles left, try to set up a Capicú on the final move!
        if (hand.length == 2) {
          final remaining = hand.firstWhere((t) => t != tile);
          if (!remaining.isDouble &&
              remaining.matches(newOpenEnd) &&
              remaining.matches(otherOpenEnd)) {
            score += 60.0;
          } else if (remaining.isDoubleBlank &&
              (newOpenEnd == 0 || otherOpenEnd == 0)) {
            score += 55.0;
          }
        }
      } else {
        // Opening a subsequent hand: lead from our strongest suit with good weight.
        score += (suitCounts[tile.a] + suitCounts[tile.b]) * 3.0;
      }

      if (score > bestScore) {
        bestScore = score;
        bestMove = move;
      }
    }

    return bestMove;
  }
}
