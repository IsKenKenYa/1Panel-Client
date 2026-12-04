import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

import '../providers/website_routing_rules_provider.dart';
import '../website_config_page.dart';
import 'website_routing_rules_batch_actions.dart';
import 'website_routing_rules_custom_actions.dart';
import 'website_routing_rules_single_actions.dart';

class WebsiteRoutingRulesPage extends StatelessWidget {
  const WebsiteRoutingRulesPage({
    super.key,
    required this.websiteId,
    this.displayName,
  });

  final int websiteId;
  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = displayName == null
        ? '${l10n.websitesTabProxy} / ${l10n.websitesTabRewrite}'
        : '${l10n.websitesTabProxy} / ${l10n.websitesTabRewrite} · $displayName';

    return ChangeNotifierProvider<WebsiteRoutingRulesProvider>(
      create: (_) =>
          WebsiteRoutingRulesProvider(websiteId: websiteId)..loadAll(),
      child: _WebsiteRoutingRulesBody(
        websiteId: websiteId,
        displayName: displayName,
        title: title,
      ),
    );
  }
}

class _WebsiteRoutingRulesBody extends StatelessWidget {
  const _WebsiteRoutingRulesBody({
    required this.websiteId,
    required this.title,
    this.displayName,
  });

  final int websiteId;
  final String title;
  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<WebsiteRoutingRulesProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            title: Text(title),
            actions: <Widget>[
              IconButton(
                tooltip: l10n.commonRefresh,
                onPressed: provider.loadAll,
                icon: const Icon(Icons.refresh_outlined),
              ),
              IconButton(
                tooltip: l10n.routingRulesBatchActions,
                onPressed: () =>
                    WebsiteRoutingRulesBatchActions.showBatchDialog(
                  context,
                  provider,
                  websiteId: websiteId,
                ),
                icon: const Icon(Icons.playlist_add_check_circle_outlined),
              ),
              PopupMenuButton<String>(
                tooltip: l10n.websitesTabRewrite,
                onSelected: (value) {
                  if (value == 'saveCustom') {
                    WebsiteRoutingRulesCustomActions.save(context, provider);
                  }
                  if (value == 'deleteCustom') {
                    WebsiteRoutingRulesCustomActions.delete(context, provider);
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'saveCustom',
                    child: Text(l10n.websitesCustomRewriteSave),
                  ),
                  PopupMenuItem<String>(
                    value: 'deleteCustom',
                    child: Text(l10n.websitesCustomRewriteDelete),
                  ),
                ],
              ),
            ],
            bottom: provider.isLoading || provider.isSubmitting
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(2),
                    child: LinearProgressIndicator(minHeight: 2),
                  )
                : null,
          ),
          body: PartialErrorToastListener(
            errorMessage: provider.error,
            hasCachedData: true,
            onRetry: provider.loadAll,
            child: ListView(
            padding: AppDesignTokens.cardPadding,
            children: <Widget>[
              SectionEntryList(
                items: [
                  SectionEntryItem(
                    title: l10n.websitesTabProxy,
                    subtitle: l10n.websitesProxyHint,
                    icon: Icons.swap_horiz,
                    onTap: () =>
                        WebsiteRoutingRulesSingleActions.showFileEditorDialog(
                      context,
                      title: l10n.websitesTabProxy,
                      initialName: provider.proxyName,
                      initialContent: provider.proxyContent,
                      onSubmit: (name, content) =>
                          provider.saveProxy(content, name: name),
                    ),
                  ),
                  SectionEntryItem(
                    title: 'Proxy Status / Delete',
                    subtitle: 'Enable, disable, or remove a proxy file',
                    icon: Icons.toggle_on_outlined,
                    trailing: Chip(label: Text(provider.proxyStatus)),
                    onTap: () =>
                        WebsiteRoutingRulesSingleActions.showProxyStatusDialog(
                      context,
                      provider,
                    ),
                  ),
                  SectionEntryItem(
                    title: 'Redirect File',
                    subtitle: 'Edit redirect file content',
                    icon: Icons.alt_route_outlined,
                    onTap: () =>
                        WebsiteRoutingRulesSingleActions.showFileEditorDialog(
                      context,
                      title: 'Redirect File',
                      initialName: provider.redirectName,
                      initialContent: provider.redirectContent,
                      onSubmit: (name, content) =>
                          provider.saveRedirectFile(content, name: name),
                    ),
                  ),
                  SectionEntryItem(
                    title: 'Load Balancer File',
                    subtitle: 'Edit load balancer file content',
                    icon: Icons.balance_outlined,
                    onTap: () =>
                        WebsiteRoutingRulesSingleActions.showFileEditorDialog(
                      context,
                      title: 'Load Balancer File',
                      initialName: provider.loadBalancerName,
                      initialContent: provider.loadBalancerContent,
                      onSubmit: (name, content) =>
                          provider.saveLoadBalancerFile(content, name: name),
                    ),
                  ),
                  SectionEntryItem(
                    title: l10n.websitesTabRewrite,
                    subtitle: l10n.websitesRewriteHint,
                    icon: Icons.route_outlined,
                    onTap: () =>
                        WebsiteRoutingRulesSingleActions.showFileEditorDialog(
                      context,
                      title: l10n.websitesTabRewrite,
                      initialName: provider.rewriteName,
                      initialContent: provider.rewriteContent,
                      onSubmit: (name, content) {
                        provider.rewriteName = name;
                        return provider.saveRewrite(content);
                      },
                    ),
                  ),
                  SectionEntryItem(
                    title: l10n.websitesNginxAdvancedTitle,
                    subtitle: l10n.websitesConfigPageSubtitle,
                    icon: Icons.settings_suggest_outlined,
                    onTap: () => _openAdvanced(context),
                  ),
                ],
              ),
            ],
          ),
          ),
        );
      },
    );
  }

  void _openAdvanced(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WebsiteConfigPage(
          websiteId: websiteId,
          displayName: displayName,
        ),
      ),
    );
  }
}
