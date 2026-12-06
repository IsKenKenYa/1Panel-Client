import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:onepanel_client/api/v2/container_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_models.dart';

import 'compose_api_test.mocks.dart';

/// 镜像、网络、卷三类容器资源端点统一在 container_v2 之后的行为用例。
///
/// 这些端点此前在 docker_v2 里另有一份实现，合并后只保留这一处；用例覆盖
/// 路径、请求体形状与响应解析，防止重复实现再次出现。
@GenerateMocks([DioClient])
void main() {
  late ContainerV2Api api;
  late MockDioClient mockClient;

  setUp(() {
    mockClient = MockDioClient();
    api = ContainerV2Api(mockClient);
  });

  RequestOptions opts(String path) => RequestOptions(path: path);

  Response<Map<String, dynamic>> mapResponse(
    Map<String, dynamic> data, {
    required String path,
  }) {
    return Response<Map<String, dynamic>>(
      data: data,
      statusCode: 200,
      requestOptions: opts(path),
    );
  }

  Response<void> voidResponse({required String path}) {
    return Response<void>(
      data: null,
      statusCode: 200,
      requestOptions: opts(path),
    );
  }

  group('镜像端点', () {
    test('getAllImages 解析包装列表', () async {
      when(mockClient.get<Map<String, dynamic>>(
        any,
        queryParameters: anyNamed('queryParameters'),
        options: anyNamed('options'),
      )).thenAnswer((_) async => mapResponse(
            <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{'id': 'sha256:abc', 'tags': <String>[]},
              ],
            },
            path: '/containers/image/all',
          ));

      final response = await api.getAllImages();
      expect(response.data, isA<List<Map<String, dynamic>>>());
      expect(response.data!.single['id'], 'sha256:abc');
    });

    test('pullImage 发送镜像名与任务标识', () async {
      when(mockClient.post<void>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => voidResponse(path: '/containers/image/pull'));

      await api.pullImage(const ImagePull(image: 'nginx', tag: 'latest'));

      final captured = verify(mockClient.post<void>(
        any,
        data: captureAnyNamed('data'),
      )).captured;
      final body = captured.single as Map<String, dynamic>;
      expect(body['imageName'], <String>['nginx:latest']);
      expect(body['taskID'], isA<String>());
    });

    test('buildImage 返回构建任务标识', () async {
      when(mockClient.post<Map<String, dynamic>>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => mapResponse(
            <String, dynamic>{'data': 'build-task-1'},
            path: '/containers/image/build',
          ));

      final response = await api.buildImage(
        const ImageBuild(
          from: 'path',
          name: 'app',
          dockerfile: '/tmp/Dockerfile',
          tags: <String>['app:v1'],
        ),
      );
      expect(response.data, 'build-task-1');
    });

    test('loadImage 与 saveImage 与 tagImage 与 pushImage 都走图像端点', () async {
      for (final path in <String>[
        '/containers/image/load',
        '/containers/image/save',
        '/containers/image/tag',
        '/containers/image/push',
      ]) {
        when(mockClient.post<void>(
          any,
          data: anyNamed('data'),
          options: anyNamed('options'),
          queryParameters: anyNamed('queryParameters'),
        )).thenAnswer((_) async => voidResponse(path: path));
      }

      await api.loadImage(const ImageLoad(paths: <String>['/tmp/image.tar']));
      await api.saveImage(
        const ImageSave(
          tagName: 'nginx:latest',
          path: '/tmp',
          name: 'a.tar',
        ),
      );
      await api.tagImage(
        const ImageTag(
          sourceID: 'sha256:abc',
          tags: <String>['registry/nginx:v1'],
        ),
      );
      await api.pushImage(
        const ImagePush(
          repoID: 1,
          tagName: 'registry/nginx:v1',
          name: 'nginx',
        ),
      );

      expect(
        verify(mockClient.post<void>(
          any,
          data: captureAnyNamed('data'),
          options: anyNamed('options'),
          queryParameters: anyNamed('queryParameters'),
        )).captured.length,
        4,
      );
    });

    test('searchImages 解析分页结果', () async {
      when(mockClient.post<Map<String, dynamic>>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => mapResponse(
            <String, dynamic>{
              'data': <String, dynamic>{
                'items': <Map<String, dynamic>>[
                  <String, dynamic>{'name': 'nginx'},
                ],
                'total': 1,
              },
            },
            path: '/containers/image/search',
          ));

      final response = await api.searchImages(
        const SearchWithPage(info: 'nginx', page: 1, pageSize: 10),
      );
      expect(response.data!.items.single['name'], 'nginx');
      expect(response.data!.total, 1);
    });

    test('removeImage 发送 names 列表与 force', () async {
      when(mockClient.post<void>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => voidResponse(path: '/containers/image/remove'));

      await api.removeImage(<String>['sha256:abc'], force: true);

      final captured = verify(mockClient.post<void>(
        any,
        data: captureAnyNamed('data'),
      )).captured;
      final body = captured.single as Map<String, dynamic>;
      expect(body['names'], <String>['sha256:abc']);
      expect(body['force'], true);
    });
  });

  group('网络端点', () {
    test('getNetworkOptions 解析列表', () async {
      when(mockClient.get<Map<String, dynamic>>(
        any,
        queryParameters: anyNamed('queryParameters'),
        options: anyNamed('options'),
      )).thenAnswer((_) async => mapResponse(
            <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{'name': 'bridge', 'driver': 'bridge'},
              ],
            },
            path: '/containers/network',
          ));

      final response = await api.getNetworkOptions();
      expect(response.data!.single['name'], 'bridge');
    });

    test('domain/delete 发送名称列表', () async {
      when(mockClient.post<void>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => voidResponse(path: '/containers/network/del'));

      await api.deleteNetwork(<String>['custom-net']);

      final captured = verify(mockClient.post<void>(
        any,
        data: captureAnyNamed('data'),
      )).captured;
      final body = captured.single as Map<String, dynamic>;
      expect(body['names'], <String>['custom-net']);
    });

    test('searchNetworks 解析分页结果', () async {
      when(mockClient.post<Map<String, dynamic>>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => mapResponse(
            <String, dynamic>{
              'data': <String, dynamic>{
                'items': <Map<String, dynamic>>[
                  <String, dynamic>{'name': 'host'},
                ],
                'total': 1,
              },
            },
            path: '/containers/network/search',
          ));

      final response = await api.searchNetworks(
        const SearchWithPage(page: 1, pageSize: 10),
      );
      expect(response.data!.items.single['name'], 'host');
    });
  });

  group('卷端点', () {
    test('getVolumeOptions 解析列表', () async {
      when(mockClient.get<Map<String, dynamic>>(
        any,
        queryParameters: anyNamed('queryParameters'),
        options: anyNamed('options'),
      )).thenAnswer((_) async => mapResponse(
            <String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{'name': 'app-data', 'driver': 'local'},
              ],
            },
            path: '/containers/volume',
          ));

      final response = await api.getVolumeOptions();
      expect(response.data!.single['name'], 'app-data');
    });

    test('deleteVolume 发送名称列表与 force', () async {
      when(mockClient.post<void>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => voidResponse(path: '/containers/volume/del'));

      await api.deleteVolume(<String>['app-data'], force: true);

      final captured = verify(mockClient.post<void>(
        any,
        data: captureAnyNamed('data'),
      )).captured;
      final body = captured.single as Map<String, dynamic>;
      expect(body['names'], <String>['app-data']);
      expect(body['force'], true);
    });

    test('searchVolumes 解析分页结果', () async {
      when(mockClient.post<Map<String, dynamic>>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => mapResponse(
            <String, dynamic>{
              'data': <String, dynamic>{
                'items': <Map<String, dynamic>>[
                  <String, dynamic>{'name': 'db-data'},
                ],
                'total': 1,
              },
            },
            path: '/containers/volume/search',
          ));

      final response = await api.searchVolumes(
        const SearchWithPage(page: 1, pageSize: 10),
      );
      expect(response.data!.items.single['name'], 'db-data');
    });
  });
}
