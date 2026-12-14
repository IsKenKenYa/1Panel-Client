import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';

import '../../support/a11y/contrast_probe.dart';

/// 键盘焦点指示器回归：主题在 focused 状态给出 2px 主色环，
/// 焦点底色由主色派生，焦点环对页面与卡片底色的对比度不低于 3:1
/// （WCAG 2.2 非文本对比度）。
void main() {
  const double nonTextMinimum = 3.0;

  ThemeData themeFor(String variant) =>
      variant == 'light' ? AppTheme.getLightTheme() : AppTheme.getDarkTheme();

  for (final variant in <String>['light', 'dark']) {
    final theme = themeFor(variant);
    final scheme = theme.colorScheme;

    test('$variant 主题焦点环对页面与卡片底色达到 3:1', () {
      final ring = AppTheme.focusRingColor(scheme);
      expect(
        contrastRatio(ring, scheme.surface),
        greaterThanOrEqualTo(nonTextMinimum),
        reason: '$variant 焦点环对页面底色：'
            '${describeContrast(ring, scheme.surface)}',
      );
      expect(
        contrastRatio(ring, AppTheme.cardSurface(scheme)),
        greaterThanOrEqualTo(nonTextMinimum),
        reason: '$variant 焦点环对卡片底色：'
            '${describeContrast(ring, AppTheme.cardSurface(scheme))}',
      );
    });

    test('$variant 主题 focusColor 由主色派生，不是透明值', () {
      expect(theme.focusColor, AppTheme.focusOverlayColor(scheme));
      expect(theme.focusColor.a, greaterThan(0));
      expect(theme.focusColor, isNot(scheme.surface));
    });

    test('$variant 主题五个按钮主题在聚焦时给出 2px 焦点环', () {
      final expected = BorderSide(
        color: AppTheme.focusRingColor(scheme),
        width: AppTheme.focusRingWidth,
        strokeAlign: BorderSide.strokeAlignOutside,
      );
      final focused = <WidgetState>{WidgetState.focused};
      final sides = <String, WidgetStateProperty<BorderSide?>?>{
        'filledButtonTheme': theme.filledButtonTheme.style?.side,
        'outlinedButtonTheme': theme.outlinedButtonTheme.style?.side,
        'elevatedButtonTheme': theme.elevatedButtonTheme.style?.side,
        'textButtonTheme': theme.textButtonTheme.style?.side,
        'iconButtonTheme': theme.iconButtonTheme.style?.side,
      };
      for (final entry in sides.entries) {
        expect(
          entry.value?.resolve(focused),
          expected,
          reason:
              '${entry.key} 聚焦时应有 ${expected.width}px 外描焦点环，'
              '主色填充按钮上环不与底色重合',
        );
        expect(
          entry.value?.resolve(<WidgetState>{}),
          isNull,
          reason: '${entry.key} 未聚焦时不额外描边',
        );
      }
    });

    test('$variant 输入框聚焦态使用 2px 焦点环', () {
      final border = theme.inputDecorationTheme.focusedBorder;
      expect(border, isA<OutlineInputBorder>());
      final side = (border! as OutlineInputBorder).borderSide;
      expect(side.color, AppTheme.focusRingColor(scheme));
      expect(side.width, AppTheme.focusRingWidth);

      final errorBorder =
          theme.inputDecorationTheme.focusedErrorBorder as OutlineInputBorder?;
      expect(errorBorder?.borderSide.color, scheme.error);
      expect(errorBorder?.borderSide.width, AppTheme.focusRingWidth);
    });
  }
}
