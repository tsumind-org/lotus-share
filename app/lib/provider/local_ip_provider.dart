import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:localsend_app/model/state/network_state.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/network_change_detector.dart';
import 'package:localsend_isolates/util/network_interfaces.dart';
import 'package:logging/logging.dart';
import 'package:network_info_plus/network_info_plus.dart' as plugin;
import 'package:refena_flutter/refena_flutter.dart';

final _logger = Logger('NetworkInfo');

final localIpProvider = ReduxProvider<LocalIpService, NetworkState>((ref) {
  return LocalIpService(
    ref.notifier(settingsProvider),
  );
});

StreamSubscription? _subscription;

class LocalIpService extends ReduxNotifier<NetworkState> {
  final SettingsService _settingsService;

  LocalIpService(this._settingsService);

  /// lotus-share (LS1-B): so danh sách card mạng định kỳ trên mọi nền tảng (kể cả Windows, nơi trước đây không có
  /// nguồn sự kiện nào) - đổi Wi-Fi => lấy lại IP.
  late final NetworkChangeDetector _detector = NetworkChangeDetector(
    onChanged: () => unawaited(redux.dispatchAsync(FetchLocalIpAction())),
  );

  /// lotus-share (LS1-B): gọi khi tập IP cục bộ đổi sau lần lấy đầu (đổi Wi-Fi, cắm cáp, thức dậy ở mạng khác).
  /// `postInit` gắn hàm bind lại multicast + xoá thiết bị mạng cũ + quét lại.
  void Function(List<String> previous, List<String> next)? onNetworkChanged;

  @override
  NetworkState init() {
    return const NetworkState(
      localIps: [],
      initialized: false,
    );
  }

  @override
  get initialAction => InitLocalIpAction();
}

/// Fetches the local IP address and registers a listener to update the IP address
class InitLocalIpAction extends ReduxAction<LocalIpService, NetworkState> {
  @override
  NetworkState reduce() {
    if (!kIsWeb) {
      // ignore: discarded_futures
      _subscription?.cancel();

      // lotus-share (LS1-B): Windows trước đây không nghe gì (nhánh rỗng) => giữ IP mạng cũ đến khi khởi động lại.
      // connectivity_plus chỉ là gợi ý (Wi-Fi -> Wi-Fi có thể không phát sự kiện); bộ dò so card mạng là nguồn chính.
      if (!checkPlatform([TargetPlatform.windows])) {
        _subscription = Connectivity().onConnectivityChanged.listen((_) => notifier._detector.hint());
      }
      // ignore: discarded_futures
      notifier._detector.start();
    }

    return state;
  }

  @override
  void after() {
    // ignore: discarded_futures
    dispatchAsync(FetchLocalIpAction());
  }
}

class FetchLocalIpAction extends AsyncReduxAction<LocalIpService, NetworkState> {
  late NetworkState _previous;

  @override
  Future<NetworkState> reduce() async {
    _previous = state;
    return NetworkState(
      localIps: await _getIp(
        whitelist: notifier._settingsService.state.networkWhitelist,
        blacklist: notifier._settingsService.state.networkBlacklist,
      ),
      initialized: true,
    );
  }

  @override
  void after() {
    if (hasNetworkChanged(_previous, state)) {
      _logger.info('Network changed: ${_previous.localIps} -> ${state.localIps}');
      notifier.onNetworkChanged?.call(_previous.localIps, state.localIps);
    }
  }
}

/// lotus-share (LS1-B): `true` khi tập IP đổi so với lần lấy trước (bỏ qua lần lấy đầu và thứ tự).
bool hasNetworkChanged(NetworkState previous, NetworkState next) {
  return previous.initialized && !const SetEquality<String>().equals(previous.localIps.toSet(), next.localIps.toSet());
}

Future<List<String>> _getIp({
  required List<String>? whitelist,
  required List<String>? blacklist,
}) async {
  final info = plugin.NetworkInfo();
  String? ip;
  try {
    ip = await info.getWifiIP();
  } catch (e) {
    _logger.warning('Failed to get wifi IP', e);
  }

  final allInterfaces = await getNetworkInterfaces(whitelist: null, blacklist: null);
  bool ignored(List<String> addresses) => isNetworkIgnoredRaw(networkWhitelist: whitelist, networkBlacklist: blacklist, interface: addresses);
  List<String> addressesOf(NetworkInterface interface) => interface.addresses.map((a) => a.address).toList();
  final interfaces = allInterfaces.where((interface) => !ignored(addressesOf(interface))).toList();
  final nativeResult = interfaces
      .map((interface) => interface.addresses.map((a) => a.address).toList())
      .expand((ip) => ip)
      .where((ip) => !ip.contains(':')) // ignore IPv6 for now
      .toList();

  // lotus-share: card mạng ảo/VPN (WSL, Hyper-V, VirtualBox, Docker, Tailscale...) xếp cuối, để 3 mạng
  // được quét HTTP (StartSmartScan.maxInterfaces) là mạng LAN thật mà điện thoại đang dùng.
  final virtualIps = {
    for (final interface in interfaces)
      if (isVirtualInterfaceName(interface.name))
        for (final a in interface.addresses) a.address,
  };

  final addresses = rankIpAddresses(
    nativeResult,
    allowedWifiIp(ip, allInterfaces.map(addressesOf).toList(), ignored: ignored),
    virtualIps: virtualIps,
  );
  _logger.info('Network state: $addresses');
  return addresses;
}

/// lotus-share: the Wi-Fi address comes from another library that knows nothing about the network filter; without this
/// check a blocked network would be shown and scanned anyway. The filter judges the whole interface; an address missing
/// from [interfaces] (all of them, unfiltered) is judged by itself.
String? allowedWifiIp(String? wifiIp, List<List<String>> interfaces, {required bool Function(List<String> addresses) ignored}) {
  if (wifiIp == null) {
    return null;
  }
  final interface = interfaces.firstWhere((addresses) => addresses.contains(wifiIp), orElse: () => [wifiIp]);
  return ignored(interface) ? null : wifiIp;
}

List<String> rankIpAddresses(List<String> nativeResult, String? thirdPartyResult, {Set<String> virtualIps = const {}}) {
  if (thirdPartyResult == null) {
    // only take the list
    return nativeResult._rankIpAddresses(null, virtualIps);
  } else if (nativeResult.isEmpty) {
    // only take the first IP from third party library
    return [thirdPartyResult];
  } else if (thirdPartyResult.endsWith('.1')) {
    // merge
    return {thirdPartyResult, ...nativeResult}.toList()._rankIpAddresses(null, virtualIps);
  } else {
    // merge but prefer result from third party library
    return {thirdPartyResult, ...nativeResult}.toList()._rankIpAddresses(thirdPartyResult, virtualIps);
  }
}

// lotus-share: tên card mạng ảo/VPN thường gặp (Windows, Linux, macOS). So khớp không phân biệt hoa thường.
final _virtualNamePrefix = RegExp(
  r'^(docker|br-|veth|virbr|vmnet|vboxnet|lxcbr|lxdbr|cni|flannel|podman|tun|tap|wg|utun|ppp|zt|tailscale|ham|awdl|llw|anpi)',
  caseSensitive: false,
);
final _virtualNameContains = RegExp(
  r'(vethernet|hyper-v|wsl|virtualbox|vmware|hamachi|radmin|zerotier|tailscale|wireguard|openvpn|nordlynx|vpn|bluetooth|npcap|loopback|pseudo)',
  caseSensitive: false,
);

/// lotus-share: `true` khi tên card mạng là card ảo/VPN/Bluetooth - điện thoại gần như không bao giờ nằm ở mạng đó.
bool isVirtualInterfaceName(String name) => _virtualNamePrefix.hasMatch(name) || _virtualNameContains.hasMatch(name);

/// lotus-share: dải địa chỉ của VPN/mạng ảo phổ biến: CGNAT/Tailscale 100.64.0.0/10, Hamachi 25.0.0.0/8,
/// Radmin 26.0.0.0/8, link-local 169.254.0.0/16 (không có DHCP).
bool isLikelyVirtualIp(String ip) {
  final parts = ip.split('.').map(int.tryParse).toList();
  if (parts.length != 4 || parts.any((p) => p == null)) {
    return false;
  }
  final a = parts[0]!;
  final b = parts[1]!;
  return (a == 100 && b >= 64 && b <= 127) || a == 25 || a == 26 || (a == 169 && b == 254);
}

/// Sorts Ip addresses with first being the most likely primary local address
/// Currently,
/// - sorts ending with ".1" last
/// - primary is always first
/// - lotus-share: virtual/VPN addresses after everything else
extension ListIpExt on List<String> {
  List<String> _rankIpAddresses(String? primary, Set<String> virtualIps) {
    int score(String ip) {
      if (ip == primary) {
        return 10;
      }
      if (virtualIps.contains(ip) || isLikelyVirtualIp(ip)) {
        return -1;
      }
      return ip.endsWith('.1') ? 0 : 1;
    }

    return sorted((a, b) => score(b).compareTo(score(a)));
  }
}
