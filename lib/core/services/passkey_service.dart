import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';

enum PasskeyIssueCode {
  appleAssociatedDomain,
  androidOrigin,
  windowsCustomPort,
}

class PasskeyAvailabilityResult {
  const PasskeyAvailabilityResult({
    required this.isSupported,
    this.reason,
    this.issueCode,
  });

  const PasskeyAvailabilityResult.supported()
      : isSupported = true,
        reason = null,
        issueCode = null;

  const PasskeyAvailabilityResult.unsupported(
    this.reason, {
    this.issueCode,
  }) : isSupported = false;

  final bool isSupported;
  final String? reason;
  final PasskeyIssueCode? issueCode;
}

class PasskeyService {
  PasskeyService({
    PasskeyAuthenticator? authenticator,
    List<String> associatedAppleDomains = const <String>[],
  })  : _authenticator = authenticator ?? PasskeyAuthenticator(),
        _associatedAppleDomains = associatedAppleDomains
            .map((e) => e.trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);

  final PasskeyAuthenticator _authenticator;
  final List<String> _associatedAppleDomains;

  bool hasRelyingPartyAssociation(String serverUrl) {
    if (kIsWeb) return true;
    if (PlatformCapabilities.current().isOhos) return false;
    final uri = Uri.tryParse(serverUrl);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return false;
    }
    final host = uri.host.trim().toLowerCase();
    if (host.isEmpty) return false;
    switch (defaultTargetPlatform.name) {
      case 'iOS':
      case 'macOS':
        return _associatedAppleDomains.any(
          (domain) => host == domain || host.endsWith('.$domain'),
        );
      case 'windows':
        return !uri.hasPort || uri.port == 443;
      default:
        return false;
    }
  }

  Future<PasskeyAvailabilityResult> getAvailabilityForServer(
    String serverUrl,
  ) async {
    final availability = await getAvailability();
    if (!availability.isSupported) {
      return availability;
    }
    if (!hasRelyingPartyAssociation(serverUrl)) {
      if (defaultTargetPlatform.name == 'android') {
        return const PasskeyAvailabilityResult.unsupported(
          'Android 原生通行密钥使用应用签名来源，与 1Panel Web 来源校验不兼容，请通过下方网页入口在浏览器中注册',
          issueCode: PasskeyIssueCode.androidOrigin,
        );
      }
      if (defaultTargetPlatform.name == 'windows') {
        return const PasskeyAvailabilityResult.unsupported(
          'Windows 原生通行密钥仅支持标准 443 端口 HTTPS 域名，非标准端口请通过下方网页入口在浏览器中注册',
          issueCode: PasskeyIssueCode.windowsCustomPort,
        );
      }
      return const PasskeyAvailabilityResult.unsupported(
        'Apple 客户端未声明面板域名 Associated Domains，请通过下方网页入口在浏览器中注册 Passkey',
        issueCode: PasskeyIssueCode.appleAssociatedDomain,
      );
    }
    return availability;
  }

  Future<PasskeyAvailabilityResult> getAvailability() async {
    final capabilities = PlatformCapabilities.current();
    if (capabilities.isOhos) {
      return const PasskeyAvailabilityResult.unsupported(
        '当前平台暂不支持 Passkey',
      );
    }
    if (defaultTargetPlatform == TargetPlatform.linux) {
      return const PasskeyAvailabilityResult.unsupported('Linux 仅提供占位提示');
    }

    try {
      if (kIsWeb) {
        final availability = await _authenticator.getAvailability().web();
        if (availability.hasPasskeySupport) {
          return const PasskeyAvailabilityResult.supported();
        }
        return const PasskeyAvailabilityResult.unsupported('当前浏览器不支持 Passkey');
      }

      switch (defaultTargetPlatform.name) {
        case 'android':
          final availability = await _authenticator.getAvailability().android();
          if (availability.hasPasskeySupport) {
            return const PasskeyAvailabilityResult.supported();
          }
          return const PasskeyAvailabilityResult.unsupported('当前设备不支持 Passkey');
        case 'iOS':
        case 'macOS':
          final availability = await _authenticator.getAvailability().iOS();
          if (availability.hasPasskeySupport) {
            return const PasskeyAvailabilityResult.supported();
          }
          return const PasskeyAvailabilityResult.unsupported(
              '当前 Apple 设备不支持 Passkey');
        case 'windows':
          final availability = await _authenticator.getAvailability().windows();
          if (availability.hasPasskeySupport) {
            return const PasskeyAvailabilityResult.supported();
          }
          return const PasskeyAvailabilityResult.unsupported(
              '当前 Windows 设备不支持 Passkey');
        case 'fuchsia':
        case 'linux':
        case 'ohos':
        default:
          return const PasskeyAvailabilityResult.unsupported(
              '当前平台暂不支持 Passkey');
      }
    } catch (e, stackTrace) {
      appLogger.wWithPackage(
        'core.services.passkey_service',
        'getAvailability failed',
        error: e,
        stackTrace: stackTrace,
      );
      return PasskeyAvailabilityResult.unsupported(toUserMessage(e));
    }
  }

  static Map<String, dynamic> normalizeRegisterPublicKey(
    Map<String, dynamic> raw,
  ) {
    final normalized = Map<String, dynamic>.from(raw);
    final rpRaw = raw['rp'];
    if (rpRaw is Map) {
      final rp = Map<String, dynamic>.from(rpRaw);
      final id = (rp['id'] ?? '').toString().trim();
      final name = (rp['name'] ?? '').toString().trim();
      rp['id'] = id;
      rp['name'] = name.isEmpty ? id : name;
      normalized['rp'] = rp;
    }

    final userRaw = raw['user'];
    if (userRaw is Map) {
      final user = Map<String, dynamic>.from(userRaw);
      final name = (user['name'] ?? '').toString().trim();
      final displayName = (user['displayName'] ?? '').toString().trim();
      user['id'] = (user['id'] ?? '').toString();
      user['name'] = name.isEmpty ? (displayName.isEmpty ? 'user' : displayName) : name;
      user['displayName'] = displayName.isEmpty ? user['name'] : displayName;
      normalized['user'] = user;
    }

    final selectionRaw = raw['authenticatorSelection'];
    if (selectionRaw is Map) {
      final selection = Map<String, dynamic>.from(selectionRaw);
      selection['requireResidentKey'] = selection['requireResidentKey'] == true;
      selection['residentKey'] =
          (selection['residentKey'] as String?)?.isNotEmpty == true
              ? selection['residentKey']
              : 'preferred';
      selection['userVerification'] =
          (selection['userVerification'] as String?)?.isNotEmpty == true
              ? selection['userVerification']
              : 'preferred';
      normalized['authenticatorSelection'] = selection;
    }

    final excludeRaw = raw['excludeCredentials'];
    if (excludeRaw is List) {
      normalized['excludeCredentials'] = excludeRaw
          .whereType<Map>()
          .map((item) {
            final cred = Map<String, dynamic>.from(item);
            final transports = cred['transports'];
            return <String, dynamic>{
              'type': (cred['type'] as String?)?.isNotEmpty == true
                  ? cred['type']
                  : 'public-key',
              'id': (cred['id'] ?? '').toString(),
              'transports': transports is List
                  ? transports.map((e) => e.toString()).toList()
                  : const <String>[],
            };
          })
          .where((cred) => (cred['id'] as String).isNotEmpty)
          .toList();
    }

    return normalized;
  }

  Future<Map<String, dynamic>> registerCredential(
    Map<String, dynamic> publicKey,
  ) async {
    final request = RegisterRequestType.fromJson(
      normalizeRegisterPublicKey(publicKey),
    );
    final response = await _authenticator.register(request);
    return response.toJson();
  }

  /// 使用已登记的通行密钥完成登录验证，返回提交给服务端的凭据。
  Future<Map<String, dynamic>> authenticateCredential(
    Map<String, dynamic> publicKey,
  ) async {
    final request = AuthenticateRequestType.fromJson(publicKey);
    final response = await _authenticator.authenticate(request);
    return response.toJson();
  }

  String toUserMessage(Object error) {
    if (error is PasskeyAuthCancelledException) {
      return '已取消 Passkey 验证';
    }
    if (error is DomainNotAssociatedException) {
      final message = error.message?.trim();
      if (message != null && message.isNotEmpty) {
        return message;
      }
      return '域名关联校验失败，请检查平台配置';
    }
    if (error is NoCredentialsAvailableException) {
      return '未找到可用 Passkey';
    }
    if (error is DeviceNotSupportedException ||
        error is PasskeyUnsupportedException) {
      return '当前设备不支持 Passkey';
    }
    if (error is TimeoutException) {
      return 'Passkey 操作超时，请重试';
    }
    if (error is MissingGoogleSignInException) {
      return '请先在设备上登录 Google 账户';
    }
    if (error is NoCreateOptionException) {
      final text = error.message?.trim();
      return (text == null || text.isEmpty) ? '无法创建 Passkey' : text;
    }
    final text = error.toString().trim();
    if (text.isNotEmpty) {
      return text;
    }
    return 'Passkey 操作失败';
  }
}
