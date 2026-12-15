import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// 系统日志文件条目卡：文件图标徽标 + 文件名 + 查看入口。
class SystemLogFileCardWidget extends StatelessWidget {
  const SystemLogFileCardWidget({
    super.key,
    required this.fileName,
    required this.onOpen,
  });

  final String fileName;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      leading: const SectionEntryIconBadge(icon: Icons.description_outlined),
      title: fileName,
      trailing: FilledButton.tonal(
        onPressed: onOpen,
        child: Text(l10n.logsSystemOpenViewerAction),
      ),
    );
  }
}
