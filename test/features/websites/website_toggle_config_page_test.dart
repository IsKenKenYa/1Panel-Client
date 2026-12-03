import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/features/websites/pages/website_toggle_config_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

class _FakeWebsiteConfigRepository extends WebsiteConfigRepository {
  _FakeWebsiteConfigRepository({
    this.enable = true,
    this.failLoad = false,
    this.failUpdate = false,
  });

  bool enable;
  final bool failLoad;
  final bool failUpdate;
  int loadCalls = 0;
  final List<Map<String, dynamic>> updates = <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> getCorsConfig(int websiteId) async {
    loadCalls += 1;
    if (failLoad) {
      throw Exception('cors load failed');
    }
    return <String, dynamic>{'websiteId': websiteId, 'enable': enable};
  }

  @override
  Future<Map<String, dynamic>> getLeechConfig(int websiteId) async {
    loadCalls += 1;
    if (failLoad) {
      throw Exception('leech load failed');
    }
    return <String, dynamic>{'websiteId': websiteId, 'enable': enable};
  }

  @override
  Future<void> updateCorsConfig(Map<String, dynamic> request) async {
    if (failUpdate) {
      throw Exception('cors update failed');
    }
    updates.add(request);
    enable = request['enable'] as bool;
  }

  @override
  Future<void> updateLeechConfig(Map<String, dynamic> request) async {
    if (failUpdate) {
      throw Exception('leech update failed');
    }
    updates.add(request);
    enable = request['enable'] as bool;
  }
}

Widget _wrap(Widget page) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: page,
  );
}

void main() {
  testWidgets('CORS 页显示开关键并按仓库值初始化', (tester) async {
    final repository = _FakeWebsiteConfigRepository(enable: true);
    await tester.pumpWidget(
      _wrap(
        WebsiteToggleConfigPage.cors(
          websiteId: 7,
          displayName: 'example.com',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('example.com - CORS'), findsOneWidget);
    final switchTile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(switchTile.value, isTrue);
  });

  testWidgets('切换开关提交请求并重新加载', (tester) async {
    final repository = _FakeWebsiteConfigRepository(enable: true);
    await tester.pumpWidget(
      _wrap(
        WebsiteToggleConfigPage.cors(
          websiteId: 7,
          displayName: 'example.com',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initialLoads = repository.loadCalls;

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(repository.updates, hasLength(1));
    expect(repository.updates.single['websiteId'], 7);
    expect(repository.updates.single['enable'], isFalse);
    expect(repository.loadCalls, initialLoads + 1);
  });

  testWidgets('防盗链页使用自己的标题与开关文案', (tester) async {
    final repository = _FakeWebsiteConfigRepository(enable: false);
    await tester.pumpWidget(
      _wrap(
        WebsiteToggleConfigPage.leech(
          websiteId: 3,
          displayName: 'blog.example',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final localizations = AppLocalizations.of(
      tester.element(find.byType(SwitchListTile)),
    )!;
    expect(
      find.text('blog.example - ${localizations.websiteLeechTitle}'),
      findsOneWidget,
    );
    expect(find.text(localizations.websiteLeechProtection), findsOneWidget);
  });

  testWidgets('加载失败时显示错误提示', (tester) async {
    final repository = _FakeWebsiteConfigRepository(failLoad: true);
    await tester.pumpWidget(
      _wrap(
        WebsiteToggleConfigPage.cors(
          websiteId: 7,
          displayName: 'example.com',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.textContaining('cors load failed'), findsOneWidget);
  });
}
