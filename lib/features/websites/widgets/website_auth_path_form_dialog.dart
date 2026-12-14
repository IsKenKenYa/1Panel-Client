import 'dart:math';

import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// 弹出一个路径认证规则表单；返回创建或更新请求体，取消返回 null。
///
/// [existing] 非空时进入编辑模式，名称与路径固定，用户名、密码与备注可调整。
Future<Map<String, dynamic>?> showWebsiteAuthPathFormDialog(
  BuildContext context, {
  required int websiteId,
  Map<String, dynamic>? existing,
}) {
  return showAppDialog<Map<String, dynamic>>(
    context,
    builder: (_) => _AuthPathFormDialog(
      websiteId: websiteId,
      existing: existing,
    ),
  );
}

class _AuthPathFormDialog extends StatefulWidget {
  const _AuthPathFormDialog({required this.websiteId, this.existing});

  final int websiteId;
  final Map<String, dynamic>? existing;

  @override
  State<_AuthPathFormDialog> createState() => _AuthPathFormDialogState();
}

class _AuthPathFormDialogState extends State<_AuthPathFormDialog> {
  static const String _randomChars =
      'ABCDEFGHJKMNPQRSTWXYZabcdefhijkmnprstwxyz2345678';
  static final RegExp _passwordPattern =
      RegExp(r'^[a-zA-Z0-9_\-\.@$!%*?&]{1,72}$');

  final _nameController = TextEditingController();
  final _pathController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _remarkController = TextEditingController();

  String? _nameError;
  String? _pathError;
  String? _usernameError;
  String? _passwordError;
  bool _obscurePassword = true;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing['name']?.toString() ?? '';
      _pathController.text = existing['path']?.toString() ?? '';
      _usernameController.text = existing['username']?.toString() ?? '';
      _remarkController.text = existing['remark']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pathController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _remarkController.dispose();
    super.dispose();
  }

  String _randomPassword([int length = 16]) {
    final random = Random.secure();
    return List<String>.generate(
      length,
      (_) => _randomChars[random.nextInt(_randomChars.length)],
    ).join();
  }

  void _submit(AppLocalizations l10n) {
    final name = _nameController.text.trim();
    final path = _pathController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final remark = _remarkController.text.trim();
    setState(() {
      _nameError = name.isEmpty ? l10n.hostAuthNameRequired : null;
      _pathError = path.isEmpty ? l10n.hostAuthPathRequired : null;
      _usernameError = username.isEmpty ? l10n.hostAuthUsernameRequired : null;
      _passwordError = password.isEmpty
          ? l10n.hostAuthPasswordRequired
          : (!_passwordPattern.hasMatch(password)
              ? l10n.hostAuthPasswordInvalid
              : null);
    });
    if (_nameError != null ||
        _pathError != null ||
        _usernameError != null ||
        _passwordError != null) {
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{
      'websiteID': widget.websiteId,
      'operate': _isEdit ? 'edit' : 'create',
      'name': name,
      'path': path,
      'username': username,
      'password': password,
      'remark': remark,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppFormDialog(
      title: _isEdit ? l10n.commonEdit : l10n.hostAuthAddPath,
      onConfirm: () async => _submit(l10n),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (_isEdit) ...<Widget>[
            Text(
              l10n.hostAuthEditHelper,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
          ],
          TextField(
            controller: _nameController,
            enabled: !_isEdit,
            decoration: InputDecoration(
              labelText: l10n.commonName,
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          TextField(
            controller: _pathController,
            enabled: !_isEdit,
            decoration: InputDecoration(
              labelText: l10n.commonPath,
              errorText: _pathError,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          TextField(
            controller: _usernameController,
            decoration: InputDecoration(
              labelText: l10n.commonUsername,
              errorText: _usernameError,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: l10n.commonPassword,
              errorText: _passwordError,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: l10n.hostAuthRandom,
                    icon: const Icon(Icons.casino_outlined),
                    onPressed: () => setState(() {
                      _passwordController.text = _randomPassword();
                      _passwordError = null;
                    }),
                  ),
                  IconButton(
                    tooltip: _obscurePassword ? l10n.commonShow : l10n.commonHide,
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          TextField(
            controller: _remarkController,
            decoration: InputDecoration(labelText: l10n.hostAuthRemark),
          ),
        ],
      ),
    );
  }
}
