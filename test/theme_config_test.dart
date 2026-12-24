import 'package:domino_pr/models/theme_config.dart';
import 'package:domino_pr/ui/screens/themes_screen.dart';
import 'package:domino_pr/controllers/theme_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppThemeSelection & ThemesScreen', () {
    test('Serializes and restores table, tile, custom photo, and dimness settings', () {
      const original = AppThemeSelection(
        tableThemeId: TableThemeId.fotoPropia,
        tileThemeId: TileThemeId.ebanoDorado,
        customTablePhotoPath: '/tmp/my_table.jpg',
        customTileBackPhotoPath: '/tmp/my_back.jpg',
        tablePhotoDim: 0.45,
      );

      final roundTrip = AppThemeSelection.fromJson(original.toJson());
      expect(roundTrip.tableThemeId, TableThemeId.fotoPropia);
      expect(roundTrip.tileThemeId, TileThemeId.ebanoDorado);
      expect(roundTrip.customTablePhotoPath, '/tmp/my_table.jpg');
      expect(roundTrip.customTileBackPhotoPath, '/tmp/my_back.jpg');
      expect(roundTrip.tablePhotoDim, closeTo(0.45, 0.001));
    });

    testWidgets('ThemesScreen switches table and tile presets live',
        (WidgetTester tester) async {
      final ctrl = ThemeController.instance;
      ctrl.setTableTheme(TableThemeId.marquesinaClasica);
      ctrl.setTileTheme(TileThemeId.marfilClasico);

      await tester.pumpWidget(
        MaterialApp(home: ThemesScreen(themeController: ctrl)),
      );

      expect(find.text('Temas de Mesa y Fichas'), findsOneWidget);

      final listScrollable = find.byType(Scrollable).first;

      await tester.ensureVisible(find.text('Orgullo Boricua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Orgullo Boricua'));
      await tester.pumpAndSettle();
      expect(ctrl.selection.tableThemeId, TableThemeId.banderaBoricua);

      await tester.scrollUntilVisible(
        find.text('Agregar foto desde tu galería'),
        250,
        scrollable: listScrollable,
      );
      expect(find.text('Agregar foto desde tu galería'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Ébano y Oro'),
        250,
        scrollable: listScrollable,
      );
      await tester.ensureVisible(find.text('Ébano y Oro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ébano y Oro'));
      await tester.pumpAndSettle();
      expect(ctrl.selection.tileThemeId, TileThemeId.ebanoDorado);
    });
  });
}
