import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:onepanel_client/core/theme/ui_render_policy.dart';

/// 液态玻璃模式下壳层铬件（顶栏/底栏）共享的光学参数。
///
/// - Apple Metal（`GlassQuality.premium`）：使用官方 `ios27Light` / `ios27Dark`
///   光学预设，搭配低透明染色保持通透与边缘折射。
/// - Android / Desktop / Web（`GlassQuality.standard`）：使用真实背景模糊
///   （`blur: 10.0`）、原生平滑边缘高光（`rimLight` / `edgeAbsorption`）与
///   低透明染色（暗色 22%、浅色 56%），关闭色散并收敛边缘折射厚度。
LiquidGlassSettings chromeGlassSettings(Brightness brightness, Color tint) {
  final isDark = brightness == Brightness.dark;
  if (UIRenderPolicy.premiumGlassAllowed) {
    final base = isDark
        ? LiquidGlassSettings.ios27Dark
        : LiquidGlassSettings.ios27Light;
    return base.copyWith(
      glassColor: tint.withValues(alpha: isDark ? 0.22 : 0.56),
      chromaticAberration: 0.0,
    );
  }
  return LiquidGlassSettings(
    glassColor: tint.withValues(alpha: isDark ? 0.22 : 0.56),
    blur: 10.0,
    thickness: 16.0,
    refractiveIndex: 1.16,
    saturation: isDark ? 1.40 : 1.55,
    lightIntensity: isDark ? 0.20 : 0.12,
    ambientStrength: isDark ? 0.04 : 0.08,
    fresnelStrength: isDark ? 0.35 : 0.25,
    edgeAbsorption: 0.035,
    rimLight: isDark ? 0.65 : 0.85,
    rimShade: isDark ? 0.0 : 0.45,
    chromaticAberration: 0.0,
    lightAngle: GlassDefaults.lightAngle,
  );
}

/// 液态玻璃底栏激活胶囊指示器的光学参数。
LiquidGlassSettings chromeGlassIndicatorSettings() {
  return UIRenderPolicy.premiumGlassAllowed
      ? LiquidGlassSettings.ios27Indicator
      : LiquidGlassSettings.classicIndicator;
}
