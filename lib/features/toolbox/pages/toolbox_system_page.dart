import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_system_provider.dart';
import 'package:onepanel_client/features/toolbox/widgets/toolbox_snapshot_list.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// 系统清理页：列出可清理项、提交清理与扫描、展示历史记录。
class ToolboxSystemPage extends StatefulWidget {
  const ToolboxSystemPage({super.key});

  @override
  State<ToolboxSystemPage> createState() => _ToolboxSystemPageState();
}

class _ToolboxSystemPageState extends State<ToolboxSystemPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ToolboxSystemProvider>().load();
    });
  }

  Future<void> _scan(ToolboxSystemProvider provider) async {
    final l10n = context.l10n;
    final ok = await provider.scan();
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.toolboxSystemScanSubmitted);
    } else {
      SnackBarUtils.showError(context, provider.error ?? l10n.commonOperationFailed);
    }
  }

  Future<void> _clean(ToolboxSystemProvider provider) async {
    final l10n = context.l10n;
    if (!provider.hasSelection) {
      SnackBarUtils.showError(context, l10n.toolboxSystemCleanable);
      return;
    }
    final ok = await provider.cleanSelected();
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.toolboxSystemCleanSubmitted);
    } else {
      SnackBarUtils.showError(context, provider.error ?? l10n.commonOperationFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<ToolboxSystemProvider>();
    final logs = provider.logs?.items ?? const [];

    return ServerAwarePageScaffold(
      title: l10n.toolboxSystemTitle,
      actions: <Widget>[
        IconButton(
          onPressed: provider.isLoading ? null : provider.load,
          icon: const Icon(Icons.refresh_outlined),
          tooltip: l10n.commonRefresh,
        ),
        IconButton(
          onPressed: provider.isMutating ? null : () => _scan(provider),
          icon: const Icon(Icons.radar_outlined),
          tooltip: l10n.toolboxSystemScan,
        ),
        IconButton(
          onPressed: provider.isMutating || !provider.hasSelection
              ? null
              : () => _clean(provider),
          icon: const Icon(Icons.cleaning_services_outlined),
          tooltip: l10n.toolboxSystemClean,
        ),
      ],
      body: ToolboxSnapshotList(
        hasSnapshot: provider.hasSnapshot,
        isLoading: provider.isLoading,
        loadError: provider.loadError,
        onRetry: provider.load,
        children: <Widget>[
          SectionCard(
            title: l10n.toolboxSystemCleanable,
            padding: AppDesignTokens.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.toolboxSystemIntro),
                const SizedBox(height: AppDesignTokens.spacingSm),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: provider.cleanData.isNotEmpty &&
                      provider.selected.length == provider.cleanData.length,
                  onChanged: (_) => provider.toggleAll(),
                  title: Text(l10n.toolboxSystemClean),
                ),
                for (final item in provider.cleanData)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: provider.selected.contains(item.path),
                    onChanged: (_) => provider.toggle(item.path ?? ''),
                    title: Text(item.name ?? item.path ?? ''),
                    subtitle: Text(
                      '${item.path ?? ''}  ${item.size ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
          SectionCard(
            title: l10n.toolboxSystemLogs,
            padding: AppDesignTokens.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (logs.isEmpty)
                  Text(l10n.toolboxSystemLogs)
                else
                  for (final log in logs)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppDesignTokens.spacingSm,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              log.createdAt ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(log.status ?? ''),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
