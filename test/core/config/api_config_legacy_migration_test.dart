import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    ApiConfigManager.useStorageNamespace('');
  });

  test('兼容读取历史 kenpanel_servers 目录键而不丢失服务器列表', () async {
    SharedPreferences.setMockInitialValues({
      'kenpanel_servers': jsonEncode({
        'servers': [
          {
            'id': 'legacy-1',
            'name': '历史服务器',
            'url': 'https://old.example.com:8443',
            'panelType': '1panel',
          },
        ],
        'selectedId': 'legacy-1',
      }),
    });

    final dir = await ApiConfigManager.getServerDirectory();
    expect(dir.servers, hasLength(1));
    expect(dir.servers.single.id, 'legacy-1');
    expect(dir.servers.single.name, '历史服务器');
    expect(dir.selectedId, 'legacy-1');
  });

  test('兼容读取更早期的 api_configs 与 current_api_config_id 键', () async {
    SharedPreferences.setMockInitialValues({
      'api_configs': jsonEncode([
        {
          'id': 'v1-node',
          'name': '早期节点',
          'url': 'http://192.168.1.10:9999',
        },
      ]),
      'current_api_config_id': 'v1-node',
    });

    final dir = await ApiConfigManager.getServerDirectory();
    expect(dir.servers, hasLength(1));
    expect(dir.servers.single.id, 'v1-node');
    expect(dir.servers.single.panelType, ApiConfig.onePanelType);
    expect(dir.selectedId, 'v1-node');
  });
}
