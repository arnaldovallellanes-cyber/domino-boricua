import 'package:material_ui/material_ui.dart';

import '../../models/game_state.dart';
import '../theme/pr_theme.dart';

/// "La Libreta Boricua": round-by-round Puerto Rican domino scorecard.
class ScoreboardSheet extends StatelessWidget {
  const ScoreboardSheet({
    super.key,
    required this.state,
  });

  final DominoGameState state;

  @override
  Widget build(BuildContext context) {
    final target = state.rules.targetScore;
    final progressA = (state.teamAScore / target).clamp(0.0, 1.0);
    final progressB = (state.teamBScore / target).clamp(0.0, 1.0);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0E1D34),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  children: [
                    const Icon(Icons.menu_book_rounded,
                        color: PRTheme.goldAccent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'La Libreta Boricua',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${state.rules.presetLabel} · Meta: $target pts',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _TeamScoreCard(
                        name: state.teamAName,
                        members:
                            '${state.seats[0].name} & ${state.seats[2].name}',
                        score: state.teamAScore,
                        target: target,
                        progress: progressA,
                        accent: PRTheme.prBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TeamScoreCard(
                        name: state.teamBName,
                        members:
                            '${state.seats[1].name} & ${state.seats[3].name}',
                        score: state.teamBScore,
                        target: target,
                        progress: progressB,
                        accent: PRTheme.prRed,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Historial de manos',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: state.history.isEmpty
                    ? const Center(
                        child: Text(
                          'Todavía no se ha cerrado ninguna mano.',
                          style: TextStyle(color: Colors.white54),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: state.history.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final hand =
                              state.history[state.history.length - 1 - index];
                          return _HandRow(hand: hand, state: state);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TeamScoreCard extends StatelessWidget {
  const _TeamScoreCard({
    required this.name,
    required this.members,
    required this.score,
    required this.target,
    required this.progress,
    required this.accent,
  });

  final String name;
  final String members;
  final int score;
  final int target;
  final double progress;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          Text(
            members,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$score',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: PRTheme.goldAccent,
                ),
              ),
              Text(
                ' / $target',
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _HandRow extends StatelessWidget {
  const _HandRow({required this.hand, required this.state});

  final HandSummary hand;
  final DominoGameState state;

  @override
  Widget build(BuildContext context) {
    final winTeamName = hand.winningTeam == null
        ? 'Empate'
        : state.teamName(hand.winningTeam!);
    final badgeColor = hand.winningTeam == 0
        ? PRTheme.prBlue
        : (hand.winningTeam == 1 ? PRTheme.prRed : Colors.white24);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Mano #${hand.handNumber}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${hand.finishLabel} · $winTeamName',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              if (hand.winningTeam != null)
                Text(
                  '+${hand.totalAwardedToWinner} pts',
                  style: const TextStyle(
                    color: PRTheme.goldAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Pintas: ${hand.pipPoints}  |  Bonos: ${hand.bonusPoints}  |  Marcador: ${hand.teamATotalAfter} - ${hand.teamBTotalAfter}',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          if (hand.bonuses.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final b in hand.bonuses)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: PRTheme.goldAccent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: PRTheme.goldAccent.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      '${b.label} (+${b.points})',
                      style: const TextStyle(
                        color: PRTheme.goldAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
