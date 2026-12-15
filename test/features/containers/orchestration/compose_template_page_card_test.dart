import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/orchestration/orchestration_service.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/orchestration/compose_template_page.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/compose_template_provider.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:provider/provider.dart';

class _FakeOrchestrationService extends OrchestrationService {
  _FakeOrchestrationService({this.templates = const [], this.fail = false});

  final List<ContainerTemplate> templates;
  bool fail;
  int loadCount = 0;

  @override
  Future<List<ContainerTemplate>> loadTemplates() async {
    loadCount++;
    if (fail) {
      throw Exception('templates-load-failed');
    }
    return templates;
  }
}

Widget _wrap(Widget child, _FakeOrchestrationService service) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: ChangeNotifierProvider<ComposeTemplateProvider>(
      create: (_) => ComposeTemplateProvider(service: service),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  const template = ContainerTemplate(
    id: 7,
    name: 'wordpress',
    description: 'WordPress + MySQL compose stack',
    content: 'services:\n  wordpress:\n    image: wordpress:latest',
    createdAt: '2026-12-14 10:00:00',
    updatedAt: '2026-12-14 10:00:00',
  );

  testWidgets('编排模版条目用 AppCard 渲染并带行标识动作菜单', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ComposeTemplatePage(),
        _FakeOrchestrationService(templates: const [template]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppCard), findsOneWidget);
    expect(find.byType(SectionEntryIconBadge), findsOneWidget);
    expect(find.text('wordpress'), findsOneWidget);
    expect(find.text('WordPress + MySQL compose stack'), findsOneWidget);
    expect(find.textContaining('image: wordpress:latest'), findsOneWidget);
    expect(
      find.byTooltip('Actions for wordpress'),
      findsOneWidget,
      reason: '行内动作菜单按模版名区分，读屏能判断打开的是哪一行',
    );
    expect(
      find.byKey(const ValueKey('compose-template:7')),
      findsOneWidget,
      reason: '行 key 供列表重建与滚动定位使用',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('空列表使用标准空态组件', (tester) async {
    await tester.pumpWidget(
      _wrap(const ComposeTemplatePage(), _FakeOrchestrationService()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
    expect(find.text('No templates'), findsOneWidget);
  });

  testWidgets('加载失败使用标准错误态组件并可重试', (tester) async {
    final service = _FakeOrchestrationService(fail: true);
    await tester.pumpWidget(
      _wrap(
        const ComposeTemplatePage(),
        service,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
    expect(find.byType(AppCard), findsNothing);
    expect(service.loadCount, 1);

    service.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byType(ModuleErrorStateWidget), findsNothing);
    expect(service.loadCount, 2);
    expect(tester.takeException(), isNull);
  });
}
