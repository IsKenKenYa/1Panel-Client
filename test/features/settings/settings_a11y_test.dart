import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/app_settings_controller.dart';
import 'package:onepanel_client/core/services/app_update/app_update_controller.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/core/theme/theme_controller.dart';
import 'package:onepanel_client/features/settings/pages/about_page.dart';
import 'package:onepanel_client/features/settings/pages/settings_page.dart';
import 'package:onepanel_client/features/settings/pages/theme_settings_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 无障碍走查页面的高度：设置类页面内容较长，用高视口让每个设置项都参与渲染，
/// 避免可点击节点因为落在视口外而逃过遍历。
const Size _tallPage = Size(390, 2400);

/// 三断点布局的固定尺寸与宿主平台。
const List<(String, Size, TargetPlatform)> _breakpoints = <(
  String,
  Size,
  TargetPlatform
)>[
  ('手机 390x844', Size(390, 844), TargetPlatform.android),
  ('平板 820x1180', Size(820, 1180), TargetPlatform.iOS),
  ('桌面 1280x800', Size(1280, 800), TargetPlatform.macOS),
];

/// 外观设置页在「系统配色可用」状态下传入的方案。
final ColorScheme _systemPalette = ColorScheme.fromSeed(seedColor: Colors.orange);

/// 在指定宿主平台上执行用例正文，结束时恢复默认平台。
///
/// 断点判定读 `defaultTargetPlatform`，测试环境默认按 Android 处理，只有显式设置
/// 覆盖值才能渲染出平板与桌面布局。
Future<void> _runOnPlatform(
  TargetPlatform platform,
  Future<void> Function() body,
) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

List<String> _violationsOfKind(List<String> violations, String kind) {
  return violations
      .where((violation) => violation.startsWith(kind))
      .toList(growable: false);
}

/// 可点击节点的可访问名称：优先取 `label`，没有时取 `tooltip`。
Future<List<String>> _tappableNames(WidgetTester tester) async {
  final nodes = await collectTappableNodes(tester);
  final names = <String>[];
  for (final node in nodes) {
    final data = node.getSemanticsData();
    final label = data.label.trim();
    names.add(label.isNotEmpty ? label : data.tooltip.trim());
  }
  return names;
}

/// 收集开关与单选行的 (可访问名称, 选中状态)。
///
/// 读屏只能播报合并后的语义节点，因此名称里必须带上所属设置项的标题，才能区分
/// 「哪个设置项的开关」。
Future<List<(String, bool)>> _toggleStates(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.pump();
    final states = <(String, bool)>[];
    for (final view in tester.binding.renderViews) {
      final root = view.owner?.semanticsOwner?.rootSemanticsNode;
      if (root == null) {
        continue;
      }
      void walk(SemanticsNode node) {
        node.visitChildren((SemanticsNode child) {
          walk(child);
          return true;
        });
        if (node.isMergedIntoParent || node.isInvisible) {
          return;
        }
        final data = node.getSemanticsData();
        final flags = data.flagsCollection;
        if (flags.isHidden) {
          return;
        }
        final hasCheckState = flags.isChecked != CheckedState.none;
        final hasToggleState = flags.isToggled != Tristate.none;
        if (!hasCheckState && !hasToggleState) {
          return;
        }
        states.add((
          data.label.trim(),
          flags.isChecked == CheckedState.isTrue ||
              flags.isToggled == Tristate.isTrue,
        ));
      }

      walk(root);
    }
    return states;
  } finally {
    handle.dispose();
  }
}

/// 断言可点击名称里存在以 [expected] 开头的条目。
///
/// `ListTile` 的合并语义会把标题与副标题拼成一个名称，因此按前缀比对。
void _expectEntry(List<String> names, String expected) {
  expect(
    names,
    anyElement(startsWith(expected)),
    reason: '设置项「$expected」在可点击语义名称里缺失\n${names.join('\n')}',
  );
}

/// 断言渲染出来的控件不小于无障碍触控目标下限。
void _expectTargetSize(WidgetTester tester, Finder finder, String label) {
  expect(finder, findsWidgets, reason: '$label 没有渲染出来');
  for (var index = 0; index < finder.evaluate().length; index++) {
    final size = tester.getSize(finder.at(index));
    expect(
      size.width >= kMinimumTappableLogicalSize &&
          size.height >= kMinimumTappableLogicalSize,
      isTrue,
      reason: '$label 命中区实测 ${size.width}x${size.height} 逻辑像素，'
          '小于 ${kMinimumTappableLogicalSize.toStringAsFixed(0)}x'
          '${kMinimumTappableLogicalSize.toStringAsFixed(0)}',
    );
  }
}

/// 逐个核对图标按钮的命中区，并确认它们各自带上了预期的 tooltip 名称。
///
/// 纯图标按钮没有可见文字，tooltip 是唯一的可访问名称来源。
void _expectIconButtonTargets(
  WidgetTester tester,
  List<String> expectedTooltips,
) {
  final buttons = find.byType(IconButton);
  expect(buttons, findsWidgets, reason: '页面没有渲染出图标按钮');
  final tooltips = <String>[];
  for (var index = 0; index < buttons.evaluate().length; index++) {
    final button = tester.widget<IconButton>(buttons.at(index));
    final size = tester.getSize(buttons.at(index));
    expect(
      size.width >= kMinimumTappableLogicalSize &&
          size.height >= kMinimumTappableLogicalSize,
      isTrue,
      reason: '图标按钮 tooltip=${button.tooltip} 命中区实测 '
          '${size.width}x${size.height} 逻辑像素，'
          '小于 ${kMinimumTappableLogicalSize.toStringAsFixed(0)}x'
          '${kMinimumTappableLogicalSize.toStringAsFixed(0)}',
    );
    if (button.tooltip != null) {
      tooltips.add(button.tooltip!);
    }
  }
  for (final expected in expectedTooltips) {
    expect(
      tooltips,
      contains(expected),
      reason: '图标按钮缺少名称「$expected」\n${tooltips.join('\n')}',
    );
  }
}

/// 渲染设置主页。
///
/// [emptySearch] 为真时在搜索框输入不命中的关键词，渲染「无匹配设置」空态。
Future<void> _pumpSettingsPage(
  WidgetTester tester, {
  Size logicalSize = _tallPage,
  bool emptySearch = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final settings = AppSettingsController();
  addTearDown(settings.dispose);

  await tester.pumpWidget(
    ChangeNotifierProvider<AppSettingsController>.value(
      value: settings,
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const SettingsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  if (emptySearch) {
    await tester.enterText(find.byType(TextField), 'no-such-setting');
    await tester.pumpAndSettle();
  }
}

/// 渲染外观设置页。
///
/// [withSystemPalette] 为真时设备提供了系统配色，页面渲染动态色开关；为假时页面
/// 停在「无系统配色」的默认分支，渲染主题色选择。
Future<void> _pumpThemeSettingsPage(
  WidgetTester tester, {
  Size logicalSize = _tallPage,
  required bool withSystemPalette,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final themeController = ThemeController();
  addTearDown(themeController.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeController>.value(value: themeController),
        Provider<ColorScheme?>.value(
          value: withSystemPalette ? _systemPalette : null,
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const ThemeSettingsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// 渲染关于页。
///
/// [withUpdateController] 为真时注入更新控制器，页面渲染版本信息与应用更新分区；
/// 为假时页面停在「未接入更新控制器」的默认分支，更新分区不参与渲染。
Future<void> _pumpAboutPage(
  WidgetTester tester, {
  Size logicalSize = _tallPage,
  required bool withUpdateController,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final update = AppUpdateController();
  addTearDown(update.dispose);

  final app = MaterialApp(
    theme: AppTheme.getLightTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: const AboutPage(),
  );

  await tester.pumpWidget(
    withUpdateController
        ? ChangeNotifierProvider<AppUpdateController>.value(
            value: update,
            child: app,
          )
        : app,
  );
  await tester.pumpAndSettle();
}

AppLocalizations _l10nOf(WidgetTester tester, Type pageType) {
  return AppLocalizations.of(tester.element(find.byType(pageType)));
}

/// 设置主页的分组入口标题，逐项参与名称与命中区核对。
List<String> _settingsEntryTitles(AppLocalizations l10n) {
  return <String>[
    l10n.settingsThemeDisplay,
    l10n.settingsUIRenderMode,
    l10n.settingsLanguage,
    l10n.settingsAppLock,
    l10n.settingsCacheTitle,
    l10n.settingsServerManagement,
    l10n.settingsUpdateTitle,
    l10n.settingsFeedbackCenterTitle,
    l10n.settingsResetOnboarding,
    l10n.settingsLegalCenterTitle,
    l10n.settingsAbout,
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
    PackageInfo.setMockInitialValues(
      appName: 'KenPanel',
      packageName: 'com.iskenkenya.onepanel',
      version: '0.5.0-alpha.1',
      buildNumber: '42',
      buildSignature: '',
    );
  });

  group('设置主页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpSettingsPage(tester);

      final l10n = _l10nOf(tester, SettingsPage);
      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了每个设置项，避免违规列表为空时形成假通过。
      for (final title in _settingsEntryTitles(l10n)) {
        _expectEntry(names, title);
      }
      expect(find.byType(TextField), findsOneWidget);

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('搜索无匹配空态没有可点击节点缺少语义标签', (tester) async {
      await _pumpSettingsPage(tester, emptySearch: true);

      final l10n = _l10nOf(tester, SettingsPage);
      // 空态下分组列表被过滤掉，只剩搜索框与清空按钮。
      expect(find.text(l10n.settingsSearchEmpty), findsOneWidget);
      expect(find.text(l10n.settingsAbout), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains(l10n.commonClear), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('设置主页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpSettingsPage(tester);

      final l10n = _l10nOf(tester, SettingsPage);
      final names = await _tappableNames(tester);
      expect(find.text(l10n.settingsThemeDisplay), findsOneWidget);
      _expectEntry(names, l10n.settingsThemeDisplay);

      // 逐个设置项行核对命中区，而不是只看违规列表。
      for (final title in _settingsEntryTitles(l10n)) {
        _expectTargetSize(
          tester,
          find.widgetWithText(ListTile, title),
          '设置项「$title」',
        );
      }

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('搜索无匹配空态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpSettingsPage(tester, emptySearch: true);

      final l10n = _l10nOf(tester, SettingsPage);
      final names = await _tappableNames(tester);
      expect(names, contains(l10n.commonClear), reason: names.join('\n'));
      _expectTargetSize(
        tester,
        find.byTooltip(l10n.commonClear),
        '搜索清空按钮',
      );

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('设置主页三断点布局', () {
    for (final (label, size, platform) in _breakpoints) {
      testWidgets('$label 设置主页无溢出且关键操作命中', (tester) async {
        await _runOnPlatform(platform, () async {
          await _pumpSettingsPage(tester, logicalSize: size);

          expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

          final l10n = _l10nOf(tester, SettingsPage);
          final names = await _tappableNames(tester);
          _expectEntry(names, l10n.settingsThemeDisplay);
          expect(
            find.text(l10n.settingsThemeDisplay).hitTestable(),
            findsWidgets,
            reason: '$label 主题入口不可点',
          );
          expect(find.byType(TextField), findsOneWidget);

          // 分组列表在三个断点下都能滚动到「关于」入口并命中最末一项操作。
          await tester.scrollUntilVisible(
            find.text(l10n.settingsAbout),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');
          expect(
            find.text(l10n.settingsAbout).hitTestable(),
            findsOneWidget,
            reason: '$label 关于入口不可点',
          );

          final tooSmall = _violationsOfKind(
            await collectTappableA11yViolations(tester),
            kSmallTapTargetViolationKind,
          );
          expect(
            tooSmall,
            isEmpty,
            reason: '$label 触控目标过小\n${tooSmall.join('\n')}',
          );
        });
      });
    }
  });

  group('外观设置页语义标签', () {
    testWidgets('有系统配色状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpThemeSettingsPage(tester, withSystemPalette: true);

      final l10n = _l10nOf(tester, ThemeSettingsPage);
      final names = await _tappableNames(tester);
      // 主题模式单选、动态色开关与减少动画开关都必须以设置项标题作为名称。
      _expectEntry(names, l10n.themeSystem);
      _expectEntry(names, l10n.themeLight);
      _expectEntry(names, l10n.themeDark);
      _expectEntry(names, l10n.themeDynamicColor);
      _expectEntry(names, l10n.settingsTextScaleLarge);
      _expectEntry(names, l10n.settingsTextScaleExtraLarge);
      _expectEntry(names, l10n.settingsReduceMotion);

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('无系统配色默认状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpThemeSettingsPage(tester, withSystemPalette: false);

      final l10n = _l10nOf(tester, ThemeSettingsPage);
      // 无系统配色时不渲染动态色开关，改为渲染主题色选择。
      expect(
        find.widgetWithText(SwitchListTile, l10n.themeDynamicColor),
        findsNothing,
      );
      expect(find.byType(IconButton), findsWidgets);

      final names = await _tappableNames(tester);
      _expectEntry(names, l10n.themeSystem);
      _expectEntry(names, l10n.settingsReduceMotion);
      // 主题色按钮的名称来自色值 tooltip，逐色核对存在性。
      expect(names, contains('#2196F3'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('外观设置页开关与单选的可访问状态', () {
    testWidgets('开关与单选都带所属设置项名称与选中状态', (tester) async {
      await _pumpThemeSettingsPage(tester, withSystemPalette: true);

      final l10n = _l10nOf(tester, ThemeSettingsPage);
      final toggles = await _toggleStates(tester);
      expect(toggles, isNotEmpty, reason: '语义树里没有任何带选中状态的设置项');

      // 动态色开关：名称来自 SwitchListTile 合并语义，必须能区分是哪个设置项的开关。
      final dynamicColor = toggles
          .where((state) => state.$1.startsWith(l10n.themeDynamicColor))
          .toList(growable: false);
      expect(
        dynamicColor,
        hasLength(1),
        reason: '动态色开关语义节点数量为 ${dynamicColor.length}\n'
            '${toggles.map((state) => state.$1).join('\n')}',
      );
      expect(dynamicColor.single.$2, isTrue, reason: '动态色默认开启');

      // 减少动画开关同样带设置项名称，默认关闭。
      final reduceMotion = toggles
          .where((state) => state.$1.startsWith(l10n.settingsReduceMotion))
          .toList(growable: false);
      expect(reduceMotion, hasLength(1));
      expect(reduceMotion.single.$2, isFalse);

      // 主题模式单选：当前为跟随系统，其余两项未选中。
      expect(
        toggles
            .firstWhere((state) => state.$1.startsWith(l10n.themeSystem))
            .$2,
        isTrue,
      );
      expect(
        toggles.firstWhere((state) => state.$1.startsWith(l10n.themeLight)).$2,
        isFalse,
      );
      expect(
        toggles.firstWhere((state) => state.$1.startsWith(l10n.themeDark)).$2,
        isFalse,
      );
    });
  });

  group('外观设置页触控目标', () {
    testWidgets('有系统配色状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpThemeSettingsPage(tester, withSystemPalette: true);

      final l10n = _l10nOf(tester, ThemeSettingsPage);
      final names = await _tappableNames(tester);
      _expectEntry(names, l10n.settingsReduceMotion);

      // 逐个开关与单选行核对命中区。
      _expectTargetSize(
        tester,
        find.widgetWithText(SwitchListTile, l10n.themeDynamicColor),
        '动态色开关行',
      );
      _expectTargetSize(
        tester,
        find.widgetWithText(SwitchListTile, l10n.settingsReduceMotion),
        '减少动画开关行',
      );
      _expectTargetSize(
        tester,
        find.widgetWithText(RadioListTile<ThemeMode>, l10n.themeSystem),
        '主题模式单选行',
      );

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('无系统配色默认状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpThemeSettingsPage(tester, withSystemPalette: false);

      final names = await _tappableNames(tester);
      expect(names, contains('#2196F3'), reason: names.join('\n'));

      // 主题色按钮成排渲染，逐个核对命中区。
      _expectTargetSize(tester, find.byType(IconButton), '主题色按钮');

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('外观设置页三断点布局', () {
    for (final (label, size, platform) in _breakpoints) {
      testWidgets('$label 外观设置页无溢出且关键操作命中', (tester) async {
        await _runOnPlatform(platform, () async {
          await _pumpThemeSettingsPage(
            tester,
            logicalSize: size,
            withSystemPalette: true,
          );

          expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

          final l10n = _l10nOf(tester, ThemeSettingsPage);
          final names = await _tappableNames(tester);
          _expectEntry(names, l10n.themeSystem);
          _expectEntry(names, l10n.themeDynamicColor);

          // 页面最下方的减少动画开关在三个断点下都必须能滚动命中。
          await tester.scrollUntilVisible(
            find.widgetWithText(SwitchListTile, l10n.settingsReduceMotion),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');
          expect(
            find.widgetWithText(SwitchListTile, l10n.settingsReduceMotion)
                .hitTestable(),
            findsOneWidget,
            reason: '$label 减少动画开关不可点',
          );

          final tooSmall = _violationsOfKind(
            await collectTappableA11yViolations(tester),
            kSmallTapTargetViolationKind,
          );
          expect(
            tooSmall,
            isEmpty,
            reason: '$label 触控目标过小\n${tooSmall.join('\n')}',
          );
        });
      });
    }
  });

  group('关于页语义标签', () {
    testWidgets('有版本与更新数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpAboutPage(tester, withUpdateController: true);

      final l10n = _l10nOf(tester, AboutPage);
      expect(find.text('0.5.0-alpha.1 (42)'), findsOneWidget);

      final names = await _tappableNames(tester);
      // 信息行的复制、打开操作只靠 tooltip 提供名称，必须逐个覆盖。
      _expectEntry(names, l10n.aboutLinkOpenAction);
      _expectEntry(names, l10n.commonCopy);
      _expectEntry(names, l10n.aboutUpdateCheckAction);
      _expectEntry(names, l10n.aboutUpdateDetailsAction);
      _expectEntry(names, l10n.aboutFeedbackAction);
      _expectEntry(names, l10n.aboutReleaseAction);
      _expectEntry(names, l10n.aboutRepositoryOpenAction);

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('无更新控制器默认状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpAboutPage(tester, withUpdateController: false);

      final l10n = _l10nOf(tester, AboutPage);
      // 未接入更新控制器时更新分区不渲染。
      expect(find.text(l10n.aboutUpdateCheckAction), findsNothing);

      final names = await _tappableNames(tester);
      _expectEntry(names, l10n.aboutLinkOpenAction);
      _expectEntry(names, l10n.commonCopy);
      _expectEntry(names, l10n.aboutReleaseAction);
      _expectEntry(names, l10n.aboutRepositoryOpenAction);

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('关于页触控目标', () {
    testWidgets('有版本与更新数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpAboutPage(tester, withUpdateController: true);

      final l10n = _l10nOf(tester, AboutPage);
      final names = await _tappableNames(tester);
      expect(names, contains(l10n.aboutLinkOpenAction), reason: names.join('\n'));

      // 信息行里的图标按钮只能用 tooltip 命名，逐个核对命中区。
      _expectIconButtonTargets(
        tester,
        <String>[l10n.aboutLinkOpenAction, l10n.commonCopy],
      );

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('无更新控制器默认状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpAboutPage(tester, withUpdateController: false);

      final l10n = _l10nOf(tester, AboutPage);
      final names = await _tappableNames(tester);
      expect(names, contains(l10n.commonCopy), reason: names.join('\n'));

      _expectIconButtonTargets(
        tester,
        <String>[l10n.aboutLinkOpenAction, l10n.commonCopy],
      );

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('关于页三断点布局', () {
    for (final (label, size, platform) in _breakpoints) {
      testWidgets('$label 关于页无溢出且关键操作命中', (tester) async {
        await _runOnPlatform(platform, () async {
          await _pumpAboutPage(
            tester,
            logicalSize: size,
            withUpdateController: true,
          );

          expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

          final l10n = _l10nOf(tester, AboutPage);
          final scrollable = find.byType(Scrollable).first;

          // 构建信息分区的官方站点行带复制与打开两个操作，滚动到该行后必须命中。
          await tester.scrollUntilVisible(
            find.text(l10n.aboutOfficialDomainLabel),
            300,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');
          expect(
            find.byTooltip(l10n.aboutLinkOpenAction).hitTestable(),
            findsWidgets,
            reason: '$label 打开官方站点不可点',
          );
          expect(
            find.byTooltip(l10n.commonCopy).hitTestable(),
            findsWidgets,
            reason: '$label 复制不可点',
          );

          // 项目分区的反馈与发行版入口必须命中。
          await tester.scrollUntilVisible(
            find.text(l10n.aboutFeedbackAction),
            300,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.aboutFeedbackAction).hitTestable(),
            findsOneWidget,
            reason: '$label 反馈入口不可点',
          );

          // 仓库分区在页面末尾，打开仓库入口必须命中。
          await tester.scrollUntilVisible(
            find.text(l10n.aboutRepositoryOpenAction),
            300,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.aboutRepositoryOpenAction).hitTestable(),
            findsOneWidget,
            reason: '$label 打开仓库不可点',
          );

          final tooSmall = _violationsOfKind(
            await collectTappableA11yViolations(tester),
            kSmallTapTargetViolationKind,
          );
          expect(
            tooSmall,
            isEmpty,
            reason: '$label 触控目标过小\n${tooSmall.join('\n')}',
          );
        });
      });
    }
  });
}
