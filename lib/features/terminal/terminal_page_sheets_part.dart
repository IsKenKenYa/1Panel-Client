part of 'terminal_page.dart';

class _HostPickerSheet extends StatefulWidget {
  const _HostPickerSheet({required this.hostTree});

  final List<HostTreeNode> hostTree;

  @override
  State<_HostPickerSheet> createState() => _HostPickerSheetState();
}

class _HostPickerSheetState extends State<_HostPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groups = widget.hostTree
        .map(
          (group) => HostTreeNode(
            id: group.id,
            label: group.label,
            children: group.children
                .where(
                  (item) =>
                      _query.isEmpty ||
                      item.label.toLowerCase().contains(_query.toLowerCase()),
                )
                .toList(growable: false),
          ),
        )
        .where((group) => group.children.isNotEmpty)
        .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ModuleSearchField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value.trim()),
            hintText: context.l10n.commonSearch,
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: groups
                  .map((group) {
                    return ExpansionTile(
                      initiallyExpanded: true,
                      title: Text(group.label),
                      children: group.children
                          .map((child) {
                            return ListTile(
                              minTileHeight: kMinInteractiveDimension,
                              visualDensity: VisualDensity.standard,
                              title: Text(child.label),
                              leading: const Icon(Icons.dns_outlined),
                              onTap: () => Navigator.of(context).pop(child),
                            );
                          })
                          .toList(growable: false),
                    );
                  })
                  .toList(growable: false),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickCommandSheet extends StatefulWidget {
  const _QuickCommandSheet({required this.commandTree});

  final List<CommandTree> commandTree;

  @override
  State<_QuickCommandSheet> createState() => _QuickCommandSheetState();
}

class _QuickCommandSheetState extends State<_QuickCommandSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final commands = _flatten(widget.commandTree)
        .where((entry) {
          if (_query.isEmpty) {
            return true;
          }
          final q = _query.toLowerCase();
          return entry.label.toLowerCase().contains(q) ||
              entry.value.toLowerCase().contains(q);
        })
        .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ModuleSearchField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value.trim()),
            hintText: context.l10n.commonSearch,
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: commands.length,
              itemBuilder: (context, index) {
                final item = commands[index];
                return ListTile(
                  minTileHeight: kMinInteractiveDimension,
                  visualDensity: VisualDensity.standard,
                  title: Text(item.label),
                  subtitle: Text(
                    item.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.of(context).pop(item.value),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<_QuickCommandEntry> _flatten(
    List<CommandTree> nodes, {
    String parent = '',
  }) {
    final results = <_QuickCommandEntry>[];
    for (final node in nodes) {
      final label = node.label?.trim();
      final nextLabel = parent.isEmpty
          ? (label ?? '')
          : (label == null || label.isEmpty ? parent : '$parent / $label');
      final children = node.children ?? const <CommandTree>[];
      if (children.isEmpty && node.value?.trim().isNotEmpty == true) {
        results.add(
          _QuickCommandEntry(
            label: nextLabel.isEmpty ? (node.value ?? '') : nextLabel,
            value: node.value!.trim(),
          ),
        );
        continue;
      }
      results.addAll(_flatten(children, parent: nextLabel));
    }
    return results;
  }
}

class _QuickCommandEntry {
  const _QuickCommandEntry({required this.label, required this.value});

  final String label;
  final String value;
}
