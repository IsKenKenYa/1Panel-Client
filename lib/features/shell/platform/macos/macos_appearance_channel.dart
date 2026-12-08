import 'package:flutter/services.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';

import 'macos_appearance_context_model.dart';

/// MethodChannel bridge for reading macOS native appearance/material context.
class MacosAppearanceChannel {
  const MacosAppearanceChannel._();

  static const String channelName = 'onepanel/macos_appearance';
  static const MethodChannel _channel = MethodChannel(channelName);

  static Future<MacosAppearanceContextModel> getAppearanceContext() async {
    try {
      final data = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getAppearanceContext',
      );
      if (data == null) {
        return MacosAppearanceContextModel.fallback;
      }
      return MacosAppearanceContextModel.fromMap(data);
    } catch (error, stackTrace) {
      appLogger.wWithPackage(
        'features.shell.platform.macos',
        'Failed to read macOS appearance context from native bridge',
        error: error,
        stackTrace: stackTrace,
      );
      return MacosAppearanceContextModel.fallback;
    }
  }

  /// 监听原生外观与无障碍设置变化，传出最新上下文。
  static void setAppearanceChangedHandler(
    ValueChanged<MacosAppearanceContextModel>? handler,
  ) {
    if (handler == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'appearanceChanged') return;
      final data = call.arguments;
      if (data is Map) {
        handler(MacosAppearanceContextModel.fromMap(data));
      }
    });
  }
}
