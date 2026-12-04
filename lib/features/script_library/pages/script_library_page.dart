import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/data/models/script_library_models.dart';
import 'package:onepanel_client/features/group/widgets/group_selector_sheet_widget.dart';
import 'package:onepanel_client/features/script_library/providers/script_library_provider.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/script_library/widgets/script_library_card_widget.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/widgets/server_aware_page_scaffold.dart';
import 'package:provider/provider.dart';

class ScriptLibraryPage extends StatefulWidget {
  const ScriptLibraryPage({super.key});

  @override
  State<ScriptLibraryPage> createState() => _ScriptLibraryPageState();
}

class _ScriptLibraryPageState extends State<ScriptLibraryPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.read<CurrentServerController>().hasServer) {
        return;
      }
      context.read<ScriptLibraryProvider>().load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<ScriptLibraryProvider>(
      builder: (context, provider, _) {
        return ServerAwarePageScaffold(
          title: l10n.operationsScriptsTitle,
          onServerChanged: () => context.read<ScriptLibraryProvider>().load(),
          actions: <Widget>[
            IconButton(
              onPressed: () => _pickGroupFilter(provider),
              icon: const Icon(Icons.folder_outlined),
              tooltip: l10n.scriptLibraryGroupFilterAction,
            ),
            IconButton(
              onPressed: provider.isSyncing ? null : _syncScripts,
              icon: const Icon(Icons.sync),
              tooltip: l10n.scriptLibrarySyncAction,
            ),
            IconButton(
              onPressed: provider.isLoading ? null : provider.load,
              icon: const Icon(Icons.refresh_outlined),
              tooltip: l10n.commonRefresh,
            ),
          ],
          body: AdaptiveWidthContainer(
            maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
            child: Column(
              children: <Widget>[
                Padding(
                  padding: AppDesignTokens.cardPadding,
                  child: Column(
                    children: <Widget>[
                      ModuleSearchField(
                        controller: _searchController,
                        onChanged: provider.updateSearchQuery,
                        onSubmitted: (_) => provider.load(),
                        hintText: l10n.scriptLibrarySearchHint,
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilterChip(
                          label: Text(
                            provider.selectedGroupId == null
                                ? l10n.scriptLibraryFilterAllGroups
                                : _groupName(provider),
                          ),
                          selected: provider.selectedGroupId != null,
                          onSelected: (_) => _pickGroupFilter(provider),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: AsyncStatePageBodyWidget(
                    isLoading: provider.isLoading,
                    isEmpty: provider.isEmpty,
                    errorMessage: provider.errorMessage,
                    onRetry: provider.load,
                    emptyTitle: l10n.scriptLibraryEmptyTitle,
                    emptyDescription: l10n.scriptLibraryEmptyDescription,
                    child: RefreshIndicator(
                      onRefresh: provider.load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: provider.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = provider.items[index];
                          return ScriptLibraryCardWidget(
                            item: item,
                            interactiveLabel: item.isInteractive
                                ? context.l10n.scriptLibraryInteractiveYes
                                : context.l10n.scriptLibraryInteractiveNo,
                            onViewCode: () => _viewCode(item),
                            onRun: () => _runScript(item),
                            onSync: _syncScripts,
                            onDelete: item.isSystem
                                ? null
                                : () => _deleteScript(item),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _groupName(ScriptLibraryProvider provider) {
    if (provider.groups.isEmpty) {
      return context.l10n.scriptLibraryFilterAllGroups;
    }
    final match = provider.groups.firstWhere(
      (group) => group.id == provider.selectedGroupId,
      orElse: () => provider.groups.first,
    );
    final name = match.name?.trim();
    return name == null || name.isEmpty
        ? context.l10n.operationsGroupDefaultLabel
        : name;
  }

  Future<void> _pickGroupFilter(ScriptLibraryProvider provider) async {
    final groupId = await GroupSelectorSheetWidget.show(
      context,
      groupType: 'script',
      initialSelectedGroupId: provider.selectedGroupId,
      allowClearSelection: true,
      clearOptionLabel: context.l10n.scriptLibraryFilterAllGroups,
    );
    if (!mounted) {
      return;
    }
    provider.updateGroupFilter(groupId);
    await provider.load();
  }

  Future<void> _viewCode(ScriptLibraryInfo item) async {
    await TextPreviewSheet.show(
      context,
      title: context.l10n.scriptLibraryCodeTitle,
      content: item.script,
    );
  }

  Future<void> _runScript(ScriptLibraryInfo item) async {
    final provider = context.read<ScriptLibraryProvider>();
    await provider.startRun(item);
    if (!mounted) {
      return;
    }
    await showAppFormSheet<void>(
      context,
      title: context.l10n.scriptLibraryRunTitle,
      builder: (_) => ListenableBuilder(
        listenable: provider,
        builder: (context, _) {
          final l10n = context.l10n;
          final output = provider.runOutput;
          final error = provider.runError;
          return ListView(
            shrinkWrap: true,
            padding: AppDesignTokens.cardPadding,
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: l10n.commonCopy,
                  icon: const Icon(Icons.copy_all_outlined),
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(kMinInteractiveDimension),
                    visualDensity: VisualDensity.standard,
                  ),
                  onPressed: output.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: output));
                          if (context.mounted) {
                            SnackBarUtils.showSuccess(
                              context,
                              l10n.commonCopySuccess,
                            );
                          }
                        },
                ),
              ),
              if (error != null && error.isNotEmpty)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (provider.isRunning && output.isEmpty) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
                Text(l10n.scriptLibraryRunWaiting),
              ],
              if (!provider.isRunning &&
                  output.isEmpty &&
                  (error == null || error.isEmpty))
                Text(l10n.scriptLibraryRunNoOutput),
              if (output.isNotEmpty)
                SelectableText(
                  output,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
            ],
          );
        },
      ),
    );
    await provider.stopRun();
  }

  Future<void> _syncScripts() async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.scriptLibrarySyncAction,
      message: context.l10n.scriptLibrarySyncConfirm,
      confirmLabel: context.l10n.commonConfirm,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await context.read<ScriptLibraryProvider>().syncScripts();
  }

  Future<void> _deleteScript(ScriptLibraryInfo item) async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.commonDelete,
      message: context.l10n.scriptLibraryDeleteConfirm(item.name),
      confirmLabel: context.l10n.commonDelete,
      confirmIcon: Icons.delete_outline,
      isDestructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await context.read<ScriptLibraryProvider>().deleteScript(item);
  }
}
