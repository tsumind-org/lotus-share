// lotus-share (LS1-B): đổi Wi-Fi khi app đang mở => phát hiện trên mọi nền tảng, bỏ thiết bị mạng cũ.
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/model/state/network_state.dart';
import 'package:localsend_app/provider/local_ip_provider.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/util/network_change_detector.dart';

void main() {
  group('NetworkChangeDetector', () {
    testWidgets('mốc đầu không phát; đổi chữ ký => phát đúng một lần sau debounce', (tester) async {
      var signature = 'wlan0|192.168.1.5';
      var changes = 0;
      final detector = NetworkChangeDetector(
        onChanged: () => changes++,
        readSignature: () async => signature,
      );
      await detector.start();
      await tester.pump(const Duration(seconds: 10));
      expect(changes, 0);

      // Đổi sang Wi-Fi khác: card mất IP cũ rồi nhận IP mới trong vài giây - gom thành một sự kiện.
      signature = 'wlan0|10.0.0.7';
      await tester.pump(const Duration(milliseconds: 500));
      signature = 'wlan0|10.0.0.7,wlan0|10.0.0.8';
      detector.hint();
      await tester.pump(const Duration(milliseconds: 100));
      expect(changes, 0, reason: 'chưa hết debounce');
      await tester.pump(const Duration(seconds: 2));
      expect(changes, 1);

      await tester.pump(const Duration(seconds: 20));
      expect(changes, 1, reason: 'mạng ổn định thì không phát thêm');
      detector.stop();
    });

    testWidgets('hint kiểm ngay, không chờ chu kỳ', (tester) async {
      var signature = 'a';
      var changes = 0;
      final detector = NetworkChangeDetector(
        onChanged: () => changes++,
        readSignature: () async => signature,
        pollInterval: const Duration(minutes: 5),
      );
      await detector.start();
      signature = 'b';
      detector.hint();
      await tester.pump(const Duration(seconds: 2));
      expect(changes, 1);
      detector.stop();
    });

    testWidgets('stop huỷ hẹn giờ, không phát sau khi dừng; đọc lỗi bị bỏ qua', (tester) async {
      var signature = 'a';
      var fail = false;
      var changes = 0;
      final detector = NetworkChangeDetector(
        onChanged: () => changes++,
        readSignature: () async => fail ? throw Exception('x') : signature,
      );
      await detector.start();
      fail = true;
      await tester.pump(const Duration(seconds: 5));
      fail = false;
      signature = 'b';
      detector.hint();
      await tester.pump(const Duration(milliseconds: 10));
      detector.stop();
      expect(detector.running, isFalse);
      await tester.pump(const Duration(seconds: 10));
      expect(changes, 0);
    });

    test('chữ ký không phụ thuộc thứ tự, bỏ trùng', () {
      expect(interfaceSignature(['b', 'a', 'a']), interfaceSignature(['a', 'b']));
      expect(interfaceSignature(['a']), isNot(interfaceSignature(['b'])));
    });
  });

  group('hasNetworkChanged', () {
    const empty = NetworkState(localIps: [], initialized: false);
    const home = NetworkState(localIps: ['192.168.1.5'], initialized: true);
    const office = NetworkState(localIps: ['10.0.0.7'], initialized: true);

    test('lần lấy đầu không tính là đổi mạng', () => expect(hasNetworkChanged(empty, home), isFalse));
    test('đổi Wi-Fi => đổi mạng', () => expect(hasNetworkChanged(home, office), isTrue));
    test('cùng tập IP khác thứ tự => không đổi', () {
      expect(
        hasNetworkChanged(
          const NetworkState(localIps: ['a', 'b'], initialized: true),
          const NetworkState(localIps: ['b', 'a'], initialized: true),
        ),
        isFalse,
      );
    });
  });

  group('isReachableSubnet', () {
    test('giữ thiết bị cùng /24 với IP mới', () => expect(isReachableSubnet('10.0.0.9', ['10.0.0.7']), isTrue));
    test('bỏ thiết bị ở mạng con cũ', () => expect(isReachableSubnet('192.168.1.9', ['10.0.0.7']), isFalse));
    test('giữ IPv6 và thiết bị không có IP', () {
      expect(isReachableSubnet('fe80::1', ['10.0.0.7']), isTrue);
      expect(isReachableSubnet(null, ['10.0.0.7']), isTrue);
    });
  });
}
