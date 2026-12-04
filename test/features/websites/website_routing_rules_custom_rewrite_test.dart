import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/websites/providers/website_routing_rules_provider.dart';
import 'package:onepanel_client/features/websites/services/website_config_service.dart';

class _FakeWebsiteConfigService extends WebsiteConfigService {
  final List<String> names = <String>['default'];

  @override
  Future<List<String>> listCustomRewriteNames() async =>
      List<String>.from(names);

  @override
  Future<void> createCustomRewrite({
    required String name,
    required String content,
  }) async {
    if (content.trim().isEmpty) {
      throw StateError('empty content');
    }
    names.add(name);
  }

  @override
  Future<void> deleteCustomRewrite(String name) async {
    names.remove(name);
  }
}

void main() {
  test('保存与删除自定义伪静态后刷新名称列表', () async {
    final service = _FakeWebsiteConfigService();
    final provider = WebsiteRoutingRulesProvider(
      websiteId: 7,
      service: service,
    );
    addTearDown(provider.dispose);

    await provider.loadCustomRewrites();
    expect(provider.customRewriteNames, <String>['default']);

    final created = await provider.createCustomRewrite(
      name: 'custom-a',
      content: 'rewrite ^ /index.html break;',
    );
    expect(created, isTrue);
    expect(provider.customRewriteNames, contains('custom-a'));

    final deleted = await provider.deleteCustomRewrite('custom-a');
    expect(deleted, isTrue);
    expect(provider.customRewriteNames, isNot(contains('custom-a')));
  });

  test('内容为空时保存失败并给出错误', () async {
    final service = _FakeWebsiteConfigService();
    final provider = WebsiteRoutingRulesProvider(
      websiteId: 7,
      service: service,
    );
    addTearDown(provider.dispose);

    final created = await provider.createCustomRewrite(
      name: 'custom-b',
      content: '   ',
    );
    expect(created, isFalse);
    expect(provider.error, isNotNull);
  });
}
