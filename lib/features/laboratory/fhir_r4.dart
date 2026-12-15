import '../../core/models.dart';

/// Mapping for local interoperability. Transfer and packaging belong to export.
Map<String, Object?>? toR4Observation(Record record) {
  if (record.kind != Kind.weight && record.kind != Kind.biomarker) return null;
  final number = record.number('value');
  if (number == null) return null;
  final weight = record.kind == Kind.weight;
  final unit = weight ? 'kg' : record.text('unit');
  final knownUcum = const [
    'kg',
    'mg/dL',
    'g/dL',
    'mmol/L',
    'ng/mL',
    '%',
  ].contains(unit);
  return {
    'resourceType': 'Observation',
    'id': record.id,
    'status': 'unknown',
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
      'value': number,
      'unit': unit,
      if (knownUcum) ...{'system': 'http://unitsofmeasure.org', 'code': unit},
    },
    'note': [
      {'text': 'Procedencia del registro: ${record.origin.label}.'},
      if (record.text('reference').isNotEmpty)
        {'text': 'Referencia informada: ${record.text('reference')}'},
    ],
  };
}
