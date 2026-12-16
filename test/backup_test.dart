import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/native_vault.dart';
import 'package:liberes_health/core/synthetic.dart';
import 'package:liberes_health/features/exports/backup.dart';

void main() {
  test(
    'copia portable conserva evidencia y revisiones al reabrir otro almacén',
    () async {
      final source = Ledger(MemoryStore());
      addTearDown(source.dispose);
      source.save(
        source.create(Kind.profile, {'name': 'Perfil sintético de respaldo'}),
      );
      final original = syntheticPdf();
      final doc = source.importDocument(original).document;
      source.saveReviewed(doc, 0, DateTime(2026, 12, 8), {
        'name': 'Glucosa',
        'value': 91,
        'unit': 'mg/dL',
      });
      final service = BackupService();
      const password = 'contraseña sintética de prueba';
      final bytes = await service.encrypt(source, password);
      expect(
        utf8.decode(bytes),
        isNot(contains('Perfil sintético de respaldo')),
      );
      expect(utf8.decode(bytes), isNot(contains('%PDF')));
      final restored = await service.decrypt(bytes, password);
      final directory = Directory.systemTemp.createTempSync('liberes-backup-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final path = '${directory.path}/restored.sqlite';
      final target = Ledger(EncryptedStore(path, 'de' * 32));
      restored.restore(target);
      target.dispose();
      final reopened = Ledger(EncryptedStore(path, 'de' * 32));
      addTearDown(reopened.dispose);
      expect(reopened.profile?.text('name'), 'Perfil sintético de respaldo');
      expect(
        reopened.store.document(doc.id)?.bytes,
        orderedEquals(original.bytes),
      );
      expect(reopened.store.document(doc.id)?.pages, original.pages);
      expect(reopened.reviewed(doc, 0), isTrue);
      expect(reopened.reviewed(doc, 1), isFalse);
      expect(
        reopened.records(Kind.biomarker).single.fields,
        source.records(Kind.biomarker).single.fields,
      );
      expect(() => restored.restore(reopened), throwsStateError);
      expect(reopened.allRecords.length, source.allRecords.length);

      await expectLater(
        service.decrypt(bytes, 'contraseña equivocada'),
        throwsA(anything),
      );
      final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final ciphertext = base64Decode(envelope['ciphertext'] as String);
      ciphertext[0] ^= 1;
      envelope['ciphertext'] = base64Encode(ciphertext);
      await expectLater(
        service.decrypt(
          Uint8List.fromList(utf8.encode(jsonEncode(envelope))),
          password,
        ),
        throwsA(anything),
      );
      expect(reopened.allRecords.length, source.allRecords.length);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'rechaza originales ausentes, IDs duplicados, versiones y vínculos rotos',
    () {
      final ledger = Ledger(MemoryStore());
      addTearDown(ledger.dispose);
      final doc = ledger.importDocument(syntheticPdf()).document;
      final snapshot = BackupSnapshot.capture(ledger);
      final missing = snapshot.toJson();
      missing['documents'] = <String, Object?>{};
      expect(() => BackupSnapshot.fromJson(missing), throwsFormatException);
      final duplicate = snapshot.toJson();
      (duplicate['records'] as List).add((duplicate['records'] as List).first);
      expect(() => BackupSnapshot.fromJson(duplicate), throwsFormatException);
      final version = snapshot.toJson();
      version['version'] = 2;
      expect(() => BackupSnapshot.fromJson(version), throwsFormatException);
      ledger.saveReviewed(doc, 0, DateTime(2026, 12, 8), {
        'name': 'Glucosa',
        'value': 91,
      });
      final broken = BackupSnapshot.capture(ledger).toJson();
      final result = (broken['records'] as List)
          .cast<Map<String, Object?>>()
          .firstWhere((r) => r['kind'] == 'biomarker');
      result['fields'] = {...result['fields'] as Map, 'documentId': 'ausente'};
      expect(() => BackupSnapshot.fromJson(broken), throwsFormatException);
    },
  );
}
