import 'package:equatable/equatable.dart';

class FileEncodingConvert extends Equatable {
  final String path;
  final String fromEncoding;
  final String toEncoding;
  final bool? backup;

  const FileEncodingConvert({
    required this.path,
    required this.fromEncoding,
    required this.toEncoding,
    this.backup,
  });

  factory FileEncodingConvert.fromJson(Map<String, dynamic> json) {
    return FileEncodingConvert(
      path: json['path'] as String,
      fromEncoding: json['fromEncoding'] as String,
      toEncoding: json['toEncoding'] as String,
      backup: json['backup'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'fromEncoding': fromEncoding,
      'toEncoding': toEncoding,
      'backup': backup,
    };
  }

  @override
  List<Object?> get props => [path, fromEncoding, toEncoding, backup];
}

class FileEncodingResult extends Equatable {
  final bool success;
  final String? convertedPath;
  final String? backupPath;
  final String? error;

  const FileEncodingResult({
    required this.success,
    this.convertedPath,
    this.backupPath,
    this.error,
  });

  factory FileEncodingResult.fromJson(Map<String, dynamic> json) {
    return FileEncodingResult(
      success: json['success'] as bool? ?? false,
      convertedPath: json['convertedPath'] as String?,
      backupPath: json['backupPath'] as String?,
      error: json['error'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'convertedPath': convertedPath,
      'backupPath': backupPath,
      'error': error,
    };
  }

  @override
  List<Object?> get props => [success, convertedPath, backupPath, error];
}

class FileConvertRequest extends Equatable {
  final String path;
  final String fromEncoding;
  final String toEncoding;

  const FileConvertRequest({
    required this.path,
    required this.fromEncoding,
    required this.toEncoding,
  });

  factory FileConvertRequest.fromJson(Map<String, dynamic> json) {
    return FileConvertRequest(
      path: json['path'] as String,
      fromEncoding: json['fromEncoding'] as String,
      toEncoding: json['toEncoding'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'fromEncoding': fromEncoding,
      'toEncoding': toEncoding,
    };
  }

  @override
  List<Object?> get props => [path, fromEncoding, toEncoding];
}

class FileConvertLogRequest extends Equatable {
  final int page;
  final int pageSize;

  const FileConvertLogRequest({
    this.page = 1,
    this.pageSize = 20,
  });

  factory FileConvertLogRequest.fromJson(Map<String, dynamic> json) {
    return FileConvertLogRequest(
      page: json['page'] as int? ?? 1,
      pageSize: json['pageSize'] as int? ?? 20,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'page': page,
      'pageSize': pageSize,
    };
  }

  @override
  List<Object?> get props => [page, pageSize];
}

class FileConvertLogEntry extends Equatable {
  final String date;
  final String type;
  final String log;
  final String status;
  final String message;

  const FileConvertLogEntry({
    this.date = '',
    this.type = '',
    this.log = '',
    this.status = '',
    this.message = '',
  });

  factory FileConvertLogEntry.fromJson(Map<String, dynamic> json) {
    return FileConvertLogEntry(
      date: json['date'] as String? ?? '',
      type: json['type'] as String? ?? '',
      log: json['log'] as String? ?? '',
      status: json['status'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }

  @override
  List<Object?> get props => [date, type, log, status, message];
}
