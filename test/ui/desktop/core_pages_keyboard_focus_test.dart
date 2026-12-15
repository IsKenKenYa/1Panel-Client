import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/features/server/server_form_page.dart';
import 'package:onepanel_client/features/websites/pages/website_auth_basic_page.dart';
import 'package:onepanel_client/features/websites/pages/website_redirect_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

import '../../features/websites/pages/website_config_test_support.dart';

/// 桌面核心页面的键盘 Tab 遍历回归：焦点连续移动到多个可交互控件，反向 Shift+Tab
/// 能回到上一个控件；按钮获得焦点后可用 Enter 激活。
void main() {
  Future<void> pumpDesktopPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: page,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<List<FocusNode>> tabForward(WidgetTester tester, int steps) async {
    final visited = <FocusNode>[];
    for (var i = 0; i < steps; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus;
      expect(focus, isNotNull, reason: '第 ${i + 1} 次 Tab 后焦点不能为空');
      expect(focus!.context, isNotNull, reason: '焦点节点应挂载在组件树上');
      if (visited.isEmpty || !identical(visited.last, focus)) {
        visited.add(focus);
      }
    }
    return visited;
  }

  Future<FocusNode?> reverseTab(WidgetTester tester) async {
    final before = FocusManager.instance.primaryFocus;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    final after = FocusManager.instance.primaryFocus;
    expect(after, isNotNull, reason: 'Shift+Tab 后焦点不能为空');
    expect(
      after,
      isNot(identical(after, before)),
      reason: 'Shift+Tab 应回退到上一个控件',
    );
    return after;
  }

  bool isInsideWidgetType<T extends Widget>(BuildContext? context) {
    if (context == null) {
      return false;
    }
    var found = false;
    context.visitAncestorElements((element) {
      if (element.widget is T) {
        found = true;
        return false;
      }
      return true;
    });
    return found;
  }

  testWidgets('重定向页 Tab 遍历覆盖刷新、行菜单与悬浮按钮，Enter 打开表单', (tester) async {
    final repository = FakeWebsiteConfigRepository(
      redirectRules: kRedirectEntries,
    );
    await pumpDesktopPage(
      tester,
      WebsiteRedirectPage(
        websiteId: 1,
        displayName: 'demo',
        repository: repository,
      ),
    );

    final visited = await tabForward(tester, 10);
    expect(
      visited.length,
      greaterThanOrEqualTo(4),
      reason: 'Tab 应覆盖刷新、行菜单与悬浮按钮，实际 ${visited.length} 个',
    );
    expect(
      visited.any((node) => isInsideWidgetType<FloatingActionButton>(node.context)),
      isTrue,
      reason: 'Tab 应能到达悬浮按钮',
    );
    await reverseTab(tester);

    var reachedFab = false;
    for (var i = 0; i < 12; i++) {
      final focus = FocusManager.instance.primaryFocus;
      if (isInsideWidgetType<FloatingActionButton>(focus?.context)) {
        reachedFab = true;
        break;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(reachedFab, isTrue, reason: '应能通过 Tab 聚焦悬浮按钮');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Add Redirect'), findsWidgets);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('基础认证页 Tab 遍历覆盖页签、开关、悬浮按钮与行菜单', (tester) async {
    final repository = FakeWebsiteConfigRepository(
      authUsers: kAuthUserEntries,
      pathAuthUsers: kPathAuthEntries,
    );
    await pumpDesktopPage(
      tester,
      WebsiteAuthBasicPage(
        websiteId: 1,
        displayName: 'demo',
        repository: repository,
      ),
    );

    final visited = await tabForward(tester, 12);
    expect(
      visited.length,
      greaterThanOrEqualTo(5),
      reason: 'Tab 应覆盖页签、刷新、开关、行菜单与悬浮按钮，实际 ${visited.length} 个',
    );
    expect(
      visited.any((node) => isInsideWidgetType<TabBar>(node.context)),
      isTrue,
      reason: 'Tab 应能到达页签',
    );
    expect(
      visited.any((node) => isInsideWidgetType<SwitchListTile>(node.context)),
      isTrue,
      reason: 'Tab 应能到达全局开关',
    );
    expect(
      visited.any(
        (node) => isInsideWidgetType<FloatingActionButton>(node.context),
      ),
      isTrue,
      reason: 'Tab 应能到达悬浮按钮',
    );
    await reverseTab(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('服务器表单 Tab 在输入框与操作按钮间连续移动', (tester) async {
    await pumpDesktopPage(tester, const ServerFormPage());

    final visited = await tabForward(tester, 14);
    expect(
      visited.length,
      greaterThanOrEqualTo(5),
      reason: 'Tab 应覆盖名称、地址、API Key 与操作按钮，实际 ${visited.length} 个',
    );
    final textInputs = visited
        .where(
          (node) => isInsideWidgetType<TextFormField>(node.context),
        )
        .length;
    expect(
      textInputs,
      greaterThanOrEqualTo(2),
      reason: 'Tab 应至少经过两个文本输入框，实际 $textInputs 个',
    );
    await reverseTab(tester);
    expect(tester.takeException(), isNull);
  });
}
