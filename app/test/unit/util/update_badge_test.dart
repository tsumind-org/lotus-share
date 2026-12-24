import 'dart:convert';
import 'dart:io';

import 'package:localsend_app/util/update_check.dart';
import 'package:test/test.dart';

/// Huy hiệu "bản cũ" (APP_INTEGRITY.md 2.6, `update_gate.badge.test`): k = 0 không huy hiệu, k = 1 vàng, k >= 2 đỏ, thiếu
/// danh sách bản gần đây ⇒ vàng. Nguồn hiện tại là `phien-ban-v2.json` (cơ chế chuyển tiếp, chưa ký - `legacy_mechanism`);
/// trường `ganDay` tương đương `recent` của bản kê chung.
void main() {
  UpdateManifest manifest({int latest = 26121501, List<int>? recent}) => UpdateManifest.tryParse(
    jsonEncode({
      'schema': 1,
      'phienBan': '26.12.1501',
      'moiNhat': latest,
      'toiThieu': 65,
      'ganDay': ?recent,
    }),
  )!;

  const recent = [26121501, 26120101, 26112501];

  group('updateBadgeLevel', () {
    test('k = 0: đang là bản mới nhất ⇒ không huy hiệu', () {
      expect(updateBadgeLevel(currentBuild: 26121501, manifest: manifest(recent: recent)), UpdateBadgeLevel.none);
    });

    test('k = 1 ⇒ vàng', () {
      expect(updateBadgeLevel(currentBuild: 26120101, manifest: manifest(recent: recent)), UpdateBadgeLevel.warning);
      // Bản giữa hai bản phát hành (bản tự build) vẫn chỉ chậm một bản.
      expect(updateBadgeLevel(currentBuild: 26120500, manifest: manifest(recent: recent)), UpdateBadgeLevel.warning);
    });

    test('k >= 2 ⇒ đỏ', () {
      expect(updateBadgeLevel(currentBuild: 26112501, manifest: manifest(recent: recent)), UpdateBadgeLevel.critical);
      expect(updateBadgeLevel(currentBuild: 26111901, manifest: manifest(recent: recent)), UpdateBadgeLevel.critical);
    });

    test('thiếu ganDay mà đang cũ ⇒ vàng (không đoán số bản từ hiệu số build)', () {
      expect(updateBadgeLevel(currentBuild: 26010101, manifest: manifest()), UpdateBadgeLevel.warning);
      expect(updateBadgeLevel(currentBuild: 26121501, manifest: manifest()), UpdateBadgeLevel.none);
    });

    test('không biết bản đang chạy hoặc không đọc được tệp ⇒ không huy hiệu', () {
      expect(updateBadgeLevel(currentBuild: null, manifest: manifest(recent: recent)), UpdateBadgeLevel.none);
      expect(updateBadgeLevel(currentBuild: 26010101, manifest: null), UpdateBadgeLevel.none);
    });
  });

  group('ganDay', () {
    test('đọc danh sách hợp lệ', () {
      expect(manifest(recent: recent).recentBuilds, recent);
    });

    test('sai thì bỏ qua trường (không bỏ cả tệp) ⇒ lùi về vàng', () {
      for (final bad in <Object>[
        <int>[],
        [26120101, 26121501], // tăng dần
        [26121501, 26121501], // trùng
        [26120101], // phần tử đầu khác moiNhat
        [26121501, '26120101'],
        [26121501, 0],
        List.generate(11, (i) => 26121501 - i),
        'abc',
      ]) {
        final m = UpdateManifest.tryParse(
          jsonEncode({'schema': 1, 'phienBan': '26.12.1501', 'moiNhat': 26121501, 'toiThieu': 65, 'ganDay': bad}),
        );
        expect(m, isNotNull, reason: '$bad');
        expect(m!.recentBuilds, isNull, reason: '$bad');
        expect(updateBadgeLevel(currentBuild: 26010101, manifest: m), UpdateBadgeLevel.warning, reason: '$bad');
      }
    });

    test('tệp đang phát hành đọc được và ganDay (nếu có) hợp lệ', () {
      final body = File('../website/public/phien-ban-v2.json').readAsStringSync();
      final m = UpdateManifest.tryParse(body)!;
      if ((jsonDecode(body) as Map).containsKey('ganDay')) {
        expect(m.recentBuilds, isNotNull);
      }
    });
  });

  group('tài sản huy hiệu', () {
    test('đủ tệp lấy từ bộ biểu tượng chung, trùng byte với bộ quy ước', () {
      for (final level in ['warning', 'critical', 'warning-hc', 'critical-hc']) {
        for (final (app, kit) in [
          ('badge-update-$level.ico', 'ico/badge-update-$level.ico'),
          ('badge-update-$level-64.png', 'png/badge-update-$level-64.png'),
        ]) {
          expect(
            File('assets/badge/$app').readAsBytesSync(),
            File('../.standards/templates/update-badge/$kit').readAsBytesSync(),
            reason: app,
          );
        }
        expect(File('assets/badge/tray-$level.ico').existsSync(), isTrue, reason: 'tray-$level.ico');
      }
    });
  });
}
