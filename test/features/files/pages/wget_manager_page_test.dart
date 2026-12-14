import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/files/file_transfer_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/features/files/wget_manager_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

class _FakeTransferService extends FileTransferService {
  _FakeTransferService({
    this.items = const <Map<String, dynamic>>[],
    this.failLoad = false,
    this.pending,
  });

  List<Map<String, dynamic>> items;
  bool failLoad;
  final Completer<Map<String, dynamic>>? pending;
  final List<String> stoppedKeys = <String>[];

  @override
  Future<Map<String, dynamic>> getWgetProcess() async {
    if (pending != null) {
      return pending!.future;
    }
    if (failLoad) {
      throw Exception('wget load failed');
    }
    return <String, dynamic>{
      'data': List<Map<String, dynamic>>.of(items),
    };
  }

  @override
  Future<void> stopWget(String key) async {
    stoppedKeys.add(key);
    items = items
        .where((item) => item['key'] != key)
        .toList(growable: false);
  }
}

const List<Map<String, dynamic>> _wgetEntries = <Map<String, dynamic>>[
  <String, dynamic>{
    'key': 'k1',
    'name': 'ubuntu.iso',
    'url': 'https://example.com/ubuntu.iso',
    'status': 'running',
  },
  <String, dynamic>{
    'key': 'k2',
    'name': 'debian.iso',
    'url': 'https://example.com/debian.iso',
    'status': 'done',
  },
];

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
  testWidgets('加载中显示骨架屏', (tester) async {
    final pending = Completer<Map<String, dynamic>>();
    await _pumpPage(
      tester,
      WgetManagerPage(service: _FakeTransferService(pending: pending)),
      settle: false,
    );

    expect(find.byType(AppSkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(AppCard), findsNothing);
  });

  testWidgets('下载条目用 AppCard 渲染并区分进行中与已完成', (tester) async {
    await _pumpPage(
      tester,
      WgetManagerPage(
        service: _FakeTransferService(items: _wgetEntries),
      ),
    );

    expect(find.byType(AppCard), findsNWidgets(2));
    expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
    expect(find.text('WGET Downloads'), findsOneWidget);
    expect(find.text('ubuntu.iso'), findsOneWidget);
    expect(find.text('https://example.com/ubuntu.iso'), findsOneWidget);
    expect(find.text('debian.iso'), findsOneWidget);
    expect(find.byTooltip('Stop'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);

    final badges = tester
        .widgetList<SectionEntryIconBadge>(find.byType(SectionEntryIconBadge))
        .toList(growable: false);
    expect(
      badges.map((badge) => badge.icon).toList(),
      <IconData>[Icons.downloading_outlined, Icons.download_done_outlined],
    );
    expect(
      badges.map((badge) => badge.color).toList(),
      <Color>[AppDesignTokens.info, AppDesignTokens.success],
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('停止下载调用服务并刷新列表', (tester) async {
    final service = _FakeTransferService(items: _wgetEntries);
    await _pumpPage(tester, WgetManagerPage(service: service));

    await tester.tap(find.byTooltip('Stop'));
    await tester.pumpAndSettle();

    expect(service.stoppedKeys, <String>['k1']);
    expect(find.byType(AppCard), findsOneWidget);
    expect(find.text('ubuntu.iso'), findsNothing);
    expect(find.text('debian.iso'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('空列表使用标准空态组件', (tester) async {
    await _pumpPage(tester, WgetManagerPage(service: _FakeTransferService()));

    expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
    expect(find.text('No active downloads'), findsOneWidget);
    expect(find.byType(AppCard), findsNothing);
  });

  testWidgets('加载失败使用标准错误态并可重试', (tester) async {
    final service = _FakeTransferService(
      items: _wgetEntries,
      failLoad: true,
    );
    await _pumpPage(tester, WgetManagerPage(service: service));

    expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
    expect(find.text('Failed to load'), findsOneWidget);
    expect(find.textContaining('wget load failed'), findsOneWidget);

    service.failLoad = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byType(ModuleErrorStateWidget), findsNothing);
    expect(find.byType(AppCard), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
