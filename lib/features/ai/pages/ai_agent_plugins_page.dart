import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/ai/agents/agents_repository.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// AI Agent 插件管理页。
/// 对齐前端 `ai/agents` 详情的插件子页：已装列表 + 插件市场 + 安装/操作。
class AiAgentPluginsPage extends StatefulWidget {
  const AiAgentPluginsPage({super.key, required this.agentId});

  final String agentId;

  @override
  State<AiAgentPluginsPage> createState() => _AiAgentPluginsPageState();
}

class _AiAgentPluginsPageState extends State<AiAgentPluginsPage> {
  List<Map<String, dynamic>> _plugins = [];
  List<Map<String, dynamic>> _market = [];
  bool _isLoading = true;
  bool _isMutating = false;
  String? _error;
  final _keywordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      _plugins = await AgentsRepository().listAgentPlugins({
        'agentId': widget.agentId,
      });
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorMessageUtils.userFacingMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _searchMarket() async {
    try {
      _market = await AgentsRepository().searchAgentPlugins(<String, dynamic>{
        'agentId': widget.agentId,
        'keyword': _keywordController.text.trim(),
        'limit': 20,
      });
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          ErrorMessageUtils.userFacingMessage(e),
        );
      }
    }
  }

  Future<void> _operate(Map<String, dynamic> plugin, String operate) async {
    setState(() => _isMutating = true);
    try {
      await AgentsRepository().operateAgentPlugin(<String, dynamic>{
        'agentId': widget.agentId,
        'pluginId': plugin['id'] ?? plugin['pluginId'] ?? '',
        'operate': operate,
        'taskID': '',
      });
      if (mounted) {
        SnackBarUtils.showSuccess(context, context.l10n.aiOperationSuccess);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          ErrorMessageUtils.userFacingMessage(e),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _installMarket(Map<String, dynamic> item) async {
    setState(() => _isMutating = true);
    try {
      await AgentsRepository().installAgentMarketPlugin(<String, dynamic>{
        'agentId': widget.agentId,
        'package': item['package'] ?? item['name'] ?? '',
        'version': item['version']?.toString() ?? '',
        'taskID': '',
      });
      if (mounted) {
        SnackBarUtils.showSuccess(context, context.l10n.aiOperationSuccess);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          ErrorMessageUtils.userFacingMessage(e),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _confirmOperate(
    String title,
    Future<void> Function() action,
  ) async {
    final confirmed = await showAppFormDialog(
      context,
      title: title,
      content: const SizedBox.shrink(),
      onConfirm: () async {},
    );
    if (confirmed && mounted) {
      await action();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(l10n.aiAgentPluginsTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _load,
          ),
        ],
      ),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        errorMessage: _error,
        onRetry: _load,
        child: AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          child: ListView(
            padding: AppDesignTokens.scrollPagePadding(context),
            children: [
              SectionCard(
                title: l10n.aiAgentInstalledPlugins,
                padding: AppDesignTokens.cardPadding,
                child: _plugins.isEmpty
                    ? ModuleEmptyStateWidget(
                        icon: Icons.extension_off_outlined,
                        title: l10n.commonEmpty,
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < _plugins.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                color: scheme.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                            ExpressiveRow(
                              leadingIcon: Icons.extension_outlined,
                              title: _plugins[i]['name']?.toString() ?? '-',
                              subtitle:
                                  'v${_plugins[i]['version'] ?? '-'} · ${_plugins[i]['origin'] ?? ''}',
                              trailing: PopupMenuButton<String>(
                                tooltip: l10n.commonActionsMenu(
                                  _plugins[i]['name']?.toString() ?? '-',
                                ),
                                onSelected: (value) => _confirmOperate(
                                  value,
                                  () => _operate(_plugins[i], value),
                                ),
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: (_plugins[i]['enabled'] == true)
                                        ? 'disable'
                                        : 'enable',
                                    child: Text(
                                      (_plugins[i]['enabled'] == true)
                                          ? l10n.aiAgentsDisabled
                                          : l10n.aiAgentsEnabled,
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'upgrade',
                                    child: Text(l10n.aiAgentPluginUpgrade),
                                  ),
                                  PopupMenuItem(
                                    value: 'uninstall',
                                    child: Text(l10n.aiAgentPluginUninstall),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: AppDesignTokens.spacingLg),
              SectionCard(
                title: l10n.aiAgentPluginMarket,
                padding: AppDesignTokens.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ModuleSearchField(
                            controller: _keywordController,
                            hintText: l10n.aiAgentPluginSearchHint,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _searchMarket(),
                          ),
                        ),
                        const SizedBox(width: AppDesignTokens.spacingSm),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.search, size: 18),
                          label: Text(l10n.commonSearch),
                          onPressed: _isMutating ? null : _searchMarket,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDesignTokens.spacingMd),
                    if (_market.isEmpty)
                      ModuleEmptyStateWidget(
                        icon: Icons.storefront_outlined,
                        title: l10n.aiAgentPluginMarketEmpty,
                      )
                    else
                      for (var i = 0; i < _market.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            color: scheme.outlineVariant.withValues(alpha: 0.45),
                          ),
                        ExpressiveRow(
                          leadingIcon: Icons.cloud_download_outlined,
                          title: _market[i]['name']?.toString() ?? '-',
                          subtitle: _market[i]['description']?.toString() ?? '',
                          trailing: IconButton.filledTonal(
                            icon: const Icon(Icons.download_outlined),
                            tooltip: l10n.imageOpsPush,
                            onPressed: _isMutating
                                ? null
                                : () => _confirmOperate(
                                      l10n.aiAgentPluginInstallConfirm,
                                      () => _installMarket(_market[i]),
                                    ),
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
