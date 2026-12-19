import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/channel/native_channel_manager.dart';
import 'package:onepanel_client/core/channel/native_v261_handlers.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    HttpOverrides.global = null;
  });

  late HttpServer server;
  late String serverUrl;
  final recordedRequests = <({String method, String path, Map<String, dynamic> body})>[];
  final secureStore = <String, String>{};
  int? forcedStatusCode;
  String? forcedErrorMessage;

  const secureChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  Future<dynamic> invoke(String method, [dynamic args]) {
    return NativeChannelManager.instance.handleMethodCall(method, args);
  }

  Map<String, dynamic> lastBodyFor(String pathSuffix) {
    final match = recordedRequests.lastWhere(
      (entry) => entry.path.endsWith(pathSuffix),
    );
    return match.body;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    secureStore.clear();
    recordedRequests.clear();
    forcedStatusCode = null;
    forcedErrorMessage = null;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (MethodCall call) async {
      final args = call.arguments as Map<dynamic, dynamic>?;
      final key = args?['key'] as String?;
      switch (call.method) {
        case 'read':
          return key == null ? null : secureStore[key];
        case 'write':
          if (key != null && args?['value'] != null) {
            secureStore[key] = args!['value'] as String;
          }
          return null;
        case 'delete':
          if (key != null) secureStore.remove(key);
          return null;
        case 'deleteAll':
          secureStore.clear();
          return null;
        case 'readAll':
          return Map<String, String>.from(secureStore);
        case 'containsKey':
          return key != null && secureStore.containsKey(key);
        default:
          return null;
      }
    });

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    serverUrl = 'http://${server.address.host}:${server.port}';
    server.listen((HttpRequest request) async {
      final path = request.uri.path;
      final bodyText = await utf8.decoder.bind(request).join();
      final body = bodyText.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(bodyText) as Map);
      recordedRequests.add((method: request.method, path: path, body: body));

      request.response.headers.contentType = ContentType.json;
      if (forcedStatusCode != null) {
        request.response.statusCode = forcedStatusCode!;
        request.response.write(jsonEncode(<String, dynamic>{
          'code': forcedStatusCode,
          'message': forcedErrorMessage ?? 'server failure',
          'data': null,
        }));
        await request.response.close();
        return;
      }

      Object? data;
      if (path.endsWith('/hosts/network')) {
        data = <String, dynamic>{
          'persistence': <String, dynamic>{
            'supported': true,
            'os': 'ubuntu',
            'reason': '',
          },
          'interfaces': <Map<String, dynamic>>[
            <String, dynamic>{
              'backend': 'netplan',
              'reason': '',
              'index': 2,
              'name': 'eth0',
              'state': 'up',
              'linkState': 'connected',
              'mac': '02:00:00:00:00:01',
              'mtu': 1500,
              'flags': <String>['up', 'broadcast'],
              'addresses': <Map<String, dynamic>>[
                <String, dynamic>{
                  'editable': true,
                  'reason': '',
                  'address': '192.0.2.10/24',
                  'family': 'IPv4',
                  'scope': 'global',
                  'managed': true,
                  'applied': true,
                },
              ],
            },
          ],
          'routes': <Map<String, dynamic>>[
            <String, dynamic>{
              'editable': true,
              'reason': '',
              'source': 'static',
              'destination': '198.51.100.0/24',
              'gateway': '192.0.2.1',
              'interface': 'eth0',
              'metric': 100,
              'table': 'main',
              'protocol': 'static',
              'scope': 'global',
              'family': 'IPv4',
              'readOnly': false,
              'managed': true,
              'applied': true,
              'nextHops': <Map<String, dynamic>>[
                <String, dynamic>{
                  'gateway': '192.0.2.2',
                  'interface': 'eth0',
                  'weight': 1,
                },
              ],
            },
          ],
        };
      } else if (path.endsWith('/hosts/network/routes/check/batch')) {
        data = <Map<String, dynamic>>[
          <String, dynamic>{'reachable': true, 'message': 'ok'},
          <String, dynamic>{'skipped': true, 'reachable': false, 'message': 'skip'},
        ];
      } else if (path.endsWith('/hosts/network/routes/check')) {
        data = <String, dynamic>{'reachable': true, 'message': 'via eth0'};
      } else if (path.endsWith('/databases/pg/users/search')) {
        data = <Map<String, dynamic>>[
          <String, dynamic>{
            'username': 'app_user',
            'description': 'app',
            'superUser': false,
            'protected': false,
            'databases': <String>['app_db'],
          },
        ];
      } else if (path.endsWith('/databases/pg/users/password/check') ||
          path.endsWith('/databases/users/password/check')) {
        data = <String>['site_a', 'site_b'];
      } else if (path.endsWith('/websites/dns/record/zones')) {
        data = <Map<String, dynamic>>[
          <String, dynamic>{'id': 'z-1', 'name': 'example.test', 'commentLimit': 100},
        ];
      } else if (path.endsWith('/websites/dns/record/search')) {
        data = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'r-1',
            'name': 'www',
            'type': 'A',
            'value': '192.0.2.10',
            'ttl': 300,
            'proxied': true,
            'remark': 'web',
          },
        ];
      } else if (path.endsWith('/websites/php/version/batch')) {
        data = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 11,
            'domain': 'a.example.test',
            'status': 'success',
            'message': '',
          },
          <String, dynamic>{
            'id': 12,
            'domain': 'b.example.test',
            'status': 'failed',
            'message': 'runtime missing',
          },
        ];
      } else if (path.endsWith('/hosts/users')) {
        data = <String>['root', 'www-data'];
      } else if (path.endsWith('/hosts/disks/dependencies')) {
        data = <String, dynamic>{'installed': true};
      } else if (path.endsWith('/cronjobs/capabilities')) {
        data = <String, dynamic>{'websiteSelectionVersion': 2};
      } else if (path.endsWith('/files/share/resolve')) {
        data = <String, dynamic>{'targetPath': '/opt/shared/report.pdf'};
      }

      request.response.write(jsonEncode(<String, dynamic>{
        'code': 200,
        'message': '',
        'data': data,
      }));
      await request.response.close();
    });

    await ApiConfigManager.saveConfig(
      ApiConfig(
        id: 'v261-channel-test',
        name: 'Test Panel',
        url: serverUrl,
        apiKey: 'TEST_TOKEN',
      ),
    );
    await ApiConfigManager.setCurrentConfig('v261-channel-test');
  });

  tearDown(() async {
    ApiClientManager.instance.removeClient('v261-channel-test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, null);
    await server.close(force: true);
  });

  test('registers all 32 v2.6.1 channel methods', () {
    expect(NativeV261Handlers.methods.length, 32);
    for (final method in NativeV261Handlers.methods) {
      expect(NativeV261Handlers.handles(method), isTrue, reason: method);
    }
  });

  group('host network (7)', () {
    test('gets overview with addresses, nextHops and metadata flags', () async {
      final result = await invoke('getHostNetworkOverview') as Map<String, dynamic>;
      expect(result['persistence']['supported'], isTrue);
      final iface = (result['interfaces'] as List).single as Map<String, dynamic>;
      expect(iface['name'], 'eth0');
      final addr = (iface['addresses'] as List).single as Map<String, dynamic>;
      expect(addr['editable'], isTrue);
      expect(addr['managed'], isTrue);
      expect(addr['applied'], isTrue);
      final route = (result['routes'] as List).single as Map<String, dynamic>;
      expect(route['readOnly'], isFalse);
      expect(route['reason'], '');
      expect((route['nextHops'] as List).single['gateway'], '192.0.2.2');
    });

    test('adds and deletes address with confirmation', () async {
      final add = await invoke('addHostNetworkAddress', <String, dynamic>{
        'interface': 'eth0',
        'address': '192.0.2.20/24',
        'confirmation': 'eth0',
      }) as Map<String, dynamic>;
      expect(add['success'], isTrue);
      expect(lastBodyFor('/hosts/network/address'), <String, dynamic>{
        'interface': 'eth0',
        'address': '192.0.2.20/24',
        'confirmation': 'eth0',
      });

      final del = await invoke('deleteHostNetworkAddress', <String, dynamic>{
        'interface': 'eth0',
        'address': '192.0.2.20/24',
        'previousAddress': '192.0.2.19/24',
        'confirmation': 'eth0',
      }) as Map<String, dynamic>;
      expect(del['success'], isTrue);
      expect(lastBodyFor('/hosts/network/address/del')['previousAddress'],
          '192.0.2.19/24');
    });

    test('adds, deletes, checks and batch checks routes', () async {
      final routePayload = <String, dynamic>{
        'destination': '198.51.100.0/24',
        'gateway': '192.0.2.1',
        'interface': 'eth0',
        'family': 'IPv4',
      };
      final add = await invoke('addHostNetworkRoute', <String, dynamic>{
        'route': routePayload,
        'previous': <String, dynamic>{
          'destination': '198.51.100.0/24',
          'gateway': '192.0.2.254',
          'family': 'IPv4',
        },
        'confirmation': '198.51.100.0/24',
      }) as Map<String, dynamic>;
      expect(add['success'], isTrue);
      expect(lastBodyFor('/hosts/network/routes')['previous']['gateway'],
          '192.0.2.254');

      final del = await invoke('deleteHostNetworkRoute', <String, dynamic>{
        'route': routePayload,
        'confirmation': '198.51.100.0/24',
      }) as Map<String, dynamic>;
      expect(del['success'], isTrue);
      expect(lastBodyFor('/hosts/network/routes/del')['destination'],
          '198.51.100.0/24');

      final check =
          await invoke('checkHostNetworkRoute', routePayload) as Map<String, dynamic>;
      expect(check['success'], isTrue);
      expect(check['reachable'], isTrue);
      expect(check['message'], 'via eth0');

      final batch = await invoke('batchCheckHostNetworkRoutes', <String, dynamic>{
        'routes': <Map<String, dynamic>>[
          routePayload,
          <String, dynamic>{'destination': '203.0.113.0/24', 'family': 'IPv4'},
        ],
      }) as Map<String, dynamic>;
      expect(batch['success'], isTrue);
      expect((batch['items'] as List).length, 2);
      expect((batch['items'] as List)[1]['skipped'], isTrue);
    });

    test('rejects invalid host network inputs without HTTP call', () async {
      final badAddr = await invoke('addHostNetworkAddress', <String, dynamic>{
        'interface': 'eth0',
        'address': '192.0.2.20/24',
      }) as Map<String, dynamic>;
      expect(badAddr['success'], isFalse);

      final tooManyRoutes = await invoke('batchCheckHostNetworkRoutes', <String, dynamic>{
        'routes': List<Map<String, dynamic>>.generate(
          17,
          (int i) => <String, dynamic>{
            'destination': '192.0.2.$i/32',
            'family': 'IPv4',
          },
        ),
      }) as Map<String, dynamic>;
      expect(tooManyRoutes['success'], isFalse);

      final badFamily = await invoke('checkHostNetworkRoute', <String, dynamic>{
        'destination': '192.0.2.0/24',
        'family': 'IPX',
      }) as Map<String, dynamic>;
      expect(badFamily['success'], isFalse);
      expect(recordedRequests, isEmpty);
    });
  });

  group('postgresql users/grants and mysql password check (10)', () {
    test('handles pg user CRUD, base64 passwords, grants and password checks', () async {
      final users = await invoke('getPostgresqlUsers', <String, dynamic>{
        'database': 'pg-main',
      }) as List<dynamic>;
      expect((users.single as Map<String, dynamic>)['username'], 'app_user');

      final rawPassword = ' pass with space ';
      final expectedBase64 = base64Encode(utf8.encode(rawPassword));

      expect(
        (await invoke('createPostgresqlUser', <String, dynamic>{
          'database': 'pg-main',
          'username': 'app_user',
          'password': rawPassword,
          'description': 'svc',
          'superUser': true,
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/databases/pg/users'), <String, dynamic>{
        'database': 'pg-main',
        'username': 'app_user',
        'password': expectedBase64,
        'description': 'svc',
        'superUser': true,
      });

      expect(
        (await invoke('updatePostgresqlUser', <String, dynamic>{
          'database': 'pg-main',
          'username': 'app_user',
          'description': 'updated',
          'superUser': false,
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/databases/pg/users/update')['description'], 'updated');

      final pgCheck = await invoke('checkPostgresqlUserPassword', <String, dynamic>{
        'database': 'pg-main',
        'username': 'app_user',
      }) as Map<String, dynamic>;
      expect(pgCheck['success'], isTrue);
      expect(pgCheck['users'], <String>['site_a', 'site_b']);

      expect(
        (await invoke('updatePostgresqlUserPassword', <String, dynamic>{
          'database': 'pg-main',
          'username': 'app_user',
          'password': rawPassword,
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/databases/pg/users/password')['password'], expectedBase64);

      expect(
        (await invoke('savePostgresqlUserPassword', <String, dynamic>{
          'database': 'pg-main',
          'username': 'app_user',
          'password': rawPassword,
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/databases/pg/users/password/save')['password'],
          expectedBase64);

      expect(
        (await invoke('grantPostgresqlUser', <String, dynamic>{
          'database': 'pg-main',
          'name': 'app_db',
          'username': 'app_user',
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/databases/pg/grants'), <String, dynamic>{
        'database': 'pg-main',
        'name': 'app_db',
        'username': 'app_user',
      });

      expect(
        (await invoke('revokePostgresqlUser', <String, dynamic>{
          'database': 'pg-main',
          'name': 'app_db',
          'username': 'app_user',
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/databases/pg/grants/del')['name'], 'app_db');

      expect(
        (await invoke('deletePostgresqlUser', <String, dynamic>{
          'database': 'pg-main',
          'username': 'app_user',
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/databases/pg/users/del')['username'], 'app_user');

      final mysqlCheck = await invoke('checkMysqlUserPassword', <String, dynamic>{
        'database': 'mysql-main',
        'username': 'app_user',
        'host': '%',
        'newHost': '127.0.0.1',
      }) as Map<String, dynamic>;
      expect(mysqlCheck['success'], isTrue);
      expect(mysqlCheck['users'], <String>['site_a', 'site_b']);
      expect(lastBodyFor('/databases/users/password/check'), <String, dynamic>{
        'database': 'mysql-main',
        'username': 'app_user',
        'host': '%',
        'newHost': '127.0.0.1',
      });
    });

    test('validates required database parameters', () async {
      final missing = await invoke('createPostgresqlUser', <String, dynamic>{
        'database': 'pg-main',
        'username': 'app_user',
      }) as Map<String, dynamic>;
      expect(missing['success'], isFalse);

      await expectLater(
        () => invoke('getPostgresqlUsers', <String, dynamic>{}),
        throwsA(
          isA<PlatformException>()
              .having((PlatformException e) => e.code, 'code', 'INVALID_ARGUMENT'),
        ),
      );
      expect(recordedRequests, isEmpty);
    });
  });

  group('website dns, favorite, sort and batch php (8)', () {
    test('handles DNS zones/records CRUD and website batch operations', () async {
      final zones = await invoke('getWebsiteDnsZones', <String, dynamic>{
        'accountId': 5,
      }) as List<dynamic>;
      expect((zones.single as Map<String, dynamic>)['name'], 'example.test');

      final records = await invoke('getWebsiteDnsRecords', <String, dynamic>{
        'accountId': 5,
        'zoneId': 'z-1',
        'zoneName': 'example.test',
      }) as List<dynamic>;
      expect((records.single as Map<String, dynamic>)['value'], '192.0.2.10');

      expect(
        (await invoke('createWebsiteDnsRecord', <String, dynamic>{
          'accountId': 5,
          'zoneId': 'z-1',
          'zoneName': 'example.test',
          'name': 'api',
          'type': 'A',
          'value': '192.0.2.20',
          'ttl': 600,
          'proxied': false,
          'remark': 'api',
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/websites/dns/record')['name'], 'api');

      expect(
        (await invoke('updateWebsiteDnsRecord', <String, dynamic>{
          'accountId': 5,
          'zoneId': 'z-1',
          'zoneName': 'example.test',
          'id': 'r-1',
          'name': 'www',
          'type': 'A',
          'value': '192.0.2.30',
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/websites/dns/record/update')['id'], 'r-1');

      expect(
        (await invoke('deleteWebsiteDnsRecord', <String, dynamic>{
          'accountId': 5,
          'zoneId': 'z-1',
          'zoneName': 'example.test',
          'id': 'r-1',
          'name': 'www',
          'type': 'A',
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/websites/dns/record/del')['id'], 'r-1');

      expect(
        (await invoke('toggleWebsiteFavorite', <String, dynamic>{
          'id': 11,
          'favorite': true,
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/websites/favorite'), <String, dynamic>{
        'id': 11,
        'favorite': true,
      });

      expect(
        (await invoke('updateWebsiteSort', <String, dynamic>{
          'ids': <int>[12, 11],
        }))['success'],
        isTrue,
      );
      expect(lastBodyFor('/websites/sort/update'), <String, dynamic>{
        'ids': <int>[12, 11],
      });

      final batchPhp = await invoke('batchUpdateWebsitePhpVersion', <String, dynamic>{
        'ids': <int>[11, 12],
        'runtimeID': 3,
        'createIndexFile': true,
      }) as Map<String, dynamic>;
      expect(batchPhp['success'], isTrue);
      expect(lastBodyFor('/websites/php/version/batch'), <String, dynamic>{
        'ids': <int>[11, 12],
        'runtimeID': 3,
        'createIndexFile': true,
      });
      final results = batchPhp['results'] as List<dynamic>;
      expect(results.length, 2);
      expect(results[1]['status'], 'failed');
      expect(results[1]['message'], 'runtime missing');
    });

    test('validates DNS update id and favorite boolean', () async {
      final missingId = await invoke('updateWebsiteDnsRecord', <String, dynamic>{
        'accountId': 5,
        'zoneId': 'z-1',
        'zoneName': 'example.test',
        'type': 'A',
        'value': '192.0.2.30',
      }) as Map<String, dynamic>;
      expect(missingId['success'], isFalse);

      final badFavorite = await invoke('toggleWebsiteFavorite', <String, dynamic>{
        'id': 11,
        'favorite': 'yes',
      }) as Map<String, dynamic>;
      expect(badFavorite['success'], isFalse);
      expect(recordedRequests, isEmpty);
    });
  });

  group('ai, host, cronjob, app and file increments (7)', () {
    test('updates AI account models and Ollama model description', () async {
      final updateModels = await invoke('updateAiAccountModels', <String, dynamic>{
        'accountId': 9,
        'models': <Map<String, dynamic>>[
          <String, dynamic>{
            'recordId': 1,
            'id': 'model-a',
            'name': 'Model A',
            'contextWindow': 8192,
            'maxTokens': 2048,
            'reasoning': true,
            'isVerifyModel': true,
            'input': <String>['text'],
          },
        ],
        'verifyModel': 'model-a',
      }) as Map<String, dynamic>;
      expect(updateModels['success'], isTrue);
      expect(lastBodyFor('/ai/accounts/models/update')['verifyModel'], 'model-a');
      expect(
        (lastBodyFor('/ai/accounts/models/update')['models'] as List).length,
        1,
      );

      final emptyModels = await invoke('updateAiAccountModels', <String, dynamic>{
        'accountId': 9,
        'models': <Map<String, dynamic>>[],
      }) as Map<String, dynamic>;
      expect(emptyModels['success'], isFalse);

      final updateDesc = await invoke('updateOllamaModelDescription', <String, dynamic>{
        'id': 4,
        'description': '',
      }) as Map<String, dynamic>;
      expect(updateDesc['success'], isTrue);
      expect(lastBodyFor('/ai/ollama/model/description'), <String, dynamic>{
        'id': 4,
        'description': '',
      });

      final tooLongDesc = await invoke('updateOllamaModelDescription', <String, dynamic>{
        'id': 4,
        'description': 'a' * 257,
      }) as Map<String, dynamic>;
      expect(tooLongDesc['success'], isFalse);
    });

    test('reads host users, disk dependencies, cronjob capabilities, syncs app store and resolves share target', () async {
      expect(await invoke('getHostUsers'), <String>['root', 'www-data']);
      expect(
        await invoke('getDiskPartitionDependencies'),
        <String, dynamic>{'installed': true},
      );
      expect(
        await invoke('getCronjobCapabilities'),
        <String, dynamic>{'websiteSelectionVersion': 2},
      );

      expect(
        (await invoke('syncAppStore', <String, dynamic>{
          'taskID': '11111111-1111-4111-8111-111111111111',
        }))['success'],
        isTrue,
      );
      expect(
        lastBodyFor('/apps/sync/store')['taskID'],
        '11111111-1111-4111-8111-111111111111',
      );

      expect((await invoke('syncAppStore'))['success'], isTrue);
      expect(
        (lastBodyFor('/apps/sync/store')['taskID'] as String).isNotEmpty,
        isTrue,
      );

      final resolved = await invoke('resolveFileShareTarget', <String, dynamic>{
        'path': '/opt/link',
      }) as Map<String, dynamic>;
      expect(resolved['success'], isTrue);
      expect(resolved['targetPath'], '/opt/shared/report.pdf');
    });
  });

  group('unified error mapping', () {
    test('maps HTTP 500 to writeError for writes and PlatformException for reads', () async {
      forcedStatusCode = 500;
      forcedErrorMessage = 'panel boom';

      final writeResult = await invoke('syncAppStore') as Map<String, dynamic>;
      expect(writeResult['success'], isFalse);
      expect(writeResult['error'].toString(), contains('panel boom'));

      await expectLater(
        () => invoke('getHostNetworkOverview'),
        throwsA(
          isA<PlatformException>()
              .having((PlatformException e) => e.code, 'code', 'HTTP_500')
              .having((PlatformException e) => e.message, 'message',
                  contains('panel boom')),
        ),
      );
    });
  });
}
