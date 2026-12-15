import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/database_repository.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// Database remote connection config page (edit existing remote DB entry).
/// Mirrors frontend `database/*/remote/operate`: load config, test connection,
/// then submit update via /databases/db/update.
class DatabaseRemoteConfigPage extends StatefulWidget {
  const DatabaseRemoteConfigPage({
    super.key,
    required this.databaseName,
    required this.databaseType,
    this.repository,
  });

  final String databaseName;
  final String databaseType;

  /// 供测试注入；生产使用默认仓库。
  final DatabaseRepository? repository;

  @override
  State<DatabaseRemoteConfigPage> createState() =>
      _DatabaseRemoteConfigPageState();
}

class _DatabaseRemoteConfigPageState extends State<DatabaseRemoteConfigPage> {
  late final DatabaseRepository _repository;
  Map<String, dynamic> _config = {};
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isTesting = false;
  bool _connOk = false;
  String? _error;
  final _addressController = TextEditingController();
  final _portController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _versionController = TextEditingController();
  final _timeoutController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? DatabaseRepository();
    _load();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _versionController.dispose();
    _timeoutController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _field(String key) => _config[key]?.toString() ?? '';

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _connOk = false;
    });
    try {
      final data =
          await _repository.getRemoteDatabase(widget.databaseName);
      if (!mounted) return;
      setState(() {
        _config = data;
        _addressController.text = _field('address');
        _portController.text = _field('port');
        _usernameController.text = _field('username');
        _passwordController.text = _field('password');
        _versionController.text = _field('version');
        _timeoutController.text = _field('timeout');
        _descriptionController.text = _field('description');
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorMessageUtils.userFacingMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  Map<String, dynamic> _buildRequest() {
    final request = Map<String, dynamic>.from(_config);
    request['name'] = widget.databaseName;
    request['type'] = widget.databaseType;
    request['from'] = 'remote';
    request['address'] = _addressController.text.trim();
    request['port'] = int.tryParse(_portController.text.trim()) ?? 0;
    request['username'] = _usernameController.text.trim();
    request['password'] = _passwordController.text;
    request['version'] = _versionController.text.trim();
    request['timeout'] = int.tryParse(_timeoutController.text.trim()) ?? 30;
    request['description'] = _descriptionController.text.trim();
    return request;
  }

  Future<void> _testConnection() async {
    setState(() => _isTesting = true);
    try {
      final ok = await _repository.checkRemoteDatabase(_buildRequest());
      if (!mounted) return;
      setState(() => _connOk = ok);
      if (ok) {
        SnackBarUtils.showSuccess(context, context.l10n.commonTestPassed);
      } else {
        SnackBarUtils.showError(context, context.l10n.commonTestFailed);
      }
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.commonTestFailed);
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  Future<void> _save() async {
    if (!_connOk) {
      SnackBarUtils.showError(context, context.l10n.databaseRemoteTestBeforeSave);
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _repository.updateRemoteDatabase(_buildRequest());
      if (mounted) SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text('${widget.databaseName} - ${context.l10n.databaseRemoteTitle}'),
        actions: [
          IconButton(tooltip: context.l10n.commonRefresh, icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: AsyncStatePageBodyWidget(
          isLoading: _isLoading,
          errorMessage: _error,
          onRetry: _load,
          child: ListView(
            padding: AppDesignTokens.pagePadding +
                shellListBottomPadding(context),
            children: [
              SectionCard(
                padding: AppDesignTokens.cardPadding,
                child: Column(
                  children: [
                            TextField(
                              controller: _addressController,
                              onChanged: (_) =>
                                  setState(() => _connOk = false),
                              decoration:  InputDecoration(
                                labelText: context.l10n.commonAddress,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _portController,
                              onChanged: (_) =>
                                  setState(() => _connOk = false),
                              decoration:  InputDecoration(
                                labelText: context.l10n.commonPort,
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _usernameController,
                              onChanged: (_) =>
                                  setState(() => _connOk = false),
                              decoration:  InputDecoration(
                                labelText: context.l10n.commonUsername,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordController,
                              onChanged: (_) =>
                                  setState(() => _connOk = false),
                              decoration:  InputDecoration(
                                labelText: context.l10n.commonPassword,
                                border: OutlineInputBorder(),
                              ),
                              obscureText: true,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _versionController,
                              onChanged: (_) =>
                                  setState(() => _connOk = false),
                              decoration:  InputDecoration(
                                labelText: context.l10n.commonVersion,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _timeoutController,
                              onChanged: (_) =>
                                  setState(() => _connOk = false),
                              decoration:  InputDecoration(
                                labelText: context.l10n.databaseRemoteTimeoutLabel,
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _descriptionController,
                              decoration:  InputDecoration(
                                labelText: context.l10n.commonDescription,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _isTesting || _isSaving
                                        ? null
                                        : _testConnection,
                                    icon: _isTesting
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2))
                                        : const Icon(Icons.network_check),
                                    label:  Text(context.l10n.commonTestConnection),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed:
                                        _isSaving || !_connOk ? null : _save,
                                    icon: _isSaving
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2))
                                        : const Icon(Icons.save_outlined),
                                    label:  Text(context.l10n.commonSave),
                                  ),
                                ),
                              ],
                            ),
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
