import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:syanti_app/theme/app_theme.dart';
import 'package:syanti_app/widgets/fixed_design_scaler.dart';

void main() {
  test('reference device stays 1:1 and bad input degrades to 1', () {
    expect(
      FixedDesignScaler.scaleFor(
        AppMetrics.referenceWidth,
        AppMetrics.referenceHeight,
      ),
      1.0,
    );
    // شاشة أطول بنفس العرض: العرض هو اللي بيحدد المقياس
    expect(FixedDesignScaler.scaleFor(360, 800), 1.0);
    expect(FixedDesignScaler.scaleFor(720, 1280), 2.0);
    expect(FixedDesignScaler.scaleFor(0, 640), 1.0);
    expect(FixedDesignScaler.scaleFor(double.infinity, 640), 1.0);
  });

  testWidgets('canvas covers the whole window on different sizes', (
    WidgetTester tester,
  ) async {
    for (final Size size in <Size>[
      const Size(360, 640),
      const Size(360, 800),
      const Size(430, 932),
      const Size(800, 1280),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (BuildContext context, Widget? child) =>
              FixedDesignScaler(child: child ?? const SizedBox.shrink()),
          home: const Scaffold(body: Center(child: Text('اختبار'))),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);

      final double scale = FixedDesignScaler.scaleFor(size.width, size.height);
      final Size canvas = tester.getSize(
        find.byKey(FixedDesignScaler.canvasBoxKey),
      );
      expect(canvas.width * scale, closeTo(size.width, 1e-6));
      expect(canvas.height * scale, closeTo(size.height, 1e-6));
    }

    await tester.binding.setSurfaceSize(null);
  });
}
