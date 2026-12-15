import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/i18n/l10n_x.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/monitoring_models.dart';
import 'app_card.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.title,
    required this.metrics,
    required this.currentLabel,
    required this.minLabel,
    required this.avgLabel,
    required this.maxLabel,
  });

  final String title;
  final SystemMetrics? metrics;
  final String currentLabel;
  final String minLabel;
  final String avgLabel;
  final String maxLabel;

  @override
  Widget build(BuildContext context) {
    final unit = metrics?.unit;
    final current = _formatMetricValue(metrics?.current, unit);
    final minValue = _formatMetricValue(metrics?.min, unit);
    final avgValue = _formatMetricValue(metrics?.avg, unit);
    final maxValue = _formatMetricValue(metrics?.max, unit);
    final values =
        metrics?.dataPoints
            ?.map((point) => point.value)
            .whereType<double>()
            .toList() ??
        const [];
    return AppCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(current, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppDesignTokens.spacingSm),
          if (values.length > 1) ...[
            SizedBox(
              height: 64,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: MetricSparklinePainter(
                    values: values,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingSm),
          ],
          Wrap(
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: [
              MetricStatChip(label: currentLabel, value: current),
              MetricStatChip(label: minLabel, value: minValue),
              MetricStatChip(label: avgLabel, value: avgValue),
              MetricStatChip(label: maxLabel, value: maxValue),
            ],
          ),
        ],
      ),
    );
  }

  String _formatMetricValue(double? value, String? unit) {
    if (value == null) {
      return '--';
    }
    final fixed = value.toStringAsFixed(2);
    if (unit == null || unit.isEmpty) {
      return fixed;
    }
    return '$fixed $unit';
  }
}

class MetricStatChip extends StatelessWidget {
  const MetricStatChip({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text('$label: $value'));
  }
}

class MetricOverviewGrid extends StatelessWidget {
  const MetricOverviewGrid({
    super.key,
    required this.cpuPercent,
    required this.memoryPercent,
    required this.diskPercent,
    required this.load,
  });

  final double? cpuPercent;
  final double? memoryPercent;
  final double? diskPercent;
  final double? load;

  @override
  Widget build(BuildContext context) {
    const gap = AppDesignTokens.spacingSm;
    final l10n = context.l10n;
    final tiles = [
      for (final (label, percent, icon) in [
        (l10n.dashboardCpuUsage, cpuPercent, Icons.developer_board_outlined),
        (l10n.dashboardMemoryUsage, memoryPercent, Icons.memory_outlined),
        (l10n.dashboardDiskUsage, diskPercent, Icons.storage_outlined),
      ])
        MetricOverviewTile(
          label: label,
          percent: percent,
          icon: icon,
          value: percent == null ? '--' : '${percent.toStringAsFixed(1)}%',
        ),
      MetricOverviewTile(
        label: l10n.serverLoadLabel,
        percent: null,
        icon: Icons.speed_outlined,
        value: load?.toStringAsFixed(2) ?? '--',
      ),
    ];
    final textScaler = MediaQuery.textScalerOf(context);
    final minTileWidth = 130 * textScaler.scale(12) / 12;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final tileWidth = width >= minTileWidth * 2 + gap
            ? (width - gap) / 2
            : width;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles) SizedBox(width: tileWidth, child: tile),
          ],
        );
      },
    );
  }
}

class MetricOverviewTile extends StatelessWidget {
  const MetricOverviewTile({
    super.key,
    required this.label,
    required this.value,
    required this.percent,
    required this.icon,
  });

  final String label;
  final String value;
  final double? percent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColor = _statusColor(scheme);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppDesignTokens.spacingMd),
        decoration: BoxDecoration(
          color: AppTheme.cardSurface(scheme),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: AppDesignTokens.spacingXs),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppDesignTokens.spacingXs),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDesignTokens.spacingXs),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (percent != null) ...[
              const SizedBox(height: AppDesignTokens.spacingXs),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppDesignTokens.radiusSm),
                  child: LinearProgressIndicator(
                    value: percent! / 100,
                    backgroundColor: scheme.surfaceContainerHighest,
                    color: statusColor,
                    minHeight: 4,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(ColorScheme scheme) {
    final usage = percent;
    if (usage == null) return scheme.onSurfaceVariant.withValues(alpha: 0.4);
    if (usage >= 90) return scheme.error;
    if (usage >= 70) return AppDesignTokens.warning;
    return scheme.primary;
  }
}

class MetricSparklinePainter extends CustomPainter {
  MetricSparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) {
      return;
    }
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final span = maxValue - minValue == 0 ? 1 : maxValue - minValue;
    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final dx = size.width * i / (values.length - 1);
      final normalized = (values[i] - minValue) / span;
      final dy = size.height - normalized * size.height;
      points.add(Offset(dx, dy));
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant MetricSparklinePainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.color != color;
  }
}

/// 平滑过渡的线性用量指示条，兼容无障碍减弱动态效果与标准测试查找。
class AnimatedLinearMeter extends StatelessWidget {
  const AnimatedLinearMeter({
    super.key,
    required this.percent,
    required this.color,
    this.backgroundColor,
    this.minHeight = 7,
    this.borderRadius = 99,
  });

  final double? percent;
  final Color color;
  final Color? backgroundColor;
  final double minHeight;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final target = percent == null
        ? 0.0
        : (percent! / 100.0).clamp(0.0, 1.0).toDouble();
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final trackColor =
        backgroundColor ?? scheme.surfaceContainerHighest.withValues(alpha: 0.75);

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: TweenAnimationBuilder<double>(
          duration: disableAnim ? Duration.zero : AppDesignTokens.motionNormal,
          curve: AppDesignTokens.motionEmphasized,
          tween: Tween<double>(end: target),
          builder: (context, value, _) {
            return LinearProgressIndicator(
              value: value,
              minHeight: minHeight,
              color: color,
              backgroundColor: trackColor,
            );
          },
        ),
      ),
    );
  }
}

/// 实时平滑区域图中的单个采样点。
class SmoothChartPoint {
  const SmoothChartPoint({required this.time, required this.value});

  final DateTime time;
  final double value;
}

/// 实时平滑区域图中的单条曲线配置。
class SmoothAreaSeries {
  const SmoothAreaSeries({required this.points, required this.color});

  final List<SmoothChartPoint> points;
  final Color color;
}

/// 支持多序列、三次贝塞尔插值与渐变填充的平滑区域折线图。
class SmoothAreaChart extends StatelessWidget {
  const SmoothAreaChart({
    super.key,
    required this.series,
    required this.now,
    this.window = const Duration(seconds: 60),
    this.height = 148,
    this.minUpperBound = 2048,
    this.formatTick,
  });

  final List<SmoothAreaSeries> series;
  final DateTime now;
  final Duration window;
  final double height;
  final double minUpperBound;
  final String Function(double value)? formatTick;

  static double calculateUpperBound(double currentMax, double minUpperBound) {
    if (currentMax <= minUpperBound) return minUpperBound;
    final magnitude =
        math.pow(10, (math.log(currentMax) / math.ln10).floor()).toDouble();
    final normalized = currentMax / magnitude;
    final step = normalized <= 1
        ? 1.0
        : normalized <= 2
            ? 2.0
            : normalized <= 5
                ? 5.0
                : 10.0;
    return magnitude * step * 1.2;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final windowStart = now.subtract(window);
    var currentMax = 0.0;
    for (final s in series) {
      for (final point in s.points) {
        if (!point.time.isBefore(windowStart) && point.value > currentMax) {
          currentMax = point.value;
        }
      }
    }
    final upperBound = calculateUpperBound(currentMax, minUpperBound);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRect(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _SmoothAreaChartPainter(
              series: series,
              now: now,
              windowSeconds: window.inMilliseconds / 1000.0,
              upperBound: upperBound,
              gridColor: scheme.outlineVariant.withValues(alpha: 0.35),
              labelStyle: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ) ??
                  TextStyle(
                    fontSize: 10,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                  ),
              formatTick: formatTick,
            ),
          ),
        ),
      ),
    );
  }
}

class _SmoothAreaChartPainter extends CustomPainter {
  const _SmoothAreaChartPainter({
    required this.series,
    required this.now,
    required this.windowSeconds,
    required this.upperBound,
    required this.gridColor,
    required this.labelStyle,
    this.formatTick,
  });

  final List<SmoothAreaSeries> series;
  final DateTime now;
  final double windowSeconds;
  final double upperBound;
  final Color gridColor;
  final TextStyle labelStyle;
  final String Function(double value)? formatTick;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || windowSeconds <= 0) return;
    const stepCount = 3;
    final stepHeight = size.height / stepCount;
    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var i = 0; i <= stepCount; i++) {
      final y = i * stepHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      if (i < stepCount && formatTick != null) {
        final tickVal = upperBound * (1 - i / stepCount);
        final tp = TextPainter(
          text: TextSpan(text: formatTick!(tickVal), style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(6, y + 3));
      }
    }

    for (final s in series) {
      _drawSeries(canvas, size, s);
    }
  }

  void _drawSeries(Canvas canvas, Size size, SmoothAreaSeries s) {
    final visible = <Offset>[];
    for (final point in s.points) {
      final diffSec = now.difference(point.time).inMilliseconds / 1000.0;
      if (diffSec > windowSeconds + 2 || diffSec < -2) continue;
      final x = ((1 - diffSec / windowSeconds) * size.width).clamp(
        0.0,
        size.width,
      );
      final normalized =
          (point.value / upperBound).clamp(0.0, 1.0).toDouble();
      final y = size.height - normalized * (size.height - 8) - 4;
      visible.add(Offset(x, y));
    }
    if (visible.isEmpty) return;

    final path = Path()..moveTo(visible.first.dx, visible.first.dy);
    if (visible.length == 1) {
      path.lineTo(size.width, visible.first.dy);
    } else {
      for (var i = 1; i < visible.length; i++) {
        final prev = visible[i - 1];
        final curr = visible[i];
        final controlX = prev.dx + (curr.dx - prev.dx) / 2;
        path.cubicTo(controlX, prev.dy, controlX, curr.dy, curr.dx, curr.dy);
      }
    }

    final lastX = visible.length == 1 ? size.width : visible.last.dx;
    final fillPath = Path.from(path)
      ..lineTo(lastX, size.height)
      ..lineTo(visible.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          s.color.withValues(alpha: 0.22),
          s.color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = s.color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SmoothAreaChartPainter oldDelegate) {
    return now != oldDelegate.now ||
        upperBound != oldDelegate.upperBound ||
        series != oldDelegate.series;
  }
}
