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

  test('mở tường lửa bằng mmc.exe trong thư mục hệ thống, không qua biến môi trường', () {
    expect(firewallSettingsScript, contains(r'-FilePath "$s\mmc.exe" -ArgumentList "$s\wf.msc"'));
    expect(firewallSettingsScript, isNot(contains(r'$env:')));
  });

  test('nháy đơn trong lệnh không thoát khỏi chuỗi PowerShell', () {
    expect(adminCommandScript(["echo a'b"]), contains("'echo a''b & echo."));
    for (final quote in ['\u2018', '\u2019', '\u201A', '\u201B']) {
      expect(adminCommandScript(['echo a${quote}b']), contains("'echo a$quote${quote}b & echo."));
    }
  });
}
