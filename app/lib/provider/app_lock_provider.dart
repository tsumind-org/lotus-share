import 'package:refena_flutter/refena_flutter.dart';

/// lotus-share: ứng dụng bị khoá (cần cập nhật, bản không chính thức) - APP_INTEGRITY.md 2.2.1.
///
/// Modal chỉ che màn hình; mọi lối vào từ ngoài và việc tự chạy phải hỏi cờ này. Không có đường mở khoá trong lúc chạy:
/// khoá đứng tới khi mở lại ứng dụng. Khoá bằng `lockApp`, không gọi thẳng [AppLock.lock].
final appLockProvider = NotifierProvider<AppLock, bool>((ref) => AppLock());

class AppLock extends Notifier<bool> {
  @override
  bool init() => false;

  void lock() => state = true;
}
