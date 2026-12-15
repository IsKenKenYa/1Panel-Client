import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/text_preview_sheet.dart';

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

}
