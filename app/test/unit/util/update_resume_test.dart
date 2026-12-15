// lotus-share (APP_INTEGRITY.md 2.7.2, HD-0214): tự mở lại đúng màn hình, đúng một lần, chỉ sau khi đã lên bản đích.
// Phần nền tảng: Windows - bộ cài Inno chạy lại app khi có /MOLAI=1 (CI `inno`, kiem-bo-cai-windows.ps1 ca 2 + ca 6);
// Android - `Relaunch.kt` (kết quả phiên cài về UpdateStatusActivity, dấu `expected_version_code`).
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('mã hoá + giải mã tab khi đã lên bản đích', () {
    final v = encodeUpdateResume(tabName: 'settings', targetBuild: 26121501);
    expect(decodeUpdateResume(v, currentBuild: 26121501), 'settings');
    expect(decodeUpdateResume(v, currentBuild: 26121601), 'settings');
  });

  test('cài lỗi/huỷ rồi mở lại bản cũ ⇒ không đổi tab', () {
    final v = encodeUpdateResume(tabName: 'send', targetBuild: 26121501);
    expect(decodeUpdateResume(v, currentBuild: 26111901), isNull);
  });

  test('bấm cập nhật mà vẫn là bản cũ ⇒ báo chưa hoàn tất; đã lên bản đích hoặc không có dấu ⇒ không báo', () {
    final v = encodeUpdateResume(tabName: 'send', targetBuild: 26121501);
    expect(isUpdateIncomplete(v, currentBuild: 26111901), isTrue);
    expect(isUpdateIncomplete(v, currentBuild: 26121501), isFalse);
    expect(isUpdateIncomplete(null, currentBuild: 26111901), isFalse);
  });

  test('giá trị hỏng hoặc không đọc được số build ⇒ bỏ qua', () {
    expect(decodeUpdateResume(null, currentBuild: 1), isNull);
    expect(decodeUpdateResume('send', currentBuild: 1), isNull);
    expect(decodeUpdateResume('send|x', currentBuild: 1), isNull);
    expect(decodeUpdateResume('|5', currentBuild: 9), isNull);
    expect(decodeUpdateResume('send|5', currentBuild: null), isNull);
  });

  test('đúng một lần: đọc xong là xoá', () async {
    SharedPreferences.setMockInitialValues({});
    final service = PersistenceService.forTest(await SharedPreferences.getInstance());
    await service.setUpdateResume(encodeUpdateResume(tabName: 'settings', targetBuild: 2));
    expect(await service.takeUpdateResume(), 'settings|2');
    expect(await service.takeUpdateResume(), isNull);
  });
}
