import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/shared/widgets/operations/page_visibility_listener.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/platform_utils.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/host_tree_models.dart';
import 'package:onepanel_client/features/settings/pages/terminal_settings_page.dart';
import 'package:onepanel_client/features/terminal/models/terminal_runtime_models.dart';
import 'package:onepanel_client/features/terminal/providers/terminal_workbench_provider.dart';
import 'package:onepanel_client/features/terminal/services/terminal_appearance.dart';
import 'package:onepanel_client/features/terminal/services/terminal_runtime_session.dart';
import 'package:provider/provider.dart';
import 'package:xterm/ui.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';

part 'terminal_page_workbench_part.dart';
part 'terminal_page_session_part.dart';
part 'terminal_page_sheets_part.dart';

class TerminalPage extends StatefulWidget {
  const TerminalPage({super.key, this.provider, this.launchIntentOverride});

  final TerminalWorkbenchProvider? provider;
  final TerminalLaunchIntent? launchIntentOverride;

  @override
  State<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends State<TerminalPage> {
  late final TerminalWorkbenchProvider _provider;
  bool _bootstrapped = false;
  bool _started = false;
  bool _didOpenExplicitMobileDetail = false;
  late TerminalLaunchIntent _initialIntent;

  @override
  void initState() {
    super.initState();
    _provider = widget.provider ?? TerminalWorkbenchProvider();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bootstrapped) {
      return;
    }
    _bootstrapped = true;
    _initialIntent =
        widget.launchIntentOverride ??
        TerminalLaunchIntent.fromRouteArgs(
          ModalRoute.of(context)?.settings.arguments,
        );
  }

  Future<void> _initialize() async {
    if (kIsWeb) {
      return;
    }
    await _provider.initialize(_initialIntent);
    // On mobile, auto-open the detail page for an explicitly requested session
    // (e.g. from a deep link) so the user lands directly on the terminal.
    if (!mounted ||
        _didOpenExplicitMobileDetail ||
        !_initialIntent.isExplicitSession ||
        _isWideLayout(context)) {
      return;
    }
    final session = _provider.activeSession;
    if (session == null) {
      return;
    }
    _didOpenExplicitMobileDetail = true;
    await _openSessionDetail(session);
  }

  // Desktop and tablets >=900px get a sidebar+viewport layout;
  // phones get a list-only view where tapping opens a detail page.
  bool _isWideLayout(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return PlatformUtils.isDesktop(context) || width >= 900;
  }

  @override
  void dispose() {
    if (widget.provider == null) {
      _provider.dispose();
    }
    super.dispose();
  }

  Future<void> _openSessionDetail(TerminalRuntimeSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<TerminalWorkbenchProvider>.value(
          value: _provider,
          child: _TerminalSessionDetailPage(
            sessionKey: session.descriptor.sessionKey,
          ),
        ),
      ),
    );
  }

  Future<void> _openHostPicker() async {
    final selected = await showAppFormSheet<HostTreeChild>(
      context,
      title: context.l10n.terminalWorkbenchSearchHost,
      builder: (_) => _HostPickerSheet(hostTree: _provider.hostTree),
    );
    if (selected == null || !mounted) {
      return;
    }
    final session = await _provider.openSavedHostSession(
      hostId: selected.id,
      hostLabel: selected.label,
    );
    if (session != null && mounted && !_isWideLayout(context)) {
      await _openSessionDetail(session);
    }
  }

  Future<void> _openLocalSession() async {
    final session = await _provider.openLocalSession();
    if (session != null && mounted && !_isWideLayout(context)) {
      await _openSessionDetail(session);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Scaffold(
        appBar: AppBar(title: Text(_initialIntent.title(context))),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(context.l10n.webTerminalUnsupported),
            ),
          ),
        ),
      );
    }
    return PageVisibilityListener(
      onChanged: (visible) {
        _provider.setSessionListVisible(visible);
        if (visible && !_started) {
          _started = true;
          _initialize();
        }
      },
      child: _buildWorkbench(),
    );
  }

  Widget _buildWorkbench() {
    return ChangeNotifierProvider<TerminalWorkbenchProvider>.value(
      value: _provider,
      child: Consumer<TerminalWorkbenchProvider>(
        builder: (context, provider, _) {
          final l10n = context.l10n;
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(
              title: Text(_initialIntent.title(context)),
              actions: <Widget>[
                IconButton(
                  onPressed: provider.isLoading
                      ? null
                      : provider.refreshCatalogs,
                  icon: const Icon(Icons.refresh_outlined),
                  tooltip: l10n.commonRefresh,
                ),
                IconButton(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TerminalSettingsPage(),
                      ),
                    );
                    if (context.mounted) {
                      await provider.refreshCatalogs();
                    }
                  },
                  icon: const Icon(Icons.tune_outlined),
                  tooltip: l10n.terminalSettingsTitle,
                ),
              ],
            ),
            body: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _isWideLayout(context)
                ? _TerminalWorkbenchWideLayout(
                    provider: provider,
                    onOpenHostPicker: _openHostPicker,
                    onOpenLocalSession: _openLocalSession,
                  )
                : _TerminalWorkbenchMobileLayout(
                    provider: provider,
                    onOpenHostPicker: _openHostPicker,
                    onOpenLocalSession: _openLocalSession,
                    onOpenSessionDetail: _openSessionDetail,
                  ),
          );
        },
      ),
    );
  }
}
