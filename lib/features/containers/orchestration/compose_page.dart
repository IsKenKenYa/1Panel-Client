import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/compose_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/compose_card.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/orchestration_resource_page_body.dart';

class ComposePage extends StatefulWidget {
  const ComposePage({super.key});

  @override
  State<ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<ComposePage> {
  bool _requestedInitialLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requestedInitialLoad) {
      return;
    }
    _requestedInitialLoad = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final provider = context.read<ComposeProvider>();
      if (!provider.isLoading && provider.composes.isEmpty) {
        provider.loadComposes();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Selector<ComposeProvider, (List<ComposeProject>, bool, String?)>(
      selector: (_, provider) =>
          (provider.composes, provider.isLoading, provider.error),
      builder: (context, slice, child) {
        final (composes, isLoading, error) = slice;
        final provider = context.read<ComposeProvider>();
        return OrchestrationResourcePageBody(
          items: composes,
          error: error,
          isLoading: isLoading,
          onRefresh: provider.loadComposes,
          itemKey: (compose) => orchestrationListItemKey(compose),
          itemBuilder: (compose) => ComposeCard(compose: compose),
        );
      },
    );
  }
}
