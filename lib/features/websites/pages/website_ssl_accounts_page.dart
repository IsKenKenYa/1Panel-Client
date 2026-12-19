import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';

import '../providers/website_ssl_accounts_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'website_dns_records_page.dart';
import 'website_dns_template_form.dart';

part 'website_ssl_accounts_actions_part.dart';
part 'website_ssl_accounts_ca_obtain_forms_part.dart';
part 'website_ssl_accounts_dns_acme_forms_part.dart';

class WebsiteSslAccountsPage extends StatelessWidget {
  const WebsiteSslAccountsPage({
    super.key,
    this.provider,
  });

  final WebsiteSslAccountsProvider? provider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final activeProvider = provider ?? WebsiteSslAccountsProvider();
        activeProvider.load();
        return activeProvider;
      },
      child: const _WebsiteSslAccountsBody(),
    );
  }
}

class _WebsiteSslAccountsBody extends StatelessWidget {
  const _WebsiteSslAccountsBody();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.sslSettingsTitle),
        actions: [
          IconButton(
            onPressed: () => context.read<WebsiteSslAccountsProvider>().load(),
            icon: const Icon(Icons.refresh_outlined),
            tooltip: l10n.commonRefresh,
          ),
        ],
      ),
      body: Consumer<WebsiteSslAccountsProvider>(
        builder: (context, provider, _) {
          return AsyncStatePageBodyWidget(
            isLoading: provider.isLoading,
            errorMessage: provider.error,
            onRetry: () => provider.load(),
            child: PartialErrorToastListener(
              errorMessage: provider.operationError,
              hasCachedData: provider.error == null && !provider.isLoading,
              onRetry: () => provider.load(),
              child: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  TabBar(
                    tabs: [
                      Tab(text: l10n.websitesSslAccountsCaTab),
                      Tab(text: l10n.websitesSslAccountsAcmeTab),
                      Tab(text: l10n.websitesSslAccountsDnsTab),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _CertificateAuthorityTab(
                          provider: provider,
                          onCreate: () => _showCertificateAuthorityDialog(
                            context,
                            provider,
                          ),
                          onDelete: (item) =>
                              _confirmDeleteCertificateAuthority(
                            context,
                            provider,
                            item,
                          ),
                          onObtain: (item) => _showObtainDialog(
                            context,
                            provider,
                            item,
                          ),
                          onRenew: (item) => _renewCertificate(
                            context,
                            provider,
                            item,
                          ),
                          onDownload: (item) => _downloadCertificate(
                            context,
                            provider,
                            item,
                          ),
                        ),
                        _AcmeAccountTab(
                          provider: provider,
                          onCreate: () => _showAcmeDialog(context, provider),
                          onEdit: (item) => _showAcmeDialog(context, provider,
                              existing: item),
                          onDelete: (item) => _confirmDeleteAcme(
                            context,
                            provider,
                            item,
                          ),
                        ),
                        _DnsAccountTab(
                          provider: provider,
                          onCreate: () => _showDnsDialog(context, provider),
                          onEdit: (item) =>
                              _showDnsDialog(context, provider, existing: item),
                          onDelete: (item) => _confirmDeleteDns(
                            context,
                            provider,
                            item,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ),
          );
        },
      ),
    );
  }
}

class _CertificateAuthorityTab extends StatelessWidget {
  const _CertificateAuthorityTab({
    required this.provider,
    required this.onCreate,
    required this.onDelete,
    required this.onObtain,
    required this.onRenew,
    required this.onDownload,
  });

  final WebsiteSslAccountsProvider provider;
  final VoidCallback onCreate;
  final ValueChanged<Map<String, dynamic>> onDelete;
  final ValueChanged<Map<String, dynamic>> onObtain;
  final ValueChanged<Map<String, dynamic>> onRenew;
  final ValueChanged<Map<String, dynamic>> onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdaptiveWidthContainer(
      maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: provider.isOperating ? null : onCreate,
            icon: const Icon(Icons.add_outlined),
            label: Text(l10n.websitesSslAccountsCreateCaAction),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: provider.certificateAuthorities.isEmpty
                ? ModuleEmptyStateWidget(
                    icon: Icons.workspace_premium_outlined,
                    title: l10n.websitesSslAccountsEmpty,
                  )
                : ListView.separated(
                    itemCount: provider.certificateAuthorities.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = provider.certificateAuthorities[index];
                      final id = provider.resolveAccountId(item);
                      final title = _readString(item, const ['name']);
                      final subtitle = _readString(
                        item,
                        const ['commonName', 'organization', 'country'],
                      );
                      return AppCard(
                        leading: const SectionEntryIconBadge(
                        icon: Icons.workspace_premium_outlined,
                      ),
                      title: title,
                      subtitle: Text(subtitle),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => onObtain(item),
                              icon: const Icon(Icons.vpn_key_outlined),
                              tooltip: l10n.websitesSslAccountsObtainAction,
                            ),
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => onRenew(item),
                              icon: const Icon(Icons.refresh_outlined),
                              tooltip: l10n.websitesSslAccountsRenewAction,
                            ),
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => onDownload(item),
                              icon: const Icon(Icons.download_outlined),
                              tooltip: l10n.websitesSslAccountsDownloadAction,
                            ),
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => onDelete(item),
                              icon: const Icon(Icons.delete_outline),
                              tooltip: l10n.commonDelete,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AcmeAccountTab extends StatelessWidget {
  const _AcmeAccountTab({
    required this.provider,
    required this.onCreate,
    required this.onEdit,
    required this.onDelete,
  });

  final WebsiteSslAccountsProvider provider;
  final VoidCallback onCreate;
  final ValueChanged<Map<String, dynamic>> onEdit;
  final ValueChanged<Map<String, dynamic>> onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdaptiveWidthContainer(
      maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: provider.isOperating ? null : onCreate,
            icon: const Icon(Icons.add_outlined),
            label: Text(l10n.websitesSslAccountsCreateAcmeAction),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: provider.acmeAccounts.isEmpty
                ? ModuleEmptyStateWidget(
                    icon: Icons.email_outlined,
                    title: l10n.websitesSslAccountsEmpty,
                  )
                : ListView.separated(
                    itemCount: provider.acmeAccounts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = provider.acmeAccounts[index];
                      final id = provider.resolveAccountId(item);
                      final email = _readString(item, const ['email']);
                      final type = _readString(item, const ['type']);
                      final useProxy = _readBool(item, const ['useProxy']);
                      return AppCard(
                        leading: const SectionEntryIconBadge(
                          icon: Icons.email_outlined,
                        ),
                        title: email,
                        subtitle: Text(
                          '$type · ${useProxy ? l10n.commonYes : l10n.commonNo}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => onEdit(item),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: l10n.commonEdit,
                            ),
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => onDelete(item),
                              icon: const Icon(Icons.delete_outline),
                              tooltip: l10n.commonDelete,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DnsAccountTab extends StatelessWidget {
  const _DnsAccountTab({
    required this.provider,
    required this.onCreate,
    required this.onEdit,
    required this.onDelete,
  });

  final WebsiteSslAccountsProvider provider;
  final VoidCallback onCreate;
  final ValueChanged<Map<String, dynamic>> onEdit;
  final ValueChanged<Map<String, dynamic>> onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdaptiveWidthContainer(
      maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: provider.isOperating ? null : onCreate,
            icon: const Icon(Icons.add_outlined),
            label: Text(l10n.websitesSslAccountsCreateDnsAction),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: provider.dnsAccounts.isEmpty
                ? ModuleEmptyStateWidget(
                    icon: Icons.dns_outlined,
                    title: l10n.websitesSslAccountsEmpty,
                  )
                : ListView.separated(
                    itemCount: provider.dnsAccounts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = provider.dnsAccounts[index];
                      final id = provider.resolveAccountId(item);
                      final name = _readString(item, const ['name']);
                      final type = _readString(item, const ['type']);
                      final authorization = item['authorization'];
                      final authCount =
                          authorization is Map ? authorization.length : 0;
                      return AppCard(
                        leading: const SectionEntryIconBadge(
                          icon: Icons.dns_outlined,
                        ),
                        title: name,
                        subtitle: Text(
                          '$type · $authCount',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => WebsiteDnsRecordsPage(
                                            accountId: id,
                                            accountName: name,
                                            accountType:
                                                type == '-' ? '' : type,
                                          ),
                                        ),
                                      ),
                              icon: const Icon(Icons.list_alt_outlined),
                              tooltip: Localizations.localeOf(context)
                                          .languageCode ==
                                      'zh'
                                  ? '解析记录'
                                  : 'DNS Records',
                            ),
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => onEdit(item),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: l10n.commonEdit,
                            ),
                            IconButton(
                              onPressed: provider.isOperating || id == null
                                  ? null
                                  : () => onDelete(item),
                              icon: const Icon(Icons.delete_outline),
                              tooltip: l10n.commonDelete,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

String _readString(Map<String, dynamic> item, List<String> keys) {
  for (final key in keys) {
    final value = item[key];
    if (value == null) {
      continue;
    }
    final text = value.toString().trim();
    if (text.isNotEmpty) {
      return text;
    }
  }
  return '-';
}

bool _readBool(Map<String, dynamic> item, List<String> keys) {
  for (final key in keys) {
    final value = item[key];
    if (value is bool) {
      return value;
    }
    if (value is String) {
      if (value.toLowerCase() == 'true') {
        return true;
      }
      if (value.toLowerCase() == 'false') {
        return false;
      }
    }
  }
  return false;
}
