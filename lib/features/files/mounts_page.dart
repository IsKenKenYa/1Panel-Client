import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class MountsPage extends StatefulWidget {
  const MountsPage({super.key});

  @override
  State<MountsPage> createState() => _MountsPageState();
}

class _MountsPageState extends State<MountsPage> {
  List<FileMountInfo>? _mounts;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMounts();
  }

  Future<void> _loadMounts() async {
    try {
      final provider = context.read<FilesProvider>();
      final mounts = await provider.getMountInfo();
      if (mounted) {
        setState(() {
          _mounts = mounts;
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

  void _reload() {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    _loadMounts();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.filesMounts),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            tooltip: context.l10n.commonRefresh,
            onPressed: _reload,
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
    if (_isLoading) {
      return const AppSkeletonList();
    }

    if (_error != null) {
      return ModuleErrorStateWidget(
        message: _error,
        onRetry: _reload,
      );
    }

    final mounts = _mounts ?? const <FileMountInfo>[];
    if (mounts.isEmpty) {
      return ModuleEmptyStateWidget(
        icon: Icons.storage_outlined,
        title: l10n.commonEmpty,
      );
    }

    return ListView.builder(
      padding: AppDesignTokens.pagePadding,
      itemCount: mounts.length,
      itemBuilder: (context, index) {
        final mount = mounts[index];
        final usagePercent = mount.total > 0 ? (mount.used / mount.total) : 0.0;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppDesignTokens.listCardGap),
          child: AppCard(
            leading: const SectionEntryIconBadge(
              icon: Icons.storage_outlined,
              color: AppDesignTokens.accentTeal,
            ),
            title: mount.mountPoint,
            subtitle: Text('${mount.device} (${mount.fsType})'),
            trailing: IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: () {
                context.read<FilesProvider>().navigateTo(mount.mountPoint);
                Navigator.pop(context);
              },
              tooltip: l10n.filesActionOpen,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(value: usagePercent),
                const SizedBox(height: AppDesignTokens.spacingXs),
                Text(
                  '${formatBytes(mount.used, format: ByteSizeFormat.fixedGBTwoDecimals)} / '
                  '${formatBytes(mount.total, format: ByteSizeFormat.fixedGBTwoDecimals)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
