import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

final _logger = Logger('CmdHelper');

/// Runs [commands] in cmd having admin privileges.
Future<void> runWindowsCommandAsAdmin(List<String> commands) async {
  try {
    await Process.run('powershell', ['-NoProfile', '-Command', adminCommandScript(commands)]);
  } catch (e) {
    _logger.warning('Could not run command as admin', e);
  }
}

/// lotus-share: `cmd.exe` được nâng quyền bằng đường dẫn đầy đủ và chạy trong System32 - tên trần có thể bị thay bằng tệp hoặc khoá
/// App Paths mà người dùng thường ghi được (KN-0061, INSTALL_LOCATIONS.md mục 1B).
/// `/d`: không chạy `HKCU\Software\Microsoft\Command Processor\AutoRun` với quyền quản trị. PowerShell coi cả ‘ ’ ‚ ‛ là nháy đơn.
@visibleForTesting
String adminCommandScript(List<String> commands) {
  final joinedCommands = commands.join(' & ').replaceAllMapped(RegExp("['\u2018\u2019\u201A\u201B]"), (m) => '${m[0]}${m[0]}');
  return r'$s = [Environment]::SystemDirectory; Start-Process -Verb RunAs -FilePath "$s\cmd.exe" -WorkingDirectory $s '
      "-ArgumentList '/d', '/c', '$joinedCommands & echo. & pause'";
}
