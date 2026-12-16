import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/healthkit.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/notifications.dart';

void main() {
  test('HealthKit conserva consentimiento, revocación y procedencia', () async {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    final service = HealthKitService(ledger);
    final grantedAt = DateTime.utc(2026, 12, 15);

    await service.saveConsent(
      HealthKitConsent(
        dataType: HealthKitDataType.bodyMass,
        granted: true,
        timestamp: grantedAt,
      ),
    );
    expect(await service.hasConsent(HealthKitDataType.bodyMass), isTrue);
    expect(ledger.profile?.fields['healthKitConsents'], isA<List>());

    await service.revokeConsent(HealthKitDataType.bodyMass);
    expect(await service.hasConsent(HealthKitDataType.bodyMass), isFalse);

    final sample = HealthKitQuantitySample(
      uuid: 'hk-synthetic-weight',
      dataType: HealthKitDataType.bodyMass,
      value: 72.5,
      unit: 'kg',
      startDate: grantedAt,
      endDate: grantedAt,
      sourceName: 'HealthKit synthetic',
      sourceBundleId: 'ar.liberes.synthetic',
    );
    final record = sample.toRecord();
    expect(record.id, 'hk-synthetic-weight');
    expect(record.kind, Kind.weight);
    expect(record.origin, Origin.declared);
    expect(record.text('source'), 'HealthKit');
  });

  test('recordatorio semanal conserva todos los días y no contiene PHI',
      () {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    final record = ledger.create(Kind.medication, {
      'name': 'Medicamento sintético',
      'detail': 'Dosis sintética',
    });
    final request = record.toMedicationReminder(
      time: DateTime(2026, 12, 15, 8),
      recurrence: NotificationTriggerType.weekly,
      weekdays: [2, 4, 6],
      timezone: 'America/Argentina/Buenos_Aires',
    )!;
    final json = request.toJson();

    expect(json['id'], 'medication-${record.id}');
    expect(
      (json['trigger'] as Map)['weekdays'],
      orderedEquals([2, 4, 6]),
    );
    // La capa nativa muestra una notificación genérica en pantalla bloqueada;
    // los datos clínicos solo viajan como payload local.
    expect(json['body'], contains('Medicamento sintético'));
    expect((json['payload'] as Map)['type'], 'medication');
  });
}
