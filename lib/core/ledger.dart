import 'dart:math';
import 'dart:convert';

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

  List<Record> get allRecords => List.unmodifiable(_records);

  void restoreEmpty(List<Record> records, Map<String, DocumentBlob> documents) {
    if (_records.isNotEmpty) {
      throw StateError('La restauración requiere un almacén vacío.');
    }
    _commit(records, documents: documents);
  }

  Record? get profile => records(Kind.profile).firstOrNull;
  bool _visible(Record record) {
    if (record.flag('deleted')) return false;
    final parent = switch (record.kind) {
      Kind.routineExercise => record.text('routineId'),
      Kind.sessionExercise => record.text('sessionId'),
      _ => record.text('documentId'),
    };
    return parent.isEmpty ||
        !_records.any((r) => r.id == parent && r.flag('deleted'));
  }

  List<Record> get trash =>
      _records.where((r) => r.flag('deleted')).toList()..sort(_newest);

  Iterable<Record> get activity =>
      _records
          .where(
            (r) =>
                _visible(r) &&
                ![
                  Kind.profile,
                  Kind.routine,
                  Kind.routineExercise,
                  Kind.sessionExercise,
                ].contains(r.kind),
          )
          .toList()
        ..sort(_newest);

  List<Record> records(Kind kind) =>
      _records.where((r) => r.kind == kind && _visible(r)).toList()
        ..sort(_newest);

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

  void saveBatch(List<Record> records) {
    if (records.map((r) => r.id).toSet().length != records.length) {
      throw const FormatException('Identificadores repetidos en el alta.');
    }
    _commit(records);
  }

  /// Toda corrección guarda el estado anterior; la evidencia no es editable.
  void revise(
    Record record,
    Map<String, Object?> changes, {
    DateTime? date,
    required String reason,
  }) {
    const protected = {
      'documentId',
      'candidateIndex',
      'page',
      'evidence',
      'firstLine',
      'lastLine',
      'method',
      'originalName',
      'originalValue',
      'originalUnit',
      'originalReference',
      'originalDate',
      'originalLab',
      'reviewedAt',
      'revisions',
      'revision',
      'deleted',
    };
    if (record.kind == Kind.document || changes.keys.any(protected.contains)) {
      throw StateError('No se puede modificar la evidencia original.');
    }
    if (record.kind == Kind.weight &&
        changes.containsKey('value') &&
        (changes['value'] is! num ||
            !(changes['value'] as num).isFinite ||
            (changes['value'] as num) <= 0)) {
      throw const FormatException('Peso inválido.');
    }
    _amend(record, changes, date: date, reason: reason, action: 'corrección');
  }

  void moveToTrash(Record record, {required String reason}) {
    if (record.kind == Kind.profile) {
      throw StateError('El perfil no se envía a la papelera.');
    }
    _amend(record, {'deleted': true}, reason: reason, action: 'papelera');
  }

  void recover(Record record, {required String reason}) {
    if (!record.flag('deleted')) {
      throw StateError('El registro no está en la papelera.');
    }
    if (record.kind == Kind.biomarker &&
        record.text('documentId').isNotEmpty &&
        records(Kind.biomarker).any(
          (r) =>
              r.id != record.id &&
              r.text('documentId') == record.text('documentId') &&
              r.number('candidateIndex') == record.number('candidateIndex'),
        )) {
      throw StateError('Ya hay otra revisión activa de este resultado.');
    }
    _amend(record, {'deleted': false}, reason: reason, action: 'recuperación');
  }

  void _amend(
    Record record,
    Map<String, Object?> changes, {
    DateTime? date,
    required String reason,
    required String action,
  }) {
    if (reason.trim().isEmpty) {
      throw const FormatException('Ingresá el motivo.');
    }
    final current = _records.where((r) => r.id == record.id).firstOrNull;
    if (current == null ||
        current.number('revision') != record.number('revision') ||
        current.date != record.date ||
        jsonEncode(current.fields) != jsonEncode(record.fields)) {
      throw StateError('El registro cambió. Volvé a abrirlo.');
    }
    final revisions = List<Object?>.from(
      current.fields['revisions'] as List? ?? [],
    );
    revisions.add({
      'at': DateTime.now().toUtc().toIso8601String(),
      'action': action,
      'reason': reason.trim(),
      'date': current.date.toIso8601String(),
      'origin': current.origin.name,
      'fields': {
        for (final e in current.fields.entries)
          if (e.key != 'revisions') e.key: e.value,
      },
    });
    _commit([
      Record(
        id: current.id,
        kind: current.kind,
        date: date ?? current.date,
        origin: current.origin,
        fields: {
          ...current.fields,
          ...changes,
          'revision': (current.number('revision') ?? 0).toInt() + 1,
          'revisions': revisions,
        },
      ),
    ]);
  }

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
