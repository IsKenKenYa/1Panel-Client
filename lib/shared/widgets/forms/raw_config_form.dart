import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';

import 'app_form_panel.dart';

/// 按原文编辑配置文件的通用表单：多行文本 + 保存并返回文本。
///
/// 用法：配合 `showAdaptiveFormPanel<String>` 打开，返回值即编辑后的文本。
class RawConfigForm extends StatefulWidget {
  const RawConfigForm({super.key, required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<RawConfigForm> createState() => _RawConfigFormState();
}

class _RawConfigFormState extends State<RawConfigForm> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormPanel(
      title: widget.title,
      content: TextField(
        controller: _controller,
        maxLines: 12,
        minLines: 8,
      ),
      confirmLabel: context.l10n.commonSave,
      onConfirm: () async => Navigator.of(context).pop(_controller.text),
    );
  }
}
