/// Página del planificador semanal (HI04.2).
///
/// Muestra calendario semanal con sesiones distribuidas, días de descanso,
/// calentamiento y vuelta a la calma. Permite editar y reprogramar sesiones.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../../core/routine_engine.dart';
import '../../core/weekly_planner.dart';
import 'exercise_catalog.dart';
import '../records/records.dart';

class WeeklyPlanPage extends StatefulWidget {
  const WeeklyPlanPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  State<WeeklyPlanPage> createState() => _WeeklyPlanPageState();
}

class _WeeklyPlanPageState extends State<WeeklyPlanPage> {
  final _planner = const WeeklyPlanner();
  WeeklyPlan? _plan;

  @override
  void initState() {
    super.initState();
    _generatePlan();
  }

  void _generatePlan() {
    final profile = widget.ledger.profile;
    if (profile == null) return;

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

    setState(() {
      _plan = _planner.generate(
        level: level,
        daysPerWeek: days,
        equipment: equipment,
        restrictions: restrictions,
        goal: goal,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    if (plan == null) {
      return const Panel(
        child: Center(
          child: Text(
            'Configurá tu entrenamiento en el perfil para generar un plan.',
            style: TextStyle(color: muted),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Plan semanal',
          description: plan.explanation,
          action: FilledButton.icon(
            onPressed: _generatePlan,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Regenerar'),
          ),
        ),
        const SizedBox(height: 20),
        // Calendario semanal
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Calendario semanal'),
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
              const SectionHeading('Distribución de volumen'),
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
    final isRest = session == null;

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
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: lilac,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                session.type == SessionType.rest
                    ? Icons.bed_outlined
                    : Icons.fitness_center_rounded,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 8),
              Text(
                session.type.label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            session.template.title,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            '${session.template.exercises.length} ejercicios · '
            '${session.warmup.length} calentamiento · '
            '${session.cooldown.length} vuelta a la calma',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
        ],
      ),
    );
  }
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
                  '${entry.value.toStringAsFixed(1)}%',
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
