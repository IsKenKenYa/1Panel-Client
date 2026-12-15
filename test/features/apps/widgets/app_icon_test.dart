import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/core/services/apps/app_service.dart';
import 'package:onepanel_client/features/apps/widgets/app_icon.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';

class _MockAppService extends Mock implements AppService {}

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

const List<int> _kValid1x1PngA = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

const List<int> _kValid1x1PngB = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0B, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x60, 0x00, 0x02, 0x00,
  0x00, 0x05, 0x00, 0x01, 0x7A, 0xD6, 0x21, 0xE7, 0x00, 0x00, 0x00, 0x00,
  0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory sandbox;
  late PathProviderPlatform original;

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('app_icon_widget_test');
    original = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
  });

  tearDown(() async {
    PathProviderPlatform.instance = original;
    if (sandbox.existsSync()) await sandbox.delete(recursive: true);
  });

  testWidgets('AppIcon 按面板隔离内存和磁盘缓存且不缓存非图片响应', (tester) async {
    final serviceA = _MockAppService();
    final serviceB = _MockAppService();

    when(() => serviceA.getAppIconPayload('custom-app')).thenAnswer(
      (_) async => AppIconPayload(
        bytes: Uint8List.fromList(_kValid1x1PngA),
        contentType: 'image/png',
      ),
    );
    when(() => serviceB.getAppIconPayload('custom-app')).thenAnswer(
      (_) async => AppIconPayload(
        bytes: Uint8List.fromList(_kValid1x1PngB),
        contentType: 'image/png',
      ),
    );
    when(() => serviceA.getAppIconPayload('broken-app')).thenAnswer(
      (_) async => null,
    );

    await tester.pumpWidget(
      Provider<AppService>.value(
        value: serviceA,
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppIcon(appKey: 'custom-app', panelScope: 'panel-1'),
                AppIcon(appKey: 'broken-app', panelScope: 'panel-1'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    final firstImage = tester.widget<Image>(find.byType(Image));
    expect((firstImage.image as MemoryImage).bytes, _kValid1x1PngA);

    await tester.pumpWidget(
      Provider<AppService>.value(
        value: serviceB,
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppIcon(appKey: 'custom-app', panelScope: 'panel-2'),
                AppIcon(appKey: 'broken-app', panelScope: 'panel-1'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    final secondImage = tester.widget<Image>(find.byType(Image));
    expect((secondImage.image as MemoryImage).bytes, _kValid1x1PngB);
    verify(() => serviceB.getAppIconPayload('custom-app')).called(1);
    verify(() => serviceA.getAppIconPayload('broken-app')).called(1);
  });
}
