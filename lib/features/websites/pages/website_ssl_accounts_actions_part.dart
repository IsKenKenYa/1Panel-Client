part of 'website_ssl_accounts_page.dart';

extension _WebsiteSslAccountsForms on _WebsiteSslAccountsBody {
  Future<void> _showDnsDialog(
    BuildContext context,
    WebsiteSslAccountsProvider provider, {
    Map<String, dynamic>? existing,
  }) async {
    await showAdaptiveFormPanel<void>(
      context,
      builder: (_) => _DnsAccountForm(provider: provider, existing: existing),
    );
  }

  Future<void> _showAcmeDialog(
    BuildContext context,
    WebsiteSslAccountsProvider provider, {
    Map<String, dynamic>? existing,
  }) async {
    await showAdaptiveFormPanel<void>(
      context,
      builder: (_) => _AcmeAccountForm(provider: provider, existing: existing),
    );
  }

  Future<void> _showCertificateAuthorityDialog(
    BuildContext context,
    WebsiteSslAccountsProvider provider,
  ) async {
    await showAdaptiveFormPanel<void>(
      context,
      builder: (_) => _CertificateAuthorityForm(provider: provider),
    );
  }

  Future<void> _showObtainDialog(
    BuildContext context,
    WebsiteSslAccountsProvider provider,
    Map<String, dynamic> item,
  ) async {
    final l10n = context.l10n;
    final id = provider.resolveAccountId(item);
    if (id == null) {
      SnackBarUtils.showError(context, l10n.websitesSslAccountsMissingId);
      return;
    }
    await showAdaptiveFormPanel<void>(
      context,
      builder: (_) => _ObtainCertificateForm(provider: provider, id: id),
    );
  }
}

extension _WebsiteSslAccountsActions on _WebsiteSslAccountsBody {
  Future<void> _renewCertificate(
    BuildContext context,
    WebsiteSslAccountsProvider provider,
    Map<String, dynamic> item,
  ) async {
    final l10n = context.l10n;
    final sslId = provider.resolveCertificateSslId(item);
    if (sslId == null) {
      SnackBarUtils.showError(context, l10n.websitesSslAccountsMissingSslId);
      return;
    }

    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.websitesSslAccountsRenewAction,
      message: l10n.websitesSslAccountsRenewConfirmMessage,
      confirmLabel: l10n.commonConfirm,
    );
    if (!confirmed) {
      return;
    }

    final ok = await provider.renewCertificateByAuthority(sslId);
    if (!context.mounted) {
      return;
    }
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.websitesOperateSuccess);
      return;
    }
    SnackBarUtils.showError(
      context,
      provider.operationError ?? l10n.websitesOperateFailed,
    );
  }

  Future<void> _downloadCertificate(
    BuildContext context,
    WebsiteSslAccountsProvider provider,
    Map<String, dynamic> item,
  ) async {
    final l10n = context.l10n;
    final id = provider.resolveAccountId(item);
    if (id == null) {
      SnackBarUtils.showError(context, l10n.websitesSslAccountsMissingId);
      return;
    }

    final link = await provider.downloadCertificateAuthorityFile(id);
    if (!context.mounted) {
      return;
    }
    if (link == null) {
      SnackBarUtils.showError(
        context,
        provider.operationError ?? l10n.websitesOperateFailed,
      );
      return;
    }
    SnackBarUtils.showSuccess(context, l10n.websitesSslAccountsDownloadSuccess);
  }

  Future<void> _confirmDeleteDns(
    BuildContext context,
    WebsiteSslAccountsProvider provider,
    Map<String, dynamic> item,
  ) async {
    final l10n = context.l10n;
    final id = provider.resolveAccountId(item);
    if (id == null) {
      SnackBarUtils.showError(context, l10n.websitesSslAccountsMissingId);
      return;
    }

    final name = _readString(item, const ['name']);
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.websitesSslAccountsDeleteDnsMessage(name),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed) {
      return;
    }

    final ok = await provider.deleteDnsAccount(id);
    if (!context.mounted) {
      return;
    }
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.websitesOperateSuccess);
      return;
    }
    SnackBarUtils.showError(
      context,
      provider.operationError ?? l10n.websitesOperateFailed,
    );
  }

  Future<void> _confirmDeleteAcme(
    BuildContext context,
    WebsiteSslAccountsProvider provider,
    Map<String, dynamic> item,
  ) async {
    final l10n = context.l10n;
    final id = provider.resolveAccountId(item);
    if (id == null) {
      SnackBarUtils.showError(context, l10n.websitesSslAccountsMissingId);
      return;
    }

    final email = _readString(item, const ['email']);
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.websitesSslAccountsDeleteAcmeMessage(email),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed) {
      return;
    }

    final ok = await provider.deleteAcmeAccount(id);
    if (!context.mounted) {
      return;
    }
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.websitesOperateSuccess);
      return;
    }
    SnackBarUtils.showError(
      context,
      provider.operationError ?? l10n.websitesOperateFailed,
    );
  }

  Future<void> _confirmDeleteCertificateAuthority(
    BuildContext context,
    WebsiteSslAccountsProvider provider,
    Map<String, dynamic> item,
  ) async {
    final l10n = context.l10n;
    final id = provider.resolveAccountId(item);
    if (id == null) {
      SnackBarUtils.showError(context, l10n.websitesSslAccountsMissingId);
      return;
    }

    final name = _readString(item, const ['name']);
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.websitesSslAccountsDeleteCaMessage(name),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed) {
      return;
    }

    final ok = await provider.deleteCertificateAuthority(id);
    if (!context.mounted) {
      return;
    }
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.websitesOperateSuccess);
      return;
    }
    SnackBarUtils.showError(
      context,
      provider.operationError ?? l10n.websitesOperateFailed,
    );
  }
}
