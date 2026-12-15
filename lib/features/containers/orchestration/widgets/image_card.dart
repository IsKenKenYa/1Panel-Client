import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/image_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/image_card_dialogs.dart';
import 'package:provider/provider.dart';

class ImageCard extends StatelessWidget {
  const ImageCard({super.key, required this.image});

  final DockerImage image;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final provider = context.read<DockerImageProvider>();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: AppDesignTokens.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              image.tags.isNotEmpty
                                  ? image.tags.first
                                  : image.id,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (image.isUsed)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Chip(
                                label: Text(
                                  l10n.orchestrationImageInUse,
                                  style: const TextStyle(fontSize: 10),
                                ),
                                visualDensity: AdaptiveLayoutSpec.of(context).adaptiveDensity,
                                padding: EdgeInsets.zero,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${l10n.orchestrationImageSizeLabel}: ${(image.size / 1024 / 1024).toStringAsFixed(2)} ${l10n.commonMegabyte}',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        '${l10n.orchestrationImageCreatedLabel}: '
                        '${ImageCardDialogs.createdLabel(image)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      ImageCardDialogs.showDetailsSheet(context, image: image),
                  icon: const Icon(Icons.info_outlined),
                  tooltip: l10n.commonActionsMenu(
                    image.tags.isNotEmpty ? image.tags.first : image.id,
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.commonDelete,
                  onPressed: provider.isLoading
                      ? null
                      : () => ImageCardDialogs.confirmDelete(
                            context,
                            provider,
                            image: image,
                          ),
                  icon: const Icon(Icons.delete_outline),
                  color: theme.colorScheme.error,
                ),
                PopupMenuButton<String>(
                  tooltip: l10n.commonActionsMenu(
                    image.tags.isNotEmpty ? image.tags.first : image.id,
                  ),
                  onSelected: (value) {
                    if (value == 'tag') {
                      ImageCardDialogs.showTagDialog(
                        context,
                        provider,
                        image: image,
                      );
                    }
                    if (value == 'push') {
                      ImageCardDialogs.showPushDialog(
                        context,
                        provider,
                        image: image,
                      );
                    }
                    if (value == 'save') {
                      ImageCardDialogs.showSaveDialog(
                        context,
                        provider,
                        image: image,
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'tag',
                      child: Text(l10n.containerActionTag),
                    ),
                    PopupMenuItem(
                      value: 'push',
                      child: Text(l10n.containerActionPush),
                    ),
                    PopupMenuItem(
                      value: 'save',
                      child: Text(l10n.containerActionSave),
                    ),
                  ],
                ),
              ],
            ),
            if (image.tags.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: image.tags
                      .skip(1)
                      .map(
                        (tag) => Chip(
                          label: Text(
                            tag,
                            style: const TextStyle(fontSize: 10),
                          ),
                          visualDensity: AdaptiveLayoutSpec.of(context).adaptiveDensity,
                        ),
                      )
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
