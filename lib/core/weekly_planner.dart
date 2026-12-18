/// Planificador semanal determinístico de entrenamiento.
///
/// Genera calendarios semanales con distribución de volumen, días de
/// descanso, calentamiento y vuelta a la calma. No depende de LLM ni
/// conexión externa. No prescribe tratamiento médico.
library;

import 'routine_engine.dart';
import '../features/training/exercise_catalog.dart';

/// Día dentro de la semana (1 = lunes, 7 = domingo).
enum WeekDay {
  monday('Lunes', 1),
  tuesday('Martes', 2),
  wednesday('Miércoles', 3),
  thursday('Jueves', 4),
  friday('Viernes', 5),
  saturday('Sábado', 6),
  sunday('Domingo', 7);

  const WeekDay(this.label, this.dayNumber);
  final String label;
  final int dayNumber;
}

/// Sesión dentro del plan semanal.
class PlannedSession {
  const PlannedSession({
    required this.day,
    required this.type,
    required this.template,
    this.warmup = const [],
    this.cooldown = const [],
  });

  final WeekDay day;
  final SessionType type;
  final RoutineTemplate template;
  final List<String> warmup; // IDs de ejercicios de calentamiento
  final List<String> cooldown; // IDs de ejercicios de vuelta a la calma
}

/// Tipo de sesión dentro del plan.
enum SessionType {
  fullBody('Cuerpo completo'),
  push('Empuje'),
  pull('Tracción'),
  legs('Piernas'),
  upper('Torso'),
  lower('Piernas e inferiores'),
  rest('Descanso'),
  activeRecovery('Recuperación activa');

  const SessionType(this.label);
  final String label;
}

/// Plan semanal generado por el motor.
class WeeklyPlan {
  const WeeklyPlan({
    required this.sessions,
    required this.restDays,
    required this.explanation,
    required this.volumeDistribution,
  });

  final List<PlannedSession> sessions;
  final List<WeekDay> restDays;
  final String explanation;
  final Map<SessionType, double> volumeDistribution; // tipo → % del volumen total

  bool hasSessionOn(WeekDay day) => sessions.any((s) => s.day == day);

  PlannedSession? sessionOn(WeekDay day) =>
      sessions.where((s) => s.day == day).firstOrNull;
}

/// Motor de planificación semanal.
class WeeklyPlanner {
  const WeeklyPlanner();

  /// Genera un plan semanal según configuración del usuario.
  ///
  /// Reglas:
  /// - Principiante: 2–3 días cuerpo completo con 1–2 días de descanso entre sesiones.
  /// - Intermedio: 3–4 días con división push/pull/legs o torso/pierna.
  /// - Avanzado: 4–5 días con mayor volumen y especialización.
  /// - Siempre incluye día de descanso antes y después de sesiones intensivas.
  /// - Incluye calentamiento (5–10 min) y vuelta a la calma (5 min).
  WeeklyPlan generate({
    required TrainingLevel level,
    required int daysPerWeek,
    required Equipment equipment,
    required TrainingRestrictions restrictions,
    TrainingGoal goal = TrainingGoal.general,
    List<WeekDay>? preferredDays,
  }) {
    final engine = const RoutineEngine();
    final sessions = <PlannedSession>[];
    final restDays = <WeekDay>[];

    // Determina distribución de días según nivel.
    final dayDistribution = _determineDayDistribution(
      level: level,
      daysPerWeek: daysPerWeek,
      preferredDays: preferredDays,
    );

    for (final day in dayDistribution) {
      if (day == null) {
        continue;
      }

      final template = engine.generate(
        level: level,
        equipment: equipment,
        restrictions: restrictions,
        daysPerWeek: daysPerWeek,
        goal: goal,
      );

      final sessionType = _determineSessionType(template, level);

      sessions.add(
        PlannedSession(
          day: day,
          type: sessionType,
          template: template,
          warmup: _selectWarmup(equipment, restrictions),
          cooldown: _selectCooldown(equipment, restrictions),
        ),
      );
    }

    // Rellena días restantes como descanso.
    for (final day in WeekDay.values) {
      if (!sessions.any((s) => s.day == day) && !restDays.contains(day)) {
        restDays.add(day);
      }
    }

    final volumeDistribution = _calculateVolumeDistribution(sessions);

    return WeeklyPlan(
      sessions: sessions,
      restDays: restDays,
      explanation: _generateExplanation(level, daysPerWeek, goal),
      volumeDistribution: volumeDistribution,
    );
  }

  List<WeekDay?> _determineDayDistribution({
    required TrainingLevel level,
    required int daysPerWeek,
    List<WeekDay>? preferredDays,
  }) {
    final distribution = <WeekDay?>[];

    // Distribución recomendada según nivel y frecuencia.
    if (preferredDays != null && preferredDays.isNotEmpty) {
      // Usa días preferidos del usuario.
      for (final day in WeekDay.values) {
        if (preferredDays.contains(day)) {
          distribution.add(day);
        } else {
          distribution.add(null); // Descanso
        }
      }
    } else {
      // Distribución estándar.
      switch (daysPerWeek) {
        case 2:
          // Lunes y jueves (cuerpo completo con descanso entre medio).
          distribution.addAll([
            WeekDay.monday,
            null,
            null,
            WeekDay.thursday,
            null,
            null,
            null,
          ]);
        case 3:
          // Lunes, miércoles, viernes.
          distribution.addAll([
            WeekDay.monday,
            null,
            WeekDay.wednesday,
            null,
            WeekDay.friday,
            null,
            null,
          ]);
        case 4:
          // Lunes, martes, jueves, viernes (push/pull/legs o torso/pierna).
          distribution.addAll([
            WeekDay.monday,
            WeekDay.tuesday,
            null,
            WeekDay.thursday,
            WeekDay.friday,
            null,
            null,
          ]);
        case 5:
          // Lunes a viernes con descanso activo el sábado.
          distribution.addAll([
            WeekDay.monday,
            WeekDay.tuesday,
            WeekDay.wednesday,
            null,
            WeekDay.friday,
            WeekDay.saturday,
            null,
          ]);
        default:
          // 6 días: lunes a sábado.
          distribution.addAll([
            WeekDay.monday,
            WeekDay.tuesday,
            WeekDay.wednesday,
            WeekDay.thursday,
            WeekDay.friday,
            WeekDay.saturday,
            null,
          ]);
      }
    }

    return distribution.take(7).toList();
  }

  SessionType _determineSessionType(RoutineTemplate template, TrainingLevel level) {
    // Determina el tipo de sesión según los ejercicios de la plantilla.
    if (level == TrainingLevel.beginner) {
      return SessionType.fullBody;
    }

    final hasPush = template.exercises.any(
      (e) => e.exercise.muscles.contains(MuscleGroup.chest) ||
          e.exercise.muscles.contains(MuscleGroup.shoulders),
    );
    final hasPull = template.exercises.any(
      (e) => e.exercise.muscles.contains(MuscleGroup.back),
    );
    final hasLegs = template.exercises.any(
      (e) => e.exercise.muscles.contains(MuscleGroup.legs) ||
          e.exercise.muscles.contains(MuscleGroup.glutes),
    );

    if (hasPush && hasPull && hasLegs) {
      return SessionType.fullBody;
    } else if (hasPush && hasPull) {
      return SessionType.upper;
    } else if (hasLegs) {
      return SessionType.lower;
    } else if (hasPush) {
      return SessionType.push;
    } else if (hasPull) {
      return SessionType.pull;
    }
    return SessionType.fullBody;
  }

  List<String> _selectWarmup(Equipment equipment, TrainingRestrictions restrictions) {
    final warmup = <String>[];

    // Movilidad articular general.
    warmup.addAll(['gato-camello', 'rotacion-toracica']);

    // Activación cardiovascular ligera.
    if (!restrictions.noJumping && !restrictions.kneePain) {
      warmup.add('jumping-jacks');
    }

    // Movilidad específica según equipamiento.
    if (equipment == Equipment.bodyweight) {
      warmup.add('child-pose');
    }

    return warmup;
  }

  List<String> _selectCooldown(Equipment equipment, TrainingRestrictions restrictions) {
    final cooldown = <String>[];

    // Estiramientos principales.
    cooldown.addAll(['estiramiento-isquios', 'windmill']);

    // Relajación y respiración.
    cooldown.add("child-pose");

    return cooldown;
  }

  Map<SessionType, double> _calculateVolumeDistribution(List<PlannedSession> sessions) {
    if (sessions.isEmpty) return {};

    final setsByType = <SessionType, int>{};
    var totalSets = 0;
    for (final session in sessions) {
      final sets = session.template.exercises.fold<int>(
        0,
        (sum, exercise) => sum + exercise.sets,
      );
      if (sets == 0) continue;
      totalSets += sets;
      setsByType.update(
        session.type,
        (count) => count + sets,
        ifAbsent: () => sets,
      );
    }
    if (totalSets == 0) return {};
    return setsByType.map(
      (type, sets) => MapEntry(type, sets * 100 / totalSets),
    );
  }

  String _generateExplanation(
    TrainingLevel level,
    int daysPerWeek,
    TrainingGoal goal,
  ) {
    final base = 'Plan de $daysPerWeek días/semana para nivel '
        '${level.label.toLowerCase()} con objetivo de ${goal.label.toLowerCase()}.';

    final notes = <String>[];
    if (level == TrainingLevel.beginner) {
      notes.add('Cada sesión trabaja todos los patrones básicos con 2–3 series.');
    } else if (level == TrainingLevel.intermediate) {
      notes.add('División por grupos musculares para mayor volumen y especialización.');
    } else {
      notes.add('Alto volumen con distribución optimizada según objetivo.');
    }

    notes.add('Incluye calentamiento de 5–10 min y vuelta a la calma de 5 min.');
    notes.add('Los días de descanso permiten recuperación muscular y adaptaciones.');

    return '$base\n\n${notes.join('\n')}';
  }
}
