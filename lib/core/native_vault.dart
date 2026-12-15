import 'dart:convert';

import 'package:sqlite3/sqlite3.dart';

import 'document.dart';
import 'ledger.dart';
import 'models.dart';

class EncryptedStore implements Store {
  EncryptedStore(String path, String key) : _database = _open(path, key);

  final Database _database;

  static Database _open(String path, String key) {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
      throw ArgumentError('Clave de almacén inválida.');
    }
    final db = sqlite3.open(path);
    try {
      db.execute('PRAGMA cipher = chacha20');
      db.execute("PRAGMA key = '$key'");
      final cipher = db.select("SELECT sqlite3mc_config('cipher') AS value");
      if (cipher.single['value'] != 'chacha20') {
        throw StateError('Motor de cifrado no disponible.');
      }

      db.select('SELECT count(*) FROM sqlite_master');
      db.execute('PRAGMA foreign_keys = ON');
      db.execute('PRAGMA journal_mode = DELETE');
      db.execute('PRAGMA temp_store = MEMORY');
      final version =
          db.select('PRAGMA user_version').single['user_version'] as int;
      if (version > 1) throw StateError('Versión de almacén incompatible.');
      db.execute('BEGIN IMMEDIATE');
      try {
        db.execute('''
          CREATE TABLE IF NOT EXISTS records (
            id TEXT PRIMARY KEY,
            kind TEXT NOT NULL,
            recorded_at TEXT NOT NULL,
            origin TEXT NOT NULL,
            fields TEXT NOT NULL
          )
        ''');
        db.execute(
          'CREATE INDEX IF NOT EXISTS records_by_kind_date ON records(kind, recorded_at)',
        );
        db.execute('''
          CREATE TABLE IF NOT EXISTS documents (
            id TEXT PRIMARY KEY REFERENCES records(id) ON DELETE CASCADE,
            original BLOB NOT NULL,
            pages TEXT NOT NULL
          )
        ''');
        db.execute('PRAGMA user_version = 1');
        db.execute('COMMIT');
      } catch (_) {
        db.execute('ROLLBACK');
        rethrow;
      }
      return db;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  @override
  List<Record> read() => _database
      .select('SELECT * FROM records ORDER BY recorded_at DESC, rowid DESC')
      .map((row) {
        return Record(
          id: row['id'] as String,
          kind: Kind.values.byName(row['kind'] as String),
          date: DateTime.parse(row['recorded_at'] as String),
          origin: Origin.values.byName(row['origin'] as String),
          fields: (jsonDecode(row['fields'] as String) as Map)
              .cast<String, Object?>(),
        );
      })
      .toList();

  @override
  void save(
    List<Record> records, {
    Map<String, DocumentBlob> documents = const {},
  }) {
    _database.execute('BEGIN IMMEDIATE');
    try {
      for (final r in records) {
        _database.execute(
          '''
          INSERT INTO records(id, kind, recorded_at, origin, fields) VALUES (?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET recorded_at=excluded.recorded_at, origin=excluded.origin, fields=excluded.fields
        ''',
          [
            r.id,
            r.kind.name,
            r.date.toIso8601String(),
            r.origin.name,
            jsonEncode(r.fields),
          ],
        );
      }
      for (final entry in documents.entries) {
        _database.execute(
          'INSERT INTO documents(id, original, pages) VALUES (?, ?, ?)',
          [
            entry.key,
            entry.value.bytes,
            jsonEncode(
              entry.value.pages
                  .map(
                    (page) => {
                      'number': page.number,
                      'text': page.text,
                      'method': page.method,
                    },
                  )
                  .toList(),
            ),
          ],
        );
      }
      _database.execute('COMMIT');
    } catch (_) {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  @override
  DocumentBlob? document(String id) {
    final row = _database.select(
      'SELECT original, pages FROM documents WHERE id = ?',
      [id],
    ).firstOrNull;
    if (row == null) return null;
    final pages = (jsonDecode(row['pages'] as String) as List)
        .map(
          (p) => (
            number: p['number'] as int,
            text: p['text'] as String,
            method: p['method'] as String,
          ),
        )
        .toList();
    return DocumentBlob(row['original'], pages);
  }

  @override
  void close() => _database.close();
}
