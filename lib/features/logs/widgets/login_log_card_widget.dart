import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/logs_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

import '../utils/logs_l10n_helper.dart';

/// 登录日志条目卡：按列表卡标准展示 IP、归属地址、客户端与状态。
class LoginLogCardWidget extends StatelessWidget {
  const LoginLogCardWidget({
    super.key,
    required this.item,
    required this.onCopy,
  });

  final LoginLogEntry item;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final infoLines = <String>[
      if ((item.address ?? '').isNotEmpty) item.address!,
      if ((item.agent ?? '').isNotEmpty) item.agent!,
      if ((item.status ?? '').isNotEmpty)
        '${l10n.logsTaskDetailStatusLabel}: ${logsStatusLabel(l10n, item.status)}',
      if ((item.createdAt ?? '').isNotEmpty)
        '${l10n.logsTaskDetailCreatedAtLabel}: ${formatLogsTimestamp(item.createdAt)}',
    ];
    return AppCard(
      leading: SectionEntryIconBadge(
        icon: Icons.login_outlined,
        color: _statusColor(item.status),
      ),
      title: item.ip ?? '-',
      subtitle: infoLines.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final line in infoLines)
                  Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
      trailing: IconButton(
        onPressed: onCopy,
        tooltip: l10n.commonCopy,
        icon: const Icon(Icons.copy_outlined),
      ),
    );
  }

  Color? _statusColor(String? status) {
    switch ((status ?? '').trim().toLowerCase()) {
      case 'success':
        return AppDesignTokens.success;
      case 'failed':
        return AppDesignTokens.danger;
      default:
        return null;
    }
  }
}
