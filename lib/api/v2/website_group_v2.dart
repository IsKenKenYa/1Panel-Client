import 'package:dio/dio.dart';
import '../../core/network/dio_client.dart';
import '../../core/config/api_constants.dart';

/// 网站分组客户端。
///
/// 网站分组列表走 `/groups/search`，与 `SystemGroupV2Api` 的 agent 分组搜索是同一个
/// 上游端点，靠请求体里的 `type` 区分（这里传 `website`）。两边请求形状不同：系统
/// 分组用 `group_models.GroupSearch` 强类型请求，这里由网站仓库传原始映射，便于按
/// `type` 过滤。新增、更新、删除分组由 `SystemGroupV2Api` 的 agent 分组方法负责。
class WebsiteGroupV2Api {
  final DioClient _client;

  WebsiteGroupV2Api(this._client);

  /// 获取网站分组列表
  Future<Response<Map<String, dynamic>>> searchGroups(Map<String, dynamic> data) async {
    return await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/groups/search'),
      data: data,
    );
  }
}
