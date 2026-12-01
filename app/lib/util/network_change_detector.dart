import 'dart:async';
import 'dart:io';

/// lotus-share (LS1-B): một nguồn sự kiện "mạng đã đổi" cho MỌI nền tảng.
///
/// Đổi Wi-Fi giữ nguyên loại kết nối ("wifi" -> "wifi") nên `connectivity_plus` có thể không báo, và trên Windows
/// app chưa từng nghe sự kiện đổi mạng. Bộ dò này so "chữ ký" danh sách card mạng (tên + địa chỉ, chỉ đọc cục bộ,
/// không gửi gói nào ra ngoài) theo chu kỳ, và cũng nhận gợi ý từ nguồn sự kiện của hệ điều hành qua [hint].
/// Thay đổi được gom (debounce) để chuỗi sự kiện khi card lên/xuống chỉ gây một lần [onChanged].
class NetworkChangeDetector {
  NetworkChangeDetector({
    required this.onChanged,
    Future<String> Function()? readSignature,
    this.pollInterval = const Duration(seconds: 4),
    this.debounce = const Duration(milliseconds: 1500),
  }) : _readSignature = readSignature ?? readInterfaceSignature;

  final void Function() onChanged;
  final Future<String> Function() _readSignature;
  final Duration pollInterval;
  final Duration debounce;

  Timer? _pollTimer;
  Timer? _debounceTimer;
  String? _lastSignature;
  bool _checking = false;

  bool get running => _pollTimer != null;

  /// Bắt đầu theo dõi. Chữ ký đầu tiên chỉ làm mốc, không phát [onChanged].
  Future<void> start() async {
    stop();
    _pollTimer = Timer.periodic(pollInterval, (_) => unawaited(_check()));
    await _check();
  }

  void stop() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _lastSignature = null;
  }

  /// Hệ điều hành báo có thể đã đổi mạng: kiểm lại ngay thay vì chờ chu kỳ kế.
  void hint() => unawaited(_check());

  Future<void> _check() async {
    if (_checking) {
      return;
    }
    _checking = true;
    try {
      final String signature;
      try {
        signature = await _readSignature();
      } catch (_) {
        return;
      }
      final previous = _lastSignature;
      _lastSignature = signature;
      if (previous != null && previous != signature && _pollTimer != null) {
        _debounceTimer?.cancel();
        _debounceTimer = Timer(debounce, onChanged);
      }
    } finally {
      _checking = false;
    }
  }
}

/// Chữ ký ổn định (không phụ thuộc thứ tự) của mọi card mạng đang có địa chỉ.
Future<String> readInterfaceSignature() async {
  final interfaces = await NetworkInterface.list(includeLinkLocal: false);
  return interfaceSignature([
    for (final i in interfaces)
      for (final a in i.addresses) '${i.name}|${a.address}',
  ]);
}

/// Tách riêng để test: sắp xếp rồi nối, nên thứ tự hệ điều hành trả về không gây "đổi mạng" giả.
String interfaceSignature(Iterable<String> entries) => (entries.toSet().toList()..sort()).join(',');
