import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/compose_template_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/compose_template_dialog.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/orchestration_resource_page_body.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// 编排模版管理页。
/// 对齐 1Panel 前端 `container/template/index.vue`：模版列表 + 创建/编辑/删除。
class ComposeTemplatePage extends StatefulWidget {
  const ComposeTemplatePage({super.key});

  @override
  State<ComposeTemplatePage> createState() => _ComposeTemplatePageState();
}

class _ComposeTemplatePageState extends State<ComposeTemplatePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ComposeTemplateProvider>().loadTemplates();
    });
  }

  Future<void> _editTemplate({ContainerTemplate? template}) async {
    final request =
        await showComposeTemplateEditDialog(context, template: template);
    if (request == null || !mounted) return;
    final provider = context.read<ComposeTemplateProvider>();
    final ok = template == null
        ? await provider.createTemplate(request)
        : await provider.updateTemplate(request);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(
          context, template == null ? context.l10n.commonCreateSuccess : context.l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(
          context, ErrorMessageUtils.truncateForToast(provider.error ?? context.l10n.commonUnknownError));
    }
  }

  Future<void> _deleteTemplate(ContainerTemplate template) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.composeTemplateDeleteConfirm(template.name),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    final provider = context.read<ComposeTemplateProvider>();
    final ok = await provider.deleteTemplates([template.id]);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
    } else {
      SnackBarUtils.showError(
          context, ErrorMessageUtils.truncateForToast(provider.error ?? context.l10n.commonUnknownError));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Selector<ComposeTemplateProvider,
        (List<ContainerTemplate>, bool, String?)>(
      selector: (_, provider) =>
          (provider.templates, provider.isLoading, provider.error),
      builder: (context, slice, child) {
        final (templates, isLoading, error) = slice;
        final provider = context.read<ComposeTemplateProvider>();
        return OrchestrationResourcePageBody<ContainerTemplate>(
          items: templates,
          error: error,
          isLoading: isLoading,
          onRefresh: provider.loadTemplates,
          emptyMessage: l10n.composeTemplateEmpty,
          itemKey: (template) => 'compose-template:${template.id}',
          itemBuilder: (template) => _buildTemplateCard(
            context,
            template,
            l10n,
          ),
        );
      },
    );
  }

  /// 编排模版条目卡：图标徽标 + 模版名 + 描述与内容摘要 + 行内动作菜单。
  Widget _buildTemplateCard(
    BuildContext context,
    ContainerTemplate template,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return AppCard(
      leading: const SectionEntryIconBadge(icon: Icons.description_outlined),
      title: template.name,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (template.description.isNotEmpty)
            Text(
              template.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          if (template.content.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              template.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
      trailing: PopupMenuButton<String>(
        tooltip: l10n.commonActionsMenu(template.name),
        onSelected: (value) {
          if (value == 'edit') {
            _editTemplate(template: template);
          }
          if (value == 'delete') {
            _deleteTemplate(template);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'edit',
            child: Text(l10n.commonEdit),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Text(
              l10n.commonDelete,
              style: TextStyle(color: colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}
