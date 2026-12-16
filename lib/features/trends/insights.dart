/// Insights cruzados entre dominios (HI00).
///
/// Ejemplos: correlación entre sueño y rendimiento de entrenamiento.
/// Muestra método, n, limitaciones y evidencia. No presenta una correlación
/// como recomendación médica ni inferencia causal.
library;

import '../../core/ledger.dart';
import '../../core/models.dart';
import '../../core/statistics.dart' as stats;

class CrossDomainInsight {
  const CrossDomainInsight({
    required this.title,
    required this.description,
    required this.method,
    required this.sampleSize,
    required this.correlation,
    required this.limitations,
    required this.evidenceLevel,
  });

  final String title;
  final String description;
  final String method;
  final int sampleSize;
  final stats.CorrelationResult? correlation;
  final List<String> limitations;
  final EvidenceLevel evidenceLevel;
}

enum EvidenceLevel {
  insufficient('Insuficiente', 'Menos de 7 puntos de datos'),
  weak('Débil', 'n < 14 o p > 0.05'),
  moderate('Moderada', 'n >= 14 y p <= 0.05'),
  strong('Fuerte', 'n >= 30 y p <= 0.01');

  const EvidenceLevel(this.label, this.description);
  final String label;
  final String description;
}

/// Calcula insights cruzados entre sueño y entrenamiento.
List<CrossDomainInsight> calculateTrainingWellnessInsights(Ledger ledger) {
  final insights = <CrossDomainInsight>[];

  // Serie de sueño (horas por día).
  final sleepRecords = ledger
      .records(Kind.sleep)
      .where((r) => r.number('duration') != null)
      .toList();
  if (sleepRecords.isEmpty) return insights;

  final sleepByDay = <String, double>{};
  for (final r in sleepRecords) {
    final key = dayKey(r.date);
    sleepByDay[key] = r.number('duration')!;
  }

  // Serie de volumen de entrenamiento (sets × reps × load por día).
  final sessionExercises = ledger.records(Kind.sessionExercise);
  final volumeByDay = <String, double>{};
  for (final se in sessionExercises) {
    final session = ledger.records(Kind.session).firstWhere(
      (s) => s.id == se.text('sessionId'),
      orElse: () => se,
    );
    final key = dayKey(session.date);
    final load = se.number('load') ?? 0;
    final reps = se.number('reps') ?? 0;
    final volume = load * reps;
    volumeByDay[key] = (volumeByDay[key] ?? 0) + volume;
  }

  if (volumeByDay.isEmpty) return insights;

  // Alinea por día y calcula correlación.
  final commonDays = sleepByDay.keys
      .where(volumeByDay.containsKey)
      .toList()
    ..sort();

  if (commonDays.length < 7) {
    insights.add(
      const CrossDomainInsight(
        title: 'Sueño y volumen de entrenamiento',
        description:
            'No hay suficientes días con datos de sueño y entrenamiento '
            'para calcular una correlación confiable.',
        method: 'Pearson sobre días alineados',
        sampleSize: 0,
        correlation: null,
        limitations: ['Menos de 7 días con ambos datos'],
        evidenceLevel: EvidenceLevel.insufficient,
      ),
    );
    return insights;
  }

  final sleepValues = commonDays.map((d) => sleepByDay[d]!).toList();
  final volumeValues = commonDays.map((d) => volumeByDay[d]!).toList();

  final dates = commonDays.map((d) => DateTime.parse(d)).toList();
  final correlation = stats.pearsonCorrelation(
    sleepValues,
    volumeValues,
    dateRange: (dates.first, dates.last),
    missingData: 0,
  );

  final evidence = switch (commonDays.length) {
    < 14 => EvidenceLevel.weak,
    < 30 => EvidenceLevel.moderate,
    _ => EvidenceLevel.strong,
  };

  final r = correlation.r;
  final direction = r > 0.3
      ? 'positiva'
      : r < -0.3
      ? 'negativa'
      : 'débil o nula';

  insights.add(
    CrossDomainInsight(
      title: 'Sueño y volumen de entrenamiento',
      description:
          'Se observó una correlación $direction entre horas de sueño '
          'informadas y volumen de entrenamiento (carga total levantada). '
          'Esto NO implica causalidad: más sueño no garantiza mejor '
          'rendimiento, ni el volumen afecta la calidad del sueño.',
      method: 'Coeficiente de correlación de Pearson',
      sampleSize: commonDays.length,
      correlation: correlation,
      limitations: [
        'Correlación no implica causalidad',
        'Datos declarados por el usuario, no medidos',
        'Variables adicionales no controladas (estrés, nutrición, medicación)',
        commonDays.length < 14
            ? 'Muestra pequeña (n < 14): resultados inestables'
            : 'Muestra moderada: interpretar con precaución',
      ],
      evidenceLevel: evidence,
    ),
  );

  return insights;
}

/// Calcula insights entre nutrición y entrenamiento.
List<CrossDomainInsight> calculateNutritionTrainingInsights(Ledger ledger) {
  final insights = <CrossDomainInsight>[];

  // Serie de energía consumida por día.
  final nutritionRecords = ledger
      .records(Kind.nutrition)
      .where((r) => r.number('energy') != null)
      .toList();
  if (nutritionRecords.isEmpty) return insights;

  final energyByDay = <String, double>{};
  for (final r in nutritionRecords) {
    final key = dayKey(r.date);
    energyByDay[key] = (energyByDay[key] ?? 0) + r.number('energy')!;
  }

  // Serie de volumen de entrenamiento.
  final sessionExercises = ledger.records(Kind.sessionExercise);
  final volumeByDay = <String, double>{};
  for (final se in sessionExercises) {
    final session = ledger.records(Kind.session).firstWhere(
      (s) => s.id == se.text('sessionId'),
      orElse: () => se,
    );
    final key = dayKey(session.date);
    final load = se.number('load') ?? 0;
    final reps = se.number('reps') ?? 0;
    final volume = load * reps;
    volumeByDay[key] = (volumeByDay[key] ?? 0) + volume;
  }

  if (volumeByDay.isEmpty) return insights;

  final commonDays = energyByDay.keys
      .where(volumeByDay.containsKey)
      .toList()
    ..sort();

  if (commonDays.length < 7) {
    insights.add(
      const CrossDomainInsight(
        title: 'Nutrición y entrenamiento',
        description:
            'No hay suficientes días con datos de nutrición y entrenamiento '
            'para calcular una correlación confiable.',
        method: 'Pearson sobre días alineados',
        sampleSize: 0,
        correlation: null,
        limitations: ['Menos de 7 días con ambos datos'],
        evidenceLevel: EvidenceLevel.insufficient,
      ),
    );
    return insights;
  }

  final energyValues = commonDays.map((d) => energyByDay[d]!).toList();
  final volumeValues = commonDays.map((d) => volumeByDay[d]!).toList();

  final dates = commonDays.map((d) => DateTime.parse(d)).toList();
  final correlation = stats.pearsonCorrelation(
    energyValues,
    volumeValues,
    dateRange: (dates.first, dates.last),
    missingData: 0,
  );

  final evidence = switch (commonDays.length) {
    < 14 => EvidenceLevel.weak,
    < 30 => EvidenceLevel.moderate,
    _ => EvidenceLevel.strong,
  };

  insights.add(
    CrossDomainInsight(
      title: 'Energía consumida y volumen de entrenamiento',
      description:
          'Se observó una correlación entre calorías estimadas consumidas '
          'y volumen de entrenamiento. Los datos de nutrición son '
          'estimaciones sintéticas con incertidumbre alta.',
      method: 'Coeficiente de correlación de Pearson',
      sampleSize: commonDays.length,
      correlation: correlation,
      limitations: [
        'Datos nutricionales son estimaciones, no medidas reales',
        'Correlación no implica causalidad',
        'No controla tipo de macro ni momento de consumo',
        commonDays.length < 14
            ? 'Muestra pequeña (n < 14): resultados inestables'
            : 'Muestra moderada: interpretar con precaución',
      ],
      evidenceLevel: evidence,
    ),
  );

  return insights;
}
