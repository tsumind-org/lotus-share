import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/native/cmd_helper.dart';

void main() {
  test('nâng quyền cmd.exe bằng đường dẫn đầy đủ trong System32 (KN-0061)', () {
    final script = adminCommandScript(['netsh a name="Lotus Share"', 'netsh b']);
    expect(script, contains(r'-FilePath "$s\cmd.exe" -WorkingDirectory $s'));
    expect(script, contains("'netsh a name=\"Lotus Share\" & netsh b & echo. & pause'"));
    expect(script, isNot(contains(' cmd.exe')));
    // Thiếu /d thì cmd.exe chạy lệnh AutoRun của HKCU với quyền quản trị.
    expect(script, contains("-ArgumentList '/d', '/c', "));
  });

  test('thư mục hệ thống có mặc định khi thiếu SystemRoot', () {
    expect(windowsSystemDir(r'D:\Windows'), r'D:\Windows\System32');
    expect(windowsSystemDir(null), r'C:\Windows\System32');
    expect(windowsSystemDir(''), r'C:\Windows\System32');
  });

  test('nháy đơn trong lệnh không thoát khỏi chuỗi PowerShell', () {
    expect(adminCommandScript(["echo a'b"]), contains("'echo a''b & echo."));
    for (final quote in ['\u2018', '\u2019', '\u201A', '\u201B']) {
      expect(adminCommandScript(['echo a${quote}b']), contains("'echo a$quote${quote}b & echo."));
    }
  });
}
