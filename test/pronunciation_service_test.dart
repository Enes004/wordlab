import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/services/pronunciation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('prefers installed offline English voices', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'getVoices') {
        return [
          {
            'name': 'english-network',
            'locale': 'en-US',
            'network_required': '1',
          },
          {
            'name': 'missing-us',
            'locale': 'en-US',
            'network_required': '0',
            'features': 'notInstalled',
          },
          {'name': 'turkish', 'locale': 'tr-TR', 'network_required': '0'},
          {'name': 'uk-offline', 'locale': 'en-GB', 'network_required': '0'},
          {'name': 'us-offline', 'locale': 'en-US', 'network_required': '0'},
        ];
      }
      return 1;
    });

    await PronunciationService.instance.speak('apple');

    expect(calls.singleWhere((call) => call.method == 'setVoice').arguments, {
      'name': 'us-offline',
      'locale': 'en-US',
    });
    expect(calls.map((call) => call.method), contains('speak'));
  });

  test(
    'reports missing offline voice without sending speech to the engine',
    () async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return [
          {
            'name': 'english-network',
            'locale': 'en-US',
            'network_required': '1',
          },
        ];
      });

      await expectLater(
        PronunciationService.instance.speak('apple'),
        throwsStateError,
      );
      expect(calls, ['getVoices']);
    },
  );
}
