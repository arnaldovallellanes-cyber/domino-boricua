import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../controllers/game_controller.dart';
import '../../models/game_state.dart';
import '../../network/local_protocol.dart';
import '../theme/pr_theme.dart';
import 'game_screen.dart';
import 'rules_config_sheet.dart';

enum LocalLobbyRole { host, join }

/// Local Wi-Fi / Hotspot lobby supporting cross-platform Android <-> iPhone
/// connections with zero internet required.
class LocalLobbyScreen extends StatefulWidget {
  const LocalLobbyScreen({
    super.key,
    required this.controller,
    required this.role,
  });

  final GameController controller;
  final LocalLobbyRole role;

  @override
  State<LocalLobbyScreen> createState() => _LocalLobbyScreenState();
}

class _LocalLobbyScreenState extends State<LocalLobbyScreen> {
  final TextEditingController _ipController = TextEditingController();
  bool _navigatedToGame = false;

  GameController get _ctrl => widget.controller;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onControllerUpdate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.role == LocalLobbyRole.host) {
        _ctrl.hostLocalTable();
      } else {
        _ctrl.startScanningTables();
      }
    });
  }

  void _onControllerUpdate() {
    if (!mounted) return;
    final state = _ctrl.state;
    if (state != null &&
        state.phase == MatchPhase.playing &&
        !_navigatedToGame) {
      _navigatedToGame = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameScreen(controller: _ctrl),
        ),
      );
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onControllerUpdate);
    _ipController.dispose();
    if (!_navigatedToGame) {
      _ctrl.stopScanningTables();
    }
    super.dispose();
  }

  Future<void> _handleBack() async {
    await _ctrl.leaveSession();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final isConnectedLobby = _ctrl.state != null &&
              (_ctrl.isHost || _ctrl.isClient);

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _handleBack,
              ),
              title: Text(
                widget.role == LocalLobbyRole.host
                    ? 'Crear Mesa Local'
                    : 'Unirse a Mesa Local',
              ),
            ),
            body: SafeArea(
              child: isConnectedLobby
                  ? _buildSeatedLobby(_ctrl.state!)
                  : _buildDiscoveryAndJoin(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDiscoveryAndJoin() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: PRTheme.prBlue.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: PRTheme.prBlue.withValues(alpha: 0.45)),
          ),
          child: const Row(
            children: [
              Icon(Icons.wifi_tethering_rounded,
                  color: PRTheme.goldAccent, size: 30),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Conecta Android y iPhone al mismo Wi-Fi o al Hotspot de un celular. No necesita internet.',
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (_ctrl.statusError != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PRTheme.prRed.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: PRTheme.prRed),
            ),
            child: Text(_ctrl.statusError!),
          ),
          const SizedBox(height: 14),
        ],
        Row(
          children: [
            const Text(
              'Mesas detectadas cerca',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _ctrl.startScanningTables(),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Buscar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_ctrl.discoveredTables.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Buscando mesas en tu Wi-Fi / Hotspot...',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Si el Hotspot bloquea búsqueda automática, escribe la IP del anfitrión abajo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final table in _ctrl.discoveredTables)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: PRTheme.goldAccent,
                  foregroundColor: PRTheme.prNavy,
                  child: Text(
                    '${table.humanCount}/4',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                title: Text(
                  'Mesa de ${table.hostName} (#${table.roomCode})',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${table.rulesLabel} · ${table.hostIp}:${table.port}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: ElevatedButton(
                  onPressed: _ctrl.isConnecting
                      ? null
                      : () => _ctrl.joinLocalTable(
                            hostIp: table.hostIp,
                            port: table.port,
                          ),
                  child: const Text('Entrar'),
                ),
              ),
            ),
        const SizedBox(height: 22),
        const Text(
          'Conexión directa por IP (Android ↔ iPhone)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ipController,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  hintText: 'Ej. 192.168.1.25',
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.07),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: _ctrl.isConnecting
                  ? null
                  : () {
                      final ip = _ipController.text.trim();
                      if (ip.isEmpty) return;
                      _ctrl.joinLocalTable(
                        hostIp: ip,
                        port: kDefaultDominoPort,
                      );
                    },
              child: _ctrl.isConnecting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Conectar'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSeatedLobby(DominoGameState state) {
    final hostIp = _ctrl.hostIp ?? '127.0.0.1';
    final roomCode = _ctrl.roomCode ?? '----';
    final humanCount = state.seats.where((s) => !s.isBot).length;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: PRTheme.goldAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'SALA #$roomCode',
                        style: const TextStyle(
                          color: PRTheme.prNavy,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$humanCount / 4 personas',
                      style: const TextStyle(
                        color: PRTheme.goldAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'IP Local para Android / iPhone:',
                            style: TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                          Text(
                            '$hostIp:${_ctrl.hostPort}',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copiar IP',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: hostIp));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('IP copiada para compartir en la mesa'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded,
                          color: PRTheme.goldAccent),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Reglas: ${state.rules.presetLabel} · Capicú +${state.rules.capicuBonus} · Pase +${state.rules.paseCorridoBonus}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (_ctrl.isHost)
                      TextButton(
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => RulesConfigSheet(
                              initialRules: state.rules,
                              onApply: _ctrl.setRules,
                            ),
                          );
                        },
                        child: const Text('Cambiar'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Asientos de la mesa (2 vs 2)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 4),
        const Text(
          'Los asientos libres se juegan con Bots automáticamente. Toca un asiento libre para cambiar de pareja.',
          style: TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 12),
        for (final seat in state.seats)
          _SeatTile(
            seat: seat,
            isMe: seat.seatIndex == _ctrl.mySeat,
            canSwitchTo: _ctrl.isClient && seat.isBot && seat.seatIndex != 0,
            onTap: () => _ctrl.selectLobbySeat(seat.seatIndex),
          ),
        const SizedBox(height: 22),
        if (_ctrl.isHost)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _ctrl.startLocalMatch(),
              icon: const Icon(Icons.play_arrow_rounded, size: 24),
              label: const Text('Repartir Fichas y Empezar'),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text(
                  'Esperando que el anfitrión reparta las fichas...',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({
    required this.seat,
    required this.isMe,
    required this.canSwitchTo,
    required this.onTap,
  });

  final PlayerSeat seat;
  final bool isMe;
  final bool canSwitchTo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isTeamA = seat.teamIndex == 0;
    final teamColor = isTeamA ? PRTheme.prBlue : PRTheme.prRed;
    final teamLabel = isTeamA ? 'Nosotros' : 'Ellos';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: canSwitchTo ? onTap : null,
        leading: CircleAvatar(
          backgroundColor: teamColor.withValues(alpha: 0.25),
          foregroundColor: Colors.white,
          child: Icon(seat.isBot ? Icons.smart_toy_outlined : Icons.person),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                seat.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            if (isMe) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: PRTheme.goldAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'TÚ',
                  style: TextStyle(
                    color: PRTheme.prNavy,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          '${seat.compassLabel} · Equipo $teamLabel',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: canSwitchTo
            ? const Text(
                'Sentarme aquí',
                style: TextStyle(
                  color: PRTheme.goldAccent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              )
            : Icon(
                seat.isBot ? Icons.memory_rounded : Icons.wifi_rounded,
                color: seat.isBot ? Colors.white38 : const Color(0xFF4ADE80),
                size: 18,
              ),
      ),
    );
  }
}
