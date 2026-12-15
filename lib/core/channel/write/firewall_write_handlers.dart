import '../../../data/models/firewall_models.dart';
import '../../../data/models/firewall_v2_models.dart';
import 'package:onepanel_client/core/services/firewall/firewall_service.dart';
import '../../services/logger/logger_service.dart';
import '../native_firewall_payloads.dart';
import 'write_channel_support.dart';

/// 写通道防火墙域：端口与 IP 规则的建立、改写、删除，防火墙启停，
/// 转发与 Docker 端口守卫、Docker 策略、IPv6 与后端操作、端口白名单。
class NativeChannelFirewallWriteHandlers {
  // ── 防火墙 ────────────────────────────────────────────────────────────────

  /// 添加防火墙端口规则。参数：`{port: String, protocol: String, address: String, strategy: String}`
  static Future<Map<String, dynamic>> addFirewallRule(dynamic arguments) async {
    try {
      final port = (arguments['port'] as String? ?? '').trim();
      final protocol = arguments['protocol'] as String? ?? 'tcp';
      final address = (arguments['address'] as String? ?? '').trim();
      final strategy = arguments['strategy'] as String? ?? 'accept';
      final description = (arguments['description'] as String? ?? '').trim();
      final service = FirewallService();
      if (port.isNotEmpty) {
        await service.createPortRule(FirewallPortRulePayload(
          operation: 'add',
          address: address,
          port: port,
          source: address.isEmpty ? 'anyWhere' : 'address',
          protocol: protocol,
          strategy: strategy,
          description: description.isEmpty ? null : description,
        ));
      } else if (address.isNotEmpty) {
        await service.createIpRule(FirewallIpRulePayload(
          operation: 'add',
          address: address,
          strategy: strategy,
          description: description.isEmpty ? null : description,
        ));
      } else {
        throw const FormatException('Enter a port or source address.');
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'addFirewallRule failed: $e');
      return writeError(e);
    }
  }

  /// 使用列表标识或旧版规则字段删除防火墙规则。
  static Future<Map<String, dynamic>> deleteFirewallRule(
      dynamic arguments) async {
    try {
      final service = FirewallService();
      final serverId = arguments['serverId'] as String?;
      if ((arguments as Map).containsKey('inventoryId')) {
        final id = arguments['inventoryId'] as String?;
        if (id == null || id.isEmpty || serverId == null || serverId.isEmpty) {
          throw const FormatException('Invalid firewall inventory identity.');
        }
        await service.deleteInventoryRulesById([id], serverId: serverId);
        return writeOk();
      }
      final port = arguments['port'] as String? ?? '';
      final protocol = arguments['protocol'] as String? ?? '';
      final strategy = arguments['strategy'] as String? ?? '';
      final address = arguments['address'] as String? ?? '';
      final ruleType = port.isNotEmpty ? 'port' : 'address';
      final request = FirewallBatchRuleRequest(
        type: ruleType,
        rules: [
          {
            'port': port,
            'protocol': protocol,
            'strategy': strategy,
            'address': address,
          }
        ],
      );
      await service.deleteRules(request, expectedServerId: serverId);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteFirewallRule failed: $e');
      return writeError(e);
    }
  }

  // ── 防火墙深度操作 ──────────────────────────────────────────────────────

  /// 防火墙启停重启。参数：`{operation: start|stop|restart, withDockerRestart?: bool}`
  static Future<Map<String, dynamic>> operateFirewall(dynamic arguments) async {
    try {
      final operation = (arguments?['operation'] as String? ?? '').trim();
      const allowed = <String>{'start', 'stop', 'restart'};
      if (!allowed.contains(operation)) {
        return <String, dynamic>{
          'success': false,
          'error': 'Unsupported operation: $operation',
        };
      }
      await FirewallService().operateFirewall(
        operation: FirewallOperation(
          operation: operation,
          withDockerRestart: arguments?['withDockerRestart'] as bool? ?? false,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'operateFirewall failed: $e');
      return writeError(e);
    }
  }

  /// 更新端口规则。参数：`{oldRule: Map, newRule: Map}`。
  static Future<Map<String, dynamic>> updateFirewallPortRule(
      dynamic arguments) async {
    try {
      await FirewallService().updatePortRule(
        firewallPortUpdateRequest(arguments as Map),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateFirewallPortRule failed: $e');
      return writeError(e);
    }
  }

  /// 更新 IP 规则。参数：`{oldRule: Map, newRule: Map}`。
  static Future<Map<String, dynamic>> updateFirewallIpRule(
      dynamic arguments) async {
    try {
      await FirewallService().updateIpRule(
        firewallIpUpdateRequest(arguments as Map),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateFirewallIpRule failed: $e');
      return writeError(e);
    }
  }

  /// 更新规则描述。参数：
  /// `{type: port|ip, description, chain?, srcIP?, dstIP?, srcPort?, dstPort?, protocol?, strategy?}`
  static Future<Map<String, dynamic>> updateFirewallRuleDescription(
      dynamic arguments) async {
    try {
      await FirewallService().updateDescription(
        firewallDescriptionUpdate(arguments as Map),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateFirewallRuleDescription failed: $e');
      return writeError(e);
    }
  }

  // ── 防火墙 V2 写入 ──────────────────────────────────────────────────────

  /// 启用转发。参数：`{taskID?, backupFile?}`
  static Future<Map<String, dynamic>> enableFirewallForward(
      dynamic arguments) async {
    try {
      await FirewallService().enableForwarding(
        FirewallForwardEnableRequest(
          taskID: (arguments?['taskID'] as String? ?? '').trim().isEmpty
              ? null
              : arguments?['taskID'] as String,
          backupFile: (arguments?['backupFile'] as String? ?? '').trim().isEmpty
              ? null
              : arguments?['backupFile'] as String,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'enableFirewallForward failed: $e');
      return writeError(e);
    }
  }

  /// 转发规则操作。参数：`{rules: [Map], import?: bool}`
  static Future<Map<String, dynamic>> operateFirewallForwardRules(
      dynamic arguments) async {
    try {
      final rules = (arguments?['rules'] as List?)
              ?.whereType<Map>()
              .map((rule) => rule.cast<String, dynamic>())
              .toList(growable: false) ??
          const <Map<String, dynamic>>[];
      if (rules.isEmpty) {
        return <String, dynamic>{'success': false, 'error': 'rules are required'};
      }
      await FirewallService().operateFirewallForwardRules(
        FirewallForwardOperateV2Request(
          rules: rules,
          import: arguments?['import'] as bool?,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'operateFirewallForwardRules failed: $e');
      return writeError(e);
    }
  }

  /// Docker 端口守卫操作。参数：`{operation: initialize|bind|unbind, taskID?, backupFile?}`
  static Future<Map<String, dynamic>> operateFirewallDockerGuard(
      dynamic arguments) async {
    try {
      final operation = (arguments?['operation'] as String? ?? '').trim();
      const allowed = <String>{'initialize', 'bind', 'unbind'};
      if (!allowed.contains(operation)) {
        return <String, dynamic>{
          'success': false,
          'error': 'Unsupported operation: $operation',
        };
      }
      await FirewallService().operateDockerGuard(
        FirewallDockerOperation(
          operation: operation,
          taskID: (arguments?['taskID'] as String? ?? '').trim().isEmpty
              ? null
              : arguments?['taskID'] as String,
          backupFile: (arguments?['backupFile'] as String? ?? '').trim().isEmpty
              ? null
              : arguments?['backupFile'] as String,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'operateFirewallDockerGuard failed: $e');
      return writeError(e);
    }
  }

  /// Docker 端口策略批量写入。参数：`{policies: [Map], import?: bool}`
  static Future<Map<String, dynamic>> upsertFirewallDockerPolicies(
      dynamic arguments) async {
    try {
      final policies = (arguments?['policies'] as List?)
              ?.whereType<Map>()
              .map((policy) => policy.cast<String, dynamic>())
              .toList(growable: false) ??
          const <Map<String, dynamic>>[];
      if (policies.isEmpty) {
        return <String, dynamic>{
          'success': false,
          'error': 'policies are required',
        };
      }
      await FirewallService().batchUpsertDockerPolicies(
        FirewallDockerPolicyBatch(
          policies: policies,
          import: arguments?['import'] as bool?,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'upsertFirewallDockerPolicies failed: $e');
      return writeError(e);
    }
  }

  /// Docker 端口策略批量删除。参数：`{uuids: [String]}`
  static Future<Map<String, dynamic>> deleteFirewallDockerPolicies(
      dynamic arguments) async {
    try {
      final uuids = (arguments?['uuids'] as List?)
              ?.map((uuid) => '$uuid'.trim())
              .where((uuid) => uuid.isNotEmpty)
              .toList(growable: false) ??
          const <String>[];
      if (uuids.isEmpty) {
        return <String, dynamic>{'success': false, 'error': 'uuids are required'};
      }
      await FirewallService().batchDeleteDockerPolicies(
        FirewallDockerPolicyBatchDelete(uuids: uuids),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteFirewallDockerPolicies failed: $e');
      return writeError(e);
    }
  }

  /// IPv6 防火墙开关。参数：`{enabled: bool}`
  static Future<Map<String, dynamic>> updateFirewallIPv6(
      dynamic arguments) async {
    try {
      final enabled = arguments?['enabled'] as bool? ?? false;
      await FirewallService().updateIPv6(
        FirewallIPv6Operation(status: enabled ? 'Enable' : 'Disable'),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateFirewallIPv6 failed: $e');
      return writeError(e);
    }
  }

  /// 防火墙后端操作。参数：`{backend, operation, subsystem}`
  static Future<Map<String, dynamic>> operateFirewallBackend(
      dynamic arguments) async {
    try {
      final backend = (arguments?['backend'] as String? ?? '').trim();
      final operation = (arguments?['operation'] as String? ?? '').trim();
      final subsystem = (arguments?['subsystem'] as String? ?? '').trim();
      if (backend.isEmpty || operation.isEmpty || subsystem.isEmpty) {
        return <String, dynamic>{
          'success': false,
          'error': 'backend, operation and subsystem are required',
        };
      }
      await FirewallService().operateBackend(
        FirewallBackendOperation(
          backend: backend,
          operation: operation,
          subsystem: subsystem,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'operateFirewallBackend failed: $e');
      return writeError(e);
    }
  }

  /// 创建端口白名单。参数：`{rule: Map}`
  static Future<Map<String, dynamic>> createFirewallWhitelist(
      dynamic arguments) async {
    try {
      final rule = _whitelistRule(arguments?['rule']);
      await FirewallService().createPortWhitelist(
        FirewallPortWhitelistOperation(rule: rule),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createFirewallWhitelist failed: $e');
      return writeError(e);
    }
  }

  /// 更新端口白名单。参数：`{oldRule: Map, rule: Map}`
  static Future<Map<String, dynamic>> updateFirewallWhitelist(
      dynamic arguments) async {
    try {
      await FirewallService().updatePortWhitelist(
        FirewallPortWhitelistUpdate(
          oldRule: _whitelistRule(arguments?['oldRule']),
          rule: _whitelistRule(arguments?['rule']),
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateFirewallWhitelist failed: $e');
      return writeError(e);
    }
  }

  /// 删除端口白名单。参数：`{rule: Map}`
  static Future<Map<String, dynamic>> deleteFirewallWhitelist(
      dynamic arguments) async {
    try {
      await FirewallService().deletePortWhitelist(
        FirewallPortWhitelistOperation(rule: _whitelistRule(arguments?['rule'])),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteFirewallWhitelist failed: $e');
      return writeError(e);
    }
  }

  static FirewallPortWhitelistRule _whitelistRule(Object? value) {
    final map = value is Map ? value : const <String, dynamic>{};
    return FirewallPortWhitelistRule(
      port: '${map['port'] ?? ''}',
      protocol: '${map['protocol'] ?? 'tcp'}',
      type: '${map['type'] ?? ''}'.isEmpty ? null : '${map['type']}',
      sources: (map['sources'] as List?)
          ?.map((source) => '$source')
          .toList(growable: false),
    );
  }
}
