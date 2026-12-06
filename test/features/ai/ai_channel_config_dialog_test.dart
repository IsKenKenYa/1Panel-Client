import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/ai/widgets/ai_channel_config_dialog.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('渠道配置弹窗渲染策略字段与机器人列表', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showAiChannelConfigDialog(
                  context,
                  title: 'Feishu',
                  enabled: true,
                  botCountLabel: 'Bots',
                  fields: const <AiChannelFieldSpec>[
                    AiChannelFieldSpec(
                      key: 'replyMode',
                      label: 'Reply mode',
                      initial: 'auto',
                      required: true,
                    ),
                    AiChannelFieldSpec(
                      key: 'groupPolicy',
                      label: 'Group policy',
                      kind: AiChannelFieldKind.select,
                      initial: 'open',
                      options: <String>['open', 'allowlist', 'disabled'],
                      required: true,
                    ),
                  ],
                  bots: const <Map<String, Object?>>[],
                  botSpec: const AiChannelBotSpec(
                    fields: <AiChannelFieldSpec>[
                      AiChannelFieldSpec(
                        key: 'appId',
                        label: 'App ID',
                        required: true,
                      ),
                    ],
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Reply mode'), findsOneWidget);
    expect(find.text('Group policy'), findsOneWidget);
    expect(find.textContaining('Bots'), findsWidgets);
    expect(find.text('default'), findsWidgets);
  });
}
