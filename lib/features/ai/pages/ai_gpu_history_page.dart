import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/repositories/monitor_repository.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// AI GPU monitor history page.
/// Mirrors frontend's gpu/history page: shows GPU utilization time-series chart.
class AiGpuHistoryPage extends StatefulWidget {
  const AiGpuHistoryPage({super.key});

  @override
  State<AiGpuHistoryPage> createState() => _AiGpuHistoryPageState();
}

class _AiGpuHistoryPageState extends State<AiGpuHistoryPage> {
  final MonitorRepository _repo = MonitorRepository();
  Map<String, dynamic> _gpuData = const <String, dynamic>{};
  String _deviceLabel = '';
  int _sampleCount = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadGpuHistory();
  }

  Future<void> _loadGpuHistory() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      // 服务端要求 history 查询必须带设备，先取设备再查序列；
      // 没有 GPU 时直接显示空态，不发起必然失败的请求。
      final client = await ApiClientManager.instance.getCurrentClient();
      final options = await _repo.getGpuOptionsRaw(client);
      final device = MonitorRepository.firstGpuDevice(options);
      if (device == null) {
        if (mounted) {
          setState(() {
            _gpuData = const <String, dynamic>{};
            _deviceLabel = '';
            _sampleCount = 0;
            _isLoading = false;
          });
        }
        return;
      }
      final now = DateTime.now();
      final startTime = now.subtract(const Duration(hours: 1));
      final result = await _repo.searchGpuRaw(client, <String, dynamic>{
        'startTime': startTime.toUtc().toIso8601String(),
        'endTime': now.toUtc().toIso8601String(),
        'deviceID': device.deviceId,
        'productName': device.productName,
        'legacy': device.legacy,
      });
      if (mounted) {
        setState(() {
          _gpuData = result;
          _deviceLabel = device.productName.isNotEmpty
              ? device.productName
              : device.deviceId;
          _sampleCount = (result['sampleCount'] as num?)?.toInt() ?? 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() { _error = ErrorMessageUtils.userFacingMessage(e); _isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entries = <MapEntry<String, dynamic>>[
      for (final entry in _gpuData.entries)
        if (entry.value is List && (entry.value as List).isNotEmpty) entry,
    ];
    final isEmpty = _gpuData.isEmpty || _sampleCount == 0 || entries.isEmpty;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.aiGpuHistoryTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _loadGpuHistory,
          ),
        ],
      ),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        isEmpty: isEmpty,
        errorMessage: _error,
        onRetry: _loadGpuHistory,
        emptyIcon: Icons.memory_outlined,
        emptyTitle: l10n.aiGpuHistoryEmpty,
        child: _seriesList(context, entries),
      ),
    );
  }

  /// 把 `{memoryActivity, computeUtil, ...}` 序列逐项列出最后采样值。
  Widget _seriesList(
    BuildContext context,
    List<MapEntry<String, dynamic>> entries,
  ) {
    final spec = AdaptiveLayoutSpec.of(context);
    return RefreshIndicator(
      onRefresh: _loadGpuHistory,
      child: AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: ListView(
          padding: AppDesignTokens.scrollPagePadding(context),
          children: [
            SectionPropertyList(
              title: _deviceLabel,
              description: '$_sampleCount samples',
              properties: [
                for (final entry in entries)
                  SectionProperty(
                    label: _seriesLabel(entry.key),
                    value: (entry.value as List).last == null
                        ? '--'
                        : '${(entry.value as List).last}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _seriesLabel(String key) {
    switch (key) {
      case 'memoryActivity':
        return 'Memory activity';
      case 'computeUtil':
        return 'Compute util';
      case 'encoderUtil':
        return 'Encoder util';
      case 'decoderUtil':
        return 'Decoder util';
      case 'jpegUtil':
        return 'JPEG util';
      case 'hotspotTemperature':
        return 'Hotspot temperature';
      case 'fanRPM':
        return 'Fan RPM';
      case 'hbmUsed':
        return 'HBM used';
      case 'hbmTotal':
        return 'HBM total';
      default:
        return key;
    }
  }
}
