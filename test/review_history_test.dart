import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/native_vault.dart';
import 'package:liberes_health/core/synthetic.dart';
import 'package:liberes_health/features/exports/backup.dart';
import 'package:liberes_health/features/trends/trends.dart';

void main() {
  test('corrección y papelera conservan historial tras reabrir el almacén', () {
    final dir = Directory.systemTemp.createTempSync('liberes-revision-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/sample.sqlite';
    var ledger = Ledger(EncryptedStore(path, 'ef' * 32));
    final weight = ledger.create(Kind.weight, {
      'value': 72.5,
      'note': 'Sintético',
    });
    ledger.save(weight);
    ledger.revise(weight, {'value': 73}, reason: 'Corregí la transcripción');
    expect(
      () => ledger.revise(weight, {'value': 74}, reason: 'Versión anterior'),
      throwsStateError,
    );
    final corrected = ledger.records(Kind.weight).single;
    ledger.moveToTrash(corrected, reason: 'Registro sintético duplicado');
    expect(trendRecords(ledger, Kind.weight), isEmpty);
    ledger.dispose();
    ledger = Ledger(EncryptedStore(path, 'ef' * 32));
    addTearDown(ledger.dispose);
    final removed = ledger.trash.single;
    expect(removed.number('value'), 73);
    final history = removed.fields['revisions'] as List;
    expect(history.length, 2);
    expect(history.first['fields']['value'], 72.5);
    ledger.recover(removed, reason: 'Recuperación de prueba');
    expect(trendRecords(ledger, Kind.weight).single.number('value'), 73);
    expect(
      ledger.records(Kind.weight).single.fields['revisions'] as List,
      hasLength(3),
    );
  });

  test('papelera de documentos oculta resultados, conserva evidencia y permite recuperar', () {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    final doc = ledger.importDocument(syntheticPdf()).document;
    ledger.saveReviewed(doc, 0, DateTime(2026, 12, 8), {
      'name': 'Glucosa',
      'value': 91,
    });
    final result = ledger.records(Kind.biomarker).single;
    expect(
      () => ledger.revise(result, {'evidence': 'Alterada'}, reason: 'Intento'),
      throwsStateError,
    );
    ledger.moveToTrash(doc, reason: 'Prueba de papelera');
    expect(ledger.records(Kind.biomarker), isEmpty);
    expect(ledger.store.document(doc.id), isNotNull);
    final snapshot = BackupSnapshot.capture(ledger);
    final target = Ledger(MemoryStore());
    addTearDown(target.dispose);
    snapshot.restore(target);
    expect(target.records(Kind.biomarker), isEmpty);
    expect(
      target.store.document(doc.id)?.bytes,
      orderedEquals(syntheticPdf().bytes),
    );
    target.recover(target.trash.single, reason: 'Recuperación sintética');
    expect(target.records(Kind.biomarker).single.fields, result.fields);
    expect(target.reviewed(doc, 0), isTrue);
    expect(target.reviewed(doc, 1), isFalse);
  });
}
