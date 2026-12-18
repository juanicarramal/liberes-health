/// Calendario de entrenamiento y detalle de las sesiones sugeridas.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../../core/routine_engine.dart';
import '../../core/weekly_planner.dart';
import 'exercise_catalog.dart';

class WeeklyPlanPage extends StatelessWidget {
  const WeeklyPlanPage(this.ledger, {super.key});
  final Ledger ledger;

  static const _planner = WeeklyPlanner();

  Future<void> _editDays(
    BuildContext context,
    int frequency,
    Set<WeekDay> preferred,
  ) async {
    final selected = {...preferred};
    final result = await showDialog<Set<WeekDay>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Días preferidos'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Elegí $frequency días para entrenar.'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final day in WeekDay.values)
                      FilterChip(
                        label: Text(day.label),
                        selected: selected.contains(day),
                        onSelected:
                            selected.length == frequency &&
                                !selected.contains(day)
                            ? null
                            : (active) => update(() {
                                if (active) {
                                  selected.add(day);
                                } else {
                                  selected.remove(day);
                                }
                              }),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, <WeekDay>{}),
              child: const Text('Usar distribución automática'),
            ),
            FilledButton(
              onPressed: selected.length == frequency
                  ? () => Navigator.pop(context, selected)
                  : null,
              child: const Text('Guardar días'),
            ),
          ],
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    final profile = ledger.profile;
    if (profile == null) return;
    ledger.save(
      ledger.create(Kind.profile, {
        ...profile.fields,
        'trainingPreferredDays': WeekDay.values
            .where(result.contains)
            .map((day) => day.name)
            .join(','),
      }),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ledger,
    builder: (context, _) => _buildPlan(context),
  );

  Widget _buildPlan(BuildContext context) {
    final profile = ledger.profile;
    if (profile == null) {
      return const Panel(
        child: Text(
          'Configurá tu entrenamiento en el perfil para generar un plan.',
        ),
      );
    }

    final level = TrainingLevel.values.firstWhere(
      (l) => l.name == profile.text('trainingLevel'),
      orElse: () => TrainingLevel.beginner,
    );
    final goal = TrainingGoal.values.firstWhere(
      (g) => g.name == profile.text('trainingGoal'),
      orElse: () => TrainingGoal.general,
    );
    final days = (profile.number('trainingDays') ?? 3).round().clamp(2, 6);
    final equipment = Equipment.values.firstWhere(
      (e) => e.label == profile.text('equipment'),
      orElse: () => Equipment.bodyweight,
    );

    final restrictions = TrainingRestrictions(
      kneePain: profile.flag('kneePain'),
      backPain: profile.flag('backPain'),
      shoulderPain: profile.flag('shoulderPain'),
      wristPain: profile.flag('wristPain'),
      noJumping: profile.flag('noJumping'),
      notes: profile.text('restrictionNotes'),
    );

    final storedDays = profile.text('trainingPreferredDays').split(',');
    final stored = WeekDay.values.where((day) => storedDays.contains(day.name));
    final preferred = stored.length == days ? stored.toSet() : <WeekDay>{};
    final plan = _planner.generate(
      level: level,
      daysPerWeek: days,
      equipment: equipment,
      restrictions: restrictions,
      goal: goal,
      preferredDays: preferred.toList(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Plan semanal',
          description: plan.explanation,
          action: FilledButton.icon(
            onPressed: () => _editDays(context, days, preferred),
            icon: const Icon(Icons.edit_calendar_outlined),
            label: const Text('Elegir días'),
          ),
        ),
        const SizedBox(height: 20),
        // Calendario semanal
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading(
                'Calendario semanal',
                subtitle: preferred.isEmpty
                    ? 'Distribución automática'
                    : 'Según tus días preferidos',
              ),
              const SizedBox(height: 16),
              _WeeklyCalendar(plan: plan),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Distribución de volumen
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading(
                'Distribución de volumen',
                subtitle:
                    'Proporción de series planificadas por tipo de sesión',
              ),
              const SizedBox(height: 16),
              _VolumeDistribution(plan: plan),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Días de descanso
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Días de descanso'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final day in plan.restDays)
                    Chip(
                      label: Text(day.label),
                      backgroundColor: mint,
                      avatar: const Icon(Icons.bed_outlined, size: 18),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeeklyCalendar extends StatelessWidget {
  const _WeeklyCalendar({required this.plan});
  final WeeklyPlan plan;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final day in WeekDay.values) ...[
          _DayRow(day: day, session: plan.sessionOn(day)),
          const Divider(height: 1),
        ],
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.day, this.session});
  final WeekDay day;
  final PlannedSession? session;

  @override
  Widget build(BuildContext context) {
    final hasSession = session != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              day.label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: hasSession
                ? _SessionCard(session: session!)
                : const Text(
                    'Descanso',
                    style: TextStyle(color: muted, fontStyle: FontStyle.italic),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session});
  final PlannedSession session;

  @override
  Widget build(BuildContext context) {
    final exercises = session.template.exercises;
    final sets = exercises.fold<int>(0, (sum, entry) => sum + entry.sets);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      expandedAlignment: Alignment.centerLeft,
      title: Text(
        session.type.label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
      subtitle: Text('${exercises.length} ejercicios · $sets series'),
      children: [
        Text(session.template.title),
        const SizedBox(height: 8),
        if (session.warmup.isNotEmpty) _Phase('Calentamiento', session.warmup),
        for (final entry in exercises)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.exercise.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${entry.sets} series × ${entry.repRangeMin}–'
                  '${entry.repRangeMax} reps · RPE ${entry.targetRpe} · '
                  '${entry.restSeconds} s de descanso',
                ),
              ],
            ),
          ),
        if (exercises.isEmpty)
          const Text('Sin ejercicios para esta configuración.'),
        if (session.cooldown.isNotEmpty)
          _Phase('Vuelta a la calma', session.cooldown),
      ],
    );
  }
}

class _Phase extends StatelessWidget {
  const _Phase(this.title, this.exerciseIds);
  final String title;
  final List<String> exerciseIds;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        for (final id in exerciseIds)
          if (exerciseById(id) case final exercise?) Text(exercise.name),
      ],
    ),
  );
}

class _VolumeDistribution extends StatelessWidget {
  const _VolumeDistribution({required this.plan});
  final WeeklyPlan plan;

  @override
  Widget build(BuildContext context) {
    if (plan.volumeDistribution.isEmpty) {
      return const Text(
        'Sin datos de volumen',
        style: TextStyle(color: muted),
      );
    }

    return Column(
      children: [
        for (final entry in plan.volumeDistribution.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 120,
                  child: Text(
                    entry.key.label,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: entry.value / 100,
                      minHeight: 8,
                      backgroundColor: canvas,
                      valueColor: const AlwaysStoppedAnimation(accent),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${decimal(entry.value)}%',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
