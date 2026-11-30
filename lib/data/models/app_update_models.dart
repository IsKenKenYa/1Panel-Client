import 'package:onepanel_client/core/utils/semantic_version.dart';

enum AppUpdateStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  downloading,
  ready,
  installerHandoff,
  error,
}

enum AppUpdateErrorKind {
  network,
  rateLimited,
  notFound,
  malformedResponse,
  unsupportedPlatform,
  noCompatibleRelease,
  missingDigest,
  downloadFailed,
  digestMismatch,
  installPermissionDenied,
  installFailed,
  wifiRequired,
}

class AppUpdateException implements Exception {
  const AppUpdateException(this.kind, {this.message, this.statusCode});

  final AppUpdateErrorKind kind;
  final String? message;
  final int? statusCode;

  @override
  String toString() =>
      'AppUpdateException(${kind.name}'
      '${statusCode == null ? '' : ', status=$statusCode'}'
      '${message == null ? '' : ', $message'})';
}

class AppReleaseAsset {
  const AppReleaseAsset({
    required this.name,
    required this.size,
    required this.downloadUrl,
    required this.contentType,
    this.digest,
  });

  final String name;
  final int size;
  final Uri downloadUrl;
  final String contentType;
  final String? digest;

  bool get isApk => name.toLowerCase().endsWith('.apk');

  String? get sha256 {
    final value = digest?.trim().toLowerCase();
    if (value == null || !value.startsWith('sha256:')) {
      return null;
    }
    final hex = value.substring('sha256:'.length);
    return RegExp(r'^[0-9a-f]{64}$').hasMatch(hex) ? hex : null;
  }

  factory AppReleaseAsset.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String? ?? '';
    final size = (json['size'] as num?)?.toInt() ?? 0;
    final contentType = json['content_type'] as String? ?? '';
    final rawUrl = json['browser_download_url'] as String? ?? '';
    final url = Uri.tryParse(rawUrl);
    if (url == null) {
      throw const FormatException('发布资产缺少下载地址');
    }
    return AppReleaseAsset(
      name: name,
      size: size,
      downloadUrl: url,
      contentType: contentType,
      digest: json['digest'] as String?,
    );
  }
}

class AppRelease {
  const AppRelease({
    required this.tagName,
    required this.name,
    required this.body,
    required this.prerelease,
    required this.draft,
    required this.publishedAt,
    required this.assets,
  });

  final String tagName;
  final String name;
  final String body;
  final bool prerelease;
  final bool draft;
  final DateTime? publishedAt;
  final List<AppReleaseAsset> assets;

  SemanticVersion? get version => SemanticVersion.tryParse(tagName);

  bool get isStableTag => !prerelease && tagName.startsWith('v');

  bool get isPreReleaseTag => tagName.startsWith('pre-release-');

  bool get isBetaTag => tagName.startsWith('beta-');

  bool get isDebugTag => tagName.startsWith('debug-');

  List<AppReleaseAsset> get apkAssets =>
      assets.where((asset) => asset.isApk).toList(growable: false);

  factory AppRelease.fromJson(Map<String, dynamic> json) {
    final rawAssets = json['assets'];
    final assets = rawAssets is List
        ? rawAssets
            .whereType<Map<String, dynamic>>()
            .map(AppReleaseAsset.fromJson)
            .toList(growable: false)
        : const <AppReleaseAsset>[];
    final publishedAtRaw = json['published_at'] as String?;
    return AppRelease(
      tagName: json['tag_name'] as String? ?? '',
      name: json['name'] as String? ?? '',
      body: json['body'] as String? ?? '',
      prerelease: json['prerelease'] as bool? ?? false,
      draft: json['draft'] as bool? ?? false,
      publishedAt: publishedAtRaw == null
          ? null
          : DateTime.tryParse(publishedAtRaw)?.toLocal(),
      assets: assets,
    );
  }
}

class AppUpdateCheckResult {
  const AppUpdateCheckResult({
    required this.currentVersion,
    required this.release,
    required this.asset,
    required this.updateAvailable,
    required this.usedStableFallback,
  });

  final SemanticVersion? currentVersion;
  final AppRelease? release;
  final AppReleaseAsset? asset;
  final bool updateAvailable;
  final bool usedStableFallback;
}
