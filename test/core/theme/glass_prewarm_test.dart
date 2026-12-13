import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/glass_prewarm.dart';
import 'package:onepanel_client/core/theme/ui_render_mode.dart';
import 'package:onepanel_client/core/theme/ui_render_policy.dart';

void main() {
  tearDown(() {
    GlassPrewarm.setExecutorForTest(null);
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

  group('GlassPrewarm.ensure', () {
    test('并发调用合并为一次预热', () async {
      final gate = Completer<void>();
      var runs = 0;
      GlassPrewarm.setExecutorForTest(() {
        runs++;
        return gate.future;
      });

      final first = GlassPrewarm.ensure();
      final second = GlassPrewarm.ensure();
      expect(runs, 1);

      gate.complete();
      await Future.wait(<Future<void>>[first, second]);
      expect(runs, 1);

      await GlassPrewarm.ensure();
      expect(runs, 1);
    });

    test('预热失败后下一次调用重新执行', () async {
      var runs = 0;
      GlassPrewarm.setExecutorForTest(() async {
        runs++;
        if (runs == 1) throw StateError('prewarm failed');
      });

      await expectLater(GlassPrewarm.ensure(), throwsStateError);
      await GlassPrewarm.ensure();
      expect(runs, 2);
    });

  });
}
