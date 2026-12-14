import 'package:flutter/material.dart';

import 'package:kenpanel_design_tokens/generated_design_tokens.dart';

class AppDesignTokens {
  const AppDesignTokens._();

  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 20;

  /// M3 Expressive 大圆角：bottom sheet / dialog / 大型容器。
  static const double radiusXl = 28;

  static const double spacingXs = GeneratedDesignTokens.spacingXs;
  static const double spacingSm = GeneratedDesignTokens.spacingSm;
  static const double spacingMd = GeneratedDesignTokens.spacingMd;
  static const double spacingLg = GeneratedDesignTokens.spacingLg;
  static const double spacingXl = GeneratedDesignTokens.spacingXl;

  /// M3 Expressive 信息密度：列表卡行内边距收紧（原 pagePadding 16/24），
  /// 用于高密度数据列表（文件、容器、日志），常规表单卡片维持原值。
  static const EdgeInsets listCardPadding = EdgeInsets.symmetric(
    horizontal: spacingMd,
    vertical: spacingSm + 2,
  );

  /// M3 Expressive 内容卡内边距：16dp 四周，与分区标题行的 44dp 高度配合。
  static const EdgeInsets cardPadding = EdgeInsets.all(spacingLg);

  /// 分区卡片内单条数据的垂直内边距，保证触控行不低于 72dp。
  static const EdgeInsets dataRowPadding = EdgeInsets.symmetric(
    horizontal: spacingLg,
    vertical: spacingMd + 2,
  );

  /// 列表项垂直间距：高密度列表相邻卡片间 6px（原 4px 保持呼吸感）。
  static const double listCardGap = spacingXs + 2;

  static const Duration motionFast = Duration(milliseconds: 150);
  static const Duration motionNormal = Duration(milliseconds: 240);

  /// M3 Expressive emphasized easing（Flutter 内置 emphasized 曲线）。
  static const Curve motionEmphasized = Curves.easeInOutCubicEmphasized;
  static const Curve motionStandard = Easing.standard;

  /// 默认种子色：中性灰。客户端工具不设定品牌色，取不到系统动态色
  /// 且用户未选色时，以中性配色生成全套色彩角色。
  static const Color seedColor = Color(0xFF757575);

  static const Color success = GeneratedDesignTokens.semanticSuccess;
  static const Color warning = GeneratedDesignTokens.semanticWarning;
  static const Color danger = GeneratedDesignTokens.semanticDanger;
  static const Color info = GeneratedDesignTokens.semanticInfo;

  /// 模块入口与指标徽标的柔和语义色板（配合 SectionEntryIconBadge 深浅自动校正对比度）。
  ///
  /// 取值来自设计令牌 `color.module.*`，改色只改
  /// `design/kenpanel-design-system/tokens.json` 后重新生成，不在代码里另写一份。
  static const Color accentBlue = GeneratedDesignTokens.moduleServers;
  static const Color accentTeal = GeneratedDesignTokens.moduleVm;
  static const Color accentIndigo = GeneratedDesignTokens.moduleApps;
  static const Color accentPurple = GeneratedDesignTokens.moduleAi;
  static const Color accentCyan = GeneratedDesignTokens.moduleContainers;
  static const Color accentOrange = GeneratedDesignTokens.moduleDatabases;

  /// 粉色只用于个别功能入口的图标点缀，设计令牌暂无对应项，保留手工常量。
  static const Color accentPink = Color(0xFFDB2777);

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: spacingLg,
    vertical: spacingLg,
  );

  /// 滚动页底部还需让位系统安全区与壳层注入的悬浮底栏高度：
  /// 固定 padding 的滚动视图会忽略 MediaQuery 的底部内边距，
  /// 导致末项被悬浮胶囊遮住且无法滚动到可点击位置。
  static EdgeInsets scrollPagePadding(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    if (bottomInset <= 0) {
      return pagePadding;
    }
    return EdgeInsets.only(
      left: pagePadding.left,
      right: pagePadding.right,
      top: pagePadding.top,
      bottom: pagePadding.bottom + bottomInset,
    );
  }
}
