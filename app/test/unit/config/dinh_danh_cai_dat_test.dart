import 'dart:io';

import 'package:test/test.dart';

/// Chặn mất dữ liệu người dùng khi đổi định danh cài đặt (phiếu DL1, Phase TM7b).
///
/// - Windows: `path_provider_windows` đặt thư mục dữ liệu theo `%APPDATA%\<CompanyName>\<ProductName>`. Lotus Share KHÔNG
///   dùng thư mục đó mà tự dựng đường dẫn: cài đặt + khoá TLS ở `%APPDATA%\TsuMIND\Lotus Share\settings.json` (chép
///   một lần từ `%APPDATA%\Lotus Share`, xem `windows_settings_path_test.dart`) hoặc `settings.json` cạnh `.exe` ở chế độ
///   portable. Đường dẫn không được phụ thuộc `CompanyName`.
/// - Linux `APPLICATION_ID` (shared_preferences_linux lưu ở `~/.local/share/<id>`) và macOS bundle ID (container sandbox)
///   GIỮ vĩnh viễn: đổi là mất cài đặt, khoá TLS, thiết bị tin cậy.
void main() {
  test('Windows CompanyName là TsuMIND', () {
    final rc = File('windows/runner/Runner.rc').readAsStringSync();
    expect(rc, contains('VALUE "CompanyName", "TsuMIND"'));
  });

  test('mã app không dùng thư mục dữ liệu phụ thuộc CompanyName của Windows', () {
    final cam = RegExp(r'getApplicationSupport(Directory|Path)|getApplicationCache(Directory|Path)');
    final viPham = <String>[];
    for (final f in _nguonDart()) {
      if (!f.path.endsWith('.dart') || f.path.contains('${Platform.pathSeparator}gen${Platform.pathSeparator}')) continue;
      if (cam.hasMatch(f.readAsStringSync())) viPham.add(f.path);
    }
    expect(viPham, isEmpty, reason: 'Thêm bước chép dữ liệu từ thư mục CompanyName cũ (phiếu DL1) trước khi dùng các hàm này');
  });

  test('không dùng kho SharedPreferences đi vòng qua tệp cài đặt đã chọn', () {
    // SharedPreferencesAsync/WithCache dùng platform interface khác: ghi vào %APPDATA%\<CompanyName>, bỏ qua _windowsFile.
    final cam = RegExp(r'SharedPreferences(Async|WithCache)');
    expect(_nguonDart().where((f) => cam.hasMatch(f.readAsStringSync())).map((f) => f.path), isEmpty);
  });

  test('không phụ thuộc gói lưu trữ ở thư mục CompanyName', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('flutter_secure_storage')));
  });

  test('cài đặt Windows đi qua resolveWindowsSettingsFile, không theo CompanyName', () {
    final src = File('lib/provider/persistence_provider.dart').readAsStringSync();
    expect(src, contains("resolveWindowsSettingsFile(Platform.environment['APPDATA']!)"));
    expect(src, contains('SharedPreferencesFile(filePath: _windowsFile)'));
  });

  test('Android: đã đổi sang tên gói mới (đổi nữa = mất dữ liệu), bản cũ chỉ còn để nhắc gỡ', () {
    // Đổi 30/12/2026 (TM7b Android B), sau bản cầu nối 26.12.2701.
    expect(File('android/app/build.gradle').readAsStringSync(), contains('applicationId "com.tsumind.lotusshare"'));
    final kotlin = File('android/app/src/main/kotlin/org/localsend/localsend_app/UpdateInstaller.kt').readAsStringSync();
    expect(kotlin, contains('SUCCESSOR_PACKAGE = "com.tsumind.lotusshare"'));
    expect(kotlin, contains('PREDECESSOR_PACKAGE = "com.tsudev.lotusshare"'));
    expect(File('../tools/ky_apk.py').readAsStringSync(), contains('PACKAGE = "com.tsumind.lotusshare"'));
  });

  test('Linux APPLICATION_ID và macOS bundle ID giữ nguyên (đổi = mất dữ liệu)', () {
    expect(File('linux/CMakeLists.txt').readAsStringSync(), contains('set(APPLICATION_ID "com.tsudev.lotusshare")'));
    expect(
      File('macos/Runner/Configs/AppInfo.xcconfig').readAsStringSync(),
      contains('PRODUCT_BUNDLE_IDENTIFIER = com.tsudev.lotusshare\n'),
    );
  });
}

/// Mã Dart của app và gói isolate, bỏ mã sinh.
Iterable<File> _nguonDart() => ['lib', '../packages/localsend_isolates/lib']
    .expand((d) => Directory(d).listSync(recursive: true).whereType<File>())
    .where((f) => f.path.endsWith('.dart') && !f.path.contains('${Platform.pathSeparator}gen${Platform.pathSeparator}'));
