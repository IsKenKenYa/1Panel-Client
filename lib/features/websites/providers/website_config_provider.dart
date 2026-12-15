import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';

import '../../../data/models/file/file_info.dart';
import '../../../data/models/openresty_models.dart';
import '../../../data/models/runtime_models.dart';
import '../../../data/models/website_models.dart';
import '../../../data/repositories/website_repository.dart';
import 'website_detail_store.dart';
import 'package:onepanel_client/core/services/websites/website_config_service.dart';

class WebsiteConfigProvider extends ChangeNotifier with SafeChangeNotifier {
  final int websiteId;
  final WebsiteConfigService _service;
  final WebsiteRepository _websiteRepository;
  final WebsiteDetailStore? _store;

  WebsiteConfigProvider({
    required this.websiteId,
    WebsiteConfigService? service,
    WebsiteRepository? websiteRepository,
    WebsiteDetailStore? store,
  })  : _service = service ?? WebsiteConfigService(),
        _websiteRepository = websiteRepository ?? WebsiteRepository(),
        _store = store;

  bool isLoading = false;
  bool isUpdatingPhpVersion = false;
  String? error;
  FileInfo? nginxConfigFile;
  WebsiteNginxScopeResponse? scopeResponse;
  WebsiteInfo? website;
  List<RuntimeInfo> phpRuntimes = const [];
  int? selectedRuntimeId;
  NginxKey scope = NginxKey.indexKey;

  Future<void> loadAll() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      await Future.wait([
        loadConfigFile(),
        loadScope(scope),
        loadPhpVersionContext(),
      ]);
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadConfigFile() async {
    nginxConfigFile = await _service.fetchNginxConfigFile(websiteId);
    notifyListeners();
  }

  Future<void> saveConfigFile(String content) async {
    await _service.saveNginxConfigFile(websiteId: websiteId, content: content);
    await loadConfigFile();
  }

  Future<void> loadScope(NginxKey key) async {
    scope = key;
    scopeResponse = await _service.loadScope(websiteId: websiteId, scope: key);
    notifyListeners();
  }

  Future<void> updateScope(List<WebsiteNginxParam> params) async {
    await _service.updateScope(
      websiteId: websiteId,
      scope: scope,
      params: params,
    );
    await loadScope(scope);
  }

  Future<void> loadPhpVersionContext() async {
    final detailFuture = _store != null
        ? _store.load()
        : _websiteRepository.getWebsiteDetail(websiteId);
    final result = await Future.wait<dynamic>([
      detailFuture,
      _websiteRepository.listPhpRuntimes(),
    ]);
    website = result[0] as WebsiteInfo;
    phpRuntimes = result[1] as List<RuntimeInfo>;
    selectedRuntimeId = website?.runtimeId;
    notifyListeners();
  }

  void setSelectedRuntimeId(int? runtimeId) {
    selectedRuntimeId = runtimeId;
    notifyListeners();
  }

  Future<bool> updatePhpVersion() async {
    isUpdatingPhpVersion = true;
    error = null;
    notifyListeners();
    try {
      await _service.updatePhpVersion(
        websiteId: websiteId,
        runtimeId: selectedRuntimeId,
      );
      await loadPhpVersionContext();
      return true;
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
      notifyListeners();
      return false;
    } finally {
      isUpdatingPhpVersion = false;
      notifyListeners();
    }
  }

  bool isUpdatingCrossSite = false;

  /// 开关防跨站攻击后刷新站点详情。
  Future<bool> toggleCrossSite(bool enabled) async {
    isUpdatingCrossSite = true;
    error = null;
    notifyListeners();
    try {
      await _service.changeCrossSiteAccess(
        websiteId: websiteId,
        enabled: enabled,
      );
      await loadPhpVersionContext();
      return true;
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
      notifyListeners();
      return false;
    } finally {
      isUpdatingCrossSite = false;
      notifyListeners();
    }
  }

  bool isExecutingComposer = false;

  /// 执行 Composer 命令。
  Future<bool> executeComposer({
    required String command,
    required String dir,
    required String user,
    String? extCommand,
  }) async {
    isExecutingComposer = true;
    error = null;
    notifyListeners();
    try {
      await _service.executeComposer(
        websiteId: websiteId,
        command: command,
        dir: dir,
        user: user,
        extCommand: extCommand,
      );
      return true;
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
      return false;
    } finally {
      isExecutingComposer = false;
      notifyListeners();
    }
  }
}
