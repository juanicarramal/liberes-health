import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../nutrition/usda_catalog.dart';

String kindName(Kind kind) => switch (kind) {
  Kind.profile => 'Perfil',
  Kind.weight => 'Peso',
  Kind.medication => 'Medicación',
  Kind.history => 'Historia clínica',
  Kind.document => 'Documento',
  Kind.biomarker => 'Biomarcador',
  Kind.routine => 'Rutina',
  Kind.routineExercise => 'Ejercicio de rutina',
  Kind.session => 'Entrenamiento',
  Kind.sessionExercise => 'Serie de entrenamiento',
  Kind.sleep => 'Sueño',
  Kind.symptom => 'Síntoma',
  Kind.composition => 'Composición corporal',
  Kind.medicationUse => 'Toma',
  Kind.nutrition => 'Alimentación',
  Kind.hydration => 'Hidratación',
  Kind.habit => 'Hábito',
  Kind.substance => 'Sustancia',
};

IconData kindIcon(Kind kind) => switch (kind) {
  Kind.profile => Icons.person_outline_rounded,
  Kind.weight => Icons.monitor_weight_outlined,
  Kind.medication => Icons.medication_outlined,
  Kind.history => Icons.history_rounded,
  Kind.document => Icons.description_outlined,
  Kind.biomarker => Icons.science_outlined,
  Kind.routine || Kind.session => Icons.fitness_center_rounded,
  Kind.routineExercise || Kind.sessionExercise => Icons.fitness_center_rounded,
  Kind.sleep => Icons.bedtime_outlined,
  Kind.symptom => Icons.sick_outlined,
  Kind.composition => Icons.monitor_weight_outlined,
  Kind.medicationUse => Icons.medication_outlined,
  Kind.nutrition => Icons.restaurant_outlined,
  Kind.hydration => Icons.water_drop_outlined,
  Kind.habit => Icons.checklist_rounded,
  Kind.substance => Icons.local_cafe_outlined,
};

String recordTitle(Record r) => switch (r.kind) {
  Kind.weight => '${decimal(r.number('value')!)} kg',
  Kind.medication || Kind.biomarker => r.text('name'),
  Kind.profile => r.text('name'),
  Kind.sleep => 'Sueño · ${decimal(r.number('duration') ?? 0)} h',
  Kind.symptom || Kind.composition || Kind.medicationUse => r.text('name'),
  Kind.nutrition || Kind.habit || Kind.substance => r.text('name'),
  Kind.hydration => '${decimal(r.number('value') ?? 0, digits: 0)} mL · ${r.text('name')}',
  Kind.routineExercise => r.text('exercise'),
  Kind.sessionExercise => '${r.text('exercise')} · Serie ${r.number('setNumber')?.round() ?? 1}',
  _ => r.text('title'),
};

String recordDetail(Record r) => switch (r.kind) {
  Kind.weight => r.text('note'),
  Kind.medication => r.text('detail'),
  Kind.history => r.text('type'),
  Kind.biomarker => '${r.text('rawValue')} ${r.text('unit')}',
  Kind.session =>
    '${r.text('exercise')} · ${r.number('sets')?.round() ?? 0} × ${r.number('reps')?.round() ?? 0}',
  Kind.routine => r.text('equipment'),
  Kind.sleep => r.text('quality'),
  Kind.symptom =>
    'Intensidad informada ${r.number('severity')?.round() ?? 0}/10 · ${r.text('bodyArea')}',
  Kind.composition => '${decimal(r.number('value') ?? 0)} ${r.text('unit')}',
  Kind.medicationUse => '${r.text('detail')} ${r.text('route')}'.trim(),
  Kind.nutrition => '${decimal(r.number('amount') ?? 0)} ${r.text('unit')} · ${r.text('meal')}',
  Kind.hydration => r.text('note'),
  Kind.habit => r.text('status'),
  Kind.substance => '${decimal(r.number('amount') ?? 0)} ${r.text('unit')} · ${r.text('context')}',
  Kind.routineExercise =>
    '${r.number('targetSets')?.round() ?? 0} series · ${r.number('repRangeMin')?.round() ?? 0}–${r.number('repRangeMax')?.round() ?? 0} reps · RPE ${decimal(r.number('targetRpe') ?? 0)} · ${decimal(r.number('restTime') ?? 0)}s descanso',
  Kind.sessionExercise =>
    '${r.number('load') != null ? '${decimal(r.number('load')!)} kg' : 'Sin carga'} × ${r.number('reps')?.round() ?? 0} reps · RPE ${r.number('rpe') != null ? decimal(r.number('rpe')!) : '—'} · ${r.number('rest') != null ? '${decimal(r.number('rest')!)}s' : '—'}',
  _ => '',
};

Future<void> showRecord(BuildContext context, Record record, {Ledger? ledger}) {
  final series = record.kind == Kind.session
      ? ledger
            ?.records(Kind.sessionExercise)
            .where((entry) => entry.text('sessionId') == record.id)
            .toList()
      : null;
  final exercises = <String, List<Record>>{};
  for (final entry in series ?? const <Record>[]) {
    exercises.putIfAbsent(entry.text('exercise'), () => []).add(entry);
  }
  final details = <(String, String)>[
    ('Fecha', shortDate(record.date)),
    ('Origen', record.origin.label),
    ('Registro', recordDetail(record)),
    if (record.kind == Kind.medication) ('Observaciones', record.text('note')),
    if (record.kind == Kind.history) ('Notas', record.text('note')),
    if (record.kind == Kind.biomarker) ...[
      ('Laboratorio', record.text('lab')),
      ('Referencia del informe', record.text('reference')),
      if (record.number('page') != null)
        ('Página del documento', record.number('page')!.round().toString()),
      if (record.number('firstLine') case final first?)
        (
          'Líneas de evidencia',
          '${first.round()}–${record.number('lastLine')?.round() ?? first.round()}',
        ),
      ('Evidencia original', record.text('evidence')),
      (
        'Resultado original',
        '${record.text('originalValue')} ${record.text('originalUnit')}'.trim(),
      ),
    ],
    if (record.kind == Kind.session) ...[
      if (record.fields['completed'] case final bool completed)
        ('Estado', completed ? 'Completada' : 'En curso'),
      ('Carga', _quantity(record, 'load', 'kg')),
      ('RPE informado', _quantity(record, 'rpe', '/ 10')),
      ('Descanso', _quantity(record, 'rest', 's')),
      ('Duración', _quantity(record, 'duration', 'min')),
      ('Dolor informado', _quantity(record, 'pain', '/ 10')),
    ],
    if ([
      Kind.sleep,
      Kind.symptom,
      Kind.composition,
      Kind.medicationUse,
      Kind.nutrition,
      Kind.hydration,
      Kind.habit,
      Kind.substance,
    ].contains(record.kind))
      ('Observaciones', record.text('note')),
    if (record.kind == Kind.nutrition) ...[
      ('Energía', _quantity(record, 'energy', 'kcal')),
      ('Proteínas', _quantity(record, 'protein', 'g')),
      ('Carbohidratos', _quantity(record, 'carbohydrates', 'g')),
      ('Grasas', _quantity(record, 'fat', 'g')),
      ('Fuente', record.text('source')),
      ('Preparación', record.text('foodState')),
      ('Nombre en la fuente', record.text('foodSourceName')),
      ('Versión de la fuente', record.text('foodSourceVersion')),
      if (record.fields['foodSourceVerified'] == true)
        ('Verificación', 'Verificado contra FoodData Central'),
      for (final nutrient in UsdaNutrient.values)
        if (record.number(nutrient.recordKey) case final amount?)
          (nutrient.label, '${decimal(amount, digits: 2)} ${nutrient.unit}'),
    ],
    if (record.kind == Kind.symptom)
      ('Zona o contexto', record.text('bodyArea')),
    if (record.kind == Kind.sleep)
      (
        'Duración informada',
        '${decimal(record.number('duration') ?? 0)} horas',
      ),
    if (record.kind == Kind.medicationUse)
      ('Vía informada', record.text('route')),
  ];
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(recordTitle(record)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, value) in details)
                if (value.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            color: muted,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SelectableText(value),
                        for (final exercise in exercises.entries) ...[
                          const SizedBox(height: 12),
                          Text(
                            exercise.key,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          for (final entry
                              in exercise.value..sort(
                                (a, b) => (a.number('setNumber') ?? 0)
                                    .compareTo(b.number('setNumber') ?? 0),
                              ))
                            Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(
                                [
                                  'Serie ${entry.number('setNumber')?.round() ?? 1}',
                                  recordDetail(entry),
                                  if (entry.number('pain') case final pain?)
                                    'Dolor ${decimal(pain)}/10',
                                ].join(' · '),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );
}

String _quantity(Record record, String key, String unit) =>
    record.number(key) == null ? '' : '${decimal(record.number(key)!)} $unit';

Future<void> addWeight(BuildContext context, Ledger ledger) => showEntryForm(
  context,
  title: 'Registrar peso',
  fields: [
    InputSpec(
      'value',
      'Peso (kg)',
      numeric: true,
      validate: (s) => checkDecimal(s, min: 0.01),
    ),
    dateInput(),
    const InputSpec('note', 'Nota opcional', required: false, multiline: true),
  ],
  onSave: (f) => ledger.save(
    ledger.create(Kind.weight, {
      'value': parseDecimal(f['value']!),
      'note': f['note'],
    }, date: parseDay(f['date']!)),
  ),
);

Future<void> addMedication(
  BuildContext context,
  Ledger ledger,
) => showEntryForm(
  context,
  title: 'Registrar medicación',
  description: 'Registrá una medicación indicada o una toma que ya realizaste.',
  fields: [
    const InputSpec('name', 'Nombre de la medicación'),
    const InputSpec('detail', 'Dosis o toma informada', required: false),
    dateInput(),
    const InputSpec('note', 'Observaciones', required: false, multiline: true),
  ],
  onSave: (f) => ledger.save(
    ledger.create(Kind.medication, f, date: parseDay(f['date']!)),
  ),
);

Future<void> addHistory(BuildContext context, Ledger ledger) => showEntryForm(
  context,
  title: 'Agregar a la historia clínica',
  fields: [
    const InputSpec('title', 'Título'),
    const InputSpec(
      'type',
      'Tipo de evento',
      options: ['Consulta', 'Síntoma', 'Antecedente', 'Estudio', 'Otro'],
    ),
    dateInput(),
    const InputSpec('note', 'Notas', required: false, multiline: true),
  ],
  onSave: (f) =>
      ledger.save(ledger.create(Kind.history, f, date: parseDay(f['date']!))),
);

class RecordsPage extends StatelessWidget {
  const RecordsPage(this.ledger, this.kind, {super.key});
  final Ledger ledger;
  final Kind kind;

  @override
  Widget build(BuildContext context) {
    final (title, description, label, action) = switch (kind) {
      Kind.weight => (
        'Peso',
        'Tus mediciones de peso registradas.',
        'Registrar peso',
        addWeight,
      ),
      Kind.medication => (
        'Medicación',
        'Registro personal de medicamentos y tomas.',
        'Registrar medicación',
        addMedication,
      ),
      _ => (
        'Historia clínica',
        'Consultas, síntomas, estudios y antecedentes en orden cronológico.',
        'Agregar evento',
        addHistory,
      ),
    };
    final records = kind == Kind.history
        ? ledger.activity
              .where(
                (r) => [
                  Kind.history,
                  Kind.medication,
                  Kind.medicationUse,
                  Kind.symptom,
                  Kind.biomarker,
                ].contains(r.kind),
              )
              .toList()
        : ledger.records(kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          title,
          description: description,
          action: FilledButton.icon(
            onPressed: () => action(context, ledger),
            icon: const Icon(Icons.add_rounded),
            label: Text(label),
          ),
        ),
        const SizedBox(height: 24),
        if (records.isEmpty)
          EmptyState(
            kindIcon(kind),
            'Todavía no hay registros',
            'Agregá el primer registro para empezar.',
          )
        else
          Panel(
            child: Column(
              children: [
                for (var i = 0; i < records.length; i++) ...[
                  if (i > 0) const Divider(color: border, height: 1),
                  EntryRow(
                    icon: kindIcon(records[i].kind),
                    title: recordTitle(records[i]),
                    detail: [
                      shortDate(records[i].date),
                      recordDetail(records[i]),
                      records[i].origin.label,
                    ].where((s) => s.isNotEmpty).join(' · '),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: muted,
                    ),
                    onTap: () =>
                        showRecord(context, records[i], ledger: ledger),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}