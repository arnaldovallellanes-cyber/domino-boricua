import 'package:flutter/foundation.dart';

/// Preset scoring flavors played across Puerto Rico.
enum PRRulesPreset {
  clasico200,
  ponceno500,
  rapido100,
}

/// Configurable Puerto Rican domino scoring and gameplay rules.
@immutable
class PRRulesConfig {
  const PRRulesConfig({
    this.preset = PRRulesPreset.clasico200,
    this.targetScore = 200,
    this.capicuBonus = 25,
    this.chuchazoBonus = 25,
    this.paseCorridoBonus = 25,
    this.firstPassBonus = 0,
    this.enableHandPremios = false,
    this.countAllRemainingPips = true,
    this.doubleSixOpensFirstHand = true,
  });

  /// Classic island-wide Puerto Rico partnership game to 200 points.
  factory PRRulesConfig.clasico200() => const PRRulesConfig(
        preset: PRRulesPreset.clasico200,
        targetScore: 200,
        capicuBonus: 25,
        chuchazoBonus: 25,
        paseCorridoBonus: 25,
        firstPassBonus: 0,
        enableHandPremios: false,
        countAllRemainingPips: true,
        doubleSixOpensFirstHand: true,
      );

  /// Ponceño / Capicú style to 500 points with 100-pt Capicú/Chuchazo and
  /// progressive hand premios (25 / 50 / 75 / 100 on hands 1-4).
  factory PRRulesConfig.ponceno500() => const PRRulesConfig(
        preset: PRRulesPreset.ponceno500,
        targetScore: 500,
        capicuBonus: 100,
        chuchazoBonus: 100,
        paseCorridoBonus: 25,
        firstPassBonus: 25,
        enableHandPremios: true,
        countAllRemainingPips: true,
        doubleSixOpensFirstHand: true,
      );

  /// Fast table game to 100 points.
  factory PRRulesConfig.rapido100() => const PRRulesConfig(
        preset: PRRulesPreset.rapido100,
        targetScore: 100,
        capicuBonus: 25,
        chuchazoBonus: 25,
        paseCorridoBonus: 25,
        firstPassBonus: 0,
        enableHandPremios: false,
        countAllRemainingPips: true,
        doubleSixOpensFirstHand: true,
      );

  final PRRulesPreset preset;

  /// Points needed to win the match (e.g. 200, 500, 100).
  final int targetScore;

  /// Bonus points when winning with a Capicú (last non-double playable on both ends).
  final int capicuBonus;

  /// Bonus points when winning with a Chuchazo (last tile is 0-0).
  final int chuchazoBonus;

  /// Bonus points when a player makes all 3 other players pass consecutively.
  final int paseCorridoBonus;

  /// Optional bonus for causing the very first pass of a hand (common in 500/Ponceño).
  final int firstPassBonus;

  /// Progressive "Premio" bonus on hands 1..4 (25, 50, 75, 100) for Ponceño/500 style.
  final bool enableHandPremios;

  /// In standard PR dominoes, winning team scores ALL remaining pips on the table
  /// (including partner's remaining tiles). Set false to count only opponents' tiles.
  final bool countAllRemainingPips;

  /// First hand of match must open with Double-6 (6-6).
  final bool doubleSixOpensFirstHand;

  String get presetLabel {
    switch (preset) {
      case PRRulesPreset.clasico200:
        return 'Clásico PR (200 pts)';
      case PRRulesPreset.ponceno500:
        return 'Ponceño / Capicú (500 pts)';
      case PRRulesPreset.rapido100:
        return 'Rápido (100 pts)';
    }
  }

  int handPremioForHandNumber(int handNumber) {
    if (!enableHandPremios) return 0;
    return switch (handNumber) {
      1 => 25,
      2 => 50,
      3 => 75,
      4 => 100,
      _ => 0,
    };
  }

  PRRulesConfig copyWith({
    PRRulesPreset? preset,
    int? targetScore,
    int? capicuBonus,
    int? chuchazoBonus,
    int? paseCorridoBonus,
    int? firstPassBonus,
    bool? enableHandPremios,
    bool? countAllRemainingPips,
    bool? doubleSixOpensFirstHand,
  }) {
    return PRRulesConfig(
      preset: preset ?? this.preset,
      targetScore: targetScore ?? this.targetScore,
      capicuBonus: capicuBonus ?? this.capicuBonus,
      chuchazoBonus: chuchazoBonus ?? this.chuchazoBonus,
      paseCorridoBonus: paseCorridoBonus ?? this.paseCorridoBonus,
      firstPassBonus: firstPassBonus ?? this.firstPassBonus,
      enableHandPremios: enableHandPremios ?? this.enableHandPremios,
      countAllRemainingPips:
          countAllRemainingPips ?? this.countAllRemainingPips,
      doubleSixOpensFirstHand:
          doubleSixOpensFirstHand ?? this.doubleSixOpensFirstHand,
    );
  }

  Map<String, dynamic> toJson() => {
        'preset': preset.name,
        'targetScore': targetScore,
        'capicuBonus': capicuBonus,
        'chuchazoBonus': chuchazoBonus,
        'paseCorridoBonus': paseCorridoBonus,
        'firstPassBonus': firstPassBonus,
        'enableHandPremios': enableHandPremios,
        'countAllRemainingPips': countAllRemainingPips,
        'doubleSixOpensFirstHand': doubleSixOpensFirstHand,
      };

  factory PRRulesConfig.fromJson(Map<String, dynamic> json) {
    final presetName = json['preset'] as String? ?? PRRulesPreset.clasico200.name;
    final preset = PRRulesPreset.values.firstWhere(
      (e) => e.name == presetName,
      orElse: () => PRRulesPreset.clasico200,
    );
    return PRRulesConfig(
      preset: preset,
      targetScore: (json['targetScore'] as num?)?.toInt() ?? 200,
      capicuBonus: (json['capicuBonus'] as num?)?.toInt() ?? 25,
      chuchazoBonus: (json['chuchazoBonus'] as num?)?.toInt() ?? 25,
      paseCorridoBonus: (json['paseCorridoBonus'] as num?)?.toInt() ?? 25,
      firstPassBonus: (json['firstPassBonus'] as num?)?.toInt() ?? 0,
      enableHandPremios: json['enableHandPremios'] as bool? ?? false,
      countAllRemainingPips: json['countAllRemainingPips'] as bool? ?? true,
      doubleSixOpensFirstHand: json['doubleSixOpensFirstHand'] as bool? ?? true,
    );
  }
}
