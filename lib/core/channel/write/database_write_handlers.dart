import '../../../data/models/backup_account_models.dart';
import '../../../data/models/backup_request_models.dart';
import '../../../data/models/database_models.dart';
import '../../../data/repositories/backup_repository.dart';
import '../../../data/repositories/database_repository.dart';
import '../../../core/services/backups/backup_record_service.dart';
import '../../../features/backups/services/backup_recover_service.dart';
import 'package:onepanel_client/core/services/databases/databases_service.dart';
import '../../config/api_config.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_services.dart';
import 'write_channel_support.dart';

/// 写通道数据库与备份域：远程数据库解绑、数据库新建与改写、备份记录的
/// 删除/恢复/下载、备份账户的建立、修改、删除与连通性检测。
class NativeChannelDatabaseWriteHandlers {
  /// 检测或解绑远程数据库。
  ///
  /// `confirm` 为假时只查依赖应用，为真时执行解绑；返回
  /// `{success: bool, dependentApps: [String]}`，服务器已切换时返回
  /// `{success: false, serverChanged: true}`。
  static Future<Map<String, dynamic>> remoteDatabaseUnbind(
    dynamic arguments, {
    required bool confirm,
  }) async {
    final id = arguments?['id'];
    final serverId = arguments?['serverId'];
    if (id is! int || id < 1 || serverId is! String || serverId.isEmpty) {
      return writeError(ArgumentError('Invalid remote database identity'));
    }
    try {
      final config = await ApiConfigManager.getCurrentConfig();
      if (config == null || config.id != serverId) {
        return {'success': false, 'serverChanged': true};
      }
      final service = DatabasesService(
        repository: DatabaseRepository(config: config),
      );
      final dependentApps = confirm
          ? await service.unbindRemoteDatabase(id)
          : await service.checkRemoteDatabaseUnbind(id);
      return {
        'success': !confirm || dependentApps.isEmpty,
        'dependentApps': dependentApps,
      };
    } catch (error, stackTrace) {
      appLogger.eWithPackage('core.channel.remote_database', 'Unbind failed',
          error: error, stackTrace: stackTrace);
      return writeError(error);
    }
  }

  // ── 数据库 ────────────────────────────────────────────────────────────────

  /// 新建数据库（本地部署最小集；remote 需连接信息）。
  /// 参数：`{name: String, type?: String(scope, 默认 mysql), description?: String,
  ///        address?: String, port?: int|String, username?: String, password?: String}`
  static Future<Map<String, dynamic>> createDatabase(dynamic arguments) async {
    try {
      final name = (arguments['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      final type = arguments['type'] as String? ?? 'mysql';
      final scope = DatabaseScope.values.firstWhere(
        (s) => s.value == type,
        orElse: () => DatabaseScope.mysql,
      );
      final isRemote = scope == DatabaseScope.remote || type == 'remote';
      final port = int.tryParse('${arguments['port'] ?? ''}');
      // 服务端 MysqlDBCreate required：database（目标实例名）/format/permission
      // （2026-09-08 生产面板 400 实测），本地建库缺一不可。
      var createInput = DatabaseFormInput(
        scope: scope,
        name: name,
        engine: type,
        source: isRemote ? 'remote' : 'local',
        description: (arguments['description'] as String? ?? '').trim(),
        address: arguments['address'] as String?,
        port: port,
        username: arguments['username'] as String?,
        password: arguments['password'] as String?,
        targetDatabase: (arguments['database'] as String? ?? '').trim(),
        format: (arguments['format'] as String? ?? '').trim(),
        permission: (arguments['permission'] as String? ?? '').trim(),
      );
      if (!isRemote && (createInput.targetDatabase == null ||
              createInput.targetDatabase!.isEmpty)) {
        // 自动发现：取首个本地 MySQL 安装实例名（上游建库目标实例下拉语义）。
        try {
          final installed = await writeAppService().getInstalledApps();
          for (final a in installed) {
            if ((a.appKey ?? '').toLowerCase() == 'mysql' &&
                a.id != null &&
                a.id! > 0) {
              createInput = DatabaseFormInput(
                scope: createInput.scope,
                name: createInput.name,
                engine: createInput.engine,
                source: createInput.source,
                description: createInput.description,
                address: createInput.address,
                port: createInput.port,
                username: createInput.username,
                password: createInput.password,
                targetDatabase: a.name,
                // 重建时必须保留服务端 required 字段（B11 400 回归：
                // MysqlDBCreate.Format/Permission），否则注入实例名后
                // format/permission 静默丢失。
                format: createInput.format,
                permission: createInput.permission,
              );
              break;
            }
          }
        } catch (e) {
          appLogger.wWithPackage('core.channel', 'createDatabase: discover mysql install failed: $e');
        }
        if (createInput.targetDatabase == null ||
            createInput.targetDatabase!.isEmpty) {
          return {
            'success': false,
            'error':
                'database is required for local create (target MySQL instance name)',
          };
        }
      }
      await DatabasesService().submitForm(createInput);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createDatabase failed: $e');
      return writeError(e);
    }
  }

  /// 删除数据库。参数：`{scope, lookupName?|name, engine?, source?, id?}`
  static Future<Map<String, dynamic>> deleteDatabase(dynamic arguments) async {
    try {
      final item = _rebuildDatabaseItem(arguments);
      await DatabasesService().deleteDatabase(item);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteDatabase failed: $e');
      return writeError(e);
    }
  }

  /// 重建供改写操作使用的最小条目（字段覆盖 repository 各分支所需）。
  static DatabaseListItem _rebuildDatabaseItem(dynamic arguments) {
    final lookupName =
        (arguments['lookupName'] as String? ?? '').trim();
    final name = (arguments['name'] as String? ?? '').trim();
    if (lookupName.isEmpty && name.isEmpty) {
      throw ArgumentError('lookupName or name is required');
    }
    final type = arguments['scope'] as String? ?? 'mysql';
    return DatabaseListItem(
      scope: DatabaseScope.values.firstWhere(
        (s) => s.value == type,
        orElse: () => DatabaseScope.mysql,
      ),
      id: int.tryParse('${arguments['id'] ?? ''}'),
      name: name,
      engine: arguments['engine'] as String? ?? type,
      source: arguments['source'] as String? ?? 'local',
      database: lookupName.isEmpty ? null : lookupName,
    );
  }

  /// 修改数据库描述。参数：`{scope, lookupName?|name, engine?, source?, id?, description}`
  static Future<Map<String, dynamic>> updateDatabaseDescription(
      dynamic arguments) async {
    try {
      final description = arguments['description'] as String? ?? '';
      final item = _rebuildDatabaseItem(arguments);
      await DatabasesService().updateDescription(item, description);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateDatabaseDescription failed: $e');
      return writeError(e);
    }
  }

  /// 修改数据库密码。参数：`{scope, lookupName?|name, engine?, source?, id?, password}`
  static Future<Map<String, dynamic>> changeDatabasePassword(
      dynamic arguments) async {
    try {
      final password = arguments['password'] as String? ?? '';
      if (password.isEmpty) {
        return {'success': false, 'error': 'password is required'};
      }
      final item = _rebuildDatabaseItem(arguments);
      await DatabasesService().changePassword(item, password);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'changeDatabasePassword failed: $e');
      return writeError(e);
    }
  }

  // ── 备份 ─────────────────────────────────────────────────────────────────

  /// 恢复备份记录。参数（字段与 getBackups 行一致，整行回传）：
  /// `{id: int, name: String, type: String, detailName?: String,
  ///   fileName: String, fileDir?: String, downloadAccountID?: int}`
  static Future<Map<String, dynamic>> restoreBackup(dynamic arguments) async {
    try {
      final fileName = (arguments['fileName'] as String? ?? '').trim();
      final type = arguments['type'] as String? ?? '';
      if (fileName.isEmpty || type.isEmpty) {
        return {'success': false, 'error': 'fileName and type are required'};
      }
      final fileDir = arguments['fileDir'] as String? ?? '';
      final recordId = int.tryParse('${arguments['id'] ?? ''}');
      await BackupRecoverService().recover(
        BackupRecoverRequest(
          downloadAccountID:
              int.tryParse('${arguments['downloadAccountID'] ?? 0}') ?? 0,
          type: type,
          name: arguments['name'] as String? ?? '',
          detailName: arguments['detailName'] as String? ?? '',
          file: fileDir.isEmpty ? fileName : '$fileDir/$fileName',
          taskID: DateTime.now().millisecondsSinceEpoch.toString(),
          backupRecordID: recordId,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'restoreBackup failed: $e');
      return writeError(e);
    }
  }

  /// 删除备份记录。参数：`{id: int, name: String, type: String, status: String}`
  static Future<Map<String, dynamic>> deleteBackup(dynamic arguments) async {
    try {
      final record = BackupRecord(
        id: writeInt(arguments['id']),
        name: arguments['name'] as String? ?? '',
        type: arguments['type'] as String? ?? '',
        status: arguments['status'] as String? ?? '',
        size: 0,
      );
      final service = BackupRecordService();
      await service.deleteRecord(record);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteBackup failed: $e');
      return writeError(e);
    }
  }

  /// 新建备份账户。参数：
  /// `{name: String, type: String, isPublic?: bool, accessKey?: String,
  ///   credential?: String, bucket?: String, backupPath?: String,
  ///   rememberAuth?: bool, vars?: String}`
  static Future<Map<String, dynamic>> createBackupAccount(
      dynamic arguments) async {
    try {
      final request = _backupAccountRequest(arguments);
      if (request == null) {
        return {'success': false, 'error': 'name and type are required'};
      }
      await BackupRepository().createAccount(request);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createBackupAccount failed: $e');
      return writeError(e);
    }
  }

  /// 修改备份账户。参数：`{id: int 必填} + 同 createBackupAccount`
  static Future<Map<String, dynamic>> updateBackupAccount(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      final request = _backupAccountRequest(arguments, id: id);
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      if (request == null) {
        return {'success': false, 'error': 'name and type are required'};
      }
      await BackupRepository().updateAccount(request);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateBackupAccount failed: $e');
      return writeError(e);
    }
  }

  /// 删除备份账户。参数：`{id: int 必填}`
  static Future<Map<String, dynamic>> deleteBackupAccount(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      final accounts = await BackupRepository().searchAccounts(
        const BackupAccountSearchRequest(pageSize: 1000),
      );
      final target =
          accounts.items.where((account) => account.id == id).firstOrNull;
      if (target == null) {
        return {'success': false, 'error': 'backup account not found'};
      }
      await BackupRepository().deleteAccount(target);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteBackupAccount failed: $e');
      return writeError(e);
    }
  }

  /// 检测备份账户连通性。参数同 createBackupAccount。
  static Future<Map<String, dynamic>> checkBackupAccount(
      dynamic arguments) async {
    try {
      final request = _backupAccountRequest(arguments);
      if (request == null) {
        return {'success': false, 'error': 'name and type are required'};
      }
      final result = await BackupRepository().checkConnection(request);
      return {
        'success': result.isOk,
        'message': result.msg ?? '',
      };
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'checkBackupAccount failed: $e');
      return writeError(e);
    }
  }

  static BackupOperate? _backupAccountRequest(
    dynamic arguments, {
    int? id,
  }) {
    final name = (arguments['name'] as String? ?? '').trim();
    final type = (arguments['type'] as String? ?? '').trim();
    if (name.isEmpty || type.isEmpty) return null;
    return BackupOperate(
      id: id,
      name: name,
      type: type,
      isPublic: arguments['isPublic'] as bool? ?? false,
      accessKey: arguments['accessKey'] as String?,
      credential: arguments['credential'] as String?,
      bucket: arguments['bucket'] as String?,
      backupPath: arguments['backupPath'] as String?,
      rememberAuth: arguments['rememberAuth'] as bool?,
      vars: arguments['vars'] as String?,
    );
  }

  /// 下载备份记录到设备。参数：
  /// `{downloadAccountID?: int, fileDir: String, fileName: String}`
  static Future<Map<String, dynamic>> downloadBackupRecord(
      dynamic arguments) async {
    try {
      final fileName = (arguments['fileName'] as String? ?? '').trim();
      if (fileName.isEmpty) {
        return {'success': false, 'error': 'fileName is required'};
      }
      final record = BackupRecord(
        downloadAccountID: writeInt(arguments['downloadAccountID']),
        fileDir: arguments['fileDir'] as String? ?? '',
        fileName: fileName,
        status: '',
      );
      final result = await BackupRecordService().downloadRecord(record);
      if (result.wasCancelled) {
        return {'success': false, 'cancelled': true};
      }
      if (!result.success) {
        return {
          'success': false,
          'error': result.errorMessage ?? 'download failed',
        };
      }
      return {
        'success': true,
        'filePath': result.filePath ?? '',
        'fileName': result.displayName ?? fileName,
        'privateFallbackUsed': result.privateFallbackUsed,
      };
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'downloadBackupRecord failed: $e');
      return writeError(e);
    }
  }
}
