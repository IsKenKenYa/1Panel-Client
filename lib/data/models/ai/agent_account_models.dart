import '../common_models.dart';
import 'agent_account_model_pool_models.dart';

class AgentAccountCreateReq {
  final String accountType;
  final String provider;
  final String name;
  final String apiKey;
  final bool rememberApiKey;
  final String baseURL;
  final String apiType;
  final String authMode;
  final String verifyModel;
  final bool? validateAvailability;
  final List<AgentAccountModel>? models;
  final String remark;

  const AgentAccountCreateReq({
    this.accountType = '',
    required this.provider,
    required this.name,
    required this.apiKey,
    required this.rememberApiKey,
    required this.baseURL,
    required this.apiType,
    this.authMode = '',
    this.verifyModel = '',
    this.validateAvailability,
    this.models,
    this.remark = '',
  });

  factory AgentAccountCreateReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountCreateReq(
      accountType: json['accountType'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      name: json['name'] as String? ?? '',
      apiKey: json['apiKey'] as String? ?? '',
      rememberApiKey: json['rememberApiKey'] as bool? ?? false,
      baseURL: json['baseURL'] as String? ?? '',
      apiType: json['apiType'] as String? ?? '',
      authMode: json['authMode'] as String? ?? '',
      verifyModel: json['verifyModel'] as String? ?? '',
      validateAvailability: json['validateAvailability'] as bool?,
      models: (json['models'] as List<dynamic>?)
          ?.whereType<Map<String, dynamic>>()
          .map(AgentAccountModel.fromJson)
          .toList(),
      remark: json['remark'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (accountType.isNotEmpty) 'accountType': accountType,
      'provider': provider,
      'name': name,
      'apiKey': apiKey,
      'rememberApiKey': rememberApiKey,
      'baseURL': baseURL,
      'apiType': apiType,
      if (authMode.isNotEmpty) 'authMode': authMode,
      if (verifyModel.isNotEmpty) 'verifyModel': verifyModel,
      if (validateAvailability != null)
        'validateAvailability': validateAvailability,
      if (models != null)
        'models': models!
            .map((AgentAccountModel item) => item.toJson())
            .toList(),
      'remark': remark,
    };
  }
}

class AgentAccountUpdateReq {
  final String accountType;
  final int id;
  final String name;
  final String apiKey;
  final bool rememberApiKey;
  final String baseURL;
  final String apiType;
  final String authMode;
  final String verifyModel;
  final bool? validateAvailability;
  final List<AgentAccountModel>? models;
  final String remark;
  final bool syncAgents;

  const AgentAccountUpdateReq({
    this.accountType = '',
    required this.id,
    required this.name,
    required this.apiKey,
    required this.rememberApiKey,
    required this.baseURL,
    required this.apiType,
    this.authMode = '',
    this.verifyModel = '',
    this.validateAvailability,
    this.models,
    required this.remark,
    this.syncAgents = false,
  });

  factory AgentAccountUpdateReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountUpdateReq(
      accountType: json['accountType'] as String? ?? '',
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      apiKey: json['apiKey'] as String? ?? '',
      rememberApiKey: json['rememberApiKey'] as bool? ?? false,
      baseURL: json['baseURL'] as String? ?? '',
      apiType: json['apiType'] as String? ?? '',
      authMode: json['authMode'] as String? ?? '',
      verifyModel: json['verifyModel'] as String? ?? '',
      validateAvailability: json['validateAvailability'] as bool?,
      models: (json['models'] as List<dynamic>?)
          ?.whereType<Map<String, dynamic>>()
          .map(AgentAccountModel.fromJson)
          .toList(),
      remark: json['remark'] as String? ?? '',
      syncAgents: json['syncAgents'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (accountType.isNotEmpty) 'accountType': accountType,
      'id': id,
      'name': name,
      'apiKey': apiKey,
      'rememberApiKey': rememberApiKey,
      'baseURL': baseURL,
      'apiType': apiType,
      if (authMode.isNotEmpty) 'authMode': authMode,
      if (verifyModel.isNotEmpty) 'verifyModel': verifyModel,
      if (validateAvailability != null)
        'validateAvailability': validateAvailability,
      if (models != null)
        'models': models!
            .map((AgentAccountModel item) => item.toJson())
            .toList(),
      'remark': remark,
      'syncAgents': syncAgents,
    };
  }
}

class AgentAccountSearch extends PageRequest {
  final List<String> excludeCodingPlanProviders;
  final String provider;
  final String apiType;
  final bool textOnly;
  final String name;

  const AgentAccountSearch({
    this.excludeCodingPlanProviders = const <String>[],
    this.provider = '',
    this.apiType = '',
    this.textOnly = false,
    this.name = '',
    super.page = 1,
    super.pageSize = 20,
  });

  factory AgentAccountSearch.fromJson(Map<String, dynamic> json) {
    return AgentAccountSearch(
      excludeCodingPlanProviders:
          (json['excludeCodingPlanProviders'] as List<dynamic>?)
                  ?.map((dynamic item) => item.toString())
                  .toList() ??
              const <String>[],
      provider: json['provider'] as String? ?? '',
      apiType: json['apiType'] as String? ?? '',
      textOnly: json['textOnly'] as bool? ?? false,
      name: json['name'] as String? ?? '',
      page: json['page'] as int? ?? 1,
      pageSize: json['pageSize'] as int? ?? 20,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final json = super.toJson();
    if (excludeCodingPlanProviders.isNotEmpty) {
      json['excludeCodingPlanProviders'] = excludeCodingPlanProviders;
    }
    json['provider'] = provider;
    if (apiType.isNotEmpty) json['apiType'] = apiType;
    if (textOnly) json['textOnly'] = textOnly;
    json['name'] = name;
    return json;
  }
}

class AgentAccountProviderCountReq {
  final List<String> excludeCodingPlanProviders;
  final List<String> providers;

  const AgentAccountProviderCountReq({
    this.excludeCodingPlanProviders = const <String>[],
    this.providers = const <String>[],
  });

  factory AgentAccountProviderCountReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountProviderCountReq(
      excludeCodingPlanProviders:
          (json['excludeCodingPlanProviders'] as List<dynamic>?)
                  ?.map((dynamic item) => item.toString())
                  .toList() ??
              const <String>[],
      providers: (json['providers'] as List<dynamic>?)
              ?.map((dynamic item) => item.toString())
              .toList() ??
          const <String>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (excludeCodingPlanProviders.isNotEmpty)
        'excludeCodingPlanProviders': excludeCodingPlanProviders,
      if (providers.isNotEmpty) 'providers': providers,
    };
  }
}

class AgentAccountItem {
  final String accountType;
  final int appInstallId;
  final int id;
  final int masterAccountId;
  final String provider;
  final String providerName;
  final String name;
  final String apiKey;
  final bool rememberApiKey;
  final String baseUrl;
  final List<AgentAccountModel> models;
  final String apiType;
  final String authMode;
  final String verifyModel;
  final String verifiedAt;
  final String verifyError;
  final String status;
  final bool validateAvailability;
  final bool verified;
  final String remark;
  final String createdAt;

  const AgentAccountItem({
    this.accountType = '',
    this.appInstallId = 0,
    this.id = 0,
    this.masterAccountId = 0,
    this.provider = '',
    this.providerName = '',
    this.name = '',
    this.apiKey = '',
    this.rememberApiKey = false,
    this.baseUrl = '',
    this.models = const <AgentAccountModel>[],
    this.apiType = '',
    this.authMode = '',
    this.verifyModel = '',
    this.verifiedAt = '',
    this.verifyError = '',
    this.status = '',
    this.validateAvailability = false,
    this.verified = false,
    this.remark = '',
    this.createdAt = '',
  });

  /// 优先采用 1Panel v2.6.1 字符串 `status`（Success），缺失时回退旧版布尔 `verified`。
  bool get isVerified =>
      status.isNotEmpty ? status.toLowerCase() == 'success' : verified;

  factory AgentAccountItem.fromJson(Map<String, dynamic> json) {
    final status = json['status'] as String? ?? '';
    final legacyVerified = json['verified'] as bool? ?? false;
    final resolvedVerified =
        status.isNotEmpty ? status.toLowerCase() == 'success' : legacyVerified;
    return AgentAccountItem(
      accountType: json['accountType'] as String? ?? '',
      appInstallId: json['appInstallId'] as int? ?? 0,
      id: json['id'] as int? ?? 0,
      masterAccountId: json['masterAccountId'] as int? ?? 0,
      provider: json['provider'] as String? ?? '',
      providerName: json['providerName'] as String? ?? '',
      name: json['name'] as String? ?? '',
      apiKey: json['apiKey'] as String? ?? '',
      rememberApiKey: json['rememberApiKey'] as bool? ?? false,
      baseUrl: json['baseUrl'] as String? ?? '',
      models: (json['models'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(AgentAccountModel.fromJson)
              .toList() ??
          const <AgentAccountModel>[],
      apiType: json['apiType'] as String? ?? '',
      authMode: json['authMode'] as String? ?? '',
      verifyModel: json['verifyModel'] as String? ?? '',
      verifiedAt: json['verifiedAt']?.toString() ?? '',
      verifyError: json['verifyError'] as String? ?? '',
      status: status,
      validateAvailability: json['validateAvailability'] as bool? ?? false,
      verified: resolvedVerified,
      remark: json['remark'] as String? ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (accountType.isNotEmpty) 'accountType': accountType,
      if (appInstallId > 0) 'appInstallId': appInstallId,
      'id': id,
      if (masterAccountId > 0) 'masterAccountId': masterAccountId,
      'provider': provider,
      'providerName': providerName,
      'name': name,
      'apiKey': apiKey,
      'rememberApiKey': rememberApiKey,
      'baseUrl': baseUrl,
      'models':
          models.map((AgentAccountModel item) => item.toJson()).toList(),
      'apiType': apiType,
      if (authMode.isNotEmpty) 'authMode': authMode,
      if (verifyModel.isNotEmpty) 'verifyModel': verifyModel,
      if (verifiedAt.isNotEmpty) 'verifiedAt': verifiedAt,
      if (verifyError.isNotEmpty) 'verifyError': verifyError,
      if (status.isNotEmpty) 'status': status,
      'validateAvailability': validateAvailability,
      'verified': isVerified,
      'remark': remark,
      'createdAt': createdAt,
    };
  }
}

class AgentAccountVerifyReq {
  final int id;
  final String provider;
  final String apiKey;
  final String baseURL;
  final String apiType;
  final String authMode;
  final String model;

  const AgentAccountVerifyReq({
    this.id = 0,
    required this.provider,
    required this.apiKey,
    required this.baseURL,
    this.apiType = '',
    this.authMode = '',
    this.model = '',
  });

  factory AgentAccountVerifyReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountVerifyReq(
      id: json['id'] as int? ?? 0,
      provider: json['provider'] as String? ?? '',
      apiKey: json['apiKey'] as String? ?? '',
      baseURL: json['baseURL'] as String? ?? '',
      apiType: json['apiType'] as String? ?? '',
      authMode: json['authMode'] as String? ?? '',
      model: json['model'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id > 0) 'id': id,
      'provider': provider,
      'apiKey': apiKey,
      'baseURL': baseURL,
      'apiType': apiType,
      if (authMode.isNotEmpty) 'authMode': authMode,
      if (model.isNotEmpty) 'model': model,
    };
  }
}

class AgentAccountDeleteReq {
  final int id;

  const AgentAccountDeleteReq({required this.id});

  factory AgentAccountDeleteReq.fromJson(Map<String, dynamic> json) {
    return AgentAccountDeleteReq(id: json['id'] as int? ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {'id': id};
  }
}
