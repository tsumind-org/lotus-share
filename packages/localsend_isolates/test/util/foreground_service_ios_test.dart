import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_isolates/util/foreground_service.dart';

void main() {
  test('iOS được báo lúc bắt đầu và kết thúc truyền, nền tảng khác thì không', () async {
    final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    final calls = <Object?>[];
    messenger.setMockMethodCallHandler(const MethodChannel('ios-delegate-channel'), (call) async {
      expect(call.method, 'setTransferring');
      calls.add(call.arguments);
      return null;
    });
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    for (final platform in [TargetPlatform.iOS, TargetPlatform.windows]) {
      debugDefaultTargetPlatformOverride = platform;
      ForegroundService.start(channelName: '', title: '', text: '');
      ForegroundService.stop();
      await pumpEventQueue();
      expect(calls, [true, false]);
    }
  });
}
