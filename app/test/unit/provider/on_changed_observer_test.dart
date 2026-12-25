// lotus-share: đồng bộ sang isolate dựa vào `onChanged` của refena, chỉ chạy khi container có observer (kể cả bản phát hành).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/config/refena.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:refena_flutter/refena_flutter.dart';

void main() {
  test('observer của bản phát hành làm onChanged chạy', () {
    final seen = <int>[];
    final provider = StateProvider<int>((_) => 0, onChanged: (_, next, _) => seen.add(next));
    RefenaContainer(observers: [OnChangedObserver()]).notifier(provider).setState((_) => 1);
    expect(seen, [1]);
  });

  test('init gắn observer ở mọi chế độ dựng', () {
    expect(File('lib/config/init.dart').readAsStringSync(), contains('else OnChangedObserver()'));
  });

  test('máy chủ đã khoá thì không bật lại được, kể cả khi lượt dừng lỗi', () async {
    final service = RefenaContainer().notifier(serverProvider);
    // Test không có isolate nên lượt dừng ném lỗi; cờ khoá phải đứng vững.
    await expectLater(service.lock(), throwsA(anything));
    expect(await service.startServer(alias: 'a', port: 53420, https: true), isNull);
  });
}
