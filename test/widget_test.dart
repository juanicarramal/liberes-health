import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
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

  testWidgets(
    'la imagen sintética se puede comprobar antes de corregir el valor',
    (tester) async {
      final ledger = demoLedger();
      addTearDown(ledger.dispose);
      tester.view.physicalSize = const Size(1300, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(LiberesApp(initialLedger: ledger));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Documentos'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Usar imagen sintética'));
        // Prime the asset load in the real asynchronous zone.
        await syntheticLabImage();
      });
      await tester.pumpAndSettle();
      expect(find.text('Laboratorio sintético.png'), findsWidgets);
      expect(ledger.records(Kind.biomarker), hasLength(3));
      await tester.tap(find.text('Leucocitos · 8.450 /mm³'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Ingresá el número tal como lo verificaste'),
        findsOneWidget,
      );
      final number = find.widgetWithText(TextFormField, 'Resultado numérico');
      expect(tester.widget<TextFormField>(number).controller?.text, isEmpty);

      await tester.tap(find.text('Ver original · página 1'));
      await tester.pumpAndSettle();
      expect(find.text('Imagen original'), findsOneWidget);
      await tester.tap(find.text('Cerrar').last);
      await tester.pumpAndSettle();
      await tester.enterText(number, '8450');
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar resultado'));
      await tester.pumpAndSettle();

      final result = ledger
          .records(Kind.biomarker)
          .firstWhere((r) => r.text('name') == 'Leucocitos');
      expect(result.text('originalValue'), '8.450');
      expect(result.number('value'), 8450);
    },
  );

  testWidgets(
    'el Bundle muestra contenido y exige consentimiento antes de copiar',
    (tester) async {
      final ledger = demoLedger();
      addTearDown(ledger.dispose);
      tester.view.physicalSize = const Size(1300, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final channel = SystemChannels.platform;
      String? clipboard;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = call.arguments['text'] as String;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await tester.pumpWidget(LiberesApp(initialLedger: ledger));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exportar datos'));
      await tester.pumpAndSettle();
      final exportButton = find.text('Consentir y copiar JSON FHIR');
      expect(
        tester
            .widget<FilledButton>(
              find
                  .ancestor(
                    of: exportButton,
                    matching: find.byType(FilledButton),
                  )
                  .first,
            )
            .onPressed,
        isNull,
      );
      expect(find.textContaining('"resourceType": "Bundle"'), findsOneWidget);
      await tester.ensureVisible(find.text('Entiendo que al copiar, el portapapeles podría sincronizarse con otros dispositivos.'));
      await tester.tap(find.text('Entiendo que al copiar, el portapapeles podría sincronizarse con otros dispositivos.'));
      await tester.pumpAndSettle();
      await tester.tap(exportButton);
      await tester.pumpAndSettle();
      expect(clipboard, contains('"resourceType": "Bundle"'));
    },
  );
}
