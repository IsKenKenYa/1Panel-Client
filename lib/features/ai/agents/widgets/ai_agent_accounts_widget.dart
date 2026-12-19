import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/ai/agent_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/features/ai/pages/ai_account_models_page.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import 'ai_agent_account_dialog.dart';

class AIAgentAccountsWidget extends StatefulWidget {
  const AIAgentAccountsWidget({super.key});

  @override
  State<AIAgentAccountsWidget> createState() => _AIAgentAccountsWidgetState();
}

class _AIAgentAccountsWidgetState extends State<AIAgentAccountsWidget> {
  final TextEditingController _searchController = TextEditingController();
  String _accountTypeFilter = '';
  String _authModeFilter = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Consumer<AgentsProvider>(
      builder: (context, provider, _) {
        final accountTypes = provider.accounts
            .map((e) => e.accountType)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        final authModes = provider.accounts
            .map((e) => e.authMode)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        final visibleAccounts = provider.accounts.where((item) {
          if (_accountTypeFilter.isNotEmpty &&
              item.accountType != _accountTypeFilter) {
            return false;
          }
          if (_authModeFilter.isNotEmpty && item.authMode != _authModeFilter) {
            return false;
          }
          return true;
        }).toList(growable: false);

        return AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          padding: EdgeInsets.fromLTRB(
            spec.pagePadding.left,
            AppDesignTokens.spacingSm,
            spec.pagePadding.right,
            AppDesignTokens.spacingLg,
          ),
          child: Column(
            children: <Widget>[
              Wrap(
                spacing: AppDesignTokens.spacingSm,
                runSpacing: AppDesignTokens.spacingSm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey<String?>(
                        'account-provider-${provider.accountProvider}',
                      ),
                      initialValue: provider.accountProvider.isEmpty
                          ? null
                          : provider.accountProvider,
                      decoration: InputDecoration(
                        labelText: l10n.aiAgentsProvider,
                      ),
                      items: <DropdownMenuItem<String>>[
                        DropdownMenuItem(
                          value: '',
                          child: Text(l10n.aiAgentsAllProviders),
                        ),
                        ...provider.providers.map(
                          (item) => DropdownMenuItem<String>(
                            value: item.provider,
                            child: Text(item.displayName),
                          ),
                        ),
                      ],
                      onChanged: (value) => provider.filterAccounts(
                        provider: value ?? '',
                        keyword: _searchController.text.trim(),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 240,
                    child: ModuleSearchField(
                      controller: _searchController,
                      hintText: l10n.commonSearch,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (value) =>
                          provider.filterAccounts(keyword: value),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.commonClear,
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                provider.filterAccounts(keyword: '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  ),
                  if (accountTypes.isNotEmpty)
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey<String>('type-$_accountTypeFilter'),
                        initialValue: _accountTypeFilter,
                        decoration: InputDecoration(
                          labelText: l10n.aiAccountsTypeLabel,
                        ),
                        items: <DropdownMenuItem<String>>[
                          DropdownMenuItem(
                            value: '',
                            child: Text(l10n.aiAccountsFilterAllTypes),
                          ),
                          for (final t in accountTypes)
                            DropdownMenuItem(value: t, child: Text(t)),
                        ],
                        onChanged: (value) =>
                            setState(() => _accountTypeFilter = value ?? ''),
                      ),
                    ),
                  if (authModes.isNotEmpty)
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey<String>('auth-$_authModeFilter'),
                        initialValue: _authModeFilter,
                        decoration: InputDecoration(
                          labelText: l10n.aiAccountsAuthModeLabel,
                        ),
                        items: <DropdownMenuItem<String>>[
                          DropdownMenuItem(
                            value: '',
                            child: Text(l10n.aiAccountsFilterAllAuth),
                          ),
                          for (final m in authModes)
                            DropdownMenuItem(value: m, child: Text(m)),
                        ],
                        onChanged: (value) =>
                            setState(() => _authModeFilter = value ?? ''),
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: () => _showAccountDialog(context),
                    icon: const Icon(Icons.add_outlined, size: 18),
                    label: Text(l10n.commonCreate),
                  ),
                  IconButton.filledTonal(
                    tooltip: l10n.commonRefresh,
                    onPressed: provider.isLoading
                        ? null
                        : () => provider.filterAccounts(
                              keyword: _searchController.text.trim(),
                            ),
                    icon: const Icon(Icons.refresh_outlined),
                  ),
                ],
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              Expanded(
                child: provider.isLoading && provider.accounts.isEmpty
                    ? const AppSkeletonList(
                        itemCount: 3,
                        linesPerCard: 2,
                        padding: EdgeInsets.zero,
                      )
                    : visibleAccounts.isEmpty
                        ? ModuleEmptyStateWidget(
                            icon: Icons.key_outlined,
                            title: l10n.commonEmpty,
                            actions: [
                              FilledButton.icon(
                                onPressed: () => _showAccountDialog(context),
                                icon: const Icon(Icons.add_outlined),
                                label: Text(l10n.commonCreate),
                              ),
                            ],
                          )
                        : SectionCard(
                            padding: EdgeInsets.zero,
                            child: ListView.separated(
                              itemCount: visibleAccounts.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                color: scheme.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                              itemBuilder: (context, index) {
                                final item = visibleAccounts[index];
                                final statusLower = item.status.toLowerCase();
                                final isVerified = item.isVerified;
                                final verifiedColor = isVerified
                                    ? AppDesignTokens.success
                                    : statusLower == 'failed'
                                        ? scheme.error
                                        : AppDesignTokens.warning;
                                final statusLabel = switch (statusLower) {
                                  'success' => l10n.aiAgentsVerified,
                                  'failed' => l10n.commonError,
                                  'pending' || 'waiting' => item.status,
                                  _ => isVerified
                                      ? l10n.aiAgentsVerified
                                      : l10n.aiAgentsUnverified,
                                };
                                return ExpressiveRow(
                                  leadingIcon: Icons.vpn_key_outlined,
                                  title: item.name,
                                  subtitle: <String>[
                                    item.providerName,
                                    item.apiType,
                                    if (item.accountType.isNotEmpty)
                                      item.accountType,
                                    if (item.authMode.isNotEmpty) item.authMode,
                                    if (item.models.isNotEmpty)
                                      '${item.models.length} models',
                                  ].join(' · '),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Tooltip(
                                        message: item.verifyError.isNotEmpty
                                            ? item.verifyError
                                            : statusLabel,
                                        child: StatusLabelWidget(
                                          label: statusLabel,
                                          color: verifiedColor,
                                          backgroundColor: verifiedColor
                                              .withValues(alpha: 0.12),
                                          radius: 999,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        tooltip: l10n.commonActionsMenu(
                                          item.name,
                                        ),
                                        onSelected: (action) => _handleAction(
                                          context,
                                          provider,
                                          item,
                                          action,
                                        ),
                                        itemBuilder: (_) =>
                                            <PopupMenuEntry<String>>[
                                          PopupMenuItem<String>(
                                            value: 'models',
                                            child: Text(
                                              l10n.aiAccountsModelPoolAction,
                                            ),
                                          ),
                                          PopupMenuItem<String>(
                                            value: 'verify',
                                            child: Text(l10n.aiAgentsVerify),
                                          ),
                                          PopupMenuItem<String>(
                                            value: 'edit',
                                            child: Text(l10n.commonEdit),
                                          ),
                                          PopupMenuItem<String>(
                                            value: 'delete',
                                            child: Text(
                                              l10n.commonDelete,
                                              style: TextStyle(
                                                color: scheme.error,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAccountDialog(
    BuildContext context, {
    AgentAccountItem? account,
  }) async {
    final provider = context.read<AgentsProvider>();
    await showAdaptiveFormPanel<void>(
      context,
      contentBuilder: (_) => Padding(
        padding: AppDesignTokens.cardPadding,
        child: ChangeNotifierProvider.value(
          value: provider,
          child: AIAgentAccountDialog(account: account),
        ),
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    AgentsProvider provider,
    AgentAccountItem item,
    String action,
  ) async {
    final l10n = context.l10n;

    if (action == 'models') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider<AgentsProvider>.value(
            value: provider,
            child: AiAccountModelsPage(
              accountId: item.id,
              accountName: item.name,
            ),
          ),
        ),
      );
      return;
    }

    if (action == 'edit') {
      await _showAccountDialog(context, account: item);
      return;
    }

    if (action == 'verify') {
      await provider.verifyAccount(
        AgentAccountVerifyReq(
          provider: item.provider,
          apiKey: item.apiKey,
          baseURL: item.baseUrl,
          apiType: item.apiType,
        ),
      );
      if (context.mounted) {
        await provider.filterAccounts(keyword: _searchController.text.trim());
      }
      return;
    }

    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.aiAgentsDeleteConfirm,
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      await provider.deleteAccount(item.id);
    }
  }
}
