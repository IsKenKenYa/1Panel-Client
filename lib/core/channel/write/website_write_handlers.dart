import '../../../data/models/website_ssl_crud_models.dart';
import '../../../data/models/website_models.dart';
import '../../../data/repositories/website_config_repository.dart';
import '../../../data/repositories/website_repository.dart';
import 'package:onepanel_client/core/services/websites/websites_service.dart';
import '../../services/group_service.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_services.dart';
import 'write_channel_support.dart';

/// 写通道网站域：网站启停与删除、HTTPS 配置、新建网站。
class NativeChannelWebsiteWriteHandlers {
  /// 切换网站运行状态。参数：`{id: int, currentStatus: String}`
  static Future<Map<String, dynamic>> toggleWebsiteStatus(
      dynamic arguments) async {
    try {
      final id = writeInt(arguments['id']);
      final currentStatus = arguments['currentStatus'] as String? ?? '';
      final service = WebsitesService();
      if (currentStatus == 'running') {
        await service.stopWebsite(id);
      } else {
        await service.startWebsite(id);
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'toggleWebsiteStatus failed: $e');
      return writeError(e);
    }
  }

  /// 删除网站。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteWebsite(dynamic arguments) async {
    try {
      final id = writeInt(arguments['id']);
      final service = WebsitesService();
      await service.deleteWebsite(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteWebsite failed: $e');
      return writeError(e);
    }
  }

  /// 网站 HTTPS 配置。参数：
  /// `{websiteId: int, enable: bool, websiteSSLId?: int, type: 'existed'|'manual',
  ///   certificate?: String, privateKey?: String, httpConfig: String,
  ///   sslProtocol: [String], algorithm: String, hsts?: bool,
  ///   hstsIncludeSubDomains?: bool, http3?: bool}`
  /// POST /websites/{websiteId}/https（sslProtocol 映射为服务端 SSLProtocol）。
  static Future<Map<String, dynamic>> updateWebsiteHttpsConfig(
      dynamic arguments) async {
    try {
      final websiteId =
          int.tryParse('${arguments['websiteId'] ?? arguments['websiteID'] ?? ''}');
      if (websiteId == null) {
        return {'success': false, 'error': 'websiteId is required'};
      }
      await WebsiteConfigRepository().updateHttpsConfig(
        websiteId: websiteId,
        request: WebsiteHttpsUpdateRequest(
          websiteId: websiteId,
          enable: arguments['enable'] as bool?,
          type: arguments['type'] as String?,
          websiteSSLId: int.tryParse('${arguments['websiteSSLId'] ?? ''}'),
          certificate: arguments['certificate'] as String?,
          privateKey: arguments['privateKey'] as String?,
          httpConfig: arguments['httpConfig'] as String?,
          sslProtocol:
              (arguments['sslProtocol'] as List?)?.whereType<String>().toList(),
          algorithm: arguments['algorithm'] as String?,
          hsts: arguments['hsts'] as bool?,
          hstsIncludeSubDomains: arguments['hstsIncludeSubDomains'] as bool?,
          http3: arguments['http3'] as bool?,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteHttpsConfig failed: $e');
      return writeError(e);
    }
  }

  /// OpenResty 未安装判定（/websites/check preCheck 返回项）。
  /// 上游建站向导语义：未安装时拦截创建并提示先装 OpenResty，
  /// 而不是提交一个注定以 "record not found" 失败的创建。
  static bool openrestyMissingInPreCheck(List<Map<String, dynamic>> checks) =>
      checks.any(
        (item) =>
            '${item['appName'] ?? ''}'.toLowerCase().contains('openresty') &&
            '${item['status'] ?? ''}'.contains('未安装'),
      );

  /// 新建网站（WinUI3 网站页新建表单，最小字段集对齐 Flutter 建站向导
  /// 的 deployment 缺省路径）。参数：
  /// `{primaryDomain: String, alias?: String, port?: int|String(default 80),
  ///   type?: String(default 'deployment'), remark?: String}`
  static Future<Map<String, dynamic>> createWebsite(dynamic arguments) async {
    try {
      final primaryDomain =
          (arguments['primaryDomain'] as String? ?? '').trim();
      if (primaryDomain.isEmpty) {
        return {'success': false, 'error': 'primaryDomain is required'};
      }
      final alias =
          (arguments['alias'] as String? ?? '').trim().isNotEmpty
              ? (arguments['alias'] as String).trim()
              : primaryDomain.replaceAll('.', '_');
      final port = int.tryParse('${arguments['port'] ?? 80}') ?? 80;
      final type = arguments['type'] as String? ?? 'deployment';
      final remark = (arguments['remark'] as String? ?? '').trim();

      // 服务端要求 webSiteGroupId 必填且必须存在（record not found 兜底）：
      // 新装面板无 website 分组时先创建默认分组。
      var groups = await GroupService().listGroups('website');
      if (groups.isEmpty) {
        groups = await GroupService().createGroup(
          type: 'website',
          name: '默认网站',
        );
      }
      final groupId = groups.first.id ?? 1;

      // 与 Flutter 建站向导同序：先 preCheck 再 create；OpenResty 未安装时
      // 快速失败，不提交注定失败的创建。
      final checks = await WebsiteRepository().preCheckWebsite({});
      if (openrestyMissingInPreCheck(checks)) {
        return {
          'success': false,
          'error': 'OpenResty 未安装，请先在 1Panel 应用商店安装 OpenResty 后再创建网站',
        };
      }
      // 服务端按 appInstallID 定位 openresty 安装实例（record not found 实测根因）。
      int? openrestyInstallId;
      try {
        final installed = await writeAppService().getInstalledApps();
        for (final a in installed) {
          if ((a.appKey ?? '').toLowerCase() == 'openresty' &&
              a.id != null &&
              a.id! > 0) {
            openrestyInstallId = a.id;
            break;
          }
        }
      } catch (e) {
        appLogger.wWithPackage('core.channel', 'createWebsite: discover openresty install failed: $e');
      }
      await WebsiteRepository().createWebsite(
        WebsiteCreate(
          alias: alias,
          name: primaryDomain,
          remark: remark.isEmpty ? null : remark,
          type: type,
          // 服务端要求 appType 枚举（new/installed）：静态部署挂已装 OpenResty
          appType: type == 'deployment' ? 'installed' : null,
          appInstallId: openrestyInstallId,
          webSiteGroupId: groupId,
          port: port,
          domains: [
            WebsiteDomain(domain: primaryDomain, port: port, ssl: false),
          ],
          taskId: DateTime.now().millisecondsSinceEpoch.toString(),
          ipv6: false,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createWebsite failed: $e');
      return writeError(e);
    }
  }
}
