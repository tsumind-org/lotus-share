import 'dart:io';

import 'package:logging/logging.dart';

final _logger = Logger('WindowsSettingsPath');

/// Tệp cài đặt (gồm khoá TLS, thiết bị tin cậy) trên Windows: `%APPDATA%\TsuMIND\Lotus Share\settings.json`
/// (`INSTALL_LOCATIONS.md` mục 2).
///
/// Bản trước lưu ở `%APPDATA%\Lotus Share\settings.json`: lần chạy đầu CHÉP sang chỗ mới (mục 6), giữ nguyên chỗ cũ tới
/// TM11. Tệp dấu `da-chuyen` chặn chép lại: người dùng đặt lại cài đặt thì dữ liệu cũ không sống dậy.
/// Chép lỗi => trả chỗ cũ, lần chạy sau thử lại.
String resolveWindowsSettingsFile(String appData) {
  final sep = Platform.pathSeparator;
  final dir = '$appData${sep}TsuMIND${sep}Lotus Share';
  final newFile = File('$dir${sep}settings.json');
  final marker = File('$dir${sep}da-chuyen');
  final oldFile = File('$appData${sep}Lotus Share${sep}settings.json');

  try {
    if (marker.existsSync()) {
      return newFile.path;
    }
    if (!oldFile.existsSync()) {
      return newFile.path;
    }
    if (!newFile.existsSync()) {
      Directory(dir).createSync(recursive: true);
      // Chép qua tệp tạm rồi đổi tên: bị ngắt giữa chừng không để lại tệp cài đặt cụt.
      final temp = oldFile.copySync('${newFile.path}.tmp');
      if (temp.lengthSync() != oldFile.lengthSync()) {
        throw FileSystemException('Copy is incomplete', temp.path);
      }
      temp.renameSync(newFile.path);
    }
    marker.createSync();
    return newFile.path;
  } on FileSystemException catch (e) {
    _logger.warning('Could not copy settings to the new location, using the old one', e);
    return newFile.existsSync() ? newFile.path : oldFile.path;
  }
}
