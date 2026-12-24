import 'dart:math';

import '../models/domino_tile.dart';
import '../models/game_state.dart';
import '../models/pr_rules.dart';

class ValidMove {
  const ValidMove({
    required this.tile,
    required this.end,
  });

  final DominoTile tile;
  final BoardEnd end;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidMove && tile == other.tile && end == other.end;

  @override
  int get hashCode => Object.hash(tile, end);
}

/// Authoritative Puerto Rican Dominoes (Double-6, 2 vs 2) game engine.
///
/// Pure state transitions make this identical across Solo Offline, Android Host,
/// iPhone Host, and unit tests.
class PRDominoEngine {
  PRDominoEngine({Random? random}) : _random = random ?? Random();

  final Random _random;
  int _eventCounter = 1;

  int _nextEventId() => _eventCounter++;

  /// Builds an initial lobby state with 4 seats (Sur/Norte = Team A, Oeste/Este = Team B).
  DominoGameState createLobbyState({
    required PRRulesConfig rules,
    required String hostName,
    String teamAName = 'Nosotros',
    String teamBName = 'Ellos',
  }) {
    return DominoGameState(
      rules: rules,
      phase: MatchPhase.lobby,
      seats: [
        PlayerSeat(
          seatIndex: 0,
          name: hostName,
          isBot: false,
          isConnected: true,
          hand: const [],
          tileCount: 0,
        ),
        const PlayerSeat(
          seatIndex: 1,
          name: 'Don Cheo (Bot)',
          isBot: true,
          isConnected: true,
          hand: [],
          tileCount: 0,
        ),
        const PlayerSeat(
          seatIndex: 2,
          name: 'Tití Mari (Bot)',
          isBot: true,
          isConnected: true,
          hand: [],
          tileCount: 0,
        ),
        const PlayerSeat(
          seatIndex: 3,
          name: 'Papo (Bot)',
          isBot: true,
          isConnected: true,
          hand: [],
          tileCount: 0,
        ),
      ],
      board: const [],
      currentTurnSeat: 0,
      handNumber: 0,
      moveCount: 0,
      consecutivePasses: 0,
      lastPlaySeat: null,
      firstPassAwardedThisHand: false,
      teamAScore: 0,
      teamBScore: 0,
      teamAName: teamAName,
      teamBName: teamBName,
      history: const [],
      currentHandBonuses: const [],
    );
  }

  /// Starts a brand-new match from scratch (resets scores and history).
  DominoGameState startNewMatch(
    DominoGameState state, {
    List<DominoTile>? predeterminedDeck,
  }) {
    final reset = state.copyWith(
      teamAScore: 0,
      teamBScore: 0,
      handNumber: 0,
      history: const [],
      currentHandBonuses: const [],
      clearLastHandSummary: true,
      clearMatchWinnerTeam: true,
      nextHandOpenerSeat: null,
    );
    return dealNextHand(reset, predeterminedDeck: predeterminedDeck);
  }

  /// Deals 7 tiles to each of the 4 players and determines who opens.
  DominoGameState dealNextHand(
    DominoGameState state, {
    List<DominoTile>? predeterminedDeck,
  }) {
    final deck = predeterminedDeck != null
        ? List<DominoTile>.from(predeterminedDeck)
        : (DominoTile.fullDoubleSixSet()..shuffle(_random));

    if (deck.length != 28) {
      throw ArgumentError('Double-6 deck must contain exactly 28 tiles');
    }

    final nextHandNumber = state.handNumber + 1;
    final updatedSeats = <PlayerSeat>[];
    var doubleSixHolder = 0;

    for (var seat = 0; seat < 4; seat++) {
      final hand = deck.sublist(seat * 7, (seat + 1) * 7)
        ..sort((x, y) {
          final cmp = y.pipSum.compareTo(x.pipSum);
          return cmp != 0 ? cmp : y.b.compareTo(x.b);
        });
      if (hand.any((t) => t.isDoubleSix)) {
        doubleSixHolder = seat;
      }
      updatedSeats.add(
        state.seats[seat].copyWith(
          hand: hand,
          tileCount: hand.length,
        ),
      );
    }

    final opener = (nextHandNumber == 1 && state.rules.doubleSixOpensFirstHand)
        ? doubleSixHolder
        : (state.nextHandOpenerSeat ?? doubleSixHolder);

    final openerName = updatedSeats[opener].name;
    final openSubtitle =
        (nextHandNumber == 1 && state.rules.doubleSixOpensFirstHand)
            ? '$openerName sale con la doble seis (6-6)'
            : '$openerName abre la mano #$nextHandNumber';

    return state.copyWith(
      phase: MatchPhase.playing,
      seats: updatedSeats,
      board: const [],
      currentTurnSeat: opener,
      handNumber: nextHandNumber,
      moveCount: 0,
      consecutivePasses: 0,
      clearLastPlaySeat: true,
      firstPassAwardedThisHand: false,
      currentHandBonuses: const [],
      clearLastHandSummary: true,
      lastEvent: TableEvent(
        id: _nextEventId(),
        title: 'Mano #$nextHandNumber',
        subtitle: openSubtitle,
      ),
    );
  }

  /// Returns all legal moves for [seatIndex] given the current [state].
  List<ValidMove> legalMovesForSeat(DominoGameState state, int seatIndex) {
    if (state.phase != MatchPhase.playing ||
        state.currentTurnSeat != seatIndex) {
      return const [];
    }

    final hand = state.seats[seatIndex].hand;
    if (hand.isEmpty) return const [];

    if (state.board.isEmpty) {
      if (state.handNumber == 1 && state.rules.doubleSixOpensFirstHand) {
        final doubleSix = hand.where((t) => t.isDoubleSix);
        if (doubleSix.isNotEmpty) {
          return [ValidMove(tile: doubleSix.first, end: BoardEnd.right)];
        }
      }
      return [
        for (final tile in hand) ValidMove(tile: tile, end: BoardEnd.right),
      ];
    }

    final leftEnd = state.leftEnd!;
    final rightEnd = state.rightEnd!;
    final moves = <ValidMove>[];

    for (final tile in hand) {
      final matchesLeft = tile.matches(leftEnd);
      final matchesRight = tile.matches(rightEnd);
      if (matchesLeft) {
        moves.add(ValidMove(tile: tile, end: BoardEnd.left));
      }
      if (matchesRight) {
        // Always include right end too so the player can choose sides (and see Capicú).
        moves.add(ValidMove(tile: tile, end: BoardEnd.right));
      }
    }
    return moves;
  }

  /// Returns true if [tile] can be placed on both open ends of a non-empty board.
  bool canPlayOnBothEnds(DominoGameState state, DominoTile tile) {
    if (state.board.isEmpty) return false;
    return tile.matches(state.leftEnd!) && tile.matches(state.rightEnd!);
  }

  /// Executes a tile placement by [seatIndex]. Throws [StateError] if illegal.
  DominoGameState playTile(
    DominoGameState state, {
    required int seatIndex,
    required DominoTile tile,
    required BoardEnd end,
  }) {
    if (state.phase != MatchPhase.playing) {
      throw StateError('No se puede jugar fuera de una mano activa.');
    }
    if (state.currentTurnSeat != seatIndex) {
      throw StateError('No es el turno del asiento $seatIndex.');
    }

    final legal = legalMovesForSeat(state, seatIndex);
    final chosenEnd = state.board.isEmpty ? BoardEnd.right : end;
    final isAllowed = legal.any((m) => m.tile == tile && m.end == chosenEnd);
    if (!isAllowed) {
      throw StateError('Jugada ilegal: $tile en $chosenEnd.');
    }

    final seat = state.seats[seatIndex];
    final newHand = List<DominoTile>.from(seat.hand)..remove(tile);
    final isWinningTile = newHand.isEmpty;

    // Detect authentic Puerto Rican special finishes BEFORE placing the tile.
    final boardNotEmpty = state.board.isNotEmpty;
    final isChuchazo = isWinningTile && boardNotEmpty && tile.isDoubleBlank;
    final isCapicu = isWinningTile &&
        boardNotEmpty &&
        !tile.isDouble &&
        tile.matches(state.leftEnd!) &&
        tile.matches(state.rightEnd!);

    // Place tile on the chain with exact left/right pip orientation.
    final newBoard = List<PlacedTile>.from(state.board);
    final moveIndex = state.moveCount;
    if (newBoard.isEmpty) {
      newBoard.add(
        PlacedTile(
          tile: tile,
          leftValue: tile.a,
          rightValue: tile.b,
          playedBySeat: seatIndex,
          moveIndex: moveIndex,
        ),
      );
    } else if (chosenEnd == BoardEnd.left) {
      final openLeft = newBoard.first.leftValue;
      newBoard.insert(
        0,
        PlacedTile(
          tile: tile,
          leftValue: tile.otherEnd(openLeft),
          rightValue: openLeft,
          playedBySeat: seatIndex,
          moveIndex: moveIndex,
        ),
      );
    } else {
      final openRight = newBoard.last.rightValue;
      newBoard.add(
        PlacedTile(
          tile: tile,
          leftValue: openRight,
          rightValue: tile.otherEnd(openRight),
          playedBySeat: seatIndex,
          moveIndex: moveIndex,
        ),
      );
    }

    final updatedSeats = [
      for (final s in state.seats)
        s.seatIndex == seatIndex
            ? s.copyWith(hand: newHand, tileCount: newHand.length)
            : s,
    ];

    if (isWinningTile) {
      return _finishByDomino(
        state.copyWith(
          seats: updatedSeats,
          board: newBoard,
          moveCount: moveIndex + 1,
          consecutivePasses: 0,
          lastPlaySeat: seatIndex,
        ),
        winningSeat: seatIndex,
        isCapicu: isCapicu,
        isChuchazo: isChuchazo,
      );
    }

    final nextSeat = nextSeatCounterClockwise(seatIndex);
    return state.copyWith(
      seats: updatedSeats,
      board: newBoard,
      currentTurnSeat: nextSeat,
      moveCount: moveIndex + 1,
      consecutivePasses: 0,
      lastPlaySeat: seatIndex,
      lastEvent: TableEvent(
        id: _nextEventId(),
        title: '${seat.name} jugó ${tile.a}-${tile.b}',
        subtitle: 'Turno de ${updatedSeats[nextSeat].name}',
      ),
    );
  }

  /// Passes the turn for [seatIndex] when they have no legal move.
  /// Handles Puerto Rico's Primer Pase, Pase Corrido (+25), and Tranque.
  DominoGameState passTurn(DominoGameState state, {required int seatIndex}) {
    if (state.phase != MatchPhase.playing) {
      throw StateError('No se puede pasar fuera de una mano activa.');
    }
    if (state.currentTurnSeat != seatIndex) {
      throw StateError('No es el turno del asiento $seatIndex.');
    }
    if (legalMovesForSeat(state, seatIndex).isNotEmpty) {
      throw StateError('No puedes pasar cuando tienes ficha jugable.');
    }

    final passingSeat = state.seats[seatIndex];
    final newPasses = state.consecutivePasses + 1;
    var teamAScore = state.teamAScore;
    var teamBScore = state.teamBScore;
    var firstPassAwarded = state.firstPassAwardedThisHand;
    final bonuses = List<BonusEntry>.from(state.currentHandBonuses);
    TableEvent event = TableEvent(
      id: _nextEventId(),
      title: '¡PASO! — ${passingSeat.name}',
      subtitle: 'No tiene fichas jugables',
    );

    // Optional Puerto Rico rule: First pass of the hand awards bonus to the
    // team that forced the pass.
    if (!firstPassAwarded &&
        state.rules.firstPassBonus > 0 &&
        state.lastPlaySeat != null) {
      final forcerSeat = state.lastPlaySeat!;
      final forcerTeam = teamForSeat(forcerSeat);
      firstPassAwarded = true;
      if (forcerTeam == 0) {
        teamAScore += state.rules.firstPassBonus;
      } else {
        teamBScore += state.rules.firstPassBonus;
      }
      bonuses.add(
        BonusEntry(
          teamIndex: forcerTeam,
          label: 'Primer Pase',
          points: state.rules.firstPassBonus,
          bySeat: forcerSeat,
        ),
      );
      event = TableEvent(
        id: _nextEventId(),
        title: '¡PRIMER PASE! +${state.rules.firstPassBonus}',
        subtitle:
            '${passingSeat.name} pasó · Puntos para ${state.teamName(forcerTeam)}',
        isHighlight: true,
      );
    }

    // 4 consecutive passes => Tranque!
    if (newPasses >= 4) {
      return _finishByTranque(
        state.copyWith(
          consecutivePasses: newPasses,
          teamAScore: teamAScore,
          teamBScore: teamBScore,
          firstPassAwardedThisHand: firstPassAwarded,
          currentHandBonuses: bonuses,
        ),
      );
    }

    final nextSeat = nextSeatCounterClockwise(seatIndex);
    var nextState = state.copyWith(
      currentTurnSeat: nextSeat,
      consecutivePasses: newPasses,
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      firstPassAwardedThisHand: firstPassAwarded,
      currentHandBonuses: bonuses,
      lastEvent: event,
    );

    // Check if the pass came full circle back to the player who laid the last
    // tile (3 consecutive passes).
    if (newPasses == 3 && state.lastPlaySeat == nextSeat) {
      final canNextPlay = legalMovesForSeat(nextState, nextSeat).isNotEmpty;
      if (!canNextPlay) {
        // Nobody on the table can play — immediate Tranque!
        return _finishByTranque(nextState.copyWith(consecutivePasses: 4));
      }

      // Authentic PR ¡PASE CORRIDO! — all 3 other players passed and the same
      // player plays again!
      if (state.rules.paseCorridoBonus > 0) {
        final winnerTeam = teamForSeat(nextSeat);
        if (winnerTeam == 0) {
          teamAScore += state.rules.paseCorridoBonus;
        } else {
          teamBScore += state.rules.paseCorridoBonus;
        }
        bonuses.add(
          BonusEntry(
            teamIndex: winnerTeam,
            label: 'Pase Corrido',
            points: state.rules.paseCorridoBonus,
            bySeat: nextSeat,
          ),
        );
        nextState = nextState.copyWith(
          teamAScore: teamAScore,
          teamBScore: teamBScore,
          currentHandBonuses: bonuses,
          lastEvent: TableEvent(
            id: _nextEventId(),
            title: '¡PASE CORRIDO! +${state.rules.paseCorridoBonus}',
            subtitle:
                '${state.seats[nextSeat].name} dio pase a los 3 · ${state.teamName(winnerTeam)}',
            isHighlight: true,
          ),
        );

        // If the live Pase Corrido bonus already reached the target score,
        // the team wins the match immediately ("¡Ganaron por pase!").
        final wonMatch = (winnerTeam == 0 && teamAScore >= state.rules.targetScore) ||
            (winnerTeam == 1 && teamBScore >= state.rules.targetScore);
        if (wonMatch) {
          final teamAPips = _teamRemainingPips(nextState.seats, 0);
          final teamBPips = _teamRemainingPips(nextState.seats, 1);
          final summary = HandSummary(
            handNumber: nextState.handNumber,
            finishType: HandFinishType.domino,
            winningTeam: winnerTeam,
            winningSeat: nextSeat,
            pipPoints: 0,
            bonusPoints: bonuses
                .where((b) => b.teamIndex == winnerTeam)
                .fold(0, (s, b) => s + b.points),
            bonuses: bonuses,
            teamAPipsLeft: teamAPips,
            teamBPipsLeft: teamBPips,
            teamATotalAfter: teamAScore,
            teamBTotalAfter: teamBScore,
          );
          return nextState.copyWith(
            phase: MatchPhase.matchFinished,
            matchWinnerTeam: winnerTeam,
            history: [...nextState.history, summary],
            lastHandSummary: summary,
          );
        }
      }
    }

    return nextState;
  }

  DominoGameState _finishByDomino(
    DominoGameState state, {
    required int winningSeat,
    required bool isCapicu,
    required bool isChuchazo,
  }) {
    final winningTeam = teamForSeat(winningSeat);
    final losingTeam = winningTeam == 0 ? 1 : 0;

    final teamAPips = _teamRemainingPips(state.seats, 0);
    final teamBPips = _teamRemainingPips(state.seats, 1);

    final pipPoints = state.rules.countAllRemainingPips
        ? (teamAPips + teamBPips)
        : (losingTeam == 0 ? teamAPips : teamBPips);

    final bonuses = List<BonusEntry>.from(state.currentHandBonuses);
    var endOfHandBonus = 0;

    final HandFinishType finishType;
    if (isChuchazo) {
      finishType = HandFinishType.chuchazo;
      if (state.rules.chuchazoBonus > 0) {
        endOfHandBonus += state.rules.chuchazoBonus;
        bonuses.add(
          BonusEntry(
            teamIndex: winningTeam,
            label: 'Chuchazo (0-0)',
            points: state.rules.chuchazoBonus,
            bySeat: winningSeat,
          ),
        );
      }
    } else if (isCapicu) {
      finishType = HandFinishType.capicu;
      if (state.rules.capicuBonus > 0) {
        endOfHandBonus += state.rules.capicuBonus;
        bonuses.add(
          BonusEntry(
            teamIndex: winningTeam,
            label: 'Capicú',
            points: state.rules.capicuBonus,
            bySeat: winningSeat,
          ),
        );
      }
    } else {
      finishType = HandFinishType.domino;
    }

    // Progressive Premio for Ponceño / 500 mode (hands 1..4: 25, 50, 75, 100).
    final handPremio = state.rules.handPremioForHandNumber(state.handNumber);
    if (handPremio > 0) {
      endOfHandBonus += handPremio;
      bonuses.add(
        BonusEntry(
          teamIndex: winningTeam,
          label: 'Premio Mano #${state.handNumber}',
          points: handPremio,
          bySeat: winningSeat,
        ),
      );
    }

    var teamAScore = state.teamAScore;
    var teamBScore = state.teamBScore;
    if (winningTeam == 0) {
      teamAScore += pipPoints + endOfHandBonus;
    } else {
      teamBScore += pipPoints + endOfHandBonus;
    }

    final winnerBonusTotal = bonuses
        .where((b) => b.teamIndex == winningTeam)
        .fold(0, (s, b) => s + b.points);

    final summary = HandSummary(
      handNumber: state.handNumber,
      finishType: finishType,
      winningTeam: winningTeam,
      winningSeat: winningSeat,
      pipPoints: pipPoints,
      bonusPoints: winnerBonusTotal,
      bonuses: bonuses,
      teamAPipsLeft: teamAPips,
      teamBPipsLeft: teamBPips,
      teamATotalAfter: teamAScore,
      teamBTotalAfter: teamBScore,
    );

    final matchWinner = _determineMatchWinner(
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      target: state.rules.targetScore,
      preferredTeam: winningTeam,
    );

    final winnerName = state.seats[winningSeat].name;
    final title = switch (finishType) {
      HandFinishType.capicu => '¡CAPICÚ! — $winnerName',
      HandFinishType.chuchazo => '¡CHUCHAZO! — $winnerName',
      _ => '¡DOMINÓ! — $winnerName',
    };

    return state.copyWith(
      phase: matchWinner != null
          ? MatchPhase.matchFinished
          : MatchPhase.handFinished,
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      history: [...state.history, summary],
      currentHandBonuses: bonuses,
      lastHandSummary: summary,
      matchWinnerTeam: matchWinner,
      nextHandOpenerSeat: winningSeat,
      lastEvent: TableEvent(
        id: _nextEventId(),
        title: title,
        subtitle:
            '${state.teamName(winningTeam)} suma +${pipPoints + endOfHandBonus} pts',
        isHighlight: true,
      ),
    );
  }

  DominoGameState _finishByTranque(DominoGameState state) {
    final teamAPips = _teamRemainingPips(state.seats, 0);
    final teamBPips = _teamRemainingPips(state.seats, 1);

    int? winningTeam;
    if (teamAPips < teamBPips) {
      winningTeam = 0;
    } else if (teamBPips < teamAPips) {
      winningTeam = 1;
    }

    var teamAScore = state.teamAScore;
    var teamBScore = state.teamBScore;
    final bonuses = List<BonusEntry>.from(state.currentHandBonuses);
    var pipPoints = 0;
    var endOfHandBonus = 0;

    if (winningTeam != null) {
      final losingTeam = winningTeam == 0 ? 1 : 0;
      pipPoints = state.rules.countAllRemainingPips
          ? (teamAPips + teamBPips)
          : (losingTeam == 0 ? teamAPips : teamBPips);

      final handPremio = state.rules.handPremioForHandNumber(state.handNumber);
      if (handPremio > 0) {
        endOfHandBonus += handPremio;
        bonuses.add(
          BonusEntry(
            teamIndex: winningTeam,
            label: 'Premio Mano #${state.handNumber}',
            points: handPremio,
            bySeat: winningTeam == 0 ? 0 : 1,
          ),
        );
      }

      if (winningTeam == 0) {
        teamAScore += pipPoints + endOfHandBonus;
      } else {
        teamBScore += pipPoints + endOfHandBonus;
      }
    }

    // Choose next opener: the winning team player with fewer pips (or lastPlaySeat on tie).
    int nextOpener;
    if (winningTeam == 0) {
      nextOpener = state.seats[0].handPips <= state.seats[2].handPips ? 0 : 2;
    } else if (winningTeam == 1) {
      nextOpener = state.seats[1].handPips <= state.seats[3].handPips ? 1 : 3;
    } else {
      nextOpener = state.lastPlaySeat ?? 0;
    }

    final winnerBonusTotal = winningTeam == null
        ? 0
        : bonuses
            .where((b) => b.teamIndex == winningTeam)
            .fold(0, (s, b) => s + b.points);

    final summary = HandSummary(
      handNumber: state.handNumber,
      finishType:
          winningTeam == null ? HandFinishType.tranqueTie : HandFinishType.tranque,
      winningTeam: winningTeam,
      winningSeat: winningTeam == null ? null : nextOpener,
      pipPoints: pipPoints,
      bonusPoints: winnerBonusTotal,
      bonuses: bonuses,
      teamAPipsLeft: teamAPips,
      teamBPipsLeft: teamBPips,
      teamATotalAfter: teamAScore,
      teamBTotalAfter: teamBScore,
    );

    final matchWinner = winningTeam == null
        ? null
        : _determineMatchWinner(
            teamAScore: teamAScore,
            teamBScore: teamBScore,
            target: state.rules.targetScore,
            preferredTeam: winningTeam,
          );

    return state.copyWith(
      phase: matchWinner != null
          ? MatchPhase.matchFinished
          : MatchPhase.handFinished,
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      history: [...state.history, summary],
      currentHandBonuses: bonuses,
      lastHandSummary: summary,
      matchWinnerTeam: matchWinner,
      nextHandOpenerSeat: nextOpener,
      lastEvent: TableEvent(
        id: _nextEventId(),
        title: winningTeam == null ? '¡TRANQUE EMPATADO!' : '¡TRANQUE!',
        subtitle: winningTeam == null
            ? 'Empate a $teamAPips pintas · Nadie anota'
            : '${state.teamName(winningTeam)} gana el tranque ($teamAPips vs $teamBPips) +${pipPoints + endOfHandBonus} pts',
        isHighlight: true,
      ),
    );
  }

  int _teamRemainingPips(List<PlayerSeat> seats, int teamIndex) {
    var total = 0;
    for (final seat in seats) {
      if (seat.teamIndex == teamIndex) {
        total += seat.handPips;
      }
    }
    return total;
  }

  int? _determineMatchWinner({
    required int teamAScore,
    required int teamBScore,
    required int target,
    required int preferredTeam,
  }) {
    final aReached = teamAScore >= target;
    final bReached = teamBScore >= target;
    if (aReached && bReached) {
      if (teamAScore != teamBScore) {
        return teamAScore > teamBScore ? 0 : 1;
      }
      return preferredTeam;
    }
    if (aReached) return 0;
    if (bReached) return 1;
    return null;
  }
}
