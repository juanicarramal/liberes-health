import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/document.dart';
import 'package:liberes_health/core/lab_parser.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/native_vault.dart';
import 'package:liberes_health/core/synthetic.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'los encabezados argentinos y las columnas de OCR conservan evidencia',
    () {
      final rows = extractArgentineLab(const [
        (number: 1, text: syntheticLabImageText, method: 'fixture'),
      ]);
      expect(rows.map((row) => row.name), [
        'Glucosa en ayunas',
        'Hemoglobina glicosilada',
        'Leucocitos',
        'Colesterol HDL',
        'TSH',
      ]);
      final leucocytes = rows[2];
      expect(leucocytes.rawValue, '8.450');
      expect(labValueForReview(leucocytes.rawValue), isEmpty);
      expect(leucocytes.unit, '/mm³');
      expect(leucocytes.reference, '4.000 - 10.000');
      expect(
        leucocytes.evidence,
        'Glóbulos blancos\t8.450\t/mm³\t4.000 - 10.000',
      );
      expect(
        (leucocytes.page, leucocytes.firstLine, leucocytes.lastLine),
        (1, 8, 8),
      );
      expect(dayKey(leucocytes.date!), '2026-12-08');
      expect(leucocytes.lab, 'Laboratorio Sintético');
    },
  );

  test(
    'recompone un resultado partido, respeta la página y omite comparadores',
    () {
      final rows = extractArgentineLab(const [
        (
          number: 1,
          method: 'ejemplo OCR',
          text: 'Creatinina: 1,05\nVitamina D: <10 ng/mL',
        ),
        (
          number: 2,
          method: 'ejemplo OCR',
          text:
              'g/L\nSodio sérico\nResultado: 138\nmmol/L\nReferencia: 135 - 145\nFerritina: s/d\n'
              'Plaquetas: 1.234,50 celulas/mm3\nFecha: 7-4-2026',
        ),
      ]);
      expect(rows.map((row) => row.name), ['Sodio', 'Plaquetas']);
      expect(rows.first.page, 2);
      expect((rows.first.firstLine, rows.first.lastLine), (2, 5));
      expect(rows.first.reference, '135 - 145');
      expect(
        rows.first.evidence,
        'Sodio sérico\nResultado: 138\nmmol/L\nReferencia: 135 - 145',
      );
      expect(labValueForReview(rows.last.rawValue), '1234,50');
      expect(dayKey(rows.last.date!), '2026-04-07');
    },
  );

  test('una firma desconocida no se importa aunque tenga extensión válida', () {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    expect(
      () => ledger.importDocument(
        DocumentImport(
          'sintético.png',
          Uint8List.fromList([1, 2, 3]),
          const [],
        ),
      ),
      throwsFormatException,
    );
    expect(ledger.records(Kind.document), isEmpty);
  });

  test(
    'reabre imagen, candidatos, evidencia y resultado corregido desde SQLite',
    () async {
      final data = await syntheticLabImage();
      final directory = Directory.systemTemp.createTempSync(
        'liberes-image-test-',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final path = '${directory.path}/sintetico.sqlite';
      final key = 'cd' * 32;
      final importedLedger = Ledger(EncryptedStore(path, key));
      final imported = importedLedger.importDocument(data);
      expect(imported.duplicate, isFalse);
      expect(importedLedger.records(Kind.biomarker), isEmpty);
      importedLedger.dispose();

      final review = Ledger(EncryptedStore(path, key));
      final selected = review.importDocument(
        DocumentImport('mismo archivo.png', data.bytes, const []),
      );
      expect(selected.duplicate, isTrue);
      expect(selected.document.id, imported.document.id);
      expect(review.records(Kind.document), hasLength(1));
      expect(review.candidates(selected.document), hasLength(5));
      review.saveReviewed(selected.document, 2, DateTime(2026, 12, 8), {
        'name': 'Leucocitos',
        'value': 8450,
        'rawValue': '8450',
        'unit': '/mm³',
      });
      review.dispose();

      final reopened = Ledger(EncryptedStore(path, key));
      addTearDown(reopened.dispose);
      final source = reopened.store.document(selected.document.id)!;
      final result = reopened.records(Kind.biomarker).single;
      expect(source.bytes, orderedEquals(data.bytes));
      expect(source.pages.single.text, syntheticLabImageText);
      expect(result.origin, Origin.reviewed);
      expect(result.text('originalValue'), '8.450');
      expect(result.text('rawValue'), '8450');
      expect(result.text('documentId'), selected.document.id);
      expect(result.number('page'), 1);
      expect(result.number('firstLine'), 8);
      expect(result.text('evidence'), contains('Glóbulos blancos\t8.450'));
    },
  );

  test('mantiene los documentos y candidatos previos sin migrar el BLOB', () {
    final data = syntheticPdf();
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    final old = ledger.create(Kind.document, {
      'title': data.name,
      'pageCount': 1,
      'parserVersion': 1,
      'candidates': [
        {
          'name': 'Glucosa',
          'rawValue': '91',
          'unit': 'mg/dL',
          'reference': '70 - 99',
          'page': 1,
          'evidence': 'Glucosa: 91 mg/dL 70 - 99',
          'method': 'fixture',
          'date': '2026-12-08',
          'lab': 'Sintético',
        },
      ],
    });
    ledger.store.save(
      [old],
      documents: {old.id: DocumentBlob(data.bytes, data.pages)},
    );
    final reopened = Ledger(ledger.store);
    final duplicate = reopened.importDocument(data);
    expect(duplicate.document.id, old.id);
    expect(duplicate.duplicate, isTrue);
    expect(reopened.candidates(old).single.firstLine, isNull);
    expect(reopened.candidates(old).single.rawValue, '91');
  });
}
