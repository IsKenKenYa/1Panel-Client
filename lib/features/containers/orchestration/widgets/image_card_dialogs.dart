import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/forms/app_form_dialog.dart';
import 'package:onepanel_client/shared/widgets/forms/app_form_sheet.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:intl/intl.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/image_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/image_card_actions.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/image_card_prompts.dart';
import 'package:onepanel_client/features/containers/orchestration/widgets/orchestration_detail_line_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/confirm_action_sheet_widget.dart';

class ImageCardDialogs {
  /// 创建时间本地化短格式；无法解析时回退原始串（created 可能为空）。
  static String createdLabel(DockerImage image) {
    final parsed = image.createdDateTime;
    if (parsed == null) {
      return image.created.isEmpty ? '-' : image.created;
    }
    return DateFormat('yyyy-MM-dd HH:mm').format(parsed.toLocal());
  }

  static Future<void> showDetailsSheet(
    BuildContext context, {
    required DockerImage image,
  }) async {
    final l10n = context.l10n;
    await showAppDetailsSheet(
      context,
      title: ImageCardActions.imageReference(image),
      children: [
        OrchestrationDetailLineWidget(
          label: l10n.orchestrationImageId, value: image.id, labelWidth: 90,
        ),
        OrchestrationDetailLineWidget(
          label: l10n.orchestrationImageDigest, value: image.digest, labelWidth: 90,
        ),
        OrchestrationDetailLineWidget(
          label: l10n.orchestrationImageCreatedLabel, value: createdLabel(image), labelWidth: 90,
        ),
        OrchestrationDetailLineWidget(
          label: l10n.orchestrationImageSizeLabel, value: '${image.size} B', labelWidth: 90,
        ),
        if (image.tags.isNotEmpty)
          OrchestrationDetailLineWidget(
            label: l10n.orchestrationImageTags, value: image.tags.join(', '), labelWidth: 90,
          ),
      ],
    );
  }

  static Future<void> showTagDialog(
    BuildContext context,
    DockerImageProvider provider, {
    required DockerImage image,
  }) async {
    final l10n = context.l10n;
    final value = await ImageCardPrompts.showTextInputDialog(
      context,
      title: l10n.containerActionTag,
      label: l10n.containerTagLabel,
    );

    if (value == null || value.trim().isEmpty || !context.mounted) return;

    final targetRef = value.trim();
    await ImageCardActions.runAction(
      context,
      provider,
      () => provider.tagImage(
        ImageTag(sourceID: image.id, tags: <String>[targetRef]),
      ),
    );
  }

  static Future<void> showPushDialog(
    BuildContext context,
    DockerImageProvider provider, {
    required DockerImage image,
  }) async {
    final l10n = context.l10n;
    final confirm = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.containerActionPush,
      message: l10n.containerPushConfirm,
      confirmLabel: l10n.commonConfirm,
    );

    if (confirm != true || !context.mounted) return;

    if (provider.repos.isEmpty) {
      await provider.loadRepos();
    }
    if (!context.mounted) return;
    if (provider.repos.isEmpty) {
      SnackBarUtils.showError(context, l10n.containerImageRepoEmpty);
      return;
    }

    final repoID = await showAppSelectionDialog<int>(
      context,
      title: l10n.containerImageRepo,
      builder: (dialogContext) => SectionEntryList(
        items: <SectionEntryItem>[
          for (final repo in provider.repos)
            SectionEntryItem(
              title: repo.name,
              icon: Icons.inventory_2_outlined,
              onTap: () => Navigator.of(dialogContext).pop(repo.id),
            ),
        ],
      ),
    );
    if (repoID == null || !context.mounted) return;

    final imageRef = ImageCardActions.imageReference(image);
    final name = await showAppTextInputDialog(
      context,
      title: l10n.containerActionPush,
      labelText: l10n.containerPushTargetName,
      initialValue: ImageCardActions.imageName(imageRef),
      allowEmpty: false,
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;

    await ImageCardActions.runAction(
      context,
      provider,
      () => provider.pushImage(
        ImagePush(
          repoID: repoID,
          tagName: imageRef,
          name: name.trim(),
        ),
      ),
    );
  }

  static Future<void> showSaveDialog(
    BuildContext context,
    DockerImageProvider provider, {
    required DockerImage image,
  }) async {
    final l10n = context.l10n;
    final imageRef = ImageCardActions.imageReference(image);
    final path = await ImageCardPrompts.showTextInputDialog(
      context,
      title: l10n.containerActionSave,
      label: l10n.containerSavePath,
    );
    if (path == null || path.trim().isEmpty || !context.mounted) return;

    final name = await showAppTextInputDialog(
      context,
      title: l10n.containerActionSave,
      labelText: l10n.containerSaveName,
      initialValue: '${ImageCardActions.imageName(imageRef)}.tar',
      allowEmpty: false,
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;

    await ImageCardActions.runAction(
      context,
      provider,
      () => provider.saveImage(
        ImageSave(
          tagName: imageRef,
          path: path.trim(),
          name: name.trim(),
        ),
      ),
    );
  }

  static Future<void> confirmDelete(
    BuildContext context,
    DockerImageProvider provider, {
    required DockerImage image,
  }) async {
    final force = await ImageCardPrompts.showDeleteDialog(context);
    if (force == null || !context.mounted) return;
    await ImageCardActions.runAction(
      context,
      provider,
      () => provider.removeImage(image.id, force: force),
    );
  }
}
