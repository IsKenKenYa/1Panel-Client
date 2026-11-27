import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/text_preview_sheet.dart';

import 'snackbar_utils.dart';

class DebugErrorDialog {
  static void show(BuildContext context, String title, dynamic error,
      {StackTrace? stackTrace}) {
    if (!kDebugMode) return;

    final errorMessage = error.toString();
    final stackTraceStr = stackTrace?.toString() ?? '';
    final detail = stackTraceStr.isEmpty
        ? errorMessage
        : '$errorMessage\n\n$stackTraceStr';
    TextPreviewSheet.show(
      context,
      title: title,
      content: detail,
    );
  }

  @Deprecated('Use SnackBarUtils.showErrorWithDebugDetails instead')
  static void showErrorSnackBar(BuildContext context, String message,
      {dynamic error}) {
    SnackBarUtils.showErrorWithDebugDetails(context, message, error: error);
  }
}

extension DebugErrorCatch<T> on Future<T> {
  Future<T?> catchAndShowError(BuildContext context, {String? title}) async {
    try {
      return await this;
    } catch (e, stackTrace) {
      final message = title != null ? '$title: $e' : '操作失败: $e';
      // Debug: surface stack trace via "详情" action; Release: user-friendly message only
      if (kDebugMode) {
        SnackBarUtils.showErrorWithDebugDetails(
          context,
          message,
          error: e,
          stackTrace: stackTrace,
        );
      } else {
        SnackBarUtils.showError(context, message);
      }
      return null;
    }
  }
}
