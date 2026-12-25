import 'dart:io';

import 'package:localsend_app/util/update_check.dart';
import 'package:test/test.dart';

/// Huy hiệu "bản cũ" (APP_INTEGRITY.md 2.6, `update_gate.badge.test`). Lõi Rust đếm số bản chậm (`versions_tests.rs`: `dem_so_ban_cham`).
void main() {
  test('chậm 0 bản ⇒ không huy hiệu, 1 ⇒ vàng, từ 2 ⇒ đỏ', () {
    expect(updateBadgeLevel(0), UpdateBadgeLevel.none);
    expect(updateBadgeLevel(1), UpdateBadgeLevel.warning);
    expect(updateBadgeLevel(2), UpdateBadgeLevel.critical);
    expect(updateBadgeLevel(9), UpdateBadgeLevel.critical);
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
