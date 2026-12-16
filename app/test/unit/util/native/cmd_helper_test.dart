import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/native/cmd_helper.dart';

void main() {
  test('nâng quyền cmd.exe bằng đường dẫn đầy đủ trong System32 (KN-0061)', () {
    final script = adminCommandScript(['netsh a name="Lotus Share"', 'netsh b']);
    expect(script, contains(r'-FilePath "$s\cmd.exe" -WorkingDirectory $s'));
    expect(script, contains("'netsh a name=\"Lotus Share\" & netsh b & echo. & pause'"));
    expect(script, isNot(contains(' cmd.exe')));
  });

  test('nháy đơn trong lệnh không thoát khỏi chuỗi PowerShell', () {
    expect(adminCommandScript(["echo a'b"]), contains("'echo a''b & echo."));
  });
}
