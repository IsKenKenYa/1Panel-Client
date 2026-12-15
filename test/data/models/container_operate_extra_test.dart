import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/container_models.dart';

void main() {
  group('ContainerOperate 表单字段透传', () {
    test('未建模的字段在读取与提交之间保持原样', () {
      final payload = <String, dynamic>{
        'name': 'demo',
        'image': 'nginx:alpine',
        'network': 'bridge',
        'from': 'edit',
        'link': <String>['other:alias'],
        'extraHosts': <String>['db:10.0.0.5'],
      };

      final operate = ContainerOperate.fromJson(payload);
      final roundTrip = operate.toJson();

      expect(roundTrip['name'], 'demo');
      expect(roundTrip['image'], 'nginx:alpine');
      expect(roundTrip['network'], 'bridge');
      expect(roundTrip['from'], 'edit');
      expect(roundTrip['link'], <String>['other:alias']);
      expect(roundTrip['extraHosts'], <String>['db:10.0.0.5']);
      expect(operate.extra.keys.toSet(), <String>{'from', 'link', 'extraHosts'});
    });

    test('已知字段以模型值为准，透传字段不会覆盖它', () {
      const operate = ContainerOperate(
        name: 'renamed',
        image: 'nginx:alpine',
        extra: <String, dynamic>{'name': 'stale', 'from': 'edit'},
      );
      final roundTrip = operate.toJson();

      expect(roundTrip['name'], 'renamed');
      expect(roundTrip['from'], 'edit');
    });
  });
}
