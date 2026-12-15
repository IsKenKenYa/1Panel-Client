import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

import '../providers/website_routing_rules_provider.dart';

/// 自定义伪静态的保存与删除入口。
class WebsiteRoutingRulesCustomActions {
  const WebsiteRoutingRulesCustomActions._();

  static Future<void> save(
    BuildContext context,
    WebsiteRoutingRulesProvider provider,
  ) async {
    final l10n = context.l10n;
    final result = await showAdaptiveFormPanel<({String name, String content})>(
      context,
      builder: (_) => _CustomRewriteForm(
        title: l10n.websitesCustomRewriteSave,
        initialContent: provider.rewriteContent,
      ),
    );
    if (result == null || !context.mounted) return;
    final ok = await provider.createCustomRewrite(
      name: result.name,
      content: result.content,
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(
        context,
        provider.error ?? l10n.commonOperationFailed,
      );
    }
  }

  static Future<void> delete(
    BuildContext context,
    WebsiteRoutingRulesProvider provider,
  ) async {
    final l10n = context.l10n;
    await provider.loadCustomRewrites();
    if (!context.mounted) return;
    final names = provider.customRewriteNames;
    if (names.isEmpty) {
      SnackBarUtils.showError(context, l10n.commonOperationFailed);
      return;
    }
    final selected = await showAppSelectionDialog<String>(
      context,
      title: l10n.websitesCustomRewriteDelete,
      builder: (dialogContext) => ListView(
        shrinkWrap: true,
        children: <Widget>[
          for (final name in names)
            ListTile(
              title: Text(name),
              onTap: () => Navigator.of(dialogContext).pop(name),
            ),
        ],
      ),
    );
    if (selected == null || !context.mounted) return;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.websitesCustomRewriteDelete,
      message: selected,
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await provider.deleteCustomRewrite(selected);
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonOperationSuccess);
    } else {
      SnackBarUtils.showError(
        context,
        provider.error ?? l10n.commonOperationFailed,
      );
    }
  }
}

class _CustomRewriteForm extends StatefulWidget {
  const _CustomRewriteForm({
    required this.title,
    required this.initialContent,
  });

  final String title;
  final String initialContent;

  @override
  State<_CustomRewriteForm> createState() => _CustomRewriteFormState();
}

class _CustomRewriteFormState extends State<_CustomRewriteForm> {
  final TextEditingController _nameController = TextEditingController();
  late final TextEditingController _contentController =
      TextEditingController(text: widget.initialContent);

  @override
  void dispose() {
    _nameController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormPanel(
      title: widget.title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _nameController,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'name'),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _contentController,
            maxLines: 8,
            minLines: 5,
            decoration: const InputDecoration(labelText: 'content'),
          ),
        ],
      ),
      onConfirm: () async => Navigator.of(context).pop(
        (
          name: _nameController.text.trim(),
          content: _contentController.text,
        ),
      ),
    );
  }
}
