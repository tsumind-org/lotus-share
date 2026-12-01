import 'package:flutter/material.dart';
import 'package:localsend_app/config/fork_config.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/gen/assets.gen.dart';

class LotusShareLogo extends StatelessWidget {
  final bool withText;

  const LotusShareLogo({required this.withText});

  @override
  Widget build(BuildContext context) {
    // lotus-share: dấu hiệu TsuMIND giữ nguyên màu (BRAND_ASSETS mục 8 cấm đổi màu), không tô màu chủ đạo như logo gốc.
    final logo = Assets.img.logo512.image(
      width: 200,
      height: 200,
    );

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
