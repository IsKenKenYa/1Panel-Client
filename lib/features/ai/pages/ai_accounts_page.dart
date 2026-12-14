import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai/agent_account_models.dart';
import 'package:onepanel_client/data/repositories/ai_repository.dart';
import 'package:onepanel_client/features/ai/pages/ai_account_models_page.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// AI model accounts management page.
/// Mirrors frontend's ai/model page: list/create/update/delete AI accounts
/// and their model pools.
class AiAccountsPage extends StatefulWidget {
  const AiAccountsPage({super.key});

  @override
  State<AiAccountsPage> createState() => _AiAccountsPageState();
}

class _AiAccountsPageState extends State<AiAccountsPage> {
  final AIRepository _repo = AIRepository();
  List<Map<String, dynamic>> _accounts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final api = await _repo.getApi();
      final response = await api.pageAgentAccounts(const AgentAccountSearch());
      final data = response.data;
      if (mounted) {
        setState(() {
          _accounts = (data?.items ?? const [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          _isLoading = false;
        });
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

  Future<void> _deleteAccount(int id) async {
    try {
      final api = await _repo.getApi();
      await api.deleteAgentAccount(AgentAccountDeleteReq(id: id));
      if (mounted) SnackBarUtils.showSuccess(context, context.l10n.commonDeleted);
      _load();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.commonDeleteFailed);
      }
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
        title: Text(l10n.aiAccountsTitle),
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
        isEmpty: _accounts.isEmpty,
        errorMessage: _error,
        onRetry: _load,
        emptyIcon: Icons.key_outlined,
        emptyTitle: l10n.aiAccountsEmpty,
        child: RefreshIndicator(
          onRefresh: _load,
          child: AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: ListView.separated(
              padding: AppDesignTokens.scrollPagePadding(context),
              itemCount: _accounts.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppDesignTokens.spacingMd),
              itemBuilder: (context, index) {
                final account = _accounts[index];
                return AppCard(
                  leading: const SectionEntryIconBadge(
                    icon: Icons.vpn_key_outlined,
                    color: AppDesignTokens.accentPurple,
                  ),
                  title: account['name']?.toString() ?? '',
                  subtitle: Text(
                    'Type: ${account['type'] ?? 'N/A'} · '
                    'Models: ${account['modelCount'] ?? 0}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.memory_outlined),
                        tooltip: l10n.aiAccountModelsTitle,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AiAccountModelsPage(
                              accountId: account['id'] as int,
                              accountName:
                                  account['name']?.toString() ?? '',
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: scheme.error),
                        tooltip: l10n.commonDelete,
                        onPressed: () => _deleteAccount(account['id'] as int),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
