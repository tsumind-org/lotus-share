import 'dart:convert';

import 'package:localsend_app/model/state/server/receive_session_state.dart';
import 'package:localsend_app/model/state/server/receiving_file.dart';
import 'package:localsend_app/util/message_preview.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:localsend_isolates/model/session_status.dart';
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

  group('ReceiveSessionState', () {
    ReceiveSessionState session(List<FileDto> files) => ReceiveSessionState(
      sessionId: 's',
      status: SessionStatus.waiting,
      sender: Device.empty,
      senderAlias: 'Máy khác',
      files: {
        for (final file in files)
          file.id: ReceivingFile(file: file, token: null, desiredName: null, path: null, savedToGallery: false, errorMessage: null),
      },
      startTime: null,
      endTime: null,
      destinationDirectory: '/nhan',
      cacheDirectory: '/dem',
      saveToGallery: false,
      createdDirectories: {},
    );

    test('tin nhắn quá dài không hiện ngay nhưng vẫn không được tự nhận', () {
      final long = session([_file('a' * (maxMessagePreviewBytes + 1))]);
      expect(long.message, isNull);
      expect(long.isMessageRequest, isTrue);
    });

    test('tin nhắn ngắn và tệp thường', () {
      expect(session([_file('chào')]).message, 'chào');
      expect(session([_file('chào')]).isMessageRequest, isTrue);
      expect(session([_file(null)]).isMessageRequest, isFalse);
      expect(session([]).isMessageRequest, isFalse);
    });
  });

  test('createMessageLabel chỉ lấy đoạn đầu, không vỡ ký tự, chịu được byte hỏng', () {
    expect(createMessageLabel(utf8.encode('a\nb')), 'a b');
    expect(createMessageLabel(utf8.encode('ế' * 1000)), '${'ế' * 85}…');
    expect(createMessageLabel([0x61, 0xff]), startsWith('a'));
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
