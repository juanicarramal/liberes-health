import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../records/records.dart';
import 'insights.dart';

List<Record> trendRecords(
  Ledger ledger,
  Kind kind, {
  int? days,
  String? biomarker,
}) {
  final now = DateTime.now();
  final threshold = days == null
      ? null
      : DateTime(now.year, now.month, now.day - days + 1);
  return ledger
      .records(kind)
      .where(
        (r) =>
            r.number('value') != null &&
            (threshold == null || !r.date.isBefore(threshold)) &&
            (biomarker == null || biomarkerKey(r) == biomarker),
      )
      .toList()
      .reversed
      .toList();
}

String biomarkerKey(Record r) =>
    '${r.text('name').trim().toLowerCase()} · ${r.text('unit').trim()}';

class TrendsPage extends StatefulWidget {
  const TrendsPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  String? _selected;
  String? _selectedComposition;

  @override
  Widget build(BuildContext context) {
    final groups = {
      for (final record in widget.ledger.records(Kind.biomarker))
        biomarkerKey(record): '${record.text('name')} · ${record.text('unit')}',
    };
    final selected = groups.containsKey(_selected)
        ? _selected
        : groups.keys.firstOrNull;
    final weights = trendRecords(widget.ledger, Kind.weight);
    final labs = selected == null
        ? <Record>[]
        : trendRecords(widget.ledger, Kind.biomarker, biomarker: selected);
    final compositionGroups = {
      for (final record in widget.ledger.records(Kind.composition))
        '${record.text('name').trim().toLowerCase()} · ${record.text('unit').trim()}':
            '${record.text('name')} · ${record.text('unit')}',
    };
    final selectedComposition =
        compositionGroups.containsKey(_selectedComposition)
        ? _selectedComposition
        : compositionGroups.keys.firstOrNull;
    final composition = selectedComposition == null
        ? <Record>[]
        : trendRecords(
            widget.ledger,
            Kind.composition,
            biomarker: selectedComposition,
          );
    final sessions = widget.ledger.records(Kind.session);
    final sleep = trendRecords(widget.ledger, Kind.sleep);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading(
          'Tendencias',
          description: 'Evolución de tus registros de peso, laboratorio y entrenamiento.',
        ),
        const SizedBox(height: 23),
        TrendPanel(
          title: 'Evolución del peso',
          subtitle: 'Todas las mediciones registradas',
          records: weights,
          unit: 'kg',
          emptyText: 'Registrá una medición de peso para verla acá.',
        ),
        const SizedBox(height: 16),
        TrendPanel(
          title: 'Biomarcadores',
          subtitle: 'Cada serie conserva la unidad del resultado.',
          records: labs,
          unit: labs.firstOrNull?.text('unit') ?? '',
          emptyText: 'Agregá un resultado revisado o declarado para verlo acá.',
          action: groups.isEmpty
              ? null
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 190),
                  child: DropdownButton<String>(
                    key: const ValueKey('biomarker-series'),
                    isExpanded: true,
                    value: selected,
                    underline: const SizedBox(),
                    items: groups.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(
                              e.value,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _selected = value),
                  ),
                ),
        ),
        const SizedBox(height: 16),
        TrendPanel(
          title: 'Duración del sueño',
          subtitle: 'Horas informadas por noche',
          records: sleep,
          unit: 'h',
          emptyText: 'Registrá tus horas de sueño para ver la evolución.',
        ),
        const SizedBox(height: 16),
        TrendPanel(
          title: 'Composición corporal',
          subtitle:
              'Mediciones declaradas; las unidades se mantienen separadas.',
          records: composition,
          unit: composition.firstOrNull?.text('unit') ?? '',
          emptyText: 'Registrá una medición de composición para verla acá.',
          action: compositionGroups.isEmpty
              ? null
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 190),
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: selectedComposition,
                    underline: const SizedBox(),
                    items: compositionGroups.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(
                              e.value,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedComposition = value),
                  ),
                ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading(
                'Entrenamiento',
                subtitle: 'Historial de sesiones informadas',
              ),
              const SizedBox(height: 12),
              if (sessions.isEmpty)
                const Text(
                  'Todavía no registraste sesiones.',
                  style: TextStyle(color: muted),
                ),
              for (final session in sessions)
                EntryRow(
                  icon: kindIcon(Kind.session),
                  title: recordTitle(session),
                  detail:
                      '${shortDate(session.date)} · ${recordDetail(session)}',
                  onTap: () => showRecord(context, session),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _InsightsPanel(ledger: widget.ledger),
      ],
    );
  }
}

class _InsightsPanel extends StatelessWidget {
  const _InsightsPanel({required this.ledger});
  final Ledger ledger;

  @override
  Widget build(BuildContext context) {
    final trainingWellness = calculateTrainingWellnessInsights(ledger);
    final nutritionTraining = calculateNutritionTrainingInsights(ledger);
    final insights = [...trainingWellness, ...nutritionTraining];

    if (insights.isEmpty) {
      return Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(
              'Insights cruzados',
              subtitle: 'Correlaciones entre dominios',
            ),
            const SizedBox(height: 12),
            const Text(
              'No hay suficientes datos para calcular insights cruzados. '
              'Registrá sueño, entrenamiento y nutrición durante al menos '
              '7 días para ver correlaciones descriptivas.',
              style: TextStyle(color: muted),
            ),
          ],
        ),
      );
    }

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            'Insights cruzados',
            subtitle: 'Correlaciones descriptivas entre dominios',
          ),
          const SizedBox(height: 16),
          for (final insight in insights) ...[
            _InsightCard(insight: insight),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});
  final CrossDomainInsight insight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  insight.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              Chip(
                label: Text(
                  insight.evidenceLevel.label,
                  style: const TextStyle(fontSize: 10),
                ),
                backgroundColor: insight.evidenceLevel == EvidenceLevel.strong
                    ? mint
                    : insight.evidenceLevel == EvidenceLevel.moderate
                    ? lilac
                    : peach,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(insight.description, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 10),
          Text(
            'Método: ${insight.method} · n = ${insight.sampleSize}',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
          if (insight.correlation != null) ...[
            const SizedBox(height: 6),
            Text(
              'r = ${insight.correlation!.r.toStringAsFixed(3)} · '
              '${insight.correlation!.interpretation} · '
              '${insight.correlation!.significance}',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            'Limitaciones:',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
          for (final limitation in insight.limitations)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '• $limitation',
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ),
        ],
      ),
    );
  }
}

class TrendPanel extends StatelessWidget {
  const TrendPanel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.records,
    required this.unit,
    required this.emptyText,
    this.action,
  });

  final String title, subtitle, unit, emptyText;
  final List<Record> records;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final last = records.lastOrNull?.number('value');
    final change = records.length < 2
        ? null
        : last! - records.first.number('value')!;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(title, subtitle: subtitle, action: action),
          const SizedBox(height: 19),
          if (last == null)
            SizedBox(
              height: 186,
              child: Center(
                child: Text(
                  emptyText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: muted, fontSize: 13),
                ),
              ),
            )
          else ...[
            Row(
              children: [
                Flexible(
                  child: Text(
                    '${decimal(last)} $unit',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                      letterSpacing: -.9,
                    ),
                  ),
                ),
                if (change != null) ...[
                  const SizedBox(width: 10),
                  Pill(
                    '${change > 0 ? '+' : ''}${decimal(change)} $unit',
                    color: accent,
                    background: lilac,
                    icon: change == 0
                        ? Icons.remove_rounded
                        : change < 0
                        ? Icons.south_east_rounded
                        : Icons.north_east_rounded,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            MetricChart(records: records, unit: unit),
          ],
        ],
      ),
    );
  }
}

class MetricChart extends StatelessWidget {
  const MetricChart({super.key, required this.records, required this.unit});
  final List<Record> records;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final values = records.map((r) => r.number('value')!).toList();
    return Semantics(
      label:
          'Serie de ${records.length} mediciones. Último valor: ${decimal(values.last)} $unit.',
      child: SizedBox(
        height: 181,
        width: double.infinity,
        child: CustomPaint(
          painter: _ChartPainter(values, records.map((r) => r.date).toList()),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter(this.values, this.dates);
  final List<double> values;
  final List<DateTime> dates;

  void _label(Canvas canvas, String text, Offset offset, {double align = 0}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: muted,
          fontFamily: 'Manrope',
          fontSize: 10,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset.translate(-painter.width * align, 0));
    painter.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 42.0, top = 9.0;
    final right = size.width - 6;
    final bottom = size.height - 25;
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final padding = math.max(
      (maxValue - minValue) * .18,
      math.max(maxValue.abs() * .005, .1),
    );
    final min = minValue - padding;
    final max = maxValue + padding;
    final grid = Paint()
      ..color = border
      ..strokeWidth = 1;
    for (var i = 0; i < 5; i++) {
      final y = top + (bottom - top) * i / 4;
      canvas.drawLine(Offset(left, y), Offset(right, y), grid);
      _label(canvas, decimal(max - (max - min) * i / 4), Offset(0, y - 6));
    }
    final times = dates.map((d) => d.millisecondsSinceEpoch).toList();
    final span = times.last - times.first;
    final points = List.generate(values.length, (i) {
      final fraction = values.length == 1
          ? .5
          : span == 0
          ? i / (values.length - 1)
          : (times[i] - times.first) / span;
      return Offset(
        left + (right - left) * fraction,
        bottom - (bottom - top) * (values[i] - min) / (max - min),
      );
    });
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i], middle = (a.dx + b.dx) / 2;
      line.cubicTo(middle, a.dy, middle, b.dy, b.dx, b.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, bottom)
      ..lineTo(points.first.dx, bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffe7dbfa), Color(0xfffaf7fe)],
        ).createShader(Rect.fromLTRB(left, top, right, bottom)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = accent
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    for (final point in points.length <= 35 ? points : [points.last]) {
      canvas.drawCircle(point, 3.8, Paint()..color = paper);
      canvas.drawCircle(
        point,
        3.5,
        Paint()
          ..color = accent
          ..strokeWidth = 1.8
          ..style = PaintingStyle.stroke,
      );
    }
    if (values.length == 1 || span == 0) {
      _label(
        canvas,
        shortDate(dates.first),
        Offset((left + right) / 2, bottom + 9),
        align: .5,
      );
    } else {
      final ticks = size.width > 420 ? 5 : 3;
      for (var i = 0; i < ticks; i++) {
        final fraction = i / (ticks - 1);
        final date = DateTime.fromMillisecondsSinceEpoch(
          times.first + (span * fraction).round(),
        );
        _label(
          canvas,
          shortDate(date),
          Offset(left + (right - left) * fraction, bottom + 9),
          align: i == 0
              ? 0
              : i == ticks - 1
              ? 1
              : .5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.dates != dates;
}
