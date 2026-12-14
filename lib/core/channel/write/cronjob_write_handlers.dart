import '../../../data/models/common_models.dart';
import '../../../data/models/cronjob_form_request_models.dart';
import '../../../data/models/cronjob_list_models.dart';
import '../../../data/repositories/cronjob_form_repository.dart';
import '../../../data/repositories/cronjob_repository.dart';
import '../../../features/commands/services/command_service.dart';
import 'package:onepanel_client/core/services/script_library/script_library_service.dart';
import '../../network/api_client_manager.dart';
import '../../services/group_service.dart';
import '../../services/logger/logger_service.dart';
import '../cronjob_operate_payload.dart';
import 'write_channel_support.dart';

/// 写通道任务与脚本域：定时任务启停、新建、编辑、删除与立即执行，
/// 命令库与分组的建立与删除，脚本库批量删除。
class NativeChannelCronjobWriteHandlers {
  // ── 定时任务 ──────────────────────────────────────────────────────────────

  /// 切换定时任务启停。参数：`{id: int, currentStatus: String}`
  static Future<Map<String, dynamic>> toggleCronJobStatus(
      dynamic arguments) async {
    try {
      final id = writeInt(arguments['id']);
      final currentStatus = arguments['currentStatus'] as String? ?? '';
      final service = CronjobRepository();
      final newStatus = currentStatus == 'Enable' ? 'Disable' : 'Enable';
      await service.updateStatus(CronjobStatusUpdate(id: id, status: newStatus));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'toggleCronJobStatus failed: $e');
      return writeError(e);
    }
  }

  /// 删除定时任务。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteCronJob(dynamic arguments) async {
    try {
      final id = writeInt(arguments['id']);
      final service = CronjobRepository();
      await service.deleteById(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteCronJob failed: $e');
      return writeError(e);
    }
  }

  // ── 定时任务（建/改/执行一次） ───────────────────────────────────────────

  static CronjobOperateRequest _buildCronjobRequest(
    dynamic arguments, {
    int? id,
    Map<String, dynamic> existing = const <String, dynamic>{},
  }) =>
      buildCronjobOperateRequest(
        arguments as Map,
        id: id,
        existing: existing,
      );

  /// 新建 shell 定时任务。参数：
  /// `{name: String, spec: String(cron 表达式), script?: String, groupID?: int}`
  static Future<Map<String, dynamic>> createCronJob(dynamic arguments) async {
    try {
      final request = _buildCronjobRequest(arguments);
      await CronjobFormRepository().createCronjob(request);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createCronJob failed: $e');
      return writeError(e);
    }
  }

  /// 编辑 shell 定时任务。参数：`{id: int} + 同 createCronJob`
  static Future<Map<String, dynamic>> updateCronJob(dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      final info = await ApiClientManager.instance
          .getCronjobApi()
          .then((api) => api.loadCronjobInfo(id));
      final existing = <String, dynamic>{
        'type': info.data?.type ?? '',
        'groupID': info.data?.groupID ?? 0,
        'executor': info.data?.executor ?? '',
        'scriptMode': info.data?.scriptMode ?? 'input',
        'command': info.data?.command ?? '',
        'containerName': info.data?.containerName ?? '',
        'user': info.data?.user ?? '',
        'scriptID': info.data?.scriptID ?? 0,
        'appID': info.data?.appID ?? '',
        'website': info.data?.website ?? '',
        'exclusionRules': info.data?.exclusionRules ?? '',
        'dbType': info.data?.dbType ?? '',
        'dbName': info.data?.dbName ?? '',
        'url': info.data?.url ?? '',
        'isDir': info.data?.isDir ?? false,
        'sourceDir': info.data?.sourceDir ?? '',
        'snapshotRule': info.data?.snapshotRule.toJson() ?? const {},
        'sourceAccountIDs': info.data?.sourceAccountIDs ?? '',
        'downloadAccountID': info.data?.downloadAccountID ?? 0,
        'retainCopies': info.data?.retainCopies ?? 1,
        'retryTimes': info.data?.retryTimes ?? 0,
        'timeout': info.data?.timeout ?? 3600,
        'ignoreErr': info.data?.ignoreErr ?? false,
        'secret': info.data?.secret ?? '',
        'args': info.data?.args ?? '',
        'alertCount': info.data?.alertCount ?? 0,
        'alertTitle': info.data?.alertTitle ?? '',
        'alertMethod': info.data?.alertMethod ?? '',
        'scopes': info.data?.scopes ?? const <String>[],
      };
      final request = _buildCronjobRequest(arguments, id: id, existing: existing);
      await CronjobFormRepository().updateCronjob(request);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateCronJob failed: $e');
      return writeError(e);
    }
  }

  /// 立即执行一次。参数：`{id: int}`
  static Future<Map<String, dynamic>> handleCronJobOnce(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await CronjobRepository().handleOnce(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'handleCronJobOnce failed: $e');
      return writeError(e);
    }
  }

  // ── 命令库（B17）────────────────────────────────────────────────────────

  /// 命令库列表。参数：`{type?: String 默认 'command'}`
  static Future<dynamic> getCommands(dynamic arguments) async {
    try {
      final type = arguments?['type'] as String? ?? 'command';
      final commands = await CommandService().listCommands(type: type);
      return commands
          .map((c) => {
                'id': c.id ?? 0,
                'name': c.name ?? '',
                'command': c.command ?? '',
                'groupID': c.groupID ?? 0,
                'groupBelong': c.groupBelong ?? '',
              })
          .toList();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'Failed to get commands for native: $e');
      return [];
    }
  }

  /// 新建命令。参数：`{name: String 必填, command: String 必填, groupID?: int}`
  static Future<Map<String, dynamic>> createCommand(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      final command = (arguments['command'] as String? ?? '').trim();
      if (name.isEmpty || command.isEmpty) {
        return {'success': false, 'error': 'name and command are required'};
      }
      await CommandService().createCommand(
        CommandOperate(
          name: name,
          command: command,
          groupID: int.tryParse('${arguments['groupID'] ?? 0}') ?? 0,
          type: 'command',
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createCommand failed: $e');
      return writeError(e);
    }
  }

  /// 删除命令。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteCommand(dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await CommandService().deleteCommands([id]);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteCommand failed: $e');
      return writeError(e);
    }
  }

  /// 分组列表（命令库下拉数据源）。参数：`{type: String 默认 'command'}`
  static Future<dynamic> getGroups(dynamic arguments) async {
    try {
      final type = arguments?['type'] as String? ?? 'command';
      final groups = await GroupService().listGroups(type);
      return groups
          .map((g) => {'id': g.id, 'name': g.name})
          .toList();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'Failed to get groups for native: $e');
      return [];
    }
  }

  // ── 脚本库（B20）────────────────────────────────────────────────────────

  /// 批量删除脚本。参数：`{ids: [int,...]}`（单选/多选均可）
  static Future<Map<String, dynamic>> deleteScripts(dynamic arguments) async {
    try {
      final raw = arguments['ids'];
      final ids = <int>[];
      if (raw is List) {
        for (final v in raw) {
          final id = int.tryParse('$v');
          if (id != null) {
            ids.add(id);
          }
        }
      }
      if (ids.isEmpty) {
        return {'success': false, 'error': 'ids is required'};
      }
      await ScriptLibraryService().deleteScripts(ids);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteScripts failed: $e');
      return writeError(e);
    }
  }
}
