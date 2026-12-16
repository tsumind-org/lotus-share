import 'package:localsend_app/util/update_check.dart';
import 'package:refena_flutter/refena_flutter.dart';

/// lotus-share: mức huy hiệu "bản cũ" tính ở lượt kiểm phiên bản khi mở ứng dụng (APP_INTEGRITY.md 2.6). Không thêm lượt mạng.
final updateBadgeProvider = StateProvider<UpdateBadgeLevel>((ref) {
  return UpdateBadgeLevel.none;
}, debugLabel: 'updateBadgeProvider');
