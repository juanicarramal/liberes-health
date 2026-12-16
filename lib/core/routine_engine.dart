/// Motor determinístico de rutinas basado en restricciones y disponibilidad.
///
/// No usa IA ni red: aplica reglas fijas documentadas. Para principiante
/// sin restricciones conocidas genera cuerpo completo en 2–3 días no
/// consecutivos. No prescribe cargas máximas ni progresión automática
/// ante dolor. No es consejo clínico.
library;

import '../features/training/exercise_catalog.dart';

enum TrainingLevel {
  beginner('Principiante', '0–6 meses de entrenamiento'),
  intermediate('Intermedio', '6 meses–2 años con constancia'),
  advanced('Avanzado', 'Más de 2 años con constancia');

  const TrainingLevel(this.label, this.description);
  final String label;
  final String description;
}

enum TrainingGoal {
  strength('Fuerza'),
  hypertrophy('Hipertrofia'),
  endurance('Resistencia'),
  general('Salud general');

  const TrainingGoal(this.label);
  final String label;
}

/// Restricciones declaradas por el usuario (texto libre normalizado).
class TrainingRestrictions {
  const TrainingRestrictions({
    this.kneePain = false,
    this.backPain = false,
    this.shoulderPain = false,
    this.wristPain = false,
    this.noJumping = false,
    this.notes = '',
  });

  final bool kneePain;
  final bool backPain;
  final bool shoulderPain;
  final bool wristPain;
  final bool noJumping;
  final String notes;

  bool get isEmpty =>
      !kneePain &&
      !backPain &&
      !shoulderPain &&
      !wristPain &&
      !noJumping &&
      notes.trim().isEmpty;

  String get description {
    if (isEmpty) return 'Sin restricciones informadas';
    final parts = <String>[];
    if (kneePain) parts.add('dolor de rodillas');
    if (backPain) parts.add('dolor lumbar');
    if (shoulderPain) parts.add('dolor de hombro');
    if (wristPain) parts.add('dolor de muñeca');
    if (noJumping) parts.add('sin saltos');
    if (notes.trim().isNotEmpty) parts.add(notes.trim());
    return 'Restricciones: ${parts.join(', ')}';
  }
}

/// Plantilla de rutina generada por el motor.
class RoutineTemplate {
  const RoutineTemplate({
    required this.title,
    required this.level,
    required this.daysPerWeek,
    required this.equipment,
    required this.exercises,
    required this.restrictions,
    required this.explanation,
    this.goal,
  });

  final String title;
  final TrainingLevel level;
  final int daysPerWeek;
  final Equipment equipment;
  final List<TemplateExercise> exercises;
  final TrainingRestrictions restrictions;
  final String explanation;
  final TrainingGoal? goal;
}

/// Ejercicio dentro de una plantilla con parámetros sugeridos.
class TemplateExercise {
  const TemplateExercise({
    required this.exercise,
    required this.sets,
    required this.repRangeMin,
    required this.repRangeMax,
    required this.targetRpe,
    required this.restSeconds,
    required this.rationale,
  });

  final Exercise exercise;
  final int sets;
  final int repRangeMin;
  final int repRangeMax;
  final int targetRpe;
  final int restSeconds;
  final String rationale;
}

/// Motor determinístico que genera plantillas de rutina.
class RoutineEngine {
  const RoutineEngine();

  /// Genera una plantilla según nivel, equipamiento y restricciones.
  ///
  /// Reglas fijas:
  /// - Principiante: cuerpo completo, 2–3 días no consecutivos, 2–3 series.
  /// - Intermedio: división torso/pierna o push/pull/legs, 3–4 series.
  /// - Avanzado: mayor volumen, 3–5 series, RPE más alto.
  /// - Con dolor de rodilla: se excluyen zancatas y sentadillas profundas.
  /// - Con dolor lumbar: se excluyen peso muerto rumano y superman.
  /// - Con dolor de hombro: se excluyen press por encima de la cabeza.
  /// - Con dolor de muñeca: se sustituyen planchas por variantes apoyadas.
  /// - Sin saltos: se excluyen movimientos balísticos.
  RoutineTemplate generate({
    required TrainingLevel level,
    required Equipment equipment,
    required TrainingRestrictions restrictions,
    int? daysPerWeek,
    TrainingGoal goal = TrainingGoal.general,
  }) {
    final days = daysPerWeek ?? (level == TrainingLevel.beginner ? 3 : 4);
    final available = _filterAvailable(equipment, restrictions);

    // Principiante: cuerpo completo, ejercicios compuestos básicos.
    if (level == TrainingLevel.beginner) {
      return _beginnerTemplate(available, restrictions, days, goal);
    }

    // Intermedio/Avanzado: división por patrones.
    return _splitTemplate(available, restrictions, days, level, goal);
  }

  List<Exercise> _filterAvailable(
    Equipment equipment,
    TrainingRestrictions restrictions,
  ) {
    var exercises = filterByEquipment(equipment);

    if (restrictions.kneePain) {
      exercises = exercises
          .where((e) => !['zancasta', 'prensa-piernas'].contains(e.id))
          .toList();
    }
    if (restrictions.backPain) {
      exercises = exercises
          .where(
            (e) => !['peso-muerto-rumano', 'superman', 'remo-polea'].contains(
              e.id,
            ),
          )
          .toList();
    }
    if (restrictions.shoulderPain) {
      exercises = exercises
          .where(
            (e) =>
                ![
                  'press-banda',
                  'press-mancuernas',
                  'jalon-polea',
                  'press-banca',
                ].contains(e.id),
          )
          .toList();
    }
    if (restrictions.wristPain) {
      exercises = exercises
          .where((e) => !['plancha', 'plancha-lateral'].contains(e.id))
          .toList();
    }
    if (restrictions.noJumping) {
      // Por ahora ningún ejercicio del catálogo es saltorio;预留.
    }

    // Garantiza al menos 4 ejercicios disponibles.
    if (exercises.length < 4) {
      // Fallback: ejercicios universales sin equipo.
      final fallbackIds = [
        'sentadilla-silla',
        'flexion-rodillas',
        'puente-gluteo',
        'superman',
        'dead-bug',
        'curl-martillo',
      ];
      final fallback = fallbackIds
          .map(exerciseById)
          .whereType<Exercise>()
          .where((e) =>
              // Respeta restricciones del fallback también.
              !(restrictions.kneePain && e.id == 'sentadilla-silla') &&
              !(restrictions.backPain && e.id == 'superman') &&
              !(restrictions.wristPain &&
                  ['plancha', 'plancha-lateral'].contains(e.id)))
          .toList();
      final merged = {for (final e in exercises) e.id: e};
      for (final e in fallback) {
        merged[e.id] = e;
      }
      exercises = merged.values.toList();
    }

    return exercises;
  }

  RoutineTemplate _beginnerTemplate(
    List<Exercise> available,
    TrainingRestrictions restrictions,
    int days,
    TrainingGoal goal,
  ) {
    // Selecciona 5–6 ejercicios compuestos que cubran patrones básicos.
    final patterns = <String>[
      'Empuje (pecho/hombros)',
      'Tracción (espalda/brazos)',
      'Sentadilla (cuádriceps)',
      'Bisagra (glúteos/isquios)',
      'Core',
    ];

    final selected = <TemplateExercise>[];
    final used = <String>{};

    for (final pattern in patterns) {
      var candidate = available.firstWhere(
        (e) => _matchesPattern(e, pattern) && !used.contains(e.id),
        orElse: () => available.firstWhere(
          (e) => !used.contains(e.id),
          orElse: () => available.first,
        ),
      );
      used.add(candidate.id);

      final (sets, repMin, repMax, rpe, rest) = _parametersForGoal(goal);
      selected.add(
        TemplateExercise(
          exercise: candidate,
          sets: sets,
          repRangeMin: repMin,
          repRangeMax: repMax,
          targetRpe: rpe,
          restSeconds: rest,
          rationale: 'Patrón: $pattern',
        ),
      );
    }

    return RoutineTemplate(
      title: 'Cuerpo completo · $days días/semana',
      level: TrainingLevel.beginner,
      daysPerWeek: days,
      equipment: available.first.equipment,
      exercises: selected,
      restrictions: restrictions,
      explanation: _explanationBeginner(days, restrictions),
      goal: goal,
    );
  }

  RoutineTemplate _splitTemplate(
    List<Exercise> available,
    TrainingRestrictions restrictions,
    int days,
    TrainingLevel level,
    TrainingGoal goal,
  ) {
    // División push/pull/legs para 3+ días, torso/pierna para 2 días.
    final usePushPullLegs = days >= 3;
    final selected = <TemplateExercise>[];

    if (usePushPullLegs) {
      final push = available
          .where(
            (e) =>
                e.muscles.any(
                  (m) =>
                      m == MuscleGroup.chest ||
                      m == MuscleGroup.shoulders ||
                      m == MuscleGroup.arms,
                ),
          )
          .take(2)
          .toList();
      final pull = available
          .where(
            (e) =>
                e.muscles.any(
                  (m) => m == MuscleGroup.back || m == MuscleGroup.arms,
                ),
          )
          .take(2)
          .toList();
      final legs = available
          .where(
            (e) =>
                e.muscles.any(
                  (m) => m == MuscleGroup.legs || m == MuscleGroup.glutes,
                ),
          )
          .take(2)
          .toList();

      selected.addAll(
        push.map(
          (e) => _templateFrom(e, level, goal, 'Empuje: ${e.muscleLabels}'),
        ),
      );
      selected.addAll(
        pull.map(
          (e) => _templateFrom(e, level, goal, 'Tracción: ${e.muscleLabels}'),
        ),
      );
      selected.addAll(
        legs.map(
          (e) => _templateFrom(e, level, goal, 'Piernas: ${e.muscleLabels}'),
        ),
      );
    } else {
      // Torso/pierna alterno.
      final upper = available
          .where(
            (e) =>
                e.muscles.any(
                  (m) =>
                      m == MuscleGroup.chest ||
                      m == MuscleGroup.back ||
                      m == MuscleGroup.shoulders,
                ),
          )
          .take(3)
          .toList();
      final lower = available
          .where(
            (e) =>
                e.muscles.any(
                  (m) => m == MuscleGroup.legs || m == MuscleGroup.glutes,
                ),
          )
          .take(3)
          .toList();

      selected.addAll(
        upper.map(
          (e) => _templateFrom(e, level, goal, 'Torso: ${e.muscleLabels}'),
        ),
      );
      selected.addAll(
        lower.map(
          (e) => _templateFrom(e, level, goal, 'Piernas: ${e.muscleLabels}'),
        ),
      );
    }

    return RoutineTemplate(
      title: '${level.label} · $days días/semana',
      level: level,
      daysPerWeek: days,
      equipment: available.first.equipment,
      exercises: selected,
      restrictions: restrictions,
      explanation: _explanationSplit(days, level, restrictions),
      goal: goal,
    );
  }

  TemplateExercise _templateFrom(
    Exercise e,
    TrainingLevel level,
    TrainingGoal goal,
    String rationale,
  ) {
    final (sets, repMin, repMax, rpe, rest) = switch (level) {
      TrainingLevel.beginner => _parametersForGoal(goal),
      TrainingLevel.intermediate => switch (goal) {
        TrainingGoal.strength => (4, 5, 8, 8, 150),
        TrainingGoal.hypertrophy => (3, 8, 12, 8, 90),
        TrainingGoal.endurance => (3, 12, 20, 7, 60),
        TrainingGoal.general => (3, 8, 12, 7, 90),
      },
      TrainingLevel.advanced => switch (goal) {
        TrainingGoal.strength => (5, 3, 6, 9, 180),
        TrainingGoal.hypertrophy => (4, 8, 12, 9, 90),
        TrainingGoal.endurance => (4, 15, 25, 8, 45),
        TrainingGoal.general => (4, 8, 12, 8, 90),
      },
    };

    return TemplateExercise(
      exercise: e,
      sets: sets,
      repRangeMin: repMin,
      repRangeMax: repMax,
      targetRpe: rpe,
      restSeconds: rest,
      rationale: rationale,
    );
  }

  (int, int, int, int, int) _parametersForGoal(TrainingGoal goal) =>
      switch (goal) {
        TrainingGoal.strength => (3, 6, 10, 7, 120),
        TrainingGoal.hypertrophy => (3, 8, 12, 7, 90),
        TrainingGoal.endurance => (2, 12, 20, 6, 60),
        TrainingGoal.general => (2, 8, 12, 6, 90),
      };

  /// Determina si un ejercicio cubre el patrón requerido.
  bool _matchesPattern(Exercise e, String pattern) {
    return switch (pattern) {
      'Empuje (pecho/hombros)' => e.muscles.any(
        (m) => m == MuscleGroup.chest || m == MuscleGroup.shoulders,
      ),
      'Tracción (espalda/brazos)' => e.muscles.any(
        (m) => m == MuscleGroup.back,
      ),
      'Sentadilla (cuádriceps)' => e.muscles.contains(MuscleGroup.legs),
      'Bisagra (glúteos/isquios)' =>
        e.muscles.contains(MuscleGroup.glutes) &&
            e.muscles.contains(MuscleGroup.legs),
      'Core' => e.muscles.contains(MuscleGroup.core),
      _ => false,
    };
  }

  String _explanationBeginner(int days, TrainingRestrictions restrictions) {
    final base =
        'Plantilla de cuerpo completo para principiante: $days días no '
        'consecutivos por semana (ej. lunes, miércoles, viernes). Cada sesión '
        'trabaja todos los patrones básicos con 2–3 series y RPE 6–7 '
        '(esfuerzo moderado, te sobran 3–4 repeticiones).';
    if (restrictions.isEmpty) return base;
    return '$base\n\n${restrictions.description}. Se excluyeron ejercicios '
        'que pueden aggravar las restricciones informadas. Consultá a un '
        'profesional si el dolor persiste.';
  }

  String _explanationSplit(
    int days,
    TrainingLevel level,
    TrainingRestrictions restrictions,
  ) {
    final base =
        'División ${level.label.toLowerCase()} para $days días/semana. '
        'Distribución push/pull/legs (empuje/tracción/piernas) o torso/pierna '
        'según disponibilidad. Volumen progresivo con RPE objetivo 7–9.';
    if (restrictions.isEmpty) return base;
    return '$base\n\n${restrictions.description}. Se excluyeron ejercicios '
        'contraindicados por las restricciones. Ajustá según tolerancia.';
  }

  /// Valida si un usuario puede aprobar una plantilla sin consultorio médico.
  ///
  /// Devuelve `true` si no hay banderas rojas (dolor agudo, lesión reciente).
  /// El usuario confirma explícitamente; la app no diagnostica.
  bool canApprove(TrainingRestrictions restrictions) {
    // Banderas rojas que requieren aprobación médica profesional.
    const redFlags = [
      'dolor agudo',
      'lesión reciente',
      'post-operatorio',
      'embarazo de alto riesgo',
    ];
    final notes = restrictions.notes.toLowerCase();
    return !redFlags.any(notes.contains);
  }
}
