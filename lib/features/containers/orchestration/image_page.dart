import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/image_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/image_card.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/orchestration_resource_page_body.dart';

class ImagePage extends StatefulWidget {
  const ImagePage({super.key});

  @override
  State<ImagePage> createState() => _ImagePageState();
}

class _ImagePageState extends State<ImagePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DockerImageProvider>().loadImages();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Selector<DockerImageProvider, (List<DockerImage>, bool, String?)>(
      selector: (_, provider) =>
          (provider.images, provider.isLoading, provider.error),
      builder: (context, slice, child) {
        final (images, isLoading, error) = slice;
        final provider = context.read<DockerImageProvider>();
        return OrchestrationResourcePageBody(
          items: images,
          error: error,
          isLoading: isLoading,
          onRefresh: provider.loadImages,
          itemBuilder: (image) => ImageCard(image: image),
        );
      },
    );
  }
}
