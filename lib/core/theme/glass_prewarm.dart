import 'package:glass/glass.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'ui_render_policy.dart';

/// 按需预热液态玻璃 shader。
///
/// 启动路径只在 Flutter UI 且当前为液态玻璃模式时预热；headless 与 MDUI3
/// 模式不预热。运行期切换到玻璃模式时调用 [ensure]，重复调用共用一个预热任务。
abstract final class GlassPrewarm {
  static Future<void>? _pending;

  /// 启动阶段是否应预热：只有 Flutter UI 且当前为液态玻璃模式。
  static bool shouldPrewarmOnStartup({required bool useFlutterUi}) {
    return useFlutterUi && UIRenderPolicy.liquidGlassEnabled;
  }

  /// 幂等预热；失败后清除任务，允许下一次切换重试。
  static Future<void> ensure() async {
    final pending = _pending;
    if (pending != null) {
      return pending;
    }
    final next = _run();
    _pending = next;
    try {
      await next;
    } catch (_) {
      _pending = null;
      rethrow;
    }
  }

  static Future<void> _run() async {
    await LiquidGlass.precache();
    await LiquidGlassWidgets.initialize(
      enablePerformanceMonitor: false,
      warmUpMode: UIRenderPolicy.premiumGlassAllowed
          ? GlassWarmUpMode.auto
          : GlassWarmUpMode.never,
    );
  }
}
