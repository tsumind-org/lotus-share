// lotus-share: địa chỉ nào được mở ra ngoài app (PRODUCT_POLICY 3.9, mẫu UNG_HO_VA_MO_NGOAI_APP mục 3, docs/adr/0006).
// Danh sách trắng ghim trong mã. Nơi gọi PHẢI mở đối tượng Uri trả về (chuỗi tuần tự hoá lại), không mở chuỗi gốc.

const _ecosystemHost = 'tsumind.com';

final _authority = RegExp(r'^https://([^/?#]+)', caseSensitive: false);

/// Nhãn tên miền: chữ thường, số, gạch ngang (host đã được Uri chuẩn hoá về chữ thường).
final _label = RegExp(r'^[a-z0-9-]+$');

/// Kiểm cú pháp trên chuỗi gốc rồi mới phân tích: chỉ `https`, không ký tự ngoài ASCII in được, không `\`, phần máy chủ không `%`,
/// không thông tin đăng nhập (kể cả `@` rỗng), không dấu chấm cuối, không nhãn `xn--`. Trượt ⇒ `null`.
Uri? _parseStrict(String raw) {
  for (final c in raw.codeUnits) {
    if (c <= 0x20 || c >= 0x7f || c == 0x5c) {
      return null;
    }
  }
  final authority = _authority.firstMatch(raw)?.group(1);
  if (authority == null || authority.contains('%') || authority.contains('@')) {
    return null;
  }
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    return null;
  }
  // Tên miền thường hoặc IPv4 (liên kết trong mạng nội bộ); không IPv6/IPvFuture literal, không ký tự lạ trong nhãn, không nhãn rỗng (dấu chấm cuối), không IDN.
  if (uri.host.split('.').any((l) => !_label.hasMatch(l) || l.startsWith('xn--'))) {
    return null;
  }
  // `Uri.port` văng FormatException khi cổng quá lớn.
  try {
    if (uri.port < 1 || uri.port > 65535) {
      return null;
    }
  } on FormatException {
    return null;
  }
  return uri;
}

/// Lối ra do chính app quyết định: `https` cổng 443 tới `tsumind.com` hoặc `*.tsumind.com` (so theo nhãn). Trang App Store
/// đi riêng qua [appStoreLink].
Uri? allowedAppLink(String raw) {
  final uri = _parseStrict(raw);
  if (uri == null || uri.port != 443) {
    return null;
  }
  return uri.host == _ecosystemHost || uri.host.endsWith('.$_ecosystemHost') ? uri : null;
}

/// Mã số của Lotus Share trên App Store. Trống tới khi tạo ứng dụng ở App Store Connect; MUST điền trước lần phát hành iOS đầu.
const appStoreId = '';

/// Trang sản phẩm trên App Store, dựng từ mã số ghim trong mã nguồn. `null` khi chưa có mã số.
Uri? appStoreLink({String id = appStoreId}) => RegExp(r'^[0-9]+$').hasMatch(id) ? Uri.https('apps.apple.com', '/app/id$id') : null;

/// Liên kết là nội dung tin nhắn do thiết bị khác gửi: không danh sách trắng tên miền (ADR 0006) nhưng đủ kiểm cú pháp, và nơi gọi luôn
/// phải hỏi người dùng trước khi mở.
Uri? receivedLink(String raw) => _parseStrict(raw.trim());

/// Phần được phép ghi nhật ký của một địa chỉ bị từ chối: scheme + host, cắt 100 ký tự (phần còn lại có thể là dữ liệu người dùng).
String linkForLog(String raw) {
  final uri = Uri.tryParse(raw);
  final text = uri == null ? '(không phân tích được)' : '${uri.scheme}://${uri.host}';
  return text.length > 100 ? text.substring(0, 100) : text;
}
