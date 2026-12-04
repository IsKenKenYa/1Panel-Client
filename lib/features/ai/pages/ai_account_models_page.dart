import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai/agent_account_model_pool_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// 账户模型池管理页：列出账户下的模型，支持新增、编辑与删除。
class AiAccountModelsPage extends StatefulWidget {
  const AiAccountModelsPage({
    required this.accountId,
    required this.accountName,
    super.key,
  });

  final int accountId;
  final String accountName;

  @override
  State<AiAccountModelsPage> createState() => _AiAccountModelsPageState();
}

class _AiAccountModelsPageState extends State<AiAccountModelsPage> {
  List<AgentAccountModel> _models = const <AgentAccountModel>[];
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
      final models = await context
          .read<AgentsProvider>()
          .fetchAccountModels(widget.accountId);
      if (!mounted) return;
      setState(() {
        _models = models;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = ErrorMessageUtils.userFacingMessage(error);
        _isLoading = false;
      });
    }
  }

  Future<void> _create() async {
    final model = await _showForm();
    if (model == null || !mounted) return;
    final ok = await context
        .read<AgentsProvider>()
        .createAccountModel(widget.accountId, model);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
      await _load();
    } else {
      SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    }
  }

  Future<void> _edit(AgentAccountModel model) async {
    final updated = await _showForm(initial: model);
    if (updated == null || !mounted) return;
    final ok = await context
        .read<AgentsProvider>()
        .updateAccountModel(widget.accountId, updated);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
      await _load();
    } else {
      SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    }
  }

  Future<void> _delete(AgentAccountModel model) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.aiAccountModelsDeleteConfirm,
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await context
        .read<AgentsProvider>()
        .deleteAccountModel(widget.accountId, model.recordId);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
      await _load();
    } else {
      SnackBarUtils.showError(context, l10n.commonDeleteFailed);
    }
  }

  Future<AgentAccountModel?> _showForm({AgentAccountModel? initial}) async {
    final l10n = context.l10n;
    final form = GlobalKey<FormState>();
    var id = initial?.id ?? '';
    var name = initial?.name ?? '';
    var contextWindow = initial?.contextWindow.toString() ?? '0';
    var maxTokens = initial?.maxTokens.toString() ?? '0';
    var reasoning = initial?.reasoning ?? false;
    var input = initial?.input.join(',') ?? '';
    return showAdaptiveFormPanel<AgentAccountModel>(
      context,
      builder: (dialogContext) => AppFormPanel(
        title: initial == null
            ? l10n.aiAccountModelsAdd
            : l10n.aiAccountModelsEdit,
        confirmLabel: l10n.commonSave,
        onConfirm: () async {
          if (form.currentState!.validate()) {
            Navigator.of(dialogContext).pop(
              AgentAccountModel(
                recordId: initial?.recordId ?? 0,
                id: id.trim(),
                name: name.trim(),
                contextWindow: int.tryParse(contextWindow.trim()) ?? 0,
                maxTokens: int.tryParse(maxTokens.trim()) ?? 0,
                reasoning: reasoning,
                input: input
                    .split(',')
                    .map((item) => item.trim())
                    .where((item) => item.isNotEmpty)
                    .toList(growable: false),
              ),
            );
          }
        },
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                initialValue: id,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.aiAccountModelFieldId,
                ),
                onChanged: (value) => id = value,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? l10n.aiAccountModelFieldRequired
                        : null,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: name,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.aiAccountModelFieldName,
                ),
                onChanged: (value) => name = value,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? l10n.aiAccountModelFieldRequired
                        : null,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: contextWindow,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.aiAccountModelFieldContextWindow,
                ),
                onChanged: (value) => contextWindow = value,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: maxTokens,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.aiAccountModelFieldMaxTokens,
                ),
                onChanged: (value) => maxTokens = value,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: input,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.aiAccountModelFieldInput,
                ),
                onChanged: (value) => input = value,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              FormField<bool>(
                initialValue: reasoning,
                builder: (field) => InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.aiAccountModelFieldReasoning,
                  ),
                  child: Switch(
                    value: reasoning,
                    onChanged: (value) {
                      reasoning = value;
                      field.didChange(value);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text('${l10n.aiAccountModelsTitle} · ${widget.accountName}'),
        actions: [
          IconButton(
            tooltip: l10n.aiAccountModelsAdd,
            icon: const Icon(Icons.add_outlined),
            onPressed: _create,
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
        emptyTitle: l10n.aiAccountModelsEmpty,
        child: AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          child: ListView.separated(
            padding: AppDesignTokens.scrollPagePadding(context),
            itemCount: _models.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AppDesignTokens.spacingMd),
            itemBuilder: (context, index) {
              final model = _models[index];
              return AppCard(
                leading: const SectionEntryIconBadge(
                  icon: Icons.memory_outlined,
                  color: AppDesignTokens.accentBlue,
                ),
                title: model.name.isEmpty ? model.id : model.name,
                subtitle: Text(
                  '${model.id} · ${model.contextWindow} / ${model.maxTokens}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: l10n.commonEdit,
                      onPressed: () => _edit(model),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: scheme.error),
                      tooltip: l10n.commonDelete,
                      onPressed: () => _delete(model),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
