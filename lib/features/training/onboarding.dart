/// Onboarding editable para el motor de rutinas.
///
/// Recolecta nivel, objetivo, días, duración, equipamiento real,
/// preferencias y restricciones. No asume salud ni datos del operador:
/// todo es declarado y editable. El resultado se guarda en el perfil
/// (Kind.profile) y se usa para generar plantillas.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../../core/routine_engine.dart';
import 'exercise_catalog.dart';

/// Muestra el asistente de onboarding y devuelve la configuración elegida.
Future<OnboardingResult?> showOnboarding(
  BuildContext context, {
  Ledger? ledger,
}) {
  final profile = ledger?.profile;
  return showDialog<OnboardingResult>(
    context: context,
    builder: (context) => _OnboardingDialog(profile: profile),
  );
}

class OnboardingResult {
  const OnboardingResult({
    required this.level,
    required this.goal,
    required this.daysPerWeek,
    required this.equipment,
    required this.restrictions,
  });

  final TrainingLevel level;
  final TrainingGoal goal;
  final int daysPerWeek;
  final Equipment equipment;
  final TrainingRestrictions restrictions;

  Map<String, Object?> toProfileFields() => {
    'trainingLevel': level.name,
    'trainingGoal': goal.name,
    'trainingDays': daysPerWeek,
    'equipment': equipment.label,
    'trainingRestrictions': restrictions.description,
    'restrictionNotes': restrictions.notes,
    'kneePain': restrictions.kneePain,
    'backPain': restrictions.backPain,
    'shoulderPain': restrictions.shoulderPain,
    'wristPain': restrictions.wristPain,
    'noJumping': restrictions.noJumping,
  };
}

class _OnboardingDialog extends StatefulWidget {
  const _OnboardingDialog({this.profile});
  final Record? profile;

  @override
  State<_OnboardingDialog> createState() => _OnboardingDialogState();
}

class _OnboardingDialogState extends State<_OnboardingDialog> {
  late TrainingLevel _level;
  late TrainingGoal _goal;
  late int _days;
  late Equipment _equipment;
  bool _kneePain = false;
  bool _backPain = false;
  bool _shoulderPain = false;
  bool _wristPain = false;
  bool _noJumping = false;
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Precarga desde el perfil si existe (edición).
    final profile = widget.profile;
    _level = TrainingLevel.values.firstWhere(
      (l) => l.name == profile?.text('trainingLevel'),
      orElse: () => TrainingLevel.beginner,
    );
    _goal = TrainingGoal.values.firstWhere(
      (g) => g.name == profile?.text('trainingGoal'),
      orElse: () => TrainingGoal.general,
    );
    _days = (profile?.number('trainingDays') ?? 3).round().clamp(2, 6);
    _equipment = Equipment.values.firstWhere(
      (e) => e.label == profile?.text('equipment'),
      orElse: () => Equipment.bodyweight,
    );
    _kneePain = profile?.flag('kneePain') ?? false;
    _backPain = profile?.flag('backPain') ?? false;
    _shoulderPain = profile?.flag('shoulderPain') ?? false;
    _wristPain = profile?.flag('wristPain') ?? false;
    _noJumping = profile?.flag('noJumping') ?? false;
    _notes.text = profile?.text('restrictionNotes') ?? '';
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  TrainingRestrictions get _restrictions => TrainingRestrictions(
    kneePain: _kneePain,
    backPain: _backPain,
    shoulderPain: _shoulderPain,
    wristPain: _wristPain,
    noJumping: _noJumping,
    notes: _notes.text,
  );

  void _submit() {
    Navigator.pop(
      context,
      OnboardingResult(
        level: _level,
        goal: _goal,
        daysPerWeek: _days,
        equipment: _equipment,
        restrictions: _restrictions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(
      'Configuración de entrenamiento',
      style: TextStyle(fontWeight: FontWeight.w800),
    ),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Todo es declarado por vos y editable en cualquier momento. '
              'La app no asume tu estado de salud ni diagnostica.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Nivel de experiencia'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final level in TrainingLevel.values)
                  ChoiceChip(
                    label: Text(level.label),
                    selected: _level == level,
                    onSelected: (_) => setState(() => _level = level),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _level.description,
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Objetivo'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final goal in TrainingGoal.values)
                  ChoiceChip(
                    label: Text(goal.label),
                    selected: _goal == goal,
                    onSelected: (_) => setState(() => _goal = goal),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Días por semana'),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final days in [2, 3, 4, 5])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('$days'),
                      selected: _days == days,
                      onSelected: (_) => setState(() => _days = days),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Equipamiento disponible'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final eq in Equipment.values)
                  ChoiceChip(
                    label: Text(eq.label),
                    selected: _equipment == eq,
                    onSelected: (_) => setState(() => _equipment = eq),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Restricciones o molestias'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilterChip(
                  label: const Text('Rodillas'),
                  selected: _kneePain,
                  onSelected: (v) => setState(() => _kneePain = v),
                ),
                FilterChip(
                  label: const Text('Espalda baja'),
                  selected: _backPain,
                  onSelected: (v) => setState(() => _backPain = v),
                ),
                FilterChip(
                  label: const Text('Hombros'),
                  selected: _shoulderPain,
                  onSelected: (v) => setState(() => _shoulderPain = v),
                ),
                FilterChip(
                  label: const Text('Muñecas'),
                  selected: _wristPain,
                  onSelected: (v) => setState(() => _wristPain = v),
                ),
                FilterChip(
                  label: const Text('Sin saltos'),
                  selected: _noJumping,
                  onSelected: (v) => setState(() => _noJumping = v),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Otras observaciones (opcional)',
                hintText: 'Ej: contrato recently, prefiero rutinas cortas…',
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _submit,
        child: const Text('Guardar y continuar'),
      ),
    ],
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: 13,
      color: ink,
    ),
  );
}

/// Muestra el formulario de entrada rápida con las opciones del onboarding.
Future<OnboardingResult?> quickSetup(BuildContext context, Ledger ledger) {
  return showOnboarding(context, ledger: ledger);
}

/// Valida la configuración antes de generar una rutina.
String? validateOnboarding(OnboardingResult result) {
  if (result.daysPerWeek < 2 || result.daysPerWeek > 6) {
    return 'Elegí entre 2 y 6 días por semana.';
  }
  final engine = const RoutineEngine();
  if (!engine.canApprove(result.restrictions)) {
    return 'Las observaciones ingresadas requieren evaluación profesional '
        'antes de entrenar. Consultá a un médico o fisioterapeuta.';
  }
  return null;
}
