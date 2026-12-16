import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart'
    show Kind, Record, parseDay, shortDate, parseDecimal;
import '../profile/profile.dart';
import '../records/records.dart';

const _catalogue = <String, List<String>>{
  'Peso corporal': ['Sentadilla a silla', 'Flexión contra pared', 'Plancha'],
  'Bandas elásticas': [
    'Remo con banda',
    'Press con banda',
    'Bisagra con banda',
  ],
  'Mancuernas': [
    'Remo con mancuerna',
    'Press con mancuernas',
    'Sentadilla con mancuerna',
  ],
  'Gimnasio': ['Remo en polea', 'Prensa de piernas', 'Jalón en polea'],
};

class TrainingPage extends StatefulWidget {
  const TrainingPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  State<TrainingPage> createState() => _TrainingPageState();
}

class _TrainingPageState extends State<TrainingPage> {
  String? _equipment;
  String? _place;

  Future<void> _routine(String equipment, {String? initialExercise}) {
    final restrictions = widget.ledger.profile?.text('restrictions') ?? '';
    return showEntryForm(
      context,
      title: 'Crear rutina',
      submit: 'Guardar rutina',
      description: restrictions.isEmpty
          ? 'Elegí el primer ejercicio de tu rutina. Podrás agregar más después.'
          : 'Restricciones que informaste: $restrictions',
      checkLabel: 'Apruebo este ejercicio para mi rutina.',
      fields: [
        const InputSpec('title', 'Nombre de la rutina'),
        InputSpec(
          'place',
          'Lugar',
          initial: _place ?? (equipment == 'Gimnasio' ? 'Gimnasio' : 'Casa'),
          options: const ['Casa', 'Gimnasio'],
        ),
        InputSpec(
          'exercise',
          'Ejercicio',
          initial: initialExercise ?? '',
          options: _catalogue[equipment]!,
        ),
        InputSpec(
          'targetSets',
          'Series objetivo',
          numeric: true,
          initial: '3',
          validate: (s) => checkDecimal(s, min: 1, integer: true),
        ),
        InputSpec(
          'repRangeMin',
          'Repeticiones mínimas',
          numeric: true,
          initial: '8',
          validate: (s) => checkDecimal(s, min: 1, integer: true),
        ),
        InputSpec(
          'repRangeMax',
          'Repeticiones máximas',
          numeric: true,
          initial: '12',
          validate: (s) => checkDecimal(s, min: 1, integer: true),
        ),
        InputSpec(
          'targetRpe',
          'RPE objetivo (0–10)',
          numeric: true,
          initial: '8',
          validate: (s) => checkDecimal(s, min: 1, max: 10),
        ),
        InputSpec(
          'restTime',
          'Descanso objetivo (segundos)',
          numeric: true,
          initial: '90',
          validate: (s) => checkDecimal(s, min: 0),
        ),
      ],
      onSave: (fields) => widget.ledger.save(
        widget.ledger.create(Kind.routine, {
          ...fields,
          'equipment': equipment,
          'approved': true,
          'approvedRestrictions': restrictions,
          'exerciseCount': 1,
        }),
      ),
    );
  }

  Future<void> _addExerciseToRoutine(Record routine) {
    final restrictions = widget.ledger.profile?.text('restrictions') ?? '';
    final equipment = routine.text('equipment');
    final nextOrder = widget.ledger.records(Kind.routineExercise)
        .where((e) => e.text('routineId') == routine.id)
        .length;
    return showEntryForm(
      context,
      title: 'Agregar ejercicio a "${routine.text('title')}"',
      submit: 'Agregar ejercicio',
      description: restrictions.isEmpty
          ? 'Sumá otro ejercicio a tu rutina.'
          : 'Restricciones que informaste: $restrictions',
      checkLabel: 'Apruebo este ejercicio para mi rutina.',
      fields: [
        InputSpec(
          'exercise',
          'Ejercicio',
          options: _catalogue[equipment]!,
        ),
        InputSpec(
          'targetSets',
          'Series objetivo',
          numeric: true,
          initial: '3',
          validate: (s) => checkDecimal(s, min: 1, integer: true),
        ),
        InputSpec(
          'repRangeMin',
          'Repeticiones mínimas',
          numeric: true,
          initial: '8',
          validate: (s) => checkDecimal(s, min: 1, integer: true),
        ),
        InputSpec(
          'repRangeMax',
          'Repeticiones máximas',
          numeric: true,
          initial: '12',
          validate: (s) => checkDecimal(s, min: 1, integer: true),
        ),
        InputSpec(
          'targetRpe',
          'RPE objetivo (0–10)',
          numeric: true,
          initial: '8',
          validate: (s) => checkDecimal(s, min: 1, max: 10),
        ),
        InputSpec(
          'restTime',
          'Descanso objetivo (segundos)',
          numeric: true,
          initial: '90',
          validate: (s) => checkDecimal(s, min: 0),
        ),
      ],
      onSave: (fields) {
        final newCount = nextOrder + 1;
        widget.ledger.save(
          widget.ledger.create(Kind.routineExercise, {
            ...fields,
            'routineId': routine.id,
            'equipment': equipment,
            'order': nextOrder,
          }),
        );
        // Update exercise count on routine
        widget.ledger.save(
          widget.ledger.create(Kind.routine, {
            'title': routine.text('title'),
            'place': routine.text('place'),
            'equipment': equipment,
            'approved': true,
            'approvedRestrictions': restrictions,
            'exerciseCount': newCount,
          }, origin: routine.origin),
        );
      },
    );
  }

  Future<void> _session(Record routine) async {
    final restrictions = widget.ledger.profile?.text('restrictions') ?? '';
    final requiresApproval =
        !routine.flag('approved') ||
        restrictions != routine.text('approvedRestrictions');

    final routineExercises = widget.ledger.records(Kind.routineExercise)
        .where((e) => e.text('routineId') == routine.id)
        .toList()
      ..sort((a, b) => (a.number('order') ?? 0).compareTo(b.number('order') ?? 0));

    if (routineExercises.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Esta rutina no tiene ejercicios. Agregá al menos uno.')),
        );
      }
      return;
    }

    final exerciseFields = <InputSpec>[];
    for (var i = 0; i < routineExercises.length; i++) {
      final ex = routineExercises[i];
      final exerciseName = ex.text('exercise');
      final targetSets = ex.number('targetSets')?.round() ?? 3;
      for (var set = 1; set <= targetSets; set++) {
        exerciseFields.addAll([
          if (set == 1)
            InputSpec(
              'exercise_$i',
              'Ejercicio ${i + 1}: $exerciseName',
            ),
          InputSpec(
            'load_${i}_$set',
            'Serie $set — Carga (kg)',
            numeric: true,
            required: false,
            validate: (s) => checkDecimal(s),
          ),
          InputSpec(
            'reps_${i}_$set',
            'Serie $set — Repeticiones',
            numeric: true,
            validate: (s) => checkDecimal(s, min: 1, integer: true),
          ),
          InputSpec(
            'rpe_${i}_$set',
            'Serie $set — RPE (0–10)',
            numeric: true,
            required: false,
            validate: (s) => checkDecimal(s, max: 10),
          ),
          InputSpec(
            'rest_${i}_$set',
            'Serie $set — Descanso (s)',
            numeric: true,
            required: false,
            validate: (s) => checkDecimal(s),
          ),
          InputSpec(
            'duration_${i}_$set',
            'Serie $set — Duración (min)',
            numeric: true,
            required: false,
            validate: (s) => checkDecimal(s),
          ),
          InputSpec(
            'pain_${i}_$set',
            'Serie $set — Dolor (0–10)',
            numeric: true,
            required: false,
            validate: (s) => checkDecimal(s, max: 10),
          ),
        ]);
      }
    }

    return showEntryForm(
      context,
      title: 'Registrar sesión: ${routine.text('title')}',
      description: requiresApproval && restrictions.isNotEmpty
          ? 'Restricciones que informaste: $restrictions'
          : '${routineExercises.length} ejercicios · ${routine.text('place')} · ${routine.text('equipment')}',
      checkLabel: requiresApproval
          ? 'Apruebo estos ejercicios con mis restricciones actuales.'
          : null,
      fields: [
        dateInput(),
        ...exerciseFields,
      ],
      onSave: (fields) {
        final session = widget.ledger.create(Kind.session, {
          'title': routine.text('title'),
          'routineId': routine.id,
          'approvedRestrictions': restrictions,
          'exerciseCount': routineExercises.length,
        }, date: parseDay(fields['date']!));
        widget.ledger.save(session);

        // Save each exercise series
        for (var i = 0; i < routineExercises.length; i++) {
          final ex = routineExercises[i];
          final exerciseName = ex.text('exercise');
          final equipment = ex.text('equipment');
          final targetSets = ex.number('targetSets')?.round() ?? 3;
          for (var set = 1; set <= targetSets; set++) {
            final load = parseDecimal(fields['load_${i}_$set'] ?? '');
            final reps = parseDecimal(fields['reps_${i}_$set'] ?? '');
            final rpe = parseDecimal(fields['rpe_${i}_$set'] ?? '');
            final rest = parseDecimal(fields['rest_${i}_$set'] ?? '');
            final duration = parseDecimal(fields['duration_${i}_$set'] ?? '');
            final pain = parseDecimal(fields['pain_${i}_$set'] ?? '');

            widget.ledger.save(
              widget.ledger.create(Kind.sessionExercise, {
                'sessionId': session.id,
                'exercise': exerciseName,
                'equipment': equipment,
                'setNumber': set,
                'load': load,
                'reps': reps,
                'rpe': rpe,
                'rest': rest,
                'duration': duration,
                'pain': pain,
              }, date: session.date),
            );
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final preference = ledger.profile?.text('equipment') ?? '';
    final equipment =
        _equipment ??
        (equipmentOptions.contains(preference)
            ? preference
            : equipmentOptions.first);
    final routines = ledger.records(Kind.routine);
    final sessions = ledger.records(Kind.session);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Entrenamiento',
          description: 'Armá rutinas multi-ejercicio y registrá series heterogéneas por sesión.',
          action: FilledButton.icon(
            onPressed: () => _routine(equipment),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Crear rutina'),
          ),
        ),
        const SizedBox(height: 23),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Ejercicios por equipamiento'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final item in equipmentOptions)
                    ChoiceChip(
                      label: Text(item),
                      selected: equipment == item,
                      onSelected: (_) => setState(() {
                        _equipment = item;
                        _place = item == 'Gimnasio' ? 'Gimnasio' : 'Casa';
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              for (final exercise in _catalogue[equipment]!)
                EntryRow(
                  icon: Icons.fitness_center_rounded,
                  title: exercise,
                  detail: equipment,
                  trailing: const Icon(Icons.add_rounded, color: accent),
                  onTap: () => _routine(equipment, initialExercise: exercise),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Mis rutinas'),
              const SizedBox(height: 9),
              if (routines.isEmpty)
                const Text(
                  'Todavía no guardaste rutinas.',
                  style: TextStyle(color: muted),
                ),
              for (final routine in routines) ...[
                (() {
                  final routineExercises = widget.ledger.records(Kind.routineExercise)
                      .where((e) => e.text('routineId') == routine.id)
                      .toList()
                    ..sort((a, b) => (a.number('order') ?? 0).compareTo(b.number('order') ?? 0));
                  final exerciseWidgets = <Widget>[
                    for (final ex in routineExercises)
                      Padding(
                        padding: const EdgeInsets.only(left: 56, top: 4, bottom: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.fitness_center_rounded, size: 16, color: muted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${ex.text('exercise')}: ${ex.number('targetSets')?.round() ?? 0} series × ${ex.number('repRangeMin')?.round() ?? 0}–${ex.number('repRangeMax')?.round() ?? 0} reps · RPE ${ex.number('targetRpe')?.toStringAsFixed(1) ?? '—'} · ${ex.number('restTime')?.round() ?? 0}s',
                                style: const TextStyle(fontSize: 11, color: muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ];
                  return Column(
                    children: [
                      EntryRow(
                        icon: Icons.play_arrow_rounded,
                        title: routine.text('title'),
                        detail:
                            '${routine.text('exerciseCount')} ejercicios · ${routine.text('place')} · ${routine.text('equipment')}',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline, color: accent, size: 20),
                              tooltip: 'Agregar ejercicio',
                              onPressed: () => _addExerciseToRoutine(routine),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: muted),
                          ],
                        ),
                        onTap: () => _session(routine),
                      ),
                      ...exerciseWidgets,
                      const Divider(height: 1, color: border),
                    ],
                  );
                })(),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Sesiones registradas'),
              const SizedBox(height: 9),
              if (sessions.isEmpty)
                const Text(
                  'Registrá tu primera sesión desde una rutina.',
                  style: TextStyle(color: muted),
                ),
              for (final session in sessions)
                EntryRow(
                  icon: Icons.check_circle_outline_rounded,
                  title: recordTitle(session),
                  detail:
                      '${shortDate(session.date)} · ${recordDetail(session)}',
                  onTap: () => showRecord(context, session),
                ),
            ],
          ),
        ),
      ],
    );
  }
}