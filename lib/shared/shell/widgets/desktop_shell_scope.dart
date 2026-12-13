import 'package:flutter/material.dart';

/// 标记当前页面树挂载在桌面端共享壳（`ShellContentHost`）内部。
///
/// 根模块页据此收敛内层重复 `AppBar`，仅在内部栈推入子页时保留返回标题栏。
class DesktopShellScope extends InheritedWidget {
  const DesktopShellScope({
    super.key,
    this.inDesktopShell = true,
    required super.child,
  });

  final bool inDesktopShell;

  static bool isInDesktopShell(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<DesktopShellScope>()
            ?.inDesktopShell ??
        false;
  }

  @override
  bool updateShouldNotify(DesktopShellScope oldWidget) =>
      inDesktopShell != oldWidget.inDesktopShell;
}
