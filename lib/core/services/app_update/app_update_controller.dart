import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/platform/services/platform_update_installer.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/app_preferences_service.dart';
import 'package:onepanel_client/core/services/app_update/app_update_service.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppUpdateController extends ChangeNotifier with SafeChangeNotifier {
  AppUpdateController({
    AppUpdateService? service,
    AppPreferencesService? preferencesService,
    Connectivity? connectivity,
    AppReleaseChannel Function()? channelProvider,
  })  : _service = service ?? AppUpdateService(),
        _preferencesService = preferencesService ?? AppPreferencesService(),
        _connectivity = connectivity ?? Connectivity(),
        _channelProvider = channelProvider ??
            (() => AppReleaseChannelConfig.current);

  final AppUpdateService _service;
 final AppPreferencesService _preferencesService;
  final Connectivity _connectivity;
  final AppReleaseChannel Function() _channelProvider;

  AppUpdateStatus _status = AppUpdateStatus.idle;
  AppRelease? _release;
  AppReleaseAsset? _asset;
  String _currentVersion = '';
  String _currentBuildNumber = '';
  String? _deviceAbi;
  bool _loaded = false;
  bool _autoCheckEnabled = true;
  bool _wifiOnly = false;
  DateTime? _lastCheckAt;
  double? _downloadProgress;
  String? _downloadPath;
  AppUpdateErrorKind? _errorKind;
  String? _errorMessage;
  bool _checking = false;
  CancelToken? _cancelToken;

  AppUpdateStatus get status => _status;
  AppRelease? get release => _release;
  AppReleaseAsset? get asset => _asset;
  String get currentVersion => _currentVersion;
  String get currentBuildNumber => _currentBuildNumber;
  String? get deviceAbi => _deviceAbi;
  bool get loaded => _loaded;
  bool get autoCheckEnabled => _autoCheckEnabled;
  bool get wifiOnly => _wifiOnly;
  DateTime? get lastCheckAt => _lastCheckAt;
  double? get downloadProgress => _downloadProgress;
  String? get downloadPath => _downloadPath;
  AppUpdateErrorKind? get errorKind => _errorKind;
  String? get errorMessage => _errorMessage;
  bool get supportsInAppInstall => _service.supportsInAppInstall;
  bool get hasUpdate => _status == AppUpdateStatus.updateAvailable ||
      _status == AppUpdateStatus.downloading ||
      _status == AppUpdateStatus.ready ||
      _status == AppUpdateStatus.installerHandoff;

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    final [autoCheck, wifiOnly] = await Future.wait(<Future<bool>>[
      _preferencesService.loadUpdateAutoCheck(),
      _preferencesService.loadUpdateWifiOnly(),
    ]);
    _autoCheckEnabled = autoCheck;
    _wifiOnly = wifiOnly;
    _lastCheckAt = await _preferencesService.loadUpdateLastCheckAt();
    final packageInfo = await PackageInfo.fromPlatform();
    _currentVersion = packageInfo.version;
    _currentBuildNumber = packageInfo.buildNumber;
    _deviceAbi = await _loadDeviceAbi();
    _loaded = true;
    notifyListeners();
  }

  Future<void> maybeAutoCheck() async {
    if (_status == AppUpdateStatus.downloading ||
        _status == AppUpdateStatus.checking) {
      return;
    }
    await load();
    if (!_autoCheckEnabled) {
      return;
    }
    final lastCheck = _lastCheckAt;
    if (lastCheck != null &&
        DateTime.now().difference(lastCheck) < const Duration(hours: 24)) {
      return;
    }
    await check(silent: true);
  }

  Future<void> check({bool silent = false}) async {
    if (_checking) {
      return;
    }
    await load();
    _checking = true;
    _errorKind = null;
    _errorMessage = null;
    _status = AppUpdateStatus.checking;
    _downloadProgress = null;
    _downloadPath = null;
    notifyListeners();
    try {
      final result = await _service.checkForUpdate(
        channel: _channelProvider(),
        currentVersion: _currentVersion,
      );
      _lastCheckAt = DateTime.now();
      await _preferencesService.saveUpdateLastCheckAt(_lastCheckAt!);
      if (result.release == null) {
        _status = AppUpdateStatus.error;
        _errorKind = AppUpdateErrorKind.noCompatibleRelease;
      } else if (!result.updateAvailable) {
        _status = AppUpdateStatus.upToDate;
        _release = result.release;
        _asset = result.asset;
      } else {
        _status = AppUpdateStatus.updateAvailable;
        _release = result.release;
        _asset = result.asset;
      }
    } on AppUpdateException catch (error, stackTrace) {
      _status = silent ? AppUpdateStatus.idle : AppUpdateStatus.error;
      _errorKind = error.kind;
      _errorMessage = error.message;
      appLogger.wWithPackage(
        'core.services.app_update.controller',
        '检查更新失败',
        error: error,
        stackTrace: stackTrace,
      );
    } catch (error, stackTrace) {
      _status = silent ? AppUpdateStatus.idle : AppUpdateStatus.error;
      _errorKind = AppUpdateErrorKind.network;
      _errorMessage = error.toString();
      appLogger.wWithPackage(
        'core.services.app_update.controller',
        '检查更新失败',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _checking = false;
      notifyListeners();
    }
  }

  Future<void> download() async {
    final release = _release;
    final asset = _asset;
    if (release == null || asset == null) {
      return;
    }
    if (!supportsInAppInstall) {
      _status = AppUpdateStatus.error;
      _errorKind = AppUpdateErrorKind.unsupportedPlatform;
      notifyListeners();
      return;
    }
    if (_wifiOnly && !await _isWifiConnected()) {
      _status = AppUpdateStatus.error;
      _errorKind = AppUpdateErrorKind.wifiRequired;
      notifyListeners();
      return;
    }
    _errorKind = null;
    _errorMessage = null;
    _downloadProgress = 0;
    _status = AppUpdateStatus.downloading;
    _cancelToken = CancelToken();
    notifyListeners();
    try {
      final path = await _service.downloadRelease(
        release: release,
        asset: asset,
        cancelToken: _cancelToken,
        onProgress: (received, total) {
          if (total <= 0) {
            return;
          }
          final progress = (received / total).clamp(0.0, 1.0);
          if (_downloadProgress == null ||
              (progress - _downloadProgress!).abs() >= 0.01 ||
              progress >= 1.0) {
            _downloadProgress = progress;
            notifyListeners();
          }
        },
      );
      _downloadPath = path;
      _downloadProgress = 1.0;
      _status = AppUpdateStatus.ready;
    } on AppUpdateException catch (error, stackTrace) {
      if (error.kind == AppUpdateErrorKind.downloadFailed &&
          _cancelToken?.isCancelled == true) {
        _status = AppUpdateStatus.updateAvailable;
        _downloadProgress = null;
        return;
      }
      _status = AppUpdateStatus.error;
      _errorKind = error.kind;
      _errorMessage = error.message;
      appLogger.wWithPackage(
        'core.services.app_update.controller',
        '下载更新失败',
        error: error,
        stackTrace: stackTrace,
      );
    } catch (error, stackTrace) {
      _status = AppUpdateStatus.error;
      _errorKind = AppUpdateErrorKind.downloadFailed;
      _errorMessage = error.toString();
      appLogger.wWithPackage(
        'core.services.app_update.controller',
        '下载更新失败',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _cancelToken = null;
      notifyListeners();
    }
  }

  Future<void> install() async {
    final path = _downloadPath;
    if (path == null) {
      return;
    }
    final result = await _service.installApk(path);
    switch (result.status) {
      case UpdateInstallStatus.launched:
        _status = AppUpdateStatus.installerHandoff;
        _errorKind = null;
        _errorMessage = null;
      case UpdateInstallStatus.permissionDenied:
        _status = AppUpdateStatus.error;
        _errorKind = AppUpdateErrorKind.installPermissionDenied;
        _errorMessage = result.message;
      case UpdateInstallStatus.unsupported:
        _status = AppUpdateStatus.error;
        _errorKind = AppUpdateErrorKind.unsupportedPlatform;
        _errorMessage = result.message;
      case UpdateInstallStatus.failed:
        _status = AppUpdateStatus.error;
        _errorKind = AppUpdateErrorKind.installFailed;
        _errorMessage = result.message;
    }
    notifyListeners();
  }

  void cancelDownload() {
    final token = _cancelToken;
    if (token != null && !token.isCancelled) {
      token.cancel('用户取消下载');
    }
    _status = AppUpdateStatus.updateAvailable;
    _downloadProgress = null;
    notifyListeners();
  }

  Future<void> setAutoCheckEnabled(bool value) async {
    _autoCheckEnabled = value;
    await _preferencesService.saveUpdateAutoCheck(value);
    notifyListeners();
  }

  Future<void> setWifiOnly(bool value) async {
    _wifiOnly = value;
    await _preferencesService.saveUpdateWifiOnly(value);
    notifyListeners();
  }

  Future<bool> _isWifiConnected() async {
    final results = await _connectivity.checkConnectivity();
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  }

  Future<String?> _loadDeviceAbi() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      return info.supportedAbis.isEmpty ? null : info.supportedAbis.first;
    } catch (error, stackTrace) {
      appLogger.wWithPackage(
        'core.services.app_update.controller',
        '读取设备 ABI 失败',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}
