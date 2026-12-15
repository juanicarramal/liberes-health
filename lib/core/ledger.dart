import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

class PdfImport {
  const PdfImport(this.name, this.bytes, this.pages);
  final String name;
  final Uint8List bytes;
  final List<PdfPage> pages;
}

class DocumentBlob {
  const DocumentBlob(this.bytes, this.pages);
  final Uint8List bytes;
  final List<PdfPage> pages;
}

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

  Record importPdf(PdfImport data) {
    if (!isPdf(data.bytes)) {
      throw const FormatException('PDF inválido o demasiado grande.');
    }
    final record = create(Kind.document, {
      'title': data.name,
      'pageCount': data.pages.length,
      'parserVersion': 1,
      'candidates': extractArgentineLab(data.pages)
          .map((c) => c.toJson())
          .toList(),
    });
    _commit(
      [record],
      documents: {record.id: DocumentBlob(data.bytes, data.pages)},
    );
    return record;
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

const maximumPdfBytes = 12 * 1024 * 1024;

bool isPdf(Uint8List bytes) =>
    bytes.length >= 5 &&
    bytes.length <= maximumPdfBytes &&
    String.fromCharCodes(bytes.take(5)) == '%PDF-';
