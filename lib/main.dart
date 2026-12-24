import 'package:material_ui/material_ui.dart';

import 'controllers/game_controller.dart';
import 'controllers/theme_controller.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme/pr_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DominoBoricuaApp());
}

class DominoBoricuaApp extends StatefulWidget {
  const DominoBoricuaApp({super.key});

  @override
  State<DominoBoricuaApp> createState() => _DominoBoricuaAppState();
}

class _DominoBoricuaAppState extends State<DominoBoricuaApp> {
  final GameController _controller = GameController();

  @override
  void initState() {
    super.initState();
    ThemeController.instance.loadSaved();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '¡Capicú! PR — Dominó de Marquesina',
      debugShowCheckedModeBanner: false,
      theme: PRTheme.buildTheme(),
      home: HomeScreen(controller: _controller),
    );
  }
}
