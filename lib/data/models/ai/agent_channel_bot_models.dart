class AgentChannelBotBase {
  final String accountId;
  final String name;
  final bool enabled;
  final bool isDefault;

  const AgentChannelBotBase({
    this.accountId = '',
    this.name = '',
    this.enabled = true,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'accountId': accountId,
      'name': name,
      'enabled': enabled,
      'isDefault': isDefault,
    };
  }
}

class AgentFeishuBot extends AgentChannelBotBase {
  final String appId;
  final String appSecret;
  final String dmPolicy;
  final List<String> allowFrom;

  const AgentFeishuBot({
    super.accountId,
    super.name,
    super.enabled,
    super.isDefault,
    this.appId = '',
    this.appSecret = '',
    this.dmPolicy = 'pairing',
    this.allowFrom = const <String>[],
  });

  factory AgentFeishuBot.fromJson(Map<String, dynamic> json) {
    return AgentFeishuBot(
      accountId: json['accountId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      isDefault: json['isDefault'] as bool? ?? false,
      appId: json['appId'] as String? ?? '',
      appSecret: json['appSecret'] as String? ?? '',
      dmPolicy: json['dmPolicy'] as String? ?? 'pairing',
      allowFrom: _stringList(json['allowFrom']),
    );
  }

  static List<AgentFeishuBot> fromJsonList(Object? value) {
    if (value is! List) return const <AgentFeishuBot>[];
    return value
        .whereType<Map<String, dynamic>>()
        .map(AgentFeishuBot.fromJson)
        .toList(growable: false);
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      ...super.toJson(),
      'appId': appId,
      'appSecret': appSecret,
      'dmPolicy': dmPolicy,
      'allowFrom': allowFrom,
    };
  }
}

class AgentTelegramBot extends AgentChannelBotBase {
  final String botToken;
  final String dmPolicy;
  final String groupPolicy;
  final String streaming;

  const AgentTelegramBot({
    super.accountId,
    super.name,
    super.enabled,
    super.isDefault,
    this.botToken = '',
    this.dmPolicy = 'pairing',
    this.groupPolicy = 'open',
    this.streaming = 'off',
  });

  factory AgentTelegramBot.fromJson(Map<String, dynamic> json) {
    return AgentTelegramBot(
      accountId: json['accountId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      isDefault: json['isDefault'] as bool? ?? false,
      botToken: json['botToken'] as String? ?? '',
      dmPolicy: json['dmPolicy'] as String? ?? 'pairing',
      groupPolicy: json['groupPolicy'] as String? ?? 'open',
      streaming: json['streaming'] as String? ?? 'off',
    );
  }

  static List<AgentTelegramBot> fromJsonList(Object? value) {
    if (value is! List) return const <AgentTelegramBot>[];
    return value
        .whereType<Map<String, dynamic>>()
        .map(AgentTelegramBot.fromJson)
        .toList(growable: false);
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      ...super.toJson(),
      'botToken': botToken,
      'dmPolicy': dmPolicy,
      'groupPolicy': groupPolicy,
      'streaming': streaming,
    };
  }
}

class AgentDiscordBot extends AgentChannelBotBase {
  final String token;

  const AgentDiscordBot({
    super.accountId,
    super.name,
    super.enabled,
    super.isDefault,
    this.token = '',
  });

  factory AgentDiscordBot.fromJson(Map<String, dynamic> json) {
    return AgentDiscordBot(
      accountId: json['accountId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      isDefault: json['isDefault'] as bool? ?? false,
      token: json['token'] as String? ?? '',
    );
  }

  static List<AgentDiscordBot> fromJsonList(Object? value) {
    if (value is! List) return const <AgentDiscordBot>[];
    return value
        .whereType<Map<String, dynamic>>()
        .map(AgentDiscordBot.fromJson)
        .toList(growable: false);
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      ...super.toJson(),
      'token': token,
    };
  }
}

class AgentDingTalkBot extends AgentChannelBotBase {
  final String clientId;
  final String clientSecret;

  const AgentDingTalkBot({
    super.accountId,
    super.name,
    super.enabled,
    super.isDefault,
    this.clientId = '',
    this.clientSecret = '',
  });

  factory AgentDingTalkBot.fromJson(Map<String, dynamic> json) {
    return AgentDingTalkBot(
      accountId: json['accountId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      isDefault: json['isDefault'] as bool? ?? false,
      clientId: json['clientId'] as String? ?? '',
      clientSecret: json['clientSecret'] as String? ?? '',
    );
  }

  static List<AgentDingTalkBot> fromJsonList(Object? value) {
    if (value is! List) return const <AgentDingTalkBot>[];
    return value
        .whereType<Map<String, dynamic>>()
        .map(AgentDingTalkBot.fromJson)
        .toList(growable: false);
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      ...super.toJson(),
      'clientId': clientId,
      'clientSecret': clientSecret,
    };
  }
}

class AgentQQBotBot extends AgentChannelBotBase {
  final String appId;
  final String clientSecret;
  final List<String> allowFrom;
  final String systemPrompt;

  const AgentQQBotBot({
    super.accountId,
    super.name,
    super.enabled,
    super.isDefault,
    this.appId = '',
    this.clientSecret = '',
    this.allowFrom = const <String>[],
    this.systemPrompt = '',
  });

  factory AgentQQBotBot.fromJson(Map<String, dynamic> json) {
    return AgentQQBotBot(
      accountId: json['accountId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      isDefault: json['isDefault'] as bool? ?? false,
      appId: json['appId'] as String? ?? '',
      clientSecret: json['clientSecret'] as String? ?? '',
      allowFrom: _stringList(json['allowFrom']),
      systemPrompt: json['systemPrompt'] as String? ?? '',
    );
  }

  static List<AgentQQBotBot> fromJsonList(Object? value) {
    if (value is! List) return const <AgentQQBotBot>[];
    return value
        .whereType<Map<String, dynamic>>()
        .map(AgentQQBotBot.fromJson)
        .toList(growable: false);
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      ...super.toJson(),
      'appId': appId,
      'clientSecret': clientSecret,
      'allowFrom': allowFrom,
      'systemPrompt': systemPrompt,
    };
  }
}

List<String> _stringList(Object? value) {
  if (value is! List) return const <String>[];
  return value.map((item) => '$item').where((item) => item.isNotEmpty).toList(growable: false);
}
