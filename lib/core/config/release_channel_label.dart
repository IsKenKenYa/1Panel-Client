import '../../l10n/generated/app_localizations.dart';
import 'release_channel_config.dart';

/// 发布通道的本地化名称。
///
/// 冷启动提示、设置页反馈中心与关于页都要显示当前通道名称，映射放在这里，
/// 各处只负责传入 `AppLocalizations`。
String releaseChannelLabel(AppLocalizations l10n) {
  switch (AppReleaseChannelConfig.current) {
    case AppReleaseChannel.preview:
      return l10n.releaseChannelPreview;
    case AppReleaseChannel.alpha:
      return l10n.releaseChannelAlpha;
    case AppReleaseChannel.beta:
      return l10n.releaseChannelBeta;
    case AppReleaseChannel.preRelease:
      return l10n.releaseChannelPreRelease;
    case AppReleaseChannel.release:
      return l10n.releaseChannelRelease;
  }
}
