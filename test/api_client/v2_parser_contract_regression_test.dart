import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/app_v2.dart';
import 'package:onepanel_client/api/v2/cronjob_v2.dart';
import 'package:onepanel_client/api/v2/file_v2.dart';
import 'package:onepanel_client/api/v2/setting_v2.dart';
import 'package:onepanel_client/api/v2/toolbox_v2.dart';
import 'package:onepanel_client/api/v2/update_v2.dart';
import 'package:onepanel_client/api/v2/user_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/models/vm/vm_models.dart';
import 'package:onepanel_client/data/repositories/toolbox_repository.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_clam_provider.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_clam_service.dart';

class _LoopbackToolboxRepository extends ToolboxRepository {
  _LoopbackToolboxRepository(this._api);

  final ToolboxV2Api _api;
  String? lastTail;
  bool saveCalled = false;

  @override
  Future<List<ClamFileInfo>> searchClamFileLines({
    required String name,
    String tail = '200',
  }) async {
    lastTail = tail;
    final res = await _api.searchClamFiles(ClamFileReq(name: name, tail: tail));
    return res.data?.items ?? const [];
  }

  @override
  Future<void> updateClamFile({
    required String name,
    required String file,
  }) async {
    saveCalled = true;
  }
}

void main() {
  late HttpServer server;
  late DioClient client;
  final capturedRequests = <String, Map<String, dynamic>>{};
  var clamResponseMode = 'text';

  setUp(() async {
    capturedRequests.clear();
    clamResponseMode = 'text';
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest req) async {
      final bodyText = await utf8.decoder.bind(req).join();
      final body = bodyText.isEmpty
          ? const <String, dynamic>{}
          : jsonDecode(bodyText) as Map<String, dynamic>;
      capturedRequests[req.uri.path] = {
        'query': req.uri.queryParameters,
        'body': body,
      };

      void writeJson(Object payload, {int status = HttpStatus.ok}) {
        req.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(payload));
      }

      switch (req.uri.path) {
        case '/api/v2/files/tree':
          writeJson({
            'code': 200,
            'data': [
              {
                'id': 'node-1',
                'name': 'opt',
                'path': '/opt',
                'isDir': true,
                'children': [
                  {
                    'id': 'node-2',
                    'name': '1panel',
                    'path': '/opt/1panel',
                    'isDir': true,
                    'children': [],
                  },
                ],
              },
            ],
          });
          break;
        case '/api/v2/apps/installed/conf':
          writeJson({
            'code': 200,
            'data': '[mysqld]\nport=3306\n',
          });
          break;
        case '/api/v2/files/user/group':
          writeJson({
            'code': 200,
            'data': {
              'users': [
                {'username': 'root', 'group': 'root'},
                {'username': 'www-data', 'group': 'www-data'},
              ],
              'groups': ['root', 'www-data'],
            },
          });
          break;
        case '/api/v2/toolbox/clam/file/search':
          if (clamResponseMode == 'error') {
            writeJson({'code': 500, 'message': 'read failed'}, status: 500);
          } else if (clamResponseMode == 'null') {
            writeJson({'code': 200, 'data': null});
          } else {
            writeJson({
              'code': 200,
              'data': 'LogTime yes\nMaxThreads 4',
            });
          }
          break;
        case '/api/v2/files/share/detail':
        case '/api/v2/files/share/info':
        case '/api/v2/files/compress/stop':
        case '/api/v2/files/decompress/stop':
          writeJson({'code': 200, 'data': {'ok': true}});
          break;
        case '/api/v2/files/share/qrcode':
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType('image', 'png')
            ..add([0x89, 0x50, 0x4E, 0x47]);
          break;
        case '/api/v2/apps/tags':
          writeJson({
            'code': 200,
            'data': [
              {'id': 1, 'key': 'website', 'name': '建站', 'sort': 1},
            ],
          });
          break;
        case '/api/v2/apps/installed/list':
          writeJson({
            'code': 200,
            'data': [],
          });
          break;
        case '/api/v2/files/share/download':
          req.response
            ..statusCode = HttpStatus.ok
            ..add([1, 2, 3]);
          break;
        case '/api/v2/files/check':
          writeJson({
            'code': 200,
            'data': {
              'path': '/opt/demo.txt',
              'exists': true,
              'readable': true,
              'writable': false,
              'isDir': false,
              'isFile': true,
              'size': 42,
            },
          });
          break;
        case '/api/v2/files/size':
          writeJson({
            'code': 200,
            'data': {'path': '/opt', 'size': 2048, 'dirCount': 3, 'fileCount': 9},
          });
          break;
        case '/api/v2/files/depth/size':
          writeJson({
            'code': 200,
            'data': {
              'sizes': {'/opt': 1024},
              'totalSize': 1024,
            },
          });
          break;
        case '/api/v2/files/batch/check':
          writeJson({
            'code': 200,
            'data': {
              'results': {
                '/opt/a': {'exists': true, 'isFile': true},
              },
            },
          });
          break;
        case '/api/v2/files/ai-search':
          writeJson({
            'code': 200,
            'data': {'mode': 'grep', 'hits': []},
          });
          break;
        case '/api/v2/core/settings/search/base':
          writeJson({
            'code': 200,
            'data': {'panelName': '1Panel', 'port': '9999'},
          });
          break;
        case '/api/v2/backups/options':
          writeJson({
            'code': 200,
            'data': [
              {'id': 1, 'type': 'LOCAL', 'name': 'localhost'},
            ],
          });
          break;
        case '/api/v2/alert/cronjob/list':
          writeJson({
            'code': 200,
            'data': [
              {'id': 7, 'name': 'nightly'},
            ],
          });
          break;
        case '/api/v2/core/settings/upgrade/releases':
          writeJson({
            'code': 200,
            'data': [
              {'version': 'v2.5.1'},
            ],
          });
          break;
        case '/api/v2/users/current':
          writeJson({
            'code': 200,
            'data': {'id': 1, 'username': 'admin', 'role': 'admin'},
          });
          break;
        default:
          req.response.statusCode = HttpStatus.notFound;
      }
      await req.response.close();
    });

    client = DioClient(
      baseUrl: 'http://${server.address.address}:${server.port}',
      apiKey: 'test-key',
    );
  });

  tearDown(() async {
    client.close(force: true);
    await server.close(force: true);
  });

  test('/files/tree 解包数组信封并识别 isDir 目录节点', () async {
    final res = await FileV2Api(client).getFileTree(
      const FileTreeRequest(path: '/opt'),
    );
    expect(res.data?.path, '/opt');
    expect(res.data?.type, 'dir');
    expect(res.data?.children?.single.path, '/opt/1panel');
    expect(res.data?.children?.single.type, 'dir');
  });

  test('/apps/installed/conf 兼容字符串配置响应', () async {
    final conf = await AppV2Api(client).getAppInstallConfig('mysql', 'mysql');
    expect(conf['content'], '[mysqld]\nport=3306\n');
  });

  test('/files/user/group 解包信封并解析 username 与 groups', () async {
    final res = await FileV2Api(client).getUserGroup();
    expect(res.data?.users.map((u) => u.user).toList(), ['root', 'www-data']);
    expect(res.data?.groups, ['root', 'www-data']);
  });

  test('/toolbox/clam/file/search 解析纯文本内容，配置读取传 tail=0 且失败时禁止保存覆盖', () async {
    final repo = _LoopbackToolboxRepository(ToolboxV2Api(client));
    final provider = ToolboxClamProvider(
      service: ToolboxClamService(repository: repo),
    );
    addTearDown(provider.dispose);

    await provider.selectClamFile('clamd');
    expect(repo.lastTail, '0');
    expect(provider.clamFileContent, 'LogTime yes\nMaxThreads 4');
    expect(await provider.saveClamFile('LogTime no'), isTrue);
    expect(repo.saveCalled, isTrue);

    repo.saveCalled = false;
    await provider.selectClamFile('clamd-log');
    expect(repo.lastTail, '200');
    expect(await provider.saveClamFile('nope'), isFalse);
    expect(repo.saveCalled, isFalse);

    clamResponseMode = 'null';
    await provider.selectClamFile('freshclam');
    expect(provider.clamFileContent, isEmpty);
    expect(await provider.saveClamFile(''), isFalse);
    expect(repo.saveCalled, isFalse);

    clamResponseMode = 'error';
    await provider.selectClamFile('freshclam');
    expect(provider.clamFileContent, isEmpty);
    expect(await provider.saveClamFile(''), isFalse);
    expect(repo.saveCalled, isFalse);
  });

  test('文件分享与压缩中止端点发送 Swagger 约定的 code / path / taskID 参数且二维码返回 PNG 字节', () async {
    final api = FileV2Api(client);
    await api.getShareDetail('/opt/demo.txt');
    await api.getShareInfo('abc123');
    final downloadRes = await api.downloadShare('abc123');
    final qrRes = await api.getShareQrCode('abc123');
    await api.stopCompress(taskId: 'task-1');
    await api.stopDecompress(taskId: 'task-2');

    expect(downloadRes.data, [1, 2, 3]);
    expect(qrRes.data, [0x89, 0x50, 0x4E, 0x47]);

    expect(capturedRequests['/api/v2/files/share/detail']?['body'], {
      'path': '/opt/demo.txt',
    });
    expect(capturedRequests['/api/v2/files/share/info']?['query'], {
      'code': 'abc123',
    });
    expect(capturedRequests['/api/v2/files/share/download']?['query'], {
      'code': 'abc123',
    });
    expect(capturedRequests['/api/v2/files/share/qrcode']?['query'], {
      'code': 'abc123',
    });
    expect(capturedRequests['/api/v2/files/compress/stop']?['body'], {
      'taskID': 'task-1',
    });
    expect(capturedRequests['/api/v2/files/decompress/stop']?['body'], {
      'taskID': 'task-2',
    });
  });

  test('FileV2Api / SettingV2Api / CronjobV2Api / UpdateV2Api / UserV2Api 统一解包 {code, data} 信封且容忍 VM 空列表', () async {
    final fileApi = FileV2Api(client);
    final checked = await fileApi.checkFile(const FileCheck(path: '/opt/demo.txt'));
    expect(checked.data?.exists, isTrue);
    expect(checked.data?.isFile, isTrue);

    final sized = await fileApi.getFileSize(const FileSizeRequest(path: '/opt'));
    expect(sized.data?.totalSize, 2048);
    expect(sized.data?.directoryCount, 3);

    final depthSized = await fileApi.getDepthSize(
      const FileDepthSizeRequest(paths: ['/opt']),
    );
    expect(depthSized.data?.totalSize, 1024);

    final batchChecked = await fileApi.batchCheckFiles(
      const FileBatchCheckRequest(paths: ['/opt/a']),
    );
    expect(batchChecked.data?.results['/opt/a']?.exists, isTrue);

    final aiSearch = await fileApi.aiSearchFiles({'path': '/opt'});
    expect(aiSearch.data?['mode'], 'grep');

    final settingApi = SettingV2Api(client);
    final baseSettings = await settingApi.searchBaseSettings();
    expect(baseSettings.data?['panelName'], '1Panel');

    final backupOptions = await settingApi.getBackupAccountOptions();
    expect(backupOptions.data?.single['name'], 'localhost');

    final cronjobs = await CronjobV2Api(client).getAlertCronjobList();
    expect((cronjobs.data?.single as Map)['id'], 7);

    final releases = await UpdateV2Api(client).getUpgradeReleases();
    expect(releases.data?.single['version'], 'v2.5.1');

    final user = await UserV2Api(client).getCurrentUser();
    expect(user.data?.username, 'admin');

    final tags = await AppV2Api(client).getAppTags();
    expect((tags.data?.single as Map)['key'], 'website');
    expect(await AppV2Api(client).getInstalledApps(), isEmpty);

    final vmPage = VMSearchResult.fromJson({
      'items': null,
      'total': 0,
      'limit': 0,
    });
    expect(vmPage.items, isEmpty);
  });
}
