import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/native_vault.dart';
import 'package:liberes_health/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  registerPersistenceFlow();
}

void registerPersistenceFlow() {
  setUpAll(() => initializeDateFormatting('es_AR'));

  testWidgets('perfil y peso ingresados por UI reaparecen al reabrir la base', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync(
      'liberes-integration-',
    );
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = '${directory.path}/records.sqlite';
    final key = 'ca' * 32;
    final ledger = Ledger(EncryptedStore(file, key));
    await tester.pumpWidget(LiberesApp(initialLedger: ledger));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nuevo registro'));
    await tester.pumpAndSettle();
    final register = find.descendant(
      of: find.byType(PopupMenuItem<int>),
      matching: find.text('Registrar peso'),
    );
    await tester.tap(register);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '71,25');
    await tester.tap(find.text('Guardar registro'));
    await tester.pumpAndSettle();

    final desktop = find.text('Perfil personal').evaluate().isNotEmpty;
    if (desktop) {
      await tester.tap(find.text('Perfil personal'));
    } else {
      await tester.tap(find.byTooltip('Mi perfil'));
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar perfil'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Perfil sintético',
    );
    await tester.tap(find.text('Guardar perfil'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    ledger.dispose();

    final reopened = Ledger(EncryptedStore(file, key));
    addTearDown(reopened.dispose);
    await tester.pumpWidget(LiberesApp(initialLedger: reopened));
    await tester.pumpAndSettle();
    expect(find.text('Hola, Perfil'), findsOneWidget);
    expect(reopened.records(Kind.weight).single.number('value'), 71.25);
  });
}
