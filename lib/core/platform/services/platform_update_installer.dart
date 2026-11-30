import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';

enum UpdateInstallStatus {
  launched,
  permissionDenied,
  unsupported,
  failed,
}

class UpdateInstallResult {
  const UpdateInstallResult(this.status, {this.message});

  final UpdateInstallStatus status;
  final String? message;

  bool get isSuccess => status == UpdateInstallStatus.launched;
}

/// Android APK 安装器门面；其他平台只提供下载页跳转。
class PlatformUpdateInstaller {
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<UpdateInstallResult> installApk(String path) async {
    if (!isSupported) {
      return const UpdateInstallResult(UpdateInstallStatus.unsupported);
    }
    final file = File(path);
    if (!file.existsSync()) {
      return const UpdateInstallResult(
        UpdateInstallStatus.failed,
        message: '安装包不存在',
      );
    }

    var permission = await Permission.requestInstallPackages.status;
    if (!permission.isGranted) {
      permission = await Permission.requestInstallPackages.request();
    }
    if (!permission.isGranted) {
      if (permission.isPermanentlyDenied) {
        await openAppSettings();
      }
      return const UpdateInstallResult(UpdateInstallStatus.permissionDenied);
    }

    try {
      final result = await OpenFilex.open(
        path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type == ResultType.done) {
        return const UpdateInstallResult(UpdateInstallStatus.launched);
      }
      return UpdateInstallResult(
        UpdateInstallStatus.failed,
        message: result.message,
      );
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'core.platform.update_installer',
        '拉起系统安装器失败',
        error: error,
        stackTrace: stackTrace,
      );
      return UpdateInstallResult(
        UpdateInstallStatus.failed,
        message: error.toString(),
      );
    }
  }
}
