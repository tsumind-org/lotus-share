import 'dart:ui';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/provider/update_badge_provider.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/native/tray_helper.dart';
import 'package:localsend_app/util/update_check.dart';
import 'package:logging/logging.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:windows_taskbar/windows_taskbar.dart';

final _logger = Logger('UpdateBadge');

/// lotus-share: huy hiệu "bản cũ" chấm than vàng/đỏ (APP_INTEGRITY.md 2.6). Tài sản trong `app/assets/badge/` lấy từ bộ
/// biểu tượng chung của bộ quy ước (`tools/gen_update_badge.sh`) - không vẽ bản riêng.
///
/// Nơi hiện: trong ứng dụng (góc dưới phải logo ở Cài đặt), Windows: biểu tượng khay (bản đã ghép) + nút thanh tác vụ
/// (`SetOverlayIcon`). Biểu tượng launcher Android / Start menu / lối tắt là tĩnh ⇒ không áp. Ứng dụng không gửi thông
/// báo hệ điều hành về bản mới ⇒ không có ảnh lớn thông báo.
const _dir = 'assets/badge';

String _suffix(UpdateBadgeLevel level, {required bool highContrast}) =>
    '${level == UpdateBadgeLevel.critical ? 'critical' : 'warning'}${highContrast ? '-hc' : ''}';

/// PNG 64 px của huy hiệu, `null` khi không có huy hiệu.
String? updateBadgeImage(UpdateBadgeLevel level, {required bool highContrast}) =>
    level == UpdateBadgeLevel.none ? null : '$_dir/badge-update-${_suffix(level, highContrast: highContrast)}-64.png';

/// `.ico` overlay thanh tác vụ Windows.
String? updateBadgeOverlayIcon(UpdateBadgeLevel level, {required bool highContrast}) =>
    level == UpdateBadgeLevel.none ? null : '$_dir/badge-update-${_suffix(level, highContrast: highContrast)}.ico';

/// `.ico` biểu tượng khay Windows đã ghép huy hiệu.
String? updateBadgeTrayIcon(UpdateBadgeLevel level, {required bool highContrast}) =>
    level == UpdateBadgeLevel.none ? null : '$_dir/tray-${_suffix(level, highContrast: highContrast)}.ico';

/// Nhãn trợ năng bắt buộc (tooltip, Semantics, chuỗi mô tả overlay).
String? updateBadgeLabel(UpdateBadgeLevel level) => switch (level) {
  UpdateBadgeLevel.none => null,
  UpdateBadgeLevel.warning => t.lotus.updateBadge.warning,
  UpdateBadgeLevel.critical => t.lotus.updateBadge.critical,
};

/// Ghi mức huy hiệu và vẽ ở khay + thanh tác vụ Windows. `none` gỡ huy hiệu (sau khi cập nhật).
Future<void> applyUpdateBadge(Ref ref, UpdateBadgeLevel level) async {
  ref.notifier(updateBadgeProvider).setState((_) => level);
  await _drawWindowsBadge(level);
}

/// Vẽ lại huy hiệu ở khay + thanh tác vụ theo mức đã lưu. Gọi sau khi cửa sổ hiện lại (từ khay, sau `--hidden`):
/// `SetOverlayIcon` thất bại khi cửa sổ đang ẩn và nút thanh tác vụ dựng lại thì mất overlay. Cũng nhận chế độ tương phản
/// cao mới đổi.
Future<void> redrawWindowsUpdateBadge() async {
  if (!checkPlatform([TargetPlatform.windows])) {
    return;
  }
  try {
    await _drawWindowsBadge(RefenaScope.defaultRef.read(updateBadgeProvider));
  } catch (e) {
    _logger.warning('Failed to redraw update badge', e);
  }
}

Future<void> _drawWindowsBadge(UpdateBadgeLevel level) async {
  if (!checkPlatform([TargetPlatform.windows])) {
    return;
  }
  final highContrast = PlatformDispatcher.instance.accessibilityFeatures.highContrast;
  final label = updateBadgeLabel(level);
  setTrayUpdateBadge(
    asset: updateBadgeTrayIcon(level, highContrast: highContrast),
    tooltip: label,
  );
  try {
    final overlay = updateBadgeOverlayIcon(level, highContrast: highContrast);
    if (overlay == null) {
      await WindowsTaskbar.resetOverlayIcon();
    } else {
      await WindowsTaskbar.setOverlayIcon(ThumbnailToolbarAssetIcon(overlay), tooltip: label ?? '');
    }
  } catch (e) {
    _logger.warning('Failed to set taskbar overlay', e);
  }
}

/// Đặt huy hiệu ở góc dưới phải [child] (logo) theo [updateBadgeProvider].
class UpdateBadgeOverlay extends StatelessWidget {
  final Widget child;

  /// Cạnh huy hiệu (logo 200 px ⇒ 64 px, khoảng 1/3).
  final double size;

  const UpdateBadgeOverlay({required this.child, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final level = context.ref.watch(updateBadgeProvider);
    final image = updateBadgeImage(level, highContrast: MediaQuery.highContrastOf(context));
    if (image == null) {
      return child;
    }
    final label = updateBadgeLabel(level)!;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: 0,
          bottom: 0,
          child: Tooltip(
            message: label,
            child: Semantics(
              label: label,
              image: true,
              child: Image.asset(image, width: size, height: size, excludeFromSemantics: true),
            ),
          ),
        ),
      ],
    );
  }
}
