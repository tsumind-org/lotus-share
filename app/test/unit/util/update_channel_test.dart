// lotus-share (CN2, ADR-0004 mục 2.4): nhận biết kênh cập nhật của bản Windows đang chạy.
import 'dart:ffi' show Abi;

import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/update_channel.dart';

void main() {
  const newDir = r'C:\Users\An\AppData\Local\Programs\TsuMIND\Lotus Share';

  group('detectWindowsChannel', () {
    test('khoá gỡ cài đặt HKCU trùng thư mục tệp chạy ⇒ bộ cài theo người dùng', () {
      expect(detectWindowsChannel(exeDir: newDir, userInstallLocation: '$newDir\\'), UpdateChannel.innoUser);
    });

    test('so không phân biệt hoa/thường, chấp nhận / và \\ cuối', () {
      expect(
        detectWindowsChannel(exeDir: newDir, userInstallLocation: r'c:/users/an/appdata/local/programs/tsumind/lotus share//'),
        UpdateChannel.innoUser,
      );
    });

    test('chỗ cài theo người dùng cũ vẫn là Inno (bộ cài tự chuyển sang chỗ TsuMIND)', () {
      const old = r'C:\Users\An\AppData\Local\Programs\Lotus Share';
      expect(detectWindowsChannel(exeDir: old, userInstallLocation: old), UpdateChannel.innoUser);
    });

    test('Scoop ⇒ scoop update, không tự ghi đè tệp của Scoop', () {
      expect(
        detectWindowsChannel(exeDir: r'C:\Users\An\scoop\apps\lotus-share\current', userInstallLocation: null),
        UpdateChannel.scoop,
      );
      expect(
        detectWindowsChannel(exeDir: r'D:\Scoop\apps\lotus-share\26.11.1901', userInstallLocation: newDir),
        UpdateChannel.scoop,
      );
    });

    test('Scoop cài toàn máy (-g) cần quyền quản trị ⇒ chỉ Tải thủ công', () {
      expect(
        detectWindowsChannel(
          exeDir: r'C:\ProgramData\scoop\apps\lotus-share\current',
          userInstallLocation: null,
          programData: r'C:\ProgramData',
        ),
        UpdateChannel.manual,
      );
    });

    test('bản theo máy (không có khoá HKCU trùng) ⇒ chỉ Tải thủ công', () {
      expect(detectWindowsChannel(exeDir: r'C:\Program Files\Lotus Share', userInstallLocation: null), UpdateChannel.manual);
      expect(detectWindowsChannel(exeDir: r'C:\Program Files\Lotus Share', userInstallLocation: newDir), UpdateChannel.manual);
    });

    test('bản di động/tự dựng ⇒ chỉ Tải thủ công', () {
      expect(detectWindowsChannel(exeDir: r'D:\Tools\lotus-share', userInstallLocation: newDir), UpdateChannel.manual);
      expect(detectWindowsChannel(exeDir: r'D:\Tools\lotus-share', userInstallLocation: '  '), UpdateChannel.manual);
    });

    test('tên thư mục gần giống Scoop không bị nhận nhầm', () {
      expect(detectWindowsChannel(exeDir: r'C:\scoop\apps\lotus-share-cu', userInstallLocation: null), UpdateChannel.manual);
    });
  });

  test('thư mục đệm Windows dựng cố định dưới TsuMIND, tên thư mục cuối là update', () {
    expect(windowsUpdateCacheDir(r'C:\Users\An\AppData\Local'), r'C:\Users\An\AppData\Local\TsuMIND\Lotus Share\Cache\update');
  });

  test('windowsTarget theo kiến trúc tiến trình', () {
    expect(windowsTarget(Abi.windowsX64), (platform: 'windows', arch: 'x64'));
    expect(windowsTarget(Abi.windowsArm64), (platform: 'windows', arch: 'arm64'));
    expect(windowsTarget(Abi.windowsIA32), isNull);
    expect(windowsTarget(Abi.linuxX64), isNull);
  });

  test('kênh nào có nút Cập nhật ngay, kênh nào tự tải gói', () {
    expect(UpdateChannel.manual.isAutomatic, isFalse);
    expect(UpdateChannel.appStore.isAutomatic, isFalse);
    expect(UpdateChannel.scoop.isAutomatic, isTrue);
    expect(UpdateChannel.scoop.downloads, isFalse);
    expect(UpdateChannel.innoUser.downloads, isTrue);
    expect(UpdateChannel.androidApk.downloads, isTrue);
  });
}
