import 'dart:convert';

import 'package:localsend_isolates/model/dto/file_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';

/// lotus-share: độ dài tối đa (byte UTF-8) của tin nhắn nhúng trong yêu cầu gửi. Dài hơn thì đi như một tệp `.txt`: giao
/// diện dàn cả tin nhắn thành một đoạn văn, nên văn bản hàng MB do máy khác gửi tới sẽ làm đứng ứng dụng.
/// Giữ bằng `MAX_MESSAGE_BYTES` ở `cli/src/app/sending.rs`.
const maxMessagePreviewBytes = 64000;

/// Phía gửi: nội dung nhúng vào yêu cầu, hoặc null khi [bytes] quá dài hay không phải UTF-8 (vẫn gửi được như tệp).
String? createMessagePreview(List<int>? bytes) {
  if (bytes == null || bytes.length > maxMessagePreviewBytes) {
    return null;
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return null;
  }
}

/// Phía nhận: tin nhắn của yêu cầu, hoặc null khi yêu cầu phải hiện như nhận tệp thường.
/// Chỉ tin độ dài thật của chuỗi, không tin `size` do máy gửi tự khai.
String? extractMessage(Iterable<FileDto> files) {
  if (files.length != 1) {
    return null;
  }
  final file = files.first;
  final preview = file.preview;
  // Mỗi đơn vị UTF-16 chiếm ít nhất một byte UTF-8: chuỗi quá dài bị loại trước khi phải mã hoá lại.
  if (file.fileType != FileType.text || preview == null || preview.length > maxMessagePreviewBytes) {
    return null;
  }
  return utf8.encode(preview).length <= maxMessagePreviewBytes ? preview : null;
}
