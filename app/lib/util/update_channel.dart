import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:localsend_app/util/native/android_installer.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:win32_registry/win32_registry.dart';

final _logger = Logger('UpdateChannel');

/// Cách bản đang chạy nhận bản mới (ADR-0004 mục 2.4 bảng "Nhận biết kênh lúc chạy", 2.6).
enum UpdateChannel {
  /// Bộ cài Inno theo người dùng (kể cả qua winget): tải + kiểm + chạy ngầm bộ cài.
  innoUser,

  /// Scoop: chạy ngầm `scoop update lotus-share`, không tự ghi đè tệp của Scoop.
  scoop,

  /// APK tải từ Release/website: tải + kiểm + `PackageInstaller`.
  androidApk,

  /// iPhone, iPad: app không tự cài được, chỉ mở App Store (APP_INTEGRITY.md 2.2.2).
  appStore,

  /// Bản theo máy, bản di động, bản tự dựng, nền tảng chưa hỗ trợ: chỉ Tải thủ công.
  manual;

  /// Kênh trong bản kê phiên bản (APP_INTEGRITY.md 2.1). Scoop và App Store có mục riêng vì ra bản sau Release; mọi cách cài khác tải
  /// từ Release.
  String get manifestChannel => switch (this) {
    scoop => 'scoop',
    appStore => 'appstore',
    _ => 'github',
  };

  /// Có nút Cập nhật ngay.
  bool get isAutomatic => this != manual && this != appStore;

  /// Có bước tải gói trong app (Scoop tự tải).
  bool get downloads => this == innoUser || this == androidApk;
}

/// Đích của mô tả gói (`platform`, `arch` của lõi Rust `Target::from_parts`).
typedef UpdateTarget = ({String platform, String arch});

/// Khoá gỡ cài đặt của bộ cài Inno (cùng `AppId` ở `support/scripts/compile_windows_exe-inno.iss`).
const innoUninstallKey = r'Software\Microsoft\Windows\CurrentVersion\Uninstall\{21D09887-EE8E-478B-B43F-BD492DE6EFE3}_is1';

/// Chuẩn hoá đường dẫn Windows để so: `/` thành `\`, bỏ `\` cuối, chữ thường.
@visibleForTesting
String normalizeWindowsPath(String path) {
  var s = path.trim().replaceAll('/', r'\');
  while (s.length > 3 && s.endsWith(r'\')) {
    s = s.substring(0, s.length - 1);
  }
  return s.toLowerCase();
}

/// Kênh của bản Windows theo thư mục tệp chạy [exeDir] và `InstallLocation` của khoá gỡ cài đặt HKCU [userInstallLocation].
/// Bản theo máy (chỉ khoá HKLM) và bản di động rơi vào [UpdateChannel.manual]: luồng ngầm không bao giờ chạm bản theo máy.
@visibleForTesting
UpdateChannel detectWindowsChannel({required String exeDir, required String? userInstallLocation, String? programData}) {
  final dir = normalizeWindowsPath(exeDir);
  if (dir.contains(r'\scoop\apps\lotus-share\')) {
    // `scoop install -g` nằm ở %ProgramData%: nâng cấp cần quyền quản trị ⇒ không tự làm.
    if (programData != null && programData.isNotEmpty && dir.startsWith('${normalizeWindowsPath(programData)}\\')) {
      return UpdateChannel.manual;
    }
    return UpdateChannel.scoop;
  }
  if (userInstallLocation != null && userInstallLocation.trim().isNotEmpty && normalizeWindowsPath(userInstallLocation) == dir) {
    return UpdateChannel.innoUser;
  }
  return UpdateChannel.manual;
}

/// Đích Windows theo kiến trúc tiến trình (bản x64 chạy giả lập trên ARM64 vẫn nhận gói x64 - đúng gói đang cài).
@visibleForTesting
UpdateTarget? windowsTarget(Abi abi) => switch (abi) {
  Abi.windowsX64 => (platform: 'windows', arch: 'x64'),
  Abi.windowsArm64 => (platform: 'windows', arch: 'arm64'),
  _ => null,
};

/// Thông tin cập nhật của bản đang chạy.
class UpdateEnvironment {
  final UpdateChannel channel;

  /// Đích tải gói; `null` khi kênh không tự tải.
  final UpdateTarget? target;

  /// Thư mục đệm tên `update` (lõi Rust chỉ nhận thư mục tên này).
  final String? cacheDir;

  const UpdateEnvironment({required this.channel, this.target, this.cacheDir});

  static const manual = UpdateEnvironment(channel: UpdateChannel.manual);
}

@visibleForTesting
String windowsUpdateCacheDir(String localAppData) => p.windows.join(localAppData, 'TsuMIND', 'Lotus Share', 'Cache', 'update');

/// Thư mục đệm cập nhật: Windows `%LOCALAPPDATA%\TsuMIND\Lotus Share\Cache\update` (INSTALL_LOCATIONS.md), Android
/// `cacheDir/update` (UpdateInstaller.kt chỉ nhận gói trong thư mục này).
Future<String?> updateCacheDir() async {
  try {
    if (Platform.isWindows) {
      // Tự dựng, không theo CompanyName của path_provider (test `dinh_danh_cai_dat_test.dart`).
      final local = Platform.environment['LOCALAPPDATA'];
      return local == null || local.isEmpty ? null : windowsUpdateCacheDir(local);
    }
    if (Platform.isAndroid) {
      // Android: thư mục tạm của path_provider chính là `Context.getCacheDir()`.
      return p.join((await getTemporaryDirectory()).path, 'update');
    }
  } catch (e) {
    _logger.warning('No update cache directory', e);
  }
  return null;
}

String? _readUserInstallLocation() {
  try {
    final key = CURRENT_USER.open(innoUninstallKey);
    try {
      return key.getString('InstallLocation');
    } finally {
      key.close();
    }
  } catch (_) {
    return null; // chưa cài qua bộ cài theo người dùng
  }
}

/// Đọc kênh + đích của bản đang chạy. Lỗi bất kỳ ⇒ [UpdateEnvironment.manual].
Future<UpdateEnvironment> detectUpdateEnvironment() async {
  try {
    if (Platform.isWindows) {
      final channel = detectWindowsChannel(
        exeDir: File(Platform.resolvedExecutable).parent.path,
        userInstallLocation: _readUserInstallLocation(),
        programData: Platform.environment['ProgramData'],
      );
      final target = windowsTarget(Abi.current());
      if (channel == UpdateChannel.innoUser) {
        final dir = await updateCacheDir();
        if (target == null || dir == null) {
          return UpdateEnvironment.manual;
        }
        return UpdateEnvironment(channel: channel, target: target, cacheDir: dir);
      }
      return UpdateEnvironment(channel: channel);
    }
    if (Platform.isAndroid) {
      final arch = await getUpdateArchAndroid();
      final dir = await updateCacheDir();
      if (arch == null || dir == null) {
        return UpdateEnvironment.manual;
      }
      return UpdateEnvironment(channel: UpdateChannel.androidApk, target: (platform: 'android', arch: arch), cacheDir: dir);
    }
    if (Platform.isIOS) {
      return const UpdateEnvironment(channel: UpdateChannel.appStore);
    }
  } catch (e) {
    _logger.warning('Could not detect update channel', e);
  }
  return UpdateEnvironment.manual;
}
