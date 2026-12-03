import 'package:flutter/widgets.dart';

import 'package:onepanel_client/data/models/firewall_models.dart';
import 'package:onepanel_client/features/firewall/providers/firewall_rule_list_provider.dart';
import 'package:onepanel_client/shared/state/selection_controller.dart';

/// 防火墙规则页签共用的选择模式与策略筛选状态。
///
/// 三个页签（IP、端口、规则）用的是同一套交互：策略筛选改变后重新拉取列表，
/// 选择模式下可以多选并批量操作。这份逻辑放在这里，页签只需要实现
/// [reloadForStrategy] 说明自己的数据来源。
mixin FirewallRuleTabSelectionMixin<T extends StatefulWidget>
    on State<T> {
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

  /// 拉取列表并在成功后清空选择。
  ///
  /// 列表内容变了，之前的选择就失效；页面被销毁时也不再清空。
  @protected
  Future<void> reloadRules(Future<void> Function() load) async {
    if (!mounted) {
      return;
    }
    await load();
    if (!mounted) {
      return;
    }
    selection.clear();
  }

  /// 把选中的规则批量改成目标策略，已符合目标策略的规则跳过。
  @protected
  Future<void> toggleSelectedStrategy(
    FirewallRuleListProvider provider,
    String strategy,
  ) async {
    if (!selection.hasSelection) {
      return;
    }
    for (final rule in selection.toList()) {
      final current = (rule.strategy ?? '').toLowerCase();
      if (current == strategy) {
        continue;
      }
      await provider.toggleStrategy(rule, strategy);
    }
    if (!mounted) {
      return;
    }
    selection.clear();
  }
}

