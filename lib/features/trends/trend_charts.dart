import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/models.dart';
import '../../core/statistics.dart';

/// Scatter plot con línea de regresión y banda de confianza
class ScatterPlot extends StatelessWidget {
  const ScatterPlot({
    super.key,
    required this.xValues,
    required this.yValues,
    required this.xLabel,
    required this.yLabel,
    this.regression,
    this.correlation,
    this.highlightIndex,
    this.onTapPoint,
  });

  final List<double> xValues;
  final List<double> yValues;
  final String xLabel;
  final String yLabel;
  final LinearRegressionResult? regression;
  final CorrelationResult? correlation;
  final int? highlightIndex;
  final void Function(int index)? onTapPoint;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _semanticsLabel,
      child: SizedBox(
        height: 280,
        width: double.infinity,
        child: CustomPaint(
          painter: _ScatterPlotPainter(
            xValues: xValues,
            yValues: yValues,
            xLabel: xLabel,
            yLabel: yLabel,
            regression: regression,
            correlation: correlation,
            highlightIndex: highlightIndex,
            onTapPoint: onTapPoint,
          ),
        ),
      ),
    );
  }

  String get _semanticsLabel {
    final n = xValues.length;
    final corrText = correlation != null
        ? 'Correlación ${correlation!.r.toStringAsFixed(2)} (${correlation!.significance})'
        : 'Sin cálculo de correlación';
    final regText = regression != null
        ? 'Regresión: y = ${regression!.slope.toStringAsFixed(3)}x + ${regression!.intercept.toStringAsFixed(3)}, R² = ${regression!.rSquared.toStringAsFixed(3)}'
        : 'Sin regresión';
    return 'Gráfico de dispersión con $n puntos. $xLabel vs $yLabel. $corrText. $regText';
  }
}

class _ScatterPlotPainter extends CustomPainter {
  _ScatterPlotPainter({
    required this.xValues,
    required this.yValues,
    required this.xLabel,
    required this.yLabel,
    this.regression,
    this.correlation,
    this.highlightIndex,
    this.onTapPoint,
  });

  final List<double> xValues;
  final List<double> yValues;
  final String xLabel;
  final String yLabel;
  final LinearRegressionResult? regression;
  final CorrelationResult? correlation;
  final int? highlightIndex;
  final void Function(int index)? onTapPoint;

  final List<Offset> _points = [];
  final List<Rect> _hitRects = [];
  double _minX = 0, _maxX = 1, _minY = 0, _maxY = 1;
  final double _left = 56, _top = 12;
  double _right = 20, _bottom = 40;

  @override
  void paint(Canvas canvas, Size size) {
    _computeLayout(size);
    _drawGrid(canvas, size);
    _drawAxes(canvas, size);
    _drawConfidenceBand(canvas, size);
    _drawRegressionLine(canvas, size);
    _drawPoints(canvas, size);
    _drawLabels(canvas, size);
    _drawLegend(canvas, size);
  }

  void _computeLayout(Size size) {
    _right = size.width - 12;
    _bottom = size.height - 12;

    _minX = xValues.reduce(math.min);
    _maxX = xValues.reduce(math.max);
    _minY = yValues.reduce(math.min);
    _maxY = yValues.reduce(math.max);

    final xPad = (_maxX - _minX) * 0.1;
    final yPad = (_maxY - _minY) * 0.1;
    if (xPad > 0) {
      _minX -= xPad;
      _maxX += xPad;
    } else {
      _minX -= 0.5;
      _maxX += 0.5;
    }
    if (yPad > 0) {
      _minY -= yPad;
      _maxY += yPad;
    } else {
      _minY -= 0.5;
      _maxY += 0.5;
    }

    _points.clear();
    _hitRects.clear();
    for (var i = 0; i < xValues.length; i++) {
      final x = _left + (_right - _left) * (xValues[i] - _minX) / (_maxX - _minX);
      final y = _bottom - (_bottom - _top) * (yValues[i] - _minY) / (_maxY - _minY);
      _points.add(Offset(x, y));
      _hitRects.add(Rect.fromCircle(center: Offset(x, y), radius: 14));
    }
  }

  void _drawGrid(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = border
      ..strokeWidth = 1;

    // Grid horizontal
    for (var i = 0; i <= 4; i++) {
      final y = _top + (_bottom - _top) * i / 4;
      canvas.drawLine(Offset(_left, y), Offset(_right, y), gridPaint);
    }
    // Grid vertical
    for (var i = 0; i <= 4; i++) {
      final x = _left + (_right - _left) * i / 4;
      canvas.drawLine(Offset(x, _top), Offset(x, _bottom), gridPaint);
    }
  }

  void _drawAxes(Canvas canvas, Size size) {
    final axisPaint = Paint()
      ..color = ink
      ..strokeWidth = 1.5;
    final labelPaint = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    // Eje X
    canvas.drawLine(Offset(_left, _bottom), Offset(_right, _bottom), axisPaint);
    for (var i = 0; i <= 4; i++) {
      final x = _left + (_right - _left) * i / 4;
      final value = _minX + (_maxX - _minX) * i / 4;
      canvas.drawLine(Offset(x, _bottom), Offset(x, _bottom + 4), axisPaint);
      labelPaint.text = TextSpan(
        text: decimal(value, digits: 1),
        style: const TextStyle(color: muted, fontSize: 10, fontFamily: 'Manrope'),
      );
      labelPaint.layout();
      labelPaint.paint(canvas, Offset(x - labelPaint.width / 2, _bottom + 6));
    }
    // Label X
    labelPaint.text = TextSpan(
      text: xLabel,
      style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w600, fontFamily: 'Manrope'),
    );
    labelPaint.layout();
    labelPaint.paint(canvas, Offset((_left + _right - labelPaint.width) / 2, _bottom + 22));

    // Eje Y
    canvas.drawLine(Offset(_left, _top), Offset(_left, _bottom), axisPaint);
    for (var i = 0; i <= 4; i++) {
      final y = _top + (_bottom - _top) * i / 4;
      final value = _maxY - (_maxY - _minY) * i / 4;
      canvas.drawLine(Offset(_left - 4, y), Offset(_left, y), axisPaint);
      labelPaint.text = TextSpan(
        text: decimal(value, digits: 1),
        style: const TextStyle(color: muted, fontSize: 10, fontFamily: 'Manrope'),
      );
      labelPaint.layout();
      labelPaint.paint(canvas, Offset(_left - 6 - labelPaint.width, y - labelPaint.height / 2));
    }
    // Label Y (rotado)
    labelPaint.text = TextSpan(
      text: yLabel,
      style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w600, fontFamily: 'Manrope'),
    );
    labelPaint.layout();
    final yLabelX = _left - 28 - labelPaint.height;
    final yLabelY = (_top + _bottom + labelPaint.width) / 2;
    canvas.save();
    canvas.translate(yLabelX, yLabelY);
    canvas.rotate(-math.pi / 2);
    labelPaint.paint(canvas, Offset(0, 0));
    canvas.restore();
  }

  void _drawConfidenceBand(Canvas canvas, Size size) {
    if (regression == null) return;

    final bandPaint = Paint()
      ..color = accent.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    final path = Path();
    final n = 50;
    for (var i = 0; i <= n; i++) {
      final frac = i / n;
      final x = _left + (_right - _left) * frac;
      final xVal = _minX + (_maxX - _minX) * frac;
      final yPred = regression!.slope * xVal + regression!.intercept;
      final se = regression!.standardError;
      final tCrit = 1.96;
      final margin = tCrit * se * math.sqrt(1 + 1 / regression!.n + math.pow((xVal - (regression!.intercept + regression!.slope * xVal) / 2), 2) / (regression!.n - 1));
      final yLower = _bottom - (_bottom - _top) * (yPred - margin - _minY) / (_maxY - _minY);

      if (i == 0) {
        path.moveTo(x, yLower.clamp(_top, _bottom));
      } else {
        path.lineTo(x, yLower.clamp(_top, _bottom));
      }
    }
    for (var i = n; i >= 0; i--) {
      final frac = i / n;
      final x = _left + (_right - _left) * frac;
      final xVal = _minX + (_maxX - _minX) * frac;
      final yPred = regression!.slope * xVal + regression!.intercept;
      final se = regression!.standardError;
      final tCrit = 1.96;
      final margin = tCrit * se * math.sqrt(1 + 1 / regression!.n + math.pow((xVal - (regression!.intercept + regression!.slope * xVal) / 2), 2) / (regression!.n - 1));
      final yUpper = _bottom - (_bottom - _top) * (yPred + margin - _minY) / (_maxY - _minY);
      path.lineTo(x, yUpper.clamp(_top, _bottom));
    }
    path.close();
    canvas.drawPath(path, bandPaint);
  }

  void _drawRegressionLine(Canvas canvas, Size size) {
    if (regression == null) return;

    final linePaint = Paint()
      ..color = accent
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final x1Val = _minX;
    final y1Val = regression!.slope * x1Val + regression!.intercept;
    final x2Val = _maxX;
    final y2Val = regression!.slope * x2Val + regression!.intercept;

    final x1 = _left;
    final y1 = _bottom - (_bottom - _top) * (y1Val - _minY) / (_maxY - _minY);
    final x2 = _right;
    final y2 = _bottom - (_bottom - _top) * (y2Val - _minY) / (_maxY - _minY);

    canvas.drawLine(Offset(x1, y1.clamp(_top, _bottom)), Offset(x2, y2.clamp(_top, _bottom)), linePaint);
  }

  void _drawPoints(Canvas canvas, Size size) {
    for (var i = 0; i < _points.length; i++) {
      final point = _points[i];
      final isHighlight = i == highlightIndex;

      // Outer circle
      canvas.drawCircle(point, isHighlight ? 8 : 5.5, Paint()..color = paper);
      // Inner circle
      canvas.drawCircle(
        point,
        isHighlight ? 7 : 4.5,
        Paint()
          ..color = accent
          ..strokeWidth = isHighlight ? 2.5 : 1.8
          ..style = PaintingStyle.stroke,
      );
      // Fill for highlight
      if (isHighlight) {
        canvas.drawCircle(point, 6.5, Paint()..color = accent.withValues(alpha: 0.15));
      }
    }
  }

  void _drawLabels(Canvas canvas, Size size) {
    // Título del gráfico
    final titlePaint = TextPainter(
      text: TextSpan(
        text: '$yLabel vs $xLabel',
        style: const TextStyle(
          color: ink,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          fontFamily: 'Manrope',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    titlePaint.paint(canvas, Offset((size.width - titlePaint.width) / 2, 0));
  }

  void _drawLegend(Canvas canvas, Size size) {
    if (correlation == null && regression == null) return;

    final legendItems = <String>[];
    if (correlation != null) {
      legendItems.add('r = ${correlation!.r.toStringAsFixed(3)} (${correlation!.significance})');
      legendItems.add('n = ${correlation!.n}  ·  ${correlation!.interpretation}');
      legendItems.add('IC 95%: [${correlation!.confidenceInterval.$1.toStringAsFixed(3)}, ${correlation!.confidenceInterval.$2.toStringAsFixed(3)}]');
      legendItems.add('Rango: ${shortDate(correlation!.dateRange.$1)} – ${shortDate(correlation!.dateRange.$2)}');
      if (correlation!.missingData > 0) {
        legendItems.add('Datos faltantes: ${correlation!.missingData}');
      }
    }
    if (regression != null) {
      legendItems.add('y = ${regression!.slope.toStringAsFixed(4)}x + ${regression!.intercept.toStringAsFixed(3)}');
      legendItems.add('R² = ${regression!.rSquared.toStringAsFixed(3)}  ·  EE = ${regression!.standardError.toStringAsFixed(3)}');
      legendItems.add('Pendiente IC 95%: [${regression!.confidenceIntervalSlope.$1.toStringAsFixed(4)}, ${regression!.confidenceIntervalSlope.$2.toStringAsFixed(4)}]');
      legendItems.add(regression!.slopeInterpretation);
    }

    final lineHeight = 14.0;
    final padding = 8.0;
    final width = 260.0;
    final height = legendItems.length * lineHeight + padding * 2;

    final x = _right - width - 4;
    final y = _top + 4;

    // Fondo
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, height),
        const Radius.circular(8),
      ),
      Paint()..color = paper,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, height),
        const Radius.circular(8),
      ),
      Paint()..color = border..style = PaintingStyle.stroke..strokeWidth = 1,
    );

    // Texto
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i < legendItems.length; i++) {
      textPainter.text = TextSpan(
        text: legendItems[i],
        style: const TextStyle(
          color: ink,
          fontSize: 10,
          fontFamily: 'Manrope',
          height: 1.3,
        ),
      );
      textPainter.layout(maxWidth: width - 16);
      textPainter.paint(canvas, Offset(x + 8, y + padding + i * lineHeight));
    }
  }

  @override
  bool shouldRepaint(_ScatterPlotPainter oldDelegate) =>
      oldDelegate.xValues != xValues ||
      oldDelegate.yValues != yValues ||
      oldDelegate.regression != regression ||
      oldDelegate.correlation != correlation ||
      oldDelegate.highlightIndex != highlightIndex;
}

/// Heatmap de matriz de correlación
class CorrelationHeatmap extends StatelessWidget {
  const CorrelationHeatmap({
    super.key,
    required this.matrixResult,
    this.onCellTap,
    this.showValues = true,
  });

  final CorrelationMatrixResult matrixResult;
  final void Function(int row, int col)? onCellTap;
  final bool showValues;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _semanticsLabel,
      child: SizedBox(
        height: _calculateHeight(),
        width: double.infinity,
        child: CustomPaint(
          painter: _HeatmapPainter(
            matrixResult: matrixResult,
            onCellTap: onCellTap,
            showValues: showValues,
          ),
        ),
      ),
    );
  }

  String get _semanticsLabel {
    final vars = matrixResult.variables;
    final buffer = StringBuffer('Matriz de correlación con ${vars.length} variables. ');
    for (var i = 0; i < vars.length; i++) {
      for (var j = i + 1; j < vars.length; j++) {
        final r = matrixResult.matrix[i][j];
        final p = matrixResult.pValues[i][j];
        final n = matrixResult.sampleSizes[i][j];
        if (n >= 7) {
          buffer.write('${vars[i]} vs ${vars[j]}: r = ${r.toStringAsFixed(2)}, p = ${p.toStringAsFixed(3)}, n = $n. ');
        }
      }
    }
    return buffer.toString();
  }

  double _calculateHeight() {
    final n = matrixResult.variables.length;
    final cellSize = 50.0;
    return math.max(200, n * cellSize + 60);
  }
}

class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.matrixResult,
    this.onCellTap,
    this.showValues = true,
  });

  final CorrelationMatrixResult matrixResult;
  final void Function(int row, int col)? onCellTap;
  final bool showValues;

  @override
  void paint(Canvas canvas, Size size) {
    final vars = matrixResult.variables;
    final n = vars.length;
    if (n == 0) return;

    const cellSize = 48.0;
    const topMargin = 40.0;
    const labelWidth = 150.0;
    const leftMargin = labelWidth;
    final gridHeight = n * cellSize;

    final paint = Paint();
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    // Dibujar etiquetas de filas (eje Y)
    for (var i = 0; i < n; i++) {
      final y = topMargin + i * cellSize + cellSize / 2;
      textPainter.text = TextSpan(
        text: _truncate(vars[i], 22),
        style: const TextStyle(color: ink, fontSize: 10, fontFamily: 'Manrope'),
      );
      textPainter.layout(maxWidth: labelWidth - 8);
      textPainter.paint(canvas, Offset(4, y - textPainter.height / 2));
    }

    // Dibujar etiquetas de columnas (eje X)
    for (var j = 0; j < n; j++) {
      final x = leftMargin + j * cellSize + cellSize / 2;
      textPainter.text = TextSpan(
        text: _truncate(vars[j], 18),
        style: const TextStyle(color: ink, fontSize: 10, fontFamily: 'Manrope'),
      );
      textPainter.layout(maxWidth: cellSize * 1.5);
      canvas.save();
      canvas.translate(x, topMargin - 8);
      canvas.rotate(-math.pi / 4);
      textPainter.paint(canvas, Offset(0, 0));
      canvas.restore();
    }

    // Dibujar celdas
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final x = leftMargin + j * cellSize;
        final y = topMargin + i * cellSize;
        final rect = Rect.fromLTWH(x, y, cellSize, cellSize);

        final r = matrixResult.matrix[i][j];
        final pValue = matrixResult.pValues[i][j];
        final sampleSize = matrixResult.sampleSizes[i][j];
        final hasData = sampleSize >= 2;

        // Color basado en correlación
        Color cellColor;
        if (!hasData) {
          cellColor = border;
        } else if (i == j) {
          cellColor = accent.withValues(alpha: 0.15);
        } else {
          final intensity = r.abs();
          if (r > 0) {
            cellColor = Color.lerp(paper, accent, intensity * 0.8) ??
                accent.withValues(alpha: intensity * 0.8);
          } else {
            cellColor = Color.lerp(paper, forest, intensity * 0.8) ??
                forest.withValues(alpha: intensity * 0.8);
          }
        }

        paint.color = cellColor;
        canvas.drawRect(rect, paint);

        // Borde
        paint.color = border;
        paint.style = PaintingStyle.stroke;
        paint.strokeWidth = 0.5;
        canvas.drawRect(rect, paint);
        paint.style = PaintingStyle.fill;

        // Valor en la celda
        if (showValues && hasData) {
          final text = i == j ? '1.00' : r.toStringAsFixed(2);
          final isDark = _isDarkColor(cellColor);
          textPainter.text = TextSpan(
            text: text,
            style: TextStyle(
              color: isDark ? Colors.white : ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFamily: 'Manrope',
            ),
          );
          textPainter.layout();
          textPainter.paint(
            canvas,
            Offset(x + (cellSize - textPainter.width) / 2, y + (cellSize - textPainter.height) / 2),
          );

          // Indicador de significancia
          if (i != j && sampleSize >= 7) {
            String sig = '';
            if (pValue < 0.001) {
              sig = '***';
            } else if (pValue < 0.01) {
              sig = '**';
            } else if (pValue < 0.05) {
              sig = '*';
            } else if (pValue < 0.1) {
              sig = '·';
            }

            if (sig.isNotEmpty) {
              textPainter.text = TextSpan(
                text: sig,
                style: TextStyle(
                  color: isDark ? Colors.white.withValues(alpha: 0.8) : rust,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Manrope',
                ),
              );
              textPainter.layout();
              textPainter.paint(
                canvas,
                Offset(x + cellSize - textPainter.width - 2, y + 2),
              );
            }
          }

          // Tamaño de muestra pequeño
          if (sampleSize > 0 && sampleSize < 7) {
            textPainter.text = TextSpan(
              text: 'n=$sampleSize',
              style: TextStyle(
                color: isDark ? Colors.white.withValues(alpha: 0.7) : muted,
                fontSize: 7,
                fontFamily: 'Manrope',
              ),
            );
            textPainter.layout();
            textPainter.paint(
              canvas,
              Offset(x + 2, y + cellSize - textPainter.height - 2),
            );
          }
        }
      }
    }

    // Leyenda
    _drawLegend(canvas, size, leftMargin, topMargin + gridHeight + 10);
  }

  void _drawLegend(Canvas canvas, Size size, double left, double top) {
    const legendWidth = 200.0;
    const legendHeight = 16.0;
    final rect = Rect.fromLTWH(left, top, legendWidth, legendHeight);

    // Gradiente negativo a positivo
    final gradient = LinearGradient(
      colors: [
        forest.withValues(alpha: 0.8),
        paper,
        accent.withValues(alpha: 0.8),
      ],
      stops: const [0.0, 0.5, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));

    // Bordes
    canvas.drawRect(rect, Paint()..color = border..style = PaintingStyle.stroke..strokeWidth = 1);

    // Etiquetas
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    textPainter.text = const TextSpan(
      text: '-1.0',
      style: TextStyle(color: muted, fontSize: 9, fontFamily: 'Manrope'),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(left - 4 - textPainter.width, top + 2));

    textPainter.text = const TextSpan(
      text: '0',
      style: TextStyle(color: muted, fontSize: 9, fontFamily: 'Manrope'),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(left + legendWidth / 2 - textPainter.width / 2, top + 2));

    textPainter.text = const TextSpan(
      text: '+1.0',
      style: TextStyle(color: muted, fontSize: 9, fontFamily: 'Manrope'),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(left + legendWidth + 4, top + 2));

    // Significancia
    textPainter.text = const TextSpan(
      text: '*** p<0.001  ** p<0.01  * p<0.05  · p<0.10',
      style: TextStyle(color: muted, fontSize: 8, fontFamily: 'Manrope'),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(left, top + legendHeight + 4));

    // Info de muestra
    textPainter.text = TextSpan(
      text: 'Rango: ${shortDate(matrixResult.dateRange.$1)} – ${shortDate(matrixResult.dateRange.$2)}  ·  Datos faltantes: ${matrixResult.missingData}',
      style: const TextStyle(color: muted, fontSize: 8, fontFamily: 'Manrope'),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(left, top + legendHeight + 18));
  }

  String _truncate(String text, int maxLen) {
    if (text.length <= maxLen) return text;
    return '${text.substring(0, maxLen - 1)}…';
  }

  bool _isDarkColor(Color color) {
    final luminance = color.computeLuminance();
    return luminance < 0.5;
  }

  @override
  bool shouldRepaint(_HeatmapPainter oldDelegate) =>
      oldDelegate.matrixResult != matrixResult;
}

/// Gráfico de correlaciones con lag (time-lagged correlations)
class LaggedCorrelationChart extends StatelessWidget {
  const LaggedCorrelationChart({
    super.key,
    required this.results,
    required this.xLabel,
    required this.yLabel,
    this.maxLag = 7,
  });

  final Map<int, CorrelationResult> results;
  final String xLabel;
  final String yLabel;
  final int maxLag;

  @override
  Widget build(BuildContext context) {
    final lags = results.keys.toList()..sort();
    final correlations = lags.map((l) => results[l]!.r).toList();
    final pValues = lags.map((l) => results[l]!.pValue).toList();
    final sampleSizes = lags.map((l) => results[l]!.n).toList();

    return Semantics(
      label: _semanticsLabel(lags, correlations, pValues),
      child: SizedBox(
        height: 220,
        width: double.infinity,
        child: CustomPaint(
          painter: _LaggedChartPainter(
            lags: lags,
            correlations: correlations,
            pValues: pValues,
            sampleSizes: sampleSizes,
            xLabel: xLabel,
            yLabel: yLabel,
            maxLag: maxLag,
          ),
        ),
      ),
    );
  }

  String _semanticsLabel(List<int> lags, List<double> correlations, List<double> pValues) {
    final buffer = StringBuffer('Correlaciones con lag temporal: $xLabel → $yLabel. ');
    for (var i = 0; i < lags.length; i++) {
      final lag = lags[i];
      final r = correlations[i];
      final p = pValues[i];
      final desc = lag < 0 ? '${-lag} días antes' : lag > 0 ? '$lag días después' : 'mismo día';
      buffer.write('Lag $desc: r = ${r.toStringAsFixed(2)}, p = ${p.toStringAsFixed(3)}. ');
    }
    return buffer.toString();
  }
}

class _LaggedChartPainter extends CustomPainter {
  _LaggedChartPainter({
    required this.lags,
    required this.correlations,
    required this.pValues,
    required this.sampleSizes,
    required this.xLabel,
    required this.yLabel,
    required this.maxLag,
  });

  final List<int> lags;
  final List<double> correlations;
  final List<double> pValues;
  final List<int> sampleSizes;
  final String xLabel;
  final String yLabel;
  final int maxLag;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 50.0;
    const top = 12.0;
    final right = size.width - 12;
    final bottom = size.height - 40;

    final gridPaint = Paint()..color = border..strokeWidth = 1;
    final axisPaint = Paint()..color = ink..strokeWidth = 1.5;
    final barPaint = Paint()..strokeWidth = 18..strokeCap = StrokeCap.round;
    final sigPaint = Paint()..strokeWidth = 18..strokeCap = StrokeCap.round;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    // Líneas de referencia
    for (var i = 0; i <= 4; i++) {
      final y = top + (bottom - top) * i / 4;
      canvas.drawLine(Offset(left, y), Offset(right, y), gridPaint);
      final val = 1.0 - i * 0.5;
      textPainter.text = TextSpan(
        text: val.toStringAsFixed(1),
        style: const TextStyle(color: muted, fontSize: 10, fontFamily: 'Manrope'),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(0, y - 6));
    }

    // Línea cero
    final zeroY = top + (bottom - top) * 0.5;
    canvas.drawLine(Offset(left, zeroY), Offset(right, zeroY),
        Paint()..color = ink.withValues(alpha: 0.5)..strokeWidth = 1..style = PaintingStyle.stroke);

    // Ejes
    canvas.drawLine(Offset(left, top), Offset(left, bottom), axisPaint);
    canvas.drawLine(Offset(left, bottom), Offset(right, bottom), axisPaint);

    // Barras
    for (var i = 0; i < lags.length; i++) {
      final lag = lags[i];
      final r = correlations[i];
      final p = pValues[i];
      final n = sampleSizes[i];

      final x = left + (right - left) * (lag + maxLag) / (2 * maxLag);
      final y = zeroY - (bottom - top) * 0.5 * r;

      final isSignificant = p < 0.05 && n >= 7;
      final isPositive = r > 0;

      barPaint.color = isSignificant
          ? (isPositive ? accent : forest)
          : (isPositive ? accent.withValues(alpha: 0.3) : forest.withValues(alpha: 0.3));

      if (isSignificant) {
        sigPaint.color = isPositive ? accent : forest;
        canvas.drawLine(Offset(x, zeroY), Offset(x, y), sigPaint);
      } else {
        canvas.drawLine(Offset(x, zeroY), Offset(x, y), barPaint);
      }

      // Punto en la parte superior
      final pointPaint = Paint()..color = isSignificant ? (isPositive ? accent : forest) : muted;
      canvas.drawCircle(Offset(x, y), 4, pointPaint);
      canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = paper);
      canvas.drawCircle(Offset(x, y), 2.5, pointPaint);

      // Etiqueta de lag
      textPainter.text = TextSpan(
        text: lag == 0 ? '0' : '${lag > 0 ? '+' : ''}$lag',
        style: const TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w600, fontFamily: 'Manrope'),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, bottom + 4));
    }

    // Etiquetas
    textPainter.text = TextSpan(
      text: 'Correlación $xLabel → $yLabel',
      style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w800, fontFamily: 'Manrope'),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset((size.width - textPainter.width) / 2, 0));

    textPainter.text = TextSpan(
      text: 'Lag (días)  ←  $xLabel anterior  ·  $yLabel posterior  →',
      style: const TextStyle(color: muted, fontSize: 9, fontFamily: 'Manrope'),
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset((size.width - textPainter.width) / 2, bottom + 20));
  }

  @override
  bool shouldRepaint(_LaggedChartPainter oldDelegate) =>
      oldDelegate.lags != lags ||
      oldDelegate.correlations != correlations;
}

/// Panel de detalles de correlación
class CorrelationDetailPanel extends StatelessWidget {
  const CorrelationDetailPanel({
    super.key,
    required this.correlation,
    this.regression,
    this.onClose,
  });

  final CorrelationResult correlation;
  final LinearRegressionResult? regression;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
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
                      'Detalle de correlación',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${correlation.method}  ·  n = ${correlation.n}  ·  ${correlation.significance}',
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (onClose != null)
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  tooltip: 'Cerrar',
                ),
            ],
          ),
          const SizedBox(height: 16),
          _DetailRow('Coeficiente (r)', correlation.r.toStringAsFixed(4)),
          _DetailRow('Interpretación', correlation.interpretation),
          _DetailRow('Significancia', correlation.significance),
          _DetailRow('Valor p', correlation.pValue < 0.001
              ? '< 0.001'
              : correlation.pValue.toStringAsFixed(4)),
          _DetailRow(
            'IC 95% (Fisher)',
            '[${correlation.confidenceInterval.$1.toStringAsFixed(3)}, ${correlation.confidenceInterval.$2.toStringAsFixed(3)}]',
          ),
          _DetailRow('Tamaño de muestra (n)', correlation.n.toString()),
          _DetailRow(
            'Rango de fechas',
            '${shortDate(correlation.dateRange.$1)} – ${shortDate(correlation.dateRange.$2)}',
          ),
          if (correlation.missingData > 0)
            _DetailRow('Datos faltantes (pairwise)', correlation.missingData.toString()),
          if (regression != null) ...[
            const Divider(height: 20, color: border),
            Text(
              'Regresión lineal simple',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(height: 8),
            _DetailRow('Ecuación', 'y = ${regression!.slope.toStringAsFixed(4)}x + ${regression!.intercept.toStringAsFixed(3)}'),
            _DetailRow('R²', regression!.rSquared.toStringAsFixed(4)),
            _DetailRow('Error estándar', regression!.standardError.toStringAsFixed(4)),
            _DetailRow(
              'Pendiente IC 95%',
              '[${regression!.confidenceIntervalSlope.$1.toStringAsFixed(4)}, ${regression!.confidenceIntervalSlope.$2.toStringAsFixed(4)}]',
            ),
            _DetailRow(
              'Intercepto IC 95%',
              '[${regression!.confidenceIntervalIntercept.$1.toStringAsFixed(3)}, ${regression!.confidenceIntervalIntercept.$2.toStringAsFixed(3)}]',
            ),
            _DetailRow('Interpretación', regression!.slopeInterpretation),
          ],
          const SizedBox(height: 8),
          Text(
            'Nota: Correlación no implica causalidad. Cálculos locales sin envío de datos.',
            style: TextStyle(color: muted.withValues(alpha: 0.7), fontSize: 10, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 140,
              child: Text(label, style: const TextStyle(color: muted, fontSize: 11)),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}
