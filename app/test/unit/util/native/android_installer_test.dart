import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/native/android_installer.dart';

const _channel = MethodChannel('org.localsend.localsend_app/localsend');
const _kotlin = 'android/app/src/main/kotlin/org/localsend/localsend_app/UpdateInstaller.kt';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void mock(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, handler);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null));
  }

  test('gửi đúng đường dẫn + SHA-256, thành công ⇒ installed', () async {
    final calls = <MethodCall>[];
    mock((call) async {
      calls.add(call);
      return null;
    });

    expect(await installUpdateAndroid(path: '/cache/update/a.apk', sha256: 'ab'), AndroidInstallResult.installed);
    expect(calls.single.method, 'installUpdate');
    expect(calls.single.arguments, {'path': '/cache/update/a.apk', 'sha256': 'ab'});
  });

  test('mã lỗi của Kotlin ánh xạ đủ, mã lạ ⇒ failed', () async {
    final expected = {
      'UPDATE_BUSY': AndroidInstallResult.busy,
      'UPDATE_REJECTED': AndroidInstallResult.rejected,
      'UPDATE_CANCELLED': AndroidInstallResult.cancelled,
      'UPDATE_STORAGE': AndroidInstallResult.storage,
      'UPDATE_FAILED': AndroidInstallResult.failed,
      'INVALID_ARGUMENT': AndroidInstallResult.failed,
    };
    final kotlin = File(_kotlin).readAsStringSync();
    for (final entry in expected.entries) {
      mock((call) async => throw PlatformException(code: entry.key));
      expect(
        await installUpdateAndroid(path: 'p', sha256: 's'),
        entry.value,
        reason: entry.key,
      );
      if (entry.key.startsWith('UPDATE_')) {
        expect(kotlin, contains('"${entry.key}"'));
      }
    }
  });

  test('vân tay chứng thư ghim trong Kotlin trùng release-lotus.yml', () {
    final pinned = RegExp(r'PINNED_CERT_SHA256 = "([0-9a-f]{64})"').firstMatch(File(_kotlin).readAsStringSync())?.group(1);
    final workflow = File('../.github/workflows/release-lotus.yml').readAsStringSync();
    final released = RegExp(r"ANDROID_CERT_SHA256: '([0-9a-f]{64})'").firstMatch(workflow)?.group(1);

    expect(pinned, isNotNull);
    expect(pinned, released);
  });
}
