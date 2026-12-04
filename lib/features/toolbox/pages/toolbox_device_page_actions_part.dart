part of 'toolbox_device_page.dart';

mixin _ToolboxDevicePageActionsPart on State<ToolboxDevicePage> {
  Future<void> _showEditDialog(
    BuildContext context,
    ToolboxDeviceProvider provider,
  ) async {
    final l10n = context.l10n;
    final result =
        await showAdaptiveFormPanel<
          ({String hostname, String dns, String ntp})
        >(context, builder: (_) => _DeviceConfigForm(provider: provider));
    if (result == null || !context.mounted) return;
    final success = await provider.saveConfig(
      hostname: result.hostname,
      dns: result.dns,
      ntp: result.ntp,
    );
    if (!context.mounted) return;
    SnackBarUtils.showSuccess(
      context,
      success ? l10n.commonSaveSuccess : _failureMessage(context, provider),
    );
  }

  Future<void> _checkDns(
    BuildContext context,
    ToolboxDeviceProvider provider,
  ) async {
    final l10n = context.l10n;
    final success = await provider.checkDns(
      provider.dns == '-' ? '' : provider.dns,
    );
    if (!context.mounted) {
      return;
    }
    SnackBarUtils.showSuccess(
      context,
      success
          ? l10n.toolboxDeviceCheckDnsSuccess
          : (provider.issue == ToolboxDeviceIssue.dnsEmpty
                ? l10n.toolboxDeviceDnsRequired
                : l10n.toolboxDeviceCheckDnsFailed),
    );
  }

  Future<void> _showPasswordDialog(
    BuildContext context,
    ToolboxDeviceProvider provider,
  ) async {
    final l10n = context.l10n;
    await showAdaptiveFormPanel<void>(
      context,
      builder: (_) => _DevicePasswordForm(
        onSubmit: (oldPassword, newPassword, confirmPassword) async {
          final success = await provider.changePassword(
            oldPassword: oldPassword,
            newPassword: newPassword,
            confirmPassword: confirmPassword,
          );
          if (context.mounted) {
            if (success) {
              SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
            } else {
              SnackBarUtils.showError(
                context,
                _failureMessage(context, provider),
              );
            }
          }
          return success;
        },
      ),
    );
  }

  Future<void> _showSwapDialog(
    BuildContext context,
    ToolboxDeviceProvider provider,
  ) async {
    final l10n = context.l10n;
    final requests = await showAdaptiveFormPanel<List<SwapHelper>>(
      context,
      builder: (_) => _SwapConfigForm(provider: provider),
    );
    if (requests == null || requests.isEmpty || !context.mounted) return;

    for (final request in requests) {
      final success = await provider.updateSwap(
        path: request.path,
        sizeMb: request.size,
        used: request.used,
        isNew: request.isNew,
      );
      if (!context.mounted) return;
      if (success) {
        SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      } else {
        SnackBarUtils.showError(
          context,
          _failureMessage(context, provider),
        );
        return;
      }
    }
  }

  /// 本次失败的展示文案：输入校验失败先取校验原因，其余取错误消息。
  String _failureMessage(BuildContext context, ToolboxDeviceProvider provider) {
    final issue = provider.issue;
    if (issue != null) {
      return _localizedIssue(context, issue);
    }
    return provider.error ?? context.l10n.commonSaveFailed;
  }

  String _localizedIssue(BuildContext context, ToolboxDeviceIssue issue) {
    final l10n = context.l10n;
    return switch (issue) {
      ToolboxDeviceIssue.dnsEmpty => l10n.toolboxDeviceDnsRequired,
      ToolboxDeviceIssue.swapPathEmpty => l10n.commonPath,
      ToolboxDeviceIssue.passwordEmpty => l10n.authPasswordRequired,
      ToolboxDeviceIssue.passwordTooShort => l10n.securitySettingsPasswordPolicy,
      ToolboxDeviceIssue.passwordMismatch => l10n.securitySettingsPasswordMismatch,
    };
  }

  Future<void> _showRawConfigDialog(
    BuildContext context,
    ToolboxDeviceProvider provider,
  ) async {
    final l10n = context.l10n;
    final initial = provider.conf.entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join('\n');
    final result = await showAdaptiveFormPanel<String>(
      context,
      builder: (_) => _RawConfigForm(initial: initial),
    );
    if (result == null || !context.mounted) return;
    final ok = await provider.saveRawConfig(result);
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
}

/// 按配置文件原文编辑设备配置。
class _RawConfigForm extends StatefulWidget {
  const _RawConfigForm({required this.initial});

  final String initial;

  @override
  State<_RawConfigForm> createState() => _RawConfigFormState();
}

class _RawConfigFormState extends State<_RawConfigForm> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormPanel(
      title: context.l10n.toolboxDeviceSaveRawConfig,
      content: TextField(
        controller: _controller,
        maxLines: 12,
        minLines: 8,
      ),
      onConfirm: () async => Navigator.of(context).pop(_controller.text),
    );
  }
}

/// 交换分区编辑表单。
///
/// 上游按条目提交，所以这里逐条列出当前交换分区，用户改哪条就提交哪条；末尾
/// 一行的路径可填写，用于新建交换文件。大小以 MB 为单位，填 0 表示关闭该分区。
class _SwapConfigForm extends StatefulWidget {
  const _SwapConfigForm({required this.provider});

  final ToolboxDeviceProvider provider;

  @override
  State<_SwapConfigForm> createState() => _SwapConfigFormState();
}

class _SwapConfigFormState extends State<_SwapConfigForm> {
  late final List<SwapHelper> _existing = widget.provider.baseInfo.swapDetails;
  late final List<TextEditingController> _sizeControllers = _existing
      .map((entry) => TextEditingController(text: entry.size.toString()))
      .toList();
  final TextEditingController _newPathController = TextEditingController();
  final TextEditingController _newSizeController = TextEditingController();

  @override
  void dispose() {
    for (final controller in _sizeControllers) {
      controller.dispose();
    }
    _newPathController.dispose();
    _newSizeController.dispose();
    super.dispose();
  }

  List<SwapHelper> _collectChanges() {
    final requests = <SwapHelper>[];
    for (var index = 0; index < _existing.length; index += 1) {
      final entry = _existing[index];
      final size = int.tryParse(_sizeControllers[index].text.trim());
      if (size == null || size == entry.size) {
        continue;
      }
      requests.add(SwapHelper(
        path: entry.path,
        size: size,
        used: entry.used,
        isNew: entry.isNew,
      ));
    }
    final newPath = _newPathController.text.trim();
    final newSize = int.tryParse(_newSizeController.text.trim());
    if (newPath.isNotEmpty && newSize != null) {
      requests.add(SwapHelper(path: newPath, size: newSize, used: '0', isNew: true));
    }
    return requests;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.toolboxDeviceSwap,
      confirmLabel: l10n.commonSave,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < _existing.length; index += 1) ...[
            Text(_existing[index].path, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppDesignTokens.spacingSm),
            TextField(
              controller: _sizeControllers[index],
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '${l10n.commonSize} (MB)',
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
          ],
          Text(l10n.toolboxDeviceSwapNewEntry,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _newPathController,
            decoration: InputDecoration(labelText: l10n.commonPath),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _newSizeController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: '${l10n.commonSize} (MB)'),
          ),
        ],
      ),
      onConfirm: () async => Navigator.of(context).pop(_collectChanges()),
    );
  }
}

class _DeviceConfigForm extends StatefulWidget {
  const _DeviceConfigForm({required this.provider});

  final ToolboxDeviceProvider provider;

  @override
  State<_DeviceConfigForm> createState() => _DeviceConfigFormState();
}

class _DeviceConfigFormState extends State<_DeviceConfigForm> {
  late final _hostnameController = TextEditingController(
    text: widget.provider.hostname == '-' ? '' : widget.provider.hostname,
  );
  late final _dnsController = TextEditingController(
    text: widget.provider.dns == '-' ? '' : widget.provider.dns,
  );
  late final _ntpController = TextEditingController(
    text: widget.provider.ntp == '-' ? '' : widget.provider.ntp,
  );

  @override
  void dispose() {
    _hostnameController.dispose();
    _dnsController.dispose();
    _ntpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.toolboxDeviceEditConfig,
      confirmLabel: l10n.commonSave,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _hostnameController,
            decoration: InputDecoration(labelText: l10n.toolboxDeviceHostname),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dnsController,
            decoration: InputDecoration(labelText: l10n.toolboxDeviceDns),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ntpController,
            decoration: InputDecoration(labelText: l10n.toolboxDeviceNtp),
          ),
        ],
      ),
      onConfirm: () async => Navigator.of(context).pop((
        hostname: _hostnameController.text,
        dns: _dnsController.text,
        ntp: _ntpController.text,
      )),
    );
  }
}

class _DevicePasswordForm extends StatefulWidget {
  const _DevicePasswordForm({required this.onSubmit});

  final Future<bool> Function(
    String oldPassword,
    String newPassword,
    String confirmPassword,
  )
  onSubmit;

  @override
  State<_DevicePasswordForm> createState() => _DevicePasswordFormState();
}

class _DevicePasswordFormState extends State<_DevicePasswordForm> {
  final _oldController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.securitySettingsChangePassword,
      confirmLabel: l10n.commonSave,
      isSaving: _saving,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _oldController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.securitySettingsOldPassword,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _newController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.securitySettingsNewPassword,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.securitySettingsConfirmPassword,
            ),
          ),
        ],
      ),
      onConfirm: () async {
        if (_saving) return;
        setState(() => _saving = true);
        try {
          final success = await widget.onSubmit(
            _oldController.text,
            _newController.text,
            _confirmController.text,
          );
          if (success &&
              context.mounted &&
              ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop();
          }
        } finally {
          if (mounted) setState(() => _saving = false);
        }
      },
    );
  }

}
