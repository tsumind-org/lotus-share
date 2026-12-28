// iPhone: quyền Mạng cục bộ bị từ chối thì hướng dẫn một lần, được phép thì quét lại (docs/adr/0009).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/local_network_guard.dart';

void main() {
  late List<Completer<bool>> asked;
  late int denied;
  late int allowed;
  late LocalNetworkGuard guard;

  setUp(() {
    asked = [];
    denied = 0;
    allowed = 0;
    guard = LocalNetworkGuard(
      isDenied: () {
        asked.add(Completer());
        return asked.last.future;
      },
      onDenied: () async => denied++,
      onAllowed: () async => allowed++,
    );
  });
  tearDown(() => guard.dispose());

  void go(WidgetTester tester, AppLifecycleState s) => tester.binding.handleAppLifecycleStateChanged(s);

  Future<void> answer(WidgetTester tester, bool value) async {
    asked.last.complete(value);
    await tester.pump();
  }

  Future<void> leaveAndReturn(WidgetTester tester) async {
    go(tester, AppLifecycleState.inactive);
    go(tester, AppLifecycleState.resumed);
    await tester.pump();
  }

  testWidgets('đã từ chối từ trước ⇒ hướng dẫn một lần; bật lại trong Cài đặt ⇒ quét lại', (tester) async {
    go(tester, AppLifecycleState.resumed);
    unawaited(guard.start());
    await answer(tester, true);
    expect(denied, 1);
    await leaveAndReturn(tester);
    await answer(tester, true);
    expect((denied, allowed), (1, 0));
    await leaveAndReturn(tester);
    await answer(tester, false);
    expect((denied, allowed), (1, 1));
  });

  testWidgets('lần mở đầu: trả lời khi lượt dò chưa xong ⇒ dò lại, cho phép thì quét lại đúng một lần', (tester) async {
    unawaited(guard.start());
    await leaveAndReturn(tester);
    expect(asked, hasLength(1));
    await answer(tester, false);
    expect(asked, hasLength(2));
    await answer(tester, false);
    expect((denied, allowed), (0, 1));
    await leaveAndReturn(tester);
    await answer(tester, false);
    expect(allowed, 1);
  });

  testWidgets('hộp xin quyền còn hiện ⇒ chưa hướng dẫn; từ chối xong mới hướng dẫn', (tester) async {
    go(tester, AppLifecycleState.inactive);
    unawaited(guard.start());
    await answer(tester, true);
    expect(denied, 0);
    go(tester, AppLifecycleState.resumed);
    await tester.pump();
    await answer(tester, true);
    expect(denied, 1);
  });

  testWidgets('dò lỗi ⇒ không hướng dẫn nhầm, lần sau dò tiếp', (tester) async {
    unawaited(guard.start());
    asked.last.completeError(StateError('kênh lỗi'));
    await tester.pump();
    expect((denied, allowed), (0, 0));
    await leaveAndReturn(tester);
    expect(asked, hasLength(2));
    await answer(tester, false);
  });
}
