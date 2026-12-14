part of 'terminal_page.dart';

class _TerminalSessionDetailPage extends StatefulWidget {
  const _TerminalSessionDetailPage({required this.sessionKey});

  final String sessionKey;

  @override
  State<_TerminalSessionDetailPage> createState() =>
      _TerminalSessionDetailPageState();
}

class _TerminalSessionDetailPageState
    extends State<_TerminalSessionDetailPage> {
  late String _currentSessionKey;

  @override
  void initState() {
    super.initState();
    _currentSessionKey = widget.sessionKey;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TerminalWorkbenchProvider>(
      builder: (context, provider, _) {
        final session =
            provider.sessionByKey(_currentSessionKey) ?? provider.activeSession;
        if (session == null) {
          return Scaffold(
            body: Center(
              child: Text(context.l10n.terminalWorkbenchSessionClosed),
            ),
          );
        }

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            title: Text(session.descriptor.title),
            actions: <Widget>[
              IconButton(
                onPressed: () => _pasteFromClipboard(session),
                icon: const Icon(Icons.content_paste_outlined),
                tooltip: context.l10n.terminalWorkbenchPaste,
              ),
              IconButton(
                onPressed: () => _copySelection(session),
                icon: const Icon(Icons.copy_all_outlined),
                tooltip: context.l10n.commonCopy,
              ),
              IconButton(
                onPressed: () => _showQuickCommands(context, provider, session),
                icon: const Icon(Icons.playlist_play_outlined),
                tooltip: context.l10n.terminalWorkbenchQuickCommand,
              ),
              IconButton(
                onPressed: () =>
                    provider.reconnectSession(session.descriptor.sessionKey),
                icon: const Icon(Icons.refresh_outlined),
                tooltip: context.l10n.commonRefresh,
              ),
            ],
          ),
          body: _TerminalSessionViewport(
            session: session,
            provider: provider,
            onSelectSession: provider.sessions.length <= 1
                ? null
                : (nextKey) {
                    setState(() {
                      _currentSessionKey = nextKey;
                    });
                    provider.selectSession(nextKey);
                  },
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: session.requestFocus,
                      icon: const Icon(Icons.keyboard_outlined),
                      label: Text(context.l10n.terminalWorkbenchKeyboard),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _showQuickCommands(context, provider, session),
                      icon: const Icon(Icons.playlist_play_outlined),
                      label: Text(context.l10n.terminalWorkbenchCommand),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pasteFromClipboard(TerminalRuntimeSession session) async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text;
    if (text == null || text.isEmpty) {
      return;
    }
    session.terminal.paste(text);
    session.requestFocus();
  }

  Future<void> _copySelection(TerminalRuntimeSession session) async {
    final selection = session.controller.selection;
    if (selection == null) {
      return;
    }
    final text = session.terminal.buffer.getText(selection);
    if (text.isEmpty) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: text));
    session.clearSelection();
  }

  Future<void> _showQuickCommands(
    BuildContext context,
    TerminalWorkbenchProvider provider,
    TerminalRuntimeSession session,
  ) async {
    final selected = await showAppFormSheet<String>(
      context,
      title: context.l10n.terminalWorkbenchQuickCommand,
      builder: (_) => _QuickCommandSheet(commandTree: provider.commandTree),
    );
    if (!context.mounted || selected == null || selected.isEmpty) {
      return;
    }
    await provider.sendQuickCommand(session, selected);
    session.requestFocus();
  }
}

class _TerminalSessionViewport extends StatelessWidget {
  const _TerminalSessionViewport({
    required this.session,
    required this.provider,
    this.onSelectSession,
  });

  final TerminalRuntimeSession session;
  final TerminalWorkbenchProvider provider;
  final ValueChanged<String>? onSelectSession;

  @override
  Widget build(BuildContext context) {
    final terminalSettings = provider.terminalSettings;
    final theme = TerminalAppearance.buildTheme(terminalSettings);
    final style = TerminalAppearance.buildTextStyle(terminalSettings);

    return Padding(
      padding: AppDesignTokens.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (provider.sessions.length > 1) ...[
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: provider.sessions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = provider.sessions[index];
                  final selected =
                      item.descriptor.sessionKey ==
                      session.descriptor.sessionKey;
                  return ChoiceChip(
                    label: Text(item.descriptor.title),
                    selected: selected,
                    onSelected: (_) =>
                        onSelectSession?.call(item.descriptor.sessionKey),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: <Widget>[
              Icon(
                switch (session.connectionState) {
                  TerminalSessionConnectionState.connected =>
                    Icons.cloud_done_outlined,
                  TerminalSessionConnectionState.connecting =>
                    Icons.cloud_sync_outlined,
                  TerminalSessionConnectionState.closed =>
                    Icons.cloud_off_outlined,
                  TerminalSessionConnectionState.error => Icons.error_outline,
                  TerminalSessionConnectionState.idle =>
                    Icons.terminal_outlined,
                },
                size: 18,
                color: switch (session.connectionState) {
                  TerminalSessionConnectionState.connected =>
                    AppDesignTokens.success,
                  TerminalSessionConnectionState.connecting =>
                    AppDesignTokens.warning,
                  TerminalSessionConnectionState.closed =>
                    Theme.of(context).colorScheme.onSurfaceVariant,
                  TerminalSessionConnectionState.error =>
                    Theme.of(context).colorScheme.error,
                  TerminalSessionConnectionState.idle => null,
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  session.errorMessage ?? _statusText(context, session),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            // 终端正文由画布直接绘制，不产出文本语义；内容区作为滚动区域
            // 对外提供名称，读屏用户据此定位终端内容区。
            child: Semantics(
              container: true,
              label: context.l10n.serverModuleTerminal,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.background,
                  borderRadius: BorderRadius.circular(AppDesignTokens.radiusLg),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppDesignTokens.radiusLg),
                  child: TerminalView(
                    session.terminal,
                    controller: session.controller,
                    focusNode: session.focusNode,
                    autofocus: true,
                    deleteDetection: true,
                    keyboardType: TextInputType.visiblePassword,
                    theme: theme,
                    textStyle: style,
                    cursorType: _cursorTypeFromSettings(
                      provider.terminalSettings?.cursorStyle,
                    ),
                    onTapUp: (_, __) => session.requestFocus(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  TerminalCursorType _cursorTypeFromSettings(String? value) {
    switch (value?.toLowerCase()) {
      case 'underline':
        return TerminalCursorType.underline;
      case 'bar':
        return TerminalCursorType.verticalBar;
      case 'block':
      default:
        return TerminalCursorType.block;
    }
  }

  String _statusText(BuildContext context, TerminalRuntimeSession session) {
    final l10n = context.l10n;
    final base = switch (session.connectionState) {
      TerminalSessionConnectionState.connected =>
        l10n.terminalWorkbenchStatusConnected,
      TerminalSessionConnectionState.connecting =>
        l10n.dashboardServerStatusConnecting,
      TerminalSessionConnectionState.closed =>
        l10n.terminalWorkbenchStatusClosed,
      TerminalSessionConnectionState.error =>
        session.errorMessage ?? l10n.commonError,
      TerminalSessionConnectionState.idle => l10n.terminalWorkbenchStatusIdle,
    };
    if (session.connectionState != TerminalSessionConnectionState.connected ||
        session.latencyMs == null) {
      return base;
    }
    return '$base · ${session.latencyMs}ms';
  }
}

class _EmptyTerminalState extends StatelessWidget {
  const _EmptyTerminalState();

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(context.l10n.terminalWorkbenchOpenHint));
  }
}
