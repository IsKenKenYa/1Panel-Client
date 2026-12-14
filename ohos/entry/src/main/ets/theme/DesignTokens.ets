// 本文件由 tool/generate_design_tokens.dart 从 design/kenpanel-design-system/tokens.json 生成，不要手改。
// 重新生成：dart run tool/generate_design_tokens.dart
// 一致性校验：dart run test/scripts/check_design_tokens.dart
// 令牌数量：颜色 49 条（强调 20 条、语义 12 条、模块徽标 17 条）、间距 6 条、字号 6 条，共 61 条。
/// KenPanel 设计令牌，HarmonyOS 原生轨道取用。
export class DesignTokens {
  private constructor() {}

  // color.accent.*
  static readonly accentNeutralLight: string = '#3F4650';
  static readonly accentNeutralDark: string = '#D0D7E2';
  static readonly accentNeutralOnLight: string = '#FFFFFF';
  static readonly accentNeutralOnDark: string = '#111315';
  static readonly accentEmeraldLight: string = '#0A7F3E';
  static readonly accentEmeraldDark: string = '#4ADE80';
  static readonly accentEmeraldOnLight: string = '#FFFFFF';
  static readonly accentEmeraldOnDark: string = '#052E16';
  static readonly accentCobaltLight: string = '#1D4ED8';
  static readonly accentCobaltDark: string = '#60A5FA';
  static readonly accentCobaltOnLight: string = '#FFFFFF';
  static readonly accentCobaltOnDark: string = '#0A192F';
  static readonly accentTealLight: string = '#0F766E';
  static readonly accentTealDark: string = '#2DD4BF';
  static readonly accentTealOnLight: string = '#FFFFFF';
  static readonly accentTealOnDark: string = '#042F2E';
  static readonly accentAmberLight: string = '#B45309';
  static readonly accentAmberDark: string = '#FBBF24';
  static readonly accentAmberOnLight: string = '#FFFFFF';
  static readonly accentAmberOnDark: string = '#291802';

  // color.semantic.*
  static readonly semanticSuccess: string = '#16A34A';
  static readonly semanticSuccessTextLight: string = '#166534';
  static readonly semanticSuccessTextDark: string = '#86EFAC';
  static readonly semanticWarning: string = '#F59E0B';
  static readonly semanticWarningTextLight: string = '#92400E';
  static readonly semanticWarningTextDark: string = '#FCD34D';
  static readonly semanticDanger: string = '#DC2626';
  static readonly semanticDangerTextLight: string = '#991B1B';
  static readonly semanticDangerTextDark: string = '#FCA5A5';
  static readonly semanticInfo: string = '#0284C7';
  static readonly semanticInfoTextLight: string = '#075985';
  static readonly semanticInfoTextDark: string = '#7DD3FC';

  // color.module.*
  static readonly moduleServers: string = '#2563EB';
  static readonly moduleFiles: string = '#2563EB';
  static readonly moduleContainers: string = '#0891B2';
  static readonly moduleApps: string = '#4F46E5';
  static readonly moduleWebsites: string = '#16A34A';
  static readonly moduleAi: string = '#7C3AED';
  static readonly moduleVm: string = '#0D9488';
  static readonly moduleVerification: string = '#DC2626';
  static readonly moduleSettings: string = '#475569';
  static readonly moduleDashboard: string = '#16A34A';
  static readonly moduleDatabases: string = '#EA580C';
  static readonly moduleMonitoring: string = '#0D9488';
  static readonly moduleFirewall: string = '#DC2626';
  static readonly moduleTerminal: string = '#64748B';
  static readonly moduleOperations: string = '#0EA5E9';
  static readonly moduleAlert: string = '#D97706';
  static readonly moduleOpenresty: string = '#0D9488';

  // spacing.*
  static readonly spacingXs: number = 4;
  static readonly spacingSm: number = 8;
  static readonly spacingMd: number = 12;
  static readonly spacingLg: number = 16;
  static readonly spacingXl: number = 24;
  static readonly spacing2xl: number = 32;

  // typography.scale.*
  static readonly fontDisplay: number = 28;
  static readonly fontHeadline: number = 22;
  static readonly fontTitle: number = 16;
  static readonly fontBody: number = 14;
  static readonly fontCaption: number = 12;
  static readonly fontMono: number = 13;
}
