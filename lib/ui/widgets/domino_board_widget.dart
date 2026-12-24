import 'package:material_ui/material_ui.dart';

import '../../models/domino_tile.dart';
import '../theme/pr_theme.dart';
import 'domino_tile_widget.dart';

/// Displays the active domino chain in a serpentine multi-row layout so all 28
/// tiles remain readable on mobile screens, with clear open-end badges and
/// interactive Left/Right end targets when a player chooses a side.
class DominoBoardWidget extends StatelessWidget {
  const DominoBoardWidget({
    super.key,
    required this.board,
    required this.canChooseEnds,
    required this.leftMatchesSelected,
    required this.rightMatchesSelected,
    required this.onChooseEnd,
  });

  final List<PlacedTile> board;
  final bool canChooseEnds;
  final bool leftMatchesSelected;
  final bool rightMatchesSelected;
  final void Function(BoardEnd end) onChooseEnd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const RadialGradient(
          center: Alignment.center,
          radius: 0.95,
          colors: [PRTheme.feltLight, PRTheme.feltDeep],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: PRTheme.woodWarm,
          width: 4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: board.isEmpty
          ? _buildEmptyTable()
          : LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  children: [
                    _buildEndsHeader(),
                    Expanded(
                      child: InteractiveViewer(
                        minScale: 0.75,
                        maxScale: 1.75,
                        boundaryMargin: const EdgeInsets.all(24),
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: _buildSerpentineChain(constraints.maxWidth),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildEmptyTable() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.casino_outlined,
            size: 42,
            color: PRTheme.goldAccent.withValues(alpha: 0.75),
          ),
          const SizedBox(height: 8),
          Text(
            'Mesa lista pa\' tirar',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Toca una ficha resaltada para abrir la mano',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEndsHeader() {
    final leftVal = board.first.leftValue;
    final rightVal = board.last.rightValue;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
      child: Row(
        children: [
          _EndTargetChip(
            label: 'IZQ',
            value: leftVal,
            active: canChooseEnds && leftMatchesSelected,
            onTap: canChooseEnds && leftMatchesSelected
                ? () => onChooseEnd(BoardEnd.left)
                : null,
          ),
          const Spacer(),
          Text(
            '${board.length} / 28 fichas',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          _EndTargetChip(
            label: 'DER',
            value: rightVal,
            active: canChooseEnds && rightMatchesSelected,
            onTap: canChooseEnds && rightMatchesSelected
                ? () => onChooseEnd(BoardEnd.right)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildSerpentineChain(double availableWidth) {
    final unit = board.length > 18 ? 22.0 : (board.length > 10 ? 25.0 : 28.0);
    final tilesPerRow = (availableWidth / (unit * 2.15)).floor().clamp(4, 7);

    final rows = <List<PlacedTile>>[];
    for (var i = 0; i < board.length; i += tilesPerRow) {
      final end = (i + tilesPerRow).clamp(0, board.length);
      rows.add(board.sublist(i, end));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          _buildRow(rows[r], rowIndex: r, unit: unit, totalRows: rows.length),
          if (r < rows.length - 1) const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _buildRow(
    List<PlacedTile> rowTiles, {
    required int rowIndex,
    required double unit,
    required int totalRows,
  }) {
    final reversed = rowIndex.isOdd;
    final displayTiles = reversed ? rowTiles.reversed.toList() : rowTiles;
    final isFirstRow = rowIndex == 0;
    final isLastRow = rowIndex == totalRows - 1;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isFirstRow && canChooseEnds && leftMatchesSelected)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _DropEndButton(
              label: 'IZQ',
              onTap: () => onChooseEnd(BoardEnd.left),
            ),
          ),
        for (var i = 0; i < displayTiles.length; i++) ...[
          _buildPlacedTile(displayTiles[i], reversed: reversed, unit: unit),
          if (i < displayTiles.length - 1) const SizedBox(width: 3),
        ],
        if (isLastRow && !reversed && canChooseEnds && rightMatchesSelected)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: _DropEndButton(
              label: 'DER',
              onTap: () => onChooseEnd(BoardEnd.right),
            ),
          ),
        if (isLastRow && reversed && canChooseEnds && rightMatchesSelected)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: _DropEndButton(
              label: 'DER',
              onTap: () => onChooseEnd(BoardEnd.right),
            ),
          ),
      ],
    );
  }

  Widget _buildPlacedTile(
    PlacedTile placed, {
    required bool reversed,
    required double unit,
  }) {
    final isDouble = placed.isDouble;
    final first = reversed ? placed.rightValue : placed.leftValue;
    final second = reversed ? placed.leftValue : placed.rightValue;
    final isLatest = placed.moveIndex == board.length - 1;

    return DominoTileWidget(
      firstValue: first,
      secondValue: second,
      isHorizontal: !isDouble,
      unitSize: unit,
      highlighted: isLatest,
    );
  }
}

class _EndTargetChip extends StatelessWidget {
  const _EndTargetChip({
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int value;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? PRTheme.goldAccent
              : Colors.black.withValues(alpha: 0.34),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? Colors.white
                : Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$label: ',
              style: TextStyle(
                color: active ? PRTheme.prNavy : Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '$value',
              style: TextStyle(
                color: active ? PRTheme.prNavy : PRTheme.goldAccent,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropEndButton extends StatelessWidget {
  const _DropEndButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: PRTheme.goldAccent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: PRTheme.goldAccent.withValues(alpha: 0.45),
              blurRadius: 8,
            ),
          ],
        ),
        child: Text(
          '+ $label',
          style: const TextStyle(
            color: PRTheme.prNavy,
            fontWeight: FontWeight.w900,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
