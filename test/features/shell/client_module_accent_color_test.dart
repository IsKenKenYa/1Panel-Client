import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/shell/models/client_module.dart';

/// 模块徽标色与设计令牌 `color.module.*` 的一致性回归。
///
/// 期望值是 `design/kenpanel-design-system/tokens.json` 里 `color.module`
/// 的十六进制值，由 `test/scripts/check_design_tokens.dart` 守卫与生成物对齐。
/// 令牌改色时先重新生成，再同步这里的期望值。
void main() {
  const tokenModuleColors = <String, Color>{
    'servers': Color(0xFF2563EB),
    'files': Color(0xFF2563EB),
    'containers': Color(0xFF0891B2),
    'apps': Color(0xFF4F46E5),
    'websites': Color(0xFF16A34A),
    'ai': Color(0xFF7C3AED),
    'vm': Color(0xFF0D9488),
    'verification': Color(0xFFDC2626),
    'settings': Color(0xFF475569),
    'dashboard': Color(0xFF16A34A),
    'databases': Color(0xFFEA580C),
    'monitoring': Color(0xFF0D9488),
    'firewall': Color(0xFFDC2626),
    'terminal': Color(0xFF64748B),
  };

  test('ClientModule.accentColor 逐项等于 color.module 令牌值', () {
    const expected = <ClientModule, String>{
      ClientModule.servers: 'servers',
      ClientModule.files: 'files',
      ClientModule.containers: 'containers',
      ClientModule.apps: 'apps',
      ClientModule.websites: 'websites',
      ClientModule.ai: 'ai',
      ClientModule.vm: 'vm',
      ClientModule.verification: 'verification',
      ClientModule.settings: 'settings',
    };
    expect(
      expected.keys.toSet(),
      ClientModule.values.toSet(),
      reason: '每个 ClientModule 都要有对应的模块令牌键',
    );
    for (final entry in expected.entries) {
      expect(
        entry.key.accentColor,
        tokenModuleColors[entry.value],
        reason: '${entry.key.name} 的徽标色应等于 color.module.${entry.value}',
      );
    }
  });

  test('AppDesignTokens 徽标色板取自 color.module 令牌', () {
    expect(AppDesignTokens.accentBlue, tokenModuleColors['servers']);
    expect(AppDesignTokens.accentCyan, tokenModuleColors['containers']);
    expect(AppDesignTokens.accentIndigo, tokenModuleColors['apps']);
    expect(AppDesignTokens.accentPurple, tokenModuleColors['ai']);
    expect(AppDesignTokens.accentTeal, tokenModuleColors['vm']);
    expect(AppDesignTokens.accentOrange, tokenModuleColors['databases']);
  });

  test('语义色与健康阈值色保持令牌值', () {
    expect(AppDesignTokens.success, const Color(0xFF16A34A));
    expect(AppDesignTokens.warning, const Color(0xFFF59E0B));
    expect(AppDesignTokens.danger, const Color(0xFFDC2626));
  });
}
