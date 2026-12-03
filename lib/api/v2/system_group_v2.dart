import 'package:dio/dio.dart';

import '../../core/config/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../data/models/common_models.dart' as common;
import '../../data/models/system_group_models.dart' as group_models;
import 'api_response_parser.dart';

class SystemGroupV2Api {
  SystemGroupV2Api(this._client);

  final DioClient _client;

  Future<Response<void>> createCoreGroup(group_models.GroupCreate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/core/groups'),
      data: request.toJson(),
    );
  }

  Future<Response<List<group_models.GroupInfo>>> searchCoreGroups(
    group_models.GroupSearch request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/core/groups/search'),
      data: request.toJson(),
    );
    return _toGroupListResponse(response);
  }

  Future<Response<void>> updateCoreGroup(group_models.GroupUpdate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/core/groups/update'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> deleteCoreGroup(common.OperateByID request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/core/groups/del'),
      data: request.toJson(),
    );
  }

  /// Agent 分组方法对应上游 `/groups`、`/groups/search`、`/groups/update`、
  /// `/groups/del`。网站模块的分组列表也走 `/groups/search`，由
  /// `WebsiteGroupV2Api` 传 `type: website` 的原始映射，两边请求模型不同。
  Future<Response<void>> createAgentGroup(group_models.GroupCreate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/groups'),
      data: request.toJson(),
    );
  }

  Future<Response<List<group_models.GroupInfo>>> searchAgentGroups(
    group_models.GroupSearch request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/groups/search'),
      data: request.toJson(),
    );
    return _toGroupListResponse(response);
  }

  Future<Response<void>> updateAgentGroup(group_models.GroupUpdate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/groups/update'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> deleteAgentGroup(common.OperateByID request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/groups/del'),
      data: request.toJson(),
    );
  }

  Response<List<group_models.GroupInfo>> _toGroupListResponse(
    Response<Map<String, dynamic>> response,
  ) {
    final rawItems = ApiResponseParser.asList(response.data);
    final groups = rawItems
        .whereType<Map<String, dynamic>>()
        .map(group_models.GroupInfo.fromJson)
        .toList(growable: false);
    return Response<List<group_models.GroupInfo>>(
      data: groups,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  // ==================== 关联对象分组更新 ====================

  /// 更新计划任务分组
  Future<Response<void>> updateCronjobGroup(Map<String, dynamic> request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/cronjobs/group/update'),
      data: request,
    );
  }

  /// 获取文件用户分组
  Future<Response<void>> getFileUserGroup() async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/files/user/group'),
    );
  }

  /// 批量更新网站分组
  Future<Response<void>> updateWebsiteBatchGroup(Map<String, dynamic> request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/websites/batch/group'),
      data: request,
    );
  }
}
