import 'package:onepanel_client/data/models/ai/agent_channel_bot_models.dart';

class AgentFeishuConfigReq {
  final int agentId;

  const AgentFeishuConfigReq({required this.agentId});

  factory AgentFeishuConfigReq.fromJson(Map<String, dynamic> json) {
    return AgentFeishuConfigReq(agentId: json['agentId'] as int? ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {'agentId': agentId};
  }
}

class AgentFeishuConfig {
  final bool builtinManaged;
  final bool builtinAvailable;
  final bool installed;
  final bool legacy;
  final bool legacyConfigured;
  final bool enabled;
  final bool threadSession;
  final String replyMode;
  final bool streaming;
  final String requireMention;
  final String groupSessionScope;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final String domain;
  final String connectionMode;
  final List<AgentFeishuBot> bots;

  const AgentFeishuConfig({
    this.builtinManaged = false,
    this.builtinAvailable = false,
    this.installed = false,
    this.legacy = false,
    this.legacyConfigured = false,
    this.enabled = false,
    this.threadSession = true,
    this.replyMode = 'auto',
    this.streaming = false,
    this.requireMention = 'open',
    this.groupSessionScope = 'group',
    this.groupPolicy = 'open',
    this.groupAllowFrom = const <String>[],
    this.domain = '',
    this.connectionMode = '',
    this.bots = const <AgentFeishuBot>[],
  });

  factory AgentFeishuConfig.fromJson(Map<String, dynamic> json) {
    return AgentFeishuConfig(
      builtinManaged: json['builtinManaged'] as bool? ?? false,
      builtinAvailable: json['builtinAvailable'] as bool? ?? false,
      installed: json['installed'] as bool? ?? false,
      legacy: json['legacy'] as bool? ?? false,
      legacyConfigured: json['legacyConfigured'] as bool? ?? false,
      enabled: json['enabled'] as bool? ?? false,
      threadSession: json['threadSession'] as bool? ?? true,
      replyMode: json['replyMode'] as String? ?? 'auto',
      streaming: json['streaming'] as bool? ?? false,
      requireMention: json['requireMention'] as String? ?? 'open',
      groupSessionScope: json['groupSessionScope'] as String? ?? 'group',
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      domain: json['domain'] as String? ?? '',
      connectionMode: json['connectionMode'] as String? ?? '',
      bots: AgentFeishuBot.fromJsonList(json['bots']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'builtinManaged': builtinManaged,
      'builtinAvailable': builtinAvailable,
      'installed': installed,
      'legacy': legacy,
      'legacyConfigured': legacyConfigured,
      'enabled': enabled,
      'threadSession': threadSession,
      'replyMode': replyMode,
      'streaming': streaming,
      'requireMention': requireMention,
      'groupSessionScope': groupSessionScope,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'domain': domain,
      'connectionMode': connectionMode,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
    };
  }
}

class AgentFeishuConfigUpdateReq {
  final int agentId;
  final bool enabled;
  final bool threadSession;
  final String replyMode;
  final bool streaming;
  final String requireMention;
  final String groupSessionScope;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final String domain;
  final String connectionMode;
  final List<AgentFeishuBot> bots;

  const AgentFeishuConfigUpdateReq({
    required this.agentId,
    required this.enabled,
    required this.replyMode,
    required this.requireMention,
    required this.groupPolicy,
    required this.bots,
    this.threadSession = true,
    this.streaming = false,
    this.groupSessionScope = 'group',
    this.groupAllowFrom = const <String>[],
    this.domain = '',
    this.connectionMode = '',
  });

  factory AgentFeishuConfigUpdateReq.fromJson(Map<String, dynamic> json) {
    return AgentFeishuConfigUpdateReq(
      agentId: json['agentId'] as int? ?? 0,
      enabled: json['enabled'] as bool? ?? false,
      threadSession: json['threadSession'] as bool? ?? true,
      replyMode: json['replyMode'] as String? ?? 'auto',
      streaming: json['streaming'] as bool? ?? false,
      requireMention: json['requireMention'] as String? ?? 'open',
      groupSessionScope: json['groupSessionScope'] as String? ?? 'group',
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      domain: json['domain'] as String? ?? '',
      connectionMode: json['connectionMode'] as String? ?? '',
      bots: AgentFeishuBot.fromJsonList(json['bots']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'enabled': enabled,
      'threadSession': threadSession,
      'replyMode': replyMode,
      'streaming': streaming,
      'requireMention': requireMention,
      'groupSessionScope': groupSessionScope,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'domain': domain,
      'connectionMode': connectionMode,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
    };
  }
}

class AgentFeishuPairingApproveReq {
  final int agentId;
  final String pairingCode;

  const AgentFeishuPairingApproveReq({
    required this.agentId,
    required this.pairingCode,
  });

  factory AgentFeishuPairingApproveReq.fromJson(Map<String, dynamic> json) {
    return AgentFeishuPairingApproveReq(
      agentId: json['agentId'] as int? ?? 0,
      pairingCode: json['pairingCode'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'pairingCode': pairingCode,
    };
  }
}

class AgentFeishuSwitchReq {
  final int agentId;
  final String taskID;
  final String groupSessionScope;
  final String requireMention;
  final bool? streaming;

  const AgentFeishuSwitchReq({
    required this.agentId,
    required this.taskID,
    required this.groupSessionScope,
    required this.requireMention,
    this.streaming,
  });

  factory AgentFeishuSwitchReq.fromJson(Map<String, dynamic> json) {
    return AgentFeishuSwitchReq(
      agentId: json['agentId'] as int? ?? 0,
      taskID: json['taskID'] as String? ?? '',
      groupSessionScope: json['groupSessionScope'] as String? ?? '',
      requireMention: json['requireMention'] as String? ?? '',
      streaming: json['streaming'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'agentId': agentId,
      'taskID': taskID,
      'groupSessionScope': groupSessionScope,
      'requireMention': requireMention,
    };
    if (streaming != null) json['streaming'] = streaming;
    return json;
  }
}

class AgentTelegramConfigReq {
  final int agentId;

  const AgentTelegramConfigReq({required this.agentId});

  factory AgentTelegramConfigReq.fromJson(Map<String, dynamic> json) {
    return AgentTelegramConfigReq(agentId: json['agentId'] as int? ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {'agentId': agentId};
  }
}

class AgentTelegramConfig {
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final bool requireMention;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final String proxy;
  final String streaming;
  final String defaultAccount;
  final List<AgentTelegramBot> bots;

  const AgentTelegramConfig({
    this.enabled = false,
    this.dmPolicy = 'pairing',
    this.allowFrom = const <String>[],
    this.requireMention = false,
    this.groupPolicy = 'open',
    this.groupAllowFrom = const <String>[],
    this.proxy = '',
    this.streaming = 'off',
    this.defaultAccount = '',
    this.bots = const <AgentTelegramBot>[],
  });

  factory AgentTelegramConfig.fromJson(Map<String, dynamic> json) {
    final streaming = json['streaming'];
    return AgentTelegramConfig(
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? 'pairing',
      allowFrom: _stringList(json['allowFrom']),
      requireMention: json['requireMention'] as bool? ?? false,
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      proxy: json['proxy'] as String? ?? '',
      streaming: streaming is Map
          ? streaming['mode'] as String? ?? 'off'
          : streaming as String? ?? 'off',
      defaultAccount: json['defaultAccount'] as String? ?? '',
      bots: AgentTelegramBot.fromJsonList(json['bots']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'requireMention': requireMention,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'proxy': proxy,
      'streaming': streaming,
      'defaultAccount': defaultAccount,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
    };
  }
}

class AgentTelegramConfigUpdateReq {
  final int agentId;
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final bool requireMention;
  final String groupPolicy;
  final List<String> groupAllowFrom;
  final String proxy;
  final String streaming;
  final String defaultAccount;
  final List<AgentTelegramBot> bots;

  const AgentTelegramConfigUpdateReq({
    required this.agentId,
    required this.enabled,
    required this.dmPolicy,
    required this.groupPolicy,
    required this.streaming,
    required this.defaultAccount,
    required this.bots,
    this.allowFrom = const <String>[],
    this.requireMention = false,
    this.groupAllowFrom = const <String>[],
    this.proxy = '',
  });

  factory AgentTelegramConfigUpdateReq.fromJson(Map<String, dynamic> json) {
    return AgentTelegramConfigUpdateReq(
      agentId: json['agentId'] as int? ?? 0,
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? 'pairing',
      allowFrom: _stringList(json['allowFrom']),
      requireMention: json['requireMention'] as bool? ?? false,
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      groupAllowFrom: _stringList(json['groupAllowFrom']),
      proxy: json['proxy'] as String? ?? '',
      streaming: json['streaming'] as String? ?? 'off',
      defaultAccount: json['defaultAccount'] as String? ?? '',
      bots: AgentTelegramBot.fromJsonList(json['bots']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'requireMention': requireMention,
      'groupPolicy': groupPolicy,
      'groupAllowFrom': groupAllowFrom,
      'proxy': proxy,
      'streaming': streaming,
      'defaultAccount': defaultAccount,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
    };
  }
}

class AgentDiscordConfigReq {
  final int agentId;

  const AgentDiscordConfigReq({required this.agentId});

  factory AgentDiscordConfigReq.fromJson(Map<String, dynamic> json) {
    return AgentDiscordConfigReq(agentId: json['agentId'] as int? ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {'agentId': agentId};
  }
}

class AgentDiscordConfig {
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final bool requireMention;
  final String groupPolicy;
  final String proxy;
  final String defaultAccount;
  final List<AgentDiscordBot> bots;

  const AgentDiscordConfig({
    this.enabled = false,
    this.dmPolicy = 'pairing',
    this.allowFrom = const <String>[],
    this.requireMention = false,
    this.groupPolicy = 'open',
    this.proxy = '',
    this.defaultAccount = '',
    this.bots = const <AgentDiscordBot>[],
  });

  factory AgentDiscordConfig.fromJson(Map<String, dynamic> json) {
    return AgentDiscordConfig(
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? 'pairing',
      allowFrom: _stringList(json['allowFrom']),
      requireMention: json['requireMention'] as bool? ?? false,
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      proxy: json['proxy'] as String? ?? '',
      defaultAccount: json['defaultAccount'] as String? ?? '',
      bots: AgentDiscordBot.fromJsonList(json['bots']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'requireMention': requireMention,
      'groupPolicy': groupPolicy,
      'proxy': proxy,
      'defaultAccount': defaultAccount,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
    };
  }
}

class AgentDiscordConfigUpdateReq {
  final int agentId;
  final bool enabled;
  final String dmPolicy;
  final List<String> allowFrom;
  final bool requireMention;
  final String groupPolicy;
  final String proxy;
  final String defaultAccount;
  final List<AgentDiscordBot> bots;

  const AgentDiscordConfigUpdateReq({
    required this.agentId,
    required this.enabled,
    required this.dmPolicy,
    required this.groupPolicy,
    required this.defaultAccount,
    required this.bots,
    this.allowFrom = const <String>[],
    this.requireMention = false,
    this.proxy = '',
  });

  factory AgentDiscordConfigUpdateReq.fromJson(Map<String, dynamic> json) {
    return AgentDiscordConfigUpdateReq(
      agentId: json['agentId'] as int? ?? 0,
      enabled: json['enabled'] as bool? ?? false,
      dmPolicy: json['dmPolicy'] as String? ?? 'pairing',
      allowFrom: _stringList(json['allowFrom']),
      requireMention: json['requireMention'] as bool? ?? false,
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      proxy: json['proxy'] as String? ?? '',
      defaultAccount: json['defaultAccount'] as String? ?? '',
      bots: AgentDiscordBot.fromJsonList(json['bots']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'enabled': enabled,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
      'requireMention': requireMention,
      'groupPolicy': groupPolicy,
      'proxy': proxy,
      'defaultAccount': defaultAccount,
      'bots': bots.map((bot) => bot.toJson()).toList(growable: false),
    };
  }
}

List<String> _stringList(Object? value) {
  if (value is! List) return const <String>[];
  return value.map((item) => '$item').where((item) => item.isNotEmpty).toList(growable: false);
}
