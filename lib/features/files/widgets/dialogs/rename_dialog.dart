import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/shared/widgets/forms/app_form_dialog.dart';

void showRenameDialog(
  BuildContext context,
  FilesProvider provider,
  FileInfo file,
  AppLocalizations l10n,
) {
  appLogger.dWithPackage(
      'rename_dialog', 'showRenameDialog: 打开重命名对话框, file=${file.path}');
  showAppTextInputDialog(
    context,
    title: l10n.filesActionRename,
    confirmLabel: l10n.commonSave,
    initialValue: file.name,
    labelText: l10n.filesNameLabel,
    onSubmit: (newName) async {
      if (newName == file.name) {
        return false;
      }
      appLogger.dWithPackage(
          'rename_dialog', 'showRenameDialog: 用户输入新名称=$newName');
      try {
        await provider.renameFile(file.path, newName);
        appLogger.iWithPackage('rename_dialog', 'showRenameDialog: 重命名成功');
        return true;
      } catch (e, stackTrace) {
        appLogger.eWithPackage('rename_dialog', 'showRenameDialog: 重命名失败',
            error: e, stackTrace: stackTrace);
        if (context.mounted) {
          SnackBarUtils.showErrorWithDebugDetails(context, l10n.filesRenameFailed,
              error: e, stackTrace: stackTrace);
        }
        return false;
      }
    },
  );
}
