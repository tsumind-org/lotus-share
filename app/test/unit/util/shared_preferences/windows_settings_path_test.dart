import 'dart:io';

import 'package:localsend_app/util/shared_preferences/windows_settings_path.dart';
import 'package:test/test.dart';

void main() {
  late Directory appData;
  final sep = Platform.pathSeparator;

  File oldFile() => File('${appData.path}${sep}Lotus Share${sep}settings.json');
  File newFile() => File('${appData.path}${sep}TsuMIND${sep}Lotus Share${sep}settings.json');
  String resolve() => resolveWindowsSettingsFile(appData.path);

  setUp(() => appData = Directory.systemTemp.createTempSync('lotus_appdata_'));
  tearDown(() => appData.deleteSync(recursive: true));

  test('cài mới: dùng chỗ mới, không tạo gì ở chỗ cũ', () {
    expect(resolve(), newFile().path);
    expect(oldFile().existsSync(), isFalse);
  });

  test('nâng cấp: chép nguyên nội dung sang chỗ mới và giữ chỗ cũ', () {
    const content = '{"flutter.ls_version":6,"flutter.ls_alias":"Máy của tôi"}';
    oldFile()
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

    expect(resolve(), newFile().path);
    expect(newFile().readAsStringSync(), content);
    expect(oldFile().readAsStringSync(), content);
  });

  test('đã chuyển: không chép đè, cũng không chép lại sau khi tệp mới bị xoá', () {
    oldFile()
      ..createSync(recursive: true)
      ..writeAsStringSync('{"a":1}');
    resolve();
    newFile().writeAsStringSync('{"a":2}');

    resolve();
    expect(newFile().readAsStringSync(), '{"a":2}');

    newFile().deleteSync();
    expect(resolve(), newFile().path);
    expect(newFile().existsSync(), isFalse);
  });

  test('chỗ mới đã có dữ liệu: không đè bằng dữ liệu cũ', () {
    oldFile()
      ..createSync(recursive: true)
      ..writeAsStringSync('{"a":1}');
    newFile()
      ..createSync(recursive: true)
      ..writeAsStringSync('{"a":2}');

    expect(resolve(), newFile().path);
    expect(newFile().readAsStringSync(), '{"a":2}');
  });

  test('chép lỗi: dùng tiếp chỗ cũ để không mất khoá và thiết bị tin cậy', () {
    oldFile()
      ..createSync(recursive: true)
      ..writeAsStringSync('{"a":1}');
    // Một tệp chiếm chỗ thư mục TsuMIND => không tạo được thư mục mới.
    File('${appData.path}${sep}TsuMIND').createSync();

    expect(resolve(), oldFile().path);
  });
}
