import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/container_service.dart';

/// Docker daemon configuration page.
/// Mirrors frontend's container/setting page: view/edit daemon.json.
class DockerConfigPage extends StatefulWidget {
  const DockerConfigPage({super.key});

  @override
  State<DockerConfigPage> createState() => _DockerConfigPageState();
}

class _DockerConfigPageState extends State<DockerConfigPage> {
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final content = await ContainerService().getDaemonJson();
      _controller.text = content;
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = ErrorMessageUtils.userFacingMessage(e); _isLoading = false; });
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ContainerService().updateDaemonJson(_controller.text);
      if (mounted) SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showLogOption() async {
    final l10n = context.l10n;
    final result = await showAdaptiveFormPanel<LogOption>(
      context,
      builder: (_) => _LogOptionForm(
        title: l10n.dockerLogMaxSize,
      ),
    );
    if (result == null || !mounted) return;
    try {
      await ContainerService().updateLogOption(result);
      if (mounted) SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _showIpv6Option() async {
    final l10n = context.l10n;
    final result = await showAdaptiveFormPanel<Ipv6Option>(
      context,
      builder: (_) => _Ipv6OptionForm(title: l10n.dockerLogMaxFile),
    );
    if (result == null || !mounted) return;
    try {
      await ContainerService().updateIpv6Option(result);
      if (mounted) SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _showKeyValue() async {
    final l10n = context.l10n;
    final result = await showAdaptiveFormPanel<({String key, String value})>(
      context,
      builder: (_) => _KeyValueForm(title: l10n.dockerAdvancedOptions),
    );
    if (result == null || !mounted) return;
    try {
      await ContainerService().updateDaemonJsonEntry(<String, dynamic>{
        'key': result.key,
        'value': result.value,
      });
      if (mounted) SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _showResourceLimit() async {
    final l10n = context.l10n;
    try {
      final limit = await ContainerService().loadResourceLimit();
      if (!mounted) return;
      await TextPreviewSheet.show(
        context,
        title: l10n.dockerResourceLimit,
        content: 'CPU: ${limit.cpu ?? 0}\nMemory: ${limit.memory ?? 0}',
      );
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, l10n.commonOperationFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title:  Text(context.l10n.dockerConfigTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_outlined),
            onPressed: _isSaving ? null : _save,
            tooltip: context.l10n.commonSave,
          ),
          IconButton(tooltip: context.l10n.commonRefresh, icon: const Icon(Icons.refresh_outlined), onPressed: _load),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: context.l10n.dockerAdvancedOptions,
            onSelected: (value) {
              switch (value) {
                case 'log':
                  _showLogOption();
                case 'ipv6':
                  _showIpv6Option();
                case 'keyvalue':
                  _showKeyValue();
                case 'limit':
                  _showResourceLimit();
              }
            },
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'log',
                child: Text(context.l10n.dockerLogMaxSize),
              ),
              PopupMenuItem<String>(
                value: 'ipv6',
                child: Text(context.l10n.dockerLogMaxFile),
              ),
              PopupMenuItem<String>(
                value: 'keyvalue',
                child: Text(context.l10n.dockerAdvancedOptions),
              ),
              PopupMenuItem<String>(
                value: 'limit',
                child: Text(context.l10n.dockerResourceLimit),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ModuleErrorStateWidget(message: _error, onRetry: _load)
              : Padding(
                  padding: AppDesignTokens.cardPadding,
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    expands: true,
                    decoration: const InputDecoration(
                      labelText: 'daemon.json',
                      border: OutlineInputBorder(),
                      hintText: '{\n  "registry-mirrors": []\n}',
                    ),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
                  ),
                ),
    );
  }
}

/// 日志选项表单：文件上限与保留个数。
class _LogOptionForm extends StatefulWidget {
  const _LogOptionForm({required this.title});

  final String title;

  @override
  State<_LogOptionForm> createState() => _LogOptionFormState();
}

class _LogOptionFormState extends State<_LogOptionForm> {
  final TextEditingController _sizeController = TextEditingController();
  final TextEditingController _fileController = TextEditingController();

  @override
  void dispose() {
    _sizeController.dispose();
    _fileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: widget.title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _sizeController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.dockerLogMaxSize),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _fileController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.dockerLogMaxFile),
          ),
        ],
      ),
      onConfirm: () async => Navigator.of(context).pop(
        LogOption(
          logMaxSize: _sizeController.text.trim(),
          logMaxFile: _fileController.text.trim(),
        ),
      ),
    );
  }
}

/// IPv6 选项表单：固定网段与两个开关。
class _Ipv6OptionForm extends StatefulWidget {
  const _Ipv6OptionForm({required this.title});

  final String title;

  @override
  State<_Ipv6OptionForm> createState() => _Ipv6OptionFormState();
}

class _Ipv6OptionFormState extends State<_Ipv6OptionForm> {
  final TextEditingController _cidrController = TextEditingController();
  bool _ip6Tables = false;
  bool _experimental = false;

  @override
  void dispose() {
    _cidrController.dispose();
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
            controller: _cidrController,
            decoration: const InputDecoration(labelText: 'fixedCidrV6'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('ip6tables'),
            value: _ip6Tables,
            onChanged: (value) => setState(() => _ip6Tables = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('experimental'),
            value: _experimental,
            onChanged: (value) => setState(() => _experimental = value),
          ),
        ],
      ),
      onConfirm: () async => Navigator.of(context).pop(
        Ipv6Option(
          fixedCidrV6: _cidrController.text.trim(),
          ip6Tables: _ip6Tables,
          experimental: _experimental,
        ),
      ),
    );
  }
}

/// Daemon 键值更新表单。
class _KeyValueForm extends StatefulWidget {
  const _KeyValueForm({required this.title});

  final String title;

  @override
  State<_KeyValueForm> createState() => _KeyValueFormState();
}

class _KeyValueFormState extends State<_KeyValueForm> {
  final TextEditingController _keyController = TextEditingController();
  final TextEditingController _valueController = TextEditingController();

  @override
  void dispose() {
    _keyController.dispose();
    _valueController.dispose();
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
            controller: _keyController,
            decoration: const InputDecoration(labelText: 'key'),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _valueController,
            decoration: const InputDecoration(labelText: 'value'),
          ),
        ],
      ),
      onConfirm: () async => Navigator.of(context).pop(
        (key: _keyController.text.trim(), value: _valueController.text.trim()),
      ),
    );
  }
}
