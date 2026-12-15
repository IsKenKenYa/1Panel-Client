import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/network/api_timeout_policy.dart';
import 'package:onepanel_client/core/network/panel_http_client.dart';
import 'package:onepanel_client/core/platform/services/platform_update_installer.dart';
import 'package:onepanel_client/core/services/app_update/app_update_cache_service.dart';
import 'package:onepanel_client/core/utils/semantic_version.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';
import 'package:onepanel_client/data/repositories/app_update_repository.dart';

class AppUpdateService {
  AppUpdateService({
    AppUpdateRepository? repository,
    AppUpdateCacheService? cache,
    PlatformUpdateInstaller? installer,
    Dio? dio,
    Future<List<String>> Function()? abiLoader,
  })  : _repository = repository ?? AppUpdateRepository(),
        _cache = cache ?? AppUpdateCacheService(),
        _installer = installer ?? PlatformUpdateInstaller(),
        _dio = dio ??
            PanelHttpClient.create(
              baseUrl: 'https://github.com',
              allowInsecureTls: false,
              logPackage: 'core.services.app_update',
              connectTimeout: ApiTimeoutPolicy.downloadConnect,
              receiveTimeout: ApiTimeoutPolicy.downloadReceive,
              headers: const <String, dynamic>{
                'Accept': 'application/octet-stream',
              },
            ),
        _abiLoader = abiLoader ?? _loadAndroidAbis;

  static const Set<String> _knownAbis = <String>{
    'arm64-v8a',
    'armeabi-v7a',
    'x86_64',
    'x86',
  };

  static const Set<String> _allowedDownloadHosts = <String>{
    'github.com',
    'objects.githubusercontent.com',
  };

  final AppUpdateRepository _repository;
  final AppUpdateCacheService _cache;
  final PlatformUpdateInstaller _installer;
  final Dio _dio;
  final Future<List<String>> Function() _abiLoader;

  bool get supportsInAppInstall => _installer.isSupported;

  Future<AppUpdateCheckResult> checkForUpdate({
    required AppReleaseChannel channel,
    required String currentVersion,
  }) async {
    final current = SemanticVersion.tryParse(currentVersion);
    if (current == null) {
      throw const AppUpdateException(
        AppUpdateErrorKind.malformedResponse,
        message: '本机版本号无法解析',
      );
    }

    final releases = await _repository.fetchReleases();
    final selection = selectRelease(releases, channel);
    final latest = selection.release;
    if (latest == null) {
      return AppUpdateCheckResult(
        currentVersion: current,
        release: null,
        asset: null,
        updateAvailable: false,
        usedStableFallback: selection.usedStableFallback,
      );
    }

    final abis = await _abiLoader();
    final asset = selectAsset(latest, abis);
    return AppUpdateCheckResult(
      currentVersion: current,
      release: latest,
      asset: asset,
      updateAvailable: latest.version!.isNewerThan(current),
      usedStableFallback: selection.usedStableFallback,
    );
  }

  ({AppRelease? release, bool usedStableFallback}) selectRelease(
    List<AppRelease> releases,
    AppReleaseChannel channel,
  ) {
    final channelCandidates = releases
        .where((release) => !release.draft)
        .where((release) => release.version != null)
        .where((release) => _matchesChannel(release, channel))
        .toList(growable: false);
    final stableCandidates = releases
        .where((release) => !release.draft)
        .where((release) => release.version != null)
        .where((release) => release.isStableTag && !release.prerelease)
        .toList(growable: false);
    final usedStableFallback = channelCandidates.isEmpty &&
        channel != AppReleaseChannel.release &&
        stableCandidates.isNotEmpty;
    final pool = channelCandidates.isNotEmpty
        ? channelCandidates
        : (usedStableFallback ? stableCandidates : const <AppRelease>[]);
    if (pool.isEmpty) {
      return (release: null, usedStableFallback: usedStableFallback);
    }
    pool.sort(_compareReleases);
    return (release: pool.first, usedStableFallback: usedStableFallback);
  }

  int _compareReleases(AppRelease left, AppRelease right) {
    final byVersion = right.version!.compareTo(left.version!);
    if (byVersion != 0) {
      return byVersion;
    }
    final leftDate = left.publishedAt;
    final rightDate = right.publishedAt;
    if (leftDate == null || rightDate == null) {
      return 0;
    }
    return rightDate.compareTo(leftDate);
  }

  AppReleaseAsset? selectAsset(AppRelease release, List<String> supportedAbis) {
    final assets = release.apkAssets.where(_isAllowedAsset).toList();
    if (assets.isEmpty) {
      return null;
    }
    for (final abi in supportedAbis) {
      final normalized = abi.toLowerCase();
      for (final asset in assets) {
        if (asset.name.toLowerCase().endsWith('-$normalized.apk')) {
          return asset;
        }
      }
    }
    final universal = assets
        .where((asset) => !_hasKnownAbiSuffix(asset.name))
        .toList(growable: false);
    return universal.length == 1 ? universal.single : null;
  }

  Future<String> downloadRelease({
    required AppRelease release,
    required AppReleaseAsset asset,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final digest = asset.sha256;
    if (digest == null) {
      throw const AppUpdateException(
        AppUpdateErrorKind.missingDigest,
        message: '发布资产缺少 SHA-256 摘要',
      );
    }
    final targetPath = await _cache.downloadPath(
      tag: release.tagName,
      assetName: asset.name,
    );
    if (targetPath == null) {
      throw const AppUpdateException(
        AppUpdateErrorKind.unsupportedPlatform,
        message: '当前平台不支持文件下载',
      );
    }

    final partFile = File('$targetPath.part');
    final targetFile = File(targetPath);
    var existing = partFile.existsSync() ? partFile.lengthSync() : 0;
    if (existing > asset.size) {
      await partFile.delete();
      existing = 0;
    }

    if (existing == asset.size && existing > 0) {
      onProgress?.call(existing, asset.size);
    } else {
      await _downloadToPart(
        asset: asset,
        partFile: partFile,
        existing: existing,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
    }

    final actualDigest = await _sha256Of(partFile);
    if (actualDigest != digest) {
      await partFile.delete();
      throw const AppUpdateException(
        AppUpdateErrorKind.digestMismatch,
        message: '安装包 SHA-256 校验失败',
      );
    }
    if (targetFile.existsSync()) {
      await targetFile.delete();
    }
    await partFile.rename(targetPath);
    return targetPath;
  }

  Future<UpdateInstallResult> installApk(String path) =>
      _installer.installApk(path);

  Future<void> _downloadToPart({
    required AppReleaseAsset asset,
    required File partFile,
    required int existing,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final resume = existing > 0 && existing < asset.size;
    Response<ResponseBody> response;
    try {
      response = await _dio.get<ResponseBody>(
        asset.downloadUrl.toString(),
        options: Options(
          responseType: ResponseType.stream,
          headers: resume
              ? <String, dynamic>{'Range': 'bytes=$existing-'}
              : null,
        ),
        cancelToken: cancelToken,
      );
    } on DioException catch (error) {
      throw AppUpdateException(
        AppUpdateErrorKind.downloadFailed,
        statusCode: error.response?.statusCode,
        message: error.message,
      );
    }

    final body = response.data;
    if (body == null) {
      throw const AppUpdateException(
        AppUpdateErrorKind.downloadFailed,
        message: '下载响应为空',
      );
    }
    final append = resume && response.statusCode == 206;
    if (!append && partFile.existsSync()) {
      await partFile.delete();
    }
    final raf = partFile.openSync(
      mode: append ? FileMode.append : FileMode.write,
    );
    var received = append ? existing : 0;
    try {
      await for (final chunk in body.stream) {
        raf.writeFromSync(chunk);
        received += chunk.length;
        onProgress?.call(received, asset.size);
      }
    } on DioException catch (error) {
      throw AppUpdateException(
        AppUpdateErrorKind.downloadFailed,
        message: error.message,
      );
    } finally {
      await raf.close();
    }
    if (received != asset.size) {
      throw AppUpdateException(
        AppUpdateErrorKind.downloadFailed,
        message: '下载大小不匹配：$received / ${asset.size}',
      );
    }
  }

  Future<String> _sha256Of(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  bool _isAllowedAsset(AppReleaseAsset asset) =>
      _allowedDownloadHosts.contains(asset.downloadUrl.scheme == 'https'
          ? asset.downloadUrl.host
          : '') &&
      asset.downloadUrl.scheme == 'https';

  bool _hasKnownAbiSuffix(String name) {
    final lower = name.toLowerCase();
    return _knownAbis.any((abi) => lower.endsWith('-$abi.apk'));
  }

  bool _matchesChannel(AppRelease release, AppReleaseChannel channel) {
    switch (channel) {
      case AppReleaseChannel.release:
        return release.isStableTag && !release.prerelease;
      case AppReleaseChannel.preRelease:
        return release.isPreReleaseTag;
      case AppReleaseChannel.beta:
        return release.isBetaTag;
      case AppReleaseChannel.alpha:
        return release.isDebugTag;
      case AppReleaseChannel.preview:
        return release.isDebugTag;
    }
  }

  static Future<List<String>> _loadAndroidAbis() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const <String>[];
    }
    final info = await DeviceInfoPlugin().androidInfo;
    return info.supportedAbis;
  }
}
