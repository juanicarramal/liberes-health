import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'ledger.dart';

bool get supportsPrivateVault => false;
bool get isWebDemo => true;

Future<Ledger> openPrivateVault() =>
    Future.error(UnsupportedError('Almacén disponible en iOS.'));

Future<PdfImport?> selectPdf() async {
  final picked = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
  );
  if (picked == null) return null;
  final content = BytesBuilder(copy: false);
  await for (final chunk in picked.readAsByteStream()) {
    if (content.length + chunk.length > maximumPdfBytes) {
      throw const FormatException('PDF demasiado grande.');
    }
    content.add(chunk);
  }
  final bytes = content.takeBytes();
  if (!isPdf(bytes)) {
    throw const FormatException('PDF inválido o demasiado grande.');
  }
  return PdfImport(picked.name, bytes, const []);
}

Future<void> viewPdf(Uint8List bytes) =>
    Future.error(UnsupportedError('Vista nativa disponible en iOS.'));
