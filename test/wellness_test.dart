import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';

void main() {
  test(
    'guarda sueño, síntomas, composición y tomas como registros declarados',
    () {
      final store = MemoryStore();
      final ledger = Ledger(store);
      final kinds = [
        Kind.sleep,
        Kind.symptom,
        Kind.composition,
        Kind.medicationUse,
      ];

      for (final kind in kinds) {
        ledger.save(ledger.create(kind, {'note': 'fixture sintético'}));
      }

      for (final kind in kinds) {
        expect(ledger.records(kind), hasLength(1));
        expect(ledger.records(kind).single.origin, Origin.declared);
        expect(
          store.read().where((record) => record.kind == kind),
          hasLength(1),
        );
      }
      ledger.dispose();
    },
  );
}
