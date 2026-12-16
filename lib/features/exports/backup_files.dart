import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'backup.dart';

abstract interface class BackupFiles {
  Future<bool> save(Uint8List bytes);
  Future<Uint8List?> pick();
}

class LocalBackupFiles implements BackupFiles {
  @override
  Future<bool> save(Uint8List bytes) async =>
      await FilePicker.saveFile(
        fileName: 'liberes-health.liberes',
        bytes: bytes,
        dialogTitle: 'Guardar copia cifrada',
      ) !=
      null;

  @override
  Future<Uint8List?> pick() async {
    final file = await FilePicker.pickFile(type: FileType.any);
    if (file == null) return null;
    final builder = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
      if (builder.length + chunk.length > maxBackupBytes) {
        throw const FormatException('La copia supera el tamaño permitido.');
      }
      builder.add(chunk);
    }
    return builder.takeBytes();
  }
}
