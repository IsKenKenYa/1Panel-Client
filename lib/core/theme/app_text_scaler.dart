import 'package:flutter/painting.dart';

/// 在系统文字缩放基础上再乘一个系数，最终由调用方限制总缩放上限。
class AppTextScaler extends TextScaler {
  const AppTextScaler({required this.base, required this.factor});

  final TextScaler base;
  final double factor;

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  // TextScaler 仍要求实现该兼容字段。
  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => base.textScaleFactor * factor;

  @override
  bool operator ==(Object other) =>
      other is AppTextScaler && other.base == base && other.factor == factor;

  @override
  int get hashCode => Object.hash(base, factor);
}
