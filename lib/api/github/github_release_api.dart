import 'package:dio/dio.dart';
import 'package:onepanel_client/core/network/api_timeout_policy.dart';
import 'package:onepanel_client/core/network/panel_http_client.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';

/// GitHub Releases 只读客户端，不携带任何面板凭据。
class GithubReleaseApi {
  GithubReleaseApi({Dio? dio})
      : _dio = dio ??
            PanelHttpClient.create(
              baseUrl: 'https://api.github.com',
              allowInsecureTls: false,
              logPackage: 'api.github',
              connectTimeout: ApiTimeoutPolicy.downloadConnect,
              receiveTimeout: ApiTimeoutPolicy.externalServiceReceive,
              headers: const <String, dynamic>{
                'Accept': 'application/vnd.github+json',
                'X-GitHub-Api-Version': '2022-11-28',
                'User-Agent': 'KenPanel-AppUpdate/1.0',
              },
            );

  static const String owner = 'IsKenKenYa';
  static const String repository = '1Panel-Client';

  final Dio _dio;

  Future<List<AppRelease>> fetchReleases({int perPage = 30}) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/repos/$owner/$repository/releases',
        queryParameters: <String, dynamic>{'per_page': perPage},
      );
      final data = response.data;
      if (data == null) {
        throw const AppUpdateException(
          AppUpdateErrorKind.malformedResponse,
          message: 'GitHub Releases 返回为空',
        );
      }
      return data
          .whereType<Map<String, dynamic>>()
          .map(AppRelease.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 403) {
        throw AppUpdateException(
          AppUpdateErrorKind.rateLimited,
          statusCode: statusCode,
          message: 'GitHub API 请求受限',
        );
      }
      if (statusCode == 404) {
        throw AppUpdateException(
          AppUpdateErrorKind.notFound,
          statusCode: statusCode,
          message: 'GitHub Releases 地址不存在',
        );
      }
      throw AppUpdateException(
        AppUpdateErrorKind.network,
        statusCode: statusCode,
        message: error.message,
      );
    } on FormatException catch (error) {
      throw AppUpdateException(
        AppUpdateErrorKind.malformedResponse,
        message: error.message,
      );
    }
  }
}
