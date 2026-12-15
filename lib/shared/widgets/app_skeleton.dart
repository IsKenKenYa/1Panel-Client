import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';

/// 共享骨架屏占位块，遵循系统减弱动态效果设置，避免在无动画模式下调度循环帧。
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
  });

  const AppSkeleton.text({
    super.key,
    this.width = 120,
    this.height = 14,
  }) : borderRadius = const BorderRadius.all(Radius.circular(6));

  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final baseColor = isDark
        ? scheme.surfaceContainerHigh
        : scheme.surfaceContainerHighest;
    final highlightColor = isDark
        ? scheme.surfaceContainerHighest
        : scheme.surfaceContainerLowest;
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius:
            borderRadius ?? BorderRadius.circular(AppDesignTokens.radiusSm),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      return ExcludeSemantics(child: box);
    }
    return ExcludeSemantics(
      child: Shimmer.fromColors(
        baseColor: baseColor,
        highlightColor: highlightColor,
        period: const Duration(milliseconds: 1400),
        child: box,
      ),
    );
  }
}

/// 与内容卡规格一致的骨架卡片组，用于首屏加载过渡。
class AppSkeletonCard extends StatelessWidget {
  const AppSkeletonCard({
    super.key,
    this.lines = 3,
    this.height,
  });

  final int lines;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: height,
      padding: AppDesignTokens.cardPadding,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLg),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              AppSkeleton(width: 32, height: 32),
              SizedBox(width: AppDesignTokens.spacingMd),
              Expanded(child: AppSkeleton.text(width: 140, height: 16)),
              SizedBox(width: AppDesignTokens.spacingSm),
              AppSkeleton.text(width: 48, height: 14),
            ],
          ),
          for (var i = 0; i < lines; i++) ...[
            const SizedBox(height: AppDesignTokens.spacingMd),
            AppSkeleton(
              width: i == lines - 1 ? 180 : double.infinity,
              height: 10,
            ),
          ],
        ],
      ),
    );
  }
}

/// 统一的列表骨架屏占位视图，用于替代全页居中转圈。
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    super.key,
    this.itemCount = 4,
    this.linesPerCard = 3,
    this.padding,
    this.shrinkWrap = false,
  });

  final int itemCount;
  final int linesPerCard;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      padding: padding ?? AppDesignTokens.scrollPagePadding(context),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppDesignTokens.spacingMd),
      itemBuilder: (_, _) => AppSkeletonCard(lines: linesPerCard),
    );
  }
}
