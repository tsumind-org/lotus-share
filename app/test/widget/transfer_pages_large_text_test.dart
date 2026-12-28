// Màn hỏi nhận tệp ở màn 4,7 inch (iPhone 8) với cỡ chữ trợ năng lớn: không tràn, hai nút còn trong màn.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/pages/receive_page.dart';
import 'package:localsend_app/provider/selection/selected_receiving_files_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/widget/fill_or_scroll.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:mockito/mockito.dart';
import 'package:refena_flutter/refena_flutter.dart';

import '../mocks.mocks.dart';

class _Settings extends Fake implements SettingsState {
  @override
  ColorMode get colorMode => ColorMode.lotus;
}

class _SettingsService extends SettingsService {
  _SettingsService(super.persistence);

  @override
  SettingsState init() => _Settings();
}

class _Selected extends SelectedReceivingFilesNotifier {
  @override
  Map<String, String> init() => {'1': 'a.txt'};
}

const _sender = Device(
  signalingId: null,
  ip: '192.168.1.2',
  version: '2.0',
  port: 53420,
  https: true,
  fingerprint: 'x',
  alias: 'Chuối Dễ Thương Nhỏ Xinh',
  deviceModel: 'Windows',
  deviceType: DeviceType.desktop,
  download: false,
  channels: [],
);

void main() {
  for (final scale in [1.0, 2.0, 3.0]) {
    for (final message in [null, 'Xem https://example.com/ nhé']) {
      testWidgets('hỏi nhận ${message == null ? 'tệp' : 'tin nhắn'}, cỡ chữ x$scale', (tester) async {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.vi));
        final vm = ViewProvider(
          (ref) => ReceivePageVm(
            status: SessionStatus.waiting,
            sender: _sender,
            senderName: _sender.alias,
            showSenderInfo: true,
            files: [const FileDto(id: '1', fileName: 'a.txt', size: 1, fileType: FileType.text, hash: null, preview: null, metadata: null)],
            message: message,
            onAccept: () {},
            onDecline: () {},
            onClose: () {},
          ),
        );
        await tester.pumpWidget(
          RefenaScope(
            overrides: [
              settingsProvider.overrideWithNotifier((ref) => _SettingsService(MockPersistenceService())),
              selectedReceivingFilesProvider.overrideWithNotifier((ref) => _Selected()),
            ],
            child: TranslationProvider(
              child: MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: ReceivePage(vm),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        for (final label in message == null ? [t.general.accept, t.general.decline] : [t.general.close]) {
          final r = tester.getRect(find.text(label));
          expect(r.left >= 0 && r.right <= 375 && r.bottom <= 667, isTrue, reason: '$label: $r');
        }
      });
    }
  }

  testWidgets('FillOrScroll: đủ chỗ thì dàn đều hết chiều cao, thiếu chỗ thì cuộn', (tester) async {
    Future<void> pump(double height) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            height: 300,
            child: FillOrScroll(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(key: const Key('tren'), height: height, width: 10),
                  SizedBox(key: const Key('duoi'), height: height, width: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await pump(100);
    final khung = tester.getRect(find.byType(FillOrScroll));
    expect(tester.getRect(find.byKey(const Key('tren'))).top, khung.top);
    expect(tester.getRect(find.byKey(const Key('duoi'))).bottom, khung.bottom);
    await pump(200);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byKey(const Key('duoi'))).bottom, khung.top + 400);
  });
}
