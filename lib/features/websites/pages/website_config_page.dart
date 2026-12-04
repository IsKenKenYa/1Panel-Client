import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/snackbar_utils.dart';
import '../../../data/models/openresty_models.dart';
import '../../../data/models/runtime_models.dart';
import '../../../data/models/website_models.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import '../providers/website_config_provider.dart';
import '../widgets/website_composer_form.dart';
import '../widgets/website_common_widgets.dart';

class WebsiteConfigPage extends StatelessWidget {
  final int websiteId;
  final String? displayName;
  final WebsiteConfigProvider? provider;

  const WebsiteConfigPage({
    super.key,
    required this.websiteId,
    this.displayName,
    this.provider,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          (provider ?? WebsiteConfigProvider(websiteId: websiteId))..loadAll(),
      child: _WebsiteConfigBody(title: displayName),
    );
  }
}

class _WebsiteConfigBody extends StatefulWidget {
  final String? title;

  const _WebsiteConfigBody({this.title});

  @override
  State<_WebsiteConfigBody> createState() => _WebsiteConfigBodyState();
}

class _WebsiteConfigBodyState extends State<_WebsiteConfigBody> {
  final TextEditingController _configController = TextEditingController();

  @override
  void dispose() {
    _configController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<WebsiteConfigProvider>(
      builder: (context, provider, _) {
        final title = widget.title == null
            ? l10n.websitesConfigPageTitle
            : '${l10n.websitesConfigPageTitle} · ${widget.title}';

        if (provider.isLoading && provider.nginxConfigFile == null) {
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(title: Text(title)),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (provider.error != null && provider.nginxConfigFile == null) {
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(title: Text(title)),
            body: WebsiteErrorSection(
              message: provider.error!,
              onRetry: provider.loadAll,
            ),
          );
        }

        final configContent = provider.nginxConfigFile?.content ?? '';
        // Only overwrite the controller if user hasn't made local edits,
        // to avoid losing unsaved changes during widget rebuilds.
        if (_configController.text.isEmpty ||
            _configController.text == configContent) {
          _configController.text = configContent;
        }

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            title: Text(title),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_outlined),
                onPressed: provider.loadAll,
                tooltip: l10n.commonRefresh,
              ),
              PopupMenuButton<String>(
                tooltip: l10n.websitesComposerTitle,
                icon: const Icon(Icons.terminal_outlined),
                onSelected: (value) {
                  if (value == 'composer') {
                    _runComposer(context, provider);
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'composer',
                    child: Text(l10n.websitesComposerTitle),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: AppDesignTokens.cardPadding,
            children: [
              _ConfigEditorCard(
                controller: _configController,
                onReload: provider.loadConfigFile,
                onSave: () => provider.saveConfigFile(_configController.text),
              ),
              const SizedBox(height: 12),
              _ScopeCard(
                scope: provider.scope,
                response: provider.scopeResponse,
                onScopeChanged: (key) => provider.loadScope(key),
                onEdit: (params) => provider.updateScope(params),
              ),
              const SizedBox(height: 12),
              _PhpVersionCard(
                currentRuntimeName: provider.website?.runtimeName,
                selectedRuntimeId: provider.selectedRuntimeId,
                runtimes: provider.phpRuntimes,
                onRuntimeChanged: provider.setSelectedRuntimeId,
                isUpdating: provider.isUpdatingPhpVersion,
                onUpdate: () async {
                  final success = await provider.updatePhpVersion();
                  if (!context.mounted) return;
                  if (success) {
                    SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
                  } else {
                    SnackBarUtils.showError(context, l10n.commonSaveFailed);
                  }
                },
              ),
              const SizedBox(height: 12),
              _CrossSiteCard(
                enabled: provider.website?.openBaseDir == true,
                isUpdating: provider.isUpdatingCrossSite,
                onChanged: (value) async {
                  final success = await provider.toggleCrossSite(value);
                  if (!context.mounted) return;
                  if (success) {
                    SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
                  } else {
                    SnackBarUtils.showError(
                      context,
                      provider.error ?? l10n.commonSaveFailed,
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ConfigEditorCard extends StatelessWidget {
  final TextEditingController controller;
  final Future<void> Function() onReload;
  final Future<void> Function() onSave;

  const _ConfigEditorCard({
    required this.controller,
    required this.onReload,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: AppDesignTokens.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.websitesConfigEditorTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: onReload,
                  icon: const Icon(Icons.refresh_outlined),
                  label: Text(l10n.commonRefresh),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: onSave,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(l10n.commonSave),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              minLines: 12,
              maxLines: 18,
              decoration: InputDecoration(
                hintText: l10n.websitesConfigHint,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScopeCard extends StatelessWidget {
  final NginxKey scope;
  final WebsiteNginxScopeResponse? response;
  final ValueChanged<NginxKey> onScopeChanged;
  final Future<void> Function(List<WebsiteNginxParam> params) onEdit;

  const _ScopeCard({
    required this.scope,
    required this.response,
    required this.onScopeChanged,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final params = response?.params ?? const [];

    return Card(
      child: Padding(
        padding: AppDesignTokens.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.websitesConfigScopeTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<NginxKey>(
              initialValue: scope,
              decoration: InputDecoration(
                labelText: l10n.websitesConfigScopeLabel,
                border: const OutlineInputBorder(),
              ),
              items: NginxKey.values
                  .map(
                    (key) =>
                        DropdownMenuItem(value: key, child: Text(key.value)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  onScopeChanged(value);
                }
              },
            ),
            const SizedBox(height: 12),
            if (params.isEmpty)
              Text(l10n.websitesConfigScopeEmpty)
            else
              Column(
                children: params.map((param) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                param.name ?? '-',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: param.params
                                    .map((item) => Chip(label: Text(item)))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              _showEditDialog(context, param, params),
                          child: Text(l10n.commonEdit),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    WebsiteNginxParam param,
    List<WebsiteNginxParam> allParams,
  ) async {
    final l10n = context.l10n;
    final input = await showAppTextInputDialog(
      context,
      title: l10n.websitesConfigScopeEditTitle(param.name ?? '-'),
      initialValue: param.params.join(','),
      labelText: l10n.websitesConfigScopeValuesLabel,
      hintText: l10n.websitesConfigScopeValuesHint,
      allowEmpty: true,
      autofocus: false,
      confirmLabel: l10n.commonSave,
    );
    if (input == null) return;
    final values = input
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final updated = param.copyWith(params: values);
    final next = allParams
        .map((item) => item.name == updated.name ? updated : item)
        .toList();
    await onEdit(next);
  }
}

class _PhpVersionCard extends StatelessWidget {
  final String? currentRuntimeName;
  final int? selectedRuntimeId;
  final List<RuntimeInfo> runtimes;
  final ValueChanged<int?> onRuntimeChanged;
  final bool isUpdating;
  final Future<void> Function() onUpdate;

  const _PhpVersionCard({
    required this.currentRuntimeName,
    required this.selectedRuntimeId,
    required this.runtimes,
    required this.onRuntimeChanged,
    required this.isUpdating,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: AppDesignTokens.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.websitesPhpVersionTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              '${l10n.websitesRuntimeLabel}: ${currentRuntimeName ?? '-'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              key: ValueKey<int?>(selectedRuntimeId),
              initialValue: selectedRuntimeId,
              decoration: InputDecoration(
                labelText: l10n.websitesPhpRuntimeIdLabel,
                hintText: l10n.websitesPhpRuntimeIdHint,
                border: const OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('-')),
                ...runtimes.map(
                  (runtime) => DropdownMenuItem<int?>(
                    value: runtime.id,
                    child: Text(runtime.name ?? '${runtime.id ?? '-'}'),
                  ),
                ),
              ],
              onChanged: onRuntimeChanged,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: isUpdating ? null : onUpdate,
              icon: const Icon(Icons.save_outlined),
              label: isUpdating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.commonSave),
            ),
          ],
        ),
      ),
    );
  }
}

class _CrossSiteCard extends StatelessWidget {
  const _CrossSiteCard({
    required this.enabled,
    required this.isUpdating,
    required this.onChanged,
  });

  final bool enabled;
  final bool isUpdating;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SectionCard(
      title: l10n.websitesCrossSiteProtection,
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.websitesCrossSiteProtection),
        value: enabled,
        onChanged: isUpdating ? null : onChanged,
      ),
    );
  }
}

Future<void> _runComposer(
  BuildContext context,
  WebsiteConfigProvider provider,
) async {
  final l10n = context.l10n;
  final result = await showAdaptiveFormPanel<
      ({String command, String dir, String user, String extCommand})>(
    context,
    builder: (_) => const WebsiteComposerForm(),
  );
  if (result == null || !context.mounted) return;
  if (result.dir.isEmpty) {
    SnackBarUtils.showError(context, l10n.websitesComposerDir);
    return;
  }
  final ok = await provider.executeComposer(
    command: result.command,
    dir: result.dir,
    user: result.user,
    extCommand: result.extCommand.isEmpty ? null : result.extCommand,
  );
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
