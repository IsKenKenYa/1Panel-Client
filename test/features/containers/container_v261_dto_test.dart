import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/container_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/container_models.dart';

void main() {
  group('Container DTO v2.6.1 incremental fields', () {
    test('ContainerInfo serializes checkStatus and sourceImage', () {
      const info = ContainerInfo(
        id: 'cid-1',
        name: 'web',
        image: 'nginx:latest',
        status: 'Up 1h',
        state: 'running',
        checkStatus: 'outdated',
        sourceImage: 'docker.io/library/nginx:1.26',
      );
      final json = info.toJson();
      expect(json['checkStatus'], 'outdated');
      expect(json['sourceImage'], 'docker.io/library/nginx:1.26');
      expect(ContainerInfo.fromJson(json), equals(info));
    });

    test('ContainerOperation, ContainerCommit, and ContainerPrune preserve taskID',
        () {
      const op = ContainerOperation(
        names: ['web'],
        operation: 'restart',
        taskID: 'task-op-1',
      );
      expect(op.toJson()['taskID'], 'task-op-1');
      expect(ContainerOperation.fromJson(op.toJson()), equals(op));

      const commit = ContainerCommit(
        containerID: 'cid-1',
        containerName: 'web',
        newImageName: 'web:v2',
        taskID: 'task-commit-1',
      );
      expect(commit.toJson()['taskID'], 'task-commit-1');
      expect(ContainerCommit.fromJson(commit.toJson()), equals(commit));

      const prune = ContainerPrune(
        pruneType: 'image',
        withTagAll: true,
        taskID: 'task-prune-1',
      );
      expect(prune.toJson()['taskID'], 'task-prune-1');
      expect(ContainerPrune.fromJson(prune.toJson()), equals(prune));
    });

    test('ContainerComposeSearch and ContainerComposeOperate preserve orderBy/order/forcePull/taskID',
        () {
      const search = ContainerComposeSearch(
        page: 1,
        pageSize: 20,
        orderBy: 'name',
        order: 'ascending',
      );
      expect(search.toJson()['orderBy'], 'name');
      expect(search.toJson()['order'], 'ascending');
      expect(ContainerComposeSearch.fromJson(search.toJson()), equals(search));

      const operate = ContainerComposeOperate(
        name: 'stack',
        operation: 'up',
        forcePull: true,
        taskID: 'task-compose-1',
      );
      expect(operate.toJson()['forcePull'], isTrue);
      expect(operate.toJson()['taskID'], 'task-compose-1');
      expect(
        ContainerComposeOperate.fromJson(operate.toJson()),
        equals(operate),
      );
    });

    test('ContainerV2Api forwards taskID on lifecycle operations', () async {
      Map<String, dynamic>? lastBody;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        final raw = await utf8.decoder.bind(req).join();
        lastBody = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'code': 200, 'message': 'ok', 'data': null}));
        await req.response.close();
      });

      final api = ContainerV2Api(
        DioClient(
          baseUrl: 'http://127.0.0.1:${server.port}',
          apiKey: 'TEST_TOKEN',
        ),
      );
      await api.restartContainer(['web'], taskID: 'task-123');
      expect(lastBody?['taskID'], 'task-123');
      expect(lastBody?['operation'], 'restart');
    });
  });
}
