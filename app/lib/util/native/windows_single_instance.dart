import 'dart:ffi';

import 'package:logging/logging.dart';
import 'package:win32/win32.dart';

final _logger = Logger('WindowsSingleInstance');

/// Lớp cửa sổ của runner Windows (`windows/runner/win32_window.cpp`).
const _windowClass = 'FLUTTER_RUNNER_WIN32_WINDOW';

enum InstanceClaim {
  /// Không có bản nào khác đang chạy.
  first,

  /// Bản đang chạy đã được đưa ra trước mặt, tiến trình này nên thoát.
  shownOther,

  /// Có bản khác nhưng không hiện được cửa sổ của nó (đang tắt dở, treo, hoặc chạy quyền quản trị).
  unreachable,
}

/// lotus-share: nhận ra bản đang chạy khi máy chủ của nó đã dừng (bị khoá chờ cập nhật, người dùng tự dừng), lúc
/// `notifyRunningInstance` không có cổng nào để hỏi.
///
/// [identity] là vân tay chứng chỉ của thiết bị: bản cài và bản di động dùng dữ liệu khác nhau nên được chạy song song.
/// Tên nằm trong `Local\` nên mỗi phiên đăng nhập Windows độc lập với nhau.
Future<InstanceClaim> claimWindowsInstance(
  String identity, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final name = _name(identity);
  final deadline = DateTime.now().add(timeout);
  while (true) {
    if (_tryClaim('Local\\$name')) {
      return InstanceClaim.first;
    }
    // Bản kia có thể đang khởi động (chưa đánh dấu cửa sổ) hoặc đang tắt, nên thử lại tới hết hạn.
    if (_showMarkedWindow(name)) {
      return InstanceClaim.shownOther;
    }
    if (!DateTime.now().isBefore(deadline)) {
      _logger.warning('Another instance is running but its window could not be shown');
      return InstanceClaim.unreachable;
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}

/// Đánh dấu cửa sổ của tiến trình này để lần mở sau tìm được.
void markWindowsInstance(int hwnd, String identity) {
  final name = _name(identity).toPcwstr();
  try {
    // Giá trị chỉ cần khác 0.
    final result = SetProp(HWND(Pointer.fromAddress(hwnd)), name, HANDLE(Pointer.fromAddress(1)));
    if (!result.value) {
      _logger.warning('Could not mark the window: ${result.error}');
    }
  } finally {
    free(name);
  }
}

String _name(String identity) => 'TsuMIND.LotusShare.$identity';

bool _tryClaim(String name) {
  final namePtr = name.toPcwstr();
  try {
    final result = CreateEvent(null, true, false, namePtr);
    if (result.error == ERROR_ALREADY_EXISTS) {
      CloseHandle(result.value);
      return false;
    }
    if (!result.value.isValid) {
      // Không tạo được thì không chặn người dùng mở ứng dụng.
      _logger.warning('Could not claim the instance name: ${result.error}');
      return true;
    }
    // Cố ý không đóng handle: Windows xoá tên khi tiến trình dừng, kể cả bị ép dừng.
    return true;
  } finally {
    free(namePtr);
  }
}

bool _showMarkedWindow(String name) {
  final namePtr = name.toPcwstr();
  final classPtr = _windowClass.toPcwstr();
  try {
    HWND? previous;
    while (true) {
      final window = FindWindowEx(null, previous, classPtr, null).value;
      if (window.address == 0) {
        return false;
      }
      previous = window;
      if (GetProp(window, namePtr).address == 0) {
        continue;
      }
      ShowWindow(window, IsIconic(window) ? SW_RESTORE : SW_SHOW);
      SetForegroundWindow(window);
      return IsWindowVisible(window);
    }
  } finally {
    free(namePtr);
    free(classPtr);
  }
}
