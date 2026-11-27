import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/module_search_field.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/shared/widgets/forms/app_form_dialog.dart';

void showSearchDialog(BuildContext context) {
  var query = '';
  final provider = context.read<FilesProvider>();
  showAppFormDialog(
    context,
    title: context.l10n.filesActionSearch,
    confirmLabel: context.l10n.commonSearch,
    content: _SearchInput(
      onChanged: (value) => query = value,
      onClear: () => provider.setSearchQuery(null),
    ),
    onConfirm: () async {
      provider.setSearchQuery(query);
      await provider.loadFiles();
    },
  );
}

class _SearchInput extends StatefulWidget {
  const _SearchInput({required this.onChanged, required this.onClear});

  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  State<_SearchInput> createState() => _SearchInputState();
}

class _SearchInputState extends State<_SearchInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModuleSearchField(
      controller: _controller,
      onChanged: widget.onChanged,
      labelText: context.l10n.filesSearchHint,
      suffixIcon: IconButton(
        icon: const Icon(Icons.clear_outlined),
        tooltip: context.l10n.filesSearchClear,
        onPressed: () {
          _controller.clear();
          widget.onChanged('');
          widget.onClear();
        },
      ),
      autofocus: true,
    );
  }
}
