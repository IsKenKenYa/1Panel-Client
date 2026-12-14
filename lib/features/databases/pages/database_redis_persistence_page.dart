import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/database_repository.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// Redis persistence configuration page.
/// Mirrors frontend's database/redis persistence tab.
class DatabaseRedisPersistencePage extends StatefulWidget {
  const DatabaseRedisPersistencePage({
    super.key,
    required this.databaseName,
    this.repository,
  });

  final String databaseName;

  /// 供测试注入；生产使用默认仓库。
  final DatabaseRepository? repository;

  @override
  State<DatabaseRedisPersistencePage> createState() =>
      _DatabaseRedisPersistencePageState();
}

class _DatabaseRedisPersistencePageState
    extends State<DatabaseRedisPersistencePage> {
  late final DatabaseRepository _repository;
  Map<String, dynamic>? _config;
  bool _isLoading = true;
  bool _isSaving = false;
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
      final config = await _repository.loadRedisPersistenceConf(
        type: 'redis',
        name: widget.databaseName,
      );
      if (mounted) {
        setState(() {
          _config = config;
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

  Future<void> _update(Map<String, dynamic> request) async {
    setState(() => _isSaving = true);
    try {
      await _repository.updateRedisPersistenceConf(request);
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, context.l10n.commonUpdated);
      await _load();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.databases.redis_persistence',
        'update redis persistence failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.commonUpdateFailed);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.databaseRedisPersistenceTitle),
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
          child: _config == null
              ? ModuleEmptyStateWidget(
                  icon: Icons.memory_outlined,
                  title: l10n.commonEmpty,
                )
              : ListView(
                  padding: AppDesignTokens.pagePadding +
                      shellListBottomPadding(context),
                  children: [
                    SectionCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppDesignTokens.spacingLg,
                            ),
                            secondary: const Icon(Icons.history_edu_outlined),
                            title: Text(l10n.databaseRedisAofTitle),
                            subtitle: Text(l10n.databaseRedisAofDesc),
                            value: _config?['aofEnable'] == true,
                            onChanged: _isSaving
                                ? null
                                : (v) => _update({
                                      'database': widget.databaseName,
                                      'aofEnable': v,
                                    }),
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: AppDesignTokens.spacingLg,
                            endIndent: AppDesignTokens.spacingLg,
                            color:
                                colorScheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                          SwitchListTile.adaptive(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppDesignTokens.spacingLg,
                            ),
                            secondary: const Icon(Icons.save_outlined),
                            title: Text(l10n.databaseRedisRdbTitle),
                            subtitle: Text(l10n.databaseRedisRdbDesc),
                            value: _config?['rdbEnable'] == true,
                            onChanged: _isSaving
                                ? null
                                : (v) => _update({
                                      'database': widget.databaseName,
                                      'rdbEnable': v,
                                    }),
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
