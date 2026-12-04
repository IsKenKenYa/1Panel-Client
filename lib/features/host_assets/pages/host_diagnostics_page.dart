import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/host_asset_repository.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// 主机运行时诊断页。
/// 对齐前端 `host/process/diagnostics`：诊断摘要、goroutine 转储、性能剖析采集。
class HostDiagnosticsPage extends StatefulWidget {
  const HostDiagnosticsPage({super.key});

  @override
  State<HostDiagnosticsPage> createState() => _HostDiagnosticsPageState();
}

class _HostDiagnosticsPageState extends State<HostDiagnosticsPage> {
  Map<String, dynamic>? _summary;
  String? _goroutines;
  bool _isLoading = true;
  bool _isCapturing = false;
  String? _error;
  String _profileType = 'cpu';
  int _profileDuration = 15;

  static const List<String> _profileTypes = <String>[
    'cpu',
    'heap',
    'goroutine',
    'mutex',
    'block',
    'trace',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final repository = HostAssetRepository();
      final summary = await repository.getDiagnosticsSummary();
      final goroutines = await repository.getDiagnosticsGoroutines();
      if (mounted) {
        setState(() {
          _summary = summary;
          _goroutines = goroutines;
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

  Future<void> _captureProfile() async {
    setState(() => _isCapturing = true);
    try {
      await HostAssetRepository().createRuntimeProfile(
        type: _profileType,
        duration: _profileDuration,
      );
      if (mounted) {
        SnackBarUtils.showSuccess(
            context, context.l10n.hostDiagnosticsCaptureDone);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
            context, ErrorMessageUtils.userFacingMessage(e));
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.hostDiagnosticsTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _load,
          ),
        ],
      ),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        errorMessage: _error,
        onRetry: _load,
        child: RefreshIndicator(
          onRefresh: _load,
          child: AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: ListView(
              padding: AppDesignTokens.scrollPagePadding(context),
              children: [
                SectionPropertyList(
                  title: l10n.hostDiagnosticsSummary,
                  properties: [
                    if (_summary == null || _summary!.isEmpty)
                      SectionProperty(label: l10n.commonEmpty, value: '-')
                    else
                      for (final entry in _summary!.entries)
                        SectionProperty(
                          label: entry.key,
                          value: entry.value.toString(),
                        ),
                  ],
                ),
                const SizedBox(height: AppDesignTokens.spacingLg),
                SectionCard(
                  title: l10n.hostDiagnosticsCaptureTitle,
                  padding: AppDesignTokens.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final type in _profileTypes)
                            ChoiceChip(
                              label: Text(type),
                              selected: _profileType == type,
                              onSelected: _isCapturing
                                  ? null
                                  : (_) => setState(() => _profileType = type),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppDesignTokens.spacingSm),
                      Row(
                        children: [
                          Text(l10n.hostDiagnosticsDuration),
                          Expanded(
                            child: Slider(
                              value: _profileDuration.toDouble(),
                              min: 5,
                              max: 60,
                              divisions: 11,
                              label: '$_profileDuration s',
                              onChanged: _isCapturing
                                  ? null
                                  : (value) => setState(
                                        () => _profileDuration = value.round(),
                                      ),
                            ),
                          ),
                          Text('$_profileDuration s'),
                        ],
                      ),
                      const SizedBox(height: AppDesignTokens.spacingSm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _isCapturing ? null : _captureProfile,
                          icon: _isCapturing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.bolt),
                          label: Text(l10n.hostDiagnosticsCapture),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingLg),
                SectionCard(
                  title: l10n.hostDiagnosticsGoroutines,
                  padding: AppDesignTokens.cardPadding,
                  child: SelectableText(
                    _goroutines?.isEmpty == true
                        ? l10n.commonEmpty
                        : (_goroutines ?? ''),
                    maxLines: 14,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
