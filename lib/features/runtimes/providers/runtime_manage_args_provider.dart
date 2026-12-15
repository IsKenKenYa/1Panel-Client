import 'package:flutter/foundation.dart';

import 'package:onepanel_client/data/models/runtime_manage_args.dart';

/// 运行态详情页 Provider 共用的初始化流程。
///
/// PHP 扩展、PHP 配置、Supervisor 三个页面都从路由参数取得运行态标识与名称，
/// 然后立刻加载首屏数据。这段初始化写在 mixin 里，各 Provider 只实现自己的
/// [load]。
mixin RuntimeManageArgsProvider on ChangeNotifier {
  int? runtimeId;

  String runtimeName = '';

  /// 首屏数据加载，由各 Provider 实现。
  Future<void> load();

  Future<void> initialize(RuntimeManageArgs args) async {
    runtimeId = args.runtimeId;
    runtimeName = args.runtimeName ?? '';
    await load();
  }
}
