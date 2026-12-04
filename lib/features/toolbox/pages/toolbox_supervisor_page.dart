import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/host_tool_repository.dart';
import 'package:onepanel_client/data/models/host_tool_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_host_tool_service.dart';

/// Supervisor process management page.
/// Mirrors frontend's toolbox/supervisor page: list/create/operate/config/file.
class ToolboxSupervisorPage extends StatefulWidget {
  const ToolboxSupervisorPage({super.key});

  @override
  State<ToolboxSupervisorPage> createState() => _ToolboxSupervisorPageState();
}

class _ToolboxSupervisorPageState extends State<ToolboxSupervisorPage> {
  List<dynamic> _processes = [];
  bool _isLoading = true;
  String? _error;
  HostToolStatusResponse? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final repository = HostToolRepository();
      final status = await repository.getToolStatus(HostToolRequest(type: 'supervisord'));
      final processes = await repository.getSupervisorProcesses();
      if (mounted) {
        setState(() {
          _status = status;
          _processes = processes.map((e) => {'name': e.name, 'status': e.status.isNotEmpty ? e.status.first.status : 'unknown', 'pid': e.status.isNotEmpty ? e.status.first.pid : 'N/A'}).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = ErrorMessageUtils.userFacingMessage(e); _isLoading = false; });
    }
  }

  Future<void> _operateProcess(String name, String operate) async {
    try {
      await HostToolRepository().operateSupervisorProcess(
        HostToolProcessOperateRequest(name: name, operate: operate),
      );
      if (mounted) SnackBarUtils.showSuccess(context, '${_operateLabel(operate)} $name');
      _load();
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.commonOperationFailed);
    }
  }

  Future<void> _readProcessFile(String name) async {
    final l10n = context.l10n;
    try {
      final content = await ToolboxHostToolService().readProcessFile(
        name: name,
        file: 'config',
      );
      if (!mounted) return;
      await TextPreviewSheet.show(
        context,
        title: l10n.toolboxProcessFileRead,
        content: content.isEmpty ? '-' : content,
      );
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, l10n.commonOperationFailed);
      }
    }
  }

  String _operateLabel(String operate) {
    switch (operate) {
      case 'start':
        return context.l10n.commonStart;
      case 'stop':
        return context.l10n.commonStop;
      case 'restart':
        return context.l10n.commonRestart;
      default:
        return operate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final initialized = _status?.config.init == true;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(l10n.toolboxSupervisorTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _load,
          ),
        ],
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: _isLoading
            ? const AppSkeletonList()
            : _error != null
                ? ModuleErrorStateWidget(message: _error, onRetry: _load)
                : ListView(
                    padding: AppDesignTokens.scrollPagePadding(context),
                    children: [
                      if (_status != null) ...[
                        SectionCard(
                          title: l10n.toolboxSupervisorStatusTitle,
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppDesignTokens.spacingLg,
                              vertical: AppDesignTokens.spacingXs,
                            ),
                            leading: Icon(
                              initialized
                                  ? Icons.check_circle_outline
                                  : Icons.error_outline,
                              color: initialized
                                  ? AppDesignTokens.success
                                  : AppDesignTokens.warning,
                            ),
                            title: Text(
                              initialized
                                  ? l10n.appStatusRunning
                                  : l10n.toolboxSupervisorNotInit,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppDesignTokens.spacingLg),
                      ],
                      SectionCard(
                        title: l10n.toolboxSupervisorProcesses,
                        padding: EdgeInsets.zero,
                        child: _processes.isEmpty
                            ? Padding(
                                padding: AppDesignTokens.cardPadding,
                                child: Text(
                                  l10n.toolboxSupervisorEmpty,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (final (index, process)
                                      in _processes.indexed) ...[
                                    Builder(
                                      builder: (context) {
                                        final p = process as Map? ?? {};
                                        final status =
                                            p['status']?.toString() ?? '';
                                        final isRunning = status == 'RUNNING';
                                        final name =
                                            p['name']?.toString() ?? '';
                                        return ExpressiveRow(
                                          title: name,
                                          subtitle:
                                              '${l10n.commonStatus}: $status',
                                          meta: ['PID ${p['pid'] ?? 'N/A'}'],
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                tooltip: isRunning
                                                    ? l10n.commonStop
                                                    : l10n.commonStart,
                                                icon: Icon(
                                                  isRunning
                                                      ? Icons.pause
                                                      : Icons
                                                          .play_arrow_outlined,
                                                ),
                                                onPressed: () =>
                                                    _operateProcess(
                                                  name,
                                                  isRunning ? 'stop' : 'start',
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.restart_alt,
                                                ),
                                                tooltip: l10n.commonRestart,
                                                onPressed: () =>
                                                    _operateProcess(
                                                  name,
                                                  'restart',
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.description_outlined,
                                                ),
                                                tooltip:
                                                    l10n.toolboxProcessFileRead,
                                                onPressed: () =>
                                                    _readProcessFile(name),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                    if (index < _processes.length - 1)
                                      Divider(
                                        height: 1,
                                        thickness: 1,
                                        indent: AppDesignTokens.spacingLg,
                                        endIndent: AppDesignTokens.spacingLg,
                                        color: scheme.outlineVariant
                                            .withValues(alpha: 0.5),
                                      ),
                                  ],
                                ],
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
