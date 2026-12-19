import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/websites/website_dns_record_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/features/websites/providers/website_dns_records_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// DNS 解析记录管理页面（V2.6.1：`/websites/dns/record*`）。
class WebsiteDnsRecordsPage extends StatelessWidget {
  const WebsiteDnsRecordsPage({
    super.key,
    required this.accountId,
    required this.accountName,
    this.accountType = '',
    this.service,
    this.provider,
  });

  final int accountId;
  final String accountName;
  final String accountType;
  final WebsiteDnsRecordService? service;
  final WebsiteDnsRecordsProvider? provider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final active = provider ??
            WebsiteDnsRecordsProvider(
              accountId: accountId,
              service: service,
            );
        active.loadZones();
        return active;
      },
      child: _WebsiteDnsRecordsBody(
        accountName: accountName,
        accountType: accountType,
      ),
    );
  }
}

class _WebsiteDnsRecordsBody extends StatelessWidget {
  const _WebsiteDnsRecordsBody({
    required this.accountName,
    required this.accountType,
  });

  final String accountName;
  final String accountType;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.websiteDnsRecordsTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: () {
              final provider = context.read<WebsiteDnsRecordsProvider>();
              if (provider.state.selectedZone == null) {
                provider.loadZones();
              } else {
                provider.loadRecords();
              }
            },
          ),
        ],
      ),
      floatingActionButton: Consumer<WebsiteDnsRecordsProvider>(
        builder: (context, provider, _) {
          final canCreate =
              provider.state.selectedZone != null && !provider.state.isSubmitting;
          if (!canCreate) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            heroTag: 'website_dns_records_create',
            onPressed: () => _openRecordForm(context, provider),
            icon: const Icon(Icons.add_outlined),
            label: Text(l10n.commonCreate),
          );
        },
      ),
      body: Consumer<WebsiteDnsRecordsProvider>(
        builder: (context, provider, _) {
          final state = provider.state;
          return AsyncStatePageBodyWidget(
            isLoading: state.isLoadingZones && state.zones.isEmpty,
            errorMessage: state.zones.isEmpty ? state.error : null,
            onRetry: provider.loadZones,
            child: PartialErrorToastListener(
              errorMessage: state.zones.isNotEmpty ? state.error : null,
              hasCachedData: state.zones.isNotEmpty,
              onRetry: provider.loadRecords,
              child: AdaptiveWidthContainer(
                maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
                padding: AppDesignTokens.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionCard(
                      padding: AppDesignTokens.cardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            accountType.isEmpty
                                ? accountName
                                : '$accountName ($accountType)',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppDesignTokens.spacingSm),
                          if (state.zones.isEmpty)
                            Text(l10n.websiteDnsRecordsEmptyZones)
                          else
                            DropdownButtonFormField<String>(
                              key: ValueKey<String?>(state.selectedZone?.id),
                              initialValue: state.selectedZone?.id,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.websiteDnsRecordsZoneLabel,
                              ),
                              items: [
                                for (final zone in state.zones)
                                  DropdownMenuItem<String>(
                                    value: zone.id,
                                    child: Text(zone.name),
                                  ),
                              ],
                              onChanged: (zoneId) {
                                if (zoneId == null) return;
                                final matched = state.zones.firstWhere(
                                  (z) => z.id == zoneId,
                                  orElse: () => state.zones.first,
                                );
                                provider.selectZone(matched);
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDesignTokens.spacingMd),
                    Expanded(
                      child: state.isLoadingRecords && state.records.isEmpty
                          ? const Center(child: CircularProgressIndicator())
                          : state.records.isEmpty
                              ? ModuleEmptyStateWidget(
                                  icon: Icons.dns_outlined,
                                  title: l10n.websiteDnsRecordsEmpty,
                                )
                              : ListView.separated(
                                  itemCount: state.records.length,
                                  separatorBuilder: (_, _) => const SizedBox(
                                    height: AppDesignTokens.spacingSm,
                                  ),
                                  itemBuilder: (context, index) {
                                    final record = state.records[index];
                                    return _DnsRecordCard(
                                      record: record,
                                      isZh: isZh,
                                      showProxied: accountType == 'CloudFlare',
                                      disabled: state.isSubmitting,
                                      onEdit: record.readOnly
                                          ? null
                                          : () => _openRecordForm(
                                                context,
                                                provider,
                                                existing: record,
                                              ),
                                      onDelete: record.readOnly ||
                                              record.deleteProtected
                                          ? null
                                          : () => _confirmDelete(
                                                context,
                                                provider,
                                                record,
                                              ),
                                    );
                                  },
                                ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openRecordForm(
    BuildContext context,
    WebsiteDnsRecordsProvider provider, {
    DnsRecord? existing,
  }) async {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final result = await showAdaptiveFormPanel<_DnsRecordFormResult>(
      context,
      builder: (_) => _DnsRecordFormDialog(
        isZh: isZh,
        isCloudFlare: accountType == 'CloudFlare',
        existing: existing,
      ),
    );
    if (result == null || !context.mounted) return;
    final ok = existing == null
        ? await provider.createRecord(
            name: result.name,
            type: result.type,
            value: result.value,
            ttl: result.ttl,
            priority: result.priority,
            proxied: result.proxied,
            remark: result.remark,
          )
        : await provider.updateRecord(
            id: existing.id,
            name: result.name,
            type: result.type,
            value: result.value,
            ttl: result.ttl,
            priority: result.priority,
            proxied: result.proxied,
            remark: result.remark,
          );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.websitesOperateSuccess);
    } else {
      SnackBarUtils.showError(
        context,
        provider.state.error ?? context.l10n.websitesOperateFailed,
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WebsiteDnsRecordsProvider provider,
    DnsRecord record,
  ) async {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: isZh
          ? '确认删除 ${record.name.isEmpty ? '@' : record.name} (${record.type}) 解析记录吗？'
          : 'Delete ${record.name.isEmpty ? '@' : record.name} (${record.type}) record?',
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await provider.deleteRecord(record);
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.websitesOperateSuccess);
    } else {
      SnackBarUtils.showError(
        context,
        provider.state.error ?? l10n.websitesOperateFailed,
      );
    }
  }
}

class _DnsRecordCard extends StatelessWidget {
  const _DnsRecordCard({
    required this.record,
    required this.isZh,
    required this.showProxied,
    required this.disabled,
    this.onEdit,
    this.onDelete,
  });

  final DnsRecord record;
  final bool isZh;
  final bool showProxied;
  final bool disabled;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title =
        '${record.type}${record.alias ? ' (Alias)' : ''} · ${record.name.isEmpty ? '@' : record.name}';
    final metaParts = <String>[
      record.value,
      if (!record.alias) 'TTL ${record.ttl}',
      if (record.type == 'MX') 'MX ${record.priority}',
      if (showProxied && record.proxied) l10n.websiteDnsRecordsProxied,
      if (record.line?.isNotEmpty == true) record.line!,
      if (record.remark.isNotEmpty) record.remark,
    ];
    return AppCard(
      leading: const SectionEntryIconBadge(icon: Icons.dns_outlined),
      title: title,
      subtitle: Text(
        metaParts.join(' · '),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Wrap(
        spacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (record.readOnly)
            Chip(
              label: Text(l10n.websiteDnsRecordsReadOnly),
            ),
          if (onEdit != null)
            IconButton(
              onPressed: disabled ? null : onEdit,
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.commonEdit,
            ),
          if (onDelete != null)
            IconButton(
              onPressed: disabled ? null : onDelete,
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.commonDelete,
            ),
        ],
      ),
    );
  }
}

class _DnsRecordFormResult {
  const _DnsRecordFormResult({
    required this.name,
    required this.type,
    required this.value,
    this.ttl,
    this.priority,
    required this.proxied,
    required this.remark,
  });

  final String name;
  final String type;
  final String value;
  final int? ttl;
  final int? priority;
  final bool proxied;
  final String remark;
}

class _DnsRecordFormDialog extends StatefulWidget {
  const _DnsRecordFormDialog({
    required this.isZh,
    required this.isCloudFlare,
    this.existing,
  });

  final bool isZh;
  final bool isCloudFlare;
  final DnsRecord? existing;

  @override
  State<_DnsRecordFormDialog> createState() => _DnsRecordFormDialogState();
}

class _DnsRecordFormDialogState extends State<_DnsRecordFormDialog> {
  static const _recordTypes = <String>[
    'A',
    'AAAA',
    'CNAME',
    'TXT',
    'MX',
    'NS',
    'CAA',
    'SRV',
  ];

  late String _type;
  late final TextEditingController _nameController;
  late final TextEditingController _valueController;
  late final TextEditingController _ttlController;
  late final TextEditingController _priorityController;
  late final TextEditingController _remarkController;
  late bool _proxied;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type.isNotEmpty == true ? existing!.type : 'A';
    _nameController = TextEditingController(text: existing?.name ?? '');
    _valueController = TextEditingController(text: existing?.value ?? '');
    _ttlController = TextEditingController(
      text: existing != null ? existing.ttl.toString() : '',
    );
    _priorityController = TextEditingController(
      text: existing != null && existing.type == 'MX'
          ? existing.priority.toString()
          : '',
    );
    _remarkController = TextEditingController(text: existing?.remark ?? '');
    _proxied = existing?.proxied ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _valueController.dispose();
    _ttlController.dispose();
    _priorityController.dispose();
    _remarkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final types = <String>{..._recordTypes, _type}.toList(growable: false);
    return AppFormPanel(
      title: widget.existing == null
          ? l10n.websiteDnsRecordsCreateTitle
          : l10n.websiteDnsRecordsEditTitle,
      onConfirm: () async {
        final value = _valueController.text.trim();
        if (value.isEmpty) return;
        final ttlText = _ttlController.text.trim();
        final ttl = ttlText.isEmpty ? null : int.tryParse(ttlText);
        if (ttlText.isNotEmpty && (ttl == null || ttl < 0)) {
          SnackBarUtils.showInfo(
            context,
            'TTL must be a non-negative integer',
          );
          return;
        }
        final priorityText = _priorityController.text.trim();
        final priority =
            _type == 'MX' && priorityText.isNotEmpty
                ? int.tryParse(priorityText)
                : null;
        if (_type == 'MX' &&
            priorityText.isNotEmpty &&
            (priority == null || priority < 0)) {
          SnackBarUtils.showInfo(
            context,
            'MX priority must be a non-negative integer',
          );
          return;
        }
        Navigator.of(context).pop(
          _DnsRecordFormResult(
            name: _nameController.text.trim(),
            type: _type,
            value: value,
            ttl: ttl,
            priority: priority,
            proxied: widget.isCloudFlare ? _proxied : false,
            remark: _remarkController.text.trim(),
          ),
        );
      },
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration:
                InputDecoration(labelText: l10n.websiteDnsRecordsTypeLabel),
            items: [
              for (final type in types)
                DropdownMenuItem<String>(value: type, child: Text(type)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _type = value);
            },
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: l10n.websiteDnsRecordsHostLabel,
              hintText: '@',
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _valueController,
            decoration: InputDecoration(
              labelText: l10n.websiteDnsRecordsValueLabel,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _ttlController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'TTL',
              hintText: l10n.websiteDnsRecordsTtlHint,
            ),
          ),
          if (_type == 'MX') ...[
            const SizedBox(height: AppDesignTokens.spacingSm),
            TextField(
              controller: _priorityController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.websiteDnsRecordsPriorityLabel,
              ),
            ),
          ],
          if (widget.isCloudFlare) ...[
            const SizedBox(height: AppDesignTokens.spacingSm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.websiteDnsRecordsProxied),
              value: _proxied,
              onChanged: (value) => setState(() => _proxied = value),
            ),
          ],
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _remarkController,
            decoration: InputDecoration(
              labelText: l10n.commonDescription,
            ),
          ),
        ],
      ),
    );
  }
}
