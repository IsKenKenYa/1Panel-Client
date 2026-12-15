import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/shared/widgets/forms/raw_config_form.dart';

enum _RedirectRowAction { edit, sourceFile, toggle, delete }

/// Website redirect rules configuration page.
///
/// Mirrors upstream `website/config/basic/redirect`: each item is a
/// `NginxRedirectConfig` with `type` domain|path|404, `redirect` 301|302,
/// `domains` / `path` / `target` / `redirectRoot` / `keepPath`.
class WebsiteRedirectPage extends StatefulWidget {
  const WebsiteRedirectPage({
    super.key,
    required this.websiteId,
    required this.displayName,
    this.repository,
  });

  final int websiteId;
  final String displayName;

  /// 供测试注入；生产使用默认仓库。
  final WebsiteConfigRepository? repository;

  @override
  State<WebsiteRedirectPage> createState() => _WebsiteRedirectPageState();
}

class _WebsiteRedirectPageState extends State<WebsiteRedirectPage> {
  late final WebsiteConfigRepository _repo;
  List<Map<String, dynamic>> _rules = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? WebsiteConfigRepository();
    _loadRules();
  }

  Future<void> _loadRules() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final rules = await _repo.getRedirectRules(widget.websiteId);
      if (mounted) {
        setState(() {
          _rules = rules;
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

  String _ruleName(AppLocalizations l10n, Map<String, dynamic> rule) {
    final name = (rule['name']?.toString() ?? '').trim();
    if (name.isNotEmpty) {
      return name;
    }
    return _ruleSource(rule);
  }

  String _ruleSource(Map<String, dynamic> rule) {
    final type = rule['type']?.toString() ?? '';
    if (type == '404') {
      return '404';
    }
    if (type == 'path') {
      final path = (rule['path']?.toString() ?? '').trim();
      return path.isEmpty ? '-' : path;
    }
    final domains = rule['domains'];
    if (domains is List && domains.isNotEmpty) {
      return domains.map((item) => '$item').join(', ');
    }
    return '-';
  }

  String _ruleTarget(AppLocalizations l10n, Map<String, dynamic> rule) {
    if (rule['redirectRoot'] == true) {
      return l10n.hostRedirectRoot;
    }
    final target = (rule['target']?.toString() ?? '').trim();
    return target.isEmpty ? '-' : target;
  }

  String _ruleSubtitle(AppLocalizations l10n, Map<String, dynamic> rule) {
    final redirect = (rule['redirect']?.toString() ?? '').trim();
    final code = redirect.isEmpty ? '301' : redirect;
    return '${_ruleSource(rule)} -> ${_ruleTarget(l10n, rule)} ($code)';
  }

  Map<String, dynamic> _rulePayload(Map<String, dynamic> rule) {
    final domains = rule['domains'];
    return <String, dynamic>{
      'websiteID': widget.websiteId,
      'enable': rule['enable'] != false,
      'name': (rule['name']?.toString() ?? '').trim(),
      'type': rule['type']?.toString() ?? 'domain',
      'redirect': rule['redirect']?.toString() ?? '301',
      'keepPath': rule['keepPath'] == true,
      'path': rule['path']?.toString() ?? '',
      'target': rule['target']?.toString() ?? '',
      'domains': domains is List
          ? domains.map((item) => '$item').toList()
          : <String>[],
      'redirectRoot': rule['redirectRoot'] == true,
    };
  }

  Future<void> _openForm({Map<String, dynamic>? rule}) async {
    if (_isSaving) {
      return;
    }
    final request = await showAppDialog<Map<String, dynamic>>(
      context,
      builder: (_) => _RedirectFormDialog(
        websiteId: widget.websiteId,
        rule: rule,
      ),
    );
    if (request == null || !mounted) {
      return;
    }
    await _submit(request);
  }

  Future<void> _submit(Map<String, dynamic> request) async {
    setState(() => _isSaving = true);
    final l10n = context.l10n;
    final isEdit = request['operate'] == 'edit';
    try {
      await _repo.updateRedirectRules(request);
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(
        context,
        isEdit ? l10n.commonSaveSuccess : l10n.commonCreateSuccess,
      );
      await _loadRules();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.redirect',
        'save redirect rule failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostRedirectSaveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteRule(Map<String, dynamic> rule) async {
    final l10n = context.l10n;
    final name = _ruleName(l10n, rule);
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.hostRedirectDeleteConfirmTitle,
      message: l10n.hostRedirectDeleteConfirmMessage.replaceAll('{0}', name),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _repo.updateRedirectRules(<String, dynamic>{
        ..._rulePayload(rule),
        'operate': 'delete',
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.hostRedirectDeleted);
      await _loadRules();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.redirect',
        'delete redirect rule failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostRedirectDeleteFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _toggleRule(Map<String, dynamic> rule) async {
    final l10n = context.l10n;
    final name = _ruleName(l10n, rule);
    final enabled = rule['enable'] != false;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: enabled
          ? l10n.hostRedirectDisableConfirmTitle
          : l10n.hostRedirectEnableConfirmTitle,
      message: (enabled
              ? l10n.hostRedirectDisableConfirmMessage
              : l10n.hostRedirectEnableConfirmMessage)
          .replaceAll('{0}', name),
      confirmLabel: enabled ? l10n.hostRedirectDisable : l10n.commonEnable,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _repo.updateRedirectRules(<String, dynamic>{
        ..._rulePayload(rule),
        'operate': enabled ? 'disable' : 'enable',
        'enable': !enabled,
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.hostRedirectStatusUpdated);
      await _loadRules();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.redirect',
        'toggle redirect rule failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostRedirectStatusFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _editSourceFile(Map<String, dynamic> rule) async {
    final l10n = context.l10n;
    final name = _ruleName(l10n, rule);
    final content = rule['content']?.toString() ?? '';
    if (content.trim().isEmpty) {
      SnackBarUtils.showError(context, l10n.hostRedirectFileEmpty);
      return;
    }
    final result = await showAdaptiveFormPanel<String>(
      context,
      builder: (_) => RawConfigForm(
        title: '${l10n.websiteSourceFileLabel} - $name',
        initial: content,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _repo.updateRedirectFile(<String, dynamic>{
        'websiteID': widget.websiteId,
        'name': name,
        'content': result,
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      await _loadRules();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.redirect',
        'save redirect source file failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostRedirectSaveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text('${widget.displayName} - ${l10n.websiteRedirectTitle}'),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _isSaving ? null : _loadRules,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'website_redirect_create_fab',
        onPressed: _isSaving ? null : () => _openForm(),
        icon: const Icon(Icons.add_outlined),
        label: Text(l10n.hostRedirectAdd),
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: AsyncStatePageBodyWidget(
          isLoading: _isLoading,
          errorMessage: _error,
          onRetry: _loadRules,
          child: _rules.isEmpty
              ? ModuleEmptyStateWidget(
                  icon: Icons.alt_route_outlined,
                  title: l10n.websiteRedirectEmpty,
                )
              : ListView.separated(
                  padding: AppDesignTokens.pagePadding +
                      shellListBottomPadding(context),
                  itemCount: _rules.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDesignTokens.listCardGap),
                  itemBuilder: (context, index) =>
                      _buildRuleCard(context, _rules[index]),
                ),
        ),
      ),
    );
  }

  Widget _buildRuleCard(BuildContext context, Map<String, dynamic> rule) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final name = _ruleName(l10n, rule);
    final enabled = rule['enable'] != false;
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.alt_route_outlined,
        color: AppDesignTokens.accentCyan,
      ),
      title: name,
      subtitle: Text(
        _ruleSubtitle(l10n, rule),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: PopupMenuButton<_RedirectRowAction>(
        tooltip: l10n.commonActionsMenu(name),
        onSelected: (action) {
          switch (action) {
            case _RedirectRowAction.edit:
              _openForm(rule: rule);
            case _RedirectRowAction.sourceFile:
              _editSourceFile(rule);
            case _RedirectRowAction.toggle:
              _toggleRule(rule);
            case _RedirectRowAction.delete:
              _deleteRule(rule);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _RedirectRowAction.edit,
            enabled: enabled,
            child: Text(l10n.commonEdit),
          ),
          PopupMenuItem(
            value: _RedirectRowAction.sourceFile,
            enabled: enabled,
            child: Text(l10n.websiteSourceFileLabel),
          ),
          PopupMenuItem(
            value: _RedirectRowAction.toggle,
            child: Text(enabled ? l10n.hostRedirectDisable : l10n.commonEnable),
          ),
          PopupMenuItem(
            value: _RedirectRowAction.delete,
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

/// 重定向规则表单：与上游 `redirect/create` 一致，名称与类型在编辑时固定，
/// 404 类型自动使用 `404` 作为名称并开放站点根路径重定向开关。
class _RedirectFormDialog extends StatefulWidget {
  const _RedirectFormDialog({required this.websiteId, this.rule});

  final int websiteId;
  final Map<String, dynamic>? rule;

  @override
  State<_RedirectFormDialog> createState() => _RedirectFormDialogState();
}

class _RedirectFormDialogState extends State<_RedirectFormDialog> {
  final _nameController = TextEditingController();
  final _pathController = TextEditingController();
  final _domainsController = TextEditingController();
  final _targetController = TextEditingController();

  String _type = 'domain';
  String _redirect = '301';
  bool _keepPath = true;
  bool _redirectRoot = false;
  String? _nameError;
  String? _pathError;
  String? _domainsError;
  String? _targetError;

  bool get _isEdit => widget.rule != null;

  @override
  void initState() {
    super.initState();
    final rule = widget.rule;
    if (rule != null) {
      _type = rule['type']?.toString() ?? 'domain';
      _redirect = (rule['redirect']?.toString() ?? '301').isEmpty
          ? '301'
          : rule['redirect'].toString();
      _keepPath = rule['keepPath'] == true;
      _redirectRoot = rule['redirectRoot'] == true;
      _nameController.text = rule['name']?.toString() ?? '';
      _pathController.text = rule['path']?.toString() ?? '';
      _targetController.text = rule['target']?.toString() ?? '';
      final domains = rule['domains'];
      if (domains is List) {
        _domainsController.text = domains.map((item) => '$item').join('\n');
      }
    } else {
      _targetController.text = 'http://';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pathController.dispose();
    _domainsController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  void _onTypeChanged(String? value) {
    if (value == null || value == _type) {
      return;
    }
    setState(() {
      _type = value;
      _nameError = null;
      _pathError = null;
      _domainsError = null;
      if (value == '404') {
        _nameController.text = '404';
        _keepPath = false;
      } else {
        if (_nameController.text.trim() == '404') {
          _nameController.text = '';
        }
        _redirectRoot = false;
      }
    });
  }

  void _submit(AppLocalizations l10n) {
    final name = _type == '404' ? '404' : _nameController.text.trim();
    final path = _pathController.text.trim();
    final target = _targetController.text.trim();
    final domains = _domainsController.text
        .split('\n')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);

    setState(() {
      _nameError = name.isEmpty ? l10n.hostRedirectNameRequired : null;
      _pathError =
          _type == 'path' && path.isEmpty ? l10n.hostRedirectPathRequired : null;
      _domainsError = _type == 'domain' && domains.isEmpty
          ? l10n.hostRedirectDomainsRequired
          : null;
      _targetError =
          target.isEmpty ? l10n.hostRedirectTargetRequired : null;
    });
    if (_nameError != null ||
        _pathError != null ||
        _domainsError != null ||
        _targetError != null) {
      return;
    }

    final request = <String, dynamic>{
      'websiteID': widget.websiteId,
      'operate': _isEdit ? 'edit' : 'create',
      'enable': widget.rule?['enable'] != false,
      'name': name,
      'type': _type,
      'redirect': _redirect,
      'keepPath': _type == '404' ? false : _keepPath,
      'target': target,
      if (_type == 'domain') 'domains': domains,
      if (_type == 'path') 'path': path,
      if (_type == '404') 'redirectRoot': _redirectRoot,
    };
    Navigator.of(context).pop(request);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nameEnabled = !_isEdit && _type != '404';
    return AppFormDialog(
      title: _isEdit ? l10n.hostRedirectEditTitle : l10n.hostRedirectAdd,
      onConfirm: () async => _submit(l10n),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
              TextField(
                controller: _nameController,
                enabled: nameEnabled,
                decoration: InputDecoration(
                  labelText: l10n.commonName,
                  errorText: _nameError,
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: InputDecoration(labelText: l10n.commonType),
                items: <DropdownMenuItem<String>>[
                  DropdownMenuItem(
                    value: 'domain',
                    child: Text(l10n.hostRedirectTypeDomain),
                  ),
                  DropdownMenuItem(
                    value: 'path',
                    child: Text(l10n.hostRedirectTypePath),
                  ),
                  const DropdownMenuItem(value: '404', child: Text('404')),
                ],
                onChanged: _isEdit
                    ? null
                    : _onTypeChanged,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              DropdownButtonFormField<String>(
                initialValue: _redirect,
                decoration: InputDecoration(
                  labelText: l10n.hostRedirectWay,
                  helperText: l10n.hostRedirectWayHelper,
                ),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: '301', child: Text('301')),
                  DropdownMenuItem(value: '302', child: Text('302')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _redirect = value);
                  }
                },
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              if (_type == 'domain')
                TextField(
                  controller: _domainsController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: l10n.hostRedirectDomains,
                    helperText: l10n.hostRedirectDomainsHelper,
                    hintText: l10n.hostRedirectDomainsPlaceholder,
                    errorText: _domainsError,
                  ),
                ),
              if (_type == 'path')
                TextField(
                  controller: _pathController,
                  decoration: InputDecoration(
                    labelText: l10n.commonPath,
                    errorText: _pathError,
                  ),
                ),
              if (_type == '404')
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.hostRedirectRoot),
                  value: _redirectRoot,
                  onChanged: (value) =>
                      setState(() => _redirectRoot = value),
                ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextField(
                controller: _targetController,
                decoration: InputDecoration(
                  labelText: l10n.hostRedirectTarget,
                  errorText: _targetError,
                ),
              ),
              if (_type != '404')
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.hostRedirectKeepPath),
                  subtitle: Text(l10n.hostRedirectKeepPathHelper),
                  value: _keepPath,
                  onChanged: (value) => setState(() => _keepPath = value),
                ),
        ],
      ),
    );
  }
}
