import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/snackbar_utils.dart';
import '../../../data/models/website_models.dart';
import '../providers/website_domain_provider.dart';

part 'website_domain_management_actions_part.dart';

enum _DomainRowAction { edit, delete }

class WebsiteDomainManagementPage extends StatelessWidget {
  final int websiteId;
  final String? primaryDomain;
  final WebsiteDomainProvider? provider;

  const WebsiteDomainManagementPage({
    super.key,
    required this.websiteId,
    this.primaryDomain,
    this.provider,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => provider ?? WebsiteDomainProvider(websiteId: websiteId)
        ..loadDomains(),
      child: _WebsiteDomainBody(primaryDomain: primaryDomain),
    );
  }
}

class _WebsiteDomainBody extends StatelessWidget {
  final String? primaryDomain;

  const _WebsiteDomainBody({this.primaryDomain});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<WebsiteDomainProvider>(
      builder: (context, provider, _) {
        final hasDomains = provider.domains.isNotEmpty;
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            title: Text(l10n.websitesDomainsPageTitle),
            actions: [
              IconButton(
                icon: const Icon(Icons.playlist_add_outlined),
                onPressed: () => _showBatchDomainDialog(context, provider),
                tooltip: l10n.websitesDomainBatchAddTitle,
              ),
              IconButton(
                icon: const Icon(Icons.refresh_outlined),
                onPressed: provider.loadDomains,
                tooltip: l10n.commonRefresh,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'website_domain_create_fab',
            onPressed: () => _showDomainDialog(context, provider),
            icon: const Icon(Icons.add_outlined),
            label: Text(l10n.commonAdd),
          ),
          body: PartialErrorToastListener(
            errorMessage: hasDomains ? provider.error : null,
            hasCachedData: hasDomains,
            onRetry: provider.loadDomains,
            child: AdaptiveWidthContainer(
              maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
              child: AsyncStatePageBodyWidget(
              isLoading: provider.isLoading && !hasDomains,
              errorMessage: hasDomains ? null : provider.error,
              onRetry: provider.loadDomains,
              child: hasDomains
                  ? ListView.separated(
                      padding: AppDesignTokens.pagePadding +
                          shellListBottomPadding(context),
                      itemCount: provider.domains.length,
                      separatorBuilder: (_, _) => const SizedBox(
                        height: AppDesignTokens.listCardGap,
                      ),
                      itemBuilder: (context, index) {
                        final domain = provider.domains[index];
                        return _DomainCard(
                          domain: domain,
                          isPrimary: primaryDomain != null &&
                                  domain.domain != null
                              ? primaryDomain!.startsWith(domain.domain!)
                              : false,
                          onToggleSsl: (value) => provider.updateDomainSsl(
                            id: domain.id!,
                            ssl: value,
                          ),
                          onEdit: () => _showDomainDialog(
                            context,
                            provider,
                            existing: domain,
                          ),
                          onDelete: () =>
                              _confirmDelete(context, provider, domain),
                        );
                      },
                    )
                  : ModuleEmptyStateWidget(
                      icon: Icons.language_outlined,
                      title: l10n.websitesDomainEmpty,
                    ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DomainCard extends StatelessWidget {
  final WebsiteDomain domain;
  final bool isPrimary;
  final ValueChanged<bool> onToggleSsl;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DomainCard({
    required this.domain,
    required this.isPrimary,
    required this.onToggleSsl,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final title = domain.domain ?? '-';
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.language_outlined,
        color: AppDesignTokens.accentTeal,
      ),
      title: title,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${l10n.websitesDomainPortLabel}: ${domain.port ?? '-'}'),
          if (isPrimary) Text(l10n.websitesDomainPrimary),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: domain.ssl ?? false,
            onChanged: onToggleSsl,
          ),
          PopupMenuButton<_DomainRowAction>(
            tooltip: l10n.commonActionsMenu(title),
            onSelected: (action) {
              if (action == _DomainRowAction.edit) {
                onEdit();
                return;
              }
              onDelete();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _DomainRowAction.edit,
                child: Text(l10n.commonEdit),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: _DomainRowAction.delete,
                child: Text(
                  l10n.commonDelete,
                  style: TextStyle(color: colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
