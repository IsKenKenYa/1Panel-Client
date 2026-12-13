part of 'ai_agent_channels_page.dart';

extension _AiAgentChannelsPageActionsPart on _AiAgentChannelsPageState {
  Future<void> _loginWeixin() async {
    final l10n = context.l10n;
    final taskId = const Uuid().v4();
    final started = await context.read<AgentsProvider>().loginWeixinChannel(
          widget.agentId,
          taskId,
        );
    if (!mounted) return;
    if (started == null) {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
      return;
    }
    Navigator.pushNamed(
      context,
      AppRoutes.taskLogDetail,
      arguments: TaskLogDetailArgs(
        taskId: taskId,
        taskName: l10n.aiAgentChannelsWeixinLogin,
        taskType: 'weixin',
        status: 'Running',
      ),
    );
    await _load();
  }

  Future<void> _unbindWeixin() async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.aiAgentChannelsWeixinUnbind,
      message: l10n.aiAgentChannelsWeixinUnbindConfirm,
      confirmLabel: l10n.aiAgentChannelsWeixinUnbind,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await context.read<AgentsProvider>().deleteWeixinChannel(
          widget.agentId,
        );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
      await _load();
    } else {
      SnackBarUtils.showError(context, l10n.commonDeleteFailed);
    }
  }

  Future<void> _installPlugin(String type) async {
    final l10n = context.l10n;
    final taskId = const Uuid().v4();
    final started = await context.read<AgentsProvider>().installChannelPlugin(
          widget.agentId,
          type,
          taskId,
        );
    if (!mounted) return;
    if (started == null) {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
      return;
    }
    Navigator.pushNamed(
      context,
      AppRoutes.taskLogDetail,
      arguments: TaskLogDetailArgs(
        taskId: taskId,
        taskName: l10n.aiAgentChannelsInstallPlugin,
        taskType: type,
        status: 'Running',
      ),
    );
    await _load();
  }

  Future<void> _approvePairing(String type) async {
    final l10n = context.l10n;
    final code = await showAppTextInputDialog(
      context,
      title: l10n.aiAgentChannelsApprovePairing,
      labelText: l10n.aiAgentChannelsPairingCode,
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    final ok = await context.read<AgentsProvider>().approveChannelPairing(
          agentId: widget.agentId,
          type: type,
          pairingCode: code.trim(),
        );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }
}
