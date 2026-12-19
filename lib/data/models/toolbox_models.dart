import 'package:equatable/equatable.dart';

/// Clam扫描创建请求
class ClamCreate extends Equatable {
  final int? alertCount;
  final String? alertMethod;
  final String? alertTitle;
  final String? description;
  final String? infectedDir;
  final String? infectedStrategy;
  final String? name;
  final String? path;
  final String? spec;
  final String? status;
  final int? timeout;

  const ClamCreate({
    this.alertCount,
    this.alertMethod,
    this.alertTitle,
    this.description,
    this.infectedDir,
    this.infectedStrategy,
    this.name,
    this.path,
    this.spec,
    this.status,
    this.timeout,
  });

  factory ClamCreate.fromJson(Map<String, dynamic> json) {
    return ClamCreate(
      alertCount: json['alertCount'] as int?,
      alertMethod: json['alertMethod'] as String?,
      alertTitle: json['alertTitle'] as String?,
      description: json['description'] as String?,
      infectedDir: json['infectedDir'] as String?,
      infectedStrategy: json['infectedStrategy'] as String?,
      name: json['name'] as String?,
      path: json['path'] as String?,
      spec: json['spec'] as String?,
      status: json['status'] as String?,
      timeout: json['timeout'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'alertCount': alertCount,
      'alertMethod': alertMethod,
      'alertTitle': alertTitle,
      'description': description,
      'infectedDir': infectedDir,
      'infectedStrategy': infectedStrategy,
      'name': name,
      'path': path,
      'spec': spec,
      'status': status,
      'timeout': timeout,
    };
  }

  @override
  List<Object?> get props => [
        alertCount,
        alertMethod,
        alertTitle,
        description,
        infectedDir,
        infectedStrategy,
        name,
        path,
        spec,
        status,
        timeout,
      ];
}

/// Clam扫描删除请求
class ClamDelete extends Equatable {
  final List<int>? ids;
  final bool? removeInfected;

  const ClamDelete({
    this.ids,
    this.removeInfected,
  });

  factory ClamDelete.fromJson(Map<String, dynamic> json) {
    return ClamDelete(
      ids: (json['ids'] as List<dynamic>?)?.map((e) => e as int).toList(),
      removeInfected: json['removeInfected'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ids': ids,
      'removeInfected': removeInfected,
    };
  }

  @override
  List<Object?> get props => [ids, removeInfected];
}

/// Clam扫描更新请求
class ClamUpdate extends Equatable {
  final int? alertCount;
  final String? alertMethod;
  final String? alertTitle;
  final String? description;
  final int? id;
  final String? infectedDir;
  final String? infectedStrategy;
  final String? name;
  final String? path;
  final String? spec;
  final String? status;
  final int? timeout;

  const ClamUpdate({
    this.alertCount,
    this.alertMethod,
    this.alertTitle,
    this.description,
    this.id,
    this.infectedDir,
    this.infectedStrategy,
    this.name,
    this.path,
    this.spec,
    this.status,
    this.timeout,
  });

  factory ClamUpdate.fromJson(Map<String, dynamic> json) {
    return ClamUpdate(
      alertCount: json['alertCount'] as int?,
      alertMethod: json['alertMethod'] as String?,
      alertTitle: json['alertTitle'] as String?,
      description: json['description'] as String?,
      id: json['id'] as int?,
      infectedDir: json['infectedDir'] as String?,
      infectedStrategy: json['infectedStrategy'] as String?,
      name: json['name'] as String?,
      path: json['path'] as String?,
      spec: json['spec'] as String?,
      status: json['status'] as String?,
      timeout: json['timeout'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'alertCount': alertCount,
      'alertMethod': alertMethod,
      'alertTitle': alertTitle,
      'description': description,
      'id': id,
      'infectedDir': infectedDir,
      'infectedStrategy': infectedStrategy,
      'name': name,
      'path': path,
      'spec': spec,
      'status': status,
      'timeout': timeout,
    };
  }

  @override
  List<Object?> get props => [
        alertCount,
        alertMethod,
        alertTitle,
        description,
        id,
        infectedDir,
        infectedStrategy,
        name,
        path,
        spec,
        status,
        timeout,
      ];
}

/// Clam状态更新请求
class ClamUpdateStatus extends Equatable {
  final int? id;
  final String? status;

  const ClamUpdateStatus({
    this.id,
    this.status,
  });

  factory ClamUpdateStatus.fromJson(Map<String, dynamic> json) {
    return ClamUpdateStatus(
      id: json['id'] as int?,
      status: json['status'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'status': status,
    };
  }

  @override
  List<Object?> get props => [id, status];
}

/// Clam基础信息响应
class ClamBaseInfo extends Equatable {
  final bool? canScan;
  final String? version;
  final bool? isActive;
  final bool? isExist;
  final String? freshVersion;
  final bool? freshIsActive;
  final bool? freshIsExist;
  final String? createdAt;
  final String? description;
  final int? id;
  final String? infectedDir;
  final String? infectedStrategy;
  final String? lastHandleAt;
  final String? name;
  final String? path;
  final String? spec;
  final String? status;
  final int? timeout;
  final String? updatedAt;

  const ClamBaseInfo({
    this.canScan,
    this.version,
    this.isActive,
    this.isExist,
    this.freshVersion,
    this.freshIsActive,
    this.freshIsExist,
    this.createdAt,
    this.description,
    this.id,
    this.infectedDir,
    this.infectedStrategy,
    this.lastHandleAt,
    this.name,
    this.path,
    this.spec,
    this.status,
    this.timeout,
    this.updatedAt,
  });

  factory ClamBaseInfo.fromJson(Map<String, dynamic> json) {
    return ClamBaseInfo(
      canScan: json['canScan'] as bool?,
      version: json['version'] as String?,
      isActive: json['isActive'] as bool?,
      isExist: json['isExist'] as bool?,
      freshVersion: json['freshVersion'] as String?,
      freshIsActive: json['freshIsActive'] as bool?,
      freshIsExist: json['freshIsExist'] as bool?,
      createdAt: json['createdAt'] as String?,
      description: json['description'] as String?,
      id: json['id'] as int?,
      infectedDir: json['infectedDir'] as String?,
      infectedStrategy: json['infectedStrategy'] as String?,
      lastHandleAt: json['lastHandleAt'] as String?,
      name: json['name'] as String?,
      path: json['path'] as String?,
      spec: json['spec'] as String?,
      status: json['status'] as String?,
      timeout: json['timeout'] as int?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (canScan != null) 'canScan': canScan,
      if (version != null) 'version': version,
      if (isActive != null) 'isActive': isActive,
      if (isExist != null) 'isExist': isExist,
      if (freshVersion != null) 'freshVersion': freshVersion,
      if (freshIsActive != null) 'freshIsActive': freshIsActive,
      if (freshIsExist != null) 'freshIsExist': freshIsExist,
      'createdAt': createdAt,
      'description': description,
      'id': id,
      'infectedDir': infectedDir,
      'infectedStrategy': infectedStrategy,
      'lastHandleAt': lastHandleAt,
      'name': name,
      'path': path,
      'spec': spec,
      'status': status,
      'timeout': timeout,
      'updatedAt': updatedAt,
    };
  }

  @override
  List<Object?> get props => [
        canScan,
        version,
        isActive,
        isExist,
        freshVersion,
        freshIsActive,
        freshIsExist,
        createdAt,
        description,
        id,
        infectedDir,
        infectedStrategy,
        lastHandleAt,
        name,
        path,
        spec,
        status,
        timeout,
        updatedAt,
      ];
}

/// Clam文件搜索请求（V2 契约：{name, tail}）
class ClamFileReq extends Equatable {
  final String? name;
  final String? tail;

  const ClamFileReq({
    this.name,
    this.tail,
  });

  factory ClamFileReq.fromJson(Map<String, dynamic> json) {
    return ClamFileReq(
      name: json['name'] as String?,
      tail: json['tail'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'tail': tail,
    };
  }

  @override
  List<Object?> get props => [name, tail];
}

/// Clam文件更新请求（V2 契约：{name, file}）
class ClamFileUpdateReq extends Equatable {
  final String? name;
  final String? file;

  const ClamFileUpdateReq({
    this.name,
    this.file,
  });

  factory ClamFileUpdateReq.fromJson(Map<String, dynamic> json) {
    return ClamFileUpdateReq(
      name: json['name'] as String?,
      file: json['file'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'file': file,
    };
  }

  @override
  List<Object?> get props => [name, file];
}

/// Clam日志搜索请求
class ClamLogSearch extends Equatable {
  final int? clamId;
  final int? page;
  final int? pageSize;

  const ClamLogSearch({
    this.clamId,
    this.page,
    this.pageSize,
  });

  factory ClamLogSearch.fromJson(Map<String, dynamic> json) {
    return ClamLogSearch(
      clamId: json['clamId'] as int?,
      page: json['page'] as int?,
      pageSize: json['pageSize'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'clamID': clamId,
      'page': page,
      'pageSize': pageSize,
    };
  }

  @override
  List<Object?> get props => [clamId, page, pageSize];
}

/// Clam任务搜索请求（V2 契约：SearchClamWithPage 要求 orderBy/order 必填，
/// orderBy ∈ {name,status,createdAt}，order ∈ {null,ascending,descending}，
/// 与上游前端 clam/index.vue 的默认值一致）
class ClamSearch extends Equatable {
  final int page;
  final int pageSize;
  final String? info;
  final String orderBy;
  final String order;

  const ClamSearch({
    this.page = 1,
    this.pageSize = 20,
    this.info,
    this.orderBy = 'createdAt',
    this.order = 'null',
  });

  factory ClamSearch.fromJson(Map<String, dynamic> json) {
    return ClamSearch(
      page: json['page'] as int? ?? 1,
      pageSize: json['pageSize'] as int? ?? 20,
      info: json['info'] as String?,
      orderBy: json['orderBy'] as String? ?? 'createdAt',
      order: json['order'] as String? ?? 'null',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'page': page,
      'pageSize': pageSize,
      if (info != null) 'info': info,
      'orderBy': orderBy,
      'order': order,
    };
  }

  @override
  List<Object?> get props => [page, pageSize, info, orderBy, order];
}

/// Clam日志信息
class ClamLogInfo extends Equatable {
  final String? createdAt;
  final int? id;
  final String? name;
  final String? path;
  final String? status;

  const ClamLogInfo({
    this.createdAt,
    this.id,
    this.name,
    this.path,
    this.status,
  });

  factory ClamLogInfo.fromJson(Map<String, dynamic> json) {
    return ClamLogInfo(
      createdAt: json['createdAt'] as String?,
      id: json['id'] as int?,
      name: json['name'] as String?,
      path: json['path'] as String?,
      status: json['status'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'createdAt': createdAt,
      'id': id,
      'name': name,
      'path': path,
      'status': status,
    };
  }

  @override
  List<Object?> get props => [createdAt, id, name, path, status];
}

/// Clam文件信息
class ClamFileInfo extends Equatable {
  final String? createdAt;
  final int? id;
  final String? name;
  final String? path;
  final String? status;

  const ClamFileInfo({
    this.createdAt,
    this.id,
    this.name,
    this.path,
    this.status,
  });

  factory ClamFileInfo.fromJson(Map<String, dynamic> json) {
    return ClamFileInfo(
      createdAt: json['createdAt'] as String?,
      id: json['id'] as int?,
      name: json['name'] as String?,
      path: json['path'] as String?,
      status: json['status'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'createdAt': createdAt,
      'id': id,
      'name': name,
      'path': path,
      'status': status,
    };
  }

  @override
  List<Object?> get props => [createdAt, id, name, path, status];
}

/// 设备基础信息
class DeviceBaseInfo extends Equatable {
  final String? dns;
  final String? hostname;
  final String? localTime;
  final String? ntp;
  final String? productName;
  final String? productVersion;
  final String? systemName;
  final String? systemVersion;
  final String? timeZone;
  final int? swapMemoryTotal;
  final int? swapMemoryUsed;
  final int? swapMemoryAvailable;
  final int? maxSwapSize;
  final List<SwapHelper> swapDetails;

  const DeviceBaseInfo({
    this.dns,
    this.hostname,
    this.localTime,
    this.ntp,
    this.productName,
    this.productVersion,
    this.systemName,
    this.systemVersion,
    this.timeZone,
    this.swapMemoryTotal,
    this.swapMemoryUsed,
    this.swapMemoryAvailable,
    this.maxSwapSize,
    this.swapDetails = const <SwapHelper>[],
  });

  factory DeviceBaseInfo.fromJson(Map<String, dynamic> json) {
    final rawSwapDetails = json['swapDetails'];
    return DeviceBaseInfo(
      dns: _dnsToText(json['dns']),
      hostname: json['hostname'] as String?,
      localTime: json['localTime'] as String?,
      ntp: json['ntp'] as String?,
      productName: json['productName'] as String?,
      productVersion: json['productVersion'] as String?,
      systemName: json['systemName'] as String?,
      systemVersion: json['systemVersion'] as String?,
      timeZone: json['timeZone'] as String?,
      swapMemoryTotal: (json['swapMemoryTotal'] as num?)?.toInt(),
      swapMemoryUsed: (json['swapMemoryUsed'] as num?)?.toInt(),
      swapMemoryAvailable: (json['swapMemoryAvailable'] as num?)?.toInt(),
      maxSwapSize: (json['maxSize'] as num?)?.toInt(),
      swapDetails: rawSwapDetails is List
          ? rawSwapDetails
              .whereType<Map>()
              .map((entry) =>
                  SwapHelper.fromJson(Map<String, dynamic>.from(entry)))
              .toList()
          : const <SwapHelper>[],
    );
  }

  /// V2 契约：DeviceBaseInfo.dns 为字符串数组（上游 dto device.go），
  /// 这里合并为多行文本供概览展示，兼容字符串形态。
  static String? _dnsToText(dynamic raw) {
    if (raw is String) return raw;
    if (raw is List && raw.isNotEmpty) {
      return raw.map((e) => e.toString()).join('\n');
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'dns': dns,
      'hostname': hostname,
      'localTime': localTime,
      'ntp': ntp,
      'productName': productName,
      'productVersion': productVersion,
      'systemName': systemName,
      'systemVersion': systemVersion,
      'timeZone': timeZone,
      'swapMemoryTotal': swapMemoryTotal,
      'swapMemoryUsed': swapMemoryUsed,
      'swapMemoryAvailable': swapMemoryAvailable,
      'maxSize': maxSwapSize,
      'swapDetails': swapDetails.map((entry) => entry.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => [
        dns,
        hostname,
        localTime,
        ntp,
        productName,
        productVersion,
        systemName,
        systemVersion,
        timeZone,
        swapMemoryTotal,
        swapMemoryUsed,
        swapMemoryAvailable,
        maxSwapSize,
        swapDetails,
      ];
}

/// 交换分区条目。
///
/// 既作为 `/toolbox/device/base` 返回的 `swapDetails` 条目，也作为
/// `/toolbox/device/update/swap` 的请求体。`size` 单位为 MB，`size` 为 0 时
/// 表示关闭并移除该交换分区。
class SwapHelper extends Equatable {
  final String path;
  final int size;
  final String used;
  final bool isNew;
  final String? taskID;

  const SwapHelper({
    required this.path,
    this.size = 0,
    this.used = '0',
    this.isNew = false,
    this.taskID,
  });

  factory SwapHelper.fromJson(Map<String, dynamic> json) {
    return SwapHelper(
      path: json['path'] as String? ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
      used: '${json['used'] ?? '0'}',
      isNew: json['isNew'] as bool? ?? false,
      taskID: json['taskID'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'size': size,
      'used': used,
      'isNew': isNew,
      if (taskID != null) 'taskID': taskID,
    };
  }

  @override
  List<Object?> get props => [path, size, used, isNew, taskID];
}

/// 设备配置单项更新请求。
///
/// 上游 `/toolbox/device/update/conf` 一次只接收一个键值对，`key` 允许的取值是
/// `TimeZone`、`DNS`、`Hostname`、`Ntp`、`LocalTime`。交换分区走
/// `/toolbox/device/update/swap`，需要路径与大小，不走这里。
class DeviceConfUpdate extends Equatable {
  final String key;
  final String value;

  const DeviceConfUpdate({required this.key, required this.value});

  factory DeviceConfUpdate.fromJson(Map<String, dynamic> json) {
    return DeviceConfUpdate(
      key: json['key'] as String? ?? '',
      value: '${json['value'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() {
    return {'key': key, 'value': value};
  }

  @override
  List<Object?> get props => [key, value];
}

/// 设备密码更新请求
class DevicePasswdUpdate extends Equatable {
  final String? oldPasswd;
  final String? newPasswd;

  const DevicePasswdUpdate({
    this.oldPasswd,
    this.newPasswd,
  });

  factory DevicePasswdUpdate.fromJson(Map<String, dynamic> json) {
    return DevicePasswdUpdate(
      oldPasswd: json['oldPasswd'] as String?,
      newPasswd: json['newPasswd'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'oldPasswd': oldPasswd,
      'newPasswd': newPasswd,
    };
  }

  @override
  List<Object?> get props => [oldPasswd, newPasswd];
}

/// Fail2ban基础信息
class Fail2banBaseInfo extends Equatable {
  final String? bantime;
  final String? findtime;
  final bool? isEnable;
  final String? maxretry;
  final String? port;
  final String? version;

  const Fail2banBaseInfo({
    this.bantime,
    this.findtime,
    this.isEnable,
    this.maxretry,
    this.port,
    this.version,
  });

  factory Fail2banBaseInfo.fromJson(Map<String, dynamic> json) {
    return Fail2banBaseInfo(
      // 真实服务器可能将时长/端口字段以 int 下发（swagger 标注 string 与
      // 真实行为不一致），统一经 toString 归一化，String 输入保持原值。
      bantime: json['bantime']?.toString(),
      findtime: json['findtime']?.toString(),
      isEnable: json['isEnable'] as bool?,
      maxretry: json['maxretry']?.toString(),
      port: json['port']?.toString(),
      version: json['version']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bantime': bantime,
      'findtime': findtime,
      'isEnable': isEnable,
      'maxretry': maxretry,
      'port': port,
      'version': version,
    };
  }

  @override
  List<Object?> get props =>
      [bantime, findtime, isEnable, maxretry, port, version];
}

/// Fail2ban 单项配置更新请求。
///
/// 上游 `/toolbox/fail2ban/update` 一次只接收一个键值对，`key` 允许的取值是
/// `port`、`bantime`、`findtime`、`maxretry`、`banaction`、`logpath`。启用与停用
/// 走 `/toolbox/fail2ban/operate`，不在这里传。
class Fail2banUpdate extends Equatable {
  final String key;
  final String value;

  const Fail2banUpdate({required this.key, required this.value});

  factory Fail2banUpdate.fromJson(Map<String, dynamic> json) {
    return Fail2banUpdate(
      key: json['key'] as String? ?? '',
      value: '${json['value'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() {
    return {'key': key, 'value': value};
  }

  @override
  List<Object?> get props => [key, value];
}

/// Fail2ban SSHD操作请求
class Fail2banSet extends Equatable {
  final List<String>? ips;
  final String? operate;

  const Fail2banSet({
    this.ips,
    this.operate,
  });

  factory Fail2banSet.fromJson(Map<String, dynamic> json) {
    return Fail2banSet(
      ips: (json['ips'] as List<dynamic>?)?.map((e) => e as String).toList(),
      operate: json['operate'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ips': ips,
      'operate': operate,
    };
  }

  @override
  List<Object?> get props => [ips, operate];
}

/// Fail2ban搜索请求（V2 契约：Fail2BanSearch.Status 必填且 ∈ {banned, ignore}）
class Fail2banSearch extends Equatable {
  final String? ip;
  final int? page;
  final int? pageSize;
  final String status;

  const Fail2banSearch({
    this.ip,
    this.page,
    this.pageSize,
    this.status = 'banned',
  });

  factory Fail2banSearch.fromJson(Map<String, dynamic> json) {
    return Fail2banSearch(
      ip: json['ip'] as String?,
      page: json['page'] as int?,
      pageSize: json['pageSize'] as int?,
      status: json['status'] as String? ?? 'banned',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ip': ip,
      'page': page,
      'pageSize': pageSize,
      'status': status,
    };
  }

  @override
  List<Object?> get props => [ip, page, pageSize, status];
}

/// Fail2ban记录信息
class Fail2banRecord extends Equatable {
  final String? createdAt;
  final String? ip;
  final String? status;

  const Fail2banRecord({
    this.createdAt,
    this.ip,
    this.status,
  });

  factory Fail2banRecord.fromJson(Map<String, dynamic> json) {
    return Fail2banRecord(
      createdAt: json['createdAt'] as String?,
      ip: json['ip'] as String?,
      status: json['status'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'createdAt': createdAt,
      'ip': ip,
      'status': status,
    };
  }

  @override
  List<Object?> get props => [createdAt, ip, status];
}

/// FTP基础信息
class FtpBaseInfo extends Equatable {
  final String? baseDir;
  final String? status;
  final String? version;

  const FtpBaseInfo({
    this.baseDir,
    this.status,
    this.version,
  });

  factory FtpBaseInfo.fromJson(Map<String, dynamic> json) {
    return FtpBaseInfo(
      baseDir: json['baseDir'] as String?,
      status: json['status'] as String?,
      version: json['version'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'baseDir': baseDir,
      'status': status,
      'version': version,
    };
  }

  @override
  List<Object?> get props => [baseDir, status, version];
}

/// FTP创建请求
class FtpCreate extends Equatable {
  final String? baseDir;
  final String? password;
  final String? path;
  final String? user;

  const FtpCreate({
    this.baseDir,
    this.password,
    this.path,
    this.user,
  });

  factory FtpCreate.fromJson(Map<String, dynamic> json) {
    return FtpCreate(
      baseDir: json['baseDir'] as String?,
      password: json['password'] as String?,
      path: json['path'] as String?,
      user: json['user'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'baseDir': baseDir,
      'password': password,
      'path': path,
      'user': user,
    };
  }

  @override
  List<Object?> get props => [baseDir, password, path, user];
}

/// FTP更新请求
class FtpUpdate extends Equatable {
  final String? baseDir;
  final int? id;
  final String? password;
  final String? path;
  final String? user;

  const FtpUpdate({
    this.baseDir,
    this.id,
    this.password,
    this.path,
    this.user,
  });

  factory FtpUpdate.fromJson(Map<String, dynamic> json) {
    return FtpUpdate(
      baseDir: json['baseDir'] as String?,
      id: json['id'] as int?,
      password: json['password'] as String?,
      path: json['path'] as String?,
      user: json['user'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'baseDir': baseDir,
      'id': id,
      'password': password,
      'path': path,
      'user': user,
    };
  }

  @override
  List<Object?> get props => [baseDir, id, password, path, user];
}

/// FTP删除请求
class FtpDelete extends Equatable {
  final List<int>? ids;

  const FtpDelete({
    this.ids,
  });

  factory FtpDelete.fromJson(Map<String, dynamic> json) {
    return FtpDelete(
      ids: (json['ids'] as List<dynamic>?)?.map((e) => e as int).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ids': ids,
    };
  }

  @override
  List<Object?> get props => [ids];
}

/// FTP搜索请求
class FtpSearch extends Equatable {
  final String? info;
  final int? page;
  final int? pageSize;

  const FtpSearch({
    this.info,
    this.page,
    this.pageSize,
  });

  factory FtpSearch.fromJson(Map<String, dynamic> json) {
    return FtpSearch(
      info: json['info'] as String?,
      page: json['page'] as int?,
      pageSize: json['pageSize'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'info': info,
      'page': page,
      'pageSize': pageSize,
    };
  }

  @override
  List<Object?> get props => [info, page, pageSize];
}

/// FTP信息
class FtpInfo extends Equatable {
  final String? baseDir;
  final String? createdAt;
  final int? id;
  final String? path;
  final String? status;
  final String? user;

  const FtpInfo({
    this.baseDir,
    this.createdAt,
    this.id,
    this.path,
    this.status,
    this.user,
  });

  factory FtpInfo.fromJson(Map<String, dynamic> json) {
    return FtpInfo(
      baseDir: json['baseDir'] as String?,
      createdAt: json['createdAt'] as String?,
      id: json['id'] as int?,
      path: json['path'] as String?,
      status: json['status'] as String?,
      user: json['user'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'baseDir': baseDir,
      'createdAt': createdAt,
      'id': id,
      'path': path,
      'status': status,
      'user': user,
    };
  }

  @override
  List<Object?> get props => [baseDir, createdAt, id, path, status, user];
}

/// FTP日志搜索请求
class FtpLogSearch extends Equatable {
  final int? ftpId;
  final int? page;
  final int? pageSize;

  const FtpLogSearch({
    this.ftpId,
    this.page,
    this.pageSize,
  });

  factory FtpLogSearch.fromJson(Map<String, dynamic> json) {
    return FtpLogSearch(
      ftpId: json['ftpId'] as int?,
      page: json['page'] as int?,
      pageSize: json['pageSize'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ftpId': ftpId,
      'page': page,
      'pageSize': pageSize,
    };
  }

  @override
  List<Object?> get props => [ftpId, page, pageSize];
}

/// 系统清理请求项：对应上游 `dto.Clean`，一次清理传入数组。
class Clean extends Equatable {
  final String? treeType;
  final String? name;
  final int? size;

  const Clean({
    this.treeType,
    this.name,
    this.size,
  });

  factory Clean.fromJson(Map<String, dynamic> json) {
    return Clean(
      treeType: json['treeType'] as String?,
      name: json['name'] as String?,
      size: (json['size'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (treeType != null) 'treeType': treeType,
      if (name != null) 'name': name,
      if (size != null) 'size': size,
    };
  }

  @override
  List<Object?> get props => [treeType, name, size];
}

/// 系统清理树节点：对应上游 `dto.CleanTree`，`type` 即清理请求的 `treeType`。
class CleanTree extends Equatable {
  final String? id;
  final String? label;
  final List<CleanTree> children;
  final String? type;
  final String? name;
  final int size;
  final bool isCheck;
  final bool isRecommend;
  final bool canDelete;

  const CleanTree({
    this.id,
    this.label,
    this.children = const <CleanTree>[],
    this.type,
    this.name,
    this.size = 0,
    this.isCheck = false,
    this.isRecommend = false,
    this.canDelete = false,
  });

  factory CleanTree.fromJson(Map<String, dynamic> json) {
    return CleanTree(
      id: json['id'] as String?,
      label: json['label'] as String?,
      children: _cleanTreeList(json['children']),
      type: json['type'] as String?,
      name: json['name'] as String?,
      size: (json['size'] as num?)?.toInt() ?? 0,
      isCheck: json['isCheck'] == true,
      isRecommend: json['isRecommend'] == true,
      canDelete: json['canDelete'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      'children': children.map((e) => e.toJson()).toList(),
      if (type != null) 'type': type,
      if (name != null) 'name': name,
      'size': size,
      'isCheck': isCheck,
      'isRecommend': isRecommend,
      'canDelete': canDelete,
    };
  }

  @override
  List<Object?> get props => [
        id,
        label,
        children,
        type,
        name,
        size,
        isCheck,
        isRecommend,
        canDelete,
      ];
}

/// 系统扫描结果：对应上游 `dto.CleanData` 的六类清理树。
class CleanData extends Equatable {
  final List<CleanTree> systemClean;
  final List<CleanTree> backupClean;
  final List<CleanTree> uploadClean;
  final List<CleanTree> downloadClean;
  final List<CleanTree> systemLogClean;
  final List<CleanTree> containerClean;

  const CleanData({
    this.systemClean = const <CleanTree>[],
    this.backupClean = const <CleanTree>[],
    this.uploadClean = const <CleanTree>[],
    this.downloadClean = const <CleanTree>[],
    this.systemLogClean = const <CleanTree>[],
    this.containerClean = const <CleanTree>[],
  });

  factory CleanData.fromJson(Map<String, dynamic> json) {
    return CleanData(
      systemClean: _cleanTreeList(json['systemClean']),
      backupClean: _cleanTreeList(json['backupClean']),
      uploadClean: _cleanTreeList(json['uploadClean']),
      downloadClean: _cleanTreeList(json['downloadClean']),
      systemLogClean: _cleanTreeList(json['systemLogClean']),
      containerClean: _cleanTreeList(json['containerClean']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'systemClean': systemClean.map((e) => e.toJson()).toList(),
      'backupClean': backupClean.map((e) => e.toJson()).toList(),
      'uploadClean': uploadClean.map((e) => e.toJson()).toList(),
      'downloadClean': downloadClean.map((e) => e.toJson()).toList(),
      'systemLogClean': systemLogClean.map((e) => e.toJson()).toList(),
      'containerClean': containerClean.map((e) => e.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => [
        systemClean,
        backupClean,
        uploadClean,
        downloadClean,
        systemLogClean,
        containerClean,
      ];
}

List<CleanTree> _cleanTreeList(dynamic value) {
  if (value is! List) {
    return const <CleanTree>[];
  }
  return value
      .whereType<Map>()
      .map((entry) => CleanTree.fromJson(Map<String, dynamic>.from(entry)))
      .toList(growable: false);
}

/// 系统扫描请求
class Scan extends Equatable {
  final String? scanType;

  const Scan({
    this.scanType,
  });

  factory Scan.fromJson(Map<String, dynamic> json) {
    return Scan(
      scanType: json['scanType'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'scanType': scanType,
    };
  }

  @override
  List<Object?> get props => [scanType];
}
