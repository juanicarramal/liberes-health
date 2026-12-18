/// Motor de progresión basado en registros históricos.
///
/// Analiza sesiones pasadas y sugiere ajustes de carga, reps o RPE.
/// No aumenta cargas automáticamente ante dolor, restricciones o falta
/// de información. No prescribe tratamiento médico.
library;

import 'models.dart';
import 'ledger.dart';

/// Sugerencia de progresión para un ejercicio.
class ProgressionSuggestion {
  const ProgressionSuggestion({
    required this.exerciseId,
    required this.exerciseName,
    required this.currentLoad,
    required this.suggestedLoad,
    required this.currentReps,
    required this.suggestedReps,
    required this.currentRpe,
    required this.suggestedRpe,
    required this.confidence,
    required this.reasoning,
    required this.sessionsAnalyzed,
    required this.warnings,
  });

  final String exerciseId;
  final String exerciseName;
  final double? currentLoad;
  final double? suggestedLoad;
  final double? currentReps;
  final double? suggestedReps;
  final double? currentRpe;
  final double? suggestedRpe;
  final ProgressionConfidence confidence;
  final String reasoning;
  final int sessionsAnalyzed;
  final List<String> warnings;
}

/// Nivel de confianza en la sugerencia de progresión.
enum ProgressionConfidence {
  high('Alta', 'Datos suficientes y consistentes'),
  moderate('Moderada', 'Datos limitados pero confiables'),
  low('Baja', 'Datos insuficientes o inconsistentes'),
  none('Sin sugerencia', 'No se recomienda progresar');

  const ProgressionConfidence(this.label, this.description);
  final String label;
  final String description;
}

/// Motor de progresión determinístico.
class ProgressionEngine {
  const ProgressionEngine();

  /// Analiza el historial de un ejercicio y sugiere progresión.
  ProgressionSuggestion? suggestProgression({
    required Ledger ledger,
    required String exerciseId,
    required String exerciseName,
    int minSessions = 3,
    double painThreshold = 3.0,
  }) {
    // Obtiene todas las sesiones de este ejercicio.
    final sessionExercises = ledger.records(Kind.sessionExercise)
        .where((se) => se.text('exerciseId') == exerciseId)
        .toList();

    if (sessionExercises.isEmpty) {
      return null;
    }

    final interrupted = ledger
        .records(Kind.session)
        .where((session) => session.fields['completed'] == false)
        .map((session) => session.id)
        .toSet();

    // Agrupa por sesión.
    final sessions = <String, List<Record>>{};
    for (final se in sessionExercises) {
      final sessionId = se.text('sessionId');
      if (sessionId.isEmpty || interrupted.contains(sessionId)) continue;
      sessions.putIfAbsent(sessionId, () => []).add(se);
    }

    if (sessions.isEmpty) return null;

    // Requiere mínimo de sesiones para sugerir progresión.
    if (sessions.length < minSessions) {
      return ProgressionSuggestion(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        currentLoad: null,
        suggestedLoad: null,
        currentReps: null,
        suggestedReps: null,
        currentRpe: null,
        suggestedRpe: null,
        confidence: ProgressionConfidence.low,
        sessionsAnalyzed: sessions.length,
        reasoning:
            'Se requieren al menos $minSessions sesiones para sugerir '
            'progresión. Tenés ${sessions.length} hasta ahora.',
        warnings: const ['Datos insuficientes'],
      );
    }

    // Analiza las últimas 3–5 sesiones en orden CRONOLÓGICO (más antigua
    // primero) para que la tendencia de regresión refleje el progreso real.
    final recentSessions = sessions.values.toList()
      ..sort((a, b) {
        final aDate = a.first.date;
        final bDate = b.first.date;
        return aDate.compareTo(bDate);
      });
    final analyzedSessions = recentSessions.reversed.take(5).toList();

    // Calcula métricas por sesión.
    final sessionMetrics = analyzedSessions.map((sets) {
      final loads = sets.map((s) => s.number('load')).whereType<double>().toList();
      final reps = sets.map((s) => s.number('reps')).whereType<double>().toList();
      final rpes = sets.map((s) => s.number('rpe')).whereType<double>().toList();
      final pain = sets.map((s) => s.number('pain')).whereType<double>().toList();

      return SessionMetrics(
        date: sets.first.date,
        totalSets: sets.length,
        avgLoad: loads.isEmpty ? null : loads.reduce((a, b) => a + b) / loads.length,
        maxLoad: loads.isEmpty ? null : loads.reduce((a, b) => a > b ? a : b),
        avgReps: reps.isEmpty ? null : reps.reduce((a, b) => a + b) / reps.length,
        totalReps: reps.fold<double>(0, (a, b) => a + b),
        avgRpe: rpes.isEmpty ? null : rpes.reduce((a, b) => a + b) / rpes.length,
        maxPain: pain.isEmpty ? null : pain.reduce((a, b) => a > b ? a : b),
        volume: loads.isEmpty || reps.isEmpty
            ? 0
            : loads.fold<double>(0, (a, b) => a + b) *
              reps.fold<double>(0, (a, b) => a + b) /
              (loads.length * reps.length),
      );
    }).toList();

    // Verifica dolor: si hay dolor >= threshold, no sugerir progresión.
    final hasSignificantPain = sessionMetrics.any(
      (m) => m.maxPain != null && m.maxPain! >= painThreshold,
    );

    if (hasSignificantPain) {
      return ProgressionSuggestion(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        currentLoad: sessionMetrics.first.avgLoad,
        suggestedLoad: null,
        currentReps: sessionMetrics.first.avgReps,
        suggestedReps: null,
        currentRpe: sessionMetrics.first.avgRpe,
        suggestedRpe: null,
        confidence: ProgressionConfidence.none,
        sessionsAnalyzed: sessionMetrics.length,
        reasoning:
            'Se detectó dolor significativo en sesiones recientes. '
            'No se recomienda aumentar carga hasta que el dolor desaparezca. '
            'Consultá a un profesional de la salud si el dolor persiste.',
        warnings: const ['Dolor reportado en sesiones recientes'],
      );
    }

    // Invertimos para obtener orden cronológico (más antigua primero).
    final chronologicalMetrics = sessionMetrics.reversed.toList();

    // Analiza tendencia de carga y reps.
    final loadTrend = _calculateTrend(chronologicalMetrics.map((m) => m.avgLoad).whereType<double>().toList());
    final repsTrend = _calculateTrend(chronologicalMetrics.map((m) => m.avgReps).whereType<double>().toList());
    final rpeTrend = _calculateTrend(chronologicalMetrics.map((m) => m.avgRpe).whereType<double>().toList());

    // Determina sugerencia.
    final lastMetrics = sessionMetrics.first;
    double? suggestedLoad;
    double? suggestedReps;
    double? suggestedRpe;
    final reasoning = <String>[];
    final warnings = <String>[];

    final loaded = (lastMetrics.avgLoad ?? 0) > 0;
    final moderateEffort =
        lastMetrics.avgRpe != null && lastMetrics.avgRpe! <= 8;
    // Un aumento de peso requiere carga positiva y esfuerzo reciente informado.
    if (repsTrend > 0 && rpeTrend < 0.5 && moderateEffort) {
      final lastReps = lastMetrics.avgReps ?? 8;
      if (lastReps >= 10 && loaded) {
        // Ya hizo ≥10 reps: puede aumentar carga.
        suggestedLoad = lastMetrics.avgLoad! * 1.05; // +5%
        suggestedReps = 8; // Volver a rango de 8–10
        reasoning.add(
          'Tus repeticiones aumentaron consistentemente. '
          'Podés aumentar la carga ~5% y volver al rango de 8–10 reps.',
        );
      } else if (lastReps < 10) {
        // Aún no llega a 10 reps: sugerir mantener carga y buscar más reps.
        suggestedReps = (lastReps + 1).clamp(0, 12);
        reasoning.add(
          'Buscá agregar 1–2 repeticiones más con la carga actual '
          'antes de aumentar el peso.',
        );
      } else {
        reasoning.add(
          'Tus repeticiones aumentaron. Seguí registrando tus series para ver la tendencia.',
        );
      }
    }
    // Criterio 2: Si RPE aumentó y carga se mantiene, sugerir bajar carga o reps.
    else if (rpeTrend > 1.0 && loadTrend >= 0) {
      warnings.add('El RPE aumentó significativamente. Considerá bajar la carga '
          'o las repeticiones para evitar fatiga excesiva.');
      reasoning.add('El esfuerzo percibido aumentó. Priorizá la técnica sobre '
          'el peso. Podés bajar 5–10% la carga o reducir 2–3 reps.');
    }
    // Criterio 3: Si la carga aumentó pero las reps bajaron, mantener.
    else if (loadTrend > 0 && repsTrend < 0) {
      reasoning.add('La carga aumentó pero las reps bajaron. Mantené la carga '
          'actual hasta que recuperes el rango de repeticiones previo.');
    }
    // Criterio 4: Si todo se mantiene estable, sugerir pequeño aumento.
    else if (loaded &&
        moderateEffort &&
        loadTrend >= 0 &&
        repsTrend >= 0 &&
        rpeTrend <= 0.5) {
      suggestedLoad = lastMetrics.avgLoad! * 1.02; // +2%
      reasoning.add(
        'Progreso estable. Podés aumentar la carga ~2% para '
        'seguir progresando gradualmente.',
      );
    }
    // Criterio 5: Sin tendencia clara.
    else {
      reasoning.add('No se detectó una tendencia clara de progreso. '
          'Mantené la carga actual y enfocáte en la técnica y la consistencia.');
    }

    // Determina confianza.
    final confidence = switch (sessions.length) {
      >= 6 => ProgressionConfidence.high,
      >= 4 => ProgressionConfidence.moderate,
      _ => ProgressionConfidence.low,
    };

    if (confidence == ProgressionConfidence.low) {
      warnings.add('Datos limitados: solo ${sessions.length} sesiones analizadas. '
          'La sugerencia es preliminar.');
    }

    return ProgressionSuggestion(
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      currentLoad: lastMetrics.avgLoad,
      suggestedLoad: suggestedLoad,
      currentReps: lastMetrics.avgReps,
      suggestedReps: suggestedReps,
      currentRpe: lastMetrics.avgRpe,
      suggestedRpe: suggestedRpe,
      confidence: confidence,
      sessionsAnalyzed: sessionMetrics.length,
      reasoning: reasoning.join(' '),
      warnings: warnings,
    );
  }

  /// Calcula la tendencia de una serie de valores (positiva = aumento, negativa = descenso).
  double _calculateTrend(List<double> values) {
    if (values.length < 2) return 0;

    // Regresión lineal simple.
    final n = values.length;
    final x = List.generate(n, (i) => i.toDouble());
    final y = values;

    final sumX = x.fold<double>(0, (a, b) => a + b);
    final sumY = y.fold<double>(0, (a, b) => a + b);
    final sumXY = List.generate(n, (i) => x[i] * y[i]).fold<double>(0, (a, b) => a + b);
    final sumX2 = x.fold<double>(0, (a, b) => a + b * b);

    final denominator = (n * sumX2 - sumX * sumX);
    if (denominator == 0) return 0;

    final slope = (n * sumXY - sumX * sumY) / denominator;
    return slope;
  }

  /// Genera resumen de progresión por músculo.
  Map<String, MuscleProgression> summarizeByMuscle(Ledger ledger) {
    final sessionExercises = ledger.records(Kind.sessionExercise);
    final byMuscle = <String, List<Record>>{};

    for (final se in sessionExercises) {
      final muscles = se.text('muscles').split(',').map((m) => m.trim()).where((m) => m.isNotEmpty);
      for (final muscle in muscles) {
        byMuscle.putIfAbsent(muscle, () => []).add(se);
      }
    }

    final result = <String, MuscleProgression>{};
    for (final entry in byMuscle.entries) {
      final records = entry.value;
      final totalVolume = records.fold<double>(
        0,
        (sum, r) => sum + (r.number('load') ?? 0) * (r.number('reps') ?? 0),
      );
      final totalSets = records.length;
      final sessions = records.map((r) => r.text('sessionId')).toSet().length;

      result[entry.key] = MuscleProgression(
        muscle: entry.key,
        totalVolume: totalVolume,
        totalSets: totalSets,
        sessionCount: sessions,
      );
    }

    return result;
  }
}

/// Métricas de una sesión de ejercicio.
class SessionMetrics {
  const SessionMetrics({
    required this.date,
    required this.totalSets,
    this.avgLoad,
    this.maxLoad,
    this.avgReps,
    this.totalReps,
    this.avgRpe,
    this.maxPain,
    this.volume = 0,
  });

  final DateTime date;
  final int totalSets;
  final double? avgLoad;
  final double? maxLoad;
  final double? avgReps;
  final double? totalReps;
  final double? avgRpe;
  final double? maxPain;
  final double volume;
}

/// Progresión por grupo muscular.
class MuscleProgression {
  const MuscleProgression({
    required this.muscle,
    required this.totalVolume,
    required this.totalSets,
    required this.sessionCount,
  });

  final String muscle;
  final double totalVolume;
  final int totalSets;
  final int sessionCount;

  double get avgVolumePerSession =>
      sessionCount == 0 ? 0 : totalVolume / sessionCount;
}
