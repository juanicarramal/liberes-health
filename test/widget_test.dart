import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:liberes_health/core/ledger.dart';
import 'package:liberes_health/core/models.dart';
import 'package:liberes_health/core/synthetic.dart';
import 'package:liberes_health/features/nutrition/usda_catalog.dart';
import 'package:liberes_health/main.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_AR'));

  testWidgets('retoma la sesión original y guarda las series una sola vez', (
    tester,
  ) async {
    final ledger = Ledger(MemoryStore(), demo: true);
    addTearDown(ledger.dispose);
    final routine = ledger.create(Kind.routine, {'title': 'Rutina de prueba'});
    final previous = ledger.create(Kind.session, {
      'title': 'Sesión histórica',
      'routineId': routine.id,
    });
    final exercises = [
      for (final (index, name) in ['Remo de prueba', 'Press de prueba'].indexed)
        ledger.create(Kind.routineExercise, {
          'routineId': routine.id,
          'exercise': name,
          'exerciseId': 'fixture-$index',
          'order': index,
          'targetSets': 1,
        }),
    ];
    ledger.saveBatch([routine, previous, ...exercises]);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(LiberesApp(initialLedger: ledger));
    await tester.pumpAndSettle();

    Future<void> tap(String text) async {
      final finder = find.text(text);
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    final load = find
        .descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        )
        .first;
    Record draft() => ledger
        .records(Kind.session)
        .singleWhere((session) => session.id != previous.id);

    await tap('Entreno');
    expect(find.text('Retomar'), findsNothing);
    await tap('Iniciar sesión');
    final original = draft();
    await tester.ensureVisible(load);
    await tester.enterText(load, '12,5');
    await tap('Guardar y salir');
    expect(draft().id, original.id);
    expect(draft().date, original.date);
    expect(ledger.records(Kind.sessionExercise), isEmpty);

    await tap('Retomar');
    expect(tester.widget<TextField>(load).controller?.text, '12.5');
    await tap('Siguiente ejercicio');
    expect(find.text('Ejercicio 2/2'), findsOneWidget);
    expect(tester.widget<TextField>(load).controller?.text, isEmpty);
    expect(ledger.records(Kind.sessionExercise).single.number('load'), 12.5);
    expect(draft().number('currentExerciseIndex'), 1);

    await tester.ensureVisible(load);
    await tester.enterText(load, '7');
    await tap('Guardar y salir');
    ledger.save(
      Record(
        id: exercises.last.id,
        kind: Kind.routineExercise,
        date: exercises.last.date,
        origin: exercises.last.origin,
        fields: {...exercises.last.fields, 'exercise': 'Ejercicio editado'},
      ),
    );
    await tester.pumpAndSettle();

    await tap('Retomar');
    expect(find.text('Ejercicio 2/2'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Press de prueba'),
      ),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(load).controller?.text, '7.0');
    await tap('Completar sesión');

    expect(draft().flag('completed'), isTrue);
    expect(draft().id, original.id);
    expect(ledger.records(Kind.session), hasLength(2));
    final sets = ledger.records(Kind.sessionExercise);
    expect(
      sets.map((entry) => entry.number('load')),
      unorderedEquals([12.5, 7]),
    );
    expect(
      sets.every((entry) => entry.text('sessionId') == original.id),
      isTrue,
    );
    expect(find.text('Retomar'), findsNothing);
  });

  testWidgets('el plan guarda días preferidos en una pantalla compacta', (
    tester,
  ) async {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    ledger.save(
      ledger.create(Kind.profile, {'trainingDays': 2, 'name': 'Demo'}),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(LiberesApp(initialLedger: ledger));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entreno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan semanal'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Elegir días'));
    await tester.tap(find.text('Elegir días'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Martes'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Viernes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar días'));
    await tester.pumpAndSettle();

    expect(ledger.profile?.text('trainingPreferredDays'), 'tuesday,friday');
    expect(ledger.profile?.text('name'), 'Demo');
    await tester.ensureVisible(find.text('Según tus días preferidos'));
    expect(find.text('Según tus días preferidos'), findsOneWidget);
    final session = find.widgetWithText(ExpansionTile, 'Cuerpo completo').first;
    await tester.ensureVisible(session);
    await tester.tap(session);
    await tester.pumpAndSettle();
    expect(find.text('Calentamiento'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guarda la porción USDA con sus nutrientes y procedencia', (
    tester,
  ) async {
    final ledger = Ledger(MemoryStore());
    addTearDown(ledger.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(LiberesApp(initialLedger: ledger));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    final nutrition = find.text('Nutrición');
    await tester.ensureVisible(nutrition);
    await tester.tap(nutrition);
    await tester.pumpAndSettle();
    final addFood = find.text('Agregar alimento');
    await tester.ensureVisible(addFood);
    await tester.runAsync(() async {
      await tester.tap(addFood);
      await loadUsdaCatalog();
    });
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'lentejas');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lentejas'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('150 g'));
    await tester.tap(find.text('150 g'));
    await tester.pumpAndSettle();
    expect(find.textContaining('174,0 kcal'), findsOneWidget);
    final save = find.widgetWithText(FilledButton, 'Guardar');
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    await tester.runAsync(() async {
      await tester.tap(save);
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);

    final record = ledger.records(Kind.nutrition).single;
    expect(record.number('amount'), 150);
    expect(record.number('energy'), 174);
    expect(record.number(UsdaNutrient.fiber.recordKey), closeTo(11.85, 0.01));
    expect(record.text('source'), contains('FDC 172421'));
    expect(tester.takeException(), isNull);
  });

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
