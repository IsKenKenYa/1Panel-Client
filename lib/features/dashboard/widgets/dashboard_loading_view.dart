import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class DashboardLoadingView extends StatelessWidget {
  const DashboardLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final spec = AdaptiveLayoutSpec.of(context);
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: spec.pagePadding,
      child: AdaptiveWidthContainer(
        maxWidth: spec.dashboardMaxWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: AppDesignTokens.spacingSm),
                Text(
                  context.l10n.commonLoading,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDesignTokens.spacingLg),
            const AppSkeletonCard(lines: 2),
            const SizedBox(height: AppDesignTokens.spacingLg),
            const AppSkeletonCard(lines: 3),
            const SizedBox(height: AppDesignTokens.spacingLg),
            const AppSkeletonCard(lines: 4),
          ],
        ),
      ),
    );
  }
}
