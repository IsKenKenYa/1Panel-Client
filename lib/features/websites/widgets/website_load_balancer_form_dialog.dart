import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// 负载均衡调度算法选项，与上游 `getAlgorithms` 及写通道校验一致。
const List<String> kLoadBalancerAlgorithms = <String>[
  'default',
  'ip_hash',
  'least_conn',
];

/// 上游服务器状态策略选项。
const List<String> kLoadBalancerFlags = <String>['', 'down', 'backup'];

/// 失败超时单位，与上游 `Units` 的取值一致。
const List<String> kLoadBalancerFailTimeoutUnits = <String>[
  's',
  'm',
  'h',
  'd',
  'w',
  'M',
  'y',
];

/// 弹出一个负载均衡规则表单；返回创建或更新请求体，取消返回 null。
///
/// [existing] 非空时进入编辑模式，名称固定，算法与服务器可调整。
Future<Map<String, dynamic>?> showWebsiteLoadBalancerFormDialog(
  BuildContext context, {
  required int websiteId,
  Map<String, dynamic>? existing,
}) {
  return showAppDialog<Map<String, dynamic>>(
    context,
    builder: (_) => _LoadBalancerFormDialog(
      websiteId: websiteId,
      existing: existing,
    ),
  );
}

class _ServerDraft {
  _ServerDraft({
    String server = '',
    int weight = 0,
    int maxFails = 0,
    int maxConns = 0,
    int failTimeout = 0,
    String unit = 's',
    this.flag = '',
  }) : serverController = TextEditingController(text: server),
       weightController = TextEditingController(
         text: weight > 0 ? '$weight' : '',
       ),
       maxFailsController = TextEditingController(
         text: maxFails > 0 ? '$maxFails' : '',
       ),
       maxConnsController = TextEditingController(
         text: maxConns > 0 ? '$maxConns' : '',
       ),
       failTimeoutController = TextEditingController(
         text: failTimeout > 0 ? '$failTimeout' : '',
       ),
       unit = unit.isEmpty ? 's' : unit;

  final TextEditingController serverController;
  final TextEditingController weightController;
  final TextEditingController maxFailsController;
  final TextEditingController maxConnsController;
  final TextEditingController failTimeoutController;
  String unit;
  String flag;
  String? serverError;
  String? weightError;
  String? maxFailsError;
  String? maxConnsError;
  String? failTimeoutError;

  void dispose() {
    serverController.dispose();
    weightController.dispose();
    maxFailsController.dispose();
    maxConnsController.dispose();
    failTimeoutController.dispose();
  }
}

class _LoadBalancerFormDialog extends StatefulWidget {
  const _LoadBalancerFormDialog({
    required this.websiteId,
    this.existing,
  });

  final int websiteId;
  final Map<String, dynamic>? existing;

  @override
  State<_LoadBalancerFormDialog> createState() =>
      _LoadBalancerFormDialogState();
}

class _LoadBalancerFormDialogState extends State<_LoadBalancerFormDialog> {
  final _nameController = TextEditingController();
  final List<_ServerDraft> _servers = <_ServerDraft>[];
  String _algorithm = 'default';
  String? _nameError;
  String? _serversError;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing['name']?.toString() ?? '';
      _algorithm = _normalizeAlgorithm(existing['algorithm']?.toString());
      final rawServers = existing['servers'];
      if (rawServers is List) {
        for (final raw in rawServers.whereType<Map>()) {
          _servers.add(
            _ServerDraft(
              server: raw['server']?.toString() ?? '',
              weight: _intOf(raw['weight']),
              maxFails: _intOf(raw['maxFails']),
              maxConns: _intOf(raw['maxConns']),
              failTimeout: _intOf(raw['failTimeout']),
              unit: raw['failTimeoutUnit']?.toString() ?? 's',
              flag: raw['flag']?.toString() ?? '',
            ),
          );
        }
      }
    }
    if (_servers.isEmpty) {
      _servers.add(_ServerDraft());
    }
    _dropIpHashBackupFlags();
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (final server in _servers) {
      server.dispose();
    }
    super.dispose();
  }

  String _normalizeAlgorithm(String? value) {
    final trimmed = value?.trim() ?? '';
    return kLoadBalancerAlgorithms.contains(trimmed) ? trimmed : 'default';
  }

  int _intOf(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('${value ?? ''}') ?? 0;
  }

  void _dropIpHashBackupFlags() {
    if (_algorithm != 'ip_hash') {
      return;
    }
    for (final server in _servers) {
      if (server.flag == 'backup') {
        server.flag = '';
      }
    }
  }

  String? _parseRange(
    TextEditingController controller,
    int max,
    String rangeMessage,
  ) {
    final text = controller.text.trim();
    if (text.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(text);
    if (parsed == null || parsed < 0 || parsed > max) {
      return rangeMessage;
    }
    return null;
  }

  int _valueOf(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) {
      return 0;
    }
    return int.tryParse(text) ?? 0;
  }

  void _submit(AppLocalizations l10n) {
    final name = _nameController.text.trim();
    final servers = <Map<String, dynamic>>[];
    var hasError = false;
    final seen = <String>{};
    String? serversError;

    for (final server in _servers) {
      final address = server.serverController.text.trim();
      server.serverError = address.isEmpty
          ? l10n.websitesLoadBalanceServerRequired
          : null;
      if (address.isNotEmpty && !seen.add(address)) {
        serversError ??= l10n.websitesLoadBalanceDuplicateServer;
      }
      server.weightError = _parseRange(
        server.weightController,
        100,
        l10n.websitesLoadBalanceWeightRange,
      );
      server.maxFailsError = _parseRange(
        server.maxFailsController,
        1000,
        l10n.websitesLoadBalanceMaxFailsRange,
      );
      server.maxConnsError = _parseRange(
        server.maxConnsController,
        10000,
        l10n.websitesLoadBalanceMaxConnsRange,
      );
      server.failTimeoutError = _parseRange(
        server.failTimeoutController,
        300,
        l10n.websitesLoadBalanceFailTimeoutRange,
      );
      servers.add(<String, dynamic>{
        'server': address,
        'weight': _valueOf(server.weightController),
        'maxFails': _valueOf(server.maxFailsController),
        'maxConns': _valueOf(server.maxConnsController),
        'failTimeout': _valueOf(server.failTimeoutController),
        'failTimeoutUnit': server.unit,
        'flag': server.flag,
      });
    }

    if (_algorithm == 'ip_hash' &&
        servers.any((server) => server['flag'] == 'backup')) {
      serversError ??= l10n.websitesLoadBalanceIpHashBackup;
    }

    setState(() {
      _nameError = name.isEmpty ? l10n.websitesLoadBalanceNameRequired : null;
      _serversError = serversError;
    });
    for (final server in _servers) {
      if (server.serverError != null ||
          server.weightError != null ||
          server.maxFailsError != null ||
          server.maxConnsError != null ||
          server.failTimeoutError != null) {
        hasError = true;
      }
    }
    if (_nameError != null || _serversError != null || hasError) {
      return;
    }

    Navigator.of(context).pop(<String, dynamic>{
      'websiteID': widget.websiteId,
      'name': name,
      'algorithm': _algorithm,
      'servers': servers,
    });
  }

  void _addServer() {
    setState(() {
      _servers.add(_ServerDraft());
      _serversError = null;
    });
  }

  void _removeServer(int index) {
    setState(() {
      _servers.removeAt(index).dispose();
      _serversError = null;
    });
  }

  Widget _buildServerBlock(
    BuildContext context,
    AppLocalizations l10n,
    int index,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final server = _servers[index];
    final flagItems = <DropdownMenuItem<String>>[
      DropdownMenuItem(
        value: '',
        child: Text(l10n.websitesLoadBalanceFlagNone),
      ),
      DropdownMenuItem(
        value: 'down',
        child: Text(l10n.websitesLoadBalanceFlagDown),
      ),
      if (_algorithm != 'ip_hash')
        DropdownMenuItem(
          value: 'backup',
          child: Text(l10n.websitesLoadBalanceFlagBackup),
        ),
    ];
    final selectedFlag = flagItems.any((item) => item.value == server.flag)
        ? server.flag
        : '';
    return Container(
      margin: const EdgeInsets.only(bottom: AppDesignTokens.spacingMd),
      padding: const EdgeInsets.all(AppDesignTokens.spacingMd),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${l10n.websitesLoadBalanceServerLabel} ${index + 1}',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (_servers.length > 1)
                IconButton(
                  tooltip: l10n.websitesLoadBalanceRemoveServer,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _removeServer(index),
                ),
            ],
          ),
          TextField(
            controller: server.serverController,
            decoration: InputDecoration(
              labelText: l10n.websitesLoadBalanceServerLabel,
              errorText: server.serverError,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: server.weightController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.websitesLoadBalanceWeightLabel,
                    errorText: server.weightError,
                  ),
                ),
              ),
              const SizedBox(width: AppDesignTokens.spacingSm),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: selectedFlag,
                  decoration: InputDecoration(
                    labelText: l10n.websitesLoadBalanceFlagLabel,
                  ),
                  items: flagItems,
                  onChanged: (value) => setState(
                    () => server.flag = value ?? '',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: server.maxFailsController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.websitesLoadBalanceMaxFailsLabel,
                    errorText: server.maxFailsError,
                  ),
                ),
              ),
              const SizedBox(width: AppDesignTokens.spacingSm),
              Expanded(
                child: TextField(
                  controller: server.maxConnsController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.websitesLoadBalanceMaxConnsLabel,
                    errorText: server.maxConnsError,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: server.failTimeoutController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.websitesLoadBalanceFailTimeoutLabel,
                    errorText: server.failTimeoutError,
                  ),
                ),
              ),
              const SizedBox(width: AppDesignTokens.spacingSm),
              SizedBox(
                width: 92,
                child: DropdownButtonFormField<String>(
                  initialValue: kLoadBalancerFailTimeoutUnits.contains(server.unit)
                      ? server.unit
                      : 's',
                  decoration: const InputDecoration(labelText: 'Unit'),
                  items: <DropdownMenuItem<String>>[
                    for (final unit in kLoadBalancerFailTimeoutUnits)
                      DropdownMenuItem(value: unit, child: Text(unit)),
                  ],
                  onChanged: (value) => setState(
                    () => server.unit = value ?? 's',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormDialog(
      title: _isEdit
          ? l10n.websitesLoadBalanceEditTitle
          : l10n.websitesLoadBalanceCreateTitle,
      onConfirm: () async => _submit(l10n),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _nameController,
            enabled: !_isEdit,
            decoration: InputDecoration(
              labelText: l10n.commonName,
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          DropdownButtonFormField<String>(
            initialValue: _algorithm,
            decoration: InputDecoration(
              labelText: l10n.websitesLoadBalanceAlgorithmLabel,
            ),
            items: <DropdownMenuItem<String>>[
              DropdownMenuItem(
                value: 'default',
                child: Text(l10n.websitesLoadBalanceAlgorithmDefault),
              ),
              DropdownMenuItem(
                value: 'ip_hash',
                child: Text(l10n.websitesLoadBalanceAlgorithmIpHash),
              ),
              DropdownMenuItem(
                value: 'least_conn',
                child: Text(l10n.websitesLoadBalanceAlgorithmLeastConn),
              ),
            ],
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() {
                _algorithm = value;
                _serversError = null;
                _dropIpHashBackupFlags();
              });
            },
          ),
          if (_serversError != null) ...<Widget>[
            const SizedBox(height: AppDesignTokens.spacingSm),
            Text(
              _serversError!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
            ),
          ],
          const SizedBox(height: AppDesignTokens.spacingMd),
          for (var index = 0; index < _servers.length; index++)
            _buildServerBlock(context, l10n, index),
          OutlinedButton.icon(
            onPressed: _addServer,
            icon: const Icon(Icons.add_outlined),
            label: Text(l10n.websitesLoadBalanceAddServer),
          ),
        ],
      ),
    );
  }
}
