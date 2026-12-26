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

  test('loại gói: đúng ba giá trị của Kotlin, giá trị lạ ⇒ null (không cài)', () async {
    final cases = {'self': AndroidUpdateKind.self, 'successor': AndroidUpdateKind.successor, null: null, 'la': null};
    final kotlin = File(_kotlin).readAsStringSync();
    for (final entry in cases.entries) {
      mock((call) async {
        expect(call.method, 'inspectUpdate');
        expect(call.arguments, {'path': 'p'});
        return entry.key;
      });
      expect(await inspectUpdateAndroid('p'), entry.value);
      if (entry.value != null) {
        expect(kotlin, contains('"${entry.key}"'));
      }
    }
  });

  test('mọi lệnh gọi sang Kotlin đều có ở MainActivity', () {
    final activity = File('android/app/src/main/kotlin/org/localsend/localsend_app/MainActivity.kt').readAsStringSync();
    final methods = RegExp(r"invokeMethod<\w+>\('(\w+)'").allMatches(File('lib/util/native/android_installer.dart').readAsStringSync());
    expect(methods.length, greaterThanOrEqualTo(7));
    for (final m in methods) {
      expect(activity, contains('"${m.group(1)}" ->'));
    }
  });

  test('vân tay ghim cho applicationId đang dựng trùng release-lotus.yml', () {
    final gradle = File('android/app/build.gradle').readAsStringSync();
    final constant = switch (RegExp(r'applicationId "([^"]+)"').firstMatch(gradle)?.group(1)) {
      'com.tsudev.lotusshare' => 'PINNED_CERT_SHA256',
      'com.tsumind.lotusshare' => 'SUCCESSOR_CERT_SHA256',
      final other => fail('applicationId lạ: $other'),
    };
    final pinned = RegExp('$constant = "([0-9a-f]{64})"').firstMatch(File(_kotlin).readAsStringSync())?.group(1);
    final workflow = File('../.github/workflows/release-lotus.yml').readAsStringSync();
    final released = RegExp(r"ANDROID_CERT_SHA256: '([0-9a-f]{64})'").firstMatch(workflow)?.group(1);

    expect(pinned, isNotNull);
    expect(pinned, released);
  });

  test('tên gói mới ghim khoá riêng, trùng vân tay của script nạp khoá (ADR-0008)', () {
    final kotlin = File(_kotlin).readAsStringSync();
    final successor = RegExp(r'SUCCESSOR_CERT_SHA256 = "([0-9a-f]{64})"').firstMatch(kotlin)?.group(1);
    final uploaded = RegExp(r'WANT="([0-9a-f]{64})"').firstMatch(File('../tools/day-khoa-ky-android.sh').readAsStringSync())?.group(1);

    expect(successor, isNotNull);
    expect(successor, uploaded);
    expect(kotlin, isNot(contains('PINNED_CERT_SHA256 = "$successor"')));
    expect(kotlin, contains('if (info.packageName == SUCCESSOR_PACKAGE) SUCCESSOR_CERT_SHA256 else PINNED_CERT_SHA256'));
  });
}
