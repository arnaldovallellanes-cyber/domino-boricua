import 'package:material_ui/material_ui.dart';

import '../../controllers/game_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../models/domino_tile.dart';
import '../../models/game_state.dart';
import '../../models/theme_config.dart';
import '../theme/pr_theme.dart';
import '../widgets/domino_board_widget.dart';
import '../widgets/domino_tile_widget.dart';
import '../widgets/scoreboard_sheet.dart';
import 'themes_screen.dart';

/// Full playable Puerto Rican Dominoes table with 4-way wooden cross seating,
/// live customizable table/tile themes, custom gallery photo support, and SFX.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
  });

  final GameController controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameController get _ctrl => widget.controller;
  ThemeController get _themes => ThemeController.instance;

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF10223D),
        title: const Text('¿Salir de la mesa?'),
        content: Text(
          _ctrl.isHost
              ? 'Como anfitrión, cerrar la mesa desconectará a los demás teléfonos.'
              : 'Saldrás de esta partida actual.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Seguir jugando'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );

    if (leave == true) {
      await _ctrl.leaveSession();
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _openLibreta(DominoGameState state) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ScoreboardSheet(state: state),
    );
  }

  void _openThemes() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ThemesScreen(themeController: _themes),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_ctrl, _themes]),
        builder: (context, _) {
          final state = _ctrl.state;
          if (state == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final themeSel = _themes.selection;
          final tableSpec = themeSel.tableSpec;

          // Rotate table perspective so the local user is always at the bottom.
          final bottomSeatIdx = _ctrl.mySeat;
          final rightSeatIdx = (bottomSeatIdx + 3) % 4; // Next turn (CCW)
          final topSeatIdx = (bottomSeatIdx + 2) % 4; // Partner
          final leftSeatIdx = (bottomSeatIdx + 1) % 4;

          final myTeam = teamForSeat(bottomSeatIdx);
          final selected = _ctrl.selectedTile;
          final canChooseEnds =
              selected != null && _ctrl.isMyTurn && state.board.isNotEmpty;
          final leftMatches = canChooseEnds && selected.matches(state.leftEnd!);
          final rightMatches =
              canChooseEnds && selected.matches(state.rightEnd!);

          return Scaffold(
            backgroundColor: tableSpec.scaffoldBg,
            body: SafeArea(
              child: Stack(
                children: [
                  Column(
                    children: [
                      _TopScoreBar(
                        state: state,
                        myTeam: myTeam,
                        roomCode: _ctrl.roomCode,
                        isMuted: _ctrl.isMuted,
                        onBack: _confirmLeave,
                        onOpenThemes: _openThemes,
                        onToggleMute: _ctrl.toggleMute,
                        onOpenLibreta: () => _openLibreta(state),
                      ),
                      if (state.lastEvent != null)
                        _EventTicker(event: state.lastEvent!),
                      const SizedBox(height: 5),
                      // NORTH (Partner) wooden rack
                      _PartnerRackBanner(
                        seat: state.seats[topSeatIdx],
                        isTurn: state.phase == MatchPhase.playing &&
                            state.currentTurnSeat == topSeatIdx,
                        themeSel: themeSel,
                      ),
                      const SizedBox(height: 5),
                      // WEST + CENTER CROSS TABLE + EAST
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            children: [
                              _SideWoodenRack(
                                seat: state.seats[leftSeatIdx],
                                isTurn: state.phase == MatchPhase.playing &&
                                    state.currentTurnSeat == leftSeatIdx,
                                themeSel: themeSel,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: DominoBoardWidget(
                                  board: state.board,
                                  canChooseEnds: canChooseEnds,
                                  leftMatchesSelected: leftMatches,
                                  rightMatchesSelected: rightMatches,
                                  themeSelection: themeSel,
                                  onChooseEnd: (end) {
                                    if (selected != null) {
                                      _ctrl.playTile(selected, end);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 5),
                              _SideWoodenRack(
                                seat: state.seats[rightSeatIdx],
                                isTurn: state.phase == MatchPhase.playing &&
                                    state.currentTurnSeat == rightSeatIdx,
                                themeSel: themeSel,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      if (canChooseEnds)
                        _SideChoiceBar(
                          tile: selected,
                          leftEnd: state.leftEnd!,
                          rightEnd: state.rightEnd!,
                          onChoose: (end) => _ctrl.playTile(selected, end),
                          onCancel: () => _ctrl.selectTile(null),
                        ),
                      // SOUTH (Your themed domino rack)
                      _PlayerHandDock(
                        controller: _ctrl,
                        state: state,
                        mySeat: state.seats[bottomSeatIdx],
                        themeSel: themeSel,
                      ),
                    ],
                  ),
                  if (state.phase == MatchPhase.handFinished ||
                      state.phase == MatchPhase.matchFinished)
                    _HandResultOverlay(
                      state: state,
                      myTeam: myTeam,
                      onNextHand: _ctrl.dealNextHand,
                      onOpenLibreta: () => _openLibreta(state),
                      onLeave: _confirmLeave,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TopScoreBar extends StatelessWidget {
  const _TopScoreBar({
    required this.state,
    required this.myTeam,
    required this.roomCode,
    required this.isMuted,
    required this.onBack,
    required this.onOpenThemes,
    required this.onToggleMute,
    required this.onOpenLibreta,
  });

  final DominoGameState state;
  final int myTeam;
  final String? roomCode;
  final bool isMuted;
  final VoidCallback onBack;
  final VoidCallback onOpenThemes;
  final VoidCallback onToggleMute;
  final VoidCallback onOpenLibreta;

  @override
  Widget build(BuildContext context) {
    final target = state.rules.targetScore;
    final myScore = state.scoreForTeam(myTeam);
    final oppScore = state.scoreForTeam(myTeam == 0 ? 1 : 0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: const BoxDecoration(
        color: Color(0xFF0C1C33),
        border: Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 21),
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: GestureDetector(
              onTap: onOpenLibreta,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ScorePill(
                      label: 'NOSOTROS',
                      score: myScore,
                      color: PRTheme.prBlue,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'META $target',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          roomCode != null
                              ? 'LAN #$roomCode'
                              : 'Mano #${state.handNumber}',
                          style: const TextStyle(
                            color: PRTheme.goldAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    _ScorePill(
                      label: 'ELLOS',
                      score: oppScore,
                      color: PRTheme.prRed,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Temas y fotos',
            onPressed: onOpenThemes,
            icon: const Icon(
              Icons.palette_rounded,
              color: PRTheme.goldAccent,
              size: 20,
            ),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            tooltip: isMuted ? 'Activar sonido' : 'Silenciar sonido',
            onPressed: onToggleMute,
            icon: Icon(
              isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: isMuted ? Colors.white38 : PRTheme.goldAccent,
              size: 20,
            ),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            tooltip: 'La Libreta',
            onPressed: onOpenLibreta,
            icon: const Icon(
              Icons.menu_book_rounded,
              color: PRTheme.goldAccent,
              size: 20,
            ),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  const _ScorePill({
    required this.label,
    required this.score,
    required this.color,
  });

  final String label;
  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '$score',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EventTicker extends StatelessWidget {
  const _EventTicker({required this.event});

  final TableEvent event;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      color: event.isHighlight
          ? PRTheme.goldAccent.withValues(alpha: 0.24)
          : Colors.black.withValues(alpha: 0.35),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (event.isHighlight)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child:
                  Icon(Icons.auto_awesome, size: 15, color: PRTheme.goldAccent),
            ),
          Flexible(
            child: Text(
              '${event.title} · ${event.subtitle}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: event.isHighlight ? PRTheme.goldAccent : Colors.white70,
                fontSize: 12,
                fontWeight:
                    event.isHighlight ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PartnerRackBanner extends StatelessWidget {
  const _PartnerRackBanner({
    required this.seat,
    required this.isTurn,
    required this.themeSel,
  });

  final PlayerSeat seat;
  final bool isTurn;
  final AppThemeSelection themeSel;

  @override
  Widget build(BuildContext context) {
    final tableSpec = themeSel.tableSpec;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [tableSpec.rackBottom, tableSpec.rackTop, tableSpec.rackBottom],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTurn ? PRTheme.goldAccent : tableSpec.rackBorder,
          width: isTurn ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.handshake_rounded,
              size: 15, color: Color(0xFF60A5FA)),
          const SizedBox(width: 6),
          Text(
            '${seat.name} (Pareja)',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
          const SizedBox(width: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < seat.tileCount.clamp(0, 7); i++)
                Padding(
                  padding: const EdgeInsets.only(left: 2.5),
                  child: DominoBackMini(
                    width: 11,
                    height: 18,
                    tileTheme: themeSel.tileSpec,
                    customPhotoPath: themeSel.customTileBackPhotoPath,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SideWoodenRack extends StatelessWidget {
  const _SideWoodenRack({
    required this.seat,
    required this.isTurn,
    required this.themeSel,
  });

  final PlayerSeat seat;
  final bool isTurn;
  final AppThemeSelection themeSel;

  @override
  Widget build(BuildContext context) {
    final tableSpec = themeSel.tableSpec;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tableSpec.rackBottom, tableSpec.rackTop, tableSpec.rackBottom],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTurn ? PRTheme.goldAccent : tableSpec.rackBorder,
          width: isTurn ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            seat.isBot ? Icons.smart_toy_outlined : Icons.person,
            size: 15,
            color: isTurn ? PRTheme.goldAccent : const Color(0xFFF87171),
          ),
          const SizedBox(height: 3),
          Text(
            seat.name.split(' ').first,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < seat.tileCount.clamp(0, 7); i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: DominoBackMini(
                width: 22,
                height: 11,
                tileTheme: themeSel.tileSpec,
                customPhotoPath: themeSel.customTileBackPhotoPath,
              ),
            ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${seat.tileCount}',
              style: const TextStyle(
                color: PRTheme.goldAccent,
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideChoiceBar extends StatelessWidget {
  const _SideChoiceBar({
    required this.tile,
    required this.leftEnd,
    required this.rightEnd,
    required this.onChoose,
    required this.onCancel,
  });

  final DominoTile tile;
  final int leftEnd;
  final int rightEnd;
  final void Function(BoardEnd end) onChoose;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 5),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: PRTheme.goldAccent.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PRTheme.goldAccent),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Ficha ${tile.a}-${tile.b} juega en ambos lados:',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          ElevatedButton(
            onPressed: () => onChoose(BoardEnd.left),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text('IZQ ($leftEnd)'),
          ),
          const SizedBox(width: 6),
          ElevatedButton(
            onPressed: () => onChoose(BoardEnd.right),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text('DER ($rightEnd)'),
          ),
          IconButton(
            onPressed: onCancel,
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _PlayerHandDock extends StatelessWidget {
  const _PlayerHandDock({
    required this.controller,
    required this.state,
    required this.mySeat,
    required this.themeSel,
  });

  final GameController controller;
  final DominoGameState state;
  final PlayerSeat mySeat;
  final AppThemeSelection themeSel;

  @override
  Widget build(BuildContext context) {
    final isMyTurn = controller.isMyTurn;
    final hasMoves = controller.myLegalMoves.isNotEmpty;
    final hand = mySeat.hand;
    final tableSpec = themeSel.tableSpec;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tableSpec.rackTop, tableSpec.rackBottom],
        ),
        border: Border(
          top: BorderSide(
            color: isMyTurn ? PRTheme.goldAccent : tableSpec.rackBorder,
            width: isMyTurn ? 2.5 : 1.5,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                isMyTurn ? Icons.touch_app_rounded : Icons.hourglass_bottom,
                size: 16,
                color: isMyTurn ? PRTheme.goldAccent : Colors.white54,
              ),
              const SizedBox(width: 6),
              Text(
                isMyTurn
                    ? (hasMoves
                        ? '¡Tu turno! Tira una ficha resaltada'
                        : 'No tienes ficha jugable')
                    : 'Turno de ${state.seats[state.currentTurnSeat].name}...',
                style: TextStyle(
                  color: isMyTurn ? PRTheme.goldAccent : Colors.white70,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              if (isMyTurn && !hasMoves)
                ElevatedButton.icon(
                  onPressed: controller.passTurn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PRTheme.prRed,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  icon: const Icon(Icons.pan_tool_rounded, size: 16),
                  label: const Text('¡PASO!'),
                )
              else
                Text(
                  '${hand.length} fichas (${mySeat.handPips} pts)',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final tile in hand) ...[
                  DominoTileWidget(
                    firstValue: tile.a,
                    secondValue: tile.b,
                    unitSize: 38,
                    highlighted: isMyTurn && controller.isTilePlayable(tile),
                    selected: controller.selectedTile == tile,
                    dimmed: isMyTurn && !controller.isTilePlayable(tile),
                    tileTheme: themeSel.tileSpec,
                    onTap: isMyTurn ? () => controller.tapTile(tile) : null,
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HandResultOverlay extends StatelessWidget {
  const _HandResultOverlay({
    required this.state,
    required this.myTeam,
    required this.onNextHand,
    required this.onOpenLibreta,
    required this.onLeave,
  });

  final DominoGameState state;
  final int myTeam;
  final VoidCallback onNextHand;
  final VoidCallback onOpenLibreta;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final summary = state.lastHandSummary;
    if (summary == null) return const SizedBox.shrink();

    final isMatchOver = state.phase == MatchPhase.matchFinished;
    final iWon = summary.winningTeam == myTeam;
    final matchIWon = state.matchWinnerTeam == myTeam;

    return Container(
      color: Colors.black.withValues(alpha: 0.72),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(22),
          constraints: const BoxConstraints(maxWidth: 420),
          decoration: BoxDecoration(
            color: const Color(0xFF10223D),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isMatchOver ? PRTheme.goldAccent : Colors.white24,
              width: isMatchOver ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.isChiva)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: PRTheme.prRed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '🐐 ¡CHIVA / ZAPATERO!',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              Text(
                isMatchOver
                    ? (matchIWon ? '🏆 ¡GANARON LA PARTIDA!' : 'FIN DE PARTIDA')
                    : summary.finishLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PRTheme.goldAccent,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                summary.winningTeam == null
                    ? 'Empate a ${summary.teamAPipsLeft} pintas · Nadie suma'
                    : '${state.teamName(summary.winningTeam!)} ${iWon ? "(Tu equipo)" : ""} suma +${summary.totalAwardedToWinner} pts',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Pintas en mesa:',
                            style: TextStyle(color: Colors.white70)),
                        Text('+${summary.pipPoints}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Bonos de PR:',
                            style: TextStyle(color: Colors.white70)),
                        Text('+${summary.bonusPoints}',
                            style: const TextStyle(
                              color: PRTheme.goldAccent,
                              fontWeight: FontWeight.w800,
                            )),
                      ],
                    ),
                    const Divider(color: Colors.white12, height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(state.teamAName,
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 12)),
                            Text(
                              '${state.teamAScore}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF60A5FA),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Meta ${state.rules.targetScore}',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12),
                        ),
                        Column(
                          children: [
                            Text(state.teamBName,
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 12)),
                            Text(
                              '${state.teamBScore}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFF87171),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (summary.bonuses.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final b in summary.bonuses)
                      Chip(
                        backgroundColor:
                            PRTheme.goldAccent.withValues(alpha: 0.16),
                        side: BorderSide(
                          color: PRTheme.goldAccent.withValues(alpha: 0.5),
                        ),
                        label: Text(
                          '${b.label} (+${b.points})',
                          style: const TextStyle(
                            color: PRTheme.goldAccent,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onNextHand,
                  icon: Icon(
                    isMatchOver
                        ? Icons.replay_rounded
                        : Icons.arrow_forward_rounded,
                  ),
                  label: Text(
                    isMatchOver ? 'Jugar Revancha' : 'Siguiente Mano',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onOpenLibreta,
                      child: const Text('Ver Libreta'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onLeave,
                      child: const Text('Salir'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
