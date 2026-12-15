import 'package:flutter/material.dart';

import 'app_design_tokens.dart';

/// 按使用率阈值返回语义健康色：低于 60% 为成功色，60% 到 85% 为警告色，
/// 85% 及以上为危险色。
Color metricHealthColor(double? percent, ColorScheme scheme) {
  if (percent == null) return scheme.outline;
  if (percent >= 85) return AppDesignTokens.danger;
  if (percent >= 60) return AppDesignTokens.warning;
  return AppDesignTokens.success;
}

/// 按当前主题明暗把语义色向 `onSurface` 混合，保证小号文案的对比度满足
/// 无障碍要求。深色主题混合 0.55，浅色主题混合 0.65。
Color accessibleMetricTextColor(Color indicatorColor, ColorScheme scheme) {
  final isDark = scheme.brightness == Brightness.dark;
  return Color.lerp(indicatorColor, scheme.onSurface, isDark ? 0.55 : 0.65)!;
}
