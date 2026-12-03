import 'package:dio/dio.dart';

import '../../core/config/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../data/models/common_models.dart';
import '../../data/models/runtime_models.dart';
import 'api_response_parser.dart';

/// 1Panel runtime environment API client.
///
/// Manages PHP/Node/Supervisor runtimes, extensions, configs, FPM status, and Node modules.
class RuntimeV2Api {
  RuntimeV2Api(this._client);

  final DioClient _client;

  // Server may return either `{data: {…}}` or `{…}` directly; normalize both.
  Map<String, dynamic> _extractMapPayload(dynamic raw) {
    return ApiResponseParser.asMap(raw, fallbackToRootMap: true);
  }

  Future<Response<RuntimeInfo>> createRuntime(RuntimeCreate request) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes'),
      data: request.toJson(),
    );
    return Response<RuntimeInfo>(
      data: RuntimeInfo.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<RuntimeInfo>> getRuntime(int id) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/$id'),
    );
    return Response<RuntimeInfo>(
      data: RuntimeInfo.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> deleteRuntime(RuntimeDelete request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/del'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> operateRuntime(RuntimeOperate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/operate'),
      data: request.toJson(),
    );
  }

  Future<Response<PageResult<RuntimeInfo>>> getRuntimes(
    RuntimeSearch request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/search'),
      data: request.toJson(),
    );
    return Response<PageResult<RuntimeInfo>>(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (dynamic item) => RuntimeInfo.fromJson(item as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> syncRuntimeStatus() {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/sync'),
      data: const <String, dynamic>{},
    );
  }

  Future<Response<void>> updateRuntime(RuntimeUpdate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/update'),
      data: request.toJson(),
    );
  }

  Future<Response<List<Map<String, dynamic>>>> checkRuntimeDeleteDependency(
    int id,
  ) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/installed/delete/check/$id'),
    );
    final rawItems = ApiResponseParser.asList(response.data);
    return Response<List<Map<String, dynamic>>>(
      data: rawItems.whereType<Map<String, dynamic>>().toList(growable: false),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<PHPExtensionsRes>> getPhpExtensions(int id) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/php/$id/extensions'),
    );
    return Response<PHPExtensionsRes>(
      data: PHPExtensionsRes.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<PageResult<PHPExtensionRecord>>> searchPhpExtensionRecords(
    PHPExtensionRecordSearch request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/php/extensions/search'),
      data: request.toJson(),
    );
    final payload = _extractMapPayload(response.data);
    return Response<PageResult<PHPExtensionRecord>>(
      data: PageResult.fromJson(
        payload,
        (dynamic item) => PHPExtensionRecord.fromJson(
          item as Map<String, dynamic>,
        ),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> createPhpExtensionRecord(
    PHPExtensionRecordCreate request,
  ) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/extensions'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> updatePhpExtensionRecord(
    PHPExtensionRecordUpdate request,
  ) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/extensions/update'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> deletePhpExtensionRecord(
    PHPExtensionRecordDelete request,
  ) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/extensions/del'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> installPhpExtension(
    PHPExtensionInstallRequest request,
  ) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/extensions/install'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> uninstallPhpExtension(
    PHPExtensionInstallRequest request,
  ) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/extensions/uninstall'),
      data: request.toJson(),
    );
  }

  Future<Response<PHPConfig>> loadPhpConfig(int id) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/php/config/$id'),
    );
    return Response<PHPConfig>(
      data: PHPConfig.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> updatePhpConfig(PHPConfigUpdate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/config'),
      data: request.toJson(),
    );
  }

  // API may return the file content as a JSON object or a plain string.
  Future<Response<PHPConfigFileContent>> loadPhpConfigFile(
    PHPConfigFileRequest request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/php/file'),
      data: request.toJson(),
    );
    final rawData = ApiResponseParser.unwrap(response.data);
    final fileContent = switch (rawData) {
      Map<String, dynamic> map => PHPConfigFileContent.fromJson(map),
      String text => PHPConfigFileContent(content: text),
      _ => const PHPConfigFileContent(),
    };
    return Response<PHPConfigFileContent>(
      data: fileContent,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> updatePhpConfigFile(PHPConfigFileUpdate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/update'),
      data: request.toJson(),
    );
  }

  // API returns either `{params: {...}}` or a flat map depending on version.
  Future<Response<PHPFpmConfig>> loadPhpFpmConfig(int id) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/php/fpm/config/$id'),
    );
    final rawData = ApiResponseParser.unwrap(response.data);

    final config = switch (rawData) {
      Map<String, dynamic> map when map.containsKey('params') =>
        PHPFpmConfig.fromJson(map).copyWith(id: id),
      Map<String, dynamic> map => PHPFpmConfig(
          id: id,
          params: map.map((key, value) => MapEntry(key, value.toString())),
        ),
      _ => PHPFpmConfig(id: id),
    };

    return Response<PHPFpmConfig>(
      data: config,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> updatePhpFpmConfig(PHPFpmConfig request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/fpm/config'),
      data: request.toJson(),
    );
  }

  Future<Response<PHPContainerConfig>> loadPhpContainerConfig(int id) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/php/container/$id'),
    );
    final rawData = ApiResponseParser.unwrap(response.data);
    final config = switch (rawData) {
      Map<String, dynamic> map => PHPContainerConfig.fromJson(map),
      _ => PHPContainerConfig(id: id),
    };

    return Response<PHPContainerConfig>(
      data: config.id == 0 ? config.copyWith(id: id) : config,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> updatePhpContainerConfig(PHPContainerConfig request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/php/container/update'),
      data: request.toJson(),
    );
  }

  Future<Response<List<SupervisorProcessInfo>>> getSupervisorProcesses(
    int id,
  ) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/supervisor/process/$id'),
    );
    final items = ApiResponseParser.asList(response.data)
        .whereType<Map<String, dynamic>>()
        .map(SupervisorProcessInfo.fromJson)
        .toList(growable: false);
    return Response<List<SupervisorProcessInfo>>(
      data: items,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> operateSupervisorProcess(
    SupervisorProcessOperateRequest request,
  ) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/supervisor/process'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> upsertSupervisorProcess(
    SupervisorProcessUpsertRequest request,
  ) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/supervisor/process'),
      data: request.toJson(),
    );
  }

  Future<Response<String>> operateSupervisorProcessFile(
    SupervisorProcessFileRequest request,
  ) async {
    final response = await _client.post<dynamic>(
      ApiConstants.buildApiPath('/runtimes/supervisor/process/file'),
      data: request.toJson(),
    );
    final rawData = response.data;
    final content = switch (rawData) {
      Map<String, dynamic> map => map['data']?.toString() ?? '',
      String text => text,
      _ => '',
    };
    return Response<String>(
      data: content,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<List<NodeModuleInfo>>> getNodeModules(
    NodeModuleRequest request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/node/modules'),
      data: request.toJson(),
    );
    final items = ApiResponseParser.asList(response.data)
        .whereType<Map<String, dynamic>>()
        .map(NodeModuleInfo.fromJson)
        .toList(growable: false);
    return Response<List<NodeModuleInfo>>(
      data: items,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> operateNodeModule(NodeModuleRequest request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/node/modules/operate'),
      data: request.toJson(),
    );
  }

  Future<Response<List<NodeScriptInfo>>> getNodePackageScripts(
    NodePackageRequest request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/node/package'),
      data: request.toJson(),
    );
    final items = ApiResponseParser.asList(response.data)
        .whereType<Map<String, dynamic>>()
        .map(NodeScriptInfo.fromJson)
        .toList(growable: false);
    return Response<List<NodeScriptInfo>>(
      data: items,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  // API returns a List of entries on newer versions, or a flat Map on older ones.
  Future<Response<List<FpmStatusItem>>> getPhpStatus(int id) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/runtimes/php/fpm/status/$id'),
    );
    final rawData = ApiResponseParser.unwrap(response.data);

    final items = switch (rawData) {
      List<dynamic> _ => rawData
          .whereType<Map<String, dynamic>>()
          .map(FpmStatusItem.fromJson)
          .toList(growable: false),
      Map<String, dynamic> _ => rawData.entries
          .map(
            (entry) => FpmStatusItem(
              key: entry.key,
              value: entry.value,
            ),
          )
          .toList(growable: false),
      _ => const <FpmStatusItem>[],
    };

    return Response<List<FpmStatusItem>>(
      data: items,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> updateRuntimeRemark(RuntimeRemarkUpdate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/runtimes/remark'),
      data: request.toJson(),
    );
  }
}
