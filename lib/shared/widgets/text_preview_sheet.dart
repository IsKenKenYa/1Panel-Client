import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:flutter/services.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';

class TextPreviewSheet extends StatefulWidget {
  const TextPreviewSheet({
    super.key,
    required this.title,
    required this.content,
    this.showLineNumbers = false,
  });

  final String title;
  final String content;
  final bool showLineNumbers;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String content,
    bool showLineNumbers = false,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => TextPreviewSheet(
          title: title,
          content: content,
          showLineNumbers: showLineNumbers,
        ),
      );

  @override
  State<TextPreviewSheet> createState() => _TextPreviewSheetState();
}

class _TextPreviewSheetState extends State<TextPreviewSheet> {
  late bool _showLineNumbers = widget.showLineNumbers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final lines = _showLineNumbers ? widget.content.split('\n') : const <String>[];
    final gutterWidth = lines.isEmpty
        ? 0.0
        : (lines.length.toString().length * 9.0 + 16.0).clamp(32.0, 64.0);

    return SafeArea(
      child: Padding(
        padding: AppDesignTokens.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      setState(() => _showLineNumbers = !_showLineNumbers),
                  icon: Icon(
                    Icons.format_list_numbered_rounded,
                    color: _showLineNumbers
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  tooltip: l10n.textPreviewLineNumbers,
                ),
                IconButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: widget.content));
                    if (!context.mounted) return;
                    SnackBarUtils.showSuccess(context, l10n.commonCopySuccess);
                  },
                  icon: const Icon(Icons.copy_all_outlined),
                  tooltip: l10n.commonCopy,
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: l10n.commonClose,
                ),
              ],
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: AppDesignTokens.cardPadding,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: _showLineNumbers
                    ? ListView.builder(
                        itemCount: lines.length,
                        itemBuilder: (context, index) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: gutterWidth,
                                child: Text(
                                  '${index + 1}',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 13,
                                    color: scheme.onSurfaceVariant
                                        .withValues(alpha: 0.65),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SelectableText(
                                  lines[index],
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      )
                    : SingleChildScrollView(
                        child: SelectableText(
                          widget.content,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
