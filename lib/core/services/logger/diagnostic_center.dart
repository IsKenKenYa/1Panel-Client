import 'dart:collection';

import 'log_sanitizer.dart';

/// 单条操作面包屑（纯内存，零磁盘阻塞）。
class DiagnosticBreadcrumb {
  const DiagnosticBreadcrumb({
    required this.timestamp,
    required this.category,
    required this.action,
    this.detail,
  });

  final DateTime timestamp;
  final String category;
  final String action;
  final String? detail;

  Map<String, Object?> toJson() => <String, Object?>{
        'timestamp': timestamp.toIso8601String(),
        'category': category,
        'action': action,
        if (detail != null && detail!.isNotEmpty) 'detail': detail,
      };
}

/// 单条结构化错误记录（包含短错误编号与脱敏上下文）。
class DiagnosticErrorRecord {
  const DiagnosticErrorRecord({
    required this.id,
    required this.timestamp,
    required this.packageName,
    required this.summary,
    required this.stackFrames,
    required this.breadcrumbs,
  });

  final String id;
  final DateTime timestamp;
  final String packageName;
  final String summary;
  final List<String> stackFrames;
  final List<DiagnosticBreadcrumb> breadcrumbs;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'packageName': packageName,
        'summary': summary,
        'stackFrames': stackFrames,
        'breadcrumbs': breadcrumbs.map((b) => b.toJson()).toList(growable: false),
      };
}

/// 内存态故障诊断中心：零主线程磁盘阻塞的环形缓冲。
///
/// 仅保存最近 50 条操作面包屑与最近 30 条脱敏错误记录；
/// 绝不包含无关应用偏好设置与任何服务器凭据。
class DiagnosticCenter {
  DiagnosticCenter({
    this.maxBreadcrumbs = defaultMaxBreadcrumbs,
    this.maxErrors = defaultMaxErrors,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const int defaultMaxBreadcrumbs = 50;
  static const int defaultMaxErrors = 30;
  static const int maxStackFrames = 6;
  static const int _breadcrumbsPerError = 8;
  static const int _maxSummaryLength = 320;

  static final DiagnosticCenter instance = DiagnosticCenter();

  final int maxBreadcrumbs;
  final int maxErrors;
  final DateTime Function() _clock;

  final ListQueue<DiagnosticBreadcrumb> _breadcrumbs =
      ListQueue<DiagnosticBreadcrumb>();
  final ListQueue<DiagnosticErrorRecord> _errors =
      ListQueue<DiagnosticErrorRecord>();
  int _sequence = 0;

  List<DiagnosticBreadcrumb> get breadcrumbs =>
      List<DiagnosticBreadcrumb>.unmodifiable(_breadcrumbs);

  /// 最新错误排在最前。
  List<DiagnosticErrorRecord> get errors =>
      List<DiagnosticErrorRecord>.unmodifiable(_errors.toList().reversed);

  String? get latestErrorId => _errors.isEmpty ? null : _errors.last.id;

  void recordBreadcrumb({
    required String category,
    required String action,
    String? detail,
  }) {
    final sanitizedDetail = detail == null || detail.trim().isEmpty
        ? null
        : _truncate(LogSanitizer.mask(detail.trim()), 180);
    _breadcrumbs.addLast(
      DiagnosticBreadcrumb(
        timestamp: _clock(),
        category: category.trim().isEmpty ? 'app' : category.trim(),
        action: _truncate(LogSanitizer.mask(action.trim()), 120),
        detail: sanitizedDetail,
      ),
    );
    while (_breadcrumbs.length > maxBreadcrumbs) {
      _breadcrumbs.removeFirst();
    }
  }

  /// 生成短错误编号 `ERR-YYYYMMDD-XXXXXX` 并记录脱敏错误上下文。
  String recordError({
    required String packageName,
    required Object? message,
    Object? error,
    StackTrace? stackTrace,
  }) {
    final now = _clock();
    final id = _nextErrorId(now);
    final rawSummary = error == null
        ? '${message ?? ''}'
        : '${message ?? ''} | $error';
    final summary = _truncate(LogSanitizer.mask(rawSummary.trim()), _maxSummaryLength);
    final frames = _extractSanitizedFrames(stackTrace);
    final recentCrumbs = _breadcrumbs.length <= _breadcrumbsPerError
        ? _breadcrumbs.toList(growable: false)
        : _breadcrumbs
            .toList(growable: false)
            .sublist(_breadcrumbs.length - _breadcrumbsPerError);

    _errors.addLast(
      DiagnosticErrorRecord(
        id: id,
        timestamp: now,
        packageName: packageName.trim().isEmpty ? 'app' : packageName.trim(),
        summary: summary,
        stackFrames: List<String>.unmodifiable(frames),
        breadcrumbs: List<DiagnosticBreadcrumb>.unmodifiable(recentCrumbs),
      ),
    );
    while (_errors.length > maxErrors) {
      _errors.removeFirst();
    }
    return id;
  }

  String _nextErrorId(DateTime now) {
    _sequence++;
    final datePart =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
    final mixed = ((now.microsecondsSinceEpoch ^ (_sequence * 0x9E3779B1)) &
            0xFFFFFF)
        .toRadixString(16)
        .toUpperCase()
        .padLeft(6, '0');
    return 'ERR-$datePart-$mixed';
  }

  List<String> _extractSanitizedFrames(StackTrace? stackTrace) {
    if (stackTrace == null) return const <String>[];
    final lines = stackTrace
        .toString()
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(maxStackFrames)
        .map((line) => _truncate(LogSanitizer.mask(line), 200))
        .toList(growable: false);
    return lines;
  }

  String _truncate(String value, int limit) {
    if (value.length <= limit) return value;
    return '${value.substring(0, limit)}...';
  }

  Map<String, Object?> snapshotSummary() => <String, Object?>{
        'latestErrorId': latestErrorId,
        'errorCount': _errors.length,
        'breadcrumbCount': _breadcrumbs.length,
        'maxErrors': maxErrors,
        'maxBreadcrumbs': maxBreadcrumbs,
        'errors': errors.map((e) => e.toJson()).toList(growable: false),
        'breadcrumbs':
            _breadcrumbs.map((b) => b.toJson()).toList(growable: false),
      };

  /// 生成适合放入脱敏诊断包的结构化文本片段。
  String formatDiagnosticSection({bool isChinese = false}) {
    final buffer = StringBuffer();
    final errorsHeading = isChinese
        ? '## 最近错误 (${_errors.length}/$maxErrors)'
        : '## Recent Errors (${_errors.length}/$maxErrors)';
    final breadcrumbsHeading = isChinese
        ? '## 最近操作轨迹 (${_breadcrumbs.length}/$maxBreadcrumbs)'
        : '## Recent Breadcrumbs (${_breadcrumbs.length}/$maxBreadcrumbs)';
    final emptyItem = isChinese ? '- 无' : '- none';
    buffer.writeln(errorsHeading);
    if (_errors.isEmpty) {
      buffer.writeln(emptyItem);
    } else {
      for (final record in errors) {
        buffer.writeln(
          '- [${record.id}] ${record.timestamp.toIso8601String()} (${record.packageName}) ${record.summary}',
        );
        for (final frame in record.stackFrames) {
          buffer.writeln('    $frame');
        }
      }
    }
    buffer.writeln();
    buffer.writeln(breadcrumbsHeading);
    if (_breadcrumbs.isEmpty) {
      buffer.writeln(emptyItem);
    } else {
      for (final crumb in _breadcrumbs) {
        final detail = crumb.detail == null ? '' : ' (${crumb.detail})';
        buffer.writeln(
          '- ${crumb.timestamp.toIso8601String()} [${crumb.category}] ${crumb.action}$detail',
        );
      }
    }
    return buffer.toString().trimRight();
  }

  void clear() {
    _breadcrumbs.clear();
    _errors.clear();
  }
}
