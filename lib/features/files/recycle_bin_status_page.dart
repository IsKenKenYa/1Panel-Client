import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/data/models/file/file_recycle.dart';
import 'package:onepanel_client/features/files/files_service.dart';

/// Recycle bin status management page.
/// Mirrors frontend's file recycle status tab.
class RecycleBinStatusPage extends StatefulWidget {
  const RecycleBinStatusPage({super.key});

  @override
  State<RecycleBinStatusPage> createState() => _RecycleBinStatusPageState();
}

class _RecycleBinStatusPageState extends State<RecycleBinStatusPage> {
  FileRecycleStatus? _status;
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
      final status = await FilesService().getRecycleBinStatus();
      if (mounted) {
        setState(() {
          _status = status;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = ErrorMessageUtils.userFacingMessage(e); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final enabled = status?.status == 'Enable';
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title:  Text(context.l10n.recycleBinStatusTitle),
        actions: [
          IconButton(tooltip: context.l10n.commonRefresh, icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : status == null
                  ?  Center(child: Text(context.l10n.commonEmpty))
                  : ListView(
                      padding: AppDesignTokens.cardPadding,
                      children: [
                        Card(
                          child: ListTile(
                            title:  Text(context.l10n.recycleBinTitle),
                            subtitle: Text(
                              'Status: ${status.status ?? 'unknown'} | '
                              'Size: ${formatBytes(status.totalSize)}',
                            ),
                            trailing: Icon(
                              enabled
                                  ? Icons.delete_outline
                                  : Icons.delete_forever,
                              color: enabled
                                  ? AppDesignTokens.success
                                  : Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
    );
  }
}
