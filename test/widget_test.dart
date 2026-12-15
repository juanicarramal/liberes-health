import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/synthetic.dart';
import 'package:liberes_health/main.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_AR'));

  testWidgets('abre un formulario desde resumen y guarda el peso con coma', (
    tester,
  ) async {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    tester.view.physicalSize = const Size(1300, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(LiberesApp(initialLedger: ledger));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar peso'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '72,8');
    await tester.tap(find.text('Guardar registro'));
    await tester.pumpAndSettle();
    expect(ledger.records(Kind.weight).single.number('value'), 72.8);
    expect(find.text('72,8 kg'), findsWidgets);
  });

  testWidgets(
    'la navegación compacta abre Documentos y muestra una extracción pendiente',
    (tester) async {
      final ledger = demoLedger();
      addTearDown(ledger.dispose);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(LiberesApp(initialLedger: ledger));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Más'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Documentos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar PDF sintético'));
      await tester.pumpAndSettle();
      expect(find.text('Revisión de resultados'), findsOneWidget);
      expect(find.textContaining('Pendiente'), findsNWidgets(2));
      expect(ledger.records(Kind.biomarker), hasLength(3));

      await tester.tap(find.text('Glucosa · 91 mg/dL'));
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(FilledButton, 'Confirmar resultado');
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(ledger.records(Kind.biomarker), hasLength(4));
      expect(find.textContaining('Pendiente'), findsOneWidget);
      expect(find.textContaining('Revisado'), findsOneWidget);
    },
  );
}
