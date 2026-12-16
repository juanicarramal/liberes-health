import '../../core/models.dart';

Map<String, Object?>? toR4Observation(Record record) {
  if (record.kind != Kind.weight && record.kind != Kind.biomarker) return null;
  final value = record.number('value');
  if (value == null) return null;
  final weight = record.kind == Kind.weight;
  final unit = weight ? 'kg' : record.text('unit');
  const ucumUnits = {'kg', 'mg/dL', 'g/dL', 'mmol/L', 'ng/mL', '%'};
  final resource = <String, Object?>{
    'resourceType': 'Observation',
    'id': record.id,
    'status': 'final',
    'subject': {'reference': 'urn:uuid:00000000-0000-4000-8000-000000000001'},
    'category': [
      {
        'coding': [
          {
            'system':
                'http://terminology.hl7.org/CodeSystem/observation-category',
            'code': weight ? 'vital-signs' : 'laboratory',
          },
        ],
      },
    ],
    'code': {
      'text': weight ? 'Peso corporal' : record.text('name'),
      if (weight)
        'coding': [
          {'system': 'http://loinc.org', 'code': '29463-7'},
        ],
    },
    'effectiveDateTime': dayKey(record.date),
    'valueQuantity': {
      'value': value,
      'unit': unit,
      if (ucumUnits.contains(unit)) 'system': 'http://unitsofmeasure.org',
      if (ucumUnits.contains(unit)) 'code': unit,
    },
    'note': [
      {'text': 'Procedencia del registro: ${record.origin.label}.'},
      if (record.text('reference').isNotEmpty)
        {'text': 'Referencia informada: ${record.text('reference')}'},
      if (record.text('evidence').isNotEmpty)
        {'text': 'Evidencia: ${record.text('evidence')}'},
    ],
  };
  return resource;
}

Map<String, Object?> buildR4Bundle({
  required String alias,
  required List<Record> records,
  DateTime? exportedAt,
}) {
  final entries = <Map<String, Object?>>[
    {
      'fullUrl': 'urn:uuid:00000000-0000-4000-8000-000000000001',
      'resource': {
        'resourceType': 'Patient',
        'id': 'local',
        if (alias.trim().isNotEmpty)
          'name': [
            {'text': alias.trim()},
          ],
      },
    },
    for (final record in records)
      if (toR4Observation(record) case final observation?)
        {
          'fullUrl': 'urn:uuid:${record.id}',
          'resource': observation,
        },
  ];
  return {
    'resourceType': 'Bundle',
    'type': 'collection',
    'timestamp': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'meta': {
      'tag': [
        {'code': 'personal-record', 'display': 'Registro personal'},
      ],
    },
    'entry': entries,
  };
}
