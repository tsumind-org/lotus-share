// Chạy app thật và cho tools/thu_ios_gia_lap.py điều khiển qua tệp, để CI thử gửi/nhận trên máy giả lập iOS.
// Chỉ dựng bằng `flutter build ios --simulator -t thu/gui_nhan.dart`; không nằm trong bản phát hành.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:localsend_app/main.dart' as app;
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/pages/home_page_controller.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/provider/network/scan_facade.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/selection/selected_sending_files_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/util/native/cross_file_converters.dart';
import 'package:path_provider/path_provider.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

/// Mỗi lệnh là một dòng trong `lenh`; làm xong ghi kết quả vào `xong` rồi xoá `lenh`.
Future<void> main(List<String> args) async {
  final goc = Platform.environment['LOTUS_THU'] ?? '${(await _thuVien()).path}/thu';
  final loi = File('$goc/loi');

  await app.main(args);

  // Tràn khung và lỗi dựng giao diện chỉ hiện ở console, phép thử phải thấy được.
  final cu = FlutterError.onError;
  FlutterError.onError = (chiTiet) {
    loi.writeAsStringSync('${chiTiet.exceptionAsString()}\n${chiTiet.context ?? ''}\n', mode: FileMode.append, flush: true);
    cu?.call(chiTiet);
  };

  final lenh = File('$goc/lenh');
  final xong = File('$goc/xong');
  while (true) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!lenh.existsSync()) {
      continue;
    }
    final dong = lenh.readAsStringSync().trim();
    if (dong.isEmpty) {
      continue;
    }
    String ketQua;
    try {
      ketQua = await _lam(dong, goc);
    } catch (e, s) {
      ketQua = 'LOI $e\n$s';
    }
    // Đổi tên sau khi ghi xong để bên kia không đọc phải tệp dở.
    File('$goc/xong.tam').writeAsStringSync(ketQua, flush: true);
    lenh.deleteSync();
    File('$goc/xong.tam').renameSync(xong.path);
  }
}

Future<Directory> _thuVien() {
  WidgetsFlutterBinding.ensureInitialized();
  return getLibraryDirectory();
}

Future<String> _lam(String dong, String goc) async {
  final [ten, ...phan] = dong.split(' ');
  final ref = Routerino.context.ref;
  switch (ten) {
    case 'san-sang':
      if (ref.read(serverProvider) == null) {
        throw StateError('máy chủ chưa chạy');
      }
      await ref.notifier(settingsProvider).setQuickSave(true);
      return 'OK';
    case 'tab':
      Routerino.context.popUntilRoot();
      ref.redux(homePageControllerProvider).dispatch(ChangeTabAction(HomeTab.values.byName(phan.single)));
      return 'OK';
    case 'gui':
      final tenMay = phan.join(' ');
      final han = DateTime.now().add(const Duration(seconds: 90));
      while (true) {
        final may = ref.read(nearbyDevicesProvider).devices.values.where((d) => d.alias == tenMay).firstOrNull;
        if (may == null) {
          if (DateTime.now().isAfter(han)) {
            throw StateError('không tìm thấy máy "$tenMay"');
          }
          unawaited(ref.global.dispatchAsync(StartSmartScan()));
          await Future<void>.delayed(const Duration(seconds: 3));
          continue;
        }
        await ref
            .redux(selectedSendingFilesProvider)
            .dispatchAsync(AddFilesAction(files: [File('$goc/Tệp gửi đi.bin')], converter: CrossFileConverters.convertFile));
        await ref.notifier(sendProvider).startSession(target: may, files: ref.read(selectedSendingFilesProvider), background: false);
        return 'OK';
      }
    default:
      throw ArgumentError(dong);
  }
}
