import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;

import '../../data/models/mcp_models.dart';
import '../../data/models/vm/vm_models.dart';
import '../../data/models/vm/vm_resource_models.dart';
import '../../data/repositories/alert_repository.dart';
import '../../data/repositories/model_downloader_repository.dart';
import 'package:onepanel_client/data/repositories/ai_repository.dart';
import 'package:onepanel_client/data/repositories/agents_repository.dart';
import 'package:onepanel_client/core/services/ai/mcp_server_service.dart';
import 'package:onepanel_client/core/services/files/file_transfer_service.dart';
import 'package:onepanel_client/core/services/vm/vm_service.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import '../config/api_config.dart';
import '../platform/services/platform_file_service.dart';
import '../services/logger/logger_service.dart';
import 'native_channel_harmony_alert.dart';

/// ArkUI 计算模块使用既有业务服务与请求模型。
class NativeChannelHarmonyCompute {
  static const _channel = MethodChannel('com.onepanel.client/method');
  static final _isoUploads = <String, bool>{};

  static Future<dynamic> dispatch(String method, dynamic arguments) async {
    final fields = Map<String, dynamic>.from(arguments as Map? ?? const {});
    final vm = VMService();
    switch (method) {
      case 'getAlertRuleTargets':
      case 'saveAlertRule':
      case 'getAlertWebhookPresets':
      case 'saveAlertWebhook':
      case 'testAlertWebhook':
        return NativeChannelHarmonyAlert.handle(method, fields);
      case 'searchNativeOllamaModels':
        final page = await AIRepository().searchOllamaModels(
          page: 1,
          pageSize: 100,
          info: fields['info'] as String?,
        );
        return page.items.map((model) => model.toJson()).toList();
      case 'createNativeMcpServer':
        await McpServerService().createServer(McpServerCreate.fromJson(fields));
        break;
      case 'getNativeOllamaBinding':
        return (await AIRepository().getBindDomain(
          appInstallID: fields['appInstallID'] as int,
        )).toJson();
      case 'saveNativeOllamaBinding':
        final repository = AIRepository();
        final appInstallId = fields['appInstallID'] as int;
        final domain = fields['domain'] as String;
        final websiteId = fields['websiteID'] as int?;
        if (websiteId == null) {
          await repository.bindDomain(
            appInstallID: appInstallId,
            domain: domain,
            ipList: fields['ipList'] as String?,
            sslID: fields['sslID'] as int?,
          );
        } else {
          await repository.updateBindDomain(
            appInstallID: appInstallId,
            domain: domain,
            ipList: fields['ipList'] as String?,
            sslID: fields['sslID'] as int?,
            websiteID: websiteId,
          );
        }
        break;
      case 'createNativeVm':
        return (await vm.createVM(VMCreate.fromJson(fields))).toJson();
      case 'updateNativeVm':
        return (await vm.updateVM(VMUpdate.fromJson(fields))).toJson();
      case 'deleteNativeVm':
        return (await vm.deleteVM(fields['id'] as int,
                force: fields['force'] as bool? ?? false))
            .toJson();
      case 'renameNativeVm':
        return (await vm.renameVM(fields['name'] as String,
                fields['newName'] as String))
            .toJson();
      case 'resizeNativeVmDisk':
        return (await vm.resizeDisk(
          name: fields['name'] as String,
          target: fields['target'] as String,
          sizeGiB: fields['sizeGiB'] as int,
        ))
            .toJson();
      case 'getNativeVmConsole':
        final server = await ApiConfigManager.getCurrentServerMetadata();
        return await vm.buildConsoleUrl(
          name: fields['name'] as String,
          baseUrl: server!.url,
        );
      case 'createNativeVmTemplate':
        return (await vm.createTemplate(VMTemplateCreate.fromJson(fields)))
            .toJson();
      case 'deleteNativeVmTemplate':
        return (await vm.deleteTemplate(fields['id'] as int,
                deleteDisk: fields['deleteDisk'] as bool? ?? false))
            .toJson();
      case 'createNativeVmIso':
        await vm.createIso(VMIsoCreate.fromJson(fields));
        break;
      case 'updateNativeVmIso':
        await vm.updateIso(VMIsoUpdate.fromJson(fields));
        break;
      case 'deleteNativeVmIso':
        await vm.deleteIso(fields['id'] as int,
            deleteFile: fields['deleteFile'] as bool? ?? false);
        break;
      case 'selectVmIso':
        final selection = await PlatformFileService().selectFiles(
          allowedExtensions: const ['iso', 'img'],
        );
        if (selection == null) return null;
        final file = selection.files.single;
        return {'name': file.name, 'path': file.path};
      case 'importVmIso':
        return _importIso(vm, fields);
      case 'cancelVmIsoUpload':
        final token = fields['token'] as String;
        if (_isoUploads.containsKey(token)) _isoUploads[token] = true;
        break;
      case 'createNativeVmNetwork':
        await vm.createNetwork(VMNetworkCreate.fromJson(fields));
        break;
      case 'updateNativeVmNetwork':
        await vm.updateNetwork(VMNetworkUpdate.fromJson(fields));
        break;
      case 'deleteNativeVmNetwork':
        await vm.deleteNetwork(fields['id'] as int);
        break;
      case 'createNativeVmStorage':
        await vm.createStorage(VMStorageCreate.fromJson(fields));
        break;
      case 'updateNativeVmStorage':
        await vm.updateStorage(VMStorageUpdate.fromJson(fields));
        break;
      case 'deleteNativeVmStorage':
        await vm.deleteStorage(fields['id'] as int);
        break;
      case 'getNativeVmOrphans':
        return (await vm.scanOrphans()).map((item) => item.toJson()).toList();
      case 'cleanNativeVmOrphans':
        return (await vm.cleanOrphans((fields['items'] as List)
                .map((item) => VMOrphanItem.fromJson(
                    Map<String, dynamic>.from(item as Map)))
                .toList()))
            .map((item) => item.toJson())
            .toList();
      case 'getNativeAlertChannelForm':
        final channels = await AlertRepository().listConfigs();
        final channel = channels.firstWhere((item) => item.id == fields['id']);
        return <String, dynamic>{
          ...channel.toJson(),
          'fields': jsonDecode(channel.config),
        };
      case 'getNativeAgentSettings':
        final agents = AgentsRepository();
        final id = fields['agentId'] as int;
        final other = await agents.getOtherConfig(id);
        return {
          'security': (await agents.getSecurityConfig(id)).toJson(),
          'other': other.toJson(),
          'configFile': (await agents.getConfigFile(id)).toJson(),
          'browser': <String, dynamic>{
            'agentId': id,
            'enabled': other.browserEnabled,
          },
        };
      case 'saveNativeAgentSecurity':
        await AgentsRepository().updateSecurityConfig(
          agentId: fields['agentId'] as int,
          allowedOrigins: List<String>.from(fields['allowedOrigins'] as List),
        );
        break;
      case 'saveNativeAgentOther':
        await AgentsRepository().updateOtherConfig(
          agentId: fields['agentId'] as int,
          userTimezone: fields['userTimezone'] as String,
          browserEnabled: fields['browserEnabled'] as bool,
          npmRegistry: fields['npmRegistry'] as String,
        );
        break;
      case 'saveNativeAgentBrowser':
        final agentId = fields['agentId'] as int;
        final agents = AgentsRepository();
        final other = await agents.getOtherConfig(agentId);
        final enabled =
            fields['browserEnabled'] as bool? ?? fields['enabled'] as bool? ?? false;
        await agents.updateOtherConfig(
          agentId: agentId,
          userTimezone: other.userTimezone,
          browserEnabled: enabled,
          npmRegistry: other.npmRegistry,
        );
        break;
      case 'saveNativeAgentConfigFile':
        await AgentsRepository().updateConfigFile(
          agentId: fields['agentId'] as int,
          content: fields['content'] as String,
        );
        break;
      case 'getNativeAgentSkills':
        return (await AgentsRepository().listSkills(fields['agentId'] as int))
            .map((item) => item.toJson())
            .toList();
      case 'searchNativeAgentSkills':
        return (await AgentsRepository().searchSkills(
          agentId: fields['agentId'] as int,
          source: fields['source'] as String,
          keyword: fields['keyword'] as String,
        ))
            .map((item) => item.toJson())
            .toList();
      case 'toggleNativeAgentSkill':
        await AgentsRepository().updateSkill(
          agentId: fields['agentId'] as int,
          name: fields['name'] as String,
          enabled: fields['enabled'] as bool,
        );
        break;
      case 'installNativeAgentSkill':
        await AgentsRepository().installSkill(
          agentId: fields['agentId'] as int,
          source: fields['source'] as String,
          slug: fields['slug'] as String,
          taskId: fields['taskID'] as String,
        );
        break;
      case 'uninstallNativeAgentSkill':
        await AgentsRepository().uninstallAgentSkill(
          fields['agentId'] as int,
          fields['name'] as String,
        );
        break;
      case 'getNativeAgentPlugins':
        return AgentsRepository().listAgentPlugins(fields);
      case 'searchNativeAgentPlugins':
        return AgentsRepository().searchAgentPlugins(fields);
      case 'installNativeAgentPlugin':
        await AgentsRepository().installAgentMarketPlugin(fields);
        break;
      case 'operateNativeAgentPlugin':
        await AgentsRepository().operateAgentPlugin(fields);
        break;
      case 'getNativeAgentChannels':
        return _listNativeAgentChannels(
          fields['agentId'] as int,
          agentType: fields['agentType'] as String?,
        );
      case 'approveNativeAgentChannelPairing':
        await AgentsRepository().approveChannelPairing(
          agentId: fields['agentId'] as int,
          type: (fields['channelType'] ?? fields['type']) as String,
          pairingCode: (fields['code'] ?? fields['pairingCode']) as String,
          accountId: fields['accountId'] as String?,
        );
        break;
      case 'getNativeHermesSessions':
        return (await AgentsRepository()
                .listHermesChatSessions(fields['agentId'] as int))
            .map((item) => item.toJson())
            .toList();
      case 'renameNativeHermesSession':
        await AgentsRepository().renameHermesChatSession(
          fields['agentId'] as int,
          fields['id'] as String,
          fields['title'] as String,
        );
        break;
      case 'deleteNativeHermesSession':
        await AgentsRepository().deleteHermesChatSession(
          fields['agentId'] as int,
          fields['id'] as String,
        );
        break;
      case 'getNativeModelDownloadInfo':
        final repository = ModelDownloaderRepository();
        final repo = fields['repoID'] as String;
        final revision = fields['revision'] as String?;
        final info = fields['source'] == 'modelScope'
            ? await repository.getModelScopeInfo(repo, revision: revision)
            : await repository.getHuggingFaceInfo(repo, revision: revision);
        return {
          ...info.toJson(),
          'files': info.files.map((file) => file.toJson()).toList(),
        };
      case 'updateNativeMcpServer':
        await McpServerService().updateServer(McpServerUpdate.fromJson(fields));
        break;
      case 'getNativeMcpBinding':
        return (await (await AIRepository().getApi()).getMcpBindDomain())
            .data!
            .toJson();
      case 'saveNativeMcpBinding':
        await McpServerService().bindDomain(McpBindDomain.fromJson(fields));
        break;
      default:
        throw ArgumentError.value(method, 'method');
    }
    return <String, dynamic>{'success': true};
  }

  static Future<List<Map<String, dynamic>>> _listNativeAgentChannels(
    int agentId, {
    String? agentType,
  }) async {
    final agents = AgentsRepository();
    final channels = <Map<String, dynamic>>[];

    final feishu = await agents.getFeishuConfig(agentId);
    channels.add(<String, dynamic>{
      'type': 'feishu',
      'enabled': feishu.enabled,
      'dmPolicy': '',
      'accountId': feishu.bots.isNotEmpty ? feishu.bots.first.accountId : '',
    });

    final telegram = await agents.getTelegramConfig(agentId);
    channels.add(<String, dynamic>{
      'type': 'telegram',
      'enabled': telegram.enabled,
      'dmPolicy': telegram.dmPolicy,
      'accountId':
          telegram.bots.isNotEmpty ? telegram.bots.first.accountId : '',
    });

    final discord = await agents.getDiscordConfig(agentId);
    channels.add(<String, dynamic>{
      'type': 'discord',
      'enabled': discord.enabled,
      'dmPolicy': discord.dmPolicy,
      'accountId': discord.bots.isNotEmpty ? discord.bots.first.accountId : '',
    });

    final wecom = await agents.getWecomConfig(agentId);
    channels.add(<String, dynamic>{
      'type': 'wecom',
      'enabled': wecom.enabled,
      'dmPolicy': wecom.dmPolicy,
      'accountId': wecom.botId,
    });

    final dingtalk = await agents.getDingTalkConfig(agentId);
    channels.add(<String, dynamic>{
      'type': 'dingtalk',
      'enabled': dingtalk.enabled,
      'dmPolicy': dingtalk.dmPolicy,
      'accountId':
          dingtalk.bots.isNotEmpty ? dingtalk.bots.first.accountId : '',
    });

    final qqbot = await agents.getQQBotConfig(agentId);
    channels.add(<String, dynamic>{
      'type': 'qqbot',
      'enabled': qqbot.enabled,
      'dmPolicy': qqbot.dmPolicy,
      'accountId': qqbot.bots.isNotEmpty ? qqbot.bots.first.accountId : '',
    });

    final normalizedType = agentType?.trim().toLowerCase() ?? '';
    final isHermes = normalizedType.contains('hermes');
    if (isHermes || normalizedType.isEmpty) {
      try {
        final weixinEnabled = await agents.getWeixinChannelEnabled(agentId);
        channels.add(<String, dynamic>{
          'type': 'weixin',
          'enabled': weixinEnabled,
          'dmPolicy': '',
          'accountId': '',
          'unavailable': false,
          'error': '',
        });
      } catch (error, stackTrace) {
        if (isHermes) {
          // Hermes 支持微信渠道，读取失败时显式上报不可用错误，避免误显示为未启用。
          appLogger.wWithPackage(
            'core.channel.harmony_compute',
            '读取 Hermes 智能体 Weixin 渠道配置失败',
            error: error,
            stackTrace: stackTrace,
          );
          channels.add(<String, dynamic>{
            'type': 'weixin',
            'enabled': false,
            'dmPolicy': '',
            'accountId': '',
            'unavailable': true,
            'error': ErrorMessageUtils.userFacingMessage(error),
          });
        } else {
          // 未携带 agentType 且面板返回不支持时（如 OpenClaw），跳过微信渠道并保留其余渠道。
          appLogger.wWithPackage(
            'core.channel.harmony_compute',
            '读取智能体 Weixin 渠道失败，按当前智能体不支持该渠道跳过',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    }

    return channels;
  }

  static Future<Map<String, dynamic>> _importIso(
    VMService vm,
    Map<String, dynamic> fields,
  ) async {
    final directory = fields['directory'] as String;
    final localPath = fields['localPath'] as String?;
    final url = fields['url'] as String?;
    final token = fields['token'] as String;
    final uploadId = localPath == null
        ? null
        : 'iso-${DateTime.now().microsecondsSinceEpoch}';
    final fileName = localPath != null
        ? path.basename(localPath)
        : path.posix.basename(Uri.parse(url!).pathSegments.lastOrNull ?? 'image.iso');
    final transfer = FileTransferService();
    if (uploadId != null) _isoUploads[token] = false;
    int? id;
    try {
      id = await vm.startIsoImport(VMIsoImportStart(
        type: fields['type'] as String,
        name: fields['name'] as String,
        path: path.posix.join(directory, fileName),
        description: fields['description'] as String?,
        status: localPath != null ? 'uploading' : 'downloading',
        tempFileID: uploadId,
        tempFileType: uploadId == null ? null : 'upload',
      ));
      if (localPath != null) {
        if (_isoUploads[token] == true) throw StateError('Upload cancelled');
        await transfer.uploadChunkedLocalFile(
          localPath: localPath,
          targetPath: directory,
          fileName: fileName,
          uploadID: uploadId,
          onProgress: (progress) => _isoProgress(token, progress * 100),
          cancelled: () => _isoUploads[token] == true,
        );
      } else {
        final download = await transfer.wgetDownload(
          url: url!,
          path: directory,
          name: fileName,
        );
        final key = download.key;
        if (!download.success || key == null) {
          throw StateError(download.error ?? 'Download did not start');
        }
        await _awaitIsoDownload(transfer, key, token);
      }
      await vm.updateIsoImport(VMIsoImportUpdate(id: id, status: 'ready'));
      return {'success': true};
    } catch (error) {
      if (id != null) {
        await vm.updateIsoImport(VMIsoImportUpdate(
          id: id,
          status: 'failed',
          error: error.toString(),
        ));
      }
      if (_isoUploads[token] == true) return {'cancelled': true};
      rethrow;
    } finally {
      _isoUploads.remove(token);
    }
  }

  static void _isoProgress(String token, double percent) {
    unawaited(_channel.invokeMethod<void>('vmIsoProgress', {
      'token': token,
      'percent': percent,
    }));
  }

  static Future<void> _awaitIsoDownload(
    FileTransferService transfer,
    String key,
    String token,
  ) async {
    final deadline = DateTime.now().add(const Duration(minutes: 30));
    while (DateTime.now().isBefore(deadline)) {
      final records = await transfer.getWgetProgress(keys: [key]);
      final progress = records.firstOrNull as Map?;
      if (progress != null) {
        final percent = (progress['percent'] as num).toDouble();
        final status = progress['status'] as String?;
        _isoProgress(token, percent);
        if (status == 'Success' || (status == null && percent == 100)) return;
        if (status == 'Failed' || status == 'Canceled') {
          throw StateError(progress['error'] as String? ?? status!);
        }
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    await transfer.stopWget(key);
    throw TimeoutException('ISO download timed out');
  }
}
