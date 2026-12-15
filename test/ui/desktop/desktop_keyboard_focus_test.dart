import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/services/app_settings_controller.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/controllers/pinned_modules_controller.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/ui/desktop/common/app/desktop_shell_page.dart';
import 'package:provider/provider.dart';

/// 桌面核心壳层的键盘 Tab 遍历回归：焦点能在多个可交互控件之间移动，
/// 不会停在空焦点，反向 Shift+Tab 能回到上一个控件。
void main() {
  testWidgets('桌面壳层 Tab 遍历在多个可交互控件间移动并可反向返回', (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1;
    PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.linux);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

    final serverController = CurrentServerController();
    addTearDown(serverController.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsController()),
          ChangeNotifierProvider.value(value: serverController),
          ChangeNotifierProvider(create: (_) => PinnedModulesController()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('zh'),
          home: MediaQuery(
            data: MediaQueryData(size: Size(1280, 820)),
            child: DesktopShellPage(
              initialIndex: 0,
              initialModuleId: 'settings',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final visited = <FocusNode>[];
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus;
      expect(focus, isNotNull, reason: '第 ${i + 1} 次 Tab 后焦点不能为空');
      expect(focus!.context, isNotNull, reason: '焦点节点应挂载在组件树上');
      if (visited.isEmpty || !identical(visited.last, focus)) {
        visited.add(focus);
      }
    }

    expect(
      visited.length,
      greaterThanOrEqualTo(3),
      reason: 'Tab 应能在至少三个可交互控件之间移动，实际 ${visited.length} 个',
    );

    final beforeReverse = FocusManager.instance.primaryFocus;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    final afterReverse = FocusManager.instance.primaryFocus;
    expect(afterReverse, isNotNull);
    expect(
      afterReverse,
      isNot(identical(afterReverse, beforeReverse)),
      reason: 'Shift+Tab 应回退到上一个控件',
    );
    expect(tester.takeException(), isNull);
  });
}
