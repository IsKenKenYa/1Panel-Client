import 'package:onepanel_client/data/models/ai/agent_channel_bot_models.dart';

class AgentChannelPairingApproveReq {
  final int agentId;
  final String type;
  final String pairingCode;
  final String? accountId;

  const AgentChannelPairingApproveReq({
    required this.agentId,
    required this.type,
    required this.pairingCode,
    this.accountId,
  });

  factory AgentChannelPairingApproveReq.fromJson(Map<String, dynamic> json) {
    return AgentChannelPairingApproveReq(
      agentId: json['agentId'] as int? ?? 0,
      type: json['type'] as String? ?? '',
      pairingCode: json['pairingCode'] as String? ?? '',
      accountId: json['accountId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'type': type,
      'pairingCode': pairingCode,
      if (accountId != null) 'accountId': accountId,
    };
  }
}

class AgentWeixinLoginReq {
  final int agentId;
  final String taskID;

  const AgentWeixinLoginReq({
    required this.agentId,
    required this.taskID,
  });

  factory AgentWeixinLoginReq.fromJson(Map<String, dynamic> json) {
    return AgentWeixinLoginReq(
      agentId: json['agentId'] as int? ?? 0,
      taskID: json['taskID'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'taskID': taskID,
    };
  }
}

class AgentWecomConfigReq {
  final int agentId;

  const AgentWecomConfigReq({required this.agentId});

  factory AgentWecomConfigReq.fromJson(Map<String, dynamic> json) {
    return AgentWecomConfigReq(agentId: json['agentId'] as int? ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {'agentId': agentId};
  }
}

class AgentWecomConfig {
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final String botId;
  final String secret;
  final bool installed;

  const AgentWecomConfig({
    this.enabled = false,
    this.dmPolicy = 'pairing',
    this.allowFrom = const <String>[],
    this.groupPolicy = 'open',
    this.groupAllowFrom = const <String>[],
    this.botId = '',
    this.secret = '',
    this.installed = false,
  });

  factory AgentWecomConfig.fromJson(Map<String, dynamic> json) {
    return AgentWecomConfig(
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? 'pairing',
      allowFrom: _stringList(json['allowFrom']),
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      botId: json['botId'] as String? ?? '',
      secret: json['secret'] as String? ?? '',
      installed: json['installed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'botId': botId,
      'secret': secret,
      'installed': installed,
    };
  }
}

class AgentWecomConfigUpdateReq {
  final int agentId;
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final String botId;
  final String secret;

  const AgentWecomConfigUpdateReq({
    required this.agentId,
    required this.enabled,
    required this.dmPolicy,
    required this.groupPolicy,
    required this.botId,
    required this.secret,
    this.allowFrom = const <String>[],
    this.groupAllowFrom = const <String>[],
  });

  factory AgentWecomConfigUpdateReq.fromJson(Map<String, dynamic> json) {
    return AgentWecomConfigUpdateReq(
      agentId: json['agentId'] as int? ?? 0,
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? 'pairing',
      allowFrom: _stringList(json['allowFrom']),
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      botId: json['botId'] as String? ?? '',
      secret: json['secret'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'botId': botId,
      'secret': secret,
    };
  }
}

class AgentDingTalkConfigReq {
  final int agentId;

  const AgentDingTalkConfigReq({required this.agentId});

  factory AgentDingTalkConfigReq.fromJson(Map<String, dynamic> json) {
    return AgentDingTalkConfigReq(agentId: json['agentId'] as int? ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {'agentId': agentId};
  }
}

class AgentDingTalkConfig {
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final bool separateSessionByConversation;
  final String groupSessionScope;
  final bool sharedMemoryAcrossConversations;
  final bool asyncMode;
  final String ackText;
  final List<AgentDingTalkBot> bots;
  final bool installed;

  const AgentDingTalkConfig({
    this.enabled = false,
    this.dmPolicy = 'open',
    this.allowFrom = const <String>[],
    this.groupPolicy = 'disabled',
    this.groupAllowFrom = const <String>[],
    this.separateSessionByConversation = true,
    this.groupSessionScope = 'group',
    this.sharedMemoryAcrossConversations = false,
    this.asyncMode = false,
    this.ackText = '',
    this.bots = const <AgentDingTalkBot>[],
    this.installed = false,
  });

  factory AgentDingTalkConfig.fromJson(Map<String, dynamic> json) {
    return AgentDingTalkConfig(
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? 'open',
      allowFrom: _stringList(json['allowFrom']),
      groupPolicy: json['groupPolicy'] as String? ?? 'disabled',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      separateSessionByConversation:
          json['separateSessionByConversation'] as bool? ?? true,
      groupSessionScope: json['groupSessionScope'] as String? ?? 'group',
      sharedMemoryAcrossConversations:
          json['sharedMemoryAcrossConversations'] as bool? ?? false,
      asyncMode: json['asyncMode'] as bool? ?? false,
      ackText: json['ackText'] as String? ?? '',
      bots: AgentDingTalkBot.fromJsonList(json['bots']),
      installed: json['installed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'separateSessionByConversation': separateSessionByConversation,
      'groupSessionScope': groupSessionScope,
      'sharedMemoryAcrossConversations': sharedMemoryAcrossConversations,
      'asyncMode': asyncMode,
      'ackText': ackText,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
      'installed': installed,
    };
  }
}

class AgentDingTalkConfigUpdateReq {
  final int agentId;
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final bool separateSessionByConversation;
  final String groupSessionScope;
  final bool sharedMemoryAcrossConversations;
  final bool asyncMode;
  final String ackText;
  final List<AgentDingTalkBot> bots;

  const AgentDingTalkConfigUpdateReq({
    required this.agentId,
    required this.enabled,
    required this.dmPolicy,
    required this.groupPolicy,
    required this.groupSessionScope,
    required this.bots,
    this.allowFrom = const <String>[],
    this.groupAllowFrom = const <String>[],
    this.separateSessionByConversation = true,
    this.sharedMemoryAcrossConversations = false,
    this.asyncMode = false,
    this.ackText = '',
  });

  factory AgentDingTalkConfigUpdateReq.fromJson(Map<String, dynamic> json) {
    return AgentDingTalkConfigUpdateReq(
      agentId: json['agentId'] as int? ?? 0,
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? 'open',
      allowFrom: _stringList(json['allowFrom']),
      groupPolicy: json['groupPolicy'] as String? ?? 'disabled',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      separateSessionByConversation:
          json['separateSessionByConversation'] as bool? ?? true,
      groupSessionScope: json['groupSessionScope'] as String? ?? 'group',
      sharedMemoryAcrossConversations:
          json['sharedMemoryAcrossConversations'] as bool? ?? false,
      asyncMode: json['asyncMode'] as bool? ?? false,
      ackText: json['ackText'] as String? ?? '',
      bots: AgentDingTalkBot.fromJsonList(json['bots']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'separateSessionByConversation': separateSessionByConversation,
      'groupSessionScope': groupSessionScope,
      'sharedMemoryAcrossConversations': sharedMemoryAcrossConversations,
      'asyncMode': asyncMode,
      'ackText': ackText,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
    };
  }
}

class AgentQQBotConfigReq {
  final int agentId;

  const AgentQQBotConfigReq({required this.agentId});

  factory AgentQQBotConfigReq.fromJson(Map<String, dynamic> json) {
    return AgentQQBotConfigReq(agentId: json['agentId'] as int? ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {'agentId': agentId};
  }
}

class AgentQQBotConfig {
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final List<AgentQQBotBot> bots;
  final bool installed;

  const AgentQQBotConfig({
    this.enabled = false,
    this.dmPolicy = '',
    this.allowFrom = const <String>[],
    this.groupPolicy = '',
    this.groupAllowFrom = const <String>[],
    this.bots = const <AgentQQBotBot>[],
    this.installed = false,
  });

  factory AgentQQBotConfig.fromJson(Map<String, dynamic> json) {
    return AgentQQBotConfig(
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? '',
      allowFrom: _stringList(json['allowFrom']),
      groupPolicy: json['groupPolicy'] as String? ?? '',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      bots: AgentQQBotBot.fromJsonList(json['bots']),
      installed: json['installed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
      'installed': installed,
    };
  }
}

class AgentQQBotConfigUpdateReq {
  final int agentId;
  final bool enabled;
  final List<AgentQQBotBot> bots;
  final String dmPolicy;
  final List<String> allowFrom;
  final String groupPolicy;
  final List<String> groupAllowFrom;

  const AgentQQBotConfigUpdateReq({
    required this.agentId,
    required this.enabled,
    required this.bots,
    this.dmPolicy = '',
    this.allowFrom = const <String>[],
    this.groupPolicy = '',
    this.groupAllowFrom = const <String>[],
  });

  factory AgentQQBotConfigUpdateReq.fromJson(Map<String, dynamic> json) {
    return AgentQQBotConfigUpdateReq(
      agentId: json['agentId'] as int? ?? 0,
      enabled: json['enabled'] as bool? ?? false,
      bots: AgentQQBotBot.fromJsonList(json['bots']),
      dmPolicy: json['dmPolicy'] as String? ?? '',
      allowFrom: _stringList(json['allowFrom']),
      groupPolicy: json['groupPolicy'] as String? ?? '',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'enabled': enabled,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
    };
  }
}

List<String> _stringList(Object? value) {
  if (value is! List) return const <String>[];
  return value.map((item) => '$item').where((item) => item.isNotEmpty).toList(growable: false);
}
