part of 'package:onepanel_client/features/files/files_page.dart';

extension _FilesViewItemOpeners on _FilesViewState {
  void _handleFileAction(
    BuildContext context,
    FilesProvider provider,
    FileInfo file,
    String action,
    AppLocalizations l10n,
  ) {
    switch (action) {
      case 'open':
        if (file.isDir) provider.navigateTo(file.path);
        break;
      case 'download':
        _startDownload(context, provider, file, l10n);
        break;
      case 'convert':
        _showConvertDialog(context, provider, file, l10n);
        break;
      case 'preview':
        _openFilePreview(context, file);
        break;
      case 'edit':
        _openFileEditor(context, file);
        break;
      case 'favorite':
        _toggleFavorite(context, provider, file, l10n);
        break;
      case 'rename':
        showRenameDialog(context, provider, file, l10n);
        break;
      case 'copy':
        showFileOperationDialog(
          context,
          provider,
          FileOperation.copy,
          file: file,
        );
        break;
      case 'move':
        showFileOperationDialog(
          context,
          provider,
          FileOperation.move,
          file: file,
        );
        break;
      case 'extract':
        showExtractDialog(context, provider, file, l10n);
        break;
      case 'compress':
        showCompressDialog(context, provider, [file.path], l10n);
        break;
      case 'permission':
        showPermissionDialog(context, provider, file, l10n);
        break;
      case 'properties':
        showFilePropertiesDialog(context, provider, file);
        break;
      case 'link':
        showCreateLinkDialog(context, provider, file.path);
        break;
      case 'delete':
        showDeleteConfirmDialog(context, provider, l10n, file: file);
        break;
    }
  }

  void _openFilePreview(BuildContext context, FileInfo file) {
    appLogger.dWithPackage('files_page', '_openFilePreview: 打开预览 ${file.path}');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FilePreviewPage(
          filePath: file.path,
          fileName: file.name,
          fileSize: file.size,
        ),
      ),
    );
  }

  void _openFileEditor(BuildContext context, FileInfo file) {
    appLogger.dWithPackage('files_page', '_openFileEditor: 打开编辑器 ${file.path}');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            FileEditorPage(filePath: file.path, fileName: file.name),
      ),
    );
  }

  Future<void> _showConvertDialog(
    BuildContext context,
    FilesProvider provider,
    FileInfo file,
    AppLocalizations l10n,
  ) async {
    final input =
        await showAdaptiveFormPanel<
          ({String outputPath, String outputFormat, bool backupSource})
        >(
          context,
          builder: (_) =>
              _FileEncodingForm(
                initialPath: provider.data.currentPath,
                provider: provider,
              ),
        );
    if (input == null || !context.mounted) {
      return;
    }

    if (input.outputFormat.isEmpty) {
      SnackBarUtils.showWarning(context, l10n.commonEmpty);
      return;
    }

    try {
      await provider.convertFile(
        file,
        outputFormat: input.outputFormat,
        outputPath: input.outputPath,
        deleteSource: !input.backupSource,
      );
      if (context.mounted) {
        SnackBarUtils.showSuccess(context, l10n.filesEncodingConvertDone);
      }
    } catch (_) {
      if (context.mounted) {
        SnackBarUtils.showError(context, l10n.filesEncodingConvertFailed);
      }
    }
  }
}

class _FileEncodingForm extends StatefulWidget {
  const _FileEncodingForm({
    required this.initialPath,
    required this.provider,
  });

  final String initialPath;
  final FilesProvider provider;

  @override
  State<_FileEncodingForm> createState() => _FileEncodingFormState();
}

class _FileEncodingFormState extends State<_FileEncodingForm> {
  late final outputPathController = TextEditingController(
    text: widget.initialPath,
  );
  final outputFormatController = TextEditingController();
  var backupSource = true;
  var _loadingLogs = false;
  var _logsLoaded = false;
  List<FileConvertLogEntry> _logs = const <FileConvertLogEntry>[];

  Future<void> _loadLogs() async {
    setState(() => _loadingLogs = true);
    try {
      final logs = await widget.provider.loadConvertLogs();
      if (!mounted) return;
      setState(() {
        _logs = logs;
        _logsLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _logs = const <FileConvertLogEntry>[];
        _logsLoaded = true;
      });
    } finally {
      if (mounted) {
        setState(() => _loadingLogs = false);
      }
    }
  }

  @override
  void dispose() {
    outputPathController.dispose();
    outputFormatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.filesEncodingConvert,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: outputPathController,
            decoration: InputDecoration(labelText: l10n.filesPath),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: outputFormatController,
            decoration: InputDecoration(labelText: l10n.filesEncodingTo),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: backupSource,
            onChanged: (value) => setState(() => backupSource = value ?? true),
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.standard,
            title: Text(l10n.filesEncodingBackup),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _loadingLogs ? null : _loadLogs,
              icon: const Icon(Icons.history_outlined),
              label: Text(l10n.filesConvertLogs),
            ),
          ),
          if (_logsLoaded && _logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(l10n.filesConvertLogsEmpty),
            ),
          if (_logs.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _logs.length,
                itemBuilder: (context, index) {
                  final entry = _logs[index];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.type),
                    subtitle: Text(entry.message.isEmpty ? entry.log : entry.message),
                    trailing: Text(entry.status),
                  );
                },
              ),
            ),
        ],
      ),
      onConfirm: () async => Navigator.of(context).pop((
        outputPath: outputPathController.text.trim(),
        outputFormat: outputFormatController.text.trim(),
        backupSource: backupSource,
      )),
    );
  }
}
