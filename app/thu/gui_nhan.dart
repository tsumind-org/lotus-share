// Chạy app thật và cho tools/thu_ios_gia_lap.py điều khiển qua tệp, để CI thử gửi/nhận trên máy giả lập iOS.
// Chỉ dựng bằng `flutter build ios --simulator -t thu/gui_nhan.dart`; không nằm trong bản phát hành.
import 'dart:async';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/main.dart' as app;
import 'package:localsend_app/pages/about/about_page.dart';
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/pages/home_page_controller.dart';
import 'package:localsend_app/pages/receive_history_page.dart';
import 'package:localsend_app/pages/troubleshoot_page.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/provider/network/scan_facade.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/selection/selected_sending_files_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/util/native/cross_file_converters.dart';
import 'package:localsend_app/util/native/ios_channel.dart';
import 'package:localsend_app/widget/dialogs/local_network_dialog.dart';
import 'package:localsend_app/widget/dialogs/update_dialog.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:path_provider/path_provider.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

/// Mỗi lệnh là một dòng trong `lenh`; làm xong ghi kết quả vào `xong` rồi xoá `lenh`.
Future<void> main(List<String> args) async {
  final goc = Platform.environment['LOTUS_THU'] ?? '${(await _thuVien()).path}/thu';
  final loi = File('$goc/loi');

  // Tràn khung và lỗi dựng giao diện chỉ hiện ở console, phép thử phải thấy được. Gắn trước khi mở app để thấy cả lỗi lúc khởi động.
  final cu = FlutterError.onError;
  FlutterError.onError = (chiTiet) {
    loi.writeAsStringSync(
      '${chiTiet.exceptionAsString()}\n${chiTiet.context ?? ''}\n${chiTiet.stack.toString().split('\n').take(6).join('\n')}\n',
      mode: FileMode.append,
      flush: true,
    );
    cu?.call(chiTiet);
  };

  final ghiLoi = FlutterError.onError;

  await app.main(args);
  if (FlutterError.onError != ghiLoi) {
    throw StateError('app thay FlutterError.onError: phép thử không thấy lỗi giao diện nữa');
  }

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
    case 'trang':
      final context = Routerino.context;
      context.popUntilRoot();
      switch (phan.single) {
        case 'lich-su':
          unawaited(context.push(() => const ReceiveHistoryPage()));
        case 'gioi-thieu':
          unawaited(context.push(() => const AboutPage()));
        case 'khac-phuc':
          unawaited(context.push(() => const TroubleshootPage()));
        case 'nhac-cap-nhat':
          unawaited(
            showDialog<void>(
              context: context,
              builder: (_) => const UpdateReminderDialog(current: '26.12.2701', latest: '27.1.0501'),
            ),
          );
        case 'chan-mang':
          unawaited(context.pushBottomSheet(() => const LocalNetworkDialog()));
        default:
          throw ArgumentError(dong);
      }
      return 'OK';
    case 'cuon':
      // Trả "OK HET" khi đã tới cuối trang.
      final cuon = _khungCuon();
      if (cuon == null) {
        return 'OK HET';
      }
      cuon.jumpTo((cuon.pixels + cuon.viewportDimension * 0.85).clamp(0, cuon.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
      return cuon.pixels >= cuon.maxScrollExtent ? 'OK HET' : 'OK';
    case 'luu-nhanh':
      await ref.notifier(settingsProvider).setQuickSave(phan.single == 'bat');
      return 'OK';
    case 'dang-hoi':
      return ref.read(serverProvider)?.session?.status == SessionStatus.waiting ? 'OK CO' : 'OK CHUA';
    case 'tu-choi':
      ref.notifier(serverProvider).declineFileRequest();
      return 'OK';
    case 'quyen-mang':
      return 'OK ${await isLocalNetworkDeniedIOS()}';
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

/// Khung cuộn dọc cao nhất của trang đang hiện trên cùng.
ScrollPosition? _khungCuon() {
  ScrollPosition? tim;
  void duyet(Element e) {
    if (e is StatefulElement && e.state is ScrollableState) {
      final viTri = (e.state as ScrollableState).position;
      final hien = ModalRoute.of(e)?.isCurrent ?? false;
      if (hien && TickerMode.valuesOf(e).enabled && viTri.axis == Axis.vertical && viTri.hasContentDimensions && viTri.maxScrollExtent > 0) {
        if (tim == null || viTri.viewportDimension > tim!.viewportDimension) {
          tim = viTri;
        }
      }
    }
    e.visitChildren(duyet);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(duyet);
  return tim;
}
