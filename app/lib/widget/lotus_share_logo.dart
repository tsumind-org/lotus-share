// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/config/fork_config.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/gen/assets.gen.dart';
import 'package:localsend_app/util/native/update_badge.dart';

class LotusShareLogo extends StatelessWidget {
  final bool withText;

  /// lotus-share: hiện huy hiệu "bản cũ" ở góc dưới phải logo (APP_INTEGRITY.md 2.6) - Cài đặt, Giới thiệu.
  final bool updateBadge;

  const LotusShareLogo({required this.withText, this.updateBadge = false});

  @override
  Widget build(BuildContext context) {
    // lotus-share: dấu hiệu TsuMIND giữ nguyên màu (BRAND_ASSETS mục 8 cấm đổi màu), không tô màu chủ đạo như logo gốc.
    final image = Assets.img.logo512.image(
      width: 200,
      height: 200,
    );
    final logo = updateBadge ? UpdateBadgeOverlay(child: image) : image;

    if (withText) {
      return Column(
        children: [
          logo,
          Text(
            forkProductName, // lotus-share
            style: displayTextStyle(fontSize: 36),
            textAlign: TextAlign.center,
          ),
        ],
      );
    } else {
      return logo;
    }
  }
}
