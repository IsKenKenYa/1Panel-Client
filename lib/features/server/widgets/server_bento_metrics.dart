import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/server_metrics_snapshot.dart';
import 'package:onepanel_client/data/panels/dpanel_adapter.dart';

/// 按使用率阈值返回语义健康色（<60% 绿 / 60–85% 琥珀 / ≥85% 红）。
Color metricHealthColor(double? percent, ColorScheme scheme) {
  if (percent == null) return scheme.outline;
  if (percent >= 85) return AppDesignTokens.danger;
  if (percent >= 60) return AppDesignTokens.warning;
  return AppDesignTokens.success;
}

/// 按当前主题明暗将语义色向 `onSurface` 混合，确保小号文案对比度满足无障碍要求。
Color accessibleMetricTextColor(Color indicatorColor, ColorScheme scheme) {
  final isDark = scheme.brightness == Brightness.dark;
  return Color.lerp(indicatorColor, scheme.onSurface, isDark ? 0.55 : 0.65)!;
}

/// 字节数格式化为紧凑可读文案（如 `14.8 GB`、`98.1 MB`）。
String formatCompactBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unitIndex = 0;
  while (value >= 1024 && unitIndex < units.length - 1) {
    value /= 1024;
    unitIndex++;
  }
  final decimals = value >= 100 || unitIndex == 0 ? 0 : 1;
  return '${value.toStringAsFixed(decimals)} ${units[unitIndex]}';
}

/// 运行时长格式化为简洁标签（如 `72d` / `72天`、`14h`）。
String formatCompactUptime(int seconds, {required bool isZh}) {
  if (seconds <= 0) return '--';
  final days = seconds ~/ 86400;
  if (days >= 1) return isZh ? '$days天' : '${days}d';
  final hours = seconds ~/ 3600;
  if (hours >= 1) return isZh ? '$hours小时' : '${hours}h';
  final minutes = math.max(1, seconds ~/ 60);
  return isZh ? '$minutes分' : '${minutes}m';
}

/// 面向多面板的 Bento 运行态概览：
/// - 容器管理面板（DPanel）展示 Docker 容器、镜像与容器资源占用；
/// - 主机运维面板（1Panel 等）展示负载柱、CPU/内存半弧仪表与根目录磁盘进度条。
class ServerBentoMetrics extends StatelessWidget {
  const ServerBentoMetrics({
    super.key,
    required this.panelType,
    required this.metrics,
  });

  final String panelType;
  final ServerMetricsSnapshot metrics;

  bool get _isDockerPanel =>
      panelType == DPanelAdapter.panelTypeId ||
      (metrics.hasDockerSummary && metrics.diskPercent == null);

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 280 || textScale >= 1.5;
        if (_isDockerPanel) {
          return _DockerBentoView(metrics: metrics, compact: compact);
        }
        return _HostBentoView(metrics: metrics, compact: compact);
      },
    );
  }
}

class _HostBentoView extends StatelessWidget {
  const _HostBentoView({required this.metrics, required this.compact});

  final ServerMetricsSnapshot metrics;
  final bool compact;

  double? _resolvedLoadPercent() {
    if (metrics.loadPercent != null) {
      return metrics.loadPercent!.clamp(0.0, 100.0);
    }
    final load = metrics.load;
    if (load == null) return null;
    final cores = (metrics.cpuCores != null && metrics.cpuCores! > 0)
        ? metrics.cpuCores!
        : 1;
    return (load / cores * 100).clamp(0.0, 100.0);
  }

  String _loadStatusLabel(double? percent, bool isZh) {
    if (percent == null) return '--';
    if (percent >= 85) return isZh ? '繁忙' : 'Busy';
    if (percent >= 60) return isZh ? '正常' : 'Normal';
    return isZh ? '流畅' : 'Smooth';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final loadPct = _resolvedLoadPercent();
    final offline = metrics.isReachable == false;

    final cpuSubtitle = metrics.cpuCores != null && metrics.cpuCores! > 0
        ? (isZh ? '${metrics.cpuCores}核' : '${metrics.cpuCores}C')
        : null;
    final memSubtitle = metrics.memoryUsedBytes != null
        ? formatCompactBytes(metrics.memoryUsedBytes!)
        : (metrics.memoryTotalBytes != null
              ? formatCompactBytes(metrics.memoryTotalBytes!)
              : null);
    final diskLabel =
        (metrics.diskMountPath != null && metrics.diskMountPath!.isNotEmpty)
        ? '${l10n.serverDiskLabel} (${metrics.diskMountPath})'
        : l10n.serverDiskLabel;
    final diskSize = metrics.diskUsedBytes != null
        ? formatCompactBytes(metrics.diskUsedBytes!)
        : null;

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CompactLinearTile(
            label: l10n.serverLoadLabel,
            badge: _loadStatusLabel(loadPct, isZh),
            valueText: loadPct != null
                ? '${loadPct.toStringAsFixed(0)}%'
                : (metrics.load?.toStringAsFixed(2) ?? '--'),
            percent: offline ? 0 : loadPct,
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          _CompactLinearTile(
            label: l10n.serverCpuLabel,
            badge: cpuSubtitle,
            valueText: metrics.cpuPercent == null
                ? '--'
                : '${metrics.cpuPercent!.toStringAsFixed(1)}%',
            percent: offline ? 0 : metrics.cpuPercent,
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          _CompactLinearTile(
            label: l10n.serverMemoryLabel,
            badge: memSubtitle,
            valueText: metrics.memoryPercent == null
                ? '--'
                : '${metrics.memoryPercent!.toStringAsFixed(1)}%',
            percent: offline ? 0 : metrics.memoryPercent,
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          _CompactLinearTile(
            label: diskLabel,
            badge: diskSize,
            valueText: metrics.diskPercent == null
                ? '--'
                : '${metrics.diskPercent!.toStringAsFixed(0)}%',
            percent: offline ? 0 : metrics.diskPercent,
          ),
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 31,
            child: _LoadBarTile(
              title: l10n.serverLoadLabel,
              statusLabel: offline ? '--' : _loadStatusLabel(loadPct, isZh),
              percent: offline ? null : loadPct,
              displayValue: offline
                  ? '--'
                  : (loadPct != null
                        ? '${loadPct.toStringAsFixed(0)}%'
                        : (metrics.load?.toStringAsFixed(2) ?? '--')),
            ),
          ),
          const SizedBox(width: AppDesignTokens.spacingSm),
          Expanded(
            flex: 69,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _ArcGaugeTile(
                          title: l10n.serverCpuLabel,
                          subtitle: cpuSubtitle,
                          percent: offline ? null : metrics.cpuPercent,
                        ),
                      ),
                      const SizedBox(width: AppDesignTokens.spacingSm),
                      Expanded(
                        child: _ArcGaugeTile(
                          title: l10n.serverMemoryLabel,
                          subtitle: memSubtitle,
                          percent: offline ? null : metrics.memoryPercent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingSm),
                _CompactLinearTile(
                  label: diskLabel,
                  badge: diskSize,
                  valueText: offline || metrics.diskPercent == null
                      ? '--'
                      : '${metrics.diskPercent!.toStringAsFixed(0)}%',
                  percent: offline ? null : metrics.diskPercent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DockerBentoView extends StatelessWidget {
  const _DockerBentoView({required this.metrics, required this.compact});

  final ServerMetricsSnapshot metrics;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final offline = metrics.isReachable == false;

    final total = metrics.containersTotal ?? 0;
    final running = metrics.containersRunning ?? 0;
    final stopped =
        metrics.containersStopped ?? math.max(0, total - running);
    final runRatio = total > 0 ? (running / total * 100) : 0.0;
    final imagesText = metrics.imagesCount?.toString() ?? '--';
    final memUsedText = metrics.containerMemoryUsedBytes != null
        ? formatCompactBytes(metrics.containerMemoryUsedBytes!)
        : (metrics.memoryPercent != null
              ? '${metrics.memoryPercent!.toStringAsFixed(1)}%'
              : '--');
    final containerCpu = metrics.containerCpuPercent ?? metrics.cpuPercent;
    final cpuText = containerCpu != null
        ? '${containerCpu.toStringAsFixed(1)}%'
        : '--';

    final containerCard = _BentoCell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l10n.serverModuleContainers,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          Text(
            offline || metrics.containersTotal == null
                ? '--'
                : '$running / $total',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: offline
                  ? scheme.onSurfaceVariant
                  : (running > 0
                        ? accessibleMetricTextColor(
                            AppDesignTokens.success,
                            scheme,
                          )
                        : scheme.onSurface),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingXs),
          Text(
            offline || metrics.containersTotal == null
                ? (isZh ? '容器状态未知' : 'Status unknown')
                : (isZh ? '已停止 $stopped' : '$stopped stopped'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    final imagesTile = _BentoCell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isZh ? '镜像' : 'Images',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingXs),
          Text(
            offline ? '--' : imagesText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    final resourceTile = _BentoCell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isZh ? '容器占用' : 'Usage',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingXs),
          Text(
            offline ? '--' : memUsedText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (!offline && containerCpu != null) ...[
            const SizedBox(height: 2),
            Text(
              'CPU $cpuText',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );

    final compactPanelVersion = metrics.panelVersion?.split(' ').first;
    final engineBar = _CompactLinearTile(
      label: metrics.engineVersion ?? 'Docker Engine',
      badge: compactPanelVersion,
      valueText: offline || metrics.containersTotal == null
          ? '--'
          : '${runRatio.toStringAsFixed(0)}%',
      percent: offline || metrics.containersTotal == null ? null : runRatio,
      overrideColor: AppDesignTokens.success,
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          containerCard,
          const SizedBox(height: AppDesignTokens.spacingSm),
          imagesTile,
          const SizedBox(height: AppDesignTokens.spacingSm),
          resourceTile,
          const SizedBox(height: AppDesignTokens.spacingSm),
          engineBar,
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 36, child: containerCard),
          const SizedBox(width: AppDesignTokens.spacingSm),
          Expanded(
            flex: 64,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: imagesTile),
                      const SizedBox(width: AppDesignTokens.spacingSm),
                      Expanded(child: resourceTile),
                    ],
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingSm),
                engineBar,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoCell extends StatelessWidget {
  const _BentoCell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: child,
    );
  }
}

class _LoadBarTile extends StatelessWidget {
  const _LoadBarTile({
    required this.title,
    required this.statusLabel,
    required this.percent,
    required this.displayValue,
  });

  final String title;
  final String statusLabel;
  final double? percent;
  final String displayValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = metricHealthColor(percent, scheme);
    final fillRatio = ((percent ?? 0) / 100).clamp(0.0, 1.0);

    return _BentoCell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 4,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              _MiniStatusPill(label: statusLabel, color: color),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSm),
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned.fill(
                      child: ColoredBox(color: scheme.surfaceContainerHighest),
                    ),
                    if (percent != null && fillRatio > 0)
                      FractionallySizedBox(
                        widthFactor: 1,
                        heightFactor: math.max(0.08, fillRatio),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: color.withValues(
                              alpha: scheme.brightness == Brightness.dark
                                  ? 0.26
                                  : 0.22,
                            ),
                            border: Border(
                              top: BorderSide(color: color, width: 3),
                            ),
                          ),
                        ),
                      ),
                    Center(
                      child: Text(
                        displayValue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArcGaugeTile extends StatelessWidget {
  const _ArcGaugeTile({
    required this.title,
    required this.percent,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final double? percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = metricHealthColor(percent, scheme);
    final valueText = percent == null ? '--' : '${percent!.toStringAsFixed(1)}%';

    return _BentoCell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              _MiniStatusPill(label: subtitle ?? '--', color: color),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: SizedBox(
              width: 66,
              height: 42,
              child: CustomPaint(
                painter: _SemiArcGaugePainter(
                  fraction: percent == null
                      ? 0
                      : (percent! / 100).clamp(0.0, 1.0),
                  activeColor: color,
                  trackColor: scheme.surfaceContainerHighest,
                ),
                child: Align(
                  alignment: const Alignment(0, 0.72),
                  child: Text(
                    valueText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: percent == null
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactLinearTile extends StatelessWidget {
  const _CompactLinearTile({
    required this.label,
    required this.valueText,
    required this.percent,
    this.badge,
    this.overrideColor,
  });

  final String label;
  final String? badge;
  final String valueText;
  final double? percent;
  final Color? overrideColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = overrideColor ?? metricHealthColor(percent, scheme);

    return _BentoCell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (badge != null) _MiniStatusPill(label: badge!, color: color),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      minHeight: 7,
                      value: percent == null
                          ? 0
                          : (percent! / 100).clamp(0.0, 1.0),
                      color: color,
                      backgroundColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                valueText,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: percent == null
                      ? scheme.onSurfaceVariant
                      : accessibleMetricTextColor(color, scheme),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStatusPill extends StatelessWidget {
  const _MiniStatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = accessibleMetricTextColor(color, scheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _SemiArcGaugePainter extends CustomPainter {
  const _SemiArcGaugePainter({
    required this.fraction,
    required this.activeColor,
    required this.trackColor,
  });

  final double fraction;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 5.5;
    final radius = math.min(size.width / 2, size.height) - strokeWidth;
    if (radius <= 0) return;
    final center = Offset(size.width / 2, size.height - strokeWidth * 0.9);
    final rect = Rect.fromCircle(center: center, radius: radius);

    const startAngle = math.pi * 0.92;
    const totalSweep = math.pi * 1.16;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);

    if (fraction > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        startAngle,
        totalSweep * fraction.clamp(0.03, 1.0),
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_SemiArcGaugePainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}
