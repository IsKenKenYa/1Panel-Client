import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/data/repositories/database_repository.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// PostgreSQL privileges management page.
/// Mirrors frontend's database/postgresql privileges tab.
class DatabasePgPrivilegesPage extends StatefulWidget {
  const DatabasePgPrivilegesPage({
    super.key,
    required this.databaseName,
    this.repository,
  });

  final String databaseName;

  /// 供测试注入；生产使用默认仓库。
  final DatabaseRepository? repository;

  @override
  State<DatabasePgPrivilegesPage> createState() =>
      _DatabasePgPrivilegesPageState();
}

class _DatabasePgPrivilegesPageState extends State<DatabasePgPrivilegesPage> {
  late final DatabaseRepository _repository;
  List<dynamic> _privileges = [];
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
      final privileges = await _repository.searchPostgresqlDatabases(
        DatabaseSearch(database: widget.databaseName),
      );
      if (mounted) {
        setState(() {
          _privileges = privileges;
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
        title: Text(l10n.databasePgPrivilegesTitle),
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
          child: _privileges.isEmpty
              ? ModuleEmptyStateWidget(
                  icon: Icons.verified_user_outlined,
                  title: l10n.databasePgPrivilegesEmpty,
                )
              : ListView.separated(
                  padding: AppDesignTokens.pagePadding +
                      shellListBottomPadding(context),
                  itemCount: _privileges.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDesignTokens.listCardGap),
                  itemBuilder: (context, index) {
                    final p = _privileges[index] as Map? ?? {};
                    return AppCard(
                      leading: const SectionEntryIconBadge(
                        icon: Icons.verified_user_outlined,
                        color: AppDesignTokens.accentIndigo,
                      ),
                      title: p['name']?.toString() ?? '',
                      subtitle: Text(
                        l10n.databasePgPrivilegeWith(p['privileges'] ?? 'N/A'),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
