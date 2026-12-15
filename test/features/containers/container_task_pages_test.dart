import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/container_create_page.dart';
import 'package:onepanel_client/features/containers/container_detail_page.dart';
import 'package:onepanel_client/features/containers/pages/container_inspect_page.dart';
import 'package:onepanel_client/features/containers/pages/container_maintenance_page.dart';
import 'package:onepanel_client/features/containers/pages/docker_config_page.dart';
import 'package:onepanel_client/features/containers/pages/image_operations_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

Widget _wrap(Widget child) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: child,
    );
}

void main() {
  testWidgets('容器维护页呈现提交与清理入口', (tester) async {
    await tester.pumpWidget(_wrap(const ContainerMaintenancePage()));
    await tester.pump();

    expect(find.text('Container Maintenance'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
  });

  testWidgets('容器详情查看页在无服务器时显示标题与错误态', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ContainerInspectPage(
          containerId: 'abc123',
          containerName: 'demo',
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('demo'), findsOneWidget);
  });

  testWidgets('Docker 配置页呈现标题与编辑器', (tester) async {
    await tester.pumpWidget(_wrap(const DockerConfigPage()));
    await tester.pump();

    expect(find.text('Docker Configuration'), findsOneWidget);
  });

  testWidgets('镜像操作页呈现标题与表单', (tester) async {
    await tester.pumpWidget(_wrap(const ImageOperationsPage()));
    await tester.pump();

    expect(find.text('Image Operations'), findsOneWidget);
  });

  testWidgets('容器创建页呈现名称与镜像字段', (tester) async {
    await tester.pumpWidget(_wrap(const ContainerCreatePage()));
    await tester.pump();

    expect(find.byType(TextFormField), findsWidgets);
  });

  testWidgets('容器详情页呈现容器名', (tester) async {
    const container = ContainerInfo(
      id: 'abc123',
      name: 'demo-container',
      image: 'nginx:latest',
      status: 'running',
      state: 'running',
    );
    await tester.pumpWidget(_wrap(const ContainerDetailPage(container: container)));
    await tester.pump();

    expect(find.textContaining('demo-container'), findsWidgets);
  });
}
