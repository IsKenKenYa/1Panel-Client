import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/utils/semantic_version.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';
import 'package:onepanel_client/features/app_update/services/app_update_service.dart';

void main() {
  group('SemanticVersion', () {
    test('解析常见发布 tag', () {
      expect(SemanticVersion.tryParse('v0.6.2').toString(), '0.6.2');
      expect(SemanticVersion.tryParse('beta-0.6.3')!.major, 0);
      expect(
        SemanticVersion.tryParse('debug-v0.5.0-alpha.2-20260402-r1')!
            .preRelease,
        ['alpha', '2-20260402-r1'],
      );
      expect(SemanticVersion.tryParse('invalid'), isNull);
    });

    test('按语义化版本比较，稳定版高于预发布版', () {
      const stable = SemanticVersion(major: 1, minor: 0, patch: 0);
      const beta = SemanticVersion(
        major: 1,
        minor: 0,
        patch: 0,
        preRelease: ['beta', '2'],
      );
      const beta1 = SemanticVersion(
        major: 1,
        minor: 0,
        patch: 0,
        preRelease: ['beta', '1'],
      );
      expect(stable.isNewerThan(beta), isTrue);
      expect(beta.isNewerThan(beta1), isTrue);
      expect(
        SemanticVersion.tryParse('1.0.0+20260101')!
            .compareTo(const SemanticVersion(major: 1, minor: 0, patch: 0)),
        0,
      );
    });
  });

  group('发布选择', () {
    final service = AppUpdateService();

    test('稳定渠道只接受稳定 tag', () {
      final selection = service.selectRelease(
        [
          _release('v0.6.2'),
          _release('v0.7.0'),
          _release('beta-0.8.0', prerelease: true),
          _release('pre-release-0.7.1', prerelease: true),
        ],
        AppReleaseChannel.release,
      );
      expect(selection.release!.tagName, 'v0.7.0');
      expect(selection.usedStableFallback, isFalse);
    });

    test('测试渠道没有对应版本时回到最新稳定版', () {
      final selection = service.selectRelease(
        [_release('v0.6.2'), _release('v0.6.1')],
        AppReleaseChannel.beta,
      );
      expect(selection.release!.tagName, 'v0.6.2');
      expect(selection.usedStableFallback, isTrue);
    });

    test('测试渠道优先使用本渠道版本', () {
      final selection = service.selectRelease(
        [
          _release('v0.6.2'),
          _release('beta-0.6.3', prerelease: true),
          _release('beta-0.6.1', prerelease: true),
        ],
        AppReleaseChannel.beta,
      );
      expect(selection.release!.tagName, 'beta-0.6.3');
      expect(selection.usedStableFallback, isFalse);
    });

    test('草稿与没有版本号的条目被跳过', () {
      final selection = service.selectRelease(
        [
          _release('v0.9.0', draft: true),
          _release('no-version'),
          _release('v0.6.2'),
        ],
        AppReleaseChannel.release,
      );
      expect(selection.release!.tagName, 'v0.6.2');
    });
  });

  group('资产选择', () {
    final service = AppUpdateService();

    test('按设备 ABI 选择安装包', () {
      final release = _release(
        'beta-0.6.3',
        prerelease: true,
        assets: [
          _asset('kenpanel-beta-0.6.3-arm64-v8a.apk', abi: 'arm64-v8a'),
          _asset('kenpanel-beta-0.6.3-armeabi-v7a.apk', abi: 'armeabi-v7a'),
          _asset('kenpanel-beta-0.6.3-x86_64.apk', abi: 'x86_64'),
        ],
      );
      final asset = service.selectAsset(release, ['armeabi-v7a', 'arm64-v8a']);
      expect(asset!.name, 'kenpanel-beta-0.6.3-armeabi-v7a.apk');
    });

    test('没有 ABI 包时使用唯一通用包', () {
      final release = _release(
        'v0.6.2',
        assets: [_asset('1panel-client-release-0.6.2.apk')],
      );
      expect(service.selectAsset(release, ['arm64-v8a'])!.name,
          '1panel-client-release-0.6.2.apk');
    });

    test('多个通用包无法判定时返回空', () {
      final release = _release(
        'v0.6.2',
        assets: [
          _asset('1panel-client-release-0.6.2.apk'),
          _asset('1panel-client-beta-0.6.2.apk'),
        ],
      );
      expect(service.selectAsset(release, const []), isNull);
    });

    test('拒绝非 GitHub 下载地址', () {
      final release = _release(
        'v0.6.2',
        assets: [
          _asset(
            'kenpanel-release-0.6.2-arm64-v8a.apk',
            abi: 'arm64-v8a',
            host: 'example.com',
          ),
          _asset('1panel-client-release-0.6.2.apk'),
        ],
      );
      final asset = service.selectAsset(release, ['arm64-v8a']);
      expect(asset!.name, '1panel-client-release-0.6.2.apk');
    });
  });

  test('发布 JSON 解析 digest、资产与时间', () {
    final release = AppRelease.fromJson({
      'tag_name': 'v0.6.2',
      'name': 'KenPanel 0.6.2',
      'body': 'notes',
      'prerelease': false,
      'draft': false,
      'published_at': '2026-11-20T10:00:00Z',
      'assets': [
        {
          'name': 'kenpanel-release-0.6.2-arm64-v8a.apk',
          'size': 12345,
          'content_type': 'application/vnd.android.package-archive',
          'browser_download_url':
              'https://github.com/IsKenKenYa/1Panel-Client/releases/download/v0.6.2/kenpanel-release-0.6.2-arm64-v8a.apk',
          'digest': 'sha256:${'a' * 64}',
        },
      ],
    });
    expect(release.version.toString(), '0.6.2');
    expect(release.apkAssets.single.size, 12345);
    expect(release.apkAssets.single.sha256, 'a' * 64);
    expect(release.publishedAt, isNotNull);
  });
}

AppRelease _release(
  String tag, {
  bool prerelease = false,
  bool draft = false,
  List<AppReleaseAsset>? assets,
}) {
  return AppRelease(
    tagName: tag,
    name: tag,
    body: '',
    prerelease: prerelease,
    draft: draft,
    publishedAt: DateTime(2026, 11, 20),
    assets: assets ??
        [
          _asset(
            'kenpanel-release-${SemanticVersion.tryParse(tag)}-arm64-v8a.apk',
            abi: 'arm64-v8a',
          ),
        ],
  );
}

AppReleaseAsset _asset(
  String name, {
  String? abi,
  String host = 'github.com',
}) {
  return AppReleaseAsset(
    name: name,
    size: 1024,
    downloadUrl: Uri.parse(
      'https://$host/IsKenKenYa/1Panel-Client/releases/download/$name',
    ),
    contentType: 'application/vnd.android.package-archive',
    digest: 'sha256:${'b' * 64}',
  );
}
