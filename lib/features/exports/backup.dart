import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as hashes;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import '../../core/document.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';

const maxBackupBytes = 64 * 1024 * 1024;
const _header = 'LiberesHealthBackup:1:PBKDF2-SHA256:600000:AES-256-GCM';

/// Formato portable, autenticado y sin la clave del almacén del dispositivo.
class BackupService {
  final _cipher = AesGcm.with256bits();
  final _kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  );

  Future<Uint8List> encrypt(Ledger ledger, String password) => compute(
    _encryptBackup,
    (BackupSnapshot.capture(ledger).toJson(), password),
  );

  Future<BackupSnapshot> decrypt(Uint8List bytes, String password) =>
      compute(_decryptBackup, (bytes, password));

  Future<Uint8List> _encrypt(
    Map<String, Object?> snapshot,
    String password,
  ) async {
    _checkPassword(password);
    final clear = utf8.encode(jsonEncode(snapshot));
    if (clear.length > maxBackupBytes ~/ 2) {
      throw const FormatException('La copia supera el límite de 32 MB.');
    }
    final random = Random.secure();
    final salt = List.generate(16, (_) => random.nextInt(256));
    final key = await _kdf.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    try {
      final box = await _cipher.encrypt(
        clear,
        secretKey: key,
        aad: utf8.encode(_header),
      );
      return Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'format': _header,
            'salt': base64Encode(salt),
            'nonce': base64Encode(box.nonce),
            'ciphertext': base64Encode(box.cipherText),
            'tag': base64Encode(box.mac.bytes),
          }),
        ),
      );
    } finally {
      clear.fillRange(0, clear.length, 0);
      key.destroy();
    }
  }

  Future<BackupSnapshot> _decrypt(Uint8List bytes, String password) async {
    _checkPassword(password);
    if (bytes.isEmpty || bytes.length > maxBackupBytes) {
      throw const FormatException('Tamaño de copia inválido.');
    }
    final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (envelope['format'] != _header) {
      throw const FormatException('Formato de copia incompatible.');
    }
    final salt = base64Decode(envelope['salt'] as String);
    final nonce = base64Decode(envelope['nonce'] as String);
    final tag = base64Decode(envelope['tag'] as String);
    final ciphertext = base64Decode(envelope['ciphertext'] as String);
    if (salt.length != 16 ||
        nonce.length != 12 ||
        tag.length != 16 ||
        ciphertext.length > maxBackupBytes ~/ 2) {
      throw const FormatException('Copia inválida.');
    }
    final key = await _kdf.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    List<int>? clear;
    try {
      clear = await _cipher.decrypt(
        SecretBox(ciphertext, nonce: nonce, mac: Mac(tag)),
        secretKey: key,
        aad: utf8.encode(_header),
      );
      return BackupSnapshot.fromJson(
        jsonDecode(utf8.decode(clear)) as Map<String, dynamic>,
      );
    } finally {
      clear?.fillRange(0, clear.length, 0);
      key.destroy();
    }
  }

  void _checkPassword(String password) {
    if (password.runes.length < 12 || password.length > 1024) {
      throw const FormatException(
        'Usá una contraseña de al menos 12 caracteres.',
      );
    }
  }
}

Future<Uint8List> _encryptBackup((Map<String, Object?>, String) request) =>
    BackupService()._encrypt(request.$1, request.$2);

Future<BackupSnapshot> _decryptBackup((Uint8List, String) request) =>
    BackupService()._decrypt(request.$1, request.$2);

class BackupSnapshot {
  BackupSnapshot._(this.records, this.documents);
  final List<Record> records;
  final Map<String, DocumentBlob> documents;

  factory BackupSnapshot.capture(Ledger ledger) {
    final documents = <String, DocumentBlob>{};
    for (final record in ledger.allRecords.where(
      (r) => r.kind == Kind.document,
    )) {
      final blob = ledger.store.document(record.id);
      if (blob == null) throw StateError('Falta un documento original.');
      documents[record.id] = blob;
    }
    return BackupSnapshot.fromJson(
      BackupSnapshot._(ledger.allRecords, documents).toJson(),
    );
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'records': [
      for (final r in records)
        {
          'id': r.id,
          'kind': r.kind.name,
          'date': r.date.toIso8601String(),
          'origin': r.origin.name,
          'fields': r.fields,
        },
    ],
    'documents': {
      for (final entry in documents.entries)
        entry.key: {
          'bytes': base64Encode(entry.value.bytes),
          'pages': [
            for (final p in entry.value.pages)
              {'number': p.number, 'text': p.text, 'method': p.method},
          ],
        },
    },
  };

  factory BackupSnapshot.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Versión incompatible.');
    }
    final rawRecords = json['records'] as List;
    final rawDocuments = json['documents'] as Map<String, dynamic>;
    if (rawRecords.length > 50000 || rawDocuments.length > 1000) {
      throw const FormatException('Copia demasiado grande.');
    }
    final records = <Record>[];
    final ids = <String>{};
    for (final raw in rawRecords) {
      final row = raw as Map<String, dynamic>;
      final id = row['id'] as String;
      if (!ids.add(id) || id.isEmpty || id.length > 128) {
        throw const FormatException('Identificador inválido o repetido.');
      }
      final r = Record(
        id: id,
        kind: Kind.values.byName(row['kind'] as String),
        date: DateTime.parse(row['date'] as String),
        origin: Origin.values.byName(row['origin'] as String),
        fields: (row['fields'] as Map).cast<String, Object?>(),
      );
      if ((r.kind == Kind.profile) != (r.id == 'local-profile')) {
        throw const FormatException('Perfil inválido.');
      }
      records.add(r);
    }
    final documents = <String, DocumentBlob>{};
    final documentRecords = {
      for (final r in records.where((r) => r.kind == Kind.document)) r.id: r,
    };
    if (documentRecords.length != rawDocuments.length) {
      throw const FormatException('Faltan documentos originales.');
    }
    for (final entry in rawDocuments.entries) {
      final record = documentRecords[entry.key];
      if (record == null) {
        throw const FormatException('Documento sin registro.');
      }
      final bytes = base64Decode(entry.value['bytes'] as String);
      if (DocumentFormat.detect(bytes) == null ||
          (record.text('digest').isNotEmpty &&
              hashes.sha256.convert(bytes).toString() !=
                  record.text('digest'))) {
        throw const FormatException('Original inválido.');
      }
      final pages = <DocumentPage>[];
      for (final page in entry.value['pages'] as List) {
        pages.add((
          number: page['number'] as int,
          text: page['text'] as String,
          method: page['method'] as String,
        ));
      }
      if (pages.isEmpty ||
          pages.length > 40 ||
          record.number('pageCount') != pages.length ||
          pages.asMap().entries.any(
            (e) => e.value.number != e.key + 1 || e.value.text.length > 65536,
          )) {
        throw const FormatException('Páginas inválidas.');
      }
      final candidates = record.fields['candidates'] as List? ?? [];
      for (final candidate in candidates) {
        final c = LabCandidate.fromJson(
          (candidate as Map).cast<String, Object?>(),
        );
        if (c.page < 1 || c.page > pages.length) {
          throw const FormatException('Evidencia inválida.');
        }
      }
      documents[entry.key] = DocumentBlob(bytes, List.unmodifiable(pages));
    }
    final reviewed = <String>{};
    for (final record in records.where(
      (r) => r.kind == Kind.biomarker && r.text('documentId').isNotEmpty,
    )) {
      final doc = documentRecords[record.text('documentId')];
      final index = record.number('candidateIndex');
      final candidates = doc?.fields['candidates'] as List? ?? [];
      if (doc == null ||
          index == null ||
          index != index.roundToDouble() ||
          index < 0 ||
          index >= candidates.length ||
          !reviewed.add('${doc.id}:$index') ||
          record.text('reviewedAt').isEmpty) {
        throw const FormatException('Revisión inválida.');
      }
    }
    return BackupSnapshot._(
      List.unmodifiable(records),
      Map.unmodifiable(documents),
    );
  }

  void restore(Ledger ledger) => ledger.restoreEmpty(records, documents);
}
