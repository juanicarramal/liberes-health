import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../records/records.dart';

class WellnessPage extends StatelessWidget {
  const WellnessPage(this.ledger, {super.key});
  final Ledger ledger;

  Future<void> _form(BuildContext context, String type) async {
    final (title, fields, kind, values) = switch (type) {
      'Sueño' => (
        'Registrar sueño',
        [
          InputSpec(
            'duration',
            'Duración (horas)',
            numeric: true,
            validate: (s) => checkDecimal(s, min: 0.1, max: 24),
          ),
          const InputSpec(
            'quality',
            'Calidad percibida',
            options: ['Muy mala', 'Mala', 'Regular', 'Buena', 'Muy buena'],
          ),
          dateInput(),
          const InputSpec(
            'note',
            'Despertares u observaciones',
            required: false,
            multiline: true,
          ),
        ],
        Kind.sleep,
        (Map<String, String> f) => {
          'duration': parseDecimal(f['duration']!)!,
          'value': parseDecimal(f['duration']!)!,
          'quality': f['quality'],
          'note': f['note'],
        },
      ),
      'Síntoma' => (
        'Registrar síntoma',
        [
          const InputSpec('name', 'Síntoma'),
          const InputSpec(
            'severity',
            'Intensidad informada (0–10)',
            numeric: true,
            validate: _scale,
          ),
          const InputSpec('bodyArea', 'Zona o contexto', required: false),
          dateInput(),
          const InputSpec(
            'note',
            'Observaciones',
            required: false,
            multiline: true,
          ),
        ],
        Kind.symptom,
        (Map<String, String> f) => {
          'name': f['name'],
          'severity': parseDecimal(f['severity']!)!,
          'bodyArea': f['bodyArea'],
          'note': f['note'],
        },
      ),
      'Composición' => (
        'Registrar composición corporal',
        [
          const InputSpec(
            'name',
            'Medición',
            options: ['Grasa corporal', 'Masa muscular', 'Cintura', 'Otra'],
          ),
          InputSpec(
            'value',
            'Valor informado',
            numeric: true,
            validate: (s) => checkDecimal(s, min: 0.01),
          ),
          const InputSpec('unit', 'Unidad', options: ['%', 'kg', 'cm']),
          dateInput(),
          const InputSpec(
            'note',
            'Método o nota',
            required: false,
            multiline: true,
          ),
        ],
        Kind.composition,
        (Map<String, String> f) => {
          'name': f['name'],
          'value': parseDecimal(f['value']!)!,
          'unit': f['unit'],
          'note': f['note'],
        },
      ),
      _ => (
        'Registrar toma realizada',
        [
          const InputSpec('name', 'Medicamento informado'),
          const InputSpec(
            'detail',
            'Cantidad o dosis tal como fue indicada',
            required: false,
          ),
          const InputSpec(
            'route',
            'Vía informada',
            required: false,
            options: ['Oral', 'Tópica', 'Inyectable', 'Otra'],
          ),
          dateInput(),
          const InputSpec(
            'note',
            'Observaciones',
            required: false,
            multiline: true,
          ),
        ],
        Kind.medicationUse,
        (Map<String, String> f) => {
          'name': f['name'],
          'detail': f['detail'],
          'route': f['route'],
          'note': f['note'],
        },
      ),
    };
    await showEntryForm(
      context,
      title: title,
      description: type == 'Toma'
          ? 'Solo registra una toma que ya realizaste. No modifica ni recomienda tratamientos.'
          : 'Registro personal declarado; no es una evaluación médica.',
      fields: fields,
      onSave: (f) => ledger.save(
        ledger.create(kind, values(f), date: parseDay(f['date']!)),
      ),
    );
  }

  static String? _scale(String value) =>
      checkDecimal(value, min: 0, max: 10, integer: true);

  @override
  Widget build(BuildContext context) {
    final entries = ledger.activity
        .where(
          (r) => [
            Kind.sleep,
            Kind.symptom,
            Kind.composition,
            Kind.medicationUse,
          ].contains(r.kind),
        )
        .toList();
    final actions = [
      ('Sueño', Icons.bedtime_outlined, 'Duración y calidad percibida'),
      ('Síntoma', Icons.sick_outlined, 'Intensidad y contexto declarados'),
      (
        'Composición',
        Icons.monitor_weight_outlined,
        'Medición y unidad informadas',
      ),
      ('Toma', Icons.medication_outlined, 'Registrar una toma realizada'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading(
          'Sueño y bienestar',
          description:
              'Registros personales de sueño, síntomas, composición y tomas.',
        ),
        const SizedBox(height: 10),
        const Text(
          'Todo se guarda localmente como dato declarado. No genera diagnósticos ni indicaciones.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (label, icon, description) in actions)
              SizedBox(
                width: 240,
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: accent),
                      const SizedBox(height: 10),
                      Text(
                        label,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        description,
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => _form(context, label),
                        icon: const Icon(Icons.add),
                        label: const Text('Registrar'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        SectionHeading(
          'Actividad reciente',
          subtitle: '${entries.length} registros personales',
        ),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          const Panel(
            child: Text(
              'Todavía no hay registros de bienestar.',
              style: TextStyle(color: muted),
            ),
          )
        else
          Panel(
            child: Column(
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  EntryRow(
                    icon: kindIcon(entries[i].kind),
                    title: recordTitle(entries[i]),
                    detail:
                        '${shortDate(entries[i].date)} · ${recordDetail(entries[i])}',
                    onTap: () => showRecord(context, entries[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
