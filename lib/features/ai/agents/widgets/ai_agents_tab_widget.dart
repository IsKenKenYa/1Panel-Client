import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';
import 'package:provider/provider.dart';

import 'ai_agent_accounts_widget.dart';
import 'ai_agents_list_widget.dart';

class AIAgentsTabWidget extends StatefulWidget {
  const AIAgentsTabWidget({super.key});

  @override
  State<AIAgentsTabWidget> createState() => _AIAgentsTabWidgetState();
}

class _AIAgentsTabWidgetState extends State<AIAgentsTabWidget> {
  int _selectedIndex = 0;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) {
      return;
    }
    _loaded = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<AgentsProvider>().loadInitial();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);

    return Selector<AgentsProvider, (String?, bool)>(
      selector: (_, p) => (p.error, p.isLoading),
      builder: (context, slice, child) {
        final (error, isLoading) = slice;
        return PartialErrorToastListener(
          errorMessage: error,
          hasCachedData: true,
          onRetry: context.read<AgentsProvider>().clearError,
          child: Column(
            children: <Widget>[
              if (isLoading) const LinearProgressIndicator(minHeight: 2),
              AdaptiveWidthContainer(
                maxWidth: spec.contentMaxWidth,
                padding: EdgeInsets.fromLTRB(
                  spec.pagePadding.left,
                  AppDesignTokens.spacingMd,
                  spec.pagePadding.right,
                  AppDesignTokens.spacingXs,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<int>>[
                      ButtonSegment<int>(
                        value: 0,
                        icon: const Icon(Icons.smart_toy_outlined, size: 18),
                        label: Text(l10n.aiAgentsSubTabAgent),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        icon: const Icon(Icons.key_outlined, size: 18),
                        label: Text(l10n.aiAgentsSubTabModel),
                      ),
                    ],
                    selected: <int>{_selectedIndex},
                    onSelectionChanged: (selection) {
                      if (selection.isEmpty) return;
                      setState(() => _selectedIndex = selection.first);
                    },
                  ),
                ),
              ),
              child!,
            ],
          ),
        );
      },
      child: Expanded(
        child: IndexedStack(
          index: _selectedIndex,
          children: const <Widget>[
            AIAgentsListWidget(),
            AIAgentAccountsWidget(),
          ],
        ),
      ),
    );
  }
}
