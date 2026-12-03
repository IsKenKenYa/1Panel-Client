import 'package:flutter/widgets.dart';

import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/shared/security_gateway/models/security_gateway_models.dart';

/// 证书健康度的中文与英文文案。
///
/// 网站模块的证书列表页与站点 SSL 页共用这一份映射，界面只负责传入状态。
String certificateHealthLabel(
  BuildContext context,
  CertificateHealthStatus status,
) {
  final l10n = context.l10n;
  switch (status) {
    case CertificateHealthStatus.healthy:
      return l10n.websitesSslHealthHealthy;
    case CertificateHealthStatus.expiringSoon:
      return l10n.websitesSslHealthExpiringSoon;
    case CertificateHealthStatus.expired:
      return l10n.websitesSslHealthExpired;
    case CertificateHealthStatus.unknown:
      return l10n.websitesSslHealthUnknown;
  }
}
