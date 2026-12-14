import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/features/onboarding/coach_mark_overlay.dart';
import 'package:onepanel_client/features/onboarding/onboarding_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 引导步骤总数，与 `OnboardingPage` 内的页表长度一致。
const int _slideCount = 4;

/// 三断点布局用例的尺寸与宿主平台组合。
const List<(String, Size, TargetPlatform)> _breakpoints = [
  ('手机 390x844', Size(390, 844), TargetPlatform.android),
  ('平板 820x1180', Size(820, 1180), TargetPlatform.iOS),
  ('桌面 1280x800', Size(1280, 800), TargetPlatform.macOS),
];

/// 引导页与教练标记浮层共用的应用外壳。
Widget _appShell(Widget home) {
  return MaterialApp(
    theme: AppTheme.getLightTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: home,
  );
}

/// 按逻辑尺寸渲染 [home] 并等待首帧完成。
Future<void> _pumpHome(
  WidgetTester tester, {
  required Size logicalSize,
  required Widget home,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_appShell(home));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// 渲染引导页首步。
Future<void> _pumpOnboarding(
  WidgetTester tester, {
  Size logicalSize = const Size(390, 844),
}) async {
  await _pumpHome(
    tester,
    logicalSize: logicalSize,
    home: const OnboardingPage(),
  );
}

/// 渲染引导页末步：连续点按「下一步」走完全部分页。
Future<void> _pumpOnboardingLastStep(WidgetTester tester) async {
  for (var page = 1; page < _slideCount; page++) {
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }
  expect(find.text('Start'), findsOneWidget);
}

/// 教练标记浮层的宿主页面：目标控件位于顶部，浮层覆盖整个页面。
Widget _coachMarkHost(GlobalKey targetKey) {
  return Scaffold(
    body: Stack(
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 24),
            child: FilledButton(
              key: targetKey,
              onPressed: () {},
              child: const Text('Add server'),
            ),
          ),
        ),
        CoachMarkOverlay(
          steps: <CoachMarkStep>[
            CoachMarkStep(
              targetKey: targetKey,
              title: 'Add your first server',
              description: 'Fill in the panel address and API key to start.',
            ),
          ],
          onFinished: () {},
        ),
      ],
    ),
  );
}

/// 渲染教练标记浮层。
///
/// 首帧里目标控件尚未完成布局，浮层取不到目标矩形；再渲染一帧模拟步骤在目标
/// 就绪后到达的状态，让蒙版按目标区域挖孔。
Future<void> _pumpCoachMark(WidgetTester tester) async {
  final targetKey = GlobalKey();
  await _pumpHome(
    tester,
    logicalSize: const Size(390, 844),
    home: _coachMarkHost(targetKey),
  );
  await tester.pumpWidget(_appShell(_coachMarkHost(targetKey)));
  await tester.pump();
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

/// 断言当前渲染结果没有缺少语义标签的可点击节点。
Future<void> _expectNoUnlabeledTappable(WidgetTester tester) async {
  final unlabeled = _violationsOfKind(
    await collectTappableA11yViolations(tester),
    kUnlabeledViolationKind,
  );
  expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
}

/// 断言当前渲染结果没有触控目标过小的可点击节点。
Future<void> _expectNoSmallTappable(WidgetTester tester) async {
  final tooSmall = _violationsOfKind(
    await collectTappableA11yViolations(tester),
    kSmallTapTargetViolationKind,
  );
  expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('引导页语义标签', () {
    testWidgets('首步没有可点击节点缺少语义标签', (tester) async {
      await _pumpOnboarding(tester);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(OnboardingPage)),
      );

      expect(find.text(l10n.onboardingTitle1), findsOneWidget);

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到跳过、下一步与四个分页指示点，避免违规列表为空时形成假通过。
      expect(names, contains('Skip'), reason: names.join('\n'));
      expect(names, contains('Next'), reason: names.join('\n'));
      for (var page = 1; page <= _slideCount; page++) {
        expect(
          names,
          contains('$page / $_slideCount'),
          reason: names.join('\n'),
        );
      }

      await _expectNoUnlabeledTappable(tester);
    });

    testWidgets('末步没有可点击节点缺少语义标签', (tester) async {
      await _pumpOnboarding(tester);
      await _pumpOnboardingLastStep(tester);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(OnboardingPage)),
      );

      expect(find.text(l10n.onboardingTitle4), findsOneWidget);

      final names = await _tappableNames(tester);
      expect(names, contains('Skip'), reason: names.join('\n'));
      expect(names, contains('Start'), reason: names.join('\n'));
      expect(names, contains('Back'), reason: names.join('\n'));
      expect(
        names,
        contains('$_slideCount / $_slideCount'),
        reason: names.join('\n'),
      );

      await _expectNoUnlabeledTappable(tester);
    });
  });

  group('教练标记浮层语义标签', () {
    testWidgets('关闭按钮与遮罩没有可点击节点缺少语义标签', (tester) async {
      await _pumpCoachMark(tester);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(CoachMarkOverlay)),
      );

      expect(find.byType(CoachMarkOverlay), findsOneWidget);
      // 目标控件就绪后蒙版按目标区域挖孔，高亮环存在说明走的是挖孔分支。
      expect(find.byKey(const Key('coachmark-highlight')), findsOneWidget);
      expect(find.text(l10n.coachDone), findsOneWidget);

      final names = await _tappableNames(tester);
      expect(names, contains('Add server'), reason: names.join('\n'));
      expect(names, contains(l10n.onboardingSkip), reason: names.join('\n'));
      expect(names, contains(l10n.coachDone), reason: names.join('\n'));
      // 蒙版与高亮环是装饰层：语义树里只应出现目标按钮与气泡内两个操作按钮，
      // 多出的节点意味着蒙版生成了无名的可点击区域。
      expect(names, hasLength(3), reason: names.join('\n'));

      await _expectNoUnlabeledTappable(tester);
    });
  });

  group('引导页触控目标', () {
    testWidgets('首步可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpOnboarding(tester);

      final names = await _tappableNames(tester);
      expect(names, contains('Next'), reason: names.join('\n'));
      expect(names, contains('Skip'), reason: names.join('\n'));
      // 分页指示点也参与触控目标判定，逐个确认它们在遍历范围内。
      for (var page = 1; page <= _slideCount; page++) {
        expect(
          names,
          contains('$page / $_slideCount'),
          reason: names.join('\n'),
        );
      }

      await _expectNoSmallTappable(tester);
    });

    testWidgets('末步可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpOnboarding(tester);
      await _pumpOnboardingLastStep(tester);

      final names = await _tappableNames(tester);
      expect(names, contains('Start'), reason: names.join('\n'));
      expect(names, contains('Back'), reason: names.join('\n'));

      await _expectNoSmallTappable(tester);
    });
  });

  group('教练标记浮层触控目标', () {
    testWidgets('可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpCoachMark(tester);

      final names = await _tappableNames(tester);
      expect(names, contains('Add server'), reason: names.join('\n'));

      await _expectNoSmallTappable(tester);
    });
  });

  group('引导页三断点布局', () {
    for (final (label, size, platform) in _breakpoints) {
      testWidgets('$label 引导页无溢出且关键操作命中', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        try {
          await _pumpOnboarding(tester, logicalSize: size);

          expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

          final firstNames = await _tappableNames(tester);
          expect(firstNames, contains('Next'), reason: firstNames.join('\n'));
          expect(firstNames, contains('Skip'), reason: firstNames.join('\n'));
          expect(
            find.text('Next').hitTestable(),
            findsOneWidget,
            reason: '$label 下一步不可点',
          );
          expect(
            find.text('Skip').hitTestable(),
            findsOneWidget,
            reason: '$label 跳过不可点',
          );

          await _pumpOnboardingLastStep(tester);

          expect(
            tester.takeException(),
            isNull,
            reason: '$label 末步出现布局异常',
          );
          expect(
            find.text('Start').hitTestable(),
            findsOneWidget,
            reason: '$label 完成不可点',
          );

          final lastNames = await _tappableNames(tester);
          expect(lastNames, contains('Start'), reason: lastNames.join('\n'));
          expect(lastNames, contains('Back'), reason: lastNames.join('\n'));

          await _expectNoSmallTappable(tester);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
  });
}
