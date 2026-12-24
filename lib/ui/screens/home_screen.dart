import 'package:material_ui/material_ui.dart';

import '../../controllers/game_controller.dart';
import '../../controllers/theme_controller.dart';
import '../theme/pr_theme.dart';
import 'game_screen.dart';
import 'local_lobby_screen.dart';
import 'rules_config_sheet.dart';
import 'themes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController _nameController;

  GameController get _ctrl => widget.controller;
  ThemeController get _themes => ThemeController.instance;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _ctrl.playerName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _syncName() {
    _ctrl.setPlayerName(_nameController.text);
  }

  Future<void> _startSolo() async {
    _syncName();
    await _ctrl.startSoloMatch();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GameScreen(controller: _ctrl)),
    );
  }

  void _openLobby(LocalLobbyRole role) {
    _syncName();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LocalLobbyScreen(controller: _ctrl, role: role),
      ),
    );
  }

  void _openRules() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RulesConfigSheet(
        initialRules: _ctrl.rules,
        onApply: _ctrl.setRules,
      ),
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
    return AnimatedBuilder(
      animation: Listenable.merge([_ctrl, _themes]),
      builder: (context, _) {
        final rules = _ctrl.rules;
        final themeSel = _themes.selection;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0C1F3E),
                  Color(0xFF091426),
                  Color(0xFF0D2820),
                ],
              ),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  _buildHeroBanner(),
                  const SizedBox(height: 18),
                  _buildNameInput(),
                  const SizedBox(height: 12),
                  _buildRulesCard(rules),
                  const SizedBox(height: 10),
                  _buildThemesCard(
                    tableName: themeSel.tableSpec.name,
                    tileName: themeSel.tileSpec.name,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _startSolo,
                      icon: const Icon(Icons.play_circle_filled_rounded,
                          size: 24),
                      label: const Text('Jugar Solo Offline (vs Bots)'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(child: Divider(color: Colors.white12)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'MULTIJUGADOR LOCAL (ANDROID ↔ IPHONE)',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.white12)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _LocalActionCard(
                          icon: Icons.wifi_tethering_rounded,
                          title: 'Crear Mesa',
                          subtitle: 'Anfitrión local',
                          accent: PRTheme.prBlue,
                          onTap: () => _openLobby(LocalLobbyRole.host),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _LocalActionCard(
                          icon: Icons.group_add_rounded,
                          title: 'Unirse a Mesa',
                          subtitle: 'Wi-Fi / Hotspot',
                          accent: PRTheme.prRed,
                          onTap: () => _openLobby(LocalLobbyRole.join),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded,
                            color: PRTheme.goldAccent, size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Juega sin internet conectando teléfonos Android e iPhone al mismo Wi-Fi o al Hotspot de un jugador. Si son 2 o 3 amigos, los bots llenan los asientos vacíos.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            PRTheme.prBlue.withValues(alpha: 0.36),
            PRTheme.woodDark,
            PRTheme.prRed.withValues(alpha: 0.30),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: PRTheme.goldAccent.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/logo_capicu_pr.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: PRTheme.goldAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'PUERTO RICO · DOBLE 6',
                        style: TextStyle(
                          color: PRTheme.goldAccent,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: _ctrl.toggleMute,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          _ctrl.isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          size: 20,
                          color: _ctrl.isMuted
                              ? Colors.white38
                              : PRTheme.goldAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  '¡Capicú! PR',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Dominó de Marquesina · Sonido real, mesa en cruz y juego local.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameInput() {
    return TextField(
      controller: _nameController,
      textCapitalization: TextCapitalization.words,
      onChanged: _ctrl.setPlayerName,
      decoration: InputDecoration(
        labelText: 'Tu nombre en la mesa',
        prefixIcon: const Icon(Icons.person_outline_rounded,
            color: PRTheme.goldAccent),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildRulesCard(dynamic rules) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _openRules,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: PRTheme.goldAccent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: PRTheme.goldAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rules.presetLabel as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Capicú +${rules.capicuBonus} · Chuchazo +${rules.chuchazoBonus} · Pase +${rules.paseCorridoBonus}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemesCard({
    required String tableName,
    required String tileName,
  }) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _openThemes,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: PRTheme.prBlue.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.palette_rounded,
                  color: PRTheme.goldAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Temas de Mesa y Fichas',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$tableName · $tileName (o tu foto)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocalActionCard extends StatelessWidget {
  const _LocalActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.55)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: PRTheme.goldAccent, size: 28),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
