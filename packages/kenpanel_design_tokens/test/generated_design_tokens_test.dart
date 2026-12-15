import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenpanel_design_tokens/generated_design_tokens.dart';

/// 包内独立用例：只校验生成物本身，不依赖主工程主题或设计系统预览。
void main() {
  String hex(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  test('模块徽标令牌覆盖 17 个模块并与令牌值一致', () {
    final modules = <String, Color>{
      'servers': GeneratedDesignTokens.moduleServers,
      'files': GeneratedDesignTokens.moduleFiles,
      'containers': GeneratedDesignTokens.moduleContainers,
      'apps': GeneratedDesignTokens.moduleApps,
      'websites': GeneratedDesignTokens.moduleWebsites,
      'ai': GeneratedDesignTokens.moduleAi,
      'vm': GeneratedDesignTokens.moduleVm,
      'verification': GeneratedDesignTokens.moduleVerification,
      'settings': GeneratedDesignTokens.moduleSettings,
      'dashboard': GeneratedDesignTokens.moduleDashboard,
      'databases': GeneratedDesignTokens.moduleDatabases,
      'monitoring': GeneratedDesignTokens.moduleMonitoring,
      'firewall': GeneratedDesignTokens.moduleFirewall,
      'terminal': GeneratedDesignTokens.moduleTerminal,
      'operations': GeneratedDesignTokens.moduleOperations,
      'alert': GeneratedDesignTokens.moduleAlert,
      'openresty': GeneratedDesignTokens.moduleOpenresty,
    };
    expect(modules, hasLength(17));
    expect(
      modules.map((key, value) => MapEntry(key, hex(value))),
      <String, String>{
        'servers': '#2563EB',
        'files': '#2563EB',
        'containers': '#0891B2',
        'apps': '#4F46E5',
        'websites': '#16A34A',
        'ai': '#7C3AED',
        'vm': '#0D9488',
        'verification': '#DC2626',
        'settings': '#475569',
        'dashboard': '#16A34A',
        'databases': '#EA580C',
        'monitoring': '#0D9488',
        'firewall': '#DC2626',
        'terminal': '#64748B',
        'operations': '#0EA5E9',
        'alert': '#D97706',
        'openresty': '#0D9488',
      },
    );
    for (final token in modules.values) {
      expect(
        token.toARGB32() >>> 24,
        0xFF,
        reason: '模块徽标色应是不透明色',
      );
    }
  });

  test('强调色 20 项保持设计系统取值', () {
    final accents = <String, Color>{
      'neutralLight': GeneratedDesignTokens.accentNeutralLight,
      'neutralDark': GeneratedDesignTokens.accentNeutralDark,
      'neutralOnLight': GeneratedDesignTokens.accentNeutralOnLight,
      'neutralOnDark': GeneratedDesignTokens.accentNeutralOnDark,
      'emeraldLight': GeneratedDesignTokens.accentEmeraldLight,
      'emeraldDark': GeneratedDesignTokens.accentEmeraldDark,
      'emeraldOnLight': GeneratedDesignTokens.accentEmeraldOnLight,
      'emeraldOnDark': GeneratedDesignTokens.accentEmeraldOnDark,
      'cobaltLight': GeneratedDesignTokens.accentCobaltLight,
      'cobaltDark': GeneratedDesignTokens.accentCobaltDark,
      'cobaltOnLight': GeneratedDesignTokens.accentCobaltOnLight,
      'cobaltOnDark': GeneratedDesignTokens.accentCobaltOnDark,
      'tealLight': GeneratedDesignTokens.accentTealLight,
      'tealDark': GeneratedDesignTokens.accentTealDark,
      'tealOnLight': GeneratedDesignTokens.accentTealOnLight,
      'tealOnDark': GeneratedDesignTokens.accentTealOnDark,
      'amberLight': GeneratedDesignTokens.accentAmberLight,
      'amberDark': GeneratedDesignTokens.accentAmberDark,
      'amberOnLight': GeneratedDesignTokens.accentAmberOnLight,
      'amberOnDark': GeneratedDesignTokens.accentAmberOnDark,
    };
    expect(accents, hasLength(20));
    expect(hex(GeneratedDesignTokens.accentNeutralLight), '#3F4650');
    expect(hex(GeneratedDesignTokens.accentNeutralDark), '#D0D7E2');
    expect(hex(GeneratedDesignTokens.accentEmeraldLight), '#0A7F3E');
    expect(hex(GeneratedDesignTokens.accentEmeraldDark), '#4ADE80');
    expect(hex(GeneratedDesignTokens.accentCobaltLight), '#1D4ED8');
    expect(hex(GeneratedDesignTokens.accentCobaltDark), '#60A5FA');
    expect(hex(GeneratedDesignTokens.accentTealLight), '#0F766E');
    expect(hex(GeneratedDesignTokens.accentTealDark), '#2DD4BF');
    expect(hex(GeneratedDesignTokens.accentAmberLight), '#B45309');
    expect(hex(GeneratedDesignTokens.accentAmberDark), '#FBBF24');
  });

  test('语义色与状态文字色保持令牌值', () {
    expect(hex(GeneratedDesignTokens.semanticSuccess), '#16A34A');
    expect(hex(GeneratedDesignTokens.semanticWarning), '#F59E0B');
    expect(hex(GeneratedDesignTokens.semanticDanger), '#DC2626');
    expect(hex(GeneratedDesignTokens.semanticInfo), '#0284C7');
    expect(hex(GeneratedDesignTokens.semanticSuccessTextLight), '#166534');
    expect(hex(GeneratedDesignTokens.semanticSuccessTextDark), '#86EFAC');
    expect(hex(GeneratedDesignTokens.semanticWarningTextLight), '#92400E');
    expect(hex(GeneratedDesignTokens.semanticWarningTextDark), '#FCD34D');
    expect(hex(GeneratedDesignTokens.semanticDangerTextLight), '#991B1B');
    expect(hex(GeneratedDesignTokens.semanticDangerTextDark), '#FCA5A5');
    expect(hex(GeneratedDesignTokens.semanticInfoTextLight), '#075985');
    expect(hex(GeneratedDesignTokens.semanticInfoTextDark), '#7DD3FC');
  });

  test('间距与字号保持 6 项刻度', () {
    expect(<double>[
      GeneratedDesignTokens.spacingXs,
      GeneratedDesignTokens.spacingSm,
      GeneratedDesignTokens.spacingMd,
      GeneratedDesignTokens.spacingLg,
      GeneratedDesignTokens.spacingXl,
      GeneratedDesignTokens.spacing2xl,
    ], <double>[4, 8, 12, 16, 24, 32]);
    expect(<double>[
      GeneratedDesignTokens.fontDisplay,
      GeneratedDesignTokens.fontHeadline,
      GeneratedDesignTokens.fontTitle,
      GeneratedDesignTokens.fontBody,
      GeneratedDesignTokens.fontCaption,
      GeneratedDesignTokens.fontMono,
    ], <double>[28, 22, 16, 14, 12, 13]);
  });
}
