import 'package:equatable/equatable.dart';

/// DNS 托管区域（对应 `dns.Zone`）。
class DnsZone extends Equatable {
  const DnsZone({
    required this.id,
    required this.name,
    this.commentLimit,
  });

  final String id;
  final String name;
  final int? commentLimit;

  factory DnsZone.fromJson(Map<String, dynamic> json) {
    return DnsZone(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      commentLimit: (json['commentLimit'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        if (commentLimit != null) 'commentLimit': commentLimit,
      };

  @override
  List<Object?> get props => [id, name, commentLimit];
}

/// DNS 解析记录（对应 `dns.Record`）。
class DnsRecord extends Equatable {
  const DnsRecord({
    required this.id,
    required this.name,
    required this.type,
    required this.value,
    this.ttl = 0,
    this.priority = 0,
    this.proxied = false,
    this.remark = '',
    this.line,
    this.status,
    this.alias = false,
    this.setIdentifier,
    this.readOnly = false,
    this.deleteProtected = false,
  });

  final String id;
  final String name;
  final String type;
  final String value;
  final int ttl;
  final int priority;
  final bool proxied;
  final String remark;
  final String? line;
  final String? status;
  final bool alias;
  final String? setIdentifier;
  final bool readOnly;
  final bool deleteProtected;

  factory DnsRecord.fromJson(Map<String, dynamic> json) {
    return DnsRecord(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      value: json['value']?.toString() ?? '',
      ttl: (json['ttl'] as num?)?.toInt() ?? 0,
      priority: (json['priority'] as num?)?.toInt() ?? 0,
      proxied: json['proxied'] as bool? ?? false,
      remark: json['remark']?.toString() ?? '',
      line: json['line']?.toString(),
      status: json['status']?.toString(),
      alias: json['alias'] as bool? ?? false,
      setIdentifier: json['setIdentifier']?.toString(),
      readOnly: json['readOnly'] as bool? ?? false,
      deleteProtected: json['deleteProtected'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'type': type,
        'value': value,
        'ttl': ttl,
        'priority': priority,
        'proxied': proxied,
        'remark': remark,
        if (line != null) 'line': line,
        if (status != null) 'status': status,
        if (alias) 'alias': alias,
        if (setIdentifier != null) 'setIdentifier': setIdentifier,
        if (readOnly) 'readOnly': readOnly,
        if (deleteProtected) 'deleteProtected': deleteProtected,
      };

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        value,
        ttl,
        priority,
        proxied,
        remark,
        line,
        status,
        alias,
        setIdentifier,
        readOnly,
        deleteProtected,
      ];
}

/// 查询 DNS 托管区域请求体（对应 `request.DnsZoneSearch`）。
class DnsZoneSearch extends Equatable {
  const DnsZoneSearch({required this.accountId});

  final int accountId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'accountId': accountId,
      };

  @override
  List<Object?> get props => [accountId];
}

/// 查询 DNS 解析记录请求体（对应 `request.DnsRecordSearch`）。
class DnsRecordSearch extends Equatable {
  const DnsRecordSearch({
    required this.accountId,
    required this.zoneId,
    required this.zoneName,
  });

  final int accountId;
  final String zoneId;
  final String zoneName;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'accountId': accountId,
        'zoneId': zoneId,
        'zoneName': zoneName,
      };

  @override
  List<Object?> get props => [accountId, zoneId, zoneName];
}

/// 创建/更新 DNS 解析记录请求体（对应 `request.DnsRecordOperate`）。
class DnsRecordOperate extends Equatable {
  const DnsRecordOperate({
    required this.accountId,
    required this.zoneId,
    required this.zoneName,
    this.id,
    this.name = '',
    required this.type,
    required this.value,
    this.ttl,
    this.priority,
    this.proxied = false,
    this.remark = '',
  });

  final int accountId;
  final String zoneId;
  final String zoneName;
  final String? id;
  final String name;
  final String type;
  final String value;
  final int? ttl;
  final int? priority;
  final bool proxied;
  final String remark;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'accountId': accountId,
        'zoneId': zoneId,
        'zoneName': zoneName,
        if (id != null && id!.isNotEmpty) 'id': id,
        'name': name,
        'type': type,
        'value': value,
        if (ttl != null) 'ttl': ttl,
        if (priority != null) 'priority': priority,
        'proxied': proxied,
        'remark': remark,
      };

  @override
  List<Object?> get props => [
        accountId,
        zoneId,
        zoneName,
        id,
        name,
        type,
        value,
        ttl,
        priority,
        proxied,
        remark,
      ];
}

/// 删除 DNS 解析记录请求体（对应 `request.DnsRecordDelete`）。
class DnsRecordDelete extends Equatable {
  const DnsRecordDelete({
    required this.accountId,
    required this.zoneId,
    required this.zoneName,
    required this.id,
    this.name,
    this.type,
  });

  final int accountId;
  final String zoneId;
  final String zoneName;
  final String id;
  final String? name;
  final String? type;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'accountId': accountId,
        'zoneId': zoneId,
        'zoneName': zoneName,
        'id': id,
        if (name != null) 'name': name,
        if (type != null) 'type': type,
      };

  @override
  List<Object?> get props => [accountId, zoneId, zoneName, id, name, type];
}
