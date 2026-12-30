import 'dart:async';

import 'package:localsend_app/provider/app_lock_provider.dart';
import 'package:localsend_app/provider/favorites_provider.dart';
import 'package:localsend_app/provider/local_ip_provider.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_isolates/isolate.dart';
import 'package:logging/logging.dart';
import 'package:refena_flutter/refena_flutter.dart';

final _logger = Logger('ScanFacade');

/// Discovers devices in stages, cheapest first: multicast announcement and
/// favorite probes right away, http-based discovery on the subnets after 1 second
/// (lotus-share: always, so devices that multicast misses are still found).
class StartSmartScan extends AsyncGlobalAction {
  /// Maximum number of interfaces to scan.
  /// If there are more interfaces, the first ones will be used or the user needs to select one.
  static const maxInterfaces = 3;

  @override
  Future<void> reduce() async {
    if (ref.read(appLockProvider)) {
      return;
    }
    // lotus-share: files shared from another app open the send tab before the first address lookup has finished.
    // Scanning without addresses finds nobody where multicast is blocked, and that first lookup triggers no new scan.
    if (!ref.read(localIpProvider).initialized) {
      await ref.redux(localIpProvider).dispatchAsync(FetchLocalIpAction());
    }

    final favorites = ref.read(favoritesProvider);
    final settings = ref.read(settingsProvider);
    final networkInterfaces = ref.read(localIpProvider).localIps.take(maxInterfaces).toList();

    await ref
        .redux(nearbyDevicesProvider)
        .dispatchAsync(
          StartStagedScan(
            favorites: favorites,
            interfaces: networkInterfaces,
            port: settings.port,
            https: settings.https,
            grace: const Duration(seconds: 1),
          ),
        );
  }
}

/// HTTP based discovery on a fixed set of subnets.
class StartLegacySubnetScan extends AsyncGlobalAction {
  final List<String> subnets;

  StartLegacySubnetScan({
    required this.subnets,
  });

  @override
  Future<void> reduce() async {
    if (ref.read(appLockProvider)) {
      return;
    }
    final settings = ref.read(settingsProvider);
    final port = settings.port;
    final https = settings.https;

    // send announcement in parallel
    ref.redux(nearbyDevicesProvider).dispatch(StartMulticastScan());

    await Future.wait<void>([
      for (final subnet in subnets) ref.redux(nearbyDevicesProvider).dispatchAsync(StartLegacyScan(port: port, localIp: subnet, https: https)),
    ]);
  }
}

/// lotus-share (LS1-B): phản ứng khi tập IP cục bộ đổi (đổi Wi-Fi, cắm cáp, thức dậy ở mạng khác) - không cần
/// khởi động lại app:
/// 1. bind lại socket multicast trên tập card mới (khởi động lại discovery; lúc khởi động discovery phát chuỗi
///    thông báo 100 ms / 500 ms / 2 s nên máy kia trả lời `register`);
/// 2. bỏ thiết bị ở mạng con cũ;
/// 3. quét HTTP các mạng con mới.
/// Nút Làm mới ở màn Gửi chạy cùng luồng ([rebind] = true).
class NetworkChangedAction extends AsyncGlobalAction {
  final List<String> localIps;

  /// `false` khi chỉ cần quét lại (socket vẫn đúng mạng).
  final bool rebind;

  NetworkChangedAction({required this.localIps, this.rebind = true});

  @override
  Future<void> reduce() async {
    if (ref.read(appLockProvider)) {
      return;
    }
    if (rebind) {
      try {
        ref.redux(parentIsolateProvider).dispatch(IsolateDiscoveryRestartAction());
      } catch (e) {
        _logger.warning('Could not restart discovery after network change', e);
      }
    }
    ref.redux(nearbyDevicesProvider).dispatch(RemoveDevicesOutsideSubnetsAction(localIps));
    await dispatchAsync(StartSmartScan());
  }
}
