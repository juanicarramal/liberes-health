import 'dart:io';

import 'package:flutter/services.dart';

import 'document.dart';
import 'ledger.dart';
import 'native_vault.dart';

const _platform = MethodChannel('ar.liberes.health/vault');

bool get supportsPrivateVault => Platform.isIOS;
bool get isWebDemo => false;

Future<Ledger> openPrivateVault() async {
  final info = await _platform.invokeMapMethod<String, String>('unlock');
  if (info == null) throw StateError('El almacén está bloqueado.');
  return Ledger(EncryptedStore(info['path']!, info['key']!));
}

Future<DocumentImport?> selectDocument() async {
  final file = await _platform.invokeMapMethod<String, dynamic>(
    'selectDocument',
  );
  if (file == null) return null;
  return DocumentImport(
    file['name'] as String,
    file['bytes'] as Uint8List,
    (file['pages'] as List)
        .map(
          (p) => (
            number: p['number'] as int,
            text: p['text'] as String,
            method: p['method'] as String,
          ),
        )
        .toList(),
  );
}

Future<void> viewDocument(Uint8List bytes, {int page = 1}) => _platform
    .invokeMethod<void>('viewDocument', {'bytes': bytes, 'page': page});
