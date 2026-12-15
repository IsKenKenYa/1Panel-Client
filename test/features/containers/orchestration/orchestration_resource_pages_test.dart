import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/orchestration/orchestration_service.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/features/containers/orchestration/compose_template_page.dart';
import 'package:onepanel_client/features/containers/orchestration/image_page.dart';
import 'package:onepanel_client/features/containers/orchestration/network_page.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/compose_template_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/image_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/network_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/volume_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/volume_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';

class _FakeOrchestrationService extends OrchestrationService {
  @override
  Future<List<DockerImage>> loadImages() async => const <DockerImage>[];

  @override
  Future<List<DockerNetwork>> loadNetworks() async => const <DockerNetwork>[];

  @override
  Future<List<DockerVolume>> loadVolumes() async => const <DockerVolume>[];

  @override
  Future<List<ContainerTemplate>> loadTemplates() async =>
      const <ContainerTemplate>[];
}

Widget _wrap(Widget child) {
  final service = _FakeOrchestrationService();
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<DockerImageProvider>(
          create: (_) => DockerImageProvider(service: service),
        ),
        ChangeNotifierProvider<NetworkProvider>(
          create: (_) => NetworkProvider(service: service),
        ),
        ChangeNotifierProvider<VolumeProvider>(
          create: (_) => VolumeProvider(service: service),
        ),
        ChangeNotifierProvider<ComposeTemplateProvider>(
          create: (_) => ComposeTemplateProvider(service: service),
        ),
      ],
      child: child,
    ),
  );
}

void main() {
  testWidgets('镜像页在空列表时显示空态', (tester) async {
    await tester.pumpWidget(_wrap(const ImagePage()));
    await tester.pump();

    expect(find.byType(ImagePage), findsOneWidget);
  });

  testWidgets('网络页在空列表时显示空态', (tester) async {
    await tester.pumpWidget(_wrap(const NetworkPage()));
    await tester.pump();

    expect(find.byType(NetworkPage), findsOneWidget);
  });

  testWidgets('存储卷页在空列表时显示空态', (tester) async {
    await tester.pumpWidget(_wrap(const VolumePage()));
    await tester.pump();

    expect(find.byType(VolumePage), findsOneWidget);
  });

  testWidgets('编排模版页在空列表时显示空态', (tester) async {
    await tester.pumpWidget(_wrap(const ComposeTemplatePage()));
    await tester.pump();

    expect(find.byType(ComposeTemplatePage), findsOneWidget);
  });
}
