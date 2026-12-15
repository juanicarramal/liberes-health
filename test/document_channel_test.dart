import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/platform_io.dart';
import 'package:liberes_health/core/synthetic.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'el adaptador de Archivos conserva bytes, página y método OCR',
    () async {
      const channel = MethodChannel('ar.liberes.health/vault');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final fixture = await syntheticLabImage();
      var cancelled = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'selectDocument':
            return cancelled
                ? null
                : {
                    'name': fixture.name,
                    'bytes': fixture.bytes,
                    'pages': [
                      {
                        'number': 1,
                        'text': syntheticLabImageText,
                        'method': 'Apple Vision',
                      },
                    ],
                  };
          case 'viewDocument':
            expect(call.arguments['bytes'], orderedEquals(fixture.bytes));
            expect(call.arguments['page'], 1);
            return null;
          default:
            fail('Método inesperado');
        }
      });

      final selected = (await selectDocument())!;
      expect(selected.bytes, orderedEquals(fixture.bytes));
      expect(selected.pages.single, (
        number: 1,
        text: syntheticLabImageText,
        method: 'Apple Vision',
      ));
      await viewDocument(selected.bytes);
      cancelled = true;
      expect(await selectDocument(), isNull);
    },
  );
}
