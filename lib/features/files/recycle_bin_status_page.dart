import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/data/models/file/file_recycle.dart';
import 'package:onepanel_client/features/files/files_service.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:onepanel_client/shared/widgets/status_label_widget.dart';

/// Recycle bin status management page.
/// Mirrors frontend's file recycle status tab.
class RecycleBinStatusPage extends StatefulWidget {
  const RecycleBinStatusPage({super.key, this.service});

  /// 注入文件服务便于测试；为空时使用默认服务。
  final FilesService? service;

  @override
  State<RecycleBinStatusPage> createState() => _RecycleBinStatusPageState();
}

class _RecycleBinStatusPageState extends State<RecycleBinStatusPage> {
  late final FilesService _service = widget.service ?? FilesService();
  FileRecycleStatus? _status;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final status = await _service.getRecycleBinStatus();
      if (mounted) {
        setState(() {
          _status = status;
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.recycleBinStatusTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _load,
          ),
        ],
      ),
      body: _buildBody(context, l10n),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations l10n) {
    if (_isLoading) {
      return const AsyncStatePageBodyWidget(
        isLoading: true,
        child: SizedBox.shrink(),
      );
    }

    final error = _error;
    if (error != null) {
      return ModuleErrorStateWidget(message: error, onRetry: _load);
    }

    final status = _status;
    if (status == null) {
      return ModuleEmptyStateWidget(
        icon: Icons.delete_outline,
        title: l10n.commonEmpty,
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final enabled = status.status == 'Enable';
    final statusText = _localizedStatusLabel(status.status, l10n);
    final statusColor = enabled
        ? AppDesignTokens.success
        : colorScheme.onSurfaceVariant;

    return AdaptiveWidthContainer(
      maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
      child: ListView(
        padding: AppDesignTokens.cardPadding +
            shellListBottomPadding(context),
        children: [
          AppCard(
            leading: SectionEntryIconBadge(
              icon: enabled
                  ? Icons.delete_outline
                  : Icons.delete_forever_outlined,
              color: enabled ? AppDesignTokens.success : null,
            ),
            title: l10n.recycleBinTitle,
            subtitle: Text(
              '${l10n.commonStatus}: $statusText · '
              '${l10n.commonSize}: ${formatBytes(status.totalSize)}',
            ),
            trailing: StatusLabelWidget(
              label: statusText,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }

  String _localizedStatusLabel(String? status, AppLocalizations l10n) {
    switch (status) {
      case 'Enable':
        return l10n.systemSettingsEnabled;
      case 'Disable':
        return l10n.systemSettingsDisabled;
      case null:
        return l10n.systemSettingsUnknown;
      default:
        return status;
    }
  }
}
