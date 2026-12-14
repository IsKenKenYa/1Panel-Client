import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/volume_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/volume_card.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/orchestration_resource_page_body.dart';

class VolumePage extends StatefulWidget {
  const VolumePage({super.key});

  @override
  State<VolumePage> createState() => _VolumePageState();
}

class _VolumePageState extends State<VolumePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<VolumeProvider>().loadVolumes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Selector<VolumeProvider, (List<DockerVolume>, bool, String?)>(
      selector: (_, provider) =>
          (provider.volumes, provider.isLoading, provider.error),
      builder: (context, slice, child) {
        final (volumes, isLoading, error) = slice;
        final provider = context.read<VolumeProvider>();
        return OrchestrationResourcePageBody(
          items: volumes,
          error: error,
          isLoading: isLoading,
          onRefresh: provider.loadVolumes,
          itemBuilder: (volume) => VolumeCard(volume: volume),
        );
      },
    );
  }
}
