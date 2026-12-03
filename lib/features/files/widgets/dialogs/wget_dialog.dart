import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/features/files/models/models.dart';
import 'package:onepanel_client/shared/widgets/forms/app_form_dialog.dart';

void showWgetDialog(BuildContext context, FilesProvider provider) {
  appLogger.dWithPackage('wget_dialog', 'showWgetDialog: 打开wget下载对话框');
  final l10n = context.l10n;

  var inputUrl = '';
  var inputName = '';

  showAppFormDialog(
    context,
    title: l10n.filesActionWgetDownload,
    confirmLabel: l10n.filesWgetDownload,
    content: _WgetInput(
      targetPath: provider.data.currentPath,
      onUrlChanged: (value) => inputUrl = value,
      onNameChanged: (value) => inputName = value,
    ),
    onConfirm: () async {
      final url = inputUrl.trim();
      final name = inputName.trim();
      if (url.isEmpty || name.isEmpty) {
        // helper 无独立校验通道：空输入视为未就绪，保持打开。
        throw const WgetSilentValidation();
      }
      appLogger.dWithPackage('wget_dialog', 'showWgetDialog: url=$url, name=$name');

      try {
        await provider.wgetDownload(url: url, name: name);

        if (context.mounted) {
          final status = provider.data.wgetStatus;
          if (status != null && status.state == WgetDownloadState.success) {
            SnackBarUtils.showSuccess(
              context,
              status.message ?? l10n.filesWgetSuccess(status.filePath ?? ''),
              action: SnackBarAction(
                label: l10n.commonConfirm,
                onPressed: () {},
              ),
            );
          } else if (status != null && status.state == WgetDownloadState.error) {
            SnackBarUtils.showError(
              context,
              status.message ?? l10n.filesWgetFailed,
              action: SnackBarAction(
                label: l10n.commonConfirm,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: status.message ?? ''));
                  SnackBarUtils.showInfo(context, l10n.commonCopied);
                },
              ),
            );
          }
        }
        appLogger.iWithPackage('wget_dialog', 'showWgetDialog: wget下载完成');
      } catch (e, stackTrace) {
        appLogger.eWithPackage('wget_dialog', 'showWgetDialog: wget下载失败',
            error: e, stackTrace: stackTrace);
        if (context.mounted) {
          SnackBarUtils.showError(
            context,
            e.toString(),
            action: SnackBarAction(
              label: l10n.commonConfirm,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: e.toString()));
                SnackBarUtils.showInfo(context, l10n.commonCopied);
              },
            ),
          );
        }
        rethrow;
      }
    },
  );
}

class _WgetInput extends StatefulWidget {
  const _WgetInput({
    required this.targetPath,
    required this.onUrlChanged,
    required this.onNameChanged,
  });

  final String targetPath;
  final ValueChanged<String> onUrlChanged;
  final ValueChanged<String> onNameChanged;

  @override
  State<_WgetInput> createState() => _WgetInputState();
}

class _WgetInputState extends State<_WgetInput> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: InputDecoration(
              labelText: l10n.filesWgetUrl,
              hintText: l10n.filesWgetUrlHint,
              prefixIcon: const Icon(Icons.link),
            ),
            autofocus: true,
            keyboardType: TextInputType.url,
            onChanged: (value) {
              widget.onUrlChanged(value);
              if (_nameController.text.isEmpty && value.isNotEmpty) {
                try {
                  final uri = Uri.parse(value);
                  final pathSegments = uri.pathSegments;
                  if (pathSegments.isNotEmpty) {
                    _nameController.text = pathSegments.last;
                    widget.onNameChanged(_nameController.text);
                  }
                } catch (error) {
                  appLogger.dWithPackage(
                    'wget_dialog',
                    '从链接推断文件名失败，保留用户输入: $error',
                  );
                }
              }
            },
          ),
          const SizedBox(height: 16),
          Text(
            '${l10n.filesTargetPath}: ${widget.targetPath}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            onChanged: widget.onNameChanged,
            decoration: InputDecoration(
              labelText: l10n.filesWgetFilename,
              hintText: l10n.filesWgetFilenameHint,
              prefixIcon: const Icon(Icons.insert_drive_file_outlined),
            ),
          ),
        ],
      ),
    );
  }
}

class WgetSilentValidation implements Exception {
  const WgetSilentValidation();
}
