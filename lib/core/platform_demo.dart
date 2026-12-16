import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'document.dart';
import 'healthkit.dart';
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

// HealthKit demo implementations
Future<bool> healthKitIsAvailable() async => false;

Future<Map<HealthKitDataType, HealthKitAuthorizationStatus>> healthKitRequestAuthorization(
  Set<HealthKitDataType> dataTypes,
) async {
  return {for (final type in dataTypes) type: HealthKitAuthorizationStatus.denied};
}

Future<Map<HealthKitDataType, HealthKitAuthorizationStatus>> healthKitGetAuthorizationStatus(
  Set<HealthKitDataType> dataTypes,
) async {
  return {for (final type in dataTypes) type: HealthKitAuthorizationStatus.denied};
}

Future<HealthKitQueryResult> healthKitQuerySamples(
  HealthKitDataType dataType, {
  required DateTime startDate,
  required DateTime endDate,
  int? limit,
  DateTime? anchorDate,
}) async {
  return HealthKitQueryResult(
    samples: [],
    error: 'HealthKit no disponible en esta plataforma.',
  );
}

Future<HealthKitQueryResult> healthKitQueryWorkouts({
  required DateTime startDate,
  required DateTime endDate,
  int? limit,
}) async {
  return HealthKitQueryResult(
    samples: [],
    error: 'HealthKit no disponible en esta plataforma.',
  );
}

Future<void> healthKitEnableBackgroundDelivery(Set<HealthKitDataType> dataTypes) async {}

Future<void> healthKitDisableBackgroundDelivery(Set<HealthKitDataType> dataTypes) async {}

Future<String?> healthKitGetDeviceUuid() async => null;

// Notification demo implementations
Future<String> requestNotificationPermission() async => 'denied';

Future<String> getNotificationPermissionStatus() async => 'denied';

Future<void> scheduleNotification(Map<String, Object?> request) async {}

Future<void> cancelNotification(String id) async {}

Future<void> cancelAllNotifications() async {}

Future<List<dynamic>?> getPendingNotifications() async => [];

Future<List<dynamic>?> getDeliveredNotifications() async => [];

Future<void> removeDeliveredNotifications(List<String> ids) async {}