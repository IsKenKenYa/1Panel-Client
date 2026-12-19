import { describe, it, expect } from '@ohos/hypium';
import { DesignTokens } from '../../../../main/ets/theme/DesignTokens';
import {
  HARMONY_RADIUS_LG,
  HARMONY_RADIUS_MD,
  HARMONY_RADIUS_SM,
  HARMONY_RADIUS_XL,
  destructiveActionColor,
  semanticToneDotColor,
  semanticToneTextColor,
} from '../../../../main/ets/native_ui/HarmonyThemeHelpers';

export default function themeHelpersTest() {
  describe('ThemeHelpersTest', function () {
    it('mapsSemanticTonesToDesignTokens', 0, function () {
      expect(semanticToneTextColor('positive', false)).assertEqual(DesignTokens.semanticSuccessTextLight);
      expect(semanticToneTextColor('positive', true)).assertEqual(DesignTokens.semanticSuccessTextDark);
      expect(semanticToneTextColor('warning', false)).assertEqual(DesignTokens.semanticWarningTextLight);
      expect(semanticToneTextColor('warning', true)).assertEqual(DesignTokens.semanticWarningTextDark);
      expect(semanticToneTextColor('negative', false)).assertEqual(DesignTokens.semanticDangerTextLight);
      expect(semanticToneTextColor('negative', true)).assertEqual(DesignTokens.semanticDangerTextDark);
      expect(semanticToneTextColor('info', false)).assertEqual(DesignTokens.semanticInfoTextLight);
      expect(semanticToneTextColor('info', true)).assertEqual(DesignTokens.semanticInfoTextDark);
      expect(semanticToneTextColor('neutral', false)).assertEqual(DesignTokens.accentNeutralLight);
      expect(semanticToneTextColor('neutral', true)).assertEqual(DesignTokens.accentNeutralDark);
    });

    it('mapsSemanticDotsAndDestructiveColor', 0, function () {
      expect(semanticToneDotColor('running')).assertEqual(DesignTokens.semanticSuccess);
      expect(semanticToneDotColor('paused')).assertEqual(DesignTokens.semanticWarning);
      expect(semanticToneDotColor('failed')).assertEqual(DesignTokens.semanticDanger);
      expect(semanticToneDotColor('waiting')).assertEqual(DesignTokens.semanticInfo);
      expect(destructiveActionColor(false)).assertEqual(DesignTokens.semanticDanger);
      expect(destructiveActionColor(true)).assertEqual(DesignTokens.semanticDangerTextDark);
    });

    it('exposesContinuousCornerRadii', 0, function () {
      expect(HARMONY_RADIUS_SM).assertEqual(10);
      expect(HARMONY_RADIUS_MD).assertEqual(16);
      expect(HARMONY_RADIUS_LG).assertEqual(22);
      expect(HARMONY_RADIUS_XL).assertEqual(24);
    });
  });
}
