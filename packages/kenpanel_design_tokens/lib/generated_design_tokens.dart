// 本文件由 tool/generate_design_tokens.dart 从 design/kenpanel-design-system/tokens.json 生成，不要手改。
// 重新生成：dart run tool/generate_design_tokens.dart
// 一致性校验：dart run test/scripts/check_design_tokens.dart
//
// 平台覆写 platforms.* 由原生轨道各自消费，本文件不生成对应的 Flutter 常量：
//   mdui3 / apple / fluent / harmony
//
// 令牌数量：颜色 49 条（强调 20 条、语义 12 条、模块徽标 17 条）、间距 6 条、字号 6 条，共 61 条。

import 'package:flutter/material.dart';

class GeneratedDesignTokens {
  const GeneratedDesignTokens._();

  // color.accent.*（light / dark / onLight / onDark）
  static const Color accentNeutralLight = Color(0xFF3F4650);
  static const Color accentNeutralDark = Color(0xFFD0D7E2);
  static const Color accentNeutralOnLight = Color(0xFFFFFFFF);
  static const Color accentNeutralOnDark = Color(0xFF111315);
  static const Color accentEmeraldLight = Color(0xFF0A7F3E);
  static const Color accentEmeraldDark = Color(0xFF4ADE80);
  static const Color accentEmeraldOnLight = Color(0xFFFFFFFF);
  static const Color accentEmeraldOnDark = Color(0xFF052E16);
  static const Color accentCobaltLight = Color(0xFF1D4ED8);
  static const Color accentCobaltDark = Color(0xFF60A5FA);
  static const Color accentCobaltOnLight = Color(0xFFFFFFFF);
  static const Color accentCobaltOnDark = Color(0xFF0A192F);
  static const Color accentTealLight = Color(0xFF0F766E);
  static const Color accentTealDark = Color(0xFF2DD4BF);
  static const Color accentTealOnLight = Color(0xFFFFFFFF);
  static const Color accentTealOnDark = Color(0xFF042F2E);
  static const Color accentAmberLight = Color(0xFFB45309);
  static const Color accentAmberDark = Color(0xFFFBBF24);
  static const Color accentAmberOnLight = Color(0xFFFFFFFF);
  static const Color accentAmberOnDark = Color(0xFF291802);

  // color.semantic.*
  static const Color semanticSuccess = Color(0xFF16A34A);
  static const Color semanticSuccessTextLight = Color(0xFF166534);
  static const Color semanticSuccessTextDark = Color(0xFF86EFAC);
  static const Color semanticWarning = Color(0xFFF59E0B);
  static const Color semanticWarningTextLight = Color(0xFF92400E);
  static const Color semanticWarningTextDark = Color(0xFFFCD34D);
  static const Color semanticDanger = Color(0xFFDC2626);
  static const Color semanticDangerTextLight = Color(0xFF991B1B);
  static const Color semanticDangerTextDark = Color(0xFFFCA5A5);
  static const Color semanticInfo = Color(0xFF0284C7);
  static const Color semanticInfoTextLight = Color(0xFF075985);
  static const Color semanticInfoTextDark = Color(0xFF7DD3FC);

  // color.module.*（模块入口徽标语义色）
  static const Color moduleServers = Color(0xFF2563EB);
  static const Color moduleFiles = Color(0xFF2563EB);
  static const Color moduleContainers = Color(0xFF0891B2);
  static const Color moduleApps = Color(0xFF4F46E5);
  static const Color moduleWebsites = Color(0xFF16A34A);
  static const Color moduleAi = Color(0xFF7C3AED);
  static const Color moduleVm = Color(0xFF0D9488);
  static const Color moduleVerification = Color(0xFFDC2626);
  static const Color moduleSettings = Color(0xFF475569);
  static const Color moduleDashboard = Color(0xFF16A34A);
  static const Color moduleDatabases = Color(0xFFEA580C);
  static const Color moduleMonitoring = Color(0xFF0D9488);
  static const Color moduleFirewall = Color(0xFFDC2626);
  static const Color moduleTerminal = Color(0xFF64748B);
  static const Color moduleOperations = Color(0xFF0EA5E9);
  static const Color moduleAlert = Color(0xFFD97706);
  static const Color moduleOpenresty = Color(0xFF0D9488);

  // spacing.*
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 12;
  static const double spacingLg = 16;
  static const double spacingXl = 24;
  static const double spacing2xl = 32;

  // typography.scale.*
  static const double fontDisplay = 28;
  static const double fontHeadline = 22;
  static const double fontTitle = 16;
  static const double fontBody = 14;
  static const double fontCaption = 12;
  static const double fontMono = 13;
}
