import 'package:flutter/widgets.dart';

import 'package:onepanel_client/data/models/firewall_models.dart';
import 'package:onepanel_client/shared/state/selection_controller.dart';

/// 防火墙规则页签共用的选择模式与策略筛选状态。
///
/// 三个页签（IP、端口、规则）用的是同一套交互：策略筛选改变后重新拉取列表，
/// 选择模式下可以多选并批量操作。这份逻辑放在这里，页签只需要实现
/// [reloadForStrategy] 说明自己的数据来源。
mixin FirewallRuleTabSelectionMixin<T extends StatefulWidget> on State<T> {
  final SelectionController<FirewallRule> selection =
      SelectionController<FirewallRule>();

  String strategyFilter = 'all';

  bool selectionMode = false;

  /// 按当前 [strategyFilter] 重新拉取列表，由各页签实现。
  Future<void> reloadForStrategy();

  Future<void> onStrategyChanged(String value) async {
    setState(() {
      strategyFilter = value;
    });
    await reloadForStrategy();
  }

  void toggleSelectionMode() {
    setState(() {
      selectionMode = !selectionMode;
      if (!selectionMode) {
        selection.clear();
      }
    });
  }
}
