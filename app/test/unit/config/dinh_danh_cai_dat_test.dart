import 'dart:io';

import 'package:test/test.dart';

/// Chặn mất dữ liệu người dùng khi đổi định danh cài đặt (phiếu DL1, Phase TM7b).
///
/// - Windows: `path_provider_windows` đặt thư mục dữ liệu theo `%APPDATA%\<CompanyName>\<ProductName>`. Lotus Share KHÔNG
///   dùng thư mục đó (cài đặt + khoá TLS ở `%APPDATA%\Lotus Share\settings.json` hoặc `settings.json` cạnh `.exe` ở chế độ
///   portable), nên đổi `CompanyName` sang TsuMIND không cần bước chép. Mã mới dùng thư mục phụ thuộc `CompanyName`
///   phải kèm bước chép lần chạy đầu (mẫu qulythuchi `legacy_dir_native.dart`) rồi mới sửa test này.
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
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.contains('${Platform.pathSeparator}gen${Platform.pathSeparator}')) continue;
      if (cam.hasMatch(f.readAsStringSync())) viPham.add(f.path);
    }
    expect(viPham, isEmpty, reason: 'Thêm bước chép dữ liệu từ thư mục CompanyName cũ (phiếu DL1) trước khi dùng các hàm này');
  });

  test('không phụ thuộc gói lưu trữ ở thư mục CompanyName', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('flutter_secure_storage')));
  });

  test('cài đặt Windows nằm ở %APPDATA%\\Lotus Share, không theo CompanyName', () {
    final src = File('lib/provider/persistence_provider.dart').readAsStringSync();
    expect(src, contains(r"'$appData\\Lotus Share\\settings.json'"));
    expect(src, contains('SharedPreferencesFile(filePath: _windowsFile)'));
  });

  test('Linux APPLICATION_ID và macOS bundle ID giữ nguyên (đổi = mất dữ liệu)', () {
    expect(File('linux/CMakeLists.txt').readAsStringSync(), contains('set(APPLICATION_ID "com.tsudev.lotusshare")'));
    expect(
      File('macos/Runner/Configs/AppInfo.xcconfig').readAsStringSync(),
      contains('PRODUCT_BUNDLE_IDENTIFIER = com.tsudev.lotusshare\n'),
    );
  });
}
