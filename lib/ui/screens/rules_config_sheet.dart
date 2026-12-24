import 'package:material_ui/material_ui.dart';

import '../../models/pr_rules.dart';
import '../theme/pr_theme.dart';

/// Modal sheet to pick and customize Puerto Rico domino rules (Clásico 200,
/// Ponceño / Capicú 500, Rápido 100, and custom bonuses).
class RulesConfigSheet extends StatefulWidget {
  const RulesConfigSheet({
    super.key,
    required this.initialRules,
    required this.onApply,
  });

  final PRRulesConfig initialRules;
  final ValueChanged<PRRulesConfig> onApply;

  @override
  State<RulesConfigSheet> createState() => _RulesConfigSheetState();
}

class _RulesConfigSheetState extends State<RulesConfigSheet> {
  late PRRulesConfig _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialRules;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0E1D34),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Reglas y Puntos — Estilo Puerto Rico',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Escoge un estilo clásico de la Isla o ajusta los bonos de tu marquesina.',
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PresetChip(
                    label: 'Clásico PR (200)',
                    selected: _draft.preset == PRRulesPreset.clasico200,
                    onTap: () => setState(() {
                      _draft = PRRulesConfig.clasico200();
                    }),
                  ),
                  _PresetChip(
                    label: 'Ponceño / Capicú (500)',
                    selected: _draft.preset == PRRulesPreset.ponceno500,
                    onTap: () => setState(() {
                      _draft = PRRulesConfig.ponceno500();
                    }),
                  ),
                  _PresetChip(
                    label: 'Rápido (100)',
                    selected: _draft.preset == PRRulesPreset.rapido100,
                    onTap: () => setState(() {
                      _draft = PRRulesConfig.rapido100();
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _NumberPickerTile(
                title: 'Meta para ganar',
                subtitle: 'Puntos totales de la pareja',
                value: _draft.targetScore,
                options: const [100, 150, 200, 300, 500],
                onChanged: (v) =>
                    setState(() => _draft = _draft.copyWith(targetScore: v)),
              ),
              _NumberPickerTile(
                title: 'Bono Capicú',
                subtitle: 'Ganar con ficha jugable en ambos extremos',
                value: _draft.capicuBonus,
                options: const [0, 25, 30, 50, 100],
                onChanged: (v) =>
                    setState(() => _draft = _draft.copyWith(capicuBonus: v)),
              ),
              _NumberPickerTile(
                title: 'Bono Chuchazo (0-0)',
                subtitle: 'Cerrar la mano con el doble blanco',
                value: _draft.chuchazoBonus,
                options: const [0, 25, 50, 100],
                onChanged: (v) =>
                    setState(() => _draft = _draft.copyWith(chuchazoBonus: v)),
              ),
              _NumberPickerTile(
                title: 'Bono Pase Corrido',
                subtitle: 'Dar pase a los otros 3 jugadores seguidos',
                value: _draft.paseCorridoBonus,
                options: const [0, 25, 30, 50],
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(paseCorridoBonus: v),
                ),
              ),
              _NumberPickerTile(
                title: 'Bono Primer Pase',
                subtitle: 'Primer pase provocado en cada mano',
                value: _draft.firstPassBonus,
                options: const [0, 25, 30],
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(firstPassBonus: v),
                ),
              ),
              const Divider(color: Colors.white12, height: 24),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Premios por manos (25/50/75/100)'),
                subtitle: const Text(
                  'Estilo Ponceño: bonifica las primeras 4 manos ganadas',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                value: _draft.enableHandPremios,
                activeThumbColor: PRTheme.goldAccent,
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(enableHandPremios: v),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Contar todas las fichas sobrantes'),
                subtitle: const Text(
                  'Regla PR: suma las pintas de los 3 jugadores restantes (incluye pareja)',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                value: _draft.countAllRemainingPips,
                activeThumbColor: PRTheme.goldAccent,
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(countAllRemainingPips: v),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    widget.onApply(_draft);
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Guardar Reglas de Mesa'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: PRTheme.goldAccent,
      labelStyle: TextStyle(
        color: selected ? PRTheme.prNavy : Colors.white,
        fontWeight: FontWeight.w700,
      ),
      backgroundColor: Colors.white.withValues(alpha: 0.08),
    );
  }
}

class _NumberPickerTile extends StatelessWidget {
  const _NumberPickerTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final int value;
  final List<int> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(subtitle,
                    style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
          DropdownButton<int>(
            value: options.contains(value) ? value : options.first,
            dropdownColor: const Color(0xFF142847),
            borderRadius: BorderRadius.circular(12),
            items: [
              for (final opt in options)
                DropdownMenuItem(
                  value: opt,
                  child: Text(
                    opt == 0 ? 'Off' : '+$opt',
                    style: const TextStyle(
                      color: PRTheme.goldAccent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}
