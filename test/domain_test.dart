import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/lab_parser.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/synthetic.dart';
import 'package:liberes_health/features/laboratory/fhir_r4.dart';

void main() {
  test(
    'decimales y fechas argentinas mantienen el valor exacto de entrada',
    () {
      expect(parseDecimal('72,8'), 72.8);
      expect(parseDecimal('1.234,5'), isNull);
      expect(parseDecimal('Infinity'), isNull);
      expect(parseDay('2025-02-29'), isNull);
      expect(dayKey(parseDay('2024-02-29')!), '2024-02-29');
    },
  );

  test('el parser omite valores incompletos y fechas ambiguas', () {
    final candidates = extractArgentineLab([
      (
        number: 1,
        method: 'texto PDF',
        text: 'Fecha: 01/12/2026\nGlucosa: 91 mg/dL 70 - 99\nFerritina: s/d\nCreatinina: 2\nVitamina D: <1 ng/mL',
      ),
      (
        number: 2,
        method: 'Apple Vision',
        text: 'Fecha: 02/12/2026\nHemoglobina: 13,2 g/dL',
      ),
    ]);
    expect(candidates, hasLength(2));
    expect(candidates.first.date, isNull);
    expect(candidates.first.reference, '70 - 99');
    expect(candidates.last.page, 2);
    expect(candidates.last.rawValue, '13,2');
    expect(candidates.last.method, 'Apple Vision');
  });

  test('la revisión queda vinculada al original y se confirma una vez', () {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    final document = ledger.importDocument(syntheticPdf()).document;
    expect(ledger.records(Kind.biomarker), isEmpty);
    final candidate = ledger.candidates(document).first;
    ledger.saveReviewed(document, 0, candidate.date!, {
      'name': candidate.name,
      'value': 90,
      'rawValue': '90',
      'unit': candidate.unit,
    });
    ledger.saveReviewed(document, 0, candidate.date!, {'value': 89});
    final record = ledger.records(Kind.biomarker).single;
    expect(record.origin, Origin.reviewed);
    expect(record.number('value'), 90);
    expect(record.text('originalValue'), '91');
    expect(record.text('documentId'), document.id);
    expect(record.number('page'), 1);
    expect(record.text('evidence'), contains('91 mg/dL'));
  });

  test(
    'FHIR R4 conserva valor y unidad sin asignar códigos no comprobados',
    () {
      final ledger = Ledger(MemoryStore());
      addTearDown(ledger.dispose);
      final record = ledger.create(Kind.biomarker, {
        'name': 'Glucosa',
        'value': 91,
        'unit': 'unidad local',
      }, date: DateTime(2026, 12, 8));
      final observation = toR4Observation(record)!;
      expect(observation['resourceType'], 'Observation');
      expect(observation['effectiveDateTime'], '2026-12-08');
      expect(observation['code'], {'text': 'Glucosa'});
      expect(observation['valueQuantity'], {
        'value': 91,
        'unit': 'unidad local',
      });
    },
  );

  test('FHIR construye un Bundle consistente con referencias de paciente', () {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    final weight = ledger.create(Kind.weight, {
      'value': 72.8,
    }, date: DateTime(2026, 12, 8));
    final bundle = buildR4Bundle(
      alias: 'Alias sintético',
      records: [weight],
      exportedAt: DateTime.utc(2026, 12, 9),
    );
    expect(bundle['resourceType'], 'Bundle');
    final entries = bundle['entry'] as List;
    expect(entries, hasLength(2));
    final patient = entries.first['resource'] as Map;
    final observation = entries.last['resource'] as Map;
    expect(observation['subject']['reference'], entries.first['fullUrl']);
    expect(observation['id'], weight.id);
    expect(entries.last['fullUrl'], 'urn:uuid:${weight.id}');
    expect(patient['name'].first['text'], 'Alias sintético');
    expect(observation['valueQuantity']['system'], 'http://unitsofmeasure.org');
    expect(observation['status'], 'final');
  });
}
