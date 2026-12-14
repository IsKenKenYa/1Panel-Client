import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/features/websites/pages/website_auth_basic_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

import 'website_config_test_support.dart';

Future<void> _pumpPage(
  WidgetTester tester,
  Widget page, {
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.getLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: page,
    ),
  );
  await tester.pump();
  if (settle) {
    await tester.pumpAndSettle();
  }
}

void main() {
  group('基础认证页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<Map<String, dynamic>>();
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(
            pendingAuthConfig: pending,
          ),
        ),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时用 AppCard 渲染用户名、备注与行标识菜单', (tester) async {
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(
            authUsers: kAuthUserEntries,
          ),
        ),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('demo - Auth'), findsOneWidget);
      expect(find.text('alice'), findsOneWidget);
      expect(find.text('ops'), findsOneWidget);
      expect(find.text('bob'), findsOneWidget);
      expect(find.text('dev'), findsOneWidget);
      expect(find.byTooltip('Actions for alice'), findsOneWidget);
      expect(find.byTooltip('Actions for bob'), findsOneWidget);
      final enableTile = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(enableTile.value, isTrue, reason: '响应 enable 字段控制全局开关');
      expect(enableTile.onChanged, isNotNull);

      final badges = tester
          .widgetList<SectionEntryIconBadge>(
            find.byType(SectionEntryIconBadge),
          )
          .toList(growable: false);
      expect(
        badges.map((badge) => badge.icon).toList(),
        <IconData>[Icons.person_outline, Icons.person_outline],
      );
      expect(
        badges.map((badge) => badge.color).toList(),
        <Color>[AppDesignTokens.accentPurple, AppDesignTokens.accentPurple],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No auth users'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态并可重试', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        authUsers: kAuthUserEntries,
        failLoad: true,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.textContaining('auth load failed'), findsOneWidget);

      repository.failLoad = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('行标识菜单经确认后删除并刷新列表', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        authUsers: kAuthUserEntries,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for alice'));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsWidgets);
      expect(
        find.text('Delete this basic authentication user? '
            'This cannot be undone.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.authUpdates, <Map<String, dynamic>>[
        <String, dynamic>{
          'websiteID': 1,
          'operate': 'delete',
          'scope': 'root',
          'username': 'alice',
          'password': '',
          'remark': 'ops',
        },
      ]);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('alice'), findsNothing);
      expect(find.text('bob'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('基础认证删除取消时不发送请求', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        authUsers: kAuthUserEntries,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for alice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(
        find.text('Delete this basic authentication user? '
            'This cannot be undone.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.authUpdates, isEmpty);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.text('alice'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('悬浮按钮创建基础认证用户并提交上游请求体', (tester) async {
      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Add user'),
        ),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNWidgets(3));

      await tester.enterText(find.byType(TextField).at(0), 'carol');
      await tester.enterText(find.byType(TextField).at(1), r'Passw0rd!');
      await tester.enterText(find.byType(TextField).at(2), 'qa');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(repository.authUpdates, <Map<String, dynamic>>[
        <String, dynamic>{
          'websiteID': 1,
          'operate': 'create',
          'scope': 'root',
          'username': 'carol',
          'password': r'Passw0rd!',
          'remark': 'qa',
        },
      ]);
      expect(find.text('carol'), findsOneWidget);
      expect(find.text('qa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('基础认证表单校验用户名、密码规则与随机密码', (tester) async {
      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Username is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(repository.authUpdates, isEmpty);

      await tester.enterText(find.byType(TextField).at(0), 'carol');
      await tester.enterText(find.byType(TextField).at(1), 'bad pass');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Password may only contain letters, digits and '
          r'_-.@$!%*?& (max 72 characters).',
        ),
        findsOneWidget,
      );
      expect(repository.authUpdates, isEmpty);

      await tester.tap(find.byTooltip('Random'));
      await tester.pumpAndSettle();
      final password = tester
          .widget<TextField>(find.byType(TextField).at(1))
          .controller
          ?.text;
      expect(password, hasLength(16));
      expect(
        RegExp(r'^[A-Za-z0-9]{16}$').hasMatch(password ?? ''),
        isTrue,
        reason: '随机密码取自上游字符集',
      );

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('编辑菜单打开表单，用户名固定并重置密码与备注', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        authUsers: kAuthUserEntries,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for alice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Edit'), findsWidgets);
      expect(
        find.text('The password cannot be echoed. Editing resets the password.'),
        findsOneWidget,
      );
      final usernameField = tester.widget<TextField>(
        find.byType(TextField).at(0),
      );
      expect(usernameField.enabled, isFalse);
      expect(usernameField.controller?.text, 'alice');
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller?.text,
        isEmpty,
      );

      await tester.enterText(find.byType(TextField).at(1), r'NewPass1!');
      await tester.enterText(find.byType(TextField).at(2), 'ops2');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(repository.authUpdates, <Map<String, dynamic>>[
        <String, dynamic>{
          'websiteID': 1,
          'operate': 'edit',
          'scope': 'root',
          'username': 'alice',
          'password': r'NewPass1!',
          'remark': 'ops2',
        },
      ]);
      expect(find.text('ops2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('全局开关经确认后写入 enable 或 disable 并刷新', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        authUsers: kAuthUserEntries,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(
        find.text('Disable basic authentication for this website?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.authUpdates, isEmpty);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(repository.authUpdates, <Map<String, dynamic>>[
        <String, dynamic>{
          'websiteID': 1,
          'operate': 'disable',
          'scope': 'root',
          'username': '',
          'password': '',
          'remark': '',
        },
      ]);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
        reason: '保存后重新加载 enable 字段',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('路径认证页签渲染规则卡与空态', (tester) async {
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(
            authUsers: kAuthUserEntries,
            pathAuthUsers: kPathAuthEntries,
          ),
        ),
      );

      await tester.tap(find.text('Path authentication'));
      await tester.pumpAndSettle();
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('admin-area'), findsOneWidget);
      expect(find.text('/admin · ops · ops only'), findsOneWidget);
      expect(find.byTooltip('Actions for admin-area'), findsOneWidget);
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.lock_outline);
      expect(badge.color, AppDesignTokens.accentOrange);

      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          key: const ValueKey('auth-empty'),
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(),
        ),
      );
      await tester.tap(find.text('Path authentication'));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No path authentication rules'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('路径认证悬浮按钮创建并校验必填与密码规则', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );
      await tester.tap(find.text('Path authentication'));
      await tester.pumpAndSettle();

      expect(find.text('Add path'), findsOneWidget);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Add path'),
        ),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNWidgets(5));

      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Name is required.'), findsOneWidget);
      expect(find.text('Path is required.'), findsOneWidget);
      expect(find.text('Username is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(repository.pathAuthUpdates, isEmpty);

      await tester.enterText(find.byType(TextField).at(0), 'admin-area');
      await tester.enterText(find.byType(TextField).at(1), '/admin');
      await tester.enterText(find.byType(TextField).at(2), 'ops');
      await tester.enterText(find.byType(TextField).at(3), 'bad pass');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Password may only contain letters, digits and '
          r'_-.@$!%*?& (max 72 characters).',
        ),
        findsOneWidget,
      );
      expect(repository.pathAuthUpdates, isEmpty);

      await tester.enterText(find.byType(TextField).at(3), r'PathPass1!');
      await tester.enterText(find.byType(TextField).at(4), 'qa');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(repository.pathAuthUpdates, <Map<String, dynamic>>[
        <String, dynamic>{
          'websiteID': 1,
          'operate': 'create',
          'name': 'admin-area',
          'path': '/admin',
          'username': 'ops',
          'password': r'PathPass1!',
          'remark': 'qa',
        },
      ]);
      expect(find.text('admin-area'), findsOneWidget);
      expect(find.text('/admin · ops · qa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('路径认证编辑时名称与路径固定并提交更新', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repository = FakeWebsiteConfigRepository(
        pathAuthUsers: kPathAuthEntries,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );
      await tester.tap(find.text('Path authentication'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Actions for admin-area'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text('The password cannot be echoed. Editing resets the password.'),
        findsOneWidget,
      );
      final nameField = tester.widget<TextField>(find.byType(TextField).at(0));
      final pathField = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(nameField.enabled, isFalse);
      expect(nameField.controller?.text, 'admin-area');
      expect(pathField.enabled, isFalse);
      expect(pathField.controller?.text, '/admin');
      expect(
        tester.widget<TextField>(find.byType(TextField).at(3)).controller?.text,
        isEmpty,
      );

      await tester.enterText(find.byType(TextField).at(3), r'NewPath1!');
      await tester.enterText(find.byType(TextField).at(4), 'ops2');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(repository.pathAuthUpdates, <Map<String, dynamic>>[
        <String, dynamic>{
          'websiteID': 1,
          'operate': 'edit',
          'name': 'admin-area',
          'path': '/admin',
          'username': 'ops',
          'password': r'NewPath1!',
          'remark': 'ops2',
        },
      ]);
      expect(find.text('/admin · ops · ops2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('路径认证删除取消不发请求，确认后按名称删除', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        pathAuthUsers: kPathAuthEntries,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );
      await tester.tap(find.text('Path authentication'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Actions for admin-area'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Delete path authentication rule admin-area? '
          'This cannot be undone.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.pathAuthUpdates, isEmpty);
      expect(find.byType(AppCard), findsOneWidget);

      await tester.tap(find.byTooltip('Actions for admin-area'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.pathAuthUpdates, <Map<String, dynamic>>[
        <String, dynamic>{
          'websiteID': 1,
          'operate': 'delete',
          'name': 'admin-area',
          'path': '/admin',
          'username': 'ops',
          'password': '',
          'remark': 'ops only',
        },
      ]);
      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No path authentication rules'), findsOneWidget);
      expect(find.text('admin-area'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
