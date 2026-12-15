import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/repositories/database_repository.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// MySQL slow query log page.
/// Mirrors frontend's database/mysql slow-log tab.
class DatabaseSlowLogPage extends StatefulWidget {
  const DatabaseSlowLogPage({
    super.key,
    required this.databaseName,
    this.repository,
  });

  final String databaseName;

  /// 供测试注入；生产使用默认仓库。
  final DatabaseRepository? repository;

  @override
  State<DatabaseSlowLogPage> createState() => _DatabaseSlowLogPageState();
}

class _DatabaseSlowLogPageState extends State<DatabaseSlowLogPage> {
  late final DatabaseRepository _repository;
  List<dynamic> _logs = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? DatabaseRepository();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // MySQL variables endpoint also returns slow-log related settings
      final data = await _repository.loadMysqlVariables(
        type: 'mysql',
        name: widget.databaseName,
      );
      if (mounted) {
        final slowLogEntries = data['slowLogs'] as List? ?? [];
        setState(() {
          _logs = slowLogEntries;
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
        title: Text(l10n.databaseSlowLogTitle),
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
        child: AsyncStatePageBodyWidget(
          isLoading: _isLoading,
          errorMessage: _error,
          onRetry: _load,
          child: _logs.isEmpty
              ? ModuleEmptyStateWidget(
                  icon: Icons.timer_outlined,
                  title: l10n.databaseSlowLogEmpty,
                )
              : ListView.separated(
                  padding: AppDesignTokens.pagePadding +
                      shellListBottomPadding(context),
                  itemCount: _logs.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDesignTokens.listCardGap),
                  itemBuilder: (context, index) {
                    final log = _logs[index] as Map? ?? {};
                    return AppCard(
                      leading: const SectionEntryIconBadge(
                        icon: Icons.timer_outlined,
                        color: AppDesignTokens.accentOrange,
                      ),
                      title: log['sql']?.toString() ?? '',
                      subtitle: Text(
                        '${l10n.databaseSlowLogTimeWith(log['time'] ?? 'N/A')}'
                        ' | ${l10n.databaseSlowLogDuration}: '
                        '${log['duration'] ?? 'N/A'}s',
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
