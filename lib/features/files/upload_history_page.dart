import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/module_search_field.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

class UploadHistoryPage extends StatefulWidget {
  const UploadHistoryPage({super.key});

  @override
  State<UploadHistoryPage> createState() => _UploadHistoryPageState();
}

class _UploadHistoryPageState extends State<UploadHistoryPage> {
  final List<FileInfo> _files = [];
  bool _isLoading = true;
  String? _error;
  int _page = 1;
  static const int _pageSize = 20;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String? _searchQuery;

  @override
  void initState() {
    super.initState();
    _loadData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadData();
      }
    }
  }

  Future<void> _loadData() async {
    if (!_hasMore) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = context.read<FilesProvider>();
      final files = await provider.searchUploadedFiles(
        page: _page,
        pageSize: _pageSize,
        search: _searchQuery,
      );

      if (mounted) {
        setState(() {
          if (_page == 1) {
            _files.clear();
          }
          _files.addAll(files);
          _hasMore = files.length >= _pageSize;
          if (_hasMore) {
            _page++;
          }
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

  void _performSearch(String query) {
    setState(() {
      _searchQuery = query.isEmpty ? null : query;
      _page = 1;
      _hasMore = true;
      _files.clear();
    });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.filesUploadHistory),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: ModuleSearchField(
              controller: _searchController,
              hintText: l10n.filesSearchHint,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest,
              onSubmitted: _performSearch,
            ),
          ),
        ),
      ),
      body: _buildBody(context, l10n, theme),
    );
  }

  Widget _buildBody(
      BuildContext context, AppLocalizations l10n, ThemeData theme) {
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPadding = shellListBottomPadding(context);

    if (_files.isEmpty && _isLoading) {
      return AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: AppSkeletonList(
          itemCount: 4,
          linesPerCard: 2,
          padding: AppDesignTokens.pagePadding + bottomPadding,
        ),
      );
    }

    if (_files.isEmpty && _error != null) {
      return ModuleErrorStateWidget(
        message: _error,
        onRetry: _loadData,
      );
    }

    if (_files.isEmpty) {
      return ModuleEmptyStateWidget(
        icon: Icons.history,
        title: l10n.commonEmpty,
      );
    }

    final list = AdaptiveWidthContainer(
      maxWidth: spec.contentMaxWidth,
      child: ListView.separated(
        controller: _scrollController,
        padding: AppDesignTokens.pagePadding + bottomPadding,
        itemCount: _files.length + (_isLoading && _hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == _files.length) {
            return const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _buildHistoryCard(_files[index], theme);
        },
      ),
    );

    if (_error == null) {
      return list;
    }
    return PartialErrorToastListener(
      errorMessage: _error,
      hasCachedData: true,
      onRetry: _loadData,
      child: list,
    );
  }

  Widget _buildHistoryCard(FileInfo file, ThemeData theme) {
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.insert_drive_file_outlined,
      ),
      title: file.name,
      subtitle: Text(
        file.path,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        formatBytes(
          file.size,
          format: ByteSizeFormat.fixedGBTwoDecimals,
        ),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
