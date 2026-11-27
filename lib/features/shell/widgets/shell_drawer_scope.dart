import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/shell/models/client_module.dart';

class ShellDrawerScope extends InheritedWidget {
  const ShellDrawerScope({
    super.key,
    required this.openDrawer,
    this.onSelectModule,
    required super.child,
  });

  final VoidCallback? openDrawer;
  final ValueChanged<ClientModule>? onSelectModule;

  static ShellDrawerScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ShellDrawerScope>();
  }

  @override
  bool updateShouldNotify(covariant ShellDrawerScope oldWidget) {
    return oldWidget.openDrawer != openDrawer ||
        oldWidget.onSelectModule != onSelectModule;
  }
}

Widget? buildShellDrawerLeading(BuildContext context, {Key? key}) {
  final openDrawer = ShellDrawerScope.maybeOf(context)?.openDrawer;
  if (openDrawer == null) {
    return null;
  }

  return IconButton(
    key: key,
    onPressed: openDrawer,
    tooltip: context.l10n.commonMore,
    icon: const Icon(Icons.menu_rounded),
  );
}

/// 壳层根页优先展示抽屉入口（无抽屉模块时不显示返回按钮），
/// 独立推入的子页面才按路由栈深度展示返回按钮。
Widget? buildShellOrBackLeading(BuildContext context, {Key? drawerKey}) {
  final scope = ShellDrawerScope.maybeOf(context);
  if (scope != null) {
    return buildShellDrawerLeading(context, key: drawerKey);
  }
  return Navigator.of(context).canPop() ? const BackButton() : null;
}
