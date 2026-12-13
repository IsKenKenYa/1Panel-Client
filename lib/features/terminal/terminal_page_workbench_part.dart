part of 'terminal_page.dart';

class _TerminalWorkbenchWideLayout extends StatelessWidget {
  const _TerminalWorkbenchWideLayout({
    required this.provider,
    required this.onOpenHostPicker,
    required this.onOpenLocalSession,
  });

  final TerminalWorkbenchProvider provider;
  final Future<void> Function() onOpenHostPicker;
  final Future<void> Function() onOpenLocalSession;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: AdaptiveLayoutSpec.of(context).dialogConstraints.maxWidth,
          child: _WorkbenchSidebar(
            provider: provider,
            onOpenHostPicker: onOpenHostPicker,
            onOpenLocalSession: onOpenLocalSession,
            onSessionTap: (session) async =>
                provider.selectSession(session.descriptor.sessionKey),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: provider.activeSession == null
              ? const _EmptyTerminalState()
              : _TerminalSessionViewport(
                  session: provider.activeSession!,
                  provider: provider,
                ),
        ),
      ],
    );
  }
}

class _TerminalWorkbenchMobileLayout extends StatelessWidget {
  const _TerminalWorkbenchMobileLayout({
    required this.provider,
    required this.onOpenHostPicker,
    required this.onOpenLocalSession,
    required this.onOpenSessionDetail,
  });

  final TerminalWorkbenchProvider provider;
  final Future<void> Function() onOpenHostPicker;
  final Future<void> Function() onOpenLocalSession;
  final Future<void> Function(TerminalRuntimeSession session)
  onOpenSessionDetail;

  @override
  Widget build(BuildContext context) {
    return _WorkbenchSidebar(
      provider: provider,
      onOpenHostPicker: onOpenHostPicker,
      onOpenLocalSession: onOpenLocalSession,
      onSessionTap: onOpenSessionDetail,
    );
  }
}

class _WorkbenchSidebar extends StatelessWidget {
  const _WorkbenchSidebar({
    required this.provider,
    required this.onOpenHostPicker,
    required this.onOpenLocalSession,
    required this.onSessionTap,
  });

  final TerminalWorkbenchProvider provider;
  final Future<void> Function() onOpenHostPicker;
  final Future<void> Function() onOpenLocalSession;
  final Future<void> Function(TerminalRuntimeSession session) onSessionTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return ListView(
      padding: AppDesignTokens.scrollPagePadding(context),
      children: <Widget>[
        SectionCard(
          title: l10n.serverModuleTerminal,
          description: provider.localConnection.summary,
          padding: AppDesignTokens.cardPadding,
          child: Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: provider.isLaunchingSession
                      ? null
                      : () => onOpenLocalSession(),
                  icon: const Icon(Icons.computer_outlined),
                  label: Text(l10n.terminalWorkbenchLocalLabel),
                ),
              ),
              const SizedBox(width: AppDesignTokens.spacingSm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: provider.isLaunchingSession
                      ? null
                      : () => onOpenHostPicker(),
                  icon: const Icon(Icons.dns_outlined),
                  label: Text(l10n.serverPageTitle),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDesignTokens.spacingLg),
        SectionCard(
          title: l10n.terminalWorkbenchSessionsTitle,
          padding: EdgeInsets.zero,
          child: provider.sessions.isEmpty
              ? Padding(
                  padding: AppDesignTokens.cardPadding,
                  child: Text(l10n.terminalWorkbenchNoSessions),
                )
              : Column(
                  children: <Widget>[
                    for (final (index, session) in provider.sessions.indexed) ...[
                      Builder(
                        builder: (context) {
                          final isActive = provider
                                  .activeSession?.descriptor.sessionKey ==
                              session.descriptor.sessionKey;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppDesignTokens.spacingLg,
                              vertical: AppDesignTokens.spacingXs,
                            ),
                            leading: Icon(session.descriptor.icon),
                            title: Text(session.descriptor.title),
                            subtitle: Text(
                              switch (session.connectionState) {
                                TerminalSessionConnectionState.connected =>
                                  session.latencyMs == null
                                      ? l10n.terminalWorkbenchStatusConnected
                                      : '${l10n.terminalWorkbenchStatusConnected} · ${session.latencyMs}ms',
                                TerminalSessionConnectionState.connecting =>
                                  l10n.dashboardServerStatusConnecting,
                                TerminalSessionConnectionState.closed =>
                                  l10n.terminalWorkbenchStatusClosed,
                                TerminalSessionConnectionState.error =>
                                  session.errorMessage ?? l10n.commonError,
                                TerminalSessionConnectionState.idle =>
                                  l10n.terminalWorkbenchStatusIdle,
                              },
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              onPressed: () => provider.closeSession(
                                session.descriptor.sessionKey,
                              ),
                              icon: const Icon(Icons.close),
                              tooltip: l10n.commonClose,
                            ),
                            selected: isActive,
                            onTap: () => onSessionTap(session),
                          );
                        },
                      ),
                      if (index < provider.sessions.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: AppDesignTokens.spacingLg,
                          endIndent: AppDesignTokens.spacingLg,
                          color: Theme.of(context)
                              .colorScheme
                              .outlineVariant
                              .withValues(alpha: 0.5),
                        ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppDesignTokens.spacingLg),
        SectionCard(
          title: l10n.operationsSshSessionsTitle,
          padding: EdgeInsets.zero,
          child: provider.activeSshSessions.isEmpty
              ? Padding(
                  padding: AppDesignTokens.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.sshSessionsEmptyTitle),
                      const SizedBox(height: AppDesignTokens.spacingXs),
                      Text(
                        l10n.sshSessionsEmptyDescription,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: <Widget>[
                    for (final (index, item)
                        in provider.activeSshSessions.indexed) ...[
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppDesignTokens.spacingLg,
                          vertical: AppDesignTokens.spacingXs,
                        ),
                        leading: const Icon(Icons.hub_outlined),
                        title: Text(item.username),
                        subtitle: Text('${item.host} · ${item.terminal}'),
                        trailing: IconButton(
                          onPressed: provider.isDisconnectingSshSession
                              ? null
                              : () => provider.disconnectActiveSshSession(
                                    item.pid,
                                  ),
                          icon: const Icon(Icons.link_off_outlined),
                          tooltip: l10n.commonClose,
                        ),
                      ),
                      if (index < provider.activeSshSessions.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: AppDesignTokens.spacingLg,
                          endIndent: AppDesignTokens.spacingLg,
                          color: Theme.of(context)
                              .colorScheme
                              .outlineVariant
                              .withValues(alpha: 0.5),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
