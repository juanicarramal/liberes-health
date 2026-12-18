import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart'
    show Kind, Record, decimal, shortDate, parseDecimal;
import '../../core/progression_engine.dart';
import '../../core/routine_engine.dart';
import '../records/records.dart';
import 'exercise_catalog.dart';
import 'onboarding.dart';
import 'session_timer.dart';
import 'weekly_plan_page.dart';

/// Página principal de entrenamiento (HI04-MVP).
///
/// Flujo completo: onboarding → catálogo → generar rutina → editar →
/// sesión guiada con timer → historial. Todo offline y determinístico.
class TrainingPage extends StatefulWidget {
  const TrainingPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  State<TrainingPage> createState() => _TrainingPageState();
}

class _TrainingPageState extends State<TrainingPage> {
  int _tab = 0; // 0: Rutinas, 1: Catálogo, 2: Plan semanal, 3: Historial
  final _engine = const RoutineEngine();
  final _search = TextEditingController();
  String _searchQuery = '';
  Equipment? _filterEquipment;
  MuscleGroup? _filterMuscle;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routines = widget.ledger.records(Kind.routine);
    final sessions = widget.ledger.records(Kind.session);
    // Sesiones interrumpidas (no completadas) para recuperación.
    final interrupted = sessions
        .where(
          (s) =>
              s.fields['completed'] == false && s.text('routineId').isNotEmpty,
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Entrenamiento',
          description:
              'Rutinas offline, catálogo de ejercicios y registro de sesiones. '
              'Todo local y determinístico.',
          action: FilledButton.icon(
            onPressed: _startOnboarding,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('Nueva rutina'),
          ),
        ),
        if (interrupted.isNotEmpty) ...[
          const SizedBox(height: 12),
          _InterruptedSessionsBanner(
            sessions: interrupted,
            onResume: _resumeSession,
          ),
        ],
        const SizedBox(height: 20),
        // Tabs
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              _TabButton(
                label: ['Mis rutinas', 'Catálogo', 'Plan semanal', 'Historial'][i],
                icon: [
                  Icons.fitness_center_rounded,
                  Icons.menu_book_rounded,
                  Icons.calendar_month_rounded,
                  Icons.history_rounded,
                ][i],
                selected: _tab == i,
                onTap: () => setState(() => _tab = i),
              ),
            ],
          ],
        ),
        const SizedBox(height: 20),
        // Contenido según tab
        if (_tab == 0) ...[
          _RoutinesTab(
            ledger: widget.ledger,
            routines: routines,
            engine: _engine,
            onCreate: _startOnboarding,
            onStartSession: _startSession,
            onEditRoutine: _editRoutine,
          ),
        ] else if (_tab == 1) ...[
          _CatalogTab(
            search: _search,
            query: _searchQuery,
            filterEquipment: _filterEquipment,
            filterMuscle: _filterMuscle,
            onSearch: (q) => setState(() => _searchQuery = q),
            onFilterEquipment: (e) => setState(() => _filterEquipment = e),
            onFilterMuscle: (m) => setState(() => _filterMuscle = m),
            onExerciseTap: _showExerciseDetail,
          ),
        ] else if (_tab == 2) ...[
          WeeklyPlanPage(widget.ledger),
        ] else ...[
          _HistoryTab(ledger: widget.ledger, sessions: sessions),
        ],
      ],
    );
  }

  Future<void> _startOnboarding() async {
    final result = await showOnboarding(context, ledger: widget.ledger);
    if (result == null || !mounted) return;

    // Guarda la configuración en el perfil.
    final profileFields = result.toProfileFields();
    final existing = widget.ledger.profile;
    if (existing != null) {
      widget.ledger.save(
        widget.ledger.create(
          Kind.profile,
          {...existing.fields, ...profileFields},
        ),
      );
    } else {
      widget.ledger.save(widget.ledger.create(Kind.profile, profileFields));
    }

    // Genera la plantilla.
    final template = _engine.generate(
      level: result.level,
      equipment: result.equipment,
      restrictions: result.restrictions,
      daysPerWeek: result.daysPerWeek,
      goal: result.goal,
    );

    if (!mounted) return;
    await _showTemplatePreview(template);
  }

  Future<void> _showTemplatePreview(RoutineTemplate template) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          template.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  template.explanation,
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 18),
                for (final ex in template.exercises) ...[
                  _ExercisePreviewCard(exercise: ex),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Aprobar y guardar'),
          ),
        ],
      ),
    );

    if (approved != true || !mounted) return;

    // Guarda la rutina y sus ejercicios.
    final routine = widget.ledger.create(Kind.routine, {
      'title': template.title,
      'place': template.equipment == Equipment.gym ? 'Gimnasio' : 'Casa',
      'equipment': template.equipment.label,
      'level': template.level.name,
      'goal': template.goal?.name ?? 'general',
      'daysPerWeek': template.daysPerWeek,
      'approved': true,
      'approvedRestrictions': template.restrictions.description,
      'exerciseCount': template.exercises.length,
      'generated': true,
    });
    widget.ledger.save(routine);

    for (var i = 0; i < template.exercises.length; i++) {
      final ex = template.exercises[i];
      widget.ledger.save(
        widget.ledger.create(Kind.routineExercise, {
          'routineId': routine.id,
          'exerciseId': ex.exercise.id,
          'exercise': ex.exercise.name,
          'equipment': ex.exercise.equipment.label,
          'muscles': ex.exercise.muscleLabels,
          'targetSets': ex.sets,
          'repRangeMin': ex.repRangeMin,
          'repRangeMax': ex.repRangeMax,
          'targetRpe': ex.targetRpe,
          'restTime': ex.restSeconds,
          'rationale': ex.rationale,
          'order': i,
        }),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Rutina guardada. ¡A entrenar!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editRoutine(Record routine) async {
    final exercises = widget.ledger.records(Kind.routineExercise)
        .where((e) => e.text('routineId') == routine.id)
        .toList()
      ..sort(
        (a, b) =>
            (a.number('order') ?? 0).compareTo(b.number('order') ?? 0),
      );

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Editar: ${routine.text('title')}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final ex in exercises) ...[
                  ListTile(
                    title: Text(ex.text('exercise')),
                    subtitle: Text(
                      '${ex.number('targetSets')?.round()} series × '
                      '${ex.number('repRangeMin')?.round()}–'
                      '${ex.number('repRangeMax')?.round()} reps · '
                      'RPE ${ex.number('targetRpe')?.round()} · '
                      '${ex.number('restTime')?.round()}s',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 18),
                          onPressed: () => _editExercise(ex),
                        ),
                        IconButton(
                          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                          onPressed: () => _substituteExercise(routine, ex),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Future<void> _editExercise(Record exercise) async {
    await showEntryForm(
      context,
      title: 'Editar: ${exercise.text('exercise')}',
      submit: 'Guardar cambios',
      fields: [
        InputSpec(
          'targetSets',
          'Series',
          numeric: true,
          initial: exercise.number('targetSets')?.toString() ?? '3',
          validate: (s) => checkDecimal(s, min: 1, max: 10, integer: true),
        ),
        InputSpec(
          'repRangeMin',
          'Reps mín.',
          numeric: true,
          initial: exercise.number('repRangeMin')?.toString() ?? '8',
          validate: (s) => checkDecimal(s, min: 1, max: 50, integer: true),
        ),
        InputSpec(
          'repRangeMax',
          'Reps máx.',
          numeric: true,
          initial: exercise.number('repRangeMax')?.toString() ?? '12',
          validate: (s) => checkDecimal(s, min: 1, max: 50, integer: true),
        ),
        InputSpec(
          'targetRpe',
          'RPE objetivo (0–10)',
          numeric: true,
          initial: exercise.number('targetRpe')?.toString() ?? '7',
          validate: (s) => checkDecimal(s, min: 1, max: 10),
        ),
        InputSpec(
          'restTime',
          'Descanso (segundos)',
          numeric: true,
          initial: exercise.number('restTime')?.toString() ?? '90',
          validate: (s) => checkDecimal(s, min: 0, max: 600),
        ),
      ],
      onSave: (fields) {
        final updated = widget.ledger.create(
          Kind.routineExercise,
          {
            ...exercise.fields,
            'targetSets': parseDecimal(fields['targetSets']!),
            'repRangeMin': parseDecimal(fields['repRangeMin']!),
            'repRangeMax': parseDecimal(fields['repRangeMax']!),
            'targetRpe': parseDecimal(fields['targetRpe']!),
            'restTime': parseDecimal(fields['restTime']!),
          },
        );
        widget.ledger.save(updated);
      },
    );
  }

  Future<void> _substituteExercise(Record routine, Record oldExercise) async {
    final equipment = oldExercise.text('equipment');
    final alternatives = exerciseCatalog
        .where(
          (e) =>
              e.equipment.label == equipment &&
              !widget.ledger
                  .records(Kind.routineExercise)
                  .where((re) => re.text('routineId') == routine.id)
                  .map((re) => re.text('exerciseId'))
                  .contains(e.id),
        )
        .toList();

    if (alternatives.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay alternativas disponibles con este equipamiento.'),
        ),
      );
      return;
    }

    final selected = await showDialog<Exercise>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Sustituir ejercicio',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Reemplazá "${oldExercise.text('exercise')}" por:',
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 12),
                for (final alt in alternatives)
                  ListTile(
                    title: Text(alt.name),
                    subtitle: Text(alt.muscleLabels),
                    onTap: () => Navigator.pop(context, alt),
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
        ],
      ),
    );

    if (selected == null || !mounted) return;

    // Reemplaza el ejercicio manteniendo los parámetros.
    final updated = widget.ledger.create(
      Kind.routineExercise,
      {
        ...oldExercise.fields,
        'exerciseId': selected.id,
        'exercise': selected.name,
        'muscles': selected.muscleLabels,
      },
    );
    widget.ledger.save(updated);
  }

  /// Obtiene la sugerencia de progresión para un ejercicio (motor real).
  ProgressionSuggestion? _progressionFor(String exerciseId) {
    final engine = const ProgressionEngine();
    final exercise = exerciseCatalog.where((e) => e.id == exerciseId).firstOrNull;
    if (exercise == null) return null;
    return engine.suggestProgression(
      ledger: widget.ledger,
      exerciseId: exercise.id,
      exerciseName: exercise.name,
    );
  }

  List<Record> _routineExercises(String routineId) =>
      widget.ledger
          .records(Kind.routineExercise)
          .where((exercise) => exercise.text('routineId') == routineId)
          .toList()
        ..sort(
          (a, b) => (a.number('order') ?? 0).compareTo(b.number('order') ?? 0),
        );

  List<Map<String, Object?>> _exerciseSnapshot(List<Record> exercises) => [
    for (final exercise in exercises)
      {'id': exercise.id, 'fields': exercise.fields},
  ];

  Future<void> _resumeSession(Record session) async {
    final snapshot = session.fields['plannedExercises'];
    final exercises = snapshot is List
        ? [
            for (final item in snapshot)
              if (item case {'id': final String id, 'fields': final Map fields})
                Record(
                  id: id,
                  kind: Kind.routineExercise,
                  date: session.date,
                  origin: session.origin,
                  fields: Map<String, Object?>.from(fields),
                ),
          ]
        : _routineExercises(session.text('routineId'));
    final index = session.number('currentExerciseIndex')?.round() ?? 0;
    if (index < 0 || index >= exercises.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se encuentra el ejercicio en el que quedó la sesión.',
          ),
        ),
      );
      return;
    }
    await _showSessionRunner(session, exercises, index);
  }

  Future<void> _startSession(Record routine) async {
    final exercises = _routineExercises(routine.id);

    if (exercises.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Esta rutina no tiene ejercicios. Editá y agregá uno.'),
        ),
      );
      return;
    }

    // Inicia la sesión con estado inicial.
    final session = widget.ledger.create(Kind.session, {
      'title': routine.text('title'),
      'routineId': routine.id,
      'approvedRestrictions':
          widget.ledger.profile?.text('trainingRestrictions') ?? '',
      'exerciseCount': exercises.length,
      'plannedExercises': _exerciseSnapshot(exercises),
      'startedAt': DateTime.now().toIso8601String(),
      'currentExerciseIndex': 0,
      'completed': false,
    });
    widget.ledger.save(session);

    if (!mounted) return;
    await _showSessionRunner(session, exercises, 0);
  }

  Future<void> _showSessionRunner(
    Record session,
    List<Record> exercises,
    int startIndex,
  ) async {
    var currentIndex = startIndex;
    var closing = false;
    String? error;
    final savedSeries = widget.ledger
        .records(Kind.sessionExercise)
        .where((record) => record.text('sessionId') == session.id)
        .toList();
    final storedDraft = session.fields['draftSeries'];

    Map<int, Record> savedSets(Record exercise) {
      final exerciseId = exercise.text('exerciseId');
      final name = exercise.text('exercise');
      bool matchesExercise(Record record) =>
          record.text('exerciseId') == exerciseId &&
          record.text('exercise') == name;
      final uniqueExercise = exercises.where(matchesExercise).length == 1;
      return {
        for (final record in savedSeries.reversed)
          if (record.text('routineExerciseId').isNotEmpty
              ? record.text('routineExerciseId') == exercise.id
              : uniqueExercise && matchesExercise(record))
            if (record.number('setNumber') case final number?)
              number.round(): record,
      };
    }

    const metrics = ['load', 'reps', 'rpe', 'pain', 'rest', 'duration'];
    Map<int, Map<String, Object?>> initialInput(int index) => {
      for (final entry in savedSets(exercises[index]).entries)
        entry.key: {
          for (final field in metrics) field: ?entry.value.number(field),
        },
      if (index == startIndex && storedDraft is Map)
        for (final entry in storedDraft.entries)
          if (entry.key is String &&
              int.tryParse(entry.key as String) != null &&
              entry.value is Map)
            int.parse(entry.key as String): Map<String, Object?>.from(
              entry.value as Map,
            ),
    };

    var currentSeries = initialInput(currentIndex);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final displayedIndex = currentIndex;
          final currentExercise = exercises[displayedIndex];
          final exerciseId = currentExercise.text('exerciseId');
          final exerciseDetails = exerciseById(exerciseId);
          final sets = currentExercise.number('targetSets')?.round() ?? 3;
          final lastExercise = displayedIndex == exercises.length - 1;

          void saveProgress({required bool exit}) {
            if (closing || displayedIndex != currentIndex) return;
            final completed = !exit && lastExercise;
            final now = DateTime.now().toIso8601String();
            final fields = {...session.fields}
              ..remove('draftSeries')
              ..remove('interruptedAt');
            final updated = Record(
              id: session.id,
              kind: session.kind,
              date: session.date,
              origin: session.origin,
              fields: {
                ...fields,
                'plannedExercises':
                    fields['plannedExercises'] ?? _exerciseSnapshot(exercises),
                'currentExerciseIndex': exit || completed
                    ? currentIndex
                    : currentIndex + 1,
                'completed': completed,
                if (completed) 'completedAt': now,
                if (exit) ...{
                  'interruptedAt': now,
                  'draftSeries': {
                    for (final entry in currentSeries.entries)
                      '${entry.key}': entry.value,
                  },
                },
              },
            );

            try {
              if (exit) {
                widget.ledger.save(updated);
              } else {
                final existing = savedSets(currentExercise);
                final entries = [
                  for (final entry in currentSeries.entries)
                    if (entry.key <= sets &&
                        (entry.value.values.any((value) => value != null) ||
                            existing.containsKey(entry.key)))
                      _sessionSet(
                        session,
                        currentExercise,
                        entry.key,
                        entry.value,
                        existing[entry.key],
                      ),
                ];
                widget.ledger.saveBatch([updated, ...entries]);
              }
            } catch (_) {
              setDialogState(
                () => error = 'No se pudo guardar la sesión. Volvé a intentar.',
              );
              return;
            }
            if (exit || completed) {
              closing = true;
              Navigator.pop(context);
            } else {
              setDialogState(() {
                currentIndex++;
                currentSeries = initialInput(currentIndex);
                error = null;
              });
            }
          }

          final dialog = AlertDialog(
            title: Text(
              'Ejercicio ${currentIndex + 1}/${exercises.length}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      currentExercise.text('exercise'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    // Sugerencia de progresión del motor (analiza historial real).
                    _ProgressionSuggestionCard(
                      suggestion: _progressionFor(exerciseId),
                    ),
                    if (exerciseDetails != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        exerciseDetails.muscleLabels,
                        style: const TextStyle(color: muted),
                      ),
                      const SizedBox(height: 12),
                      // Ilustración SVG propia (offline)
                      Container(
                        height: 130,
                        decoration: BoxDecoration(
                          color: canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: border),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _ExerciseIllustration(exerciseDetails),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ExpansionTile(
                        title: const Text(
                          'Ver instrucciones',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        children: [
                          for (var i = 0; i < exerciseDetails.instructions.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 16,
                              ),
                              child: Text('${i + 1}. ${exerciseDetails.instructions[i]}'),
                            ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Respiración: ${exerciseDetails.breathing}',
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                                color: muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Timer de descanso
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: canvas,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Descanso entre series',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          SessionTimer(
                            key: ValueKey(currentExercise.id),
                            initialSeconds:
                                currentExercise.number('restTime')?.round() ?? 90,
                            onComplete: () {
                              // Notificación opcional cuando termine el descanso.
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Series
                    const Text(
                      'Registrar series',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    for (var setNum = 1; setNum <= sets; setNum++) ...[
                      _SeriesInput(
                        key: ValueKey((currentExercise.id, setNum)),
                        setNumber: setNum,
                        data: currentSeries[setNum],
                        onChanged: (data) => currentSeries[setNum] = data,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              if (error case final message?)
                Text(message, style: const TextStyle(color: rust)),
              TextButton(
                onPressed: () => saveProgress(exit: true),
                child: const Text('Guardar y salir'),
              ),
              FilledButton(
                onPressed: () => saveProgress(exit: false),
                child: Text(
                  lastExercise ? 'Completar sesión' : 'Siguiente ejercicio',
                ),
              ),
            ],
          );
          return PopScope(canPop: false, child: dialog);
        },
      ),
    );
  }

  Record _sessionSet(
    Record session,
    Record exercise,
    int number,
    Map<String, Object?> values,
    Record? existing,
  ) {
    final fields = {
      ...?existing?.fields,
      ...values,
      'sessionId': session.id,
      'routineExerciseId': exercise.id,
      'exercise': exercise.text('exercise'),
      'exerciseId': exercise.text('exerciseId'),
      'equipment': exercise.text('equipment'),
      'setNumber': number,
    };
    if (existing == null) {
      return widget.ledger.create(
        Kind.sessionExercise,
        fields,
        date: session.date,
      );
    }
    return Record(
      id: existing.id,
      kind: existing.kind,
      date: existing.date,
      origin: existing.origin,
      fields: fields,
    );
  }

  void _showExerciseDetail(Exercise exercise) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          exercise.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Ilustración SVG propia (offline, autoría verificable)
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: canvas,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _ExerciseIllustration(exercise),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${exercise.equipment.label} · ${exercise.muscleLabels}',
                  style: const TextStyle(color: muted),
                ),
                _ProgressionSuggestionCard(
                  suggestion: _progressionFor(exercise.id),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Instrucciones',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < exercise.instructions.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('${i + 1}. ${exercise.instructions[i]}'),
                  ),
                const SizedBox(height: 16),
                Text(
                  'Respiración: ${exercise.breathing}',
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Consejos',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (final tip in exercise.tips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $tip'),
                  ),
                if (exercise.alternatives.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Alternativas',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  for (final name in exercise.alternatives) Text(name),
                ],
                const SizedBox(height: 12),
                Text(
                  'Ilustración: ${exercise.provenance}',
                  style: const TextStyle(fontSize: 10, color: muted),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class _ExerciseIllustration extends StatelessWidget {
  const _ExerciseIllustration(this.exercise);
  final Exercise exercise;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    exercise.illustrationAsset,
    semanticsLabel: 'Ilustración de ${exercise.name}',
    fit: BoxFit.contain,
    errorBuilder: (context, error, stackTrace) => const Center(
      child: Icon(Icons.fitness_center_rounded, size: 40, color: muted),
    ),
  );
}

/// Tarjeta de sugerencia de progresión (motor determinístico real).
class _ProgressionSuggestionCard extends StatelessWidget {
  const _ProgressionSuggestionCard({required this.suggestion});

  final ProgressionSuggestion? suggestion;

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    if (s == null) return const SizedBox.shrink();

    final color = switch (s.confidence) {
      ProgressionConfidence.high => forest,
      ProgressionConfidence.moderate => accent,
      ProgressionConfidence.low => muted,
      ProgressionConfidence.none => rust,
    };

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.trending_up_rounded, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                'Progresión · ${s.confidence.label}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Historial evaluado · ${s.sessionsAnalyzed} '
            '${s.sessionsAnalyzed == 1 ? 'sesión' : 'sesiones'}',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
          Text(s.reasoning, style: const TextStyle(fontSize: 12)),
          if (s.currentLoad != null ||
              s.currentReps != null ||
              s.currentRpe != null)
            _ProgressionMetrics(
              label: 'Promedio de la última sesión',
              load: s.currentLoad,
              reps: s.currentReps,
              rpe: s.currentRpe,
            ),
          if (s.suggestedLoad != null ||
              s.suggestedReps != null ||
              s.suggestedRpe != null)
            _ProgressionMetrics(
              label: 'Ajuste sugerido',
              load: s.suggestedLoad,
              reps: s.suggestedReps,
              rpe: s.suggestedRpe,
            ),
          if (s.warnings.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final w in s.warnings)
              Text(
                '⚠ $w',
                style: const TextStyle(fontSize: 11, color: rust),
              ),
          ],
        ],
      ),
    );
  }
}

class _ProgressionMetrics extends StatelessWidget {
  const _ProgressionMetrics({
    required this.label,
    this.load,
    this.reps,
    this.rpe,
  });

  final String label;
  final double? load, reps, rpe;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      '$label · ${[if (load case final value?) '${decimal(value, digits: 2)} kg', if (reps case final value?) '${decimal(value)} reps', if (rpe case final value?) 'RPE ${decimal(value)}'].join(' · ')}',
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

/// Banner para retomar sesiones interrumpidas (persistencia tras cierre).
class _InterruptedSessionsBanner extends StatelessWidget {
  const _InterruptedSessionsBanner({
    required this.sessions,
    required this.onResume,
  });

  final List<Record> sessions;
  final void Function(Record) onResume;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.play_circle_outline_rounded, color: forest, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Sesiones sin completar (${sessions.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Podés retomar donde quedaste. Las series registradas se conservan.',
          style: TextStyle(color: muted, fontSize: 12),
        ),
        const SizedBox(height: 10),
        for (final session in sessions)
          EntryRow(
            icon: Icons.history_rounded,
            title: session.text('title'),
            detail:
                '${shortDate(session.date)} · interrumpida · '
                'ejercicio ${(session.number('currentExerciseIndex') ?? 0).round() + 1}',
            trailing: FilledButton.tonal(
              onPressed: () => onResume(session),
              child: const Text('Retomar'),
            ),
            onTap: () => onResume(session),
          ),
      ],
    ),
  );
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: selected ? accent : paper,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: selected ? paper : muted),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? paper : ink,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RoutinesTab extends StatelessWidget {
  const _RoutinesTab({
    required this.ledger,
    required this.routines,
    required this.engine,
    required this.onCreate,
    required this.onStartSession,
    required this.onEditRoutine,
  });

  final Ledger ledger;
  final List<Record> routines;
  final RoutineEngine engine;
  final VoidCallback onCreate;
  final void Function(Record) onStartSession;
  final void Function(Record) onEditRoutine;

  @override
  Widget build(BuildContext context) {
    if (routines.isEmpty) {
      return Panel(
        child: Column(
          children: [
            const Icon(Icons.fitness_center_rounded, size: 48, color: muted),
            const SizedBox(height: 12),
            const Text(
              'Todavía no tenés rutinas',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Creá tu primera rutina con el asistente guiado.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Crear rutina'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (final routine in routines) ...[
          _RoutineCard(
            routine: routine,
            ledger: ledger,
            onStartSession: () => onStartSession(routine),
            onEdit: () => onEditRoutine(routine),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.routine,
    required this.ledger,
    required this.onStartSession,
    required this.onEdit,
  });

  final Record routine;
  final Ledger ledger;
  final VoidCallback onStartSession;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final exercises = ledger.records(Kind.routineExercise)
        .where((e) => e.text('routineId') == routine.id)
        .toList()
      ..sort(
        (a, b) =>
            (a.number('order') ?? 0).compareTo(b.number('order') ?? 0),
      );

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.text('title'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${exercises.length} ejercicios · '
                      '${routine.text('place')} · '
                      '${routine.text('equipment')}',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_rounded),
                onPressed: onEdit,
                tooltip: 'Editar rutina',
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final ex in exercises)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(Icons.fitness_center_rounded, size: 16, color: muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${ex.text('exercise')}: '
                      '${ex.number('targetSets')?.round()} × '
                      '${ex.number('repRangeMin')?.round()}–'
                      '${ex.number('repRangeMax')?.round()} reps · '
                      'RPE ${ex.number('targetRpe')?.round()}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStartSession,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Iniciar sesión'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogTab extends StatelessWidget {
  const _CatalogTab({
    required this.search,
    required this.query,
    required this.filterEquipment,
    required this.filterMuscle,
    required this.onSearch,
    required this.onFilterEquipment,
    required this.onFilterMuscle,
    required this.onExerciseTap,
  });

  final TextEditingController search;
  final String query;
  final Equipment? filterEquipment;
  final MuscleGroup? filterMuscle;
  final ValueChanged<String> onSearch;
  final ValueChanged<Equipment?> onFilterEquipment;
  final ValueChanged<MuscleGroup?> onFilterMuscle;
  final void Function(Exercise) onExerciseTap;

  @override
  Widget build(BuildContext context) {
    final matches = query.trim().isEmpty
        ? exerciseCatalog
        : searchExercises(query);
    final exercises = matches.where((exercise) {
      return (filterEquipment == null ||
              exercise.equipment == filterEquipment) &&
          (filterMuscle == null || exercise.muscles.contains(filterMuscle));
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: search,
          decoration: InputDecoration(
            hintText: 'Buscar ejercicio, músculo o equipamiento…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      search.clear();
                      onSearch('');
                    },
                  )
                : null,
          ),
          onChanged: onSearch,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Todos'),
              selected: filterEquipment == null && filterMuscle == null,
              onSelected: (_) {
                onFilterEquipment(null);
                onFilterMuscle(null);
              },
            ),
            for (final eq in Equipment.values)
              ChoiceChip(
                label: Text(eq.label),
                selected: filterEquipment == eq,
                onSelected: (_) =>
                    onFilterEquipment(filterEquipment == eq ? null : eq),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final muscle in MuscleGroup.values)
              if (muscle != MuscleGroup.fullBody)
                FilterChip(
                  label: Text(muscle.label),
                  selected: filterMuscle == muscle,
                  onSelected: (_) =>
                      onFilterMuscle(filterMuscle == muscle ? null : muscle),
                ),
          ],
        ),
        const SizedBox(height: 16),
        if (exercises.isEmpty)
          const Panel(
            child: Center(
              child: Text(
                'No se encontraron ejercicios con esos filtros.',
                style: TextStyle(color: muted),
              ),
            ),
          )
        else
          for (final exercise in exercises) ...[
            Panel(
              padding: const EdgeInsets.all(16),
              child: InkWell(
                onTap: () => onExerciseTap(exercise),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            exercise.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            exercise.equipment.label,
                            style: const TextStyle(fontSize: 11),
                          ),
                          backgroundColor: lilac,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      exercise.muscleLabels,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.ledger, required this.sessions});

  final Ledger ledger;
  final List<Record> sessions;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return const Panel(
        child: Center(
          child: Text(
            'Todavía no registraste sesiones.',
            style: TextStyle(color: muted),
          ),
        ),
      );
    }

    return Panel(
      child: Column(
        children: [
          for (var i = 0; i < sessions.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            EntryRow(
              icon: Icons.check_circle_outline_rounded,
              title: sessions[i].text('title'),
              detail: [
                shortDate(sessions[i].date),
                if (sessions[i].number('exerciseCount') case final count?)
                  '${count.round()} ejercicios',
                if (sessions[i].fields['completed'] == false) 'En curso',
              ].join(' · '),
              trailing: const Icon(Icons.chevron_right_rounded, color: muted),
              onTap: () => showRecord(context, sessions[i], ledger: ledger),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExercisePreviewCard extends StatelessWidget {
  const _ExercisePreviewCard({required this.exercise});

  final TemplateExercise exercise;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: canvas,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          exercise.exercise.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          '${exercise.sets} series × ${exercise.repRangeMin}–'
          '${exercise.repRangeMax} reps · RPE ${exercise.targetRpe} · '
          '${exercise.restSeconds}s descanso',
          style: const TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 4),
        Text(
          exercise.rationale,
          style: const TextStyle(fontSize: 11, color: muted),
        ),
      ],
    ),
  );
}

class _SeriesInput extends StatefulWidget {
  const _SeriesInput({
    super.key,
    required this.setNumber,
    required this.data,
    required this.onChanged,
  });

  final int setNumber;
  final Map<String, Object?>? data;
  final ValueChanged<Map<String, Object?>> onChanged;

  @override
  State<_SeriesInput> createState() => _SeriesInputState();
}

class _SeriesInputState extends State<_SeriesInput> {
  late final _load = TextEditingController(
    text: widget.data?['load']?.toString() ?? '',
  );
  late final _reps = TextEditingController(
    text: widget.data?['reps']?.toString() ?? '',
  );
  late final _rpe = TextEditingController(
    text: widget.data?['rpe']?.toString() ?? '',
  );
  late final _pain = TextEditingController(
    text: widget.data?['pain']?.toString() ?? '',
  );

  @override
  void dispose() {
    _load.dispose();
    _reps.dispose();
    _rpe.dispose();
    _pain.dispose();
    super.dispose();
  }

  void _emit() {
    widget.onChanged({
      ...?widget.data,
      'load': parseDecimal(_load.text),
      'reps': parseDecimal(_reps.text),
      'rpe': parseDecimal(_rpe.text),
      'pain': parseDecimal(_pain.text),
    });
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Serie ${widget.setNumber}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _load,
                  decoration: const InputDecoration(
                    labelText: 'Carga (kg)',
                    isDense: true,
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _emit(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _reps,
                  decoration: const InputDecoration(
                    labelText: 'Reps',
                    isDense: true,
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _emit(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _rpe,
                  decoration: const InputDecoration(
                    labelText: 'RPE (0–10)',
                    isDense: true,
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _emit(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _pain,
                  decoration: const InputDecoration(
                    labelText: 'Dolor (0–10)',
                    isDense: true,
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _emit(),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
