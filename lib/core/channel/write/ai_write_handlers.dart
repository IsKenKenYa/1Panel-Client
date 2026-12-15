import '../../../data/models/ai/agent_account_models.dart';
import '../../../data/models/ai/agent_core_models.dart';
import '../../../data/models/mcp_models.dart';
import '../../../data/models/setting_models.dart';
import '../../../data/repositories/model_downloader_repository.dart';
import 'package:onepanel_client/data/repositories/ai_repository.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_services.dart';
import 'write_channel_support.dart';

/// 写通道 AI 域：Ollama 模型的建立、重建、删除、加载、关闭与同步，
/// 安装实例发现与域名绑定，智能体渠道账号与 MCP 服务器，智能体实例，
/// 以及模型下载器的目录、任务与设置。
class NativeChannelAIWriteHandlers {
  // ── AI 模型生命周期（B14 扩展；域名绑定需 appInstallID 发现流，后续批次） ──

  /// 创建（拉取）Ollama 模型。参数：`{name: String}`
  static Future<Map<String, dynamic>> createAIModel(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      await AIRepository().createOllamaModel(
        name: name,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createAIModel failed: $e');
      return writeError(e);
    }
  }

  /// 重建 Ollama 模型。参数：`{name: String}`
  static Future<Map<String, dynamic>> recreateAIModel(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      await AIRepository().recreateOllamaModel(
        name: name,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'recreateAIModel failed: $e');
      return writeError(e);
    }
  }

  // ── AI 模型 ──────────────────────────────────────────────────────────────

  /// 删除 Ollama 模型。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteAIModel(dynamic arguments) async {
    try {
      final id = writeInt(arguments['id']);
      final repository = AIRepository();
      await repository.deleteOllamaModel(ids: [id]);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteAIModel failed: $e');
      return writeError(e);
    }
  }

  // ── AI 发现流（B17，域名绑定前置）───────────────────────────────────────

  /// 发现 Ollama 安装实例（appInstallID 供域名绑定使用）。
  /// 返回：`{found: bool, appInstallId?: int, name?, status?, candidates?: [int]}`
  static Future<dynamic> getOllamaContext(dynamic arguments) async {
    try {
      final apps = await writeAppService().getInstalledApps();
      final hits = apps
          .where((a) => (a.appKey ?? '') == 'ollama')
          .toList()
        ..sort((x, y) {
          final xr = x.status == 'Running' ? 0 : 1;
          final yr = y.status == 'Running' ? 0 : 1;
          if (xr != yr) return xr - yr;
          return (x.id ?? 0).compareTo(y.id ?? 0);
        });
      if (hits.isEmpty) {
        return {'found': false};
      }
      final first = hits.first;
      return {
        'found': true,
        'appInstallId': first.id ?? 0,
        'name': first.name,
        'status': first.status,
        'candidates': hits.map((x) => x.id ?? 0).toList(),
      };
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'getOllamaContext failed: $e');
      return {'found': false};
    }
  }

  // ── AI 域名绑定（B17，消费 getOllamaContext 发现流）─────────────────────

  /// 绑定 AI 服务域名。参数：
  /// `{appInstallID: int(>0，来自 getOllamaContext), domain: String 必填,
  ///   ipList?: String 逗号分隔原样传}`
  static Future<Map<String, dynamic>> bindAIDomain(dynamic arguments) async {
    try {
      final appInstallID = int.tryParse('${arguments['appInstallID'] ?? 0}') ?? 0;
      final domain = (arguments['domain'] as String? ?? '').trim();
      if (appInstallID <= 0) {
        return {'success': false, 'error': 'appInstallID is required'};
      }
      if (domain.isEmpty) {
        return {'success': false, 'error': 'domain is required'};
      }
      final ipList = (arguments['ipList'] as String? ?? '').trim();
      await AIRepository().bindDomain(
        appInstallID: appInstallID,
        domain: domain,
        ipList: ipList.isEmpty ? null : ipList,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'bindAIDomain failed: $e');
      return writeError(e);
    }
  }

  // ── AI 管理深度（B3）────────────────────────────────────────────────────
  // 契约单一事实源：docs/development/modules/b3_ai_channel_contract.md。

  /// 创建智能体渠道账号。参数：
  /// `{provider, name, apiKey, baseURL, apiType 必填, authMode?,
  ///   validateAvailability?, verifyModel?, remark?}`。
  /// POST /ai/accounts。契约 authMode/validateAvailability/verifyModel 在
  /// AgentAccountCreateReq 无对应字段，按底层实际能力丢弃（ai_v2.dart 不改）。
  static Future<Map<String, dynamic>> createAgentAccountNative(
      dynamic arguments) async {
    try {
      final provider = (arguments['provider'] as String? ?? '').trim();
      final name = (arguments['name'] as String? ?? '').trim();
      final apiKey = (arguments['apiKey'] as String? ?? '').trim();
      final baseURL = (arguments['baseURL'] as String? ?? '').trim();
      final apiType = (arguments['apiType'] as String? ?? '').trim();
      if (provider.isEmpty || name.isEmpty || apiKey.isEmpty) {
        return {
          'success': false,
          'error': 'provider, name and apiKey are required',
        };
      }
      if (baseURL.isEmpty || apiType.isEmpty) {
        return {'success': false, 'error': 'baseURL and apiType are required'};
      }
      await (await AIRepository().getApi()).createAgentAccount(
        AgentAccountCreateReq(
          provider: provider,
          name: name,
          apiKey: apiKey,
          rememberApiKey: true,
          baseURL: baseURL,
          apiType: apiType,
          remark: arguments['remark'] as String? ?? '',
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createAgentAccountNative failed: $e');
      return writeError(e);
    }
  }

  /// 更新智能体渠道账号。参数：
  /// `{id: int 必填, provider, name, apiKey, baseURL, apiType 必填, remark?}`。
  /// POST /ai/accounts/update。契约 provider 在 AgentAccountUpdateReq
  /// 无对应字段，按底层实际能力丢弃（ai_v2.dart 不改）。
  static Future<Map<String, dynamic>> updateAgentAccountNative(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      final name = (arguments['name'] as String? ?? '').trim();
      final baseURL = (arguments['baseURL'] as String? ?? '').trim();
      final apiType = (arguments['apiType'] as String? ?? '').trim();
      if (name.isEmpty || baseURL.isEmpty || apiType.isEmpty) {
        return {
          'success': false,
          'error': 'name, baseURL and apiType are required',
        };
      }
      await (await AIRepository().getApi()).updateAgentAccount(
        AgentAccountUpdateReq(
          id: id,
          name: name,
          apiKey: arguments['apiKey'] as String? ?? '',
          rememberApiKey: true,
          baseURL: baseURL,
          apiType: apiType,
          remark: arguments['remark'] as String? ?? '',
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateAgentAccountNative failed: $e');
      return writeError(e);
    }
  }

  /// 删除智能体渠道账号。参数：`{id: int}`。POST /ai/accounts/delete。
  static Future<Map<String, dynamic>> deleteAgentAccountNative(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await (await AIRepository().getApi())
          .deleteAgentAccount(AgentAccountDeleteReq(id: id));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteAgentAccountNative failed: $e');
      return writeError(e);
    }
  }

  /// 从渠道供应商发现可用模型。参数：
  /// `{provider, baseURL, apiKey, apiType 必填}`。
  /// POST /ai/accounts/models/discover。按契约写通道惯例只回执
  /// 成功/失败（发现结果供服务端落库与后续 models 查询使用）。
  static Future<Map<String, dynamic>> discoverAgentModels(
      dynamic arguments) async {
    try {
      final provider = (arguments['provider'] as String? ?? '').trim();
      final baseURL = (arguments['baseURL'] as String? ?? '').trim();
      final apiKey = (arguments['apiKey'] as String? ?? '').trim();
      final apiType = (arguments['apiType'] as String? ?? '').trim();
      if (provider.isEmpty ||
          baseURL.isEmpty ||
          apiKey.isEmpty ||
          apiType.isEmpty) {
        return {
          'success': false,
          'error': 'provider, baseURL, apiKey and apiType are required',
        };
      }
      await (await AIRepository().getApi()).discoverAgentAccountModels(
        <String, dynamic>{
          'provider': provider,
          'baseURL': baseURL,
          'apiKey': apiKey,
          'apiType': apiType,
        },
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'discoverAgentModels failed: $e');
      return writeError(e);
    }
  }

  /// 创建 MCP 服务器。参数：
  /// `{name, type, command, protocol, url, outputTransport, containerName,
  ///   port: int 必填, ssePath?, streamableHttpPath?, gatewayImage?, hostIP?}`。
  /// POST /ai/mcp/server。契约 url 映射 McpServerCreate.baseUrl；
  /// protocol/gatewayImage 在底层模型无对应字段，按实际能力丢弃。
  static Future<Map<String, dynamic>> createMcpServerNative(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final type = (arguments['type'] as String? ?? '').trim();
      final command = (arguments['command'] as String? ?? '').trim();
      final outputTransport =
          (arguments['outputTransport'] as String? ?? '').trim();
      final baseUrl = (arguments['url'] as String? ?? '').trim();
      final containerName = (arguments['containerName'] as String? ?? '').trim();
      final port = int.tryParse('${arguments['port'] ?? ''}');
      if (name.isEmpty || command.isEmpty) {
        return {'success': false, 'error': 'name and command are required'};
      }
      if (type.isEmpty ||
          outputTransport.isEmpty ||
          baseUrl.isEmpty ||
          containerName.isEmpty ||
          port == null) {
        return {
          'success': false,
          'error':
              'type, url, outputTransport, containerName and port are required',
        };
      }
      await (await AIRepository().getApi()).createMcpServer(McpServerCreate(
        name: name,
        type: type,
        command: command,
        outputTransport: outputTransport,
        baseUrl: baseUrl,
        containerName: containerName,
        port: port,
        ssePath: arguments['ssePath'] as String?,
        streamableHttpPath: arguments['streamableHttpPath'] as String?,
        hostIP: arguments['hostIP'] as String?,
      ));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createMcpServerNative failed: $e');
      return writeError(e);
    }
  }

  /// 删除 MCP 服务器。参数：`{id: int}`。POST /ai/mcp/server/del。
  static Future<Map<String, dynamic>> deleteMcpServerNative(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await (await AIRepository().getApi())
          .deleteMcpServer(McpServerDelete(id: id));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteMcpServerNative failed: $e');
      return writeError(e);
    }
  }

  static const Set<String> _mcpOperations = {'start', 'stop', 'restart'};

  /// MCP 服务器操作。参数：`{id: int, operate: 'start'|'stop'|'restart'}`。
  /// POST /ai/mcp/server/op。
  static Future<Map<String, dynamic>> operateMcpServerNative(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      final operate = (arguments['operate'] as String? ?? '').trim();
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      if (!_mcpOperations.contains(operate)) {
        return {'success': false, 'error': 'Unsupported operation: $operate'};
      }
      await (await AIRepository().getApi())
          .operateMcpServer(McpServerOperate(id: id, operate: operate));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'operateMcpServerNative failed: $e');
      return writeError(e);
    }
  }

  /// 测试 MCP 服务器连通性。参数：`{id: int}`。
  /// POST /ai/mcp/server/connection/test。服务端在 200 响应体内回执
  /// `{success, message}`（对齐上游前端语义）：连接失败映射为
  /// `{success: false, error: message}` 而非误报成功。
  static Future<Map<String, dynamic>> testMcpConnection(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      final result = await (await AIRepository().getApi())
          .testMcpServerConnection(<String, dynamic>{'id': id});
      final data = result.data;
      if (data != null && data['success'] == false) {
        return {
          'success': false,
          'error': data['message']?.toString() ?? 'connection test failed',
        };
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'testMcpConnection failed: $e');
      return writeError(e);
    }
  }

  /// 批量同步 MCP 服务器状态。参数：`{ids: int[]}`。
  /// POST /ai/mcp/server/status/sync（上游契约 body `{ids: number[]}`）。
  static Future<Map<String, dynamic>> syncMcpStatus(
      dynamic arguments) async {
    try {
      final ids = (arguments['ids'] as List?)
              ?.map((e) => int.tryParse('$e'))
              .whereType<int>()
              .toList() ??
          <int>[];
      if (ids.isEmpty) {
        return {'success': false, 'error': 'ids is required'};
      }
      await (await AIRepository().getApi())
          .syncMcpServerStatus(<String, dynamic>{'ids': ids});
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'syncMcpStatus failed: $e');
      return writeError(e);
    }
  }

  /// 创建智能体实例（服务端长耗时任务）。参数：
  /// `{agentType, name, appVersion, webUIPort: int 必填, remark?}`。
  /// POST /ai/agents。非必填字段对齐 MDUI3 createAgentSimple 已验证
  /// 默认值（advanced/allowPort/restartPolicy 及 openclaw allowedOrigins）；
  /// 契约 remark 在 AgentCreateReq 无对应字段，按底层实际能力丢弃。
  static Future<Map<String, dynamic>> createAgentNative(
      dynamic arguments) async {
    try {
      final agentType = (arguments['agentType'] as String? ?? '').trim();
      final name = (arguments['name'] as String? ?? '').trim();
      final appVersion = (arguments['appVersion'] as String? ?? '').trim();
      final webUIPort = int.tryParse('${arguments['webUIPort'] ?? ''}');
      if (agentType.isEmpty || name.isEmpty) {
        return {'success': false, 'error': 'agentType and name are required'};
      }
      if (appVersion.isEmpty || webUIPort == null) {
        return {
          'success': false,
          'error': 'appVersion and webUIPort are required',
        };
      }
      await (await AIRepository().getApi()).createAgent(AgentCreateReq(
        name: name,
        appVersion: appVersion,
        webUIPort: webUIPort,
        accountId: arguments['accountId'] as int?,
        model: arguments['model'] as String?,
        token: arguments['token'] as String?,
        // openclaw 内嵌 Web UI 需限制 CORS 来源（同 MDUI3 创建语义）。
        allowedOrigins: agentType == 'openclaw'
            ? <String>['http://127.0.0.1:$webUIPort']
            : null,
        agentType: agentType,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        advanced: true,
        containerName: '',
        allowPort: true,
        specifyIP: '',
        restartPolicy: 'unless-stopped',
        cpuQuota: 0,
        memoryLimit: 0,
        memoryUnit: 'M',
        pullImage: true,
        editCompose: false,
        dockerCompose: '',
      ));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createAgentNative failed: $e');
      return writeError(e);
    }
  }

  /// 删除智能体实例。参数：`{id: int, forceDelete?: bool}`。
  /// POST /ai/agents/delete。
  static Future<Map<String, dynamic>> deleteAgentNative(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await (await AIRepository().getApi()).deleteAgent(AgentDeleteReq(
        id: id,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        forceDelete: arguments['forceDelete'] as bool? ?? false,
      ));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteAgentNative failed: $e');
      return writeError(e);
    }
  }

  /// 加载 Ollama 模型。参数：`{name: String}`。POST /ai/ollama/model/load。
  static Future<Map<String, dynamic>> loadOllamaModelNative(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      await AIRepository().loadOllamaModel(
        name: name,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'loadOllamaModelNative failed: $e');
      return writeError(e);
    }
  }

  /// 关闭 Ollama 模型连接。参数：`{name: String}`。POST /ai/ollama/close。
  static Future<Map<String, dynamic>> closeOllamaModelNative(
      dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      await AIRepository().closeOllamaModel(
        name: name,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'closeOllamaModelNative failed: $e');
      return writeError(e);
    }
  }

  /// 刷新 Ollama 模型列表。参数：`{}`。POST /ai/ollama/model/search。
  static Future<Map<String, dynamic>> syncOllamaModelsNative(
      dynamic arguments) async {
    try {
      await AIRepository().searchOllamaModels(page: 1, pageSize: 20);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'syncOllamaModelsNative failed: $e');
      return writeError(e);
    }
  }

  // ── 模型下载器 ──────────────────────────────────────────────────────────

  /// 同步推荐模型目录。参数：`{}`。
  static Future<Map<String, dynamic>> syncModelDownloaderFeatured(
      dynamic arguments) async {
    try {
      await ModelDownloaderRepository().syncFeatured();
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'syncModelDownloaderFeatured failed: $e');
      return writeError(e);
    }
  }

  /// 切换推荐模型自动同步。参数：`{enabled: bool}`。
  static Future<Map<String, dynamic>> setModelDownloaderFeaturedSync(
      dynamic arguments) async {
    try {
      final enabled = arguments?['enabled'] as bool? ?? false;
      await ModelDownloaderRepository().updateFeaturedSyncStatus(enabled);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'setModelDownloaderFeaturedSync failed: $e');
      return writeError(e);
    }
  }

  /// 提交下载。参数：`{repoID, source: hf|modelScope, downloadType?, revision?}`
  static Future<Map<String, dynamic>> downloadModel(dynamic arguments) async {
    try {
      final repoID = (arguments?['repoID'] as String? ?? '').trim();
      final source = (arguments?['source'] as String? ?? 'hf').trim();
      if (repoID.isEmpty) {
        return <String, dynamic>{'success': false, 'error': 'repoID is required'};
      }
      final revision = (arguments?['revision'] as String? ?? '').trim();
      final downloadType =
          (arguments?['downloadType'] as String? ?? 'all').trim();
      final repository = ModelDownloaderRepository();
      if (source == 'hf') {
        await repository.downloadHuggingFace(
          repoID: repoID,
          revision: revision.isEmpty ? null : revision,
          downloadType: downloadType,
        );
      } else {
        await repository.downloadModelScope(
          repoID: repoID,
          revision: revision.isEmpty ? null : revision,
          downloadType: downloadType,
        );
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'downloadModel failed: $e');
      return writeError(e);
    }
  }

  /// 取消下载任务。参数：`{id: int, withFile?: bool}`
  static Future<Map<String, dynamic>> cancelModelTask(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments?['id'] ?? ''}');
      if (id == null || id <= 0) {
        return <String, dynamic>{'success': false, 'error': 'id is required'};
      }
      await ModelDownloaderRepository().cancelTask(
        id,
        withFile: arguments?['withFile'] as bool? ?? false,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'cancelModelTask failed: $e');
      return writeError(e);
    }
  }

  /// 重试下载任务。参数：`{id: int}`。
  static Future<Map<String, dynamic>> retryModelTask(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments?['id'] ?? ''}');
      if (id == null || id <= 0) {
        return <String, dynamic>{'success': false, 'error': 'id is required'};
      }
      await ModelDownloaderRepository().retryTask(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'retryModelTask failed: $e');
      return writeError(e);
    }
  }

  /// 移除下载任务记录。参数：`{id: int, withFile?: bool}`
  static Future<Map<String, dynamic>> removeModelTask(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments?['id'] ?? ''}');
      if (id == null || id <= 0) {
        return <String, dynamic>{'success': false, 'error': 'id is required'};
      }
      await ModelDownloaderRepository().removeTask(
        id,
        withFile: arguments?['withFile'] as bool?,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'removeModelTask failed: $e');
      return writeError(e);
    }
  }

  /// 删除本地模型。参数：`{name, downloadType?, withFile?: bool}`
  static Future<Map<String, dynamic>> deleteLocalModel(
      dynamic arguments) async {
    try {
      final name = (arguments?['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return <String, dynamic>{'success': false, 'error': 'name is required'};
      }
      final downloadType = (arguments?['downloadType'] as String? ?? '').trim();
      await ModelDownloaderRepository().deleteLocalModel(
        name: name,
        downloadType: downloadType.isEmpty ? null : downloadType,
        withFile: arguments?['withFile'] as bool? ?? true,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteLocalModel failed: $e');
      return writeError(e);
    }
  }

  /// 保存下载设置。参数：
  /// `{modelDir, featuredSync: bool, hfEndpoint?, hfToken?, modelScopeEndpoint?, modelScopeToken?}`
  static Future<Map<String, dynamic>> updateModelDownloaderSettings(
      dynamic arguments) async {
    try {
      final modelDir = (arguments?['modelDir'] as String? ?? '').trim();
      if (modelDir.isEmpty) {
        return <String, dynamic>{
          'success': false,
          'error': 'modelDir is required',
        };
      }
      final featuredSync = arguments?['featuredSync'] as bool? ?? true;
      await ModelDownloaderRepository().updateSettings(
        ModelDownloaderSetting(
          modelDir: modelDir,
          featuredModelsSync: featuredSync ? 'Enable' : 'Disable',
          hfEndpoint: (arguments?['hfEndpoint'] as String? ?? '').trim(),
          hfToken: (arguments?['hfToken'] as String? ?? '').trim(),
          modelScopeEndpoint:
              (arguments?['modelScopeEndpoint'] as String? ?? '').trim(),
          modelScopeToken:
              (arguments?['modelScopeToken'] as String? ?? '').trim(),
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateModelDownloaderSettings failed: $e');
      return writeError(e);
    }
  }
}
