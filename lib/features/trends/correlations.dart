import '../../core/ledger.dart';
import '../../core/models.dart';
import '../../core/statistics.dart' as stats;
import 'trends.dart';

/// Motor de correlaciones para métricas de salud
class CorrelationEngine {
  const CorrelationEngine(this.ledger);
  final Ledger ledger;

  /// Obtiene series temporales alineadas para las métricas disponibles
  Map<String, (List<DateTime>, List<double>)> getAvailableSeries({int? days}) {
    final now = DateTime.now();
    final threshold = days == null
        ? null
        : DateTime(now.year, now.month, now.day - days + 1);

    final series = <String, (List<DateTime>, List<double>)>{};

    // Peso
    final weights = ledger.records(Kind.weight)
        .where((r) => r.number('value') != null &&
            (threshold == null || !r.date.isBefore(threshold)))
        .toList();
    if (weights.length >= 2) {
      series['Peso (kg)'] = (
        weights.map((r) => r.date).toList(),
        weights.map((r) => r.number('value')!).toList(),
      );
    }

    // Sueño - duración
    final sleep = ledger.records(Kind.sleep)
        .where((r) => r.number('duration') != null &&
            (threshold == null || !r.date.isBefore(threshold)))
        .toList();
    if (sleep.length >= 2) {
      series['Sueño (horas)'] = (
        sleep.map((r) => r.date).toList(),
        sleep.map((r) => r.number('duration')!).toList(),
      );
    }

    // Entrenamiento - volumen (sets * reps * load) por sesión
    final sessions = ledger.records(Kind.session)
        .where((r) => (threshold == null || !r.date.isBefore(threshold)))
        .toList();
    if (sessions.length >= 2) {
      final sessionVolumes = <String, double>{};
      for (final s in sessions) {
        final sets = s.number('sets') ?? 0;
        final reps = s.number('reps') ?? 0;
        final load = s.number('load') ?? 0;
        final volume = sets * reps * load;
        final key = dayKey(s.date);
        sessionVolumes[key] = (sessionVolumes[key] ?? 0) + volume;
      }
      if (sessionVolumes.length >= 2) {
        final sorted = sessionVolumes.entries.toList()
          ..sort((a, b) => parseDay(a.key)!.compareTo(parseDay(b.key)!));
        series['Volumen entrenamiento'] = (
          sorted.map((e) => parseDay(e.key)!).toList(),
          sorted.map((e) => e.value).toList(),
        );
      }
    }

    // Biomarcadores - cada uno como serie separada
    final biomarkers = ledger.records(Kind.biomarker)
        .where((r) => r.number('value') != null &&
            (threshold == null || !r.date.isBefore(threshold)))
        .toList();
    final biomarkerGroups = <String, List<Record>>{};
    for (final b in biomarkers) {
      final key = biomarkerKey(b);
      biomarkerGroups.putIfAbsent(key, () => []).add(b);
    }
    for (final entry in biomarkerGroups.entries) {
      final records = entry.value;
      if (records.length >= 2) {
        series['Biomarcador: ${entry.key}'] = (
          records.map((r) => r.date).toList(),
          records.map((r) => r.number('value')!).toList(),
        );
      }
    }

    // Composición corporal
    final composition = ledger.records(Kind.composition)
        .where((r) => r.number('value') != null &&
            (threshold == null || !r.date.isBefore(threshold)))
        .toList();
    final compositionGroups = <String, List<Record>>{};
    for (final c in composition) {
      final key = '${c.text('name').trim().toLowerCase()} · ${c.text('unit').trim()}';
      compositionGroups.putIfAbsent(key, () => []).add(c);
    }
    for (final entry in compositionGroups.entries) {
      final records = entry.value;
      if (records.length >= 2) {
        series['Composición: ${entry.key}'] = (
          records.map((r) => r.date).toList(),
          records.map((r) => r.number('value')!).toList(),
        );
      }
    }

    // Nutrición - calorías diarias
    final nutrition = ledger.records(Kind.nutrition)
        .where((r) => (threshold == null || !r.date.isBefore(threshold)))
        .toList();
    if (nutrition.length >= 2) {
      final dailyCalories = <String, double>{};
      for (final n in nutrition) {
        final key = dayKey(n.date);
        final energy = n.number('energy') ?? 0;
        dailyCalories[key] = (dailyCalories[key] ?? 0) + energy;
      }
      if (dailyCalories.length >= 2) {
        final sorted = dailyCalories.entries.toList()
          ..sort((a, b) => parseDay(a.key)!.compareTo(parseDay(b.key)!));
        series['Nutrición (kcal/día)'] = (
          sorted.map((e) => parseDay(e.key)!).toList(),
          sorted.map((e) => e.value).toList(),
        );
      }
    }

    // Hidratación - volumen diario
    final hydration = ledger.records(Kind.hydration)
        .where((r) => r.number('value') != null &&
            (threshold == null || !r.date.isBefore(threshold)))
        .toList();
    if (hydration.length >= 2) {
      final dailyVolume = <String, double>{};
      for (final h in hydration) {
        final key = dayKey(h.date);
        final volume = h.number('value') ?? 0;
        dailyVolume[key] = (dailyVolume[key] ?? 0) + volume;
      }
      if (dailyVolume.length >= 2) {
        final sorted = dailyVolume.entries.toList()
          ..sort((a, b) => parseDay(a.key)!.compareTo(parseDay(b.key)!));
        series['Hidratación (mL/día)'] = (
          sorted.map((e) => parseDay(e.key)!).toList(),
          sorted.map((e) => e.value).toList(),
        );
      }
    }

    return series;
  }

  /// Calcula matriz de correlación completa
  stats.CorrelationMatrixResult computeCorrelationMatrix({
    int? days,
    bool useSpearman = false,
  }) {
    final series = getAvailableSeries(days: days);
    return stats.computeCorrelationMatrix(series, useSpearman: useSpearman);
  }

  /// Calcula correlaciones con lag para pares específicos
  Map<String, Map<int, stats.CorrelationResult>> computeLaggedCorrelations({
    int? days,
    int maxLag = 7,
    bool useSpearman = false,
  }) {
    final series = getAvailableSeries(days: days);
    final results = <String, Map<int, stats.CorrelationResult>>{};

    // Pares de interés para lag analysis
    final pairs = <(String, String)>[
      ('Sueño (horas)', 'Peso (kg)'),
      ('Volumen entrenamiento', 'Peso (kg)'),
      ('Hidratación (mL/día)', 'Peso (kg)'),
      ('Nutrición (kcal/día)', 'Peso (kg)'),
      ('Sueño (horas)', 'Volumen entrenamiento'),
    ];

    for (final (xName, yName) in pairs) {
      if (series.containsKey(xName) && series.containsKey(yName)) {
        final (datesX, valuesX) = series[xName]!;
        final (datesY, valuesY) = series[yName]!;
        final key = '$xName → $yName';
        results[key] = stats.computeLaggedCorrelations(
          datesX, valuesX, datesY, valuesY,
          maxLag: maxLag,
          useSpearman: useSpearman,
        );
      }
    }

    // También para biomarcadores vs peso
    for (final entry in series.entries) {
      if (entry.key.startsWith('Biomarcador:') && series.containsKey('Peso (kg)')) {
        final (datesX, valuesX) = entry.value;
        final (datesY, valuesY) = series['Peso (kg)']!;
        final key = '${entry.key} → Peso (kg)';
        results[key] = stats.computeLaggedCorrelations(
          datesX, valuesX, datesY, valuesY,
          maxLag: maxLag,
          useSpearman: useSpearman,
        );
      }
    }

    return results;
  }

  /// Calcula regresión lineal para un par específico
  stats.LinearRegressionResult? computeRegression(
    String xVariable,
    String yVariable, {
    int? days,
  }) {
    final series = getAvailableSeries(days: days);
    if (!series.containsKey(xVariable) || !series.containsKey(yVariable)) {
      return null;
    }
    final (datesX, valuesX) = series[xVariable]!;
    final (datesY, valuesY) = series[yVariable]!;

    final (alignedX, alignedY, dateRange, missing) = stats.alignSeries(
      datesX, valuesX, datesY, valuesY,
    );

    if (alignedX.length < 2) return null;

    return stats.linearRegression(alignedX, alignedY,
        dateRange: dateRange, missingData: missing);
  }

  /// Obtiene correlación simple entre dos variables
  stats.CorrelationResult? getCorrelation(
    String xVariable,
    String yVariable, {
    int? days,
    bool useSpearman = false,
  }) {
    final series = getAvailableSeries(days: days);
    if (!series.containsKey(xVariable) || !series.containsKey(yVariable)) {
      return null;
    }
    final (datesX, valuesX) = series[xVariable]!;
    final (datesY, valuesY) = series[yVariable]!;

    final (alignedX, alignedY, dateRange, missing) = stats.alignSeries(
      datesX, valuesX, datesY, valuesY,
    );

    if (alignedX.length < 2) return null;

    if (useSpearman) {
      return stats.spearmanCorrelation(alignedX, alignedY,
          dateRange: dateRange, missingData: missing);
    }
    return stats.pearsonCorrelation(alignedX, alignedY,
        dateRange: dateRange, missingData: missing);
  }
}
