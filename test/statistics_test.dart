import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/statistics.dart';

void main() {
  final range = (
    DateTime(2026, 1, 1),
    DateTime(2026, 1, 10),
  );

  test('Pearson identifica relaciones perfectas positivas y negativas', () {
    final positive = pearsonCorrelation(
      [1, 2, 3, 4, 5],
      [2, 4, 6, 8, 10],
      dateRange: range,
      missingData: 0,
    );
    final negative = pearsonCorrelation(
      [1, 2, 3, 4, 5],
      [10, 8, 6, 4, 2],
      dateRange: range,
      missingData: 0,
    );

    expect(positive.r, closeTo(1, 1e-9));
    expect(negative.r, closeTo(-1, 1e-9));
    expect(positive.defined, isTrue);
    expect(positive.confidenceInterval.$1, lessThan(1));
  });

  test('Spearman usa Pearson sobre rangos promedio cuando hay empates', () {
    final result = spearmanCorrelation(
      [1, 2, 2, 4, 5],
      [1, 3, 2, 5, 4],
      dateRange: range,
      missingData: 0,
    );

    // scipy.stats.spearmanr reference: 0.8720815992723809.
    expect(result.r, closeTo(0.8720815993, 1e-9));
    expect(result.method, 'Spearman');
  });

  test('series constante no se presenta como correlación válida cero', () {
    final result = pearsonCorrelation(
      [3, 3, 3, 3],
      [1, 2, 3, 4],
      dateRange: range,
      missingData: 0,
    );

    expect(result.defined, isFalse);
    expect(result.isSignificant, isFalse);
    expect(result.reason, contains('constante'));
  });

  test('regresión conserva pendiente, intercepto y signo de r', () {
    final result = linearRegression(
      [1, 2, 3, 4, 5],
      [10, 8, 6, 4, 2],
      dateRange: range,
      missingData: 0,
    );

    expect(result.slope, closeTo(-2, 1e-9));
    expect(result.intercept, closeTo(12, 1e-9));
    expect(result.r, closeTo(-1, 1e-9));
    expect(result.rSquared, closeTo(1, 1e-9));
  });

  test('oráculos t y gamma mantienen valores numéricos conocidos', () {
    expect(studentTCdfForTesting(2, 8), closeTo(0.959741881, 0.001));
    expect(studentTInverseForTesting(.975, 8), closeTo(2.306, 0.01));
    expect(logGammaForTesting(5), closeTo(3.1780538303, 1e-8));
    expect(incompleteBetaForTesting(1, 2, 3), closeTo(1, 1e-12));
  });

  test('alineación temporal respeta lag positivo como X antes que Y', () {
    final datesX = List.generate(5, (i) => DateTime(2026, 1, i + 1));
    final datesY = List.generate(5, (i) => DateTime(2026, 1, i + 2));
    final result = computeLaggedCorrelations(
      datesX,
      [1, 2, 3, 4, 5],
      datesY,
      [2, 4, 6, 8, 10],
      maxLag: 1,
    );

    expect(result[1]!.r, closeTo(1, 1e-9));
    expect(result[1]!.n, 5);
    expect(result[0]!.n, 4);
  });
}
