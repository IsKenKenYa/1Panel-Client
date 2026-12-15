import '../../../data/models/website_ssl_crud_models.dart';
import 'package:onepanel_client/core/services/openresty/openresty_service.dart';
import 'package:onepanel_client/core/services/settings/panel_ssl_service.dart';
import 'package:onepanel_client/core/services/website/website_certificate_service.dart';
import '../../network/network_exceptions.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_support.dart';

/// 写通道网关域：OpenResty 配置源与 HTTPS 跳转开关，面板 SSL 与站点证书
/// 查询，证书上传、申请与删除。
class NativeChannelGatewayWriteHandlers {
  // ── OpenResty（B16）─────────────────────────────────────────────────────

  /// 保存 OpenResty 配置源文本。参数：`{content: String 非空}`
  static Future<Map<String, dynamic>> updateOpenrestyConfig(
      dynamic arguments) async {
    try {
      final content = arguments['content'] as String? ?? '';
      if (content.trim().isEmpty) {
        return {'success': false, 'error': 'content is required'};
      }
      await OpenRestyService().updateConfigSource(content);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateOpenrestyConfig failed: $e');
      return writeError(e);
    }
  }

  // ── 安全网关（B18，只读最小集）──────────────────────────────────────────

  /// 面板 SSL 信息。
  static Future<dynamic> getPanelSslInfo(dynamic arguments) async {
    try {
      return await PanelSslService().getSslInfo();
    } catch (e) {
      if (e is NoServerConfiguredException) {
        appLogger.iWithPackage('core.channel', 'getPanelSslInfo skipped: No active server configured.');
      } else {
        appLogger.eWithPackage('core.channel', 'Failed to get panel ssl info for native: $e');
      }
      return <String, dynamic>{};
    }
  }

  /// 网站证书列表（核心字段）。
  static Future<dynamic> getWebsiteCertificates(dynamic arguments) async {
    try {
      final certs = await WebsiteCertificateService().searchCertificates(
        pageSize: 50,
      );
      return certs
          .map((c) => {
                'id': c.id ?? 0,
                'primaryDomain': c.primaryDomain ?? '',
                'provider': c.provider ?? '',
                'startDate': c.startDate ?? '',
                'expireDate': c.expireDate ?? '',
              })
          .toList();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'Failed to get website certificates for native: $e');
      return [];
    }
  }

  // ── 网关 HTTPS 开关（B19）────────────────────────────────────────────────

  static const Set<String> _httpsOperates = {'enable', 'disable'};

  /// OpenResty 默认 HTTPS 跳转开关。参数：
  /// `{operate: 'enable'|'disable', sslRejectHandshake?: bool}`
  static Future<Map<String, dynamic>> updateOpenrestyHttps(
      dynamic arguments) async {
    try {
      final operate = (arguments['operate'] as String? ?? '').trim();
      if (!_httpsOperates.contains(operate)) {
        return {'success': false, 'error': 'Unsupported operate: $operate'};
      }
      await OpenRestyService().updateHttps({
        'operate': operate,
        if (arguments['sslRejectHandshake'] != null)
          'sslRejectHandshake': arguments['sslRejectHandshake'],
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateOpenrestyHttps failed: $e');
      return writeError(e);
    }
  }

  // ── 证书上传（B21，网关写策略）──────────────────────────────────────────

  /// 上传证书（粘贴形态）。参数：
  /// `{certificate: String 必填, privateKey: String 必填, description?: String}`
  static Future<Map<String, dynamic>> uploadCertificate(
      dynamic arguments) async {
    try {
      final certificate = (arguments['certificate'] as String? ?? '').trim();
      final privateKey = (arguments['privateKey'] as String? ?? '').trim();
      if (certificate.isEmpty || privateKey.isEmpty) {
        return {'success': false, 'error': 'certificate and privateKey are required'};
      }
      final description = (arguments['description'] as String? ?? '').trim();
      await WebsiteCertificateService().uploadCertificate(
        WebsiteSSLUpload(
          type: 'paste',
          certificate: certificate,
          privateKey: privateKey,
          description: description.isEmpty ? null : description,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'uploadCertificate failed: $e');
      return writeError(e);
    }
  }

  /// 应用（申请/续签）证书。参数：`{id: int 必填}`
  static Future<Map<String, dynamic>> applyCertificate(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await WebsiteCertificateService().applyCertificate(
        WebsiteSSLApply(id: id),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'applyCertificate failed: $e');
      return writeError(e);
    }
  }

  /// 删除证书。参数：`{id: int 必填}`
  static Future<Map<String, dynamic>> deleteWebsiteCertificate(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await WebsiteCertificateService().deleteCertificate(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteWebsiteCertificate failed: $e');
      return writeError(e);
    }
  }
}
