import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';

/// 设置类页面的统一骨架：固定标题栏与设置页内容宽度。
///
/// 归属 `lib/shared/widgets`，因为设置模块与应用更新模块都要用它；
/// 留在 `lib/features/settings` 会让应用更新模块形成横向依赖。
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text(title), actions: actions),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).settingsBodyMaxWidth,
        child: body,
      ),
    );
  }
}
