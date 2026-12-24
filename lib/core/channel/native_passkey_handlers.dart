import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:onepanel_client/core/services/settings/settings_service.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/auth_models.dart' show CaptchaData;
import 'package:onepanel_client/data/models/setting_models.dart'
    show PasskeyInfo;

/// 原生通行密钥与面板账号会话通道分发器。
///
/// 会话客户端与登录态仅驻留内存并按 `server.id` 隔离，绝不写入持久存储。
class NativePasskeyHandlers {
  NativePasskeyHandlers._();

  static const String _logPackage = 'core.channel.native_passkey_handlers';
  static const int _defaultMfaInterval = 30;

  static const Set<String> methods = <String>{
    'getNativePasskeyState',
    'refreshNativePanelCaptcha',
    'signInNativePanelPassword',
    'verifyNativePanelMfa',
    'signInNativeWithPasskey',
    'registerNativePasskey',
    'deleteNativePasskey',
    'signOutNativePanelSession',
  };

  static bool handles(String method) => methods.contains(method);

  static Future<ApiConfig?> Function()? currentServerLoader;
  static Future<String?> Function(ApiConfig server)? securityEntranceLoader;
  static PanelSessionClient Function(ApiConfig server, String? entrance)?
      sessionClientFactory;
  static PasskeyService Function()? passkeyServiceFactory;

  static final Map<String, _ServerPasskeySession> _sessions =
      <String, _ServerPasskeySession>{};

  static void clearServerSession(String serverId) {
    final removed = _sessions.remove(serverId);
    removed?.client.close();
  }

  static void clearAllSessions() {
    for (final session in _sessions.values) {
      session.client.close();
    }
    _sessions.clear();
  }

  static void resetForTesting() {
    clearAllSessions();
    currentServerLoader = null;
    securityEntranceLoader = null;
    sessionClientFactory = null;
    passkeyServiceFactory = null;
  }

  static Future<Map<String, Object?>> dispatch(
    String method,
    dynamic arguments,
  ) async {
    final args = _asArgsMap(arguments);
    switch (method) {
      case 'getNativePasskeyState':
        return _getNativePasskeyState(args);
      case 'refreshNativePanelCaptcha':
        return _refreshNativePanelCaptcha();
      case 'signInNativePanelPassword':
        return _signInNativePanelPassword(args);
      case 'verifyNativePanelMfa':
        return _verifyNativePanelMfa(args);
      case 'signInNativeWithPasskey':
        return _signInNativeWithPasskey(args);
      case 'registerNativePasskey':
        return _registerNativePasskey(args);
      case 'deleteNativePasskey':
        return _deleteNativePasskey(args);
      case 'signOutNativePanelSession':
        return _signOutNativePanelSession();
      default:
        throw MissingPluginException(method);
    }
  }

  static Future<Map<String, Object?>> _getNativePasskeyState(
    Map<String, Object?> args,
  ) async {
    final server = await _requireCurrentServer();
    final isOnePanel = _isOnePanel(server);
    final sessionSupported = isOnePanel && !kIsWeb;
    final existingSession = _sessions[server.id];
    final cachedEntrance = (existingSession != null &&
            existingSession.serverUrl == server.url &&
            existingSession.allowInsecureTls == server.allowInsecureTls)
        ? existingSession.securityEntrance
        : null;
    final entrance = (isOnePanel || securityEntranceLoader != null)
        ? await _loadSecurityEntrance(server, fallback: cachedEntrance)
        : null;
    final passkeyService = _createPasskeyService();
    final availability =
        await passkeyService.getAvailabilityForServer(server.url);

    if (!sessionSupported) {
      return _buildState(
        server: server,
        session: null,
        passkeyService: passkeyService,
        availability: availability,
        securityEntranceOverride: entrance,
      );
    }

    final session = await _ensureSession(
      server,
      loadedEntrance: entrance,
      hasLoadedEntrance: true,
      recreateClientIfEntranceChanged: true,
    );

    final meta = await session.client.fetchLoginMeta();
    session.passkeySetting = meta.passkeySetting;
    session.needsCaptcha = meta.needCaptcha;
    session.panelLanguage = meta.language;

    final refreshCaptcha = args['refreshCaptcha'] == true;
    if (meta.needCaptcha || refreshCaptcha) {
      session.captcha = await session.client.fetchCaptcha();
    } else {
      session.captcha = null;
    }

    if (session.sessionActive) {
      try {
        final user = await session.client.getCurrentUser();
        final passkeyState = await _loadPasskeysSafely(session.client);
        session.currentUser = user;
        _applyPasskeyLoadResult(session, passkeyState, preserveOnError: true);
      } on Object catch (error, stackTrace) {
        if (_isSessionAuthFailure(error)) {
          appLogger.wWithPackage(
            _logPackage,
            '面板会话鉴权已失效，已重置本地会话状态',
            error: error,
            stackTrace: stackTrace,
          );
          _clearAuthenticatedState(session);
        } else {
          rethrow;
        }
      }
    }

    return _buildState(
      server: server,
      session: session,
      passkeyService: passkeyService,
      availability: availability,
    );
  }

  static Future<Map<String, Object?>> _refreshNativePanelCaptcha() async {
    final server = await _requireCurrentServer();
    _requireSessionSupported(server);
    final session = await _ensureSession(server);
    final captcha = await session.client.fetchCaptcha();
    session.captcha = captcha;
    if (captcha != null) {
      session.needsCaptcha = true;
    }
    return _buildState(server: server, session: session);
  }

  static Future<Map<String, Object?>> _signInNativePanelPassword(
    Map<String, Object?> args,
  ) async {
    final username = _optionalTrimmedString(args, 'username');
    if (username == null) {
      throw ArgumentError('请输入面板用户名');
    }
    final rawPassword = args['password'];
    if (rawPassword is! String || rawPassword.trim().isEmpty) {
      throw ArgumentError('请输入面板密码');
    }

    final server = await _requireCurrentServer();
    _requireSessionSupported(server);

    final confirmUntrusted = args['confirmUntrusted'] == true;
    if (!_isTrustedHttps(server) && !confirmUntrusted) {
      throw StateError('当前连接非受信任 HTTPS，请先确认传输风险后再登录');
    }

    final entranceCode = _optionalTrimmedString(args, 'entranceCode');
    final session = await _ensureSession(
      server,
      loadedEntrance: entranceCode,
      hasLoadedEntrance: entranceCode != null,
    );

    final explicitLanguage = _optionalTrimmedString(args, 'language');
    final effectiveLanguage = explicitLanguage ??
        (session.panelLanguage != null && session.panelLanguage!.isNotEmpty
            ? session.panelLanguage!
            : 'zh');
    final captcha = _optionalTrimmedString(args, 'captcha') ??
        _optionalTrimmedString(args, 'captchaCode');
    final explicitCaptchaId = _optionalTrimmedString(args, 'captchaId');
    final effectiveCaptchaId = explicitCaptchaId ??
        (captcha != null ? session.captcha?.captchaId : null);

    // 新一轮密码登录替代此前挂起的 MFA 流程。
    session.mfaRequired = false;
    session.mfaPendingSessionId = null;

    try {
      final result = await session.client.login(
        username: username,
        password: rawPassword,
        language: effectiveLanguage,
        captcha: captcha,
        captchaId: effectiveCaptchaId,
        entranceCode: entranceCode,
      );
      if (entranceCode != null) {
        session.securityEntrance = entranceCode;
      }
      if (result.mfaRequired) {
        session.sessionActive = false;
        session.currentUser = null;
        session.passkeys = const <PasskeyInfo>[];
        session.mfaRequired = true;
        session.mfaPendingSessionId = result.mfaSession;
      } else if (result.authenticated) {
        await _hydrateAuthenticatedSession(session);
      } else {
        throw const PanelSessionException(
          '面板会话登录未返回有效认证状态',
          serverKey: 'ErrSessionLoginFailed',
        );
      }
    } on PanelSessionException catch (error) {
      if (error.serverKey == 'ErrAuth' ||
          error.serverKey == 'ErrCaptchaCode') {
        await _refreshCaptchaBestEffort(session);
      }
      rethrow;
    }

    return _buildState(server: server, session: session);
  }

  static Future<Map<String, Object?>> _verifyNativePanelMfa(
    Map<String, Object?> args,
  ) async {
    final code = _optionalTrimmedString(args, 'code');
    if (code == null) {
      throw ArgumentError('请输入 MFA 验证码');
    }

    final server = await _requireCurrentServer();
    _requireSessionSupported(server);
    final session = await _ensureSession(server);

    final sessionId = _optionalTrimmedString(args, 'sessionId') ??
        session.mfaPendingSessionId?.trim();
    if (sessionId == null || sessionId.isEmpty) {
      throw StateError('缺少待验证的 MFA 会话，请重新登录');
    }

    final entranceCode = _optionalTrimmedString(args, 'entranceCode');
    try {
      final result = await session.client.completeMfaLogin(
        sessionId: sessionId,
        code: code,
        entranceCode: entranceCode,
      );
      if (entranceCode != null) {
        session.securityEntrance = entranceCode;
      }
      if (result.authenticated) {
        await _hydrateAuthenticatedSession(session);
      } else {
        throw const PanelSessionException(
          'MFA 验证未完成，请重试',
          serverKey: 'ErrSessionMfaVerifyFailed',
        );
      }
    } on PanelSessionException catch (error) {
      if (error.serverKey == 'ErrCaptchaCode') {
        session.mfaRequired = false;
        session.mfaPendingSessionId = null;
        await _refreshCaptchaBestEffort(session);
      }
      rethrow;
    }

    return _buildState(server: server, session: session);
  }

  static Future<Map<String, Object?>> _signInNativeWithPasskey(
    Map<String, Object?> args,
  ) async {
    final server = await _requireCurrentServer();
    _requireSessionSupported(server);

    final confirmUntrusted = args['confirmUntrusted'] == true;
    if (!_isTrustedHttps(server) && !confirmUntrusted) {
      throw StateError('当前连接非受信任 HTTPS，请先确认传输风险后再使用 Passkey 登录');
    }

    final passkeyService = _createPasskeyService();
    final availability =
        await passkeyService.getAvailabilityForServer(server.url);
    final passkeySupported = availability.isSupported &&
        passkeyService.hasRelyingPartyAssociation(server.url);
    if (!passkeySupported) {
      final reason = (availability.reason ?? '').trim();
      throw StateError(
        reason.isNotEmpty ? reason : '当前设备或面板地址不支持原生 Passkey 登录',
      );
    }

    final entranceCode = _optionalTrimmedString(args, 'entranceCode');
    final session = await _ensureSession(
      server,
      loadedEntrance: entranceCode,
      hasLoadedEntrance: entranceCode != null,
      recreateClientIfEntranceChanged: entranceCode != null,
    );

    // 新一轮 Passkey 登录替代此前挂起的 MFA 流程。
    session.mfaRequired = false;
    session.mfaPendingSessionId = null;

    final begin = await session.client.beginPasskeyLogin();
    final challengeSessionId = begin.sessionId?.trim();
    final rawPublicKey = begin.publicKey;
    if (challengeSessionId == null ||
        challengeSessionId.isEmpty ||
        rawPublicKey is! Map) {
      throw const FormatException('面板未返回有效的 Passkey 登录挑战');
    }

    final Map<String, dynamic> credential;
    try {
      credential = await passkeyService.authenticateCredential(
        Map<String, dynamic>.from(rawPublicKey),
      );
    } catch (error, stackTrace) {
      appLogger.wWithPackage(
        _logPackage,
        'Passkey 登录凭据验证失败',
        error: error,
        stackTrace: stackTrace,
      );
      throw PanelSessionException(
        passkeyService.toUserMessage(error),
        serverKey: 'ErrPasskeyAuthenticate',
      );
    }

    final result = await session.client.finishPasskeyLogin(
      sessionId: challengeSessionId,
      credential: credential,
    );
    if (result.mfaRequired) {
      session.sessionActive = false;
      session.currentUser = null;
      session.passkeys = const <PasskeyInfo>[];
      session.mfaRequired = true;
      session.mfaPendingSessionId = result.mfaSession;
    } else if (result.authenticated) {
      await _hydrateAuthenticatedSession(session);
    } else {
      throw const PanelSessionException(
        'Passkey 登录未返回有效认证状态',
        serverKey: 'ErrSessionLoginFailed',
      );
    }

    return _buildState(
      server: server,
      session: session,
      passkeyService: passkeyService,
      availability: availability,
    );
  }

  static Future<Map<String, Object?>> _registerNativePasskey(
    Map<String, Object?> args,
  ) async {
    final name = _optionalTrimmedString(args, 'name');
    if (name == null) {
      throw ArgumentError('请输入 Passkey 名称');
    }

    final server = await _requireCurrentServer();
    _requireSessionSupported(server);
    final session = await _ensureSession(server);
    final passkeyService = _createPasskeyService();
    final availability =
        await passkeyService.getAvailabilityForServer(server.url);
    final isHttps = _isHttps(server.url);
    final passkeySupported = availability.isSupported &&
        passkeyService.hasRelyingPartyAssociation(server.url);
    final canRegisterPasskey =
        session.sessionActive && isHttps && passkeySupported;

    if (!session.sessionActive) {
      throw StateError('请先登录面板会话后再注册 Passkey');
    }
    if (!canRegisterPasskey) {
      if (!isHttps) {
        throw StateError('注册 Passkey 需要 HTTPS 面板连接');
      }
      final reason = (availability.reason ?? '').trim();
      throw StateError(
        reason.isNotEmpty ? reason : '当前设备或面板地址不支持原生 Passkey 注册',
      );
    }

    try {
      final begin = await session.client.beginPasskeyRegister(name);
      final challengeSessionId = begin.sessionId?.trim();
      final rawPublicKey = begin.publicKey;
      if (challengeSessionId == null ||
          challengeSessionId.isEmpty ||
          rawPublicKey is! Map) {
        throw const FormatException('面板未返回有效的 Passkey 注册挑战');
      }

      final normalizedPublicKey = PasskeyService.normalizeRegisterPublicKey(
        Map<String, dynamic>.from(rawPublicKey),
      );
      final Map<String, dynamic> credential;
      try {
        credential = await passkeyService.registerCredential(
          normalizedPublicKey,
        );
      } catch (error, stackTrace) {
        appLogger.wWithPackage(
          _logPackage,
          'Passkey 注册凭据创建失败',
          error: error,
          stackTrace: stackTrace,
        );
        throw PanelSessionException(
          passkeyService.toUserMessage(error),
          serverKey: 'ErrPasskeyRegister',
        );
      }

      await session.client.finishPasskeyRegister(
        sessionId: challengeSessionId,
        credential: credential,
      );
      final passkeyState = await _loadPasskeysSafely(session.client);
      _applyPasskeyLoadResult(session, passkeyState, preserveOnError: true);
    } on Object catch (error) {
      if (_isSessionAuthFailure(error)) {
        _clearAuthenticatedState(session);
      }
      rethrow;
    }

    return _buildState(
      server: server,
      session: session,
      passkeyService: passkeyService,
      availability: availability,
    );
  }

  static Future<Map<String, Object?>> _deleteNativePasskey(
    Map<String, Object?> args,
  ) async {
    final id = _optionalTrimmedString(args, 'id');
    if (id == null) {
      throw ArgumentError('缺少待删除的 Passkey 编号');
    }

    final server = await _requireCurrentServer();
    _requireSessionSupported(server);
    final session = await _ensureSession(server);
    if (!session.sessionActive) {
      throw StateError('请先登录面板会话后再删除 Passkey');
    }

    try {
      await session.client.deletePasskey(id);
      // 服务端删除已确认后立即移除本地缓存条目，防止后续列表刷新超时时残留已删除项。
      session.passkeys = session.passkeys
          .where((item) => item.id != id)
          .toList(growable: false);
      final passkeyState = await _loadPasskeysSafely(session.client);
      _applyPasskeyLoadResult(session, passkeyState, preserveOnError: true);
    } on Object catch (error) {
      if (_isSessionAuthFailure(error)) {
        _clearAuthenticatedState(session);
      }
      rethrow;
    }

    return _buildState(server: server, session: session);
  }

  static Future<Map<String, Object?>> _signOutNativePanelSession() async {
    final server = await _requireCurrentServer();
    final sessionSupported = _isOnePanel(server) && !kIsWeb;
    if (!sessionSupported) {
      clearServerSession(server.id);
      return _buildState(server: server, session: null);
    }

    final existing = _sessions[server.id];
    if (existing == null) {
      return _buildState(server: server, session: null);
    }
    if (existing.serverUrl != server.url ||
        existing.allowInsecureTls != server.allowInsecureTls) {
      clearServerSession(server.id);
      return _buildState(server: server, session: null);
    }

    var remoteRevoked = false;
    try {
      remoteRevoked = await existing.client.logout();
    } catch (error, stackTrace) {
      appLogger.wWithPackage(
        _logPackage,
        '面板会话注销请求失败，已清理本地会话状态',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _clearAuthenticatedState(existing);
    }

    if (!remoteRevoked) {
      appLogger.wWithPackage(
        _logPackage,
        '面板会话已在本地清理，但服务端注销未确认',
      );
      throw StateError('本地会话已退出，但服务端会话吊销失败，请检查网络连接');
    }

    return _buildState(server: server, session: existing);
  }

  static Future<ApiConfig> _requireCurrentServer() async {
    final loader = currentServerLoader;
    final server = loader != null
        ? await loader()
        : await ApiConfigManager.getCurrentConfig();
    if (server == null) {
      throw const NoServerConfiguredException();
    }
    return server;
  }

  static void _requireSessionSupported(ApiConfig server) {
    if (!_isOnePanel(server) || kIsWeb) {
      throw StateError('当前服务器或运行环境不支持面板会话登录');
    }
  }

  static Future<String?> _loadSecurityEntrance(
    ApiConfig server, {
    String? fallback,
  }) async {
    try {
      final loader = securityEntranceLoader;
      final raw = loader != null
          ? await loader(server)
          : (await SettingsService.forServer(server).getSystemSettings())
              ?.securityEntrance;
      final trimmed = raw?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } catch (error, stackTrace) {
      appLogger.wWithPackage(
        _logPackage,
        '读取面板安全入口失败，继续沿用已有会话配置',
        error: error,
        stackTrace: stackTrace,
      );
      return fallback;
    }
  }

  static Future<_ServerPasskeySession> _ensureSession(
    ApiConfig server, {
    String? loadedEntrance,
    bool hasLoadedEntrance = false,
    bool recreateClientIfEntranceChanged = false,
  }) async {
    var existing = _sessions[server.id];
    if (existing != null &&
        (existing.serverUrl != server.url ||
            existing.allowInsecureTls != server.allowInsecureTls)) {
      existing.client.close();
      _sessions.remove(server.id);
      existing = null;
    }

    if (existing == null) {
      final entrance = hasLoadedEntrance
          ? loadedEntrance
          : await _loadSecurityEntrance(server);
      final raced = _sessions[server.id];
      if (raced != null) {
        if (raced.serverUrl == server.url &&
            raced.allowInsecureTls == server.allowInsecureTls) {
          existing = raced;
        } else {
          raced.client.close();
          _sessions.remove(server.id);
        }
      }
      if (existing == null) {
        final client = _createSessionClient(server, entrance);
        final created = _ServerPasskeySession(
          serverId: server.id,
          serverUrl: server.url,
          allowInsecureTls: server.allowInsecureTls,
          client: client,
          clientEntrance: entrance,
          securityEntrance: entrance,
        );
        _sessions[server.id] = created;
        return created;
      }
    }

    if (hasLoadedEntrance) {
      existing.securityEntrance = loadedEntrance;
      // 仅在未登录且未处于 MFA 待验状态时重建客户端，避免破坏已建立或待验会话的内存 Cookie。
      if (recreateClientIfEntranceChanged &&
          !existing.sessionActive &&
          !existing.mfaRequired &&
          existing.clientEntrance != loadedEntrance) {
        existing.client.close();
        existing.client = _createSessionClient(server, loadedEntrance);
        existing.clientEntrance = loadedEntrance;
      }
    }
    return existing;
  }

  static PanelSessionClient _createSessionClient(
    ApiConfig server,
    String? entrance,
  ) {
    final factory = sessionClientFactory;
    if (factory != null) {
      return factory(server, entrance);
    }
    return PanelSessionClient(
      baseUrl: server.url,
      allowInsecureTls: server.allowInsecureTls,
      defaultEntrance: entrance,
      isBrowserRuntime: kIsWeb,
    );
  }

  static PasskeyService _createPasskeyService() {
    final factory = passkeyServiceFactory;
    if (factory != null) {
      return factory();
    }
    return PasskeyService();
  }

  static Future<void> _hydrateAuthenticatedSession(
    _ServerPasskeySession session,
  ) async {
    try {
      final user = await session.client.getCurrentUser();
      final passkeyState = await _loadPasskeysSafely(session.client);
      session.currentUser = user;
      _applyPasskeyLoadResult(session, passkeyState, preserveOnError: false);
      session.sessionActive = true;
      session.mfaRequired = false;
      session.mfaPendingSessionId = null;
      session.captcha = null;
    } catch (_) {
      _clearAuthenticatedState(session);
      try {
        await session.client.logout();
      } catch (logoutError, stackTrace) {
        appLogger.wWithPackage(
          _logPackage,
          '会话初始化失败后的清理注销未完成',
          error: logoutError,
          stackTrace: stackTrace,
        );
      }
      rethrow;
    }
  }

  static Future<
      ({
        List<PasskeyInfo>? items,
        bool supported,
        String error,
      })> _loadPasskeysSafely(
    PanelSessionClient client,
  ) async {
    try {
      final items = await client.listPasskeys();
      return (items: items, supported: true, error: '');
    } on PanelSessionException catch (error, stackTrace) {
      if (_isSessionAuthFailure(error)) rethrow;
      if (error.code == 404 || error.code == 405 || error.code == 501) {
        appLogger.dWithPackage(
          _logPackage,
          '当前面板版本未提供 Passkey 列表接口',
          error: error,
          stackTrace: stackTrace,
        );
        return (items: const <PasskeyInfo>[], supported: false, error: '');
      }
      appLogger.wWithPackage(
        _logPackage,
        '读取 Passkey 列表失败，保留当前已登录面板会话',
        error: error,
        stackTrace: stackTrace,
      );
      final message = error.message.trim();
      return (
        items: null,
        supported: true,
        error: message.isNotEmpty
            ? message
            : ErrorMessageUtils.userFacingMessage(error),
      );
    } on Object catch (error, stackTrace) {
      if (_isSessionAuthFailure(error)) rethrow;
      appLogger.wWithPackage(
        _logPackage,
        '读取 Passkey 列表失败，保留当前已登录面板会话',
        error: error,
        stackTrace: stackTrace,
      );
      return (
        items: null,
        supported: true,
        error: ErrorMessageUtils.userFacingMessage(error),
      );
    }
  }

  static void _applyPasskeyLoadResult(
    _ServerPasskeySession session,
    ({
      List<PasskeyInfo>? items,
      bool supported,
      String error,
    }) result, {
    required bool preserveOnError,
  }) {
    session.passkeysSupported = result.supported;
    session.passkeyLoadError = result.error;
    if (result.items != null) {
      session.passkeys = result.items!;
    } else if (!preserveOnError) {
      session.passkeys = const <PasskeyInfo>[];
    }
  }

  static Future<void> _refreshCaptchaBestEffort(
    _ServerPasskeySession session,
  ) async {
    try {
      final captcha = await session.client.fetchCaptcha();
      session.captcha = captcha;
      if (captcha != null) {
        session.needsCaptcha = true;
      }
    } catch (error, stackTrace) {
      appLogger.wWithPackage(
        _logPackage,
        '登录失败后刷新验证码失败',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  static void _clearAuthenticatedState(_ServerPasskeySession session) {
    session.sessionActive = false;
    session.mfaRequired = false;
    session.mfaPendingSessionId = null;
    session.currentUser = null;
    session.passkeys = const <PasskeyInfo>[];
    session.passkeysSupported = true;
    session.passkeyLoadError = '';
  }

  static bool _isSessionAuthFailure(Object error) {
    if (error is AuthException) return true;
    if (error is PanelSessionException) {
      return error.code == 401 ||
          error.serverKey == 'ErrAuth' ||
          error.serverKey == 'ErrUnAuthorized';
    }
    return false;
  }

  static Future<Map<String, Object?>> _buildState({
    required ApiConfig server,
    required _ServerPasskeySession? session,
    PasskeyService? passkeyService,
    PasskeyAvailabilityResult? availability,
    String? securityEntranceOverride,
  }) async {
    final effectiveService = passkeyService ?? _createPasskeyService();
    final effectiveAvailability = availability ??
        await effectiveService.getAvailabilityForServer(server.url);
    final isOnePanel = _isOnePanel(server);
    final isHttps = _isHttps(server.url);
    final isTrustedHttps = isHttps && !server.allowInsecureTls;
    final sessionSupported = isOnePanel && !kIsWeb;
    final passkeySetting = session?.passkeySetting ?? false;
    final passkeySupported = effectiveAvailability.isSupported &&
        effectiveService.hasRelyingPartyAssociation(server.url);
    final sessionActive = session?.sessionActive ?? false;
    final passkeyLoginAvailable = passkeySetting && passkeySupported;
    final canRegisterPasskey = sessionActive && isHttps && passkeySupported;
    final captcha = session?.captcha;
    final user = session?.currentUser;
    final interval = user?.mfaInterval;
    final securityEntrance =
        session?.securityEntrance ?? securityEntranceOverride ?? '';

    return <String, Object?>{
      'serverId': server.id,
      'serverName': server.name,
      'serverUrl': server.url,
      'securityEntrance': securityEntrance,
      'isOnePanel': isOnePanel,
      'isHttps': isHttps,
      'isTrustedHttps': isTrustedHttps,
      'sessionSupported': sessionSupported,
      'passkeySetting': passkeySetting,
      'passkeySupported': passkeySupported,
      'passkeyLoginAvailable': passkeyLoginAvailable,
      'canRegisterPasskey': canRegisterPasskey,
      'availabilityReason': effectiveAvailability.reason ?? '',
      'issueCode': effectiveAvailability.issueCode?.name ??
          (!effectiveAvailability.isSupported ? 'platformUnsupported' : ''),
      'needsCaptcha': session?.needsCaptcha ?? false,
      'captchaId': captcha?.captchaId ?? '',
      'captchaImage': _resolveCaptchaImage(captcha),
      'sessionActive': sessionActive,
      'mfaRequired': session?.mfaRequired ?? false,
      'mfaPendingSessionId': session?.mfaPendingSessionId ?? '',
      'userName': user?.name ?? '',
      'mfaEnabled': user?.mfaEnabled ?? false,
      'mfaInterval':
          (interval != null && interval > 0) ? interval : _defaultMfaInterval,
      'passkeysSupported': session?.passkeysSupported ?? true,
      'passkeyLoadError': session?.passkeyLoadError ?? '',
      'passkeys': session == null
          ? const <Map<String, Object?>>[]
          : session.passkeys
              .map(
                (PasskeyInfo item) => <String, Object?>{
                  'id': item.id ?? '',
                  'name': item.name ?? '',
                  'createdAt': item.createdAt ?? '',
                  'lastUsedAt': item.lastUsedAt ?? '',
                },
              )
              .toList(growable: false),
    };
  }

  static bool _isOnePanel(ApiConfig server) =>
      server.panelType == ApiConfig.onePanelType;

  static bool _isHttps(String url) =>
      Uri.tryParse(url)?.scheme.toLowerCase() == 'https';

  static bool _isTrustedHttps(ApiConfig server) =>
      _isHttps(server.url) && !server.allowInsecureTls;

  static String _resolveCaptchaImage(CaptchaData? captcha) {
    final imagePath = captcha?.imagePath;
    if (imagePath != null && imagePath.isNotEmpty) {
      return imagePath;
    }
    return captcha?.base64 ?? '';
  }

  static Map<String, Object?> _asArgsMap(dynamic arguments) {
    if (arguments is Map<String, Object?>) {
      return arguments;
    }
    if (arguments is Map) {
      return <String, Object?>{
        for (final entry in arguments.entries) '${entry.key}': entry.value,
      };
    }
    return const <String, Object?>{};
  }

  static String? _optionalTrimmedString(Map<String, Object?> args, String key) {
    final value = args[key];
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _ServerPasskeySession {
  _ServerPasskeySession({
    required this.serverId,
    required this.serverUrl,
    required this.allowInsecureTls,
    required this.client,
    this.clientEntrance,
    this.securityEntrance,
  });

  final String serverId;
  final String serverUrl;
  final bool allowInsecureTls;
  PanelSessionClient client;
  String? clientEntrance;
  String? securityEntrance;

  bool passkeySetting = false;
  bool needsCaptcha = false;
  String? panelLanguage;
  CaptchaData? captcha;

  bool sessionActive = false;
  bool mfaRequired = false;
  String? mfaPendingSessionId;
  PanelCurrentUserInfo? currentUser;
  List<PasskeyInfo> passkeys = const <PasskeyInfo>[];
  bool passkeysSupported = true;
  String passkeyLoadError = '';
}
