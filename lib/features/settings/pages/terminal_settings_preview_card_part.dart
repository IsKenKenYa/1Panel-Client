part of 'terminal_settings_page.dart';

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.settings});

  final TerminalInfo settings;

  @override
  Widget build(BuildContext context) {
    final terminalTheme = TerminalAppearance.buildTheme(settings);
    final style = TerminalAppearance.buildTextStyle(settings);
    final textStyle = style.toTextStyle(color: terminalTheme.foreground);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: AppDesignTokens.cardPadding,
        color: terminalTheme.background,
        child: DefaultTextStyle(
          style: textStyle,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('root@server:~# ls -la'),
              SizedBox(height: 6),
              Text('drwxr-xr-x  2 root root 4096 Apr 28 00:00 .'),
              SizedBox(height: 6),
              Text('中文宽字符 ABC 你好 world'),
            ],
          ),
        ),
      ),
    );
  }
}
