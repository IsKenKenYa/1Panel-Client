import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/network_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/network_card.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/orchestration_resource_page_body.dart';

class NetworkPage extends StatefulWidget {
  const NetworkPage({super.key});

  @override
  State<NetworkPage> createState() => _NetworkPageState();
}

class _NetworkPageState extends State<NetworkPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NetworkProvider>().loadNetworks();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Selector<NetworkProvider, (List<DockerNetwork>, bool, String?)>(
      selector: (_, provider) =>
          (provider.networks, provider.isLoading, provider.error),
      builder: (context, slice, child) {
        final (networks, isLoading, error) = slice;
        final provider = context.read<NetworkProvider>();
        return OrchestrationResourcePageBody(
          items: networks,
          error: error,
          isLoading: isLoading,
          onRefresh: provider.loadNetworks,
          itemBuilder: (network) => NetworkCard(network: network),
        );
      },
    );
  }
}
