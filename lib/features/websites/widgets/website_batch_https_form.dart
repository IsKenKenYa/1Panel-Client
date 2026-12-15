import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/website_ssl_crud_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

import '../services/website_ssl_service.dart';

/// 批量设置 HTTPS 表单：启用开关、证书选择与 HTTP 配置模式。
class WebsiteBatchHttpsForm extends StatefulWidget {
  const WebsiteBatchHttpsForm({super.key});

  @override
  State<WebsiteBatchHttpsForm> createState() => _WebsiteBatchHttpsFormState();
}

class _WebsiteBatchHttpsFormState extends State<WebsiteBatchHttpsForm> {
  bool _enable = true;
  String _httpConfig = 'HTTPToHTTPS';
  int? _sslId;
  List<WebsiteSSL> _certificates = const <WebsiteSSL>[];
  bool _loadingCertificates = true;

  @override
  void initState() {
    super.initState();
    _loadCertificates();
  }

  Future<void> _loadCertificates() async {
    try {
      final certificates = await WebsiteSslService().searchCertificates();
      if (!mounted) return;
      setState(() {
        _certificates = certificates;
        _sslId = certificates.isEmpty ? null : certificates.first.id;
        _loadingCertificates = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingCertificates = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.websitesSetHttpsAction,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.commonEnable),
            value: _enable,
            onChanged: (value) => setState(() => _enable = value),
          ),
          if (_enable && _loadingCertificates)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppDesignTokens.spacingSm),
              child: LinearProgressIndicator(),
            ),
          if (_enable && !_loadingCertificates)
            DropdownButtonFormField<int>(
              initialValue: _sslId,
              decoration: InputDecoration(
                labelText: l10n.websitesSslInfoTitle,
              ),
              items: <DropdownMenuItem<int>>[
                for (final certificate in _certificates)
                  if (certificate.id != null)
                    DropdownMenuItem<int>(
                      value: certificate.id,
                      child: Text(certificate.primaryDomain ?? '-'),
                    ),
              ],
              onChanged: (value) => setState(() => _sslId = value),
            ),
          if (_enable) ...[
            const SizedBox(height: AppDesignTokens.spacingSm),
            DropdownButtonFormField<String>(
              initialValue: _httpConfig,
              decoration: InputDecoration(
                labelText: l10n.websitesHttpsModeLabel,
              ),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem<String>(
                  value: 'HTTPToHTTPS',
                  child: Text('HTTPToHTTPS'),
                ),
                DropdownMenuItem<String>(
                  value: 'HTTPAlso',
                  child: Text('HTTPAlso'),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _httpConfig = value);
              },
            ),
          ],
        ],
      ),
      onConfirm: () async {
        Navigator.of(context).pop(
          (enable: _enable, sslId: _sslId, httpConfig: _httpConfig),
        );
      },
    );
  }
}
