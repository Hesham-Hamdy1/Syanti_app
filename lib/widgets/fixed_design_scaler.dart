import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// التطبيق كله بيترسم في مساحة تصميم ثابتة، وبعدين يتكبّر أو يتصغّر
/// بمعامل واحد، فالشاشات بتحافظ على نفس النسب وتملا أي مقاس بدون قص.
class FixedDesignScaler extends StatelessWidget {
  const FixedDesignScaler({super.key, required this.child});

  final Widget child;

  static const Key scaledBoxKey = Key('fixed-design-scaler-scaled-box');
  static const Key canvasBoxKey = Key('fixed-design-scaler-canvas');

  static double scaleFor(double availableWidth, double availableHeight) {
    if (!availableWidth.isFinite ||
        !availableHeight.isFinite ||
        availableWidth <= 0.0 ||
        availableHeight <= 0.0) {
      return 1.0;
    }

    final double scale = math.min(
      availableWidth / AppMetrics.referenceWidth,
      availableHeight / AppMetrics.referenceHeight,
    );
    return scale.isFinite && scale > 0.0 ? scale : 1.0;
  }

  static EdgeInsets _toCanvasInsets(EdgeInsets insets, double scale) {
    if (scale == 1.0) {
      return insets;
    }

    return EdgeInsets.fromLTRB(
      insets.left / scale,
      insets.top / scale,
      insets.right / scale,
      insets.bottom / scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final MediaQueryData media = MediaQuery.of(context);

        final double availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : media.size.width;
        final double availableHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : media.size.height;

        final double scale = scaleFor(availableWidth, availableHeight);
        final Size canvas = Size(
          availableWidth / scale,
          availableHeight / scale,
        );

        // الكيبورد والـ safe area بيفضلوا بمقاسهم الحقيقي بعد التحويل لوحدات اللوح
        final EdgeInsets viewInsets = _toCanvasInsets(media.viewInsets, scale);
        final EdgeInsets viewPadding = _toCanvasInsets(
          media.viewPadding,
          scale,
        );
        final EdgeInsets padding = EdgeInsets.fromLTRB(
          math.max(0.0, viewPadding.left - viewInsets.left),
          math.max(0.0, viewPadding.top - viewInsets.top),
          math.max(0.0, viewPadding.right - viewInsets.right),
          math.max(0.0, viewPadding.bottom - viewInsets.bottom),
        );

        return ColoredBox(
          color: AppColors.scaffoldBackground,
          child: ClipRect(
            child: SizedBox(
              key: scaledBoxKey,
              width: availableWidth,
              height: availableHeight,
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  key: canvasBoxKey,
                  width: canvas.width,
                  height: canvas.height,
                  child: MediaQuery(
                    data: media.copyWith(
                      size: canvas,
                      padding: padding,
                      viewPadding: viewPadding,
                      viewInsets: viewInsets,
                      systemGestureInsets: _toCanvasInsets(
                        media.systemGestureInsets,
                        scale,
                      ),
                      // تكبير خط النظام بيكسر ثبات التصميم، فبنثبته على المرجع
                      textScaler: TextScaler.noScaling,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
