import 'package:dio/dio.dart';
import '../../core/network/dio_client.dart';
import '../../core/config/api_constants.dart';
import 'api_response_parser.dart';

class UpdateV2Api {
  final DioClient _client;

  UpdateV2Api(this._client);

  /// 系统升级
  Future<Response<void>> systemUpgrade({String version = ''}) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/core/settings/upgrade'),
      data: <String, dynamic>{'version': version},
    );
  }

  /// 获取升级说明
  Future<Response<String>> getUpgradeNotes({String version = ''}) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/core/settings/upgrade/notes'),
      data: <String, dynamic>{'version': version},
    );
    return Response<String>(
      data: ApiResponseParser.asStringOrNull(response.data) ?? '',
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 获取升级版本列表
  Future<Response<List<Map<String, dynamic>>>> getUpgradeReleases() async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/core/settings/upgrade/releases'),
      // 升级版本列表需要远端查询，慢主机上可能超过全局 8 秒接收超时。
      options: Options(receiveTimeout: const Duration(minutes: 2)),
    );
    final items = ApiResponseParser.asList(response.data);
    return Response(
      data: items
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }
}
