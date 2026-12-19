class AgentAccountModel {
  final int recordId;
  final String id;
  final String name;
  final int contextWindow;
  final int maxTokens;
  final bool reasoning;
  final bool isVerifyModel;
  final List<String> input;

  const AgentAccountModel({
    this.recordId = 0,
    this.id = '',
    this.name = '',
    this.contextWindow = 0,
    this.maxTokens = 0,
    this.reasoning = false,
    this.isVerifyModel = false,
    this.input = const <String>[],
  });

  factory AgentAccountModel.fromJson(Map<String, dynamic> json) {
    return AgentAccountModel(
      recordId: json['recordId'] as int? ?? 0,
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      contextWindow: json['contextWindow'] as int? ?? 0,
      maxTokens: json['maxTokens'] as int? ?? 0,
      reasoning: json['reasoning'] as bool? ?? false,
      isVerifyModel: json['isVerifyModel'] as bool? ?? false,
      input: (json['input'] as List<dynamic>?)
              ?.map((dynamic item) => item.toString())
              .toList() ??
          const <String>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'recordId': recordId,
      'id': id,
      'name': name,
      'contextWindow': contextWindow,
      'maxTokens': maxTokens,
      'reasoning': reasoning,
      if (isVerifyModel) 'isVerifyModel': isVerifyModel,
      'input': input,
    };
  }
}

class AgentAccountModelReq {
  final int accountId;

  const AgentAccountModelReq({required this.accountId});

  factory AgentAccountModelReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountModelReq(accountId: json['accountId'] as int? ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {'accountId': accountId};
  }
}

class AgentAccountModelCreateReq {
  final int accountId;
  final AgentAccountModel model;

  const AgentAccountModelCreateReq({
    required this.accountId,
    required this.model,
  });

  factory AgentAccountModelCreateReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountModelCreateReq(
      accountId: json['accountId'] as int? ?? 0,
      model: AgentAccountModel.fromJson(
        json['model'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accountId': accountId,
      'model': model.toJson(),
    };
  }
}

/// 模型发现请求（POST /ai/accounts/models/discover）。
///
/// 对齐 1Panel v2.6.1 `dto.AgentAccountModelDiscoverReq`：
/// 未传 [accountId]（值为 0）时，[provider]、[baseURL]、[apiKey]、[apiType] 均为必填。
class AgentAccountModelDiscoverReq {
  final int accountId;
  final String accountType;
  final String provider;
  final String baseURL;
  final String apiKey;
  final String apiType;
  final String authMode;

  const AgentAccountModelDiscoverReq({
    this.accountId = 0,
    this.accountType = '',
    this.provider = '',
    this.baseURL = '',
    this.apiKey = '',
    this.apiType = '',
    this.authMode = '',
  });

  /// 校验 `required_without=AccountID` 约束。
  void validate() {
    if (accountId > 0) {
      return;
    }
    if (provider.trim().isEmpty ||
        baseURL.trim().isEmpty ||
        apiKey.trim().isEmpty ||
        apiType.trim().isEmpty) {
      throw ArgumentError(
        'provider, baseURL, apiKey, and apiType are required when accountId is not set',
      );
    }
  }

  factory AgentAccountModelDiscoverReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountModelDiscoverReq(
      accountId: json['accountId'] as int? ?? 0,
      accountType: json['accountType'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      baseURL: json['baseURL'] as String? ?? '',
      apiKey: json['apiKey'] as String? ?? '',
      apiType: json['apiType'] as String? ?? '',
      authMode: json['authMode'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (accountId > 0) 'accountId': accountId,
      if (accountType.isNotEmpty) 'accountType': accountType,
      if (provider.isNotEmpty) 'provider': provider,
      if (baseURL.isNotEmpty) 'baseURL': baseURL,
      if (apiKey.isNotEmpty) 'apiKey': apiKey,
      if (apiType.isNotEmpty) 'apiType': apiType,
      if (authMode.isNotEmpty) 'authMode': authMode,
    };
  }
}

/// 更新账户模型列表请求（POST /ai/accounts/models/update）。
///
/// 对齐 1Panel v2.6.1 `dto.AgentAccountModelUpdateReq`：`models` 必填且至少包含一项，
/// 可选 [verifyModel] 指定验证模型。
class AgentAccountModelUpdateReq {
  final int accountId;
  final List<AgentAccountModel> models;
  final String verifyModel;

  const AgentAccountModelUpdateReq({
    required this.accountId,
    required this.models,
    this.verifyModel = '',
  });

  factory AgentAccountModelUpdateReq.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'];
    final parsedModels = <AgentAccountModel>[];
    if (rawModels is List) {
      for (final item in rawModels) {
        if (item is Map<String, dynamic>) {
          parsedModels.add(AgentAccountModel.fromJson(item));
        } else if (item is Map) {
          parsedModels.add(
            AgentAccountModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    } else if (json['model'] is Map) {
      // 兼容旧版单 model 字段反序列化
      parsedModels.add(
        AgentAccountModel.fromJson(
          Map<String, dynamic>.from(json['model'] as Map),
        ),
      );
    }
    return AgentAccountModelUpdateReq(
      accountId: json['accountId'] as int? ?? 0,
      models: parsedModels,
      verifyModel: json['verifyModel'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    if (models.isEmpty) {
      throw ArgumentError('models must contain at least one item');
    }
    return {
      'accountId': accountId,
      'models':
          models.map((AgentAccountModel item) => item.toJson()).toList(),
      if (verifyModel.isNotEmpty) 'verifyModel': verifyModel,
    };
  }
}

class AgentAccountModelDeleteReq {
  final int accountId;
  final int recordId;

  const AgentAccountModelDeleteReq({
    required this.accountId,
    required this.recordId,
  });

  factory AgentAccountModelDeleteReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountModelDeleteReq(
      accountId: json['accountId'] as int? ?? 0,
      recordId: json['recordId'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accountId': accountId,
      'recordId': recordId,
    };
  }
}

class ProviderModelInfo {
  final String id;
  final String name;
  final int contextWindow;
  final int maxTokens;
  final bool reasoning;
  final List<String> input;

  const ProviderModelInfo({
    this.id = '',
    this.name = '',
    this.contextWindow = 0,
    this.maxTokens = 0,
    this.reasoning = false,
    this.input = const <String>[],
  });

  factory ProviderModelInfo.fromJson(Map<String, dynamic> json) {
    return ProviderModelInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      contextWindow: json['contextWindow'] as int? ?? 0,
      maxTokens: json['maxTokens'] as int? ?? 0,
      reasoning: json['reasoning'] as bool? ?? false,
      input: (json['input'] as List<dynamic>?)
              ?.map((dynamic item) => item.toString())
              .toList() ??
          const <String>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'contextWindow': contextWindow,
      'maxTokens': maxTokens,
      'reasoning': reasoning,
      'input': input,
    };
  }
}

class ProviderAPIInfo {
  final String apiType;
  final String baseUrl;
  final bool editableBaseUrl;
  final bool supportsModelDiscovery;
  final String defaultAuthMode;
  final List<String> authModes;
  final List<ProviderModelInfo> models;

  const ProviderAPIInfo({
    this.apiType = '',
    this.baseUrl = '',
    this.editableBaseUrl = false,
    this.supportsModelDiscovery = false,
    this.defaultAuthMode = '',
    this.authModes = const <String>[],
    this.models = const <ProviderModelInfo>[],
  });

  factory ProviderAPIInfo.fromJson(Map<String, dynamic> json) {
    return ProviderAPIInfo(
      apiType: json['apiType'] as String? ?? '',
      baseUrl: json['baseUrl'] as String? ?? '',
      editableBaseUrl: json['editableBaseUrl'] as bool? ?? false,
      supportsModelDiscovery: json['supportsModelDiscovery'] as bool? ?? false,
      defaultAuthMode: json['defaultAuthMode'] as String? ?? '',
      authModes: (json['authModes'] as List<dynamic>?)
              ?.map((dynamic item) => item.toString())
              .toList() ??
          const <String>[],
      models: (json['models'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(ProviderModelInfo.fromJson)
              .toList() ??
          const <ProviderModelInfo>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'apiType': apiType,
      'baseUrl': baseUrl,
      'editableBaseUrl': editableBaseUrl,
      'supportsModelDiscovery': supportsModelDiscovery,
      'defaultAuthMode': defaultAuthMode,
      'authModes': authModes,
      'models': models.map((ProviderModelInfo item) => item.toJson()).toList(),
    };
  }
}

class ProviderAccountTypeInfo {
  final String key;
  final List<ProviderAPIInfo> apiTypes;

  const ProviderAccountTypeInfo({
    this.key = '',
    this.apiTypes = const <ProviderAPIInfo>[],
  });

  factory ProviderAccountTypeInfo.fromJson(Map<String, dynamic> json) {
    return ProviderAccountTypeInfo(
      key: json['key'] as String? ?? '',
      apiTypes: (json['apiTypes'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) => ProviderAPIInfo.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList() ??
          const <ProviderAPIInfo>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'apiTypes':
          apiTypes.map((ProviderAPIInfo item) => item.toJson()).toList(),
    };
  }
}

class ProviderInfo {
  final List<ProviderAccountTypeInfo> accountTypes;
  final String provider;
  final String displayName;
  final String baseUrl;
  final String defaultApiType;
  final List<String> apiTypes;
  final List<ProviderModelInfo> models;

  const ProviderInfo({
    this.accountTypes = const <ProviderAccountTypeInfo>[],
    this.provider = '',
    this.displayName = '',
    this.baseUrl = '',
    this.defaultApiType = '',
    this.apiTypes = const <String>[],
    this.models = const <ProviderModelInfo>[],
  });

  factory ProviderInfo.fromJson(Map<String, dynamic> json) {
    return ProviderInfo(
      accountTypes: (json['accountTypes'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) => ProviderAccountTypeInfo.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList() ??
          const <ProviderAccountTypeInfo>[],
      provider: json['provider'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      baseUrl: json['baseUrl'] as String? ?? '',
      defaultApiType: json['defaultApiType'] as String? ?? '',
      apiTypes: (json['apiTypes'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map((item) => item['apiType']?.toString() ?? '')
              .where((item) => item.isNotEmpty)
              .toList() ??
          const <String>[],
      models: (json['models'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(ProviderModelInfo.fromJson)
              .toList() ??
          const <ProviderModelInfo>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (accountTypes.isNotEmpty)
        'accountTypes': accountTypes
            .map((ProviderAccountTypeInfo item) => item.toJson())
            .toList(),
      'provider': provider,
      'displayName': displayName,
      'baseUrl': baseUrl,
      'defaultApiType': defaultApiType,
      'apiTypes': apiTypes,
      'models': models.map((ProviderModelInfo item) => item.toJson()).toList(),
    };
  }
}
