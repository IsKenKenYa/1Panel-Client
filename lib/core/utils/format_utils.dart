import 'dart:math' as math;

enum ByteSizeFormat {
  compact({
    0: ('B', 0),
    1: ('KB', 1),
    2: ('MB', 1),
    3: ('GB', 1),
    4: ('TB', 1),
  }, wholeNumberThreshold: 100, clampNonPositive: true),
  fixedGB({
    0: ('B', 0),
    1: ('KB', 1),
    2: ('MB', 1),
    3: ('GB', 1),
  }),
  fixedGBTwoDecimals({
    0: ('B', 0),
    1: ('KB', 2),
    2: ('MB', 2),
    3: ('GB', 2),
  }),
  binary({0: ('B', 0), 2: ('MiB', 1), 3: ('GiB', 1)}),
  binaryTwoGiBDecimals({0: ('B', 0), 2: ('MiB', 1), 3: ('GiB', 2)}),
  gibOnly({0: ('B', 0), 3: ('GiB', 1)}),
  memory({
    0: ('B', 2),
    1: ('KB', 2),
    2: ('MB', 2),
    3: ('GB', 2),
    4: ('TB', 2),
  }, wholeNumberThreshold: 100),
  diskCapacity({
    0: ('B', 1),
    1: ('KB', 1),
    2: ('MB', 1),
    3: ('GB', 1),
    4: ('TB', 1),
    5: ('PB', 1),
  }, wholeNumberThreshold: 10, clampNonPositive: true);

  const ByteSizeFormat(this.units, {
    this.wholeNumberThreshold,
    this.clampNonPositive = false,
  });

  // 键为 1024 的指数，值为单位名称与小数位数。
  final Map<int, (String, int)> units;
  final int? wholeNumberThreshold;
  final bool clampNonPositive;
}

/// 统一字节容量格式化（如 `0 B`、`14.8 GB`、`98.1 MB`）。
String formatBytes(
  num bytes, {
  ByteSizeFormat format = ByteSizeFormat.compact,
}) {
  if (format.clampNonPositive && bytes <= 0) return '0 B';
  final units = format.units;
  var unitIndex = 0;
  final byteValue = bytes.toDouble();
  var value = byteValue;
  for (final index in units.keys) {
    final scaled = byteValue / math.pow(1024, index);
    if (index > unitIndex && scaled >= 1) {
      unitIndex = index;
      value = scaled;
    }
  }
  final (unit, precision) = units[unitIndex]!;
  final wholeNumberThreshold = format.wholeNumberThreshold;
  final decimals = wholeNumberThreshold != null && value >= wholeNumberThreshold
      ? 0
      : precision;
  if (unitIndex == 0 && decimals == 0 && bytes is int) return '$bytes $unit';
  return '${value.toStringAsFixed(decimals)} $unit';
}

/// 兼容动态返回值的字节容量格式化：非数值时直接转为文本返回。
String formatBytesOrRaw(
  dynamic raw, {
  ByteSizeFormat format = ByteSizeFormat.memory,
}) {
  if (raw is! num) return '$raw';
  return formatBytes(raw, format: format);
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
