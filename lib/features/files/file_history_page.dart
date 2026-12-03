import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/files/services/file_transfer_service.dart';

/// File history & version restore page.
/// Mirrors frontend's file history tab: view/restore/delete file versions.
class FileHistoryPage extends StatefulWidget {
  const FileHistoryPage({
    super.key,
    required this.path,
  });

  final String path;

  @override
  State<FileHistoryPage> createState() => _FileHistoryPageState();
}

class _FileHistoryPageState extends State<FileHistoryPage> {
  List<Map<String, dynamic>> _history = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final history = await FileTransferService().searchHistoryByRequest({
        'path': widget.path,
      });
      if (mounted) {
        setState(() {
          _history = history
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = ErrorMessageUtils.userFacingMessage(e); _isLoading = false; });
    }
  }

  Future<void> _restore(Map<String, dynamic> entry) async {
    try {
      await FileTransferService().restoreHistoryByRequest(entry);
      if (mounted) SnackBarUtils.showSuccess(context, context.l10n.fileHistoryRestored);
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.fileHistoryRestoreFailed);
    }
  }

  Future<void> _delete(Map<String, dynamic> entry) async {
    try {
      await FileTransferService().deleteHistoryByRequest(entry);
      if (mounted) SnackBarUtils.showSuccess(context, context.l10n.commonDeleted);
      _load();
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.commonDeleteFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(context.l10n.fileHistoryTitleWith(widget.path)),
        actions: [
          IconButton(tooltip: context.l10n.commonRefresh, icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _history.isEmpty
                  ?  Center(child: Text(context.l10n.fileHistoryEmpty))
                  : ListView.builder(
                      itemCount: _history.length,
                      itemBuilder: (context, index) {
                        final entry = _history[index];
                        return Card(
                          child: ListTile(
                            title: Text(entry['time']?.toString() ?? ''),
                            subtitle: Text(entry['size']?.toString() ?? ''),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.restore),
                                  tooltip: context.l10n.fileHistoryRestore,
                                  onPressed: () => _restore(entry),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  tooltip: context.l10n.commonDelete,
                                  onPressed: () => _delete(entry),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
