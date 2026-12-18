import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../records/records.dart';
import '../trends/trends.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.ledger,
    required this.history,
    required this.training,
    required this.labs,
    required this.trends,
    required this.medications,
    required this.documents,
  });
  final Ledger ledger;
  final VoidCallback history, training, labs, trends, medications, documents;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final now = DateTime.now();
    final name =
        ledger.profile?.text('name').trim().split(RegExp(r'\s+')).firstOrNull ??
        '';
    final weight = ledger.records(Kind.weight).firstOrNull;
    final month = trendRecords(ledger, Kind.weight, days: 30);
    final delta = month.length < 2
        ? null
        : month.last.number('value')! - month.first.number('value')!;
    final week = DateTime(now.year, now.month, now.day - 6);
    final sessions = ledger
        .records(Kind.session)
        .where((r) => !r.date.isBefore(week))
        .length;
    final biomarkers = ledger.records(Kind.biomarker).length;
    final activity = ledger.activity
        .where((r) => r.kind != Kind.weight)
        .take(4)
        .toList();
    final date = fullDate(now);
    final metrics = [
      _Metric(
        Icons.monitor_weight_outlined,
        'Peso actual',
        weight == null ? '—' : '${decimal(weight.number('value')!)} kg',
        delta == null
            ? 'Última medición'
            : '${delta > 0 ? '+' : ''}${decimal(delta)} kg en 30 días',
        widget.trends,
      ),
      _Metric(
        Icons.fitness_center_rounded,
        'Entrenamientos',
        '$sessions',
        'En los últimos 7 días',
        widget.training,
        color: forest,
        background: mint,
      ),
      _Metric(
        Icons.science_outlined,
        'Biomarcadores',
        '$biomarkers',
        'Resultados registrados',
        widget.labs,
        color: rust,
        background: peach,
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > 805;
        final chart = TrendPanel(
          title: 'Evolución del peso',
          subtitle: 'Mediciones registradas',
          records: trendRecords(ledger, Kind.weight, days: _days),
          unit: 'kg',
          emptyText: 'Registrá una medición para ver su evolución.',
          action: _Period(
            days: _days,
            onChanged: (n) => setState(() => _days = n),
          ),
        );
        final quick = _QuickActions(
          weight: () => addWeight(context, ledger),
          medication: () => addMedication(context, ledger),
          document: widget.documents,
        );
        final recent = Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading(
                'Actividad reciente',
                subtitle: 'Últimos registros de tu salud',
                action: TextButton(
                  onPressed: widget.history,
                  child: const Text(
                    'Ver historial',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (activity.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'La actividad aparecerá cuando guardes tus registros.',
                    style: TextStyle(color: muted),
                  ),
                ),
              for (var i = 0; i < activity.length; i++) ...[
                if (i > 0) const Divider(color: border, height: 1),
                EntryRow(
                  icon: kindIcon(activity[i].kind),
                  title: recordTitle(activity[i]),
                  detail:
                      '${kindName(activity[i].kind)} · ${shortDate(activity[i].date)}',
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: muted,
                    size: 18,
                  ),
                  onTap: activity[i].kind == Kind.document
                      ? widget.documents
                      : () => showRecord(context, activity[i], ledger: ledger),
                ),
              ],
            ],
          ),
        );
        final routines = ledger.records(Kind.routine);
        final training = Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Mi entrenamiento'),
              const SizedBox(height: 13),
              EntryRow(
                icon: Icons.fitness_center_rounded,
                title: routines.isEmpty
                    ? 'Rutinas'
                    : routines.first.text('title'),
                detail: routines.isEmpty
                    ? 'Creá tu primera rutina'
                    : routines.first.text('equipment'),
                color: forest,
                background: mint,
                trailing: const Icon(Icons.chevron_right_rounded, color: muted),
                onTap: widget.training,
              ),
            ],
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  color: accent,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${date[0].toUpperCase()}${date.substring(1)}',
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PageHeading(
              name.isEmpty ? 'Resumen de salud' : 'Hola, $name',
              description: 'Tu resumen personal de salud.',
              action: PopupMenuButton<int>(
                tooltip: 'Nuevo registro',
                onSelected: (value) => switch (value) {
                  0 => addWeight(context, ledger),
                  1 => addMedication(context, ledger),
                  2 => addHistory(context, ledger),
                  _ => widget.documents(),
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 0, child: Text('Registrar peso')),
                  PopupMenuItem(value: 1, child: Text('Registrar medicación')),
                  PopupMenuItem(
                    value: 2,
                    child: Text('Agregar evento clínico'),
                  ),
                  PopupMenuItem(value: 3, child: Text('Importar estudio')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 20, color: paper),
                      SizedBox(width: 7),
                      Text(
                        'Nuevo registro',
                        style: TextStyle(
                          color: paper,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 23),
            _Overview(onHistory: widget.history, demo: ledger.demo),
            const SizedBox(height: 18),
            if (c.maxWidth >= 670)
              Row(
                children: [
                  for (var i = 0; i < metrics.length; i++) ...[
                    if (i > 0) const SizedBox(width: 14),
                    Expanded(child: metrics[i]),
                  ],
                ],
              )
            else ...[
              for (final item in metrics)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: item),
            ],
            const SizedBox(height: 18),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 19,
                    child: Column(
                      children: [chart, const SizedBox(height: 16), recent],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 10,
                    child: Column(
                      children: [quick, const SizedBox(height: 16), training],
                    ),
                  ),
                ],
              )
            else ...[
              chart,
              const SizedBox(height: 16),
              quick,
              const SizedBox(height: 16),
              recent,
              const SizedBox(height: 16),
              training,
            ],
          ],
        );
      },
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.onHistory, required this.demo});
  final VoidCallback onHistory;
  final bool demo;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xff30214b), Color(0xff4c3573), Color(0xff634893)],
        ),
      ),
      child: CustomPaint(
        painter: const _PulseArtwork(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 21, 24, 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Pill(
                  demo ? 'Datos sintéticos' : 'Almacén privado',
                  color: const Color(0xfff0e7fb),
                  background: const Color(0xff604a80),
                  icon: demo
                      ? Icons.science_outlined
                      : Icons.lock_outline_rounded,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Tu historia de salud',
                  style: TextStyle(
                    color: paper,
                    fontSize: 26,
                    letterSpacing: -.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Consultas, medicación y estudios en una línea de tiempo.',
                  style: TextStyle(color: Color(0xffe3d9f5), fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xfff5efff),
                    foregroundColor: const Color(0xff4a316b),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  onPressed: onHistory,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                  label: const Text('Abrir historia clínica'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PulseArtwork extends CustomPainter {
  const _PulseArtwork();
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .82, size.height * .48);
    final radius = size.height * .38;
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(
        center,
        radius + i * 19,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xffc7aef7).withValues(alpha: .36 - i * .047),
      );
    }
    canvas.drawCircle(
      center,
      radius * .78,
      Paint()..color = const Color(0xffbca1f4).withValues(alpha: .12),
    );
    final pulse = Path()
      ..moveTo(center.dx - radius * .68, center.dy)
      ..lineTo(center.dx - radius * .39, center.dy)
      ..lineTo(center.dx - radius * .2, center.dy - radius * .29)
      ..lineTo(center.dx, center.dy + radius * .36)
      ..lineTo(center.dx + radius * .19, center.dy - radius * .41)
      ..lineTo(center.dx + radius * .35, center.dy)
      ..lineTo(center.dx + radius * .68, center.dy);
    canvas.drawPath(
      pulse,
      Paint()
        ..color = const Color(0xffd9c3ff)
            .withValues(alpha: size.width > 600 ? .95 : .30)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    for (final (x, y, r) in [
      (-1.65, -.59, 3.2),
      (1.10, .48, 3.1),
      (.84, -.87, 2.8),
      (-.60, 1.12, 2.4),
    ]) {
      canvas.drawCircle(
        center.translate(radius * x, radius * y),
        r,
        Paint()..color = const Color(0xffd9c3ff).withValues(alpha: .57),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Period extends StatelessWidget {
  const _Period({required this.days, required this.onChanged});
  final int days;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: canvas,
      border: Border.all(color: border),
      borderRadius: BorderRadius.circular(8),
    ),
    child: DropdownButton<int>(
      value: days,
      isDense: true,
      underline: const SizedBox(),
      style: const TextStyle(
        color: ink,
        fontFamily: 'Manrope',
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
      items: const [
        DropdownMenuItem(value: 7, child: Text('7 días')),
        DropdownMenuItem(value: 30, child: Text('30 días')),
        DropdownMenuItem(value: 90, child: Text('90 días')),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(
    this.icon,
    this.label,
    this.value,
    this.detail,
    this.onTap, {
    this.color = accent,
    this.background = lilac,
  });
  final IconData icon;
  final String label, value, detail;
  final VoidCallback onTap;
  final Color color, background;

  @override
  Widget build(BuildContext context) => Material(
    color: paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(15),
      side: const BorderSide(color: border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconTile(icon, color: color, background: background, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: muted,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                      letterSpacing: -.55,
                    ),
                  ),
                  Text(
                    detail,
                    style: TextStyle(
                      color: color,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: muted, size: 16),
          ],
        ),
      ),
    ),
  );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.weight,
    required this.medication,
    required this.document,
  });
  final VoidCallback weight, medication, document;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
          'Acciones rápidas',
          subtitle: 'Agregá un registro a tu historial',
        ),
        const SizedBox(height: 12),
        EntryRow(
          icon: Icons.monitor_weight_outlined,
          title: 'Registrar peso',
          detail: 'Nueva medición',
          onTap: weight,
          trailing: const Icon(Icons.add_rounded, color: accent, size: 18),
        ),
        const Divider(color: border, height: 1),
        EntryRow(
          icon: Icons.medication_outlined,
          title: 'Registrar medicación',
          detail: 'Medicamento o toma',
          onTap: medication,
          color: forest,
          background: mint,
          trailing: const Icon(Icons.add_rounded, color: forest, size: 18),
        ),
        const Divider(color: border, height: 1),
        EntryRow(
          icon: Icons.upload_file_outlined,
          title: 'Importar estudio',
          detail: 'Estudio o análisis de laboratorio',
          onTap: document,
          color: rust,
          background: peach,
          trailing: const Icon(
            Icons.arrow_forward_rounded,
            color: rust,
            size: 16,
          ),
        ),
      ],
    ),
  );
}
