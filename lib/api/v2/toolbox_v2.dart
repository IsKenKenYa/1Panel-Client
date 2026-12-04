import 'package:dio/dio.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/api_timeout_policy.dart';
import '../../core/config/api_constants.dart';
import '../../data/models/toolbox_models.dart';
import '../../data/models/common_models.dart';
import 'api_response_parser.dart';

class ToolboxV2Api {
  final DioClient _client;

  ToolboxV2Api(this._client);

  // ==================== Clam 病毒扫描 ====================

  /// 创建Clam扫描任务
  Future<Response<void>> createClam(ClamCreate request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clam'),
      data: request.toJson(),
    );
  }

  /// 获取Clam基础信息
  Future<Response<ClamBaseInfo>> getClamBaseInfo() async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/clam/base'),
    );
    return Response(
      data: ClamBaseInfo.fromJson(
        ApiResponseParser.asMap(response.data, fallbackToRootMap: true),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 删除Clam扫描任务
  Future<Response<void>> deleteClam(ClamDelete request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clam/del'),
      data: request.toJson(),
    );
  }

  /// 搜索 Clam 配置或日志内容（V2 服务端返回文本字符串，同时兼容包含 items 的分页对象）。
  Future<Response<PageResult<ClamFileInfo>>> searchClamFiles(
      ClamFileReq request) async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/clam/file/search'),
      data: request.toJson(),
    );
    final raw = ApiResponseParser.unwrap(response.data);
    final PageResult<ClamFileInfo> page;
    if (raw is String) {
      final items = raw.isEmpty
          ? const <ClamFileInfo>[]
          : [for (final line in raw.split('\n')) ClamFileInfo(name: line)];
      page = PageResult<ClamFileInfo>(items: items, total: items.length);
    } else if (raw is Map && raw['items'] is List) {
      page = PageResult.fromJson(
        Map<String, dynamic>.from(raw),
        (json) => ClamFileInfo.fromJson(json as Map<String, dynamic>),
      );
    } else {
      throw const FormatException('Invalid ClamAV file content response');
    }
    return Response(
      data: page,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 更新Clam扫描文件（V2 契约：{name, file}）
  Future<Response<void>> updateClamFile(ClamFileUpdateReq request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clam/file/update'),
      data: request.toJson(),
    );
  }

  /// 操作Clam服务
  Future<Response<void>> operateClam(String operation) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clam/operate'),
      data: <String, dynamic>{'operation': operation},
    );
  }

  /// 执行Clam扫描任务
  Future<Response<void>> handleClam(OperateByID request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clam/handle'),
      data: request.toJson(),
    );
  }

  /// 清理Clam扫描记录
  Future<Response<void>> cleanClamRecords(OperateByID request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clam/record/clean'),
      data: request.toJson(),
    );
  }

  /// 搜索Clam扫描记录
  Future<Response<PageResult<ClamLogInfo>>> searchClamRecords(
      ClamLogSearch request) async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/clam/record/search'),
      data: request.toJson(),
    );
    return Response(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (json) => ClamLogInfo.fromJson(json as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 搜索Clam扫描任务（V2 契约：orderBy/order 必填）
  Future<Response<PageResult<ClamBaseInfo>>> searchClam(
      ClamSearch request) async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/clam/search'),
      data: request.toJson(),
    );
    return Response(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (json) => ClamBaseInfo.fromJson(json as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 更新Clam扫描任务
  Future<Response<void>> updateClam(ClamUpdate request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clam/update'),
      data: request.toJson(),
    );
  }

  /// 更新Clam扫描状态
  ///
  /// 上游 `/toolbox/clam/status/update` 的请求体是 `dto.ClamUpdateStatus`。
  Future<Response<void>> updateClamStatus(ClamUpdateStatus request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clam/status/update'),
      data: request.toJson(),
    );
  }

  // ==================== 系统清理 ====================

  /// 获取清理数据列表
  Future<Response<List<CleanData>>> getCleanData() async {
    final response = await _client.get(
      ApiConstants.buildApiPath('/toolbox/clean/data'),
    );
    return Response(
      data: ApiResponseParser.asList(response.data)
          .whereType<Map<String, dynamic>>()
          .map((e) => CleanData.fromJson(e))
          .toList(),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 获取清理日志
  Future<Response<PageResult<CleanLog>>> getCleanLogs(
      PageRequest request) async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/clean/log'),
      data: request.toJson(),
    );
    return Response(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (json) => CleanLog.fromJson(json as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 获取清理树形结构
  Future<Response<List<CleanTree>>> getCleanTree() async {
    final response = await _client.get(
      ApiConstants.buildApiPath('/toolbox/clean/tree'),
    );
    return Response(
      data: ApiResponseParser.asList(response.data)
          .whereType<Map<String, dynamic>>()
          .map((e) => CleanTree.fromJson(e))
          .toList(),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  // ==================== 系统清理 ====================

  /// 执行系统清理
  ///
  /// 上游 `/toolbox/clean` 的请求体是 `dto.Clean` 数组，一次清理多项。
  Future<Response<void>> cleanSystem(List<Clean> items) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/clean'),
      data: items.map((item) => item.toJson()).toList(),
    );
  }

  /// 执行系统扫描
  Future<Response<void>> scanSystem() async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/scan'),
    );
  }

  // ==================== 设备管理 ====================

  /// 获取设备基础信息
  Future<Response<DeviceBaseInfo>> getDeviceBaseInfo() async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/device/base'),
    );
    return Response(
      data: DeviceBaseInfo.fromJson(
        ApiResponseParser.asMap(response.data, fallbackToRootMap: true),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 检查DNS配置
  ///
  /// V2 契约（对齐上游 frontend toolbox.ts checkDNS）：body 为
  /// `{key, value}` SettingUpdate 结构——key 为形态（'form'|'raw'），
  /// value 为逗号分隔的 DNS 列表；2026-09-08 生产面板实测发 `{dns}` 会
  /// 被 400 `SettingUpdate.Key required` 拒绝。
  Future<Response<void>> checkDNS(String key, String value) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/device/check/dns'),
      data: {'key': key, 'value': value},
    );
  }

  /// 获取设备配置
  ///
  /// V2 契约：必须按具体 name 逐项请求（服务端仅支持 DNS/Hosts），
  /// 返回对应配置文件内容字符串；传 'all' 会被服务端拒绝。
  Future<Response<String>> getDeviceConf(String name) async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/device/conf'),
      data: <String, dynamic>{'name': name},
    );
    return Response(
      data: ApiResponseParser.asPrimitive<String>(response.data) ?? '',
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 更新设备配置
  Future<Response<void>> updateDeviceConf(DeviceConfUpdate request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/device/update/conf'),
      data: request.toJson(),
    );
  }

  /// 按配置文件原文更新设备配置
  Future<Response<void>> updateDeviceByConf(String conf) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/device/update/byconf'),
      data: <String, dynamic>{'conf': conf},
    );
  }

  /// 更新设备主机名
  Future<Response<void>> updateDeviceHostname(String hostname) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/device/update/host'),
      data: <String, dynamic>{'hostname': hostname},
    );
  }

  /// 更新设备密码
  Future<Response<void>> updateDevicePassword(DevicePasswdUpdate request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/device/update/passwd'),
      data: request.toJson(),
    );
  }

  /// 更新交换分区
  Future<Response<void>> updateDeviceSwap(SwapHelper request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/device/update/swap'),
      data: request.toJson(),
    );
  }

  /// 获取设备用户列表
  Future<Response<List<String>>> getDeviceUsers() async {
    final response = await _client.get(
      ApiConstants.buildApiPath('/toolbox/device/users'),
    );
    return Response(
      data:
          ApiResponseParser.asList(response.data).map((e) => e.toString()).toList(),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 获取时区选项
  Future<Response<List<String>>> getDeviceZoneOptions() async {
    final response = await _client.get(
      ApiConstants.buildApiPath('/toolbox/device/zone/options'),
    );
    return Response(
      data:
          ApiResponseParser.asList(response.data).map((e) => e.toString()).toList(),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  // ==================== Fail2ban 入侵防护 ====================

  /// 获取Fail2ban基础信息
  Future<Response<Fail2banBaseInfo>> getFail2banBaseInfo() async {
    final response = await _client.get(
      ApiConstants.buildApiPath('/toolbox/fail2ban/base'),
    );
    return Response(
      data: Fail2banBaseInfo.fromJson(
        ApiResponseParser.asMap(response.data, fallbackToRootMap: true),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 加载Fail2ban配置
  Future<Response<String>> loadFail2banConf() async {
    final response = await _client.get(
      ApiConstants.buildApiPath('/toolbox/fail2ban/load/conf'),
    );
    return Response(
      data: ApiResponseParser.asPrimitive<String>(response.data) ?? '',
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 操作Fail2ban
  Future<Response<void>> operateFail2ban(String operation) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/fail2ban/operate'),
      data: <String, dynamic>{'operation': operation},
    );
  }

  /// 操作Fail2ban SSHD
  Future<Response<void>> operateFail2banSshd(Fail2banSet request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/fail2ban/operate/sshd'),
      data: request.toJson(),
    );
  }

  /// 搜索Fail2ban记录
  ///
  /// V2 契约：请求仅需 status（必填 ∈ {banned, ignore}），响应为 IP
  /// 字符串数组（非分页结构）。
  Future<Response<List<String>>> searchFail2ban(
      Fail2banSearch request) async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/fail2ban/search'),
      data: request.toJson(),
    );
    return Response(
      data: ApiResponseParser.asList(response.data)
          .map((e) => e.toString())
          .toList(),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 更新Fail2ban配置
  Future<Response<void>> updateFail2ban(Fail2banUpdate request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/fail2ban/update'),
      data: request.toJson(),
    );
  }

  /// 按配置文件原文更新 Fail2ban
  Future<Response<void>> updateFail2banByConf(String conf) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/fail2ban/update/byconf'),
      data: <String, dynamic>{'conf': conf},
    );
  }

  // ==================== FTP 管理 ====================

  /// 创建FTP账户
  Future<Response<void>> createFtp(FtpCreate request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/ftp'),
      data: request.toJson(),
    );
  }

  /// 获取FTP基础信息
  Future<Response<FtpBaseInfo>> getFtpBaseInfo() async {
    final response = await _client.get(
      ApiConstants.buildApiPath('/toolbox/ftp/base'),
      // FTP 状态探测在低配或远端主机上可能超过全局 8 秒接收超时。
      options: Options(receiveTimeout: ApiTimeoutPolicy.aggregateQueryReceive),
    );
    return Response(
      data: FtpBaseInfo.fromJson(
        ApiResponseParser.asMap(response.data, fallbackToRootMap: true),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 删除FTP账户
  Future<Response<void>> deleteFtp(FtpDelete request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/ftp/del'),
      data: request.toJson(),
    );
  }

  /// 操作FTP服务
  Future<Response<void>> operateFtp(String operation) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/ftp/operate'),
      data: <String, dynamic>{'operation': operation},
    );
  }

  /// 搜索FTP账户
  Future<Response<PageResult<FtpInfo>>> searchFtp(FtpSearch request) async {
    final response = await _client.post(
      ApiConstants.buildApiPath('/toolbox/ftp/search'),
      data: request.toJson(),
    );
    return Response(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (json) => FtpInfo.fromJson(json as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 搜索 FTP 日志
  Future<Response<PageResult<Map<String, dynamic>>>> searchFtpLogs(
      FtpLogSearch request) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/toolbox/ftp/log/search'),
      data: request.toJson(),
    );
    return Response(
      data: ApiResponseParser.extractPageData(response, (json) => json),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 同步FTP配置
  Future<Response<void>> syncFtp({List<int> ids = const <int>[]}) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/ftp/sync'),
      data: <String, dynamic>{'ids': ids},
    );
  }

  /// 更新FTP账户
  Future<Response<void>> updateFtp(FtpUpdate request) async {
    return await _client.post<void>(
      ApiConstants.buildApiPath('/toolbox/ftp/update'),
      data: request.toJson(),
    );
  }
}
