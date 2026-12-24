import 'dart:convert';

import 'package:localsend_app/util/message_preview.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:test/test.dart';

FileDto _file(String? preview, {FileType fileType = FileType.text, int size = 1}) => FileDto(
  id: '1',
  fileName: '1.txt',
  size: size,
  fileType: fileType,
  hash: null,
  preview: preview,
  metadata: null,
);

void main() {
  group('extractMessage (phía nhận)', () {
    test('tin nhắn ngắn hiện ngay trong hộp thoại', () {
      for (final text in ['Xin chào 👋', 'https://lotus.tsumind.com', '', 'a' * maxMessagePreviewBytes]) {
        expect(extractMessage([_file(text)]), text);
      }
    });

    test('văn bản quá dài phải đi như tệp, dù máy gửi khai size nhỏ', () {
      expect(extractMessage([_file('a' * (maxMessagePreviewBytes + 1))]), isNull);
    });

    test('tính theo byte UTF-8, không theo số ký tự', () {
      expect(extractMessage([_file('ế' * (maxMessagePreviewBytes ~/ 3))]), isNotNull);
      expect(extractMessage([_file('ế' * (maxMessagePreviewBytes ~/ 3 + 1))]), isNull);
    });

    test('không phải tin nhắn: không có tệp, nhiều tệp, tệp khác loại, không có nội dung', () {
      expect(extractMessage([]), isNull);
      expect(extractMessage([_file('a'), _file('b')]), isNull);
      expect(extractMessage([_file('a', fileType: FileType.image)]), isNull);
      expect(extractMessage([_file(null)]), isNull);
    });
  });

  group('createMessagePreview (phía gửi)', () {
    test('nhúng tin nhắn tới đúng ngưỡng', () {
      expect(createMessagePreview(utf8.encode('Xin chào')), 'Xin chào');
      expect(createMessagePreview(List.filled(maxMessagePreviewBytes, 0x61)), isNotNull);
      expect(createMessagePreview(List.filled(maxMessagePreviewBytes + 1, 0x61)), isNull);
    });

    test('không có nội dung hoặc không phải UTF-8 thì gửi như tệp', () {
      expect(createMessagePreview(null), isNull);
      expect(createMessagePreview([0xff, 0xfe, 0x00]), isNull);
    });
  });
}
