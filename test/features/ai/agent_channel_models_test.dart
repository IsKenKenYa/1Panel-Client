import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_bot_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_enterprise_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_social_models.dart';

void main() {
  test('飞书配置解析机器人并回写完整字段', () {
    final config = AgentFeishuConfig.fromJson(<String, dynamic>{
      'enabled': true,
      'replyMode': 'auto',
      'requireMention': 'true',
      'groupPolicy': 'allowlist',
      'groupAllowFrom': <String>['oc_1'],
      'bots': <dynamic>[
        <String, dynamic>{
          'accountId': 'default',
          'name': 'Default',
          'enabled': true,
          'isDefault': true,
          'appId': 'cli_1',
          'appSecret': 'secret',
          'dmPolicy': 'open',
        },
      ],
    });

    expect(config.bots.single.appId, 'cli_1');
    expect(config.toJson()['bots'], isA<List<dynamic>>());
    expect(config.toJson()['groupPolicy'], 'allowlist');
  });

  test('飞书更新请求包含机器人必填字段', () {
    const request = AgentFeishuConfigUpdateReq(
      agentId: 1,
      enabled: true,
      replyMode: 'auto',
      requireMention: 'open',
      groupPolicy: 'open',
      bots: <AgentFeishuBot>[
        AgentFeishuBot(
          accountId: 'default',
          name: 'Default',
          isDefault: true,
          appId: 'cli_1',
          appSecret: 'secret',
          dmPolicy: 'open',
        ),
      ],
    );

    expect(request.toJson(), contains('bots'));
    expect(request.toJson(), contains('replyMode'));
    expect(request.toJson(), contains('requireMention'));
    expect(request.toJson(), contains('groupPolicy'));
  });

  test('Telegram 读配置兼容流式对象', () {
    final config = AgentTelegramConfig.fromJson(<String, dynamic>{
      'streaming': <String, dynamic>{'mode': 'partial'},
      'defaultAccount': 'default',
      'bots': <dynamic>[
        <String, dynamic>{
          'accountId': 'default',
          'botToken': 'token',
          'dmPolicy': 'pairing',
          'groupPolicy': 'open',
          'streaming': 'partial',
        },
      ],
    });

    expect(config.streaming, 'partial');
    expect(config.defaultAccount, 'default');
    expect(config.bots.single.botToken, 'token');
  });

  test('Discord 更新请求带默认账号与机器人', () {
    const request = AgentDiscordConfigUpdateReq(
      agentId: 1,
      enabled: false,
      dmPolicy: 'pairing',
      groupPolicy: 'open',
      defaultAccount: 'default',
      bots: <AgentDiscordBot>[
        AgentDiscordBot(accountId: 'default', token: 'token', isDefault: true),
      ],
    );

    expect(request.toJson()['defaultAccount'], 'default');
    expect(request.toJson()['bots'], isA<List<dynamic>>());
  });

  test('企业微信读配置包含群策略与名单', () {
    final config = AgentWecomConfig.fromJson(<String, dynamic>{
      'groupPolicy': 'allowlist',
      'groupAllowFrom': <String>['group_1'],
      'allowFrom': <String>['user_1'],
      'botId': 'bot',
      'secret': 'secret',
    });

    expect(config.groupPolicy, 'allowlist');
    expect(config.groupAllowFrom, <String>['group_1']);
    expect(config.allowFrom, <String>['user_1']);
  });

  test('钉钉配置解析会话字段与机器人', () {
    final config = AgentDingTalkConfig.fromJson(<String, dynamic>{
      'groupSessionScope': 'group_sender',
      'asyncMode': true,
      'ackText': '已接收',
      'bots': <dynamic>[
        <String, dynamic>{
          'accountId': 'bot_1',
          'clientId': 'id',
          'clientSecret': 'secret',
        },
      ],
    });

    expect(config.groupSessionScope, 'group_sender');
    expect(config.asyncMode, isTrue);
    expect(config.bots.single.clientId, 'id');
  });

  test('QQ 机器人更新请求带机器人列表', () {
    const request = AgentQQBotConfigUpdateReq(
      agentId: 1,
      enabled: true,
      bots: <AgentQQBotBot>[
        AgentQQBotBot(
          accountId: 'default',
          appId: 'app',
          clientSecret: 'secret',
          allowFrom: <String>['user_1'],
          systemPrompt: 'prompt',
        ),
      ],
    );

    expect(request.toJson()['bots'], isA<List<dynamic>>());
    final bot = (request.toJson()['bots'] as List<dynamic>).single as Map<String, dynamic>;
    expect(bot['appId'], 'app');
    expect(bot['allowFrom'], <String>['user_1']);
  });
}
