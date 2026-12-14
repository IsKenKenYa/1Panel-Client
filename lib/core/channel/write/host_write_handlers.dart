import '../../../data/models/vm/vm_resource_models.dart';
import 'package:onepanel_client/core/services/ssh/ssh_service.dart';
import 'package:onepanel_client/core/services/toolbox/toolbox_device_service.dart';
import 'package:onepanel_client/core/services/vm/vm_service.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_support.dart';

/// 写通道主机域：SSH 服务启停与原始配置保存，工具箱 DNS 校验，
/// 虚拟机运行环境、列表同步、电源操作与快照管理。
class NativeChannelHostWriteHandlers {
  // ── 主机 SSH（B15）──────────────────────────────────────────────────────

  static const Set<String> _sshOperations = {'start', 'stop', 'restart'};

  /// SSH 服务操作。参数：`{operation: 'start'|'stop'|'restart'}`
  static Future<Map<String, dynamic>> operateSsh(dynamic arguments) async {
    try {
      final operation = arguments['operation'] as String? ?? '';
      if (!_sshOperations.contains(operation)) {
        return {'success': false, 'error': 'Unsupported operation: $operation'};
      }
      await SSHService().operate(operation);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'operateSsh failed: $e');
      return writeError(e);
    }
  }

  /// 保存 SSH 原始配置。参数：`{value: String}`
  static Future<Map<String, dynamic>> saveSshConfig(dynamic arguments) async {
    try {
      final value = arguments['value'] as String? ?? '';
      if (value.trim().isEmpty) {
        return {'success': false, 'error': 'config value is required'};
      }
      await SSHService().saveRawConfig(value);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'saveSshConfig failed: $e');
      return writeError(e);
    }
  }

  // ── 工具箱（B15）────────────────────────────────────────────────────────

  /// DNS 连通性校验（非破坏）。参数：`{dns: String}`
  static Future<Map<String, dynamic>> verifyToolboxDns(dynamic arguments) async {
    try {
      final dns = (arguments['dns'] as String? ?? '').trim();
      if (dns.isEmpty) {
        return {'success': false, 'error': 'dns is required'};
      }
      // 上游契约：key='form'（表单形态），value 为逗号分隔 DNS 列表。
      await ToolboxDeviceService().verifyDns('form', dns);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'verifyToolboxDns failed: $e');
      return writeError(e);
    }
  }

  // ── 虚拟机 ──────────────────────────────────────────────────────────────

  /// 启用虚拟机运行环境。参数：`{}`。
  static Future<Map<String, dynamic>> enableVmEnvironment(
      dynamic arguments) async {
    try {
      await VMService().enableEnvironment();
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'enableVmEnvironment failed: $e');
      return writeError(e);
    }
  }

  /// 同步虚拟机列表。参数：`{}`。POST /vms/sync。
  static Future<Map<String, dynamic>> syncVms(dynamic arguments) async {
    try {
      await VMService().syncVMs();
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'syncVms failed: $e');
      return writeError(e);
    }
  }

  /// 虚拟机电源操作。参数：`{name: String, operate: start|shutdown|reboot|suspend|resume|destroy}`
  static Future<Map<String, dynamic>> operateVm(dynamic arguments) async {
    try {
      final name = (arguments?['name'] as String? ?? '').trim();
      final operate = (arguments?['operate'] as String? ?? '').trim();
      const allowed = <String>{
        'start',
        'shutdown',
        'reboot',
        'suspend',
        'resume',
        'destroy',
      };
      if (name.isEmpty || !allowed.contains(operate)) {
        return <String, dynamic>{
          'success': false,
          'error': 'name and a supported operate value are required',
        };
      }
      await VMService().operateVM(name, operate);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'operateVm failed: $e');
      return writeError(e);
    }
  }

  /// 创建虚拟机快照。参数：`{name: String, snapshotName: String, description?: String}`
  static Future<Map<String, dynamic>> createVmSnapshot(
      dynamic arguments) async {
    try {
      final name = (arguments?['name'] as String? ?? '').trim();
      final snapshotName = (arguments?['snapshotName'] as String? ?? '').trim();
      if (name.isEmpty || snapshotName.isEmpty) {
        return <String, dynamic>{
          'success': false,
          'error': 'name and snapshotName are required',
        };
      }
      await VMService().createSnapshot(
        VMSnapshotReq(
          name: name,
          snapshotName: snapshotName,
          description: (arguments?['description'] as String? ?? '').trim(),
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createVmSnapshot failed: $e');
      return writeError(e);
    }
  }

  /// 恢复虚拟机快照。参数：`{name: String, snapshotName: String}`
  static Future<Map<String, dynamic>> recoverVmSnapshot(
      dynamic arguments) async {
    try {
      final name = (arguments?['name'] as String? ?? '').trim();
      final snapshotName = (arguments?['snapshotName'] as String? ?? '').trim();
      if (name.isEmpty || snapshotName.isEmpty) {
        return <String, dynamic>{
          'success': false,
          'error': 'name and snapshotName are required',
        };
      }
      await VMService().recoverSnapshot(
        VMSnapshotReq(name: name, snapshotName: snapshotName),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'recoverVmSnapshot failed: $e');
      return writeError(e);
    }
  }

  /// 删除虚拟机快照。参数：`{name: String, snapshotName: String}`
  static Future<Map<String, dynamic>> deleteVmSnapshot(
      dynamic arguments) async {
    try {
      final name = (arguments?['name'] as String? ?? '').trim();
      final snapshotName = (arguments?['snapshotName'] as String? ?? '').trim();
      if (name.isEmpty || snapshotName.isEmpty) {
        return <String, dynamic>{
          'success': false,
          'error': 'name and snapshotName are required',
        };
      }
      await VMService().deleteSnapshot(
        VMSnapshotReq(name: name, snapshotName: snapshotName),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteVmSnapshot failed: $e');
      return writeError(e);
    }
  }
}
