import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/core/theme/metric_colors.dart';

import '../../support/a11y/contrast_probe.dart';

/// 正文类文字（小于 18pt，或小于 14pt 粗体）的最小对比度，取自 WCAG 2.x AA。
///
/// 技能 `flutter-a11y-audit` 的第三类检查区分两档：正文 4.5:1，大字号与图标
/// 3:1。下面每对配色都承载正文级文字（含次级文字与指标数值文字），因此统一
/// 按正文档断言；实测值超过 4.5 时，图标与大字号档的 3:1 门槛同时满足。
const double _bodyTextMinimum = 4.5;

/// 一组前景色与背景色的对比度检查项。
class _ContrastPair {
  const _ContrastPair({
    required this.key,
    required this.label,
    required this.foreground,
    required this.background,
  });

  /// 稳定键名，形如 `light.onSurface/surface`，用于输出表格与失败定位。
  final String key;

  /// 该配色在界面上的用途。
  final String label;

  final Color foreground;
  final Color background;
}

/// 主题实际使用的配色配对。
///
/// 前景与背景都取自 [ThemeData.colorScheme] 以及指标文字色函数
/// [accessibleMetricTextColor] 的返回值，覆盖正文、次级文字、卡片与浮层
/// 表面、主色按钮、错误色，以及健康、警示、危险三类指标文字。
List<_ContrastPair> _buildPairs(String variant, ColorScheme scheme) {
  final Color successText = accessibleMetricTextColor(
    AppDesignTokens.success,
    scheme,
  );
  final Color warningText = accessibleMetricTextColor(
    AppDesignTokens.warning,
    scheme,
  );
  final Color dangerText = accessibleMetricTextColor(
    AppDesignTokens.danger,
    scheme,
  );
  return <_ContrastPair>[
    _ContrastPair(
      key: '$variant.onSurface/surface',
      label: '正文对页面底色',
      foreground: scheme.onSurface,
      background: scheme.surface,
    ),
    _ContrastPair(
      key: '$variant.onSurfaceVariant/surface',
      label: '次级文字对页面底色',
      foreground: scheme.onSurfaceVariant,
      background: scheme.surface,
    ),
    _ContrastPair(
      key: '$variant.onSurfaceVariant/surfaceContainerLow',
      label: '卡片次级文字对卡片底色',
      foreground: scheme.onSurfaceVariant,
      background: scheme.surfaceContainerLow,
    ),
    _ContrastPair(
      key: '$variant.onSurfaceVariant/surfaceContainerHigh',
      label: '浮层次级文字对浮层底色',
      foreground: scheme.onSurfaceVariant,
      background: scheme.surfaceContainerHigh,
    ),
    _ContrastPair(
      key: '$variant.onPrimary/primary',
      label: '主色按钮文字对主色底',
      foreground: scheme.onPrimary,
      background: scheme.primary,
    ),
    _ContrastPair(
      key: '$variant.onError/error',
      label: '错误文字对错误色底',
      foreground: scheme.onError,
      background: scheme.error,
    ),
    _ContrastPair(
      key: '$variant.metricSuccessText/surface',
      label: '健康指标文字对页面底色',
      foreground: successText,
      background: scheme.surface,
    ),
    _ContrastPair(
      key: '$variant.metricSuccessText/surfaceContainer',
      label: '健康指标文字对容器底色',
      foreground: successText,
      background: scheme.surfaceContainer,
    ),
    _ContrastPair(
      key: '$variant.metricWarningText/surface',
      label: '警示指标文字对页面底色',
      foreground: warningText,
      background: scheme.surface,
    ),
    _ContrastPair(
      key: '$variant.metricWarningText/surfaceContainer',
      label: '警示指标文字对容器底色',
      foreground: warningText,
      background: scheme.surfaceContainer,
    ),
    _ContrastPair(
      key: '$variant.metricDangerText/surface',
      label: '危险指标文字对页面底色',
      foreground: dangerText,
      background: scheme.surface,
    ),
    _ContrastPair(
      key: '$variant.metricDangerText/surfaceContainer',
      label: '危险指标文字对容器底色',
      foreground: dangerText,
      background: scheme.surfaceContainer,
    ),
  ];
}

String _hex(Color color) {
  return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
}

void _verifyTheme(String variant, ThemeData theme) {
  final List<_ContrastPair> pairs = _buildPairs(variant, theme.colorScheme);
  final List<String> rows = <String>[];
  for (final _ContrastPair pair in pairs) {
    final double ratio = contrastRatio(pair.foreground, pair.background);
    final String verdict = ratio + 1e-9 >= _bodyTextMinimum ? '达标' : '不达标';
    rows.add(
      '${pair.key.padRight(44)} '
      '${_hex(pair.foreground)} 对 ${_hex(pair.background)}  '
      '${describeContrast(pair.foreground, pair.background)}  '
      '阈值 ${_bodyTextMinimum.toStringAsFixed(1)}:1  $verdict  ${pair.label}',
    );
  }
  // ignore: avoid_print
  print('$variant 主题对比度（WCAG 2.x）：');
  // ignore: avoid_print
  print(rows.join('\n'));

  for (final _ContrastPair pair in pairs) {
    expect(
      contrastRatio(pair.foreground, pair.background),
      greaterThanOrEqualTo(_bodyTextMinimum),
      reason: '${pair.key}：${pair.label}，配色 ${_hex(pair.foreground)} 对 '
          '${_hex(pair.background)}，实测 '
          '${describeContrast(pair.foreground, pair.background)}，'
          '要求不低于 ${_bodyTextMinimum.toStringAsFixed(1)}:1',
    );
  }
}

void main() {
  group('对比度探针自检', () {
    test('相对亮度与 Flutter 自带实现一致', () {
      final ColorScheme scheme = AppTheme.getLightTheme().colorScheme;
      final List<Color> colors = <Color>[
        scheme.onSurface,
        scheme.surface,
        scheme.onSurfaceVariant,
        scheme.surfaceContainerHigh,
        scheme.primary,
        scheme.onPrimary,
        scheme.error,
        Colors.black,
        Colors.white,
        const Color(0xFF16A34A),
      ];
      for (final Color color in colors) {
        expect(
          relativeLuminance(color),
          closeTo(color.computeLuminance(), 1e-9),
          reason: '相对亮度公式需与 WCAG 2.x 一致：$color',
        );
      }
    });

    test('纯白对纯黑为 21:1，文本形式保留两位小数', () {
      expect(contrastRatio(Colors.white, Colors.black), closeTo(21, 1e-9));
      expect(describeContrast(Colors.white, Colors.black), '21.00:1');
    });

    test('半透明前景先与背景合成再计算', () {
      final Color halfBlack = Colors.black.withValues(alpha: 0.5);
      final Color composited = Color.from(
        alpha: 1.0,
        red: 0.5,
        green: 0.5,
        blue: 0.5,
      );
      expect(
        contrastRatio(halfBlack, Colors.white),
        closeTo(contrastRatio(composited, Colors.white), 1e-9),
      );
      expect(contrastRatio(halfBlack, Colors.white), lessThan(21));
    });

    test('无法确定背景的颜色直接报错', () {
      expect(
        () => contrastRatio(Colors.white, Colors.black.withValues(alpha: 0.5)),
        throwsArgumentError,
      );
      expect(
        () => relativeLuminance(Colors.black.withValues(alpha: 0.5)),
        throwsArgumentError,
      );
    });
  });

  test('浅色主题全部配色配对达到对比度要求', () {
    _verifyTheme('light', AppTheme.getLightTheme());
  });

  test('深色主题全部配色配对达到对比度要求', () {
    _verifyTheme('dark', AppTheme.getDarkTheme());
  });
}
