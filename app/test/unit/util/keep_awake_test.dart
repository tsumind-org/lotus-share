import 'package:localsend_app/util/native/keep_awake.dart';
import 'package:test/test.dart';

void main() {
  late List<String> calls;
  late KeepAwake awake;

  setUp(() {
    calls = [];
    awake = KeepAwake(enable: () async => calls.add('bật'), disable: () async => calls.add('tắt'));
  });

  test('màn cũ đóng sau khi màn mới mở ⇒ vẫn giữ sáng, hết màn mới tắt', () {
    awake.hold('cũ');
    awake.hold('mới');
    awake.release('cũ');
    expect(calls, ['bật']);
    awake.release('mới');
    expect(calls, ['bật', 'tắt']);
  });

  test('truyền xong rồi đóng màn: nhả hai lần chỉ tắt một lần, không tắt của màn khác', () {
    awake.hold('a');
    awake.release('a');
    awake.hold('b');
    awake.release('a');
    awake.hold('b');
    expect(calls, ['bật', 'tắt', 'bật']);
  });

  test('nền tảng báo lỗi ⇒ không ném ra ngoài', () async {
    final broken = KeepAwake(enable: () async => throw StateError('x'), disable: () => throw StateError('y'));
    broken
      ..hold('a')
      ..release('a');
    await pumpEventQueue();
  });
}
