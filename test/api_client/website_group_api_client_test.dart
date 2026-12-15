import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:onepanel_client/api/v2/website_group_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';

import 'compose_api_test.mocks.dart';

@GenerateMocks([DioClient])
void main() {
  late WebsiteGroupV2Api api;
  late MockDioClient mockClient;

  setUp(() {
    mockClient = MockDioClient();
    api = WebsiteGroupV2Api(mockClient);
  });

  group('WebsiteGroupV2Api', () {
    test('searchGroups returns Map response', () async {
      final searchData = {'type': 'website', 'page': 1, 'pageSize': 10};
      final jsonResponse = {
        'items': [
          {'id': 1, 'name': 'Default', 'type': 'website'},
        ],
        'total': 1,
      };

      when(mockClient.post<Map<String, dynamic>>(
        any,
        data: anyNamed('data'),
        options: anyNamed('options'),
      )).thenAnswer((_) async => Response<Map<String, dynamic>>(
            data: jsonResponse,
            statusCode: 200,
            requestOptions: RequestOptions(path: '/groups/search'),
          ));

      final response = await api.searchGroups(searchData);
      expect(response.data, isA<Map<String, dynamic>>());
      expect(response.data!['total'], 1);
    });
  });
}
