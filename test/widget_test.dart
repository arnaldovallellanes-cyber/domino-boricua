import 'package:domino_pr/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Dominó Boricua renders home screen and opens solo table',
      (WidgetTester tester) async {
    await tester.pumpWidget(const DominoBoricuaApp());

    expect(find.text('Dominó\nBoricua'), findsOneWidget);
    expect(find.text('Jugar Solo Offline (vs Bots)'), findsOneWidget);
    expect(find.text('Crear Mesa'), findsOneWidget);
    expect(find.text('Unirse a Mesa'), findsOneWidget);

    await tester.tap(find.text('Jugar Solo Offline (vs Bots)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('NOSOTROS'), findsOneWidget);
    expect(find.text('ELLOS'), findsOneWidget);
  });
}
