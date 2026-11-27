import 'dart:math' as math;

/// 统一字节容量格式化（如 `0 B`、`14.8 GB`、`98.1 MB`）。
String formatBytes(int bytes) {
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

/// 统一运行时长紧凑格式化（如 `72天` / `72d`、`14小时` / `14h`）。
String formatCompactUptime(int seconds, {required bool isZh}) {
  if (seconds <= 0) return '--';
  final days = seconds ~/ 86400;
  if (days >= 1) return isZh ? '$days天' : '${days}d';
  final hours = seconds ~/ 3600;
  if (hours >= 1) return isZh ? '$hours小时' : '${hours}h';
  final minutes = math.max(1, seconds ~/ 60);
  return isZh ? '$minutes分' : '${minutes}m';
}
