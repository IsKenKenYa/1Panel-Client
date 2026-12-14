import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:onepanel_client/core/config/api_constants.dart';
import 'package:onepanel_client/core/network/api_envelope.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/network/panel_http_client.dart';
import 'package:onepanel_client/core/network/panel_password_encryptor.dart';
import 'package:onepanel_client/data/models/auth_models.dart';
import 'package:onepanel_client/data/models/setting_models.dart' show PasskeyInfo;

class PanelSessionException implements Exception {
  const PanelSessionException(this.message, {this.code, this.serverKey});

  final String message;
  final int? code;
  final String? serverKey;

  @override
  String toString() => message;
}

class PanelLoginMeta {
  const PanelLoginMeta({
    required this.needCaptcha,
    required this.passkeySetting,
    required this.hasPublicKey,
    this.language,
  });

  final bool needCaptcha;
  final bool passkeySetting;
  final bool hasPublicKey;
  final String? language;
}

class PanelSessionLoginResult {
  const PanelSessionLoginResult({
    required this.authenticated,
    required this.mfaRequired,
    this.mfaSession,
    this.username,
  });

  final bool authenticated;
  final bool mfaRequired;
  final String? mfaSession;
  final String? username;
}

class PanelCurrentUserInfo {
  const PanelCurrentUserInfo({
    required this.name,
    required this.mfaEnabled,
    required this.mfaInterval,
  });

  final String name;
  final bool mfaEnabled;
  final int mfaInterval;

  factory PanelCurrentUserInfo.fromJson(Map<String, dynamic> json) {
    final status = (json['mfaStatus'] as String? ?? '').trim().toLowerCase();
    return PanelCurrentUserInfo(
      name: json['name'] as String? ?? '',
      mfaEnabled: status == 'enable' || status == 'enabled' || status == 'true',
      mfaInterval: (json['mfaInterval'] as num?)?.toInt() ?? 30,
    );
  }
}

class PanelMfaSetupInfo {
  const PanelMfaSetupInfo({
    required this.secret,
    required this.qrImage,
    required this.interval,
  });

  final String secret;
  final String qrImage;
  final int interval;
}

/// 面向 1Panel 临时账号会话鉴权端点的内存级客户端。
///
/// 与常规 `1Panel-Token` OpenAPI 通道完全隔离，会话 Cookie 与 CSRF 令牌仅驻留内存，
/// 用毕注销或随连接释放，不写入持久存储。
class PanelSessionClient {
  PanelSessionClient({
    required String baseUrl,
    bool allowInsecureTls = false,
    String? defaultEntrance,
    bool isBrowserRuntime = kIsWeb,
  })  : _defaultEntrance = defaultEntrance?.trim(),
        _isBrowserRuntime = isBrowserRuntime,
        _dio = PanelHttpClient.create(
          baseUrl: baseUrl,
          allowInsecureTls: allowInsecureTls,
          logPackage: 'core.network.panel_session',
        ) {
    _dio.options.followRedirects = false;
    _dio.options.maxRedirects = 0;
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onResponse: _onResponse,
        onError: _onError,
      ),
    );
  }

  static const String _cookieEpochExtraKey = '_panelSessionCookieEpoch';

  final Dio _dio;
  final String? _defaultEntrance;
  final bool _isBrowserRuntime;
  final Map<String, String> _cookies = <String, String>{};
  String? _publicKeyPem;
  String? _sessionEntrance;
  bool _closed = false;
  int _cookieEpoch = 0;

  bool get hasSessionCookie =>
      (_cookies['psession'] ?? '').trim().isNotEmpty;

  String? get publicKeyPem => _publicKeyPem;

  void _onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_cookieEpochExtraKey] = _cookieEpoch;
    if (_cookies.isNotEmpty) {
      options.headers['Cookie'] = _cookies.entries
          .map((e) => '${e.key}=${e.value}')
          .join('; ');
    }
    final csrfToken = _cookies['pcsrftoken'];
    if (csrfToken != null && csrfToken.isNotEmpty) {
      options.headers['X-CSRF-Token'] = csrfToken;
    }
    final entrance = _sessionEntrance ?? _defaultEntrance;
    if (entrance != null &&
        entrance.isNotEmpty &&
        !options.headers.containsKey('EntranceCode')) {
      options.headers['EntranceCode'] = base64.encode(utf8.encode(entrance));
    }
    handler.next(options);
  }

  void _onResponse(Response response, ResponseInterceptorHandler handler) {
    if (!_closed &&
        response.requestOptions.extra[_cookieEpochExtraKey] == _cookieEpoch) {
      _captureCookies(response.headers['set-cookie']);
    }
    handler.next(response);
  }

  void _onError(DioException err, ErrorInterceptorHandler handler) {
    if (!_closed &&
        err.requestOptions.extra[_cookieEpochExtraKey] == _cookieEpoch) {
      _captureCookies(err.response?.headers['set-cookie']);
    }
    handler.next(err);
  }

  void _captureCookies(List<String>? setCookieHeaders) {
    if (setCookieHeaders == null || setCookieHeaders.isEmpty) return;
    for (final header in setCookieHeaders) {
      final segments = header.split(';');
      if (segments.isEmpty) continue;
      final pair = segments.first.trim();
      final eqIndex = pair.indexOf('=');
      if (eqIndex <= 0) continue;
      final name = pair.substring(0, eqIndex).trim();
      final value = pair.substring(eqIndex + 1).trim();
      final isExpired = segments.skip(1).any((part) {
        final normalized = part.trim().toLowerCase();
        return normalized == 'max-age=0' || normalized.startsWith('max-age=-');
      });
      if (isExpired || value.isEmpty) {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
      if (name == 'panel_public_key' && value.isNotEmpty) {
        _publicKeyPem = PanelPasswordEncryptor.decodeCookiePublicKey(value);
      }
    }
  }

  Future<PanelLoginMeta> fetchLoginMeta() async {
    final payload = await _requestMap('GET', '/core/auth/setting');
    final rawLanguage = (payload['language'] as String?)?.trim();
    return PanelLoginMeta(
      needCaptcha: payload['needCaptcha'] == true || payload['captcha'] == true,
      passkeySetting: payload['passkeySetting'] == true,
      hasPublicKey: _publicKeyPem != null && _publicKeyPem!.isNotEmpty,
      language:
          (rawLanguage == null || rawLanguage.isEmpty) ? null : rawLanguage,
    );
  }

  Future<CaptchaData?> fetchCaptcha() async {
    final raw = await _requestData('GET', '/core/auth/captcha');
    if (raw is! Map) return null;
    final parsed = CaptchaData.fromJson(Map<String, dynamic>.from(raw));
    if (parsed.captchaId == null &&
        parsed.base64 == null &&
        parsed.imagePath == null) {
      return null;
    }
    return parsed;
  }

  Future<PanelSessionLoginResult> login({
    required String username,
    required String password,
    String language = 'zh',
    String? captcha,
    String? captchaId,
    String? entranceCode,
  }) async {
    final trimmedEntrance = entranceCode?.trim();
    if (trimmedEntrance != null && trimmedEntrance.isNotEmpty) {
      _sessionEntrance = trimmedEntrance;
    }
    if (_publicKeyPem == null || _publicKeyPem!.isEmpty) {
      await fetchLoginMeta();
    }
    final publicKeyPem = _publicKeyPem;
    if (publicKeyPem == null || publicKeyPem.isEmpty) {
      throw const PanelSessionException(
        '未能获取面板公钥，请改用网页管理',
        serverKey: 'ErrSessionPublicKey',
      );
    }
    final encodedPassword = PanelPasswordEncryptor.encrypt(
      password: password,
      publicKeyPem: publicKeyPem,
    );

    final body = <String, dynamic>{
      'name': username.trim(),
      'password': encodedPassword,
      'language': language,
      if (captcha != null && captcha.trim().isNotEmpty)
        'captcha': captcha.trim(),
      if (captchaId != null && captchaId.trim().isNotEmpty)
        'captchaID': captchaId.trim(),
    };
    final data = await _requestMap(
      'POST',
      '/core/auth/login',
      data: body,
      options: DioClient.sensitiveOptions,
    );
    return _parseLoginResult(data, fallbackName: username.trim());
  }

  Future<PanelSessionLoginResult> completeMfaLogin({
    required String sessionId,
    required String code,
    String? entranceCode,
  }) async {
    final trimmedEntrance = entranceCode?.trim();
    if (trimmedEntrance != null && trimmedEntrance.isNotEmpty) {
      _sessionEntrance = trimmedEntrance;
    }
    final data = await _requestMap(
      'POST',
      '/core/auth/mfalogin',
      data: <String, dynamic>{
        'sessionId': sessionId,
        'code': code.trim(),
      },
      options: DioClient.sensitiveOptions,
    );
    return _parseLoginResult(data);
  }

  /// 发起通行密钥登录，返回会话编号与挑战。
  Future<PasskeyBeginResponse> beginPasskeyLogin() async {
    final data = await _requestMap(
      'POST',
      '/core/auth/passkey/begin',
      options: DioClient.sensitiveOptions,
    );
    final parsed = PasskeyBeginResponse.fromJson(data);
    if ((parsed.sessionId ?? '').isEmpty || parsed.publicKey is! Map) {
      throw const FormatException('Invalid Passkey login challenge');
    }
    return parsed;
  }

  /// 完成通行密钥登录，返回登录结果。
  Future<PanelSessionLoginResult> finishPasskeyLogin({
    required String sessionId,
    required Map<String, dynamic> credential,
  }) async {
    final data = await _requestMap(
      'POST',
      '/core/auth/passkey/finish',
      data: credential,
      options: DioClient.sensitiveOptions.copyWith(
        headers: <String, dynamic>{'Passkey-Session': sessionId},
      ),
    );
    return _parseLoginResult(data);
  }

  /// 更新 API 接口配置。
  Future<void> updateApiConfig(Map<String, dynamic> config) async {
    await _requestData(
      'POST',
      '/core/auth/api/update',
      data: config,
      options: DioClient.sensitiveOptions,
    );
  }

  /// 密码到期后重置。
  Future<void> resetExpiredPassword(Map<String, dynamic> request) async {
    await _requestData(
      'POST',
      '/core/auth/expired/reset',
      data: request,
      options: DioClient.sensitiveOptions,
    );
  }

  Future<PanelCurrentUserInfo> getCurrentUser() async {
    final data = await _requestMap(
      'GET',
      '/core/auth/current',
      options: DioClient.sensitiveOptions,
    );
    return PanelCurrentUserInfo.fromJson(data);
  }

  /// 更新当前用户资料。
  Future<Map<String, dynamic>> updateCurrentUser(
    Map<String, dynamic> request,
  ) async {
    return _requestMap(
      'POST',
      '/core/auth/current/update',
      data: request,
      options: DioClient.sensitiveOptions,
    );
  }

  /// 生成 API 密钥，返回面板签发的密钥字符串。
  Future<String> generateApiKey() async {
    final raw = await _requestData(
      'POST',
      '/core/auth/api/generate',
      options: DioClient.sensitiveOptions,
    );
    if (raw is! String || raw.isEmpty) {
      throw const FormatException('面板未返回 API 密钥');
    }
    return raw;
  }

  Future<PanelMfaSetupInfo> loadMfaSetup({
    String title = 'KenPanel',
    int interval = 30,
  }) async {
    final data = await _requestMap(
      'POST',
      '/core/auth/mfa',
      data: <String, dynamic>{'title': title, 'interval': interval},
      options: DioClient.sensitiveOptions,
    );
    final secret = (data['secret'] as String? ?? '').trim();
    final qrImage = (data['qrImage'] as String? ?? '').trim();
    if (secret.isEmpty || qrImage.isEmpty) {
      throw const FormatException('Invalid MFA setup response');
    }
    return PanelMfaSetupInfo(
      secret: secret,
      qrImage: qrImage,
      interval: interval,
    );
  }

  Future<void> bindMfa({
    required String secret,
    required String code,
    int interval = 30,
  }) async {
    await _requestData(
      'POST',
      '/core/auth/mfa/bind',
      data: <String, dynamic>{
        'secret': secret.trim(),
        'code': code.trim(),
        'interval': interval,
      },
      options: DioClient.sensitiveOptions,
    );
  }

  Future<void> closeMfa() async {
    await _requestData(
      'POST',
      '/core/auth/mfa/close',
      options: DioClient.sensitiveOptions,
    );
  }

  Future<List<PasskeyInfo>> listPasskeys() async {
    final raw = await _requestData(
      'GET',
      '/core/auth/passkey/list',
      options: DioClient.sensitiveOptions,
    );
    if (raw is! List) {
      throw const FormatException('Invalid Passkey list response');
    }
    return raw
        .map((item) => PasskeyInfo.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList(growable: false);
  }

  Future<PasskeyBeginResponse> beginPasskeyRegister(String name) async {
    final data = await _requestMap(
      'POST',
      '/core/auth/passkey/register/begin',
      data: <String, dynamic>{'name': name.trim()},
      options: DioClient.sensitiveOptions,
    );
    final parsed = PasskeyBeginResponse.fromJson(data);
    if ((parsed.sessionId ?? '').isEmpty || parsed.publicKey is! Map) {
      throw const FormatException('Invalid Passkey registration challenge');
    }
    return parsed;
  }

  Future<void> finishPasskeyRegister({
    required String sessionId,
    required Map<String, dynamic> credential,
  }) async {
    await _requestData(
      'POST',
      '/core/auth/passkey/register/finish',
      data: credential,
      options: DioClient.sensitiveOptions.copyWith(
        headers: <String, dynamic>{'Passkey-Session': sessionId},
      ),
    );
  }

  Future<void> deletePasskey(String id) async {
    await _requestData(
      'POST',
      '/core/auth/passkey/del',
      data: <String, dynamic>{'id': id},
      options: DioClient.sensitiveOptions,
    );
  }

  Future<bool> logout() async {
    if (_closed) return true;
    var remoteRevoked = true;
    try {
      if (!_isBrowserRuntime && hasSessionCookie) {
        await _requestData('POST', '/core/auth/logout');
      }
    } catch (_) {
      // 注销请求失败时仍清理本地内存会话，同时向上层报告未确认服务端吊销。
      remoteRevoked = false;
    } finally {
      _cookieEpoch++;
      _cookies.clear();
      _sessionEntrance = null;
    }
    return remoteRevoked;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _cookieEpoch++;
    _cookies.clear();
    _publicKeyPem = null;
    _sessionEntrance = null;
    _dio.close(force: true);
  }

  PanelSessionLoginResult _parseLoginResult(
    Map<String, dynamic> data, {
    String? fallbackName,
  }) {
    final mfaStatus = (data['mfaStatus'] ?? '').toString().trim().toLowerCase();
    final mfaSession = data['mfaSession'] as String?;
    if ((mfaStatus == 'enable' || mfaStatus == 'true') &&
        mfaSession != null &&
        mfaSession.isNotEmpty) {
      return PanelSessionLoginResult(
        authenticated: false,
        mfaRequired: true,
        mfaSession: mfaSession,
        username: data['name'] as String? ?? fallbackName,
      );
    }
    return PanelSessionLoginResult(
      authenticated: true,
      mfaRequired: false,
      username: data['name'] as String? ?? fallbackName,
    );
  }

  Future<Map<String, dynamic>> _requestMap(
    String method,
    String endpoint, {
    dynamic data,
    Options? options,
  }) async {
    final raw = await _requestData(
      method,
      endpoint,
      data: data,
      options: options,
    );
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    throw FormatException('Expected object payload from $endpoint');
  }

  Future<dynamic> _requestData(
    String method,
    String endpoint, {
    dynamic data,
    Options? options,
  }) async {
    if (_isBrowserRuntime) {
      throw const PanelSessionException(
        'Web 端受浏览器 Cookie 安全限制不支持应用内会话登录，请使用面板网页入口',
        serverKey: 'ErrSessionBrowserUnsupported',
      );
    }
    if (_closed) {
      throw StateError('PanelSessionClient has been closed');
    }
    final path = ApiConstants.buildApiPath(endpoint);
    final mergedOptions = (options ?? Options()).copyWith(
      method: method,
      followRedirects: false,
      maxRedirects: 0,
    );
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: data,
        options: mergedOptions,
      );
      return _unwrapEnvelope(
        response.data,
        contentType: response.headers.value(Headers.contentTypeHeader),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != null && status >= 300 && status < 400) {
        throw PanelSessionException(
          '会话通道不允许重定向，请使用面板直连地址',
          code: status,
          serverKey: 'ErrSessionRedirect',
        );
      }
      final body = e.response?.data;
      if (body is Map) {
        final code = body['code'] as int?;
        final rawMsg = (body['message'] as String?)?.trim();
        if (rawMsg != null && rawMsg.isNotEmpty) {
          throw PanelSessionException(
            _humanizeServerKey(rawMsg),
            code: code ?? status,
            serverKey: rawMsg,
          );
        }
      }
      throw PanelSessionException(
        PanelHttpClient.describeDioError(e),
        code: status,
      );
    }
  }

  dynamic _unwrapEnvelope(dynamic raw, {String? contentType}) {
    if (ApiEnvelope.isHtmlFallback(payload: raw, contentType: contentType)) {
      throw const PanelSessionException(
        '当前面板版本或安全入口路径不可达',
        code: 404,
        serverKey: 'ErrSessionHtmlFallback',
      );
    }
    final code = ApiEnvelope.codeOf(raw);
    if (code != null && code != ApiEnvelope.successCode) {
      final serverKey = ApiEnvelope.messageOf(raw);
      throw PanelSessionException(
        _humanizeServerKey(serverKey ?? 'Error ($code)'),
        code: code,
        serverKey: serverKey,
      );
    }
    return ApiEnvelope.unwrap(raw);
  }

  static String _humanizeServerKey(String raw) {
    if (raw == 'ErrAuth') return '面板用户名或密码错误';
    if (raw == 'ErrEntrance') return '安全入口校验失败';
    if (raw == 'ErrCaptchaCode') return '图形验证码错误';
    if (raw == 'ErrMFA') return 'MFA 验证码错误或已过期';
    if (raw == 'ErrLoginLocked') return '登录失败次数过多，请稍后再试';
    if (raw == 'ErrPasskeyDisabled') {
      return 'Passkey 需要与 BindDomain 一致的 HTTPS 面板连接';
    }
    if (raw == 'ErrPasskeyNotConfigured') return '面板尚未绑定域名或未配置 Passkey';
    if (raw == 'ErrPasskeyLimit') return '已达到 Passkey 注册数量上限';
    if (raw == 'ErrPasskeyDuplicate') return '该 Passkey 凭证已存在';
    return raw;
  }
}
