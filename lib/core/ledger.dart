import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'document.dart';
import 'lab_parser.dart';
import 'models.dart';

abstract interface class Store {
  List<Record> read();
  void save(
    List<Record> records, {
    Map<String, DocumentBlob> documents = const {},
  });
  DocumentBlob? document(String id);
  void close();
}

class MemoryStore implements Store {
  final _records = <String, Record>{};
  final _documents = <String, DocumentBlob>{};

  @override
  List<Record> read() => _records.values.toList();

  @override
  void save(
    List<Record> records, {
    Map<String, DocumentBlob> documents = const {},
  }) {
    _records.addEntries(records.map((record) => MapEntry(record.id, record)));
    _documents.addAll(documents);
  }

  @override
  DocumentBlob? document(String id) => _documents[id];

  @override
  void close() {
    _records.clear();
    _documents.clear();
  }
}

final ledgerProvider = Provider<Ledger>(
  (ref) => throw StateError('Almacén sin inicializar'),
);

class Ledger extends ChangeNotifier {
  Ledger(this.store, {this.demo = false}) : _records = store.read();

  final Store store;
  final bool demo;
  final _random = Random.secure();
  List<Record> _records;

  Record? get profile => records(Kind.profile).firstOrNull;
  Iterable<Record> get activity =>
      _records
          .where((r) => r.kind != Kind.profile && r.kind != Kind.routine)
          .toList()
        ..sort(_newest);

  List<Record> records(Kind kind) =>
      _records.where((r) => r.kind == kind).toList()..sort(_newest);

  static int _newest(Record a, Record b) => b.date.compareTo(a.date);

  Record create(
    Kind kind,
    Map<String, Object?> fields, {
    DateTime? date,
    Origin origin = Origin.declared,
  }) {
    final id = kind == Kind.profile
        ? 'local-profile'
        : List.generate(
            16,
            (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join();
    return Record(
      id: id,
      kind: kind,
      date: date ?? DateTime.now(),
      origin: demo ? Origin.synthetic : origin,
      fields: fields,
    );
  }

  void save(Record record) => _commit([record]);

  ({Record document, bool duplicate}) importDocument(DocumentImport data) {
    final format = DocumentFormat.detect(data.bytes);
    if (format == null) {
      throw const FormatException('Archivo inválido o demasiado grande.');
    }
    final digest = sha256.convert(data.bytes).toString();
    for (final existing in records(Kind.document)) {
      final storedDigest = existing.text('digest');
      if (storedDigest == digest) return (document: existing, duplicate: true);
      if (storedDigest.isEmpty) {
        final original = store.document(existing.id)?.bytes;
        if (original != null && listEquals(original, data.bytes)) {
          return (document: existing, duplicate: true);
        }
      }
    }
    final record = create(Kind.document, {
      'title': data.name,
      'format': format.name,
      'digest': digest,
      'pageCount': data.pages.length,
      'parserVersion': labParserVersion,
      'candidates': extractArgentineLab(data.pages)
          .map((candidate) => candidate.toJson())
          .toList(),
    });
    _commit(
      [record],
      documents: {record.id: DocumentBlob(data.bytes, data.pages)},
    );
    return (document: record, duplicate: false);
  }

  void saveReviewed(
    Record document,
    int index,
    DateTime date,
    Map<String, Object?> fields,
  ) {
    if (reviewed(document, index)) return;
    final candidate = candidates(document)[index];
    final record = create(
      Kind.biomarker,
      {
        ...fields,
        'documentId': document.id,
        'candidateIndex': index,
        'page': candidate.page,
        'evidence': candidate.evidence,
        'firstLine': candidate.firstLine,
        'lastLine': candidate.lastLine,
        'method': candidate.method,
        'originalName': candidate.name,
        'originalValue': candidate.rawValue,
        'originalUnit': candidate.unit,
        'originalReference': candidate.reference,
        'originalDate': candidate.date == null ? null : dayKey(candidate.date!),
        'originalLab': candidate.lab,
        'reviewedAt': DateTime.now().toUtc().toIso8601String(),
      },
      date: date,
      origin: Origin.reviewed,
    );
    _commit([record]);
  }

  List<LabCandidate> candidates(Record document) =>
      (document.fields['candidates'] as List? ?? [])
          .map(
            (item) =>
                LabCandidate.fromJson((item as Map).cast<String, Object?>()),
          )
          .toList();

  bool reviewed(Record document, int index) => records(Kind.biomarker).any(
    (record) =>
        record.text('documentId') == document.id &&
        record.number('candidateIndex') == index,
  );

  void _commit(
    List<Record> records, {
    Map<String, DocumentBlob> documents = const {},
  }) {
    store.save(records, documents: documents);
    _records = store.read();
    notifyListeners();
  }

  @override
  void dispose() {
    _records = [];
    store.close();
    super.dispose();
  }
}
