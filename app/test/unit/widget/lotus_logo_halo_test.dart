import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/widget/lotus_logo_halo.dart';

const _logoKey = Key('logo');

Widget _app({required bool active, required bool animate, bool reduceMotion = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(
        body: Center(
          child: LotusLogoHalo(
            active: active,
            animate: animate,
            logo: const ColoredBox(key: _logoKey, color: Colors.red),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('logo không bao giờ nằm trong Transform (BRAND_ASSETS mục 8 cấm xoay dấu hiệu)', (tester) async {
    await tester.pumpWidget(_app(active: true, animate: true));
    await tester.pump(const Duration(seconds: 2));
    final transforms = find.ancestor(of: find.byKey(_logoKey), matching: find.byType(Transform));
    for (final t in tester.widgetList<Transform>(transforms)) {
      expect(t.transform.isIdentity(), isTrue);
    }
    expect(tester.getSize(find.byKey(_logoKey)), const Size(200, 200));
    expect(tester.getSize(find.byType(LotusLogoHalo)), const Size(248, 248));
  });

  testWidgets('chỉ chuyển động khi đang nhận + được phép + hệ điều hành không giảm chuyển động', (tester) async {
    await tester.pumpWidget(_app(active: true, animate: true));
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(_app(active: true, animate: false));
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(_app(active: false, animate: true));
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(_app(active: true, animate: true, reduceMotion: true));
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(_app(active: true, animate: true));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('lớp hiệu ứng không nhận chạm và không có nhãn trợ năng', (tester) async {
    await tester.pumpWidget(_app(active: true, animate: true));
    final paint = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is LotusHaloPainter);
    expect(paint, findsOneWidget);
    expect(find.ancestor(of: paint, matching: find.byType(IgnorePointer)), findsWidgets);
    expect(find.ancestor(of: paint, matching: find.byType(ExcludeSemantics)), findsWidgets);
  });
}
