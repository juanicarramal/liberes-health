import 'dart:math' as math;

import 'models.dart';

/// Resultado de correlación con significancia estadística
class CorrelationResult {
  const CorrelationResult({
    required this.r,
    required this.pValue,
    required this.n,
    required this.confidenceInterval,
    required this.method,
    required this.dateRange,
    required this.missingData,
    this.slope,
    this.intercept,
    this.rSquared,
    this.defined = true,
    this.reason,
  });

  final double r;
  final double pValue;
  final int n;
  final (double lower, double upper) confidenceInterval;
  final String method;
  final (DateTime start, DateTime end) dateRange;
  final int missingData;
  final double? slope;
  final double? intercept;
  final double? rSquared;
  /// False when the statistic is undefined, e.g. a constant series.
  final bool defined;
  final String? reason;

  String get interpretation {
    final absR = r.abs();
    if (absR < 0.1) return 'Correlación despreciable';
    if (absR < 0.3) return 'Correlación débil';
    if (absR < 0.5) return 'Correlación moderada';
    if (absR < 0.7) return 'Correlación fuerte';
    return 'Correlación muy fuerte';
  }

  String get significance {
    if (pValue < 0.001) return 'p < 0.001 ***';
    if (pValue < 0.01) return 'p < 0.01 **';
    if (pValue < 0.05) return 'p < 0.05 *';
    if (pValue < 0.1) return 'p < 0.10 ·';
    return 'No significativo (p ≥ 0.10)';
  }

  bool get isSignificant => defined && hasSufficientData && pValue < 0.05;
  bool get hasSufficientData => n >= 7;
}

/// Resultado de regresión lineal
class LinearRegressionResult {
  const LinearRegressionResult({
    required this.slope,
    required this.intercept,
    required this.rSquared,
    required this.r,
    required this.pValue,
    required this.n,
    required this.standardError,
    required this.confidenceIntervalSlope,
    required this.confidenceIntervalIntercept,
    required this.dateRange,
    required this.missingData,
    this.defined = true,
    this.reason,
  });

  final double slope;
  final double intercept;
  final double rSquared;
  final double r;
  final double pValue;
  final int n;
  final double standardError;
  final (double lower, double upper) confidenceIntervalSlope;
  final (double lower, double upper) confidenceIntervalIntercept;
  final (DateTime start, DateTime end) dateRange;
  final int missingData;
  final bool defined;
  final String? reason;

  double predict(double x) => slope * x + intercept;

  String get slopeInterpretation {
    if (slope > 0) return 'Relación positiva: al aumentar X, Y tiende a aumentar';
    if (slope < 0) return 'Relación negativa: al aumentar X, Y tiende a disminuir';
    return 'Sin relación lineal aparente';
  }
}

/// Resultado de matriz de correlación
class CorrelationMatrixResult {
  const CorrelationMatrixResult({
    required this.variables,
    required this.matrix,
    required this.pValues,
    required this.sampleSizes,
    required this.dateRange,
    required this.missingData,
  });

  final List<String> variables;
  final List<List<double>> matrix;
  final List<List<double>> pValues;
  final List<List<int>> sampleSizes;
  final (DateTime start, DateTime end) dateRange;
  final int missingData;

  CorrelationResult getCorrelation(int i, int j) {
    final n = sampleSizes[i][j];
    if (n < 7) {
      return CorrelationResult(
        r: matrix[i][j],
        pValue: 1.0,
        n: n,
        confidenceInterval: (0.0, 0.0),
        method: 'Pearson',
        dateRange: dateRange,
        missingData: missingData,
      );
    }
    return CorrelationResult(
      r: matrix[i][j],
      pValue: pValues[i][j],
      n: n,
      confidenceInterval: _fisherConfidenceInterval(matrix[i][j], n),
      method: 'Pearson',
      dateRange: dateRange,
      missingData: missingData,
    );
  }

  (double, double) _fisherConfidenceInterval(double r, int n) {
    final z = 0.5 * math.log((1 + r) / (1 - r));
    final se = 1 / math.sqrt(n - 3);
    final zCrit = 1.96;
    final lowerZ = z - zCrit * se;
    final upperZ = z + zCrit * se;
    final lower = (math.exp(2 * lowerZ) - 1) / (math.exp(2 * lowerZ) + 1);
    final upper = (math.exp(2 * upperZ) - 1) / (math.exp(2 * upperZ) + 1);
    return (lower, upper);
  }
}

/// Calcula la correlación de Pearson entre dos series
CorrelationResult pearsonCorrelation(
  List<double> x,
  List<double> y, {
  required (DateTime start, DateTime end) dateRange,
  required int missingData,
}) {
  final n = x.length;
  if (n < 2) {
    return CorrelationResult(
      r: 0.0,
      pValue: 1.0,
      n: n,
      confidenceInterval: (0.0, 0.0),
      method: 'Pearson',
      dateRange: dateRange,
      missingData: missingData,
    );
  }

  final meanX = x.reduce((a, b) => a + b) / n;
  final meanY = y.reduce((a, b) => a + b) / n;

  double cov = 0;
  double varX = 0;
  double varY = 0;

  for (var i = 0; i < n; i++) {
    final dx = x[i] - meanX;
    final dy = y[i] - meanY;
    cov += dx * dy;
    varX += dx * dx;
    varY += dy * dy;
  }

  final defined = varX > 0 && varY > 0;
  if (!defined) {
    return CorrelationResult(
      r: 0,
      pValue: 1,
      n: n,
      confidenceInterval: (0, 0),
      method: 'Pearson',
      dateRange: dateRange,
      missingData: missingData,
      defined: false,
      reason: 'Una de las series es constante.',
    );
  }
  final r = cov / math.sqrt(varX * varY);
  final clampedR = r.clamp(-1.0 + 1e-10, 1.0 - 1e-10);

  // t-statistic for Pearson correlation
  final t = n > 2 ? clampedR * math.sqrt((n - 2) / (1 - clampedR * clampedR)) : 0.0;
  final pValue = n > 2 ? 2 * (1 - _studentTCDF(t.abs(), n - 2)) : 1.0;

  // Fisher z-transformation for confidence interval
  final z = 0.5 * math.log((1 + clampedR) / (1 - clampedR));
  final se = n > 3 ? 1 / math.sqrt(n - 3) : 1.0;
  final zCrit = 1.96;
  final lowerZ = z - zCrit * se;
  final upperZ = z + zCrit * se;
  final lower = (math.exp(2 * lowerZ) - 1) / (math.exp(2 * lowerZ) + 1);
  final upper = (math.exp(2 * upperZ) - 1) / (math.exp(2 * upperZ) + 1);

  return CorrelationResult(
    r: clampedR,
    pValue: pValue,
    n: n,
    confidenceInterval: (lower, upper),
    method: 'Pearson',
    dateRange: dateRange,
    missingData: missingData,
  );
}

/// Calcula la correlación de Spearman (basada en rangos)
CorrelationResult spearmanCorrelation(
  List<double> x,
  List<double> y, {
  required (DateTime start, DateTime end) dateRange,
  required int missingData,
}) {
  final n = x.length;
  if (n < 2) {
    return CorrelationResult(
      r: 0.0,
      pValue: 1.0,
      n: n,
      confidenceInterval: (0.0, 0.0),
      method: 'Spearman',
      dateRange: dateRange,
      missingData: missingData,
    );
  }

  final rankX = _rankTransform(x);
  final rankY = _rankTransform(y);

  // Pearson over average ranks is the tie-correct definition of Spearman.
  // The shortcut 1 - 6Σd²/(n(n²-1)) is only valid without ties.
  final ranked = pearsonCorrelation(
    rankX,
    rankY,
    dateRange: dateRange,
    missingData: missingData,
  );
  if (!ranked.defined) {
    return CorrelationResult(
      r: 0,
      pValue: 1,
      n: n,
      confidenceInterval: (0, 0),
      method: 'Spearman',
      dateRange: dateRange,
      missingData: missingData,
      defined: false,
      reason: ranked.reason,
    );
  }
  final clampedR = ranked.r;

  // t-statistic for Spearman
  final t = n > 2 ? clampedR * math.sqrt((n - 2) / (1 - clampedR * clampedR)) : 0.0;
  final pValue = n > 2 ? 2 * (1 - _studentTCDF(t.abs(), n - 2)) : 1.0;

  // Aproximación de Fisher para intervalo de confianza
  final z = 0.5 * math.log((1 + clampedR) / (1 - clampedR));
  final se = n > 3 ? 1 / math.sqrt(n - 3) : 1.0;
  final zCrit = 1.96;
  final lowerZ = z - zCrit * se;
  final upperZ = z + zCrit * se;
  final lower = (math.exp(2 * lowerZ) - 1) / (math.exp(2 * lowerZ) + 1);
  final upper = (math.exp(2 * upperZ) - 1) / (math.exp(2 * upperZ) + 1);

  return CorrelationResult(
    r: clampedR,
    pValue: pValue,
    n: n,
    confidenceInterval: (lower, upper),
      method: 'Spearman',
    dateRange: dateRange,
    missingData: missingData,
  );
}

/// Calcula regresión lineal simple
LinearRegressionResult linearRegression(
  List<double> x,
  List<double> y, {
  required (DateTime start, DateTime end) dateRange,
  required int missingData,
}) {
  final n = x.length;
  if (n < 2) {
    return LinearRegressionResult(
      slope: 0.0,
      intercept: 0.0,
      rSquared: 0.0,
      r: 0.0,
      pValue: 1.0,
      n: n,
      standardError: 0.0,
      confidenceIntervalSlope: (0.0, 0.0),
      confidenceIntervalIntercept: (0.0, 0.0),
      dateRange: dateRange,
      missingData: missingData,
    );
  }

  final meanX = x.reduce((a, b) => a + b) / n;
  final meanY = y.reduce((a, b) => a + b) / n;

  double cov = 0;
  double varX = 0;

  for (var i = 0; i < n; i++) {
    final dx = x[i] - meanX;
    final dy = y[i] - meanY;
    cov += dx * dy;
    varX += dx * dx;
  }

  final slope = varX > 0 ? cov / varX : 0.0;
  final intercept = meanY - slope * meanX;

  // R-squared
  double ssTot = 0;
  double ssRes = 0;
  for (var i = 0; i < n; i++) {
    final predicted = slope * x[i] + intercept;
    ssTot += (y[i] - meanY) * (y[i] - meanY);
    ssRes += (y[i] - predicted) * (y[i] - predicted);
  }
  final rSquared = ssTot > 0 ? 1 - ssRes / ssTot : 0.0;
  final r = varX > 0 && ssTot > 0
      ? cov / math.sqrt(varX * ssTot)
      : 0.0;

  // Standard error of estimate
  final standardError = n > 2 ? math.sqrt(ssRes / (n - 2)) : 0.0;

  // Standard error of slope
  final seSlope = varX > 0 && n > 2 ? standardError / math.sqrt(varX) : 0.0;
  final tCrit = n > 2 ? _studentTInverse(0.975, n - 2) : 1.96;
  final ciSlopeLower = slope - tCrit * seSlope;
  final ciSlopeUpper = slope + tCrit * seSlope;

  // Standard error of intercept
  final meanXSquared = meanX * meanX;
  final seIntercept = n > 2
      ? standardError * math.sqrt(1.0 / n + meanXSquared / varX)
      : 0.0;
  final ciInterceptLower = intercept - tCrit * seIntercept;
  final ciInterceptUpper = intercept + tCrit * seIntercept;

  // p-value for slope
  final tSlope = seSlope > 0 ? slope / seSlope : 0.0;
  final pValue = n > 2 ? 2 * (1 - _studentTCDF(tSlope.abs(), n - 2)) : 1.0;

  return LinearRegressionResult(
    slope: slope,
    intercept: intercept,
    rSquared: rSquared,
    r: r.clamp(-1.0, 1.0),
    pValue: pValue,
    n: n,
    standardError: standardError,
    confidenceIntervalSlope: (ciSlopeLower, ciSlopeUpper),
    confidenceIntervalIntercept: (ciInterceptLower, ciInterceptUpper),
    dateRange: dateRange,
    missingData: missingData,
    defined: varX > 0 && ssTot > 0,
    reason: varX > 0 && ssTot > 0 ? null : 'La serie X es constante.',
  );
}

/// Transformación a rangos para Spearman (maneja empates con rangos promedio)
List<double> _rankTransform(List<double> values) {
  final indexed = <int, double>{};
  for (var i = 0; i < values.length; i++) {
    indexed[i] = values[i];
  }
  final sorted = indexed.entries.toList()
    ..sort((a, b) => a.value.compareTo(b.value));

  final ranks = List<double>.filled(values.length, 0);
  var i = 0;
  while (i < sorted.length) {
    var j = i;
    while (j < sorted.length && sorted[j].value == sorted[i].value) {
      j++;
    }
    final avgRank = (i + 1 + j) / 2.0;
    for (var k = i; k < j; k++) {
      ranks[sorted[k].key] = avgRank;
    }
    i = j;
  }
  return ranks;
}

/// CDF de la distribución t de Student (aproximación)
double _studentTCDF(double t, int df) {
  if (t <= 0) return 0.0;
  if (df <= 0) return 1.0;

  // Aproximación usando la función beta incompleta
  // Para df grande, se aproxima a normal
  if (df > 100) {
    return _normalCDF(t);
  }

  // Uso de la aproximación de la función beta regularizada
  final x = df / (df + t * t);
  final a = df / 2.0;
  final b = 0.5;
  return 1 - 0.5 * _incompleteBeta(x, a, b);
}

/// Inversa de la distribución t de Student (aproximación)
double _studentTInverse(double p, int df) {
  if (df > 100) return _normalInverse(p);
  // Aproximación simple para valores críticos comunes
  if (df == 1) return p >= 0.975 ? 12.71 : (p > 0.95 ? 6.31 : 1.96);
  if (df == 2) return p >= 0.975 ? 4.30 : (p > 0.95 ? 2.92 : 1.96);
  if (df == 3) return p >= 0.975 ? 3.18 : (p > 0.95 ? 2.35 : 1.96);
  if (df == 4) return p >= 0.975 ? 2.78 : (p > 0.95 ? 2.13 : 1.96);
  if (df == 5) return p >= 0.975 ? 2.57 : (p > 0.95 ? 2.02 : 1.96);
  if (df == 6) return p >= 0.975 ? 2.45 : (p > 0.95 ? 1.94 : 1.96);
  if (df == 7) return p >= 0.975 ? 2.36 : (p > 0.95 ? 1.89 : 1.96);
  if (df == 8) return p >= 0.975 ? 2.31 : (p > 0.95 ? 1.86 : 1.96);
  if (df == 9) return p >= 0.975 ? 2.26 : (p > 0.95 ? 1.83 : 1.96);
  if (df == 10) return p >= 0.975 ? 2.23 : (p > 0.95 ? 1.81 : 1.96);
  // Para df > 10, aproximación normal con corrección
  final z = _normalInverse(p);
  return z * (1 + (z * z + 1) / (4 * df) + (5 * z * z * z + 16 * z + 3) / (96 * df * df));
}

/// CDF de la distribución normal estándar
double _normalCDF(double x) {
  return 0.5 * (1 + _erf(x / math.sqrt(2)));
}

/// Inversa de la distribución normal estándar (aproximación)
double _normalInverse(double p) {
  if (p <= 0) return -double.infinity;
  if (p >= 1) return double.infinity;
  final a1 = -3.969683028665376;
  final a2 = 22.09460984245205;
  final a3 = -27.59285104469687;
  final a4 = 13.82670833794511;
  final a5 = -3.066479806614716;
  final a6 = 0.2506628277459239;
  final b1 = -5.447609879822406;
  final b2 = 16.15858368580409;
  final b3 = -15.56989798598866;
  final b4 = 6.680131188771972;
  final b5 = -1.328068155288572;
  final c1 = -0.007784894002430293;
  final c2 = -0.3223964580411365;
  final c3 = -2.400758277161838;
  final c4 = -2.549732539343734;
  final c5 = 4.374664141464968;
  final c6 = 2.938163982698783;
  final d1 = 0.007784695709041462;
  final d2 = 0.3224671290700398;
  final d3 = 2.445134137142996;
  final d4 = 3.754408661907416;

  final pLow = 0.02425;
  final pHigh = 1 - pLow;

  double q, r, x;

  if (p < pLow) {
    q = math.sqrt(-2 * math.log(p));
    x = (((((c1 * q + c2) * q + c3) * q + c4) * q + c5) * q + c6) /
        ((((d1 * q + d2) * q + d3) * q + d4) * q + 1);
  } else if (p <= pHigh) {
    q = p - 0.5;
    r = q * q;
    x = (((((a1 * r + a2) * r + a3) * r + a4) * r + a5) * r + a6) * q /
        (((((b1 * r + b2) * r + b3) * r + b4) * r + b5) * r + 1);
  } else {
    q = math.sqrt(-2 * math.log(1 - p));
    x = -(((((c1 * q + c2) * q + c3) * q + c4) * q + c5) * q + c6) /
        ((((d1 * q + d2) * q + d3) * q + d4) * q + 1);
  }
  return x;
}

/// Función de error (aproximación)
double _erf(double x) {
  final sign = x < 0 ? -1.0 : 1.0;
  x = x.abs();
  final t = 1.0 / (1.0 + 0.3275911 * x);
  final poly = t * (0.254829592 + t * (-0.284496736 + t * (1.421413741 + t * (-1.453152027 + t * 1.061405429))));
  return sign * (1 - poly * math.exp(-x * x));
}

/// Función beta incompleta regularizada (aproximación simple)
double _incompleteBeta(double x, double a, double b) {
  if (x <= 0) return 0.0;
  if (x >= 1) return 1.0;
  // Aproximación usando serie continua
  final bt = math.exp(_lgamma(a + b) - _lgamma(a) - _lgamma(b) + a * math.log(x) + b * math.log(1 - x));
  if (x < (a + 1) / (a + b + 2)) {
    return bt * _betaContinuedFraction(x, a, b) / a;
  } else {
    return 1 - bt * _betaContinuedFraction(1 - x, b, a) / b;
  }
}

double _betaContinuedFraction(double x, double a, double b) {
  const maxIter = 100;
  const eps = 1e-10;
  double c = 1.0;
  double d = 1.0 - (a + b) * x / (a + 1);
  if (d.abs() < eps) d = eps;
  d = 1.0 / d;
  double h = d;
  for (var m = 1; m <= maxIter; m++) {
    final m2 = 2 * m;
    double aa = m * (b - m) * x / ((a + m2 - 1) * (a + m2));
    d = 1 + aa * d;
    if (d.abs() < eps) d = eps;
    c = 1 + aa / c;
    if (c.abs() < eps) c = eps;
    d = 1 / d;
    final del = d * c;
    h *= del;
    if ((del - 1).abs() < eps) break;
  }
  return h;
}

double _lgamma(double x) {
  // Aproximación de Stirling para lgamma
  if (x <= 0) return double.infinity;
  final c = [0.99999999999980993, 676.5203681218851, -1259.1392167224028,
    771.32342877765313, -176.61502916214059, 12.507343278686905,
    -0.13857109526572012, 9.9843695780195716e-6, 1.5056327351493116e-7];
  if (x < 0.5) {
    return math.log(math.pi / math.sin(math.pi * x)) - _lgamma(1 - x);
  }
  x -= 1;
  double sum = c[0];
  for (var i = 1; i < c.length; i++) {
    sum += c[i] / (x + i);
  }
  final t = x + c.length - 1.5;
  return 0.5 * math.log(2 * math.pi) + (x + 0.5) * math.log(t) - t + math.log(sum);
}

/// Oráculos internos expuestos para pruebas de regresión numérica.
double studentTCdfForTesting(double t, int degreesOfFreedom) =>
    _studentTCDF(t, degreesOfFreedom);

double studentTInverseForTesting(double p, int degreesOfFreedom) =>
    _studentTInverse(p, degreesOfFreedom);

double incompleteBetaForTesting(double x, double a, double b) =>
    _incompleteBeta(x, a, b);

double logGammaForTesting(double x) => _lgamma(x);

/// Alinea dos series temporales por fecha (pairwise deletion)
(List<double> x, List<double> y, (DateTime, DateTime) dateRange, int missingCount) alignSeries(
  List<DateTime> datesX,
  List<double> valuesX,
  List<DateTime> datesY,
  List<double> valuesY, {
  int maxLagDays = 0,
}) {
  if (maxLagDays == 0) {
    // Alineación directa por fecha exacta
    final mapY = <String, double>{};
    for (var i = 0; i < datesY.length; i++) {
      mapY[dayKey(datesY[i])] = valuesY[i];
    }
    final alignedX = <double>[];
    final alignedY = <double>[];
    DateTime? minDate;
    DateTime? maxDate;
    int missing = 0;

    for (var i = 0; i < datesX.length; i++) {
      final key = dayKey(datesX[i]);
      if (mapY.containsKey(key)) {
        alignedX.add(valuesX[i]);
        alignedY.add(mapY[key]!);
        minDate = minDate == null || datesX[i].isBefore(minDate) ? datesX[i] : minDate;
        maxDate = maxDate == null || datesX[i].isAfter(maxDate) ? datesX[i] : maxDate;
      } else {
        missing++;
      }
    }
    return (alignedX, alignedY, (minDate ?? DateTime.now(), maxDate ?? DateTime.now()), missing);
  } else {
    // Alineación con lag (ej: sleep ayer -> weight hoy)
    final mapY = <String, double>{};
    for (var i = 0; i < datesY.length; i++) {
      mapY[dayKey(datesY[i])] = valuesY[i];
    }
    final alignedX = <double>[];
    final alignedY = <double>[];
    DateTime? minDate;
    DateTime? maxDate;
    int missing = 0;

    for (var i = 0; i < datesX.length; i++) {
      final lagDate = datesX[i].subtract(Duration(days: maxLagDays));
      final key = dayKey(lagDate);
      if (mapY.containsKey(key)) {
        alignedX.add(valuesX[i]);
        alignedY.add(mapY[key]!);
        minDate = minDate == null || datesX[i].isBefore(minDate) ? datesX[i] : minDate;
        maxDate = maxDate == null || datesX[i].isAfter(maxDate) ? datesX[i] : maxDate;
      } else {
        missing++;
      }
    }
    return (alignedX, alignedY, (minDate ?? DateTime.now(), maxDate ?? DateTime.now()), missing);
  }
}

/// Calcula matriz de correlación para múltiples variables
CorrelationMatrixResult computeCorrelationMatrix(
  Map<String, (List<DateTime>, List<double>)> seriesMap, {
  bool useSpearman = false,
}) {
  final variables = seriesMap.keys.toList();
  final nVars = variables.length;
  final matrix = List.generate(nVars, (_) => List.filled(nVars, 0.0));
  final pValues = List.generate(nVars, (_) => List.filled(nVars, 1.0));
  final sampleSizes = List.generate(nVars, (_) => List.filled(nVars, 0));

  DateTime? globalMin;
  DateTime? globalMax;
  int totalMissing = 0;

  for (var i = 0; i < nVars; i++) {
    for (var j = i; j < nVars; j++) {
      final varI = variables[i];
      final varJ = variables[j];
      final (datesI, valuesI) = seriesMap[varI]!;
      final (datesJ, valuesJ) = seriesMap[varJ]!;

      final (alignedX, alignedY, dateRange, missing) = alignSeries(
        datesI, valuesI, datesJ, valuesJ,
      );

      totalMissing += missing;
      globalMin = globalMin == null || dateRange.$1.isBefore(globalMin) ? dateRange.$1 : globalMin;
      globalMax = globalMax == null || dateRange.$2.isAfter(globalMax) ? dateRange.$2 : globalMax;

      CorrelationResult result;
      if (useSpearman) {
        result = spearmanCorrelation(alignedX, alignedY,
            dateRange: dateRange, missingData: missing);
      } else {
        result = pearsonCorrelation(alignedX, alignedY,
            dateRange: dateRange, missingData: missing);
      }

      matrix[i][j] = result.r;
      matrix[j][i] = result.r;
      pValues[i][j] = result.pValue;
      pValues[j][i] = result.pValue;
      sampleSizes[i][j] = result.n;
      sampleSizes[j][i] = result.n;
    }
  }

  return CorrelationMatrixResult(
    variables: variables,
    matrix: matrix,
    pValues: pValues,
    sampleSizes: sampleSizes,
    dateRange: (globalMin ?? DateTime.now(), globalMax ?? DateTime.now()),
    missingData: totalMissing,
  );
}

/// Calcula correlaciones con lag temporal (ej: sleep día N -> weight día N+1)
Map<int, CorrelationResult> computeLaggedCorrelations(
  List<DateTime> datesX,
  List<double> valuesX,
  List<DateTime> datesY,
  List<double> valuesY, {
  int maxLag = 7,
  bool useSpearman = false,
}) {
  final results = <int, CorrelationResult>{};

  for (var lag = -maxLag; lag <= maxLag; lag++) {
    final (alignedX, alignedY, dateRange, missing) = alignSeries(
      datesX, valuesX, datesY, valuesY,
      maxLagDays: -lag, // Negativo porque alignSeries resta el lag
    );

    CorrelationResult result;
    if (useSpearman) {
      result = spearmanCorrelation(alignedX, alignedY,
          dateRange: dateRange, missingData: missing);
    } else {
      result = pearsonCorrelation(alignedX, alignedY,
          dateRange: dateRange, missingData: missing);
    }
    results[lag] = result;
  }

  return results;
}
