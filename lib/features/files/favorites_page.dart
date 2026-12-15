import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/files/file_type_icon.dart';
import 'package:onepanel_client/features/files/files_service.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key, this.service});

  /// 可选服务注入，用于固定数据与错误状态回归。
  final FilesService? service;

  @override
  Widget build(BuildContext context) {
    return FavoritesView(service: service);
  }
}

class FavoritesView extends StatefulWidget {
  const FavoritesView({super.key, this.service});

  final FilesService? service;

  @override
  State<FavoritesView> createState() => _FavoritesViewState();
}

class _FavoritesViewState extends State<FavoritesView> {
  List<FileInfo> _favorites = [];
  Set<String> _favoritePaths = {};
  bool _isLoading = true;
  String? _error;
  FilesService? _service;

  @override
  void initState() {
    super.initState();
    _initService();
  }

  Future<void> _initService() async {
    _service = widget.service ?? FilesService();
    await _service!.getCurrentServer();
    if (mounted) {
      _loadFavorites();
    }
  }

  Future<void> _loadFavorites() async {
    appLogger.dWithPackage('favorites_page', '_loadFavorites: 开始加载收藏夹');
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      if (_service == null) {
        _service = FilesService();
        await _service!.getCurrentServer();
      }
      final favorites = await _service!.searchFavoriteFiles(path: '/');
      final favoritePaths = favorites.map((f) => f.path).toSet();
      appLogger.iWithPackage(
          'favorites_page', '_loadFavorites: 成功加载 ${favorites.length} 个收藏');
      if (mounted) {
        setState(() {
          _favorites = favorites;
          _favoritePaths = favoritePaths;
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      appLogger.eWithPackage('favorites_page', '_loadFavorites: 加载失败',
          error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _error = ErrorMessageUtils.userFacingMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _removeFavorite(String path, AppLocalizations l10n) async {
    appLogger.dWithPackage('favorites_page', '_removeFavorite: path=$path');
    try {
      await _service!.unfavoriteFile(path);
      if (mounted) {
        setState(() {
          _favorites.removeWhere((f) => f.path == path);
          _favoritePaths.remove(path);
        });
        SnackBarUtils.showSuccess(context, l10n.filesFavoritesRemoved);
      }
    } catch (e, stackTrace) {
      appLogger.eWithPackage('favorites_page', '_removeFavorite: 失败',
          error: e, stackTrace: stackTrace);
      if (mounted) {
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.filesFavoritesLoadFailed, error: e, stackTrace: stackTrace);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.filesFavorites),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _loadFavorites,
            tooltip: l10n.systemSettingsRefresh,
          ),
        ],
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: _buildBody(context, l10n, theme),
      ),
    );
  }

  Widget _buildBody(
      BuildContext context, AppLocalizations l10n, ThemeData theme) {
    return AsyncStatePageBodyWidget(
      isLoading: _isLoading,
      errorMessage: _error,
      onRetry: _loadFavorites,
      isEmpty: _favorites.isEmpty,
      emptyIcon: Icons.star_outline,
      emptyTitle: l10n.filesFavoritesEmpty,
      emptyDescription: l10n.filesFavoritesEmptyDesc,
      child: RefreshIndicator(
        onRefresh: _loadFavorites,
        child: ListView.separated(
          padding: AppDesignTokens.pagePadding,
          itemCount: _favorites.length,
          separatorBuilder: (_, _) =>
              const SizedBox(height: AppDesignTokens.listCardGap),
          itemBuilder: (context, index) {
            final file = _favorites[index];
            return _buildFavoriteItem(context, file, theme, l10n);
          },
        ),
      ),
    );
  }

  Widget _buildFavoriteItem(
    BuildContext context,
    FileInfo file,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    final isDir = file.isDir;
    final colorScheme = theme.colorScheme;

    return AppCard(
      leading: SectionEntryIconBadge(
        icon: isDir ? Icons.folder_outlined : fileTypeIcon(file.name),
        color: isDir
            ? colorScheme.primary
            : fileTypeIconColor(file.name, colorScheme),
      ),
      title: file.name,
      subtitle: Text(
        file.path,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star, size: 18, color: colorScheme.primary),
          PopupMenuButton<String>(
            tooltip: l10n.commonActionsMenu(file.name),
            onSelected: (value) => _handleAction(context, file, value, l10n),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'navigate',
                child: Row(
                  children: [
                    const Icon(Icons.folder_open),
                    const SizedBox(width: AppDesignTokens.spacingSm),
                    Flexible(
                      child: Text(
                        l10n.filesNavigateToFolder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'remove',
                child: Row(
                  children: [
                    Icon(Icons.star_outline, color: colorScheme.error),
                    const SizedBox(width: AppDesignTokens.spacingSm),
                    Flexible(
                      child: Text(
                        l10n.filesRemoveFromFavorites,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colorScheme.error),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      onTap: () => _navigateToFolder(context, file),
    );
  }

  void _handleAction(
    BuildContext context,
    FileInfo file,
    String action,
    AppLocalizations l10n,
  ) {
    switch (action) {
      case 'navigate':
        _navigateToFolder(context, file);
        break;
      case 'remove':
        _removeFavorite(file.path, l10n);
        break;
    }
  }

  void _navigateToFolder(BuildContext context, FileInfo file) {
    appLogger.dWithPackage(
        'favorites_page', '_navigateToFolder: path=${file.path}');
    final parentPath = file.path.substring(0, file.path.lastIndexOf('/'));
    final targetPath = parentPath.isEmpty ? '/' : parentPath;

    Navigator.of(context).pop(targetPath);
  }
}
