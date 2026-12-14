import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/data/models/website_template_models.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

import '../providers/website_template_provider.dart';

enum _TemplateRowAction { generate, edit, delete }

class WebsiteTemplatesPage extends StatefulWidget {
  const WebsiteTemplatesPage({super.key});

  @override
  State<WebsiteTemplatesPage> createState() => _WebsiteTemplatesPageState();
}

class _WebsiteTemplatesPageState extends State<WebsiteTemplatesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<WebsiteTemplateProvider>().loadTemplates();
    });
  }

  Future<void> _openForm({int? templateId}) async {
    await openRouteRespectingShell(
      context,
      AppRoutes.websiteTemplateForm,
      arguments: <String, dynamic>{'templateId': templateId},
    );
    if (mounted) await context.read<WebsiteTemplateProvider>().loadTemplates();
  }

  Future<void> _delete(int id, String name) async {
    final l10n = context.l10n;
    await showAppFormDialog(
      context,
      title: l10n.commonDelete,
      destructive: true,
      content: Text(l10n.websitesTemplateDeleteConfirm),
      onConfirm: () async {
        final provider = context.read<WebsiteTemplateProvider>();
        final ok = await provider.deleteTemplate(id);
        if (!mounted) return;
        if (!ok) {
          throw StateError(provider.operationError ?? name);
        }
      },
    );
  }

  void _handleAction(_TemplateRowAction action, WebsiteTemplateDto item) {
    switch (action) {
      case _TemplateRowAction.generate:
        openRouteRespectingShell(
          context,
          AppRoutes.websiteTemplateOutputCreate,
          arguments: <String, dynamic>{'templateId': item.id},
        );
        break;
      case _TemplateRowAction.edit:
        _openForm(templateId: item.id);
        break;
      case _TemplateRowAction.delete:
        _delete(item.id, item.name);
        break;
    }
  }

  Widget _buildTemplateCard(WebsiteTemplateDto item) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    return AppCard(
      leading: const SectionEntryIconBadge(icon: Icons.description_outlined),
      title: item.name,
      subtitle: Text(
        '${item.type} · ${item.remark.isEmpty ? item.createdAt : item.remark}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: PopupMenuButton<_TemplateRowAction>(
        tooltip: l10n.commonActionsMenu(item.name),
        onSelected: (action) => _handleAction(action, item),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: _TemplateRowAction.generate,
            child: Text(l10n.websitesTemplateGenerate),
          ),
          PopupMenuItem(
            value: _TemplateRowAction.edit,
            child: Text(l10n.websitesTemplateEdit),
          ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: _TemplateRowAction.delete,
            child: Text(
              l10n.commonDelete,
              style: TextStyle(color: colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ServerAwarePageScaffold(
      title: l10n.websitesTemplateTitle,
      actions: [
        IconButton(
          icon: const Icon(Icons.output_outlined),
          tooltip: l10n.websitesTemplateOutputsTitle,
          onPressed: () => openRouteRespectingShell(
            context,
            AppRoutes.websiteTemplateOutputs,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.refresh_outlined),
          tooltip: l10n.commonRefresh,
          onPressed: () =>
              context.read<WebsiteTemplateProvider>().loadTemplates(),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'website_template_create_fab',
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_outlined),
        label: Text(l10n.websitesTemplateCreate),
      ),
      body: Consumer<WebsiteTemplateProvider>(
        builder: (context, provider, _) {
          final items = provider.templates.items;
          final hasItems = items.isNotEmpty;
          return AsyncStatePageBodyWidget(
            isLoading: provider.isLoading && !hasItems,
            errorMessage: !hasItems ? provider.error : null,
            isEmpty: !hasItems && provider.error == null,
            onRetry: () => provider.loadTemplates(),
            emptyTitle: l10n.websitesTemplateEmpty,
            emptyIcon: Icons.description_outlined,
            child: PartialErrorToastListener(
              errorMessage: hasItems ? provider.error : null,
              hasCachedData: hasItems,
              onRetry: () => provider.loadTemplates(),
              child: RefreshIndicator(
                onRefresh: () => provider.loadTemplates(),
                child: AdaptiveWidthContainer(
                  maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
                  child: ListView.separated(
                    padding: AppDesignTokens.cardPadding,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _buildTemplateCard(items[index]),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
