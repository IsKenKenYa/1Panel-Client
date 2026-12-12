import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/glass_prewarm.dart';
import 'package:onepanel_client/core/theme/ui_render_mode.dart';
import 'package:onepanel_client/core/theme/ui_render_policy.dart';

void main() {
  tearDown(() {
    UIRenderPolicy.applyMode(UIRenderMode.md3);
  });

  group('GlassPrewarm.shouldPrewarmOnStartup', () {
    test('headless 与原生宿主模式不预热', () {
      UIRenderPolicy.applyMode(UIRenderMode.native);

      expect(
        GlassPrewarm.shouldPrewarmOnStartup(useFlutterUi: false),
        isFalse,
      );
    });

    test('MDUI3 模式不预热', () {
      UIRenderPolicy.applyMode(UIRenderMode.md3);

      expect(
        GlassPrewarm.shouldPrewarmOnStartup(useFlutterUi: true),
        isFalse,
      );
    });

    test('液态玻璃模式在 Flutter UI 下预热', () {
      UIRenderPolicy.applyMode(UIRenderMode.liquidGlass);

      expect(
        GlassPrewarm.shouldPrewarmOnStartup(useFlutterUi: true),
        isTrue,
      );
    });

    test('液态玻璃模式在 headless 下仍不预热', () {
      UIRenderPolicy.applyMode(UIRenderMode.liquidGlass);

      expect(
        GlassPrewarm.shouldPrewarmOnStartup(useFlutterUi: false),
        isFalse,
      );
    });
  });
}
