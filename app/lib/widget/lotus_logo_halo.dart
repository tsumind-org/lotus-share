import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:localsend_app/config/product_tokens.g.dart';

/// Màu nhấn của logo (nguồn: `support/brand/lotus-share/accent.json`, do `tools/prepare_brand.py` đo từ logo).
const _brandPurple = Color(0xFF7014B0);
const _brandOrange = Color(0xFFF8993D);
const _brandBlue = Color(0xFF288CE7);

/// Logo Lotus Share ĐỨNG YÊN, hiệu ứng chuyển động nằm hoàn toàn bên ngoài logo.
///
/// `BRAND_ASSETS.md` mục 8 cấm xoay/đổi màu dấu hiệu ⇒ logo không bao giờ nằm trong `Transform`; chỉ lớp vẽ phía sau
/// chuyển động: quầng sáng tĩnh, ba vòng sóng lan ra (đang sẵn sàng nhận) và hai cung quỹ đạo màu thương hiệu quay ngược
/// chiều nhau. [active] = máy chủ nhận đang chạy; [animate] = được phép chuyển động (cài đặt Hiệu ứng, tab đang mở, app
/// không ở nền). Hệ điều hành bật giảm chuyển động ⇒ luôn tĩnh (`ACCESSIBILITY.md`).
class LotusLogoHalo extends StatefulWidget {
  final Widget logo;

  /// Cỡ ô của logo (logo vuông).
  final double logoSize;

  final bool active;
  final bool animate;

  const LotusLogoHalo({
    required this.logo,
    this.logoSize = 200,
    required this.active,
    required this.animate,
    super.key,
  });

  /// Phần lề quanh logo dành cho hiệu ứng (mỗi phía), tính theo cỡ logo.
  static const double marginRatio = 0.12;

  /// Một vòng của chu kỳ hiệu ứng.
  static const period = Duration(seconds: 6);

  @override
  State<LotusLogoHalo> createState() => _LotusLogoHaloState();
}

class _LotusLogoHaloState extends State<LotusLogoHalo> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: LotusLogoHalo.period);

  bool _shouldRun(BuildContext context) => widget.active && widget.animate && !MediaQuery.disableAnimationsOf(context);

  void _sync(bool run) {
    if (run && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!run && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(_shouldRun(context));
  }

  @override
  void didUpdateWidget(LotusLogoHalo oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync(_shouldRun(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tokens = dark ? ProductTokens.dark : ProductTokens.light;
    final box = widget.logoSize * (1 + 2 * LotusLogoHalo.marginRatio);
    final moving = _shouldRun(context);

    return SizedBox.square(
      dimension: box,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: LotusHaloPainter(
                      progress: _controller,
                      logoSize: widget.logoSize,
                      active: widget.active,
                      moving: moving,
                      glow: tokens.glow,
                      dark: dark,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Logo nằm ở lớp riêng, KHÔNG có Transform: không xoay, không đổi màu, không vẽ lại theo khung hình.
          RepaintBoundary(
            child: SizedBox.square(dimension: widget.logoSize, child: widget.logo),
          ),
        ],
      ),
    );
  }
}

/// Lớp vẽ quanh logo. Đơn vị bán kính [ring] = vòng tròn ngoài của logo (~0,39 cỡ ảnh, đo trên `logo-512.png`).
class LotusHaloPainter extends CustomPainter {
  final Animation<double> progress;
  final double logoSize;
  final bool active;
  final bool moving;
  final Color glow;
  final bool dark;

  LotusHaloPainter({
    required this.progress,
    required this.logoSize,
    required this.active,
    required this.moving,
    required this.glow,
    required this.dark,
  }) : super(repaint: progress);

  static const ringRatio = 0.39;
  static const _ripples = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ring = logoSize * ringRatio;
    final maxR = size.shortestSide / 2;
    final t = moving ? progress.value : 0.0;

    // 1. Quầng sáng tĩnh sau logo (đậm hơn khi đang sẵn sàng nhận).
    final glowAlpha = active ? 1.0 : 0.45;
    canvas.drawCircle(
      c,
      maxR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.withValues(alpha: glow.a * glowAlpha * (dark ? 1.4 : 2.2)),
            glow.withValues(alpha: 0),
          ],
          stops: const [0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: maxR)),
    );

    if (!active) {
      return;
    }

    // 2. Sóng lan ra từ vòng logo tới mép ô - chỉ khi chuyển động (tĩnh thì vòng sóng đứng yên trông như viền thừa).
    if (moving) {
      final span = maxR - ring;
      for (var i = 0; i < _ripples; i++) {
        final p = (t * 2 + i / _ripples) % 1.0; // hai đợt sóng mỗi chu kỳ
        final eased = Curves.easeOutCubic.transform(p);
        final r = ring + span * eased;
        final alpha = math.pow(1 - p, 2).toDouble() * (dark ? 0.45 : 0.35);
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Color.lerp(_brandPurple, _brandBlue, p)!.withValues(alpha: alpha),
        );
      }
    }

    // 3. Hai cung quỹ đạo màu thương hiệu, quay ngược chiều nhau, đuôi mờ dần; đầu cung có chấm sáng (gợi nút mạng của logo).
    final gap = maxR - ring;
    _arc(
      canvas,
      c,
      radius: ring + gap * 0.42,
      start: 2 * math.pi * t - math.pi / 2,
      sweep: math.pi * 0.62,
      width: 2.6,
      colors: const [_brandPurple, _brandOrange],
    );
    _arc(
      canvas,
      c,
      radius: ring + gap * 0.72,
      start: -2 * math.pi * t + math.pi / 2,
      sweep: -math.pi * 0.48,
      width: 1.8,
      colors: const [_brandBlue, _brandPurple],
    );
  }

  void _arc(
    Canvas canvas,
    Offset c, {
    required double radius,
    required double start,
    required double sweep,
    required double width,
    required List<Color> colors,
  }) {
    // Vẽ từng đoạn ngắn, đuôi trong suốt -> đầu đậm (tránh SweepGradient: lặp màu khi cung vắt qua góc 0).
    final rect = Rect.fromCircle(center: c, radius: radius);
    const segments = 28;
    final step = sweep / segments;
    for (var k = 0; k < segments; k++) {
      final f = (k + 1) / segments;
      final color = Color.lerp(colors[0], colors[1], f)!.withValues(alpha: f * f);
      canvas.drawArc(
        rect,
        start + step * k,
        step * 1.08, // chồng nhẹ để không hở khe giữa các đoạn
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = k == segments - 1 ? StrokeCap.round : StrokeCap.butt
          ..strokeWidth = width
          ..color = color,
      );
    }
    final head = start + sweep;
    final dot = c + Offset(math.cos(head), math.sin(head)) * radius;
    canvas.drawCircle(dot, width * 3, Paint()..color = colors[1].withValues(alpha: 0.22));
    canvas.drawCircle(dot, width * 1.35, Paint()..color = colors[1]);
  }

  @override
  bool shouldRepaint(LotusHaloPainter old) => old.logoSize != logoSize || old.active != active || old.moving != moving || old.glow != glow || old.dark != dark;
}
