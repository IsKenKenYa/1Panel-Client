import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/features/settings/services/api_diagnostics_service.dart';

enum _ApiTestResultKind {
  none,
  loadConfigFailed,
  noConfig,
  success,
  failure,
}

class ApiTestPage extends StatefulWidget {
  const ApiTestPage({super.key});

  @override
  State<ApiTestPage> createState() => _ApiTestPageState();
}

class _ApiTestPageState extends State<ApiTestPage> {
  bool _isLoading = false;
  ApiConfig? _currentConfig;
  _ApiTestResultKind _resultKind = _ApiTestResultKind.none;
  int? _resultStatusCode;
  String _resultBody = '';
  String _selectedEndpoint = ApiDiagnosticsService.endpoints.first;

  @override
  void initState() {
    super.initState();
    _loadCurrentConfig();
  }

  Future<void> _loadCurrentConfig() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final config = await ApiDiagnosticsService.currentServer();
      if (!mounted) return;
      setState(() {
        _currentConfig = config;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _currentConfig = null;
        _isLoading = false;
        _resultKind = _ApiTestResultKind.loadConfigFailed;
        _resultStatusCode = null;
        _resultBody = ErrorMessageUtils.userFacingMessage(e, maxLength: 400);
      });
    }
  }

  Future<void> _testApi() async {
    if (_currentConfig == null) {
      setState(() {
        _resultKind = _ApiTestResultKind.noConfig;
        _resultStatusCode = null;
        _resultBody = '';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _resultKind = _ApiTestResultKind.none;
      _resultStatusCode = null;
      _resultBody = '';
    });

    try {
      final response = await ApiDiagnosticsService.check(
        _currentConfig!,
        _selectedEndpoint,
      );
      if (!mounted) return;

      setState(() {
        _resultKind = _ApiTestResultKind.success;
        _resultStatusCode = response.statusCode;
        _resultBody = _formatJson(response.data);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resultKind = _ApiTestResultKind.failure;
        _resultStatusCode = null;
        _resultBody = ErrorMessageUtils.userFacingMessage(e, maxLength: 400);
        _isLoading = false;
      });
    }
  }

  String _formatResult(AppLocalizations l10n) {
    switch (_resultKind) {
      case _ApiTestResultKind.none:
        return '';
      case _ApiTestResultKind.loadConfigFailed:
        return l10n.apiTestLoadConfigFailed(
          ErrorMessageUtils.localizeMessage(_resultBody, l10n),
        );
      case _ApiTestResultKind.noConfig:
        return l10n.apiTestPleaseConfigure;
      case _ApiTestResultKind.success:
        return l10n.apiTestRequestSuccess(
          '${_resultStatusCode ?? '-'}',
          _resultBody,
        );
      case _ApiTestResultKind.failure:
        return l10n.apiTestRequestFailed(
          ErrorMessageUtils.localizeMessage(_resultBody, l10n),
        );
    }
  }

  String _formatJson(dynamic json) {
    try {
      const encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(json);
    } catch (e) {
      return json.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ApiTestView(
      config: _currentConfig,
      isLoading: _isLoading,
      result: _formatResult(context.l10n),
      selectedEndpoint: _selectedEndpoint,
      onRefresh: _loadCurrentConfig,
      onTest: _testApi,
      onEndpointChanged: (value) => setState(() => _selectedEndpoint = value),
    );
  }
}

class ApiTestView extends StatelessWidget {
  const ApiTestView({
    super.key,
    required this.config,
    required this.selectedEndpoint,
    required this.onEndpointChanged,
    required this.onRefresh,
    required this.onTest,
    this.isLoading = false,
    this.result = '',
  });

  final ApiConfig? config;
  final String selectedEndpoint;
  final ValueChanged<String> onEndpointChanged;
  final VoidCallback onRefresh;
  final VoidCallback onTest;
  final bool isLoading;
  final String result;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.settingsApiTestTitle),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.apiTestCurrentConfigTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (config != null) ...[
                            _buildInfoLine(l10n.apiTestConfigName(config!.name)),
                            _buildInfoLine(l10n.apiTestConfigUrl(config!.url)),
                            _buildInfoLine(
                              l10n.apiTestConfigKey(
                                _maskedApiKey(config!.apiKey),
                              ),
                            ),
                          ] else
                            Text(l10n.apiTestNoConfigHint),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: onRefresh,
                            child: Text(l10n.apiTestRefreshConfig),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.apiTestSectionTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            initialValue: selectedEndpoint,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l10n.apiTestSelectEndpoint,
                              border: const OutlineInputBorder(),
                            ),
                            items: ApiDiagnosticsService.endpoints.map((endpoint) {
                              return DropdownMenuItem<String>(
                                value: endpoint,
                                child: Text(
                                  endpoint,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) onEndpointChanged(value);
                            },
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: config?.panelType == ApiConfig.onePanelType
                                  ? onTest
                                  : null,
                              child: Text(l10n.apiTestRunButton),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.apiTestResultTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (result.isNotEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          result,
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.apiTestDocsTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(l10n.apiTestDocsBody),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  String _maskedApiKey(String apiKey) {
    if (apiKey.isEmpty) return '';
    return '••••••••';
  }

  Widget _buildInfoLine(String value) {
    return Text(
      value,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
