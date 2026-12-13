import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/data/models/ssh_settings_models.dart';
import 'package:onepanel_client/features/settings/providers/settings_provider.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/terminal/services/terminal_appearance.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

part 'terminal_settings_page_sections_part.dart';
part 'terminal_settings_page_sheets_part.dart';
part 'terminal_connection_form_part.dart';
part 'terminal_settings_preview_card_part.dart';

class TerminalSettingsPage extends StatefulWidget {
  const TerminalSettingsPage({super.key, this.provider});

  final SettingsProvider? provider;

  @override
  State<TerminalSettingsPage> createState() => _TerminalSettingsPageState();
}

class _TerminalSettingsPageState extends State<TerminalSettingsPage> {
  late final SettingsProvider _provider;
  late Future<bool> _initialLoad;

  @override
  void initState() {
    super.initState();
    _provider = widget.provider ?? _buildStandaloneProvider();
    _initialLoad = _load();
  }

  /// 单独打开终端设置时自行装配；没有当前服务器就退回通用服务。
  SettingsProvider _buildStandaloneProvider() {
    final server = context.read<CurrentServerController?>()?.currentServer;
    return server == null
        ? SettingsProvider()
        : SettingsProvider.forServer(server);
  }

  Future<bool> _load() async {
    if (!await _provider.loadTerminalSettings() || !mounted) return false;
    await _provider.loadTerminalAiSetting();
    return _provider.loadSSHConnection();
  }

  @override
  void dispose() {
    if (widget.provider == null) {
      _provider.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _initialLoad,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.data == true) {
          return _buildSettings(context);
        }
        return Scaffold(
          appBar: AppBar(title: Text(context.l10n.terminalSettingsTitle)),
          body: snapshot.connectionState == ConnectionState.done
              ? ModuleErrorStateWidget(
                  message: _provider.data.error,
                  onRetry: () => setState(() => _initialLoad = _load()),
                )
              : const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

enum _TerminalAiField { account, prefix, riskCommands }
