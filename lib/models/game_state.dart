import 'package:flutter/foundation.dart';
import 'domino_tile.dart';
import 'pr_rules.dart';

/// Team index in a 2v2 Puerto Rican domino table.
/// Seats 0 (Sur) and 2 (Norte) are Team A (0).
/// Seats 1 (Oeste) and 3 (Este) are Team B (1).
int teamForSeat(int seat) => seat % 2 == 0 ? 0 : 1;

/// Counter-clockwise next seat (traditional Puerto Rican play order: to the right).
/// Sur (0) -> Este (3) -> Norte (2) -> Oeste (1) -> Sur (0).
int nextSeatCounterClockwise(int seat) => (seat + 3) % 4;

enum MatchPhase {
  lobby,
  playing,
  handFinished,
  matchFinished,
}

enum HandFinishType {
  domino,
  capicu,
  chuchazo,
  tranque,
  tranqueTie,
}

@immutable
class PlayerSeat {
  const PlayerSeat({
    required this.seatIndex,
    required this.name,
    required this.isBot,
    required this.isConnected,
    required this.hand,
    required this.tileCount,
    this.clientId,
  });

  final int seatIndex;
  final String name;
  final bool isBot;
  final bool isConnected;

  /// Populated for the local player (or everyone when hand ends). Empty for
  /// hidden opponent/partner hands over the network.
  final List<DominoTile> hand;

  /// Always accurate tile count even when [hand] is redacted for other players.
  final int tileCount;

  /// Internal network client identifier (null for bots or host).
  final String? clientId;

  int get teamIndex => teamForSeat(seatIndex);

  int get handPips => hand.fold(0, (sum, t) => sum + t.pipSum);

  String get compassLabel => switch (seatIndex) {
        0 => 'Sur',
        1 => 'Oeste',
        2 => 'Norte',
        3 => 'Este',
        _ => 'Asiento $seatIndex',
      };

  PlayerSeat copyWith({
    String? name,
    bool? isBot,
    bool? isConnected,
    List<DominoTile>? hand,
    int? tileCount,
    String? clientId,
    bool clearClientId = false,
  }) {
    final newHand = hand ?? this.hand;
    return PlayerSeat(
      seatIndex: seatIndex,
      name: name ?? this.name,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      hand: newHand,
      tileCount: tileCount ?? newHand.length,
      clientId: clearClientId ? null : (clientId ?? this.clientId),
    );
  }

  /// Creates a privacy-safe view for another player on the LAN so phones never
  /// receive other players' hidden tiles during active play.
  PlayerSeat redacted() => PlayerSeat(
        seatIndex: seatIndex,
        name: name,
        isBot: isBot,
        isConnected: isConnected,
        hand: const [],
        tileCount: tileCount,
        clientId: null,
      );

  Map<String, dynamic> toJson() => {
        'seatIndex': seatIndex,
        'name': name,
        'isBot': isBot,
        'isConnected': isConnected,
        'hand': hand.map((t) => t.toJson()).toList(),
        'tileCount': tileCount,
      };

  factory PlayerSeat.fromJson(Map<String, dynamic> json) {
    final handList = (json['hand'] as List<dynamic>? ?? const [])
        .map((e) => DominoTile.fromJson(e as Map<String, dynamic>))
        .toList();
    return PlayerSeat(
      seatIndex: (json['seatIndex'] as num).toInt(),
      name: json['name'] as String? ?? 'Jugador',
      isBot: json['isBot'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
      hand: handList,
      tileCount: (json['tileCount'] as num?)?.toInt() ?? handList.length,
    );
  }
}

@immutable
class BonusEntry {
  const BonusEntry({
    required this.teamIndex,
    required this.label,
    required this.points,
    required this.bySeat,
  });

  final int teamIndex;
  final String label;
  final int points;
  final int bySeat;

  Map<String, dynamic> toJson() => {
        'teamIndex': teamIndex,
        'label': label,
        'points': points,
        'bySeat': bySeat,
      };

  factory BonusEntry.fromJson(Map<String, dynamic> json) => BonusEntry(
        teamIndex: (json['teamIndex'] as num).toInt(),
        label: json['label'] as String,
        points: (json['points'] as num).toInt(),
        bySeat: (json['bySeat'] as num).toInt(),
      );
}

@immutable
class HandSummary {
  const HandSummary({
    required this.handNumber,
    required this.finishType,
    required this.winningTeam,
    required this.winningSeat,
    required this.pipPoints,
    required this.bonusPoints,
    required this.bonuses,
    required this.teamAPipsLeft,
    required this.teamBPipsLeft,
    required this.teamATotalAfter,
    required this.teamBTotalAfter,
  });

  final int handNumber;
  final HandFinishType finishType;

  /// 0 for Team A, 1 for Team B, or null on a tied tranque.
  final int? winningTeam;
  final int? winningSeat;
  final int pipPoints;
  final int bonusPoints;
  final List<BonusEntry> bonuses;
  final int teamAPipsLeft;
  final int teamBPipsLeft;
  final int teamATotalAfter;
  final int teamBTotalAfter;

  int get totalAwardedToWinner => pipPoints + bonusPoints;

  String get finishLabel => switch (finishType) {
        HandFinishType.domino => 'Dominó',
        HandFinishType.capicu => '¡CAPICÚ!',
        HandFinishType.chuchazo => '¡CHUCHAZO!',
        HandFinishType.tranque => 'Tranque',
        HandFinishType.tranqueTie => 'Tranque Empatado',
      };

  Map<String, dynamic> toJson() => {
        'handNumber': handNumber,
        'finishType': finishType.name,
        'winningTeam': winningTeam,
        'winningSeat': winningSeat,
        'pipPoints': pipPoints,
        'bonusPoints': bonusPoints,
        'bonuses': bonuses.map((b) => b.toJson()).toList(),
        'teamAPipsLeft': teamAPipsLeft,
        'teamBPipsLeft': teamBPipsLeft,
        'teamATotalAfter': teamATotalAfter,
        'teamBTotalAfter': teamBTotalAfter,
      };

  factory HandSummary.fromJson(Map<String, dynamic> json) {
    final typeName = json['finishType'] as String? ?? HandFinishType.domino.name;
    return HandSummary(
      handNumber: (json['handNumber'] as num).toInt(),
      finishType: HandFinishType.values.firstWhere(
        (e) => e.name == typeName,
        orElse: () => HandFinishType.domino,
      ),
      winningTeam: (json['winningTeam'] as num?)?.toInt(),
      winningSeat: (json['winningSeat'] as num?)?.toInt(),
      pipPoints: (json['pipPoints'] as num).toInt(),
      bonusPoints: (json['bonusPoints'] as num).toInt(),
      bonuses: (json['bonuses'] as List<dynamic>? ?? const [])
          .map((e) => BonusEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      teamAPipsLeft: (json['teamAPipsLeft'] as num).toInt(),
      teamBPipsLeft: (json['teamBPipsLeft'] as num).toInt(),
      teamATotalAfter: (json['teamATotalAfter'] as num).toInt(),
      teamBTotalAfter: (json['teamBTotalAfter'] as num).toInt(),
    );
  }
}

@immutable
class TableEvent {
  const TableEvent({
    required this.id,
    required this.title,
    required this.subtitle,
    this.isHighlight = false,
  });

  final int id;
  final String title;
  final String subtitle;
  final bool isHighlight;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'isHighlight': isHighlight,
      };

  factory TableEvent.fromJson(Map<String, dynamic> json) => TableEvent(
        id: (json['id'] as num).toInt(),
        title: json['title'] as String,
        subtitle: json['subtitle'] as String,
        isHighlight: json['isHighlight'] as bool? ?? false,
      );
}

@immutable
class DominoGameState {
  const DominoGameState({
    required this.rules,
    required this.phase,
    required this.seats,
    required this.board,
    required this.currentTurnSeat,
    required this.handNumber,
    required this.moveCount,
    required this.consecutivePasses,
    required this.lastPlaySeat,
    required this.firstPassAwardedThisHand,
    required this.teamAScore,
    required this.teamBScore,
    required this.teamAName,
    required this.teamBName,
    required this.history,
    required this.currentHandBonuses,
    this.lastHandSummary,
    this.matchWinnerTeam,
    this.lastEvent,
    this.nextHandOpenerSeat,
  });

  final PRRulesConfig rules;
  final MatchPhase phase;
  final List<PlayerSeat> seats;
  final List<PlacedTile> board;
  final int currentTurnSeat;
  final int handNumber;
  final int moveCount;
  final int consecutivePasses;
  final int? lastPlaySeat;
  final bool firstPassAwardedThisHand;
  final int teamAScore;
  final int teamBScore;
  final String teamAName;
  final String teamBName;
  final List<HandSummary> history;
  final List<BonusEntry> currentHandBonuses;
  final HandSummary? lastHandSummary;
  final int? matchWinnerTeam;
  final TableEvent? lastEvent;
  final int? nextHandOpenerSeat;

  int? get leftEnd => board.isEmpty ? null : board.first.leftValue;
  int? get rightEnd => board.isEmpty ? null : board.last.rightValue;

  bool get isChiva =>
      matchWinnerTeam != null &&
      ((matchWinnerTeam == 0 && teamBScore == 0) ||
          (matchWinnerTeam == 1 && teamAScore == 0));

  String teamName(int teamIndex) => teamIndex == 0 ? teamAName : teamBName;

  int scoreForTeam(int teamIndex) => teamIndex == 0 ? teamAScore : teamBScore;

  DominoGameState copyWith({
    PRRulesConfig? rules,
    MatchPhase? phase,
    List<PlayerSeat>? seats,
    List<PlacedTile>? board,
    int? currentTurnSeat,
    int? handNumber,
    int? moveCount,
    int? consecutivePasses,
    int? lastPlaySeat,
    bool clearLastPlaySeat = false,
    bool? firstPassAwardedThisHand,
    int? teamAScore,
    int? teamBScore,
    String? teamAName,
    String? teamBName,
    List<HandSummary>? history,
    List<BonusEntry>? currentHandBonuses,
    HandSummary? lastHandSummary,
    bool clearLastHandSummary = false,
    int? matchWinnerTeam,
    bool clearMatchWinnerTeam = false,
    TableEvent? lastEvent,
    int? nextHandOpenerSeat,
  }) {
    return DominoGameState(
      rules: rules ?? this.rules,
      phase: phase ?? this.phase,
      seats: seats ?? this.seats,
      board: board ?? this.board,
      currentTurnSeat: currentTurnSeat ?? this.currentTurnSeat,
      handNumber: handNumber ?? this.handNumber,
      moveCount: moveCount ?? this.moveCount,
      consecutivePasses: consecutivePasses ?? this.consecutivePasses,
      lastPlaySeat:
          clearLastPlaySeat ? null : (lastPlaySeat ?? this.lastPlaySeat),
      firstPassAwardedThisHand:
          firstPassAwardedThisHand ?? this.firstPassAwardedThisHand,
      teamAScore: teamAScore ?? this.teamAScore,
      teamBScore: teamBScore ?? this.teamBScore,
      teamAName: teamAName ?? this.teamAName,
      teamBName: teamBName ?? this.teamBName,
      history: history ?? this.history,
      currentHandBonuses: currentHandBonuses ?? this.currentHandBonuses,
      lastHandSummary: clearLastHandSummary
          ? null
          : (lastHandSummary ?? this.lastHandSummary),
      matchWinnerTeam: clearMatchWinnerTeam
          ? null
          : (matchWinnerTeam ?? this.matchWinnerTeam),
      lastEvent: lastEvent ?? this.lastEvent,
      nextHandOpenerSeat: nextHandOpenerSeat ?? this.nextHandOpenerSeat,
    );
  }

  /// Produces a seat-specific snapshot so other players' hands stay hidden
  /// during active play, while revealing all tiles once a hand finishes.
  DominoGameState viewForSeat(int viewerSeat) {
    if (phase != MatchPhase.playing) return this;
    return copyWith(
      seats: [
        for (final seat in seats)
          seat.seatIndex == viewerSeat ? seat : seat.redacted(),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
        'rules': rules.toJson(),
        'phase': phase.name,
        'seats': seats.map((s) => s.toJson()).toList(),
        'board': board.map((b) => b.toJson()).toList(),
        'currentTurnSeat': currentTurnSeat,
        'handNumber': handNumber,
        'moveCount': moveCount,
        'consecutivePasses': consecutivePasses,
        'lastPlaySeat': lastPlaySeat,
        'firstPassAwardedThisHand': firstPassAwardedThisHand,
        'teamAScore': teamAScore,
        'teamBScore': teamBScore,
        'teamAName': teamAName,
        'teamBName': teamBName,
        'history': history.map((h) => h.toJson()).toList(),
        'currentHandBonuses':
            currentHandBonuses.map((b) => b.toJson()).toList(),
        'lastHandSummary': lastHandSummary?.toJson(),
        'matchWinnerTeam': matchWinnerTeam,
        'lastEvent': lastEvent?.toJson(),
        'nextHandOpenerSeat': nextHandOpenerSeat,
      };

  factory DominoGameState.fromJson(Map<String, dynamic> json) {
    final phaseName = json['phase'] as String? ?? MatchPhase.lobby.name;
    return DominoGameState(
      rules: PRRulesConfig.fromJson(json['rules'] as Map<String, dynamic>),
      phase: MatchPhase.values.firstWhere(
        (e) => e.name == phaseName,
        orElse: () => MatchPhase.lobby,
      ),
      seats: (json['seats'] as List<dynamic>)
          .map((e) => PlayerSeat.fromJson(e as Map<String, dynamic>))
          .toList(),
      board: (json['board'] as List<dynamic>)
          .map((e) => PlacedTile.fromJson(e as Map<String, dynamic>))
          .toList(),
      currentTurnSeat: (json['currentTurnSeat'] as num).toInt(),
      handNumber: (json['handNumber'] as num).toInt(),
      moveCount: (json['moveCount'] as num).toInt(),
      consecutivePasses: (json['consecutivePasses'] as num).toInt(),
      lastPlaySeat: (json['lastPlaySeat'] as num?)?.toInt(),
      firstPassAwardedThisHand:
          json['firstPassAwardedThisHand'] as bool? ?? false,
      teamAScore: (json['teamAScore'] as num).toInt(),
      teamBScore: (json['teamBScore'] as num).toInt(),
      teamAName: json['teamAName'] as String? ?? 'Nosotros',
      teamBName: json['teamBName'] as String? ?? 'Ellos',
      history: (json['history'] as List<dynamic>? ?? const [])
          .map((e) => HandSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      currentHandBonuses:
          (json['currentHandBonuses'] as List<dynamic>? ?? const [])
              .map((e) => BonusEntry.fromJson(e as Map<String, dynamic>))
              .toList(),
      lastHandSummary: json['lastHandSummary'] != null
          ? HandSummary.fromJson(
              json['lastHandSummary'] as Map<String, dynamic>)
          : null,
      matchWinnerTeam: (json['matchWinnerTeam'] as num?)?.toInt(),
      lastEvent: json['lastEvent'] != null
          ? TableEvent.fromJson(json['lastEvent'] as Map<String, dynamic>)
          : null,
      nextHandOpenerSeat: (json['nextHandOpenerSeat'] as num?)?.toInt(),
    );
  }
}
