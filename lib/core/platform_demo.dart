import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'document.dart';
import 'ledger.dart';

bool get supportsPrivateVault => false;
bool get isWebDemo => true;

Future<Ledger> openPrivateVault() =>
    Future.error(UnsupportedError('Almacén disponible en iOS.'));

Future<DocumentImport?> selectDocument() async {
  final picked = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'heic', 'heif'],
  );
  if (picked == null) return null;
  final content = BytesBuilder(copy: false);
  await for (final chunk in picked.readAsByteStream()) {
    if (content.length + chunk.length > maxDocumentBytes) {
      throw const FormatException('Archivo demasiado grande.');
    }
    content.add(chunk);
  }
  final bytes = content.takeBytes();
  if (DocumentFormat.detect(bytes) == null) {
    throw const FormatException('Archivo inválido o demasiado grande.');
  }
  return DocumentImport(picked.name, bytes, const []);
}

Future<void> viewDocument(Uint8List bytes, {int page = 1}) =>
    Future.error(UnsupportedError('Vista nativa disponible en iOS.'));
