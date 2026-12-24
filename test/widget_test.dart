import 'package:domino_pr/main.dart';
import 'package:domino_pr/models/domino_tile.dart';
import 'package:domino_pr/ui/widgets/domino_board_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('¡Capicú! PR renders logo, home screen, and opens solo table',
      (WidgetTester tester) async {
    await tester.pumpWidget(const DominoBoricuaApp());

    expect(find.text('¡Capicú! PR'), findsOneWidget);
    expect(find.text('Jugar Solo Offline (vs Bots)'), findsOneWidget);
    expect(find.text('Crear Mesa'), findsOneWidget);
    expect(find.text('Unirse a Mesa'), findsOneWidget);

    await tester.tap(find.text('Jugar Solo Offline (vs Bots)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('NOSOTROS'), findsOneWidget);
    expect(find.text('ELLOS'), findsOneWidget);
  });

  testWidgets('Cross-layout DominoBoardWidget renders 15-tile chain cleanly',
      (WidgetTester tester) async {
    // Build a valid 15-tile chain expanding both left and right from 6-6 center.
    final board = <PlacedTile>[
      const PlacedTile(tile: DominoTile(2, 1), leftValue: 2, rightValue: 1, playedBySeat: 1, moveIndex: 7),
      const PlacedTile(tile: DominoTile(1, 3), leftValue: 1, rightValue: 3, playedBySeat: 2, moveIndex: 6),
      const PlacedTile(tile: DominoTile(3, 3), leftValue: 3, rightValue: 3, playedBySeat: 3, moveIndex: 5),
      const PlacedTile(tile: DominoTile(3, 4), leftValue: 3, rightValue: 4, playedBySeat: 0, moveIndex: 4),
      const PlacedTile(tile: DominoTile(4, 5), leftValue: 4, rightValue: 5, playedBySeat: 1, moveIndex: 3),
      const PlacedTile(tile: DominoTile(5, 2), leftValue: 5, rightValue: 2, playedBySeat: 2, moveIndex: 2),
      const PlacedTile(tile: DominoTile(2, 6), leftValue: 2, rightValue: 6, playedBySeat: 3, moveIndex: 1),
      // Opening 6-6 center cross spinner (moveIndex 0)
      const PlacedTile(tile: DominoTile(6, 6), leftValue: 6, rightValue: 6, playedBySeat: 0, moveIndex: 0),
      const PlacedTile(tile: DominoTile(6, 5), leftValue: 6, rightValue: 5, playedBySeat: 3, moveIndex: 8),
      const PlacedTile(tile: DominoTile(5, 5), leftValue: 5, rightValue: 5, playedBySeat: 2, moveIndex: 9),
      const PlacedTile(tile: DominoTile(5, 0), leftValue: 5, rightValue: 0, playedBySeat: 1, moveIndex: 10),
      const PlacedTile(tile: DominoTile(0, 4), leftValue: 0, rightValue: 4, playedBySeat: 0, moveIndex: 11),
      const PlacedTile(tile: DominoTile(4, 4), leftValue: 4, rightValue: 4, playedBySeat: 3, moveIndex: 12),
      const PlacedTile(tile: DominoTile(4, 1), leftValue: 4, rightValue: 1, playedBySeat: 2, moveIndex: 13),
      const PlacedTile(tile: DominoTile(1, 0), leftValue: 1, rightValue: 0, playedBySeat: 1, moveIndex: 14),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 440,
            child: DominoBoardWidget(
              board: board,
              canChooseEnds: true,
              leftMatchesSelected: true,
              rightMatchesSelected: true,
              onChooseEnd: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('15/28'), findsOneWidget);
    expect(find.text('+ IZQ'), findsOneWidget);
    expect(find.text('+ DER'), findsOneWidget);
  });
}
