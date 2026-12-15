import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/document.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/native_vault.dart';
import 'package:liberes_health/core/synthetic.dart';

void main() {
  test('reabre el archivo cifrado, preserva el PDF y rechaza otra clave', () {
    final directory = Directory.systemTemp.createTempSync('liberes-test-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final path = '${directory.path}/sample.sqlite';
    final key = 'ab' * 32;
    final ledger = Ledger(EncryptedStore(path, key));
    ledger.save(
      ledger.create(Kind.profile, {'name': 'MARCADOR-SINTETICO-ALMACEN'}),
    );
    final data = syntheticPdf();
    final document = ledger.importDocument(data).document;
    ledger.dispose();

    final disk = File(path).readAsBytesSync();
    expect(
      latin1.decode(disk.take(16).toList()),
      isNot(contains('SQLite format 3')),
    );
    expect(latin1.decode(disk), isNot(contains('MARCADOR-SINTETICO-ALMACEN')));
    expect(latin1.decode(disk), isNot(contains('%PDF')));
    expect(() => EncryptedStore(path, 'ba' * 32), throwsA(isA<Exception>()));

    final reopened = Ledger(EncryptedStore(path, key));
    addTearDown(reopened.dispose);
    expect(reopened.profile?.text('name'), 'MARCADOR-SINTETICO-ALMACEN');
    expect(
      reopened.store.document(document.id)?.bytes,
      orderedEquals(data.bytes),
    );
    expect(
      reopened.candidates(reopened.records(Kind.document).single),
      hasLength(2),
    );
  });

  test('el fallo del BLOB revierte el alta en la misma transacción', () {
    final directory = Directory.systemTemp.createTempSync('liberes-test-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final store = EncryptedStore('${directory.path}/sample.sqlite', 'ab' * 32);
    final ledger = Ledger(store);
    addTearDown(ledger.dispose);
    final record = ledger.create(Kind.weight, {'value': 70});
    final data = syntheticPdf();
    expect(
      () => store.save(
        [record],
        documents: {'id-inexistente': DocumentBlob(data.bytes, data.pages)},
      ),
      throwsA(isA<Exception>()),
    );
    expect(store.read(), isEmpty);
  });
}
