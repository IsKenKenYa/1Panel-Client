import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/features/toolbox/widgets/toolbox_snapshot_list.dart';
import 'package:onepanel_client/data/models/disk_management_models.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_disk_provider.dart';
import 'package:onepanel_client/features/toolbox/widgets/toolbox_sections_widget.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/snackbar_utils.dart';

class ToolboxDiskPage extends StatefulWidget {
  const ToolboxDiskPage({super.key});

  @override
  State<ToolboxDiskPage> createState() => _ToolboxDiskPageState();
}

class _ToolboxDiskPageState extends State<ToolboxDiskPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ToolboxDiskProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<ToolboxDiskProvider>();

    return ServerAwarePageScaffold(
      title: l10n.toolboxDiskTitle,
      actions: <Widget>[
        IconButton(
          onPressed: provider.isLoading ? null : provider.load,
          icon: const Icon(Icons.refresh_outlined),
          tooltip: l10n.commonRefresh,
        ),
      ],
      body: ToolboxSnapshotList(
        hasSnapshot: provider.hasSnapshot,
        isLoading: provider.isLoading,
        loadError: provider.loadError,
        onRetry: provider.load,
        children: <Widget>[
          if (provider.dependencies != null) ...<Widget>[
            _buildDependenciesBanner(context, provider.dependencies!),
            const SizedBox(height: 12),
          ],
          SectionCard(
            title: l10n.toolboxDiskOverviewTitle,
            padding: AppDesignTokens.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ToolboxInfoRowWidget(
                  label: l10n.toolboxDiskTotalDisksLabel,
                  value: provider.diskInfo.totalDisks.toString(),
                ),
                ToolboxInfoRowWidget(
                  label: l10n.toolboxDiskTotalCapacityLabel,
                  value: formatBytes(
                    provider.diskInfo.totalCapacity,
                    format: ByteSizeFormat.diskCapacity,
                  ),
                ),
              ],
            ),
          ),
          if (provider.diskInfo.unpartitionedDisks.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            _DiskSection(
              title: l10n.toolboxDiskUnpartitionedSectionTitle,
              items: provider.diskInfo.unpartitionedDisks
                  .map(
                    (DiskBasicInfo item) => DiskInfo(
                      device: item.device,
                      size: item.size,
                      model: item.model,
                      diskType: item.diskType,
                      isRemovable: item.isRemovable,
                      isSystem: item.isSystem,
                      filesystem: item.filesystem,
                      used: item.used,
                      avail: item.avail,
                      usePercent: item.usePercent,
                      mountPoint: item.mountPoint,
                      isMounted: item.isMounted,
                      serial: item.serial,
                    ),
                  )
                  .toList(growable: false),
              onPartition: _showPartitionDialog,
            ),
          ],
          if (provider.diskInfo.systemDisks.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            _DiskSection(
              title: l10n.toolboxDiskSystemSectionTitle,
              items: provider.diskInfo.systemDisks,
              isSystemSection: true,
              onUnmount: _handleUnmount,
              onMount: _showMountDialog,
            ),
          ],
          if (provider.dataDisks.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            _DiskSection(
              title: l10n.toolboxDiskDataSectionTitle,
              items: provider.dataDisks,
              onUnmount: _handleUnmount,
              onMount: _showMountDialog,
              onPartition: _showPartitionDialog,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDependenciesBanner(
    BuildContext context,
    PartitionDependencies dependencies,
  ) {
    final l10n = context.l10n;
    final color = dependencies.installed
        ? AppDesignTokens.success
        : AppDesignTokens.warning;
    return SectionCard(
      padding: AppDesignTokens.cardPadding,
      child: Row(
        children: <Widget>[
          Icon(
            dependencies.installed
                ? Icons.check_circle_outline
                : Icons.warning_amber_rounded,
            color: color,
          ),
          const SizedBox(width: AppDesignTokens.spacingSm),
          Expanded(
            child: Text(
              dependencies.installed
                  ? l10n.toolboxDiskDepsReadyTitle
                  : l10n.toolboxDiskDepsMissingTitle,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMountDialog(DiskBasicInfo disk) async {
    final l10n = context.l10n;
    final diskProvider = context.read<ToolboxDiskProvider>();
    final success = await showAdaptiveFormPanel<bool>(
      context,
      builder: (_) => _DiskMountForm(disk: disk, provider: diskProvider),
    );
    if (!mounted || success == null) return;
    SnackBarUtils.showSuccess(
      context,
      success
          ? l10n.toolboxDiskMountSuccess
          : (diskProvider.error ?? l10n.commonSaveFailed),
    );
  }

  Future<void> _showPartitionDialog(DiskInfo disk) async {
    final l10n = context.l10n;
    final diskProvider = context.read<ToolboxDiskProvider>();
    final success = await showAdaptiveFormPanel<bool>(
      context,
      builder: (_) => _DiskPartitionForm(disk: disk, provider: diskProvider),
    );
    if (!mounted || success == null) return;
    SnackBarUtils.showSuccess(
      context,
      success
          ? l10n.toolboxDiskPartitionSuccess
          : (diskProvider.error ?? l10n.commonSaveFailed),
    );
  }

  Future<void> _handleUnmount(DiskBasicInfo disk) async {
    final l10n = context.l10n;
    final diskProvider = context.read<ToolboxDiskProvider>();
    final success = await diskProvider.unmountDisk(
      DiskUnmountRequest(mountPoint: disk.mountPoint),
    );
    if (!mounted) return;
    SnackBarUtils.showSuccess(
      context,
      success
          ? l10n.toolboxDiskUnmountSuccess
          : (diskProvider.error ?? l10n.commonSaveFailed),
    );
  }
}

class _DiskMountForm extends StatefulWidget {
  const _DiskMountForm({required this.disk, required this.provider});

  final DiskBasicInfo disk;
  final ToolboxDiskProvider provider;

  @override
  State<_DiskMountForm> createState() => _DiskMountFormState();
}

class _DiskMountFormState extends State<_DiskMountForm> {
  late final _filesystemController = TextEditingController(
    text: widget.disk.filesystem.isEmpty ? 'ext4' : widget.disk.filesystem,
  );
  late final _mountPointController = TextEditingController(
    text: widget.disk.mountPoint,
  );
  bool _autoMount = true;
  bool _noFail = true;
  bool _saving = false;

  @override
  void dispose() {
    _filesystemController.dispose();
    _mountPointController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.toolboxDiskMountAction,
      isSaving: _saving,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _filesystemController,
            decoration: InputDecoration(
              labelText: l10n.toolboxDiskFilesystemLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _mountPointController,
            decoration: InputDecoration(
              labelText: l10n.toolboxDiskMountPointLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            value: _autoMount,
            onChanged: (value) => setState(() => _autoMount = value),
            title: Text(l10n.toolboxDiskAutoMountLabel),
          ),
          SwitchListTile(
            value: _noFail,
            onChanged: (value) => setState(() => _noFail = value),
            title: Text(l10n.toolboxDiskNoFailLabel),
          ),
        ],
      ),
      onConfirm: () async {
        if (_saving) return;
        setState(() => _saving = true);
        try {
          final success = await widget.provider.mountDisk(
            DiskMountRequest(
              device: widget.disk.device,
              filesystem: _filesystemController.text.trim(),
              mountPoint: _mountPointController.text.trim(),
              autoMount: _autoMount,
              noFail: _noFail,
            ),
          );
          if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop(success);
          }
        } finally {
          if (mounted) setState(() => _saving = false);
        }
      },
    );
  }
}

class _DiskPartitionForm extends StatefulWidget {
  const _DiskPartitionForm({required this.disk, required this.provider});

  final DiskInfo disk;
  final ToolboxDiskProvider provider;

  @override
  State<_DiskPartitionForm> createState() => _DiskPartitionFormState();
}

class _DiskPartitionFormState extends State<_DiskPartitionForm> {
  final _filesystemController = TextEditingController(text: 'ext4');
  final _mountPointController = TextEditingController();
  final _labelController = TextEditingController();
  bool _autoMount = true;
  bool _saving = false;

  @override
  void dispose() {
    _filesystemController.dispose();
    _mountPointController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.toolboxDiskPartitionAction,
      isSaving: _saving,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _filesystemController,
            decoration: InputDecoration(
              labelText: l10n.toolboxDiskFilesystemLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _mountPointController,
            decoration: InputDecoration(
              labelText: l10n.toolboxDiskMountPointLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _labelController,
            decoration: InputDecoration(
              labelText: l10n.toolboxDiskLabelLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            value: _autoMount,
            onChanged: (value) => setState(() => _autoMount = value),
            title: Text(l10n.toolboxDiskAutoMountLabel),
          ),
        ],
      ),
      onConfirm: () async {
        if (_saving) return;
        setState(() => _saving = true);
        try {
          final success = await widget.provider.partitionDisk(
            DiskPartitionRequest(
              device: widget.disk.device,
              filesystem: _filesystemController.text.trim(),
              mountPoint: _mountPointController.text.trim(),
              label: _labelController.text.trim(),
              autoMount: _autoMount,
            ),
          );
          if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop(success);
          }
        } finally {
          if (mounted) setState(() => _saving = false);
        }
      },
    );
  }
}

class _DiskSection extends StatelessWidget {
  const _DiskSection({
    required this.title,
    required this.items,
    this.isSystemSection = false,
    this.onMount,
    this.onUnmount,
    this.onPartition,
  });

  final String title;
  final List<DiskInfo> items;
  final bool isSystemSection;
  final Future<void> Function(DiskBasicInfo disk)? onMount;
  final Future<void> Function(DiskBasicInfo disk)? onUnmount;
  final Future<void> Function(DiskInfo disk)? onPartition;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SectionCard(
      title: title,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (index, disk) in items.indexed) ...[
            Padding(
              padding: AppDesignTokens.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SectionEntryIconBadge(
                        icon: Icons.storage_outlined,
                        color: AppDesignTokens.accentBlue,
                      ),
                      const SizedBox(width: AppDesignTokens.spacingMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              disk.device,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              disk.model.isEmpty
                                  ? disk.size
                                  : '${disk.size} · ${disk.model}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSystemSection) ...[
                        const SizedBox(width: AppDesignTokens.spacingSm),
                        StatusLabelWidget(
                          label: l10n.toolboxDiskSystemDiskTag,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ],
                  ),
                  if (disk.partitions.isEmpty) ...[
                    const SizedBox(height: AppDesignTokens.spacingSm),
                    Text(
                      '${l10n.toolboxDiskModelLabel}: '
                      '${disk.model.isEmpty ? '-' : disk.model}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (!isSystemSection &&
                      disk.partitions.isEmpty &&
                      !disk.isMounted &&
                      onPartition != null) ...[
                    const SizedBox(height: AppDesignTokens.spacingSm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () => onPartition!(disk),
                        icon: const Icon(Icons.add_circle_outline),
                        label: Text(l10n.toolboxDiskPartitionAction),
                      ),
                    ),
                  ],
                  ..._rowsFor(disk).map((DiskBasicInfo row) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.storage_outlined),
                      title: Text(row.device),
                      subtitle: Text(
                        '${l10n.toolboxDiskMountPointLabel}: ${row.mountPoint.isEmpty ? l10n.toolboxDiskUnmounted : row.mountPoint}\n'
                        '${l10n.toolboxDiskFilesystemLabel}: ${row.filesystem.isEmpty ? '-' : row.filesystem}',
                      ),
                      isThreeLine: true,
                      trailing: row.isMounted
                          ? TextButton(
                              onPressed: () => onUnmount?.call(row),
                              child: Text(l10n.toolboxDiskUnmountAction),
                            )
                          : TextButton(
                              onPressed: () => onMount?.call(row),
                              child: Text(l10n.toolboxDiskMountAction),
                            ),
                    );
                  }),
                ],
              ),
            ),
            if (index < items.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                indent: AppDesignTokens.spacingLg,
                endIndent: AppDesignTokens.spacingLg,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
          ],
        ],
      ),
    );
  }

  List<DiskBasicInfo> _rowsFor(DiskInfo disk) {
    if (disk.partitions.isNotEmpty) {
      return disk.partitions;
    }
    return <DiskBasicInfo>[
      DiskBasicInfo(
        device: disk.device,
        size: disk.size,
        model: disk.model,
        diskType: disk.diskType,
        isRemovable: disk.isRemovable,
        isSystem: disk.isSystem,
        filesystem: disk.filesystem,
        used: disk.used,
        avail: disk.avail,
        usePercent: disk.usePercent,
        mountPoint: disk.mountPoint,
        isMounted: disk.isMounted,
        serial: disk.serial,
      ),
    ];
  }
}
