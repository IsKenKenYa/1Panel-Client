import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/data/models/website_template_models.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

import '../providers/website_template_provider.dart';

enum _TemplateOutputRowAction { delete }

class WebsiteTemplateOutputsPage extends StatefulWidget {
  const WebsiteTemplateOutputsPage({super.key, this.templateId});

  final int? templateId;

  @override
  State<WebsiteTemplateOutputsPage> createState() =>
      _WebsiteTemplateOutputsPageState();
}

class _WebsiteTemplateOutputsPageState
    extends State<WebsiteTemplateOutputsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context
            .read<WebsiteTemplateProvider>()
            .loadOutputs(templateID: widget.templateId);
      }
    });
  }

  Future<void> _delete(int id) async {
    final l10n = context.l10n;
    await showAppFormDialog(
      context,
      title: l10n.commonDelete,
      destructive: true,
      content: Text(l10n.websitesTemplateOutputDeleteConfirm),
      onConfirm: () async {
        final provider = context.read<WebsiteTemplateProvider>();
        final ok = await provider.deleteOutput(
          id,
          templateID: widget.templateId,
        );
        if (!mounted) return;
        if (!ok) {
          throw StateError(provider.operationError ?? '$id');
        }
      },
    );
  }

  Widget _buildOutputCard(WebsiteTemplateOutputDto item) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    return AppCard(
      leading: const SectionEntryIconBadge(icon: Icons.output_outlined),
      title: item.name,
      subtitle: Text(
        '${item.templateName} · ${item.outputPath}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: PopupMenuButton<_TemplateOutputRowAction>(
        tooltip: l10n.commonActionsMenu(item.name),
        onSelected: (_) => _delete(item.id),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: _TemplateOutputRowAction.delete,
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
      title: l10n.websitesTemplateOutputsTitle,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_outlined),
          tooltip: l10n.commonRefresh,
          onPressed: () => context
              .read<WebsiteTemplateProvider>()
              .loadOutputs(templateID: widget.templateId),
        ),
      ],
      body: Consumer<WebsiteTemplateProvider>(
        builder: (context, provider, _) {
          final items = provider.outputs.items;
          final hasItems = items.isNotEmpty;
          return AsyncStatePageBodyWidget(
            isLoading: provider.isLoading && !hasItems,
            errorMessage: !hasItems ? provider.error : null,
            isEmpty: !hasItems && provider.error == null,
            onRetry: () => provider.loadOutputs(
              templateID: widget.templateId,
            ),
            emptyTitle: l10n.websitesTemplateOutputEmpty,
            emptyIcon: Icons.output_outlined,
            child: PartialErrorToastListener(
              errorMessage: hasItems ? provider.error : null,
              hasCachedData: hasItems,
              onRetry: () => provider.loadOutputs(
                templateID: widget.templateId,
              ),
              child: RefreshIndicator(
                onRefresh: () =>
                    provider.loadOutputs(templateID: widget.templateId),
                child: AdaptiveWidthContainer(
                  maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
                  child: ListView.separated(
                    padding: AppDesignTokens.cardPadding,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _buildOutputCard(items[index]),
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
