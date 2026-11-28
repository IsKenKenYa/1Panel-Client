import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';

enum OsDistroKind {
  ubuntu('Ubuntu', Color(0xFFE95420)),
  debian('Debian', Color(0xFFA81D33)),
  centos('CentOS', Color(0xFF932279)),
  rocky('Rocky Linux', Color(0xFF10B981)),
  alma('AlmaLinux', Color(0xFF2D6DF6)),
  fedora('Fedora', Color(0xFF3C6EB4)),
  arch('Arch Linux', Color(0xFF1793D1)),
  alpine('Alpine Linux', Color(0xFF0D597F)),
  openSuse('openSUSE', Color(0xFF73BA25)),
  windows('Windows', Color(0xFF0078D4)),
  darwin('macOS', Color(0xFF5E6AD2)),
  linux('Linux', Color(0xFF546E7A));

  const OsDistroKind(this.displayName, this.brandColor);

  final String displayName;
  final Color brandColor;

  static OsDistroKind detect({String? os, String? platform}) {
    final combined = '${platform ?? ''} ${os ?? ''}'.toLowerCase();
    if (combined.contains('ubuntu')) return OsDistroKind.ubuntu;
    if (combined.contains('debian')) return OsDistroKind.debian;
    if (combined.contains('centos')) return OsDistroKind.centos;
    if (combined.contains('rocky')) return OsDistroKind.rocky;
    if (combined.contains('alma')) return OsDistroKind.alma;
    if (combined.contains('fedora')) return OsDistroKind.fedora;
    if (combined.contains('arch')) return OsDistroKind.arch;
    if (combined.contains('alpine')) return OsDistroKind.alpine;
    if (combined.contains('suse')) return OsDistroKind.openSuse;
    if (combined.contains('windows')) return OsDistroKind.windows;
    if (combined.contains('darwin') || combined.contains('macos')) {
      return OsDistroKind.darwin;
    }
    return OsDistroKind.linux;
  }
}

/// 根据主机 `os` 与 `platform` 字段渲染高对比矢量发行版识别徽标。
class OsDistroBadge extends StatelessWidget {
  const OsDistroBadge({
    super.key,
    required this.kind,
    this.size = 36,
    this.tooltip,
  });

  factory OsDistroBadge.fromSystemInfo({
    Key? key,
    String? os,
    String? platform,
    double size = 36,
  }) {
    final kind = OsDistroKind.detect(os: os, platform: platform);
    final rawParts = [
      if (platform != null && platform.trim().isNotEmpty) platform.trim(),
      if (os != null && os.trim().isNotEmpty) os.trim(),
    ];
    final tooltip =
        rawParts.isNotEmpty ? rawParts.join(' · ') : kind.displayName;
    return OsDistroBadge(
      key: key,
      kind: kind,
      size: size,
      tooltip: tooltip,
    );
  }

  final OsDistroKind kind;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final accent = Color.lerp(
      kind.brandColor,
      scheme.onSurface,
      isDark ? 0.35 : 0.10,
    )!;
    final bg = kind.brandColor.withValues(alpha: isDark ? 0.20 : 0.12);
    final label = tooltip ?? kind.displayName;

    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        image: true,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSm),
            border: Border.all(
              color: kind.brandColor.withValues(alpha: isDark ? 0.30 : 0.22),
            ),
          ),
          alignment: Alignment.center,
          child: SizedBox(
            width: size * 0.56,
            height: size * 0.56,
            child: CustomPaint(
              painter: _OsDistroMarkPainter(kind: kind, color: accent),
            ),
          ),
        ),
      ),
    );
  }
}

class _OsDistroMarkPainter extends CustomPainter {
  const _OsDistroMarkPainter({required this.kind, required this.color});

  final OsDistroKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, w * 0.12)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (kind) {
      case OsDistroKind.ubuntu:
        final r = w * 0.33;
        canvas.drawCircle(center, r, stroke);
        for (final angle in const [0.0, 2 * math.pi / 3, 4 * math.pi / 3]) {
          final dx = center.dx + math.cos(angle) * r;
          final dy = center.dy + math.sin(angle) * r;
          canvas.drawCircle(Offset(dx, dy), w * 0.11, fill);
        }
      case OsDistroKind.debian:
        final rect = Rect.fromCenter(center: center, width: w * 0.78, height: h * 0.78);
        canvas.drawArc(rect, -math.pi * 0.65, math.pi * 1.45, false, stroke);
        final inner = Rect.fromCenter(center: center, width: w * 0.40, height: h * 0.40);
        canvas.drawArc(inner, math.pi * 0.15, math.pi * 1.30, false, stroke);
      case OsDistroKind.arch:
      case OsDistroKind.alpine:
        final path = Path()
          ..moveTo(w * 0.50, h * 0.12)
          ..lineTo(w * 0.88, h * 0.86)
          ..lineTo(w * 0.64, h * 0.74)
          ..lineTo(w * 0.50, h * 0.86)
          ..lineTo(w * 0.36, h * 0.74)
          ..lineTo(w * 0.12, h * 0.86)
          ..close();
        canvas.drawPath(path, stroke);
      case OsDistroKind.centos:
        final gap = w * 0.08;
        final box = w * 0.34;
        for (final offset in [
          Offset(center.dx - gap - box, center.dy - gap - box),
          Offset(center.dx + gap, center.dy - gap - box),
          Offset(center.dx - gap - box, center.dy + gap),
          Offset(center.dx + gap, center.dy + gap),
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(offset.dx, offset.dy, box, box),
              Radius.circular(w * 0.07),
            ),
            stroke,
          );
        }
      case OsDistroKind.rocky:
      case OsDistroKind.alma:
      case OsDistroKind.fedora:
      case OsDistroKind.openSuse:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.14, h * 0.14, w * 0.72, h * 0.72),
            Radius.circular(w * 0.24),
          ),
          stroke,
        );
        canvas.drawCircle(center, w * 0.14, fill);
      case OsDistroKind.windows:
        final halfW = w * 0.34;
        final gap = w * 0.08;
        for (final offset in [
          Offset(center.dx - gap - halfW, center.dy - gap - halfW),
          Offset(center.dx + gap, center.dy - gap - halfW),
          Offset(center.dx - gap - halfW, center.dy + gap),
          Offset(center.dx + gap, center.dy + gap),
        ]) {
          canvas.drawRect(
            Rect.fromLTWH(offset.dx, offset.dy, halfW, halfW),
            fill,
          );
        }
      case OsDistroKind.darwin:
      case OsDistroKind.linux:
        final path = Path()
          ..moveTo(w * 0.18, h * 0.28)
          ..lineTo(w * 0.44, h * 0.50)
          ..lineTo(w * 0.18, h * 0.72)
          ..moveTo(w * 0.50, h * 0.72)
          ..lineTo(w * 0.84, h * 0.72);
        canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _OsDistroMarkPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
