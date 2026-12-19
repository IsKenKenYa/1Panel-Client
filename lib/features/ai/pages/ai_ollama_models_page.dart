import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai_models.dart';
import 'package:onepanel_client/data/repositories/ai_repository.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// Ollama model management page (deep).
/// Mirrors frontend's ai/model/ollama page: list/load/delete/sync models.
class AiOllamaModelsPage extends StatefulWidget {
  const AiOllamaModelsPage({super.key});

  @override
  State<AiOllamaModelsPage> createState() => _AiOllamaModelsPageState();
}

class _AiOllamaModelsPageState extends State<AiOllamaModelsPage> {
  final AIRepository _repo = AIRepository();
  List<OllamaModel> _models = [];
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
      final result = await _repo.searchOllamaModels(page: 1, pageSize: 100);
      if (mounted) {
        setState(() {
          _models = result.items;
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

  Future<void> _deleteModel(int id) async {
    try {
      await _repo.deleteOllamaModel(ids: [id]);
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, context.l10n.commonDeleted);
      _load();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.commonDeleteFailed);
      }
    }
  }

  Future<void> _loadModel(String name) async {
    try {
      await _repo.loadOllamaModel(name: name, taskID: '');
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, context.l10n.aiOllamaLoading);
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.aiOllamaLoadFailed);
      }
    }
  }

  Future<void> _editDescription(OllamaModel model) async {
    final l10n = context.l10n;
    final modelId = model.id ?? 0;
    if (modelId <= 0) return;
    final nextDesc = await showAppTextInputDialog(
      context,
      title: l10n.aiOllamaDescriptionEdit,
      labelText: l10n.aiOllamaDescriptionLabel,
      initialValue: model.description ?? '',
      maxLines: 3,
      allowEmpty: true,
    );
    if (nextDesc == null || !mounted) return;
    final trimmed = nextDesc.trim();
    if (trimmed.length > 256) {
      SnackBarUtils.showError(context, l10n.aiOllamaDescriptionTooLong);
      return;
    }
    try {
      final api = await _repo.getApi();
      await api.updateOllamaModelDescription(
        OllamaModelDescriptionUpdateReq(
          id: modelId,
          description: trimmed,
        ),
      );
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      await _load();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, ErrorMessageUtils.userFacingMessage(e));
      }
    }
  }

  Future<void> _syncModels() async {
    await _load();
    if (!mounted) return;
    if (_error == null) {
      SnackBarUtils.showSuccess(context, context.l10n.aiOllamaSynced);
    } else {
      SnackBarUtils.showError(context, context.l10n.aiOllamaSyncFailed);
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
        title: Text(l10n.aiOllamaTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: _syncModels,
            tooltip: l10n.aiOllamaSync,
          ),
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _load,
          ),
        ],
      ),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        isEmpty: _models.isEmpty,
        errorMessage: _error,
        onRetry: _load,
        emptyIcon: Icons.memory_outlined,
        emptyTitle: l10n.aiOllamaEmpty,
        child: RefreshIndicator(
          onRefresh: _load,
          child: AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: ListView.separated(
              padding: AppDesignTokens.scrollPagePadding(context),
              itemCount: _models.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppDesignTokens.spacingMd),
              itemBuilder: (context, index) {
                final m = _models[index];
                return AppCard(
                  leading: const SectionEntryIconBadge(
                    icon: Icons.smart_toy_outlined,
                    color: AppDesignTokens.accentIndigo,
                  ),
                  title: m.name ?? 'Unknown',
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.aiOllamaSizeWith(m.size ?? 'N/A')} · '
                        '${l10n.aiOllamaModified}: ${m.modified ?? 'N/A'}',
                      ),
                      if ((m.description ?? '').trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            m.description!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_note_outlined),
                        tooltip: l10n.aiOllamaDescriptionEdit,
                        onPressed: () => _editDescription(m),
                      ),
                      IconButton(
                        icon: const Icon(Icons.download_for_offline_outlined),
                        tooltip: l10n.commonLoad,
                        onPressed: () => _loadModel(m.name ?? ''),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: scheme.error),
                        tooltip: l10n.commonDelete,
                        onPressed: () => _deleteModel(m.id ?? 0),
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
