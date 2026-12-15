import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 按 WCAG 2.x 定义计算颜色的相对亮度。
///
/// 先用 sRGB 传输函数把每个通道线性化，再按 0.2126 / 0.7152 / 0.0722 加权，
/// 取值从 0（纯黑）到 1（纯白）。[color] 必须不透明：半透明颜色没有单一的
/// 相对亮度，需要先与背景合成，合成由 [contrastRatio] 完成。
double relativeLuminance(Color color) {
  if (color.a < 1.0) {
    throw ArgumentError.value(
      color,
      'color',
      '相对亮度只对不透明颜色有定义：半透明颜色先用 contrastRatio 与背景合成',
    );
  }
  return 0.2126 * _linearize(color.r) +
      0.7152 * _linearize(color.g) +
      0.0722 * _linearize(color.b);
}

/// 按 WCAG 2.x 定义计算前景色叠在背景色上的对比度，取值从 1 开始。
///
/// [foreground] 带透明通道时先与 [background] 做 alpha 合成再计算；
/// [background] 必须不透明，半透明背景的实际观感取决于它背后的图层，
/// 由调用方先把背景与背后图层合成再传入。
double contrastRatio(Color foreground, Color background) {
  if (background.a < 1.0) {
    throw ArgumentError.value(
      background,
      'background',
      '背景必须不透明：半透明背景先与它背后的图层合成再传入',
    );
  }
  final Color content = _compositeOver(foreground, background);
  final double contentLuminance = relativeLuminance(content);
  final double backgroundLuminance = relativeLuminance(background);
  final double lighter = math.max(contentLuminance, backgroundLuminance);
  final double darker = math.min(contentLuminance, backgroundLuminance);
  return (lighter + 0.05) / (darker + 0.05);
}

/// 把一组配色的对比度格式化成可读文本，例如 `4.53:1`。
String describeContrast(Color foreground, Color background) {
  return '${contrastRatio(foreground, background).toStringAsFixed(2)}:1';
}

/// sRGB 传输函数的逆运算：把 0 到 1 的通道值换算成线性光强。
double _linearize(double channel) {
  if (channel <= 0.03928) {
    return channel / 12.92;
  }
  return math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

/// 把 [foreground] 按自身 alpha 合成到不透明的 [background] 上。
Color _compositeOver(Color foreground, Color background) {
  final double alpha = foreground.a;
  if (alpha >= 1.0) {
    return foreground;
  }
  final double remainder = 1.0 - alpha;
  return Color.from(
    alpha: 1.0,
    red: foreground.r * alpha + background.r * remainder,
    green: foreground.g * alpha + background.g * remainder,
    blue: foreground.b * alpha + background.b * remainder,
  );
}
