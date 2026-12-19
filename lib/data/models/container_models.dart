import 'package:equatable/equatable.dart';

export 'package:onepanel_client/data/models/container_compose_models.dart';
export 'package:onepanel_client/data/models/container_image_models.dart';
export 'package:onepanel_client/data/models/container_docker_models.dart';

/// 容器操作模型
class ContainerOperate extends Equatable {
  final bool? autoRemove;
  final List<String>? cmd;
  final String? containerID;
  final int? cpuShares;
  final List<String>? dns;
  final String? domainName;
  final List<String>? entrypoint;
  final List<String>? env;
  final List<PortHelper>? exposedPorts;
  final bool? forcePull;
  final String? hostname;
  final String image;
  final String? ipv4;
  final String? ipv6;
  final List<String>? labels;
  final String? macAddr;
  final int? memory;
  final String name;
  final int? nanoCPUs;
  final String? network;
  final bool? openStdin;
  final bool? privileged;
  final bool? publishAllPorts;
  final String? restartPolicy;
  final String? taskID;
  final bool? tty;
  final String? user;
  final List<VolumeHelper>? volumes;
  final String? workingDir;

  /// 上游表单里本模型尚未显式建模的字段。
  ///
  /// 原生容器的创建与编辑表单会带上一些客户端没有单独定义的可选项，透传这些字段
  /// 可以避免「读出来再提交」时丢字段。已知字段仍以本模型的值为准。
  final Map<String, dynamic> extra;

  const ContainerOperate({
    this.autoRemove,
    this.cmd,
    this.containerID,
    this.cpuShares,
    this.dns,
    this.domainName,
    this.entrypoint,
    this.env,
    this.exposedPorts,
    this.forcePull,
    this.hostname,
    required this.image,
    this.ipv4,
    this.ipv6,
    this.labels,
    this.macAddr,
    this.memory,
    required this.name,
    this.nanoCPUs,
    this.network,
    this.openStdin,
    this.privileged,
    this.publishAllPorts,
    this.restartPolicy,
    this.taskID,
    this.tty,
    this.user,
    this.volumes,
    this.workingDir,
    this.extra = const <String, dynamic>{},
  });

  factory ContainerOperate.fromJson(Map<String, dynamic> json) {
    final extra = <String, dynamic>{
      for (final entry in json.entries)
        if (!_knownKeys.contains(entry.key)) entry.key: entry.value,
    };
    return ContainerOperate(
      autoRemove: json['autoRemove'] as bool?,
      cmd: (json['cmd'] as List?)?.cast<String>(),
      containerID: json['containerID'] as String?,
      cpuShares: json['cpuShares'] as int?,
      dns: (json['dns'] as List?)?.cast<String>(),
      domainName: json['domainName'] as String?,
      entrypoint: (json['entrypoint'] as List?)?.cast<String>(),
      env: (json['env'] as List?)?.cast<String>(),
      exposedPorts: (json['exposedPorts'] as List?)
          ?.map((item) => PortHelper.fromJson(item as Map<String, dynamic>))
          .toList(),
      forcePull: json['forcePull'] as bool?,
      hostname: json['hostname'] as String?,
      image: json['image'] as String,
      ipv4: json['ipv4'] as String?,
      ipv6: json['ipv6'] as String?,
      labels: (json['labels'] as List?)?.cast<String>(),
      macAddr: json['macAddr'] as String?,
      memory: json['memory'] as int?,
      name: json['name'] as String,
      nanoCPUs: json['nanoCPUs'] as int?,
      network: json['network'] as String?,
      openStdin: json['openStdin'] as bool?,
      privileged: json['privileged'] as bool?,
      publishAllPorts: json['publishAllPorts'] as bool?,
      restartPolicy: json['restartPolicy'] as String?,
      taskID: json['taskID'] as String?,
      tty: json['tty'] as bool?,
      user: json['user'] as String?,
      volumes: (json['volumes'] as List?)
          ?.map((item) => VolumeHelper.fromJson(item as Map<String, dynamic>))
          .toList(),
      workingDir: json['workingDir'] as String?,
      extra: extra,
    );
  }

  static const Set<String> _knownKeys = <String>{
    'autoRemove',
    'cmd',
    'containerID',
    'cpuShares',
    'dns',
    'domainName',
    'entrypoint',
    'env',
    'exposedPorts',
    'forcePull',
    'hostname',
    'image',
    'ipv4',
    'ipv6',
    'labels',
    'macAddr',
    'memory',
    'name',
    'nanoCPUs',
    'network',
    'openStdin',
    'privileged',
    'publishAllPorts',
    'restartPolicy',
    'taskID',
    'tty',
    'user',
    'volumes',
    'workingDir',
  };

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      ...extra,
      'autoRemove': autoRemove,
      'cmd': cmd,
      'containerID': containerID,
      'cpuShares': cpuShares,
      'dns': dns,
      'domainName': domainName,
      'entrypoint': entrypoint,
      'env': env,
      'exposedPorts': exposedPorts?.map((item) => item.toJson()).toList(),
      'forcePull': forcePull,
      'hostname': hostname,
      'image': image,
      'ipv4': ipv4,
      'ipv6': ipv6,
      'labels': labels,
      'macAddr': macAddr,
      'memory': memory,
      'name': name,
      'nanoCPUs': nanoCPUs,
      'network': network,
      'openStdin': openStdin,
      'privileged': privileged,
      'publishAllPorts': publishAllPorts,
      'restartPolicy': restartPolicy,
      'taskID': taskID,
      'tty': tty,
      'user': user,
      'volumes': volumes?.map((item) => item.toJson()).toList(),
      'workingDir': workingDir,
    };
  }

  @override
  List<Object?> get props => [
        autoRemove,
        cmd,
        containerID,
        cpuShares,
        dns,
        domainName,
        entrypoint,
        env,
        exposedPorts,
        forcePull,
        hostname,
        image,
        ipv4,
        ipv6,
        labels,
        macAddr,
        memory,
        name,
        nanoCPUs,
        network,
        openStdin,
        privileged,
        publishAllPorts,
        restartPolicy,
        taskID,
        tty,
        user,
        volumes,
        workingDir,
      ];
}

/// 容器批量操作模型
class ContainerOperation extends Equatable {
  final List<String> names;
  final String operation;
  final String? taskID;

  const ContainerOperation({
    required this.names,
    required this.operation,
    this.taskID,
  });

  factory ContainerOperation.fromJson(Map<String, dynamic> json) {
    return ContainerOperation(
      names: (json['names'] as List?)?.cast<String>() ?? [],
      operation: json['operation'] as String,
      taskID: json['taskID'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'names': names,
      'operation': operation,
      if (taskID != null) 'taskID': taskID,
    };
  }

  @override
  List<Object?> get props => [names, operation, taskID];
}

/// 容器统计信息模型
class ContainerStats extends Equatable {
  final num cache;
  final double cpuPercent;
  final num ioRead;
  final num ioWrite;
  final num memory;
  final num networkRX;
  final num networkTX;
  final String? shotTime;

  const ContainerStats({
    required this.cache,
    required this.cpuPercent,
    required this.ioRead,
    required this.ioWrite,
    required this.memory,
    required this.networkRX,
    required this.networkTX,
    this.shotTime,
  });

  factory ContainerStats.fromJson(Map<String, dynamic> json) {
    return ContainerStats(
      cache: json['cache'] as num? ?? 0,
      cpuPercent: (json['cpuPercent'] as num?)?.toDouble() ?? 0.0,
      ioRead: json['ioRead'] as num? ?? 0,
      ioWrite: json['ioWrite'] as num? ?? 0,
      memory: json['memory'] as num? ?? 0,
      networkRX: json['networkRX'] as num? ?? 0,
      networkTX: json['networkTX'] as num? ?? 0,
      shotTime: json['shotTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cache': cache,
      'cpuPercent': cpuPercent,
      'ioRead': ioRead,
      'ioWrite': ioWrite,
      'memory': memory,
      'networkRX': networkRX,
      'networkTX': networkTX,
      'shotTime': shotTime,
    };
  }

  @override
  List<Object?> get props => [
        cache,
        cpuPercent,
        ioRead,
        ioWrite,
        memory,
        networkRX,
        networkTX,
        shotTime,
      ];
}

/// 容器列表统计信息模型
class ContainerListStats extends Equatable {
  final String containerID;
  final double cpuPercent;
  final int cpuTotalUsage;
  final int memoryCache;
  final int memoryLimit;
  final double memoryPercent;
  final int memoryUsage;
  final int percpuUsage;
  final int systemUsage;

  const ContainerListStats({
    required this.containerID,
    required this.cpuPercent,
    required this.cpuTotalUsage,
    required this.memoryCache,
    required this.memoryLimit,
    required this.memoryPercent,
    required this.memoryUsage,
    required this.percpuUsage,
    required this.systemUsage,
  });

  factory ContainerListStats.fromJson(Map<String, dynamic> json) {
    // Docker stats 的数值字段可能以 double 返回（如 cpuTotalUsage 纳秒计数）。
    int intOf(String key) => (json[key] as num?)?.toInt() ?? 0;
    return ContainerListStats(
      containerID: json['containerID'] as String,
      cpuPercent: (json['cpuPercent'] as num?)?.toDouble() ?? 0.0,
      cpuTotalUsage: intOf('cpuTotalUsage'),
      memoryCache: intOf('memoryCache'),
      memoryLimit: intOf('memoryLimit'),
      memoryPercent: (json['memoryPercent'] as num?)?.toDouble() ?? 0.0,
      memoryUsage: intOf('memoryUsage'),
      percpuUsage: intOf('percpuUsage'),
      systemUsage: intOf('systemUsage'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'containerID': containerID,
      'cpuPercent': cpuPercent,
      'cpuTotalUsage': cpuTotalUsage,
      'memoryCache': memoryCache,
      'memoryLimit': memoryLimit,
      'memoryPercent': memoryPercent,
      'memoryUsage': memoryUsage,
      'percpuUsage': percpuUsage,
      'systemUsage': systemUsage,
    };
  }

  @override
  List<Object?> get props => [
        containerID,
        cpuPercent,
        cpuTotalUsage,
        memoryCache,
        memoryLimit,
        memoryPercent,
        memoryUsage,
        percpuUsage,
        systemUsage,
      ];
}

/// 容器状态统计模型
class ContainerStatus extends Equatable {
  final int all;
  final int composeCount;
  final int composeTemplateCount;
  final int containerCount;
  final int created;
  final int dead;
  final int exited;
  final int imageCount;
  final int imageSize;
  final int networkCount;
  final int paused;
  final int removing;
  final int repoCount;
  final int restarting;
  final int running;
  final int volumeCount;

  const ContainerStatus({
    required this.all,
    required this.composeCount,
    required this.composeTemplateCount,
    required this.containerCount,
    required this.created,
    required this.dead,
    required this.exited,
    required this.imageCount,
    required this.imageSize,
    required this.networkCount,
    required this.paused,
    required this.removing,
    required this.repoCount,
    required this.restarting,
    required this.running,
    required this.volumeCount,
  });

  factory ContainerStatus.fromJson(Map<String, dynamic> json) {
    final created = json['created'] as int? ?? 0;
    final dead = json['dead'] as int? ?? 0;
    final exited = json['exited'] as int? ?? 0;
    final paused = json['paused'] as int? ?? 0;
    final removing = json['removing'] as int? ?? 0;
    final restarting = json['restarting'] as int? ?? 0;
    final running = json['running'] as int? ?? 0;
    return ContainerStatus(
      all: json['all'] as int? ??
          (created + dead + exited + paused + removing + restarting + running),
      composeCount: json['composeCount'] as int? ?? 0,
      composeTemplateCount: json['composeTemplateCount'] as int? ?? 0,
      containerCount: json['containerCount'] as int? ?? 0,
      created: created,
      dead: dead,
      exited: exited,
      imageCount: json['imageCount'] as int? ?? 0,
      imageSize: json['imageSize'] as int? ?? 0,
      networkCount: json['networkCount'] as int? ?? 0,
      paused: paused,
      removing: removing,
      repoCount: json['repoCount'] as int? ?? 0,
      restarting: restarting,
      running: running,
      volumeCount: json['volumeCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'all': all,
      'composeCount': composeCount,
      'composeTemplateCount': composeTemplateCount,
      'containerCount': containerCount,
      'created': created,
      'dead': dead,
      'exited': exited,
      'imageCount': imageCount,
      'imageSize': imageSize,
      'networkCount': networkCount,
      'paused': paused,
      'removing': removing,
      'repoCount': repoCount,
      'restarting': restarting,
      'running': running,
      'volumeCount': volumeCount,
    };
  }

  @override
  List<Object?> get props => [
        all,
        composeCount,
        composeTemplateCount,
        containerCount,
        created,
        dead,
        exited,
        imageCount,
        imageSize,
        networkCount,
        paused,
        removing,
        repoCount,
        restarting,
        running,
        volumeCount,
      ];
}

/// 端口配置模型
class PortHelper extends Equatable {
  final String containerPort;
  final String? hostIP;
  final String? hostPort;
  final String protocol;

  const PortHelper({
    required this.containerPort,
    this.hostIP,
    this.hostPort,
    this.protocol = 'tcp',
  });

  factory PortHelper.fromJson(Map<String, dynamic> json) {
    return PortHelper(
      containerPort: json['containerPort'] as String,
      hostIP: json['hostIP'] as String?,
      hostPort: json['hostPort'] as String?,
      protocol: json['protocol'] as String? ?? 'tcp',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'containerPort': containerPort,
      'hostIP': hostIP,
      'hostPort': hostPort,
      'protocol': protocol,
    };
  }

  @override
  List<Object?> get props => [containerPort, hostIP, hostPort, protocol];
}

/// 卷配置模型
class VolumeHelper extends Equatable {
  final String containerDir;
  final String mode;
  final String sourceDir;
  final String type;

  const VolumeHelper({
    required this.containerDir,
    this.mode = 'rw',
    required this.sourceDir,
    this.type = 'bind',
  });

  factory VolumeHelper.fromJson(Map<String, dynamic> json) {
    return VolumeHelper(
      containerDir: json['containerDir'] as String,
      mode: json['mode'] as String? ?? 'rw',
      sourceDir: json['sourceDir'] as String,
      type: json['type'] as String? ?? 'bind',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'containerDir': containerDir,
      'mode': mode,
      'sourceDir': sourceDir,
      'type': type,
    };
  }

  @override
  List<Object?> get props => [containerDir, mode, sourceDir, type];
}

/// 容器分页查询模型
class PageContainer extends Equatable {
  final bool? excludeAppStore;
  final String? filters;
  final String? name;
  final String order;
  final String orderBy;
  final int page;
  final int pageSize;
  final String? state;

  const PageContainer({
    this.excludeAppStore,
    this.filters,
    this.name,
    this.order = 'descending',
    this.orderBy = 'createdAt',
    this.page = 1,
    this.pageSize = 10,
    this.state = 'all',
  });

  factory PageContainer.fromJson(Map<String, dynamic> json) {
    return PageContainer(
      excludeAppStore: json['excludeAppStore'] as bool?,
      filters: json['filters'] as String?,
      name: json['name'] as String?,
      order: json['order'] as String? ?? 'descending',
      orderBy: json['orderBy'] as String? ?? 'createdAt',
      page: json['page'] as int? ?? 1,
      pageSize: json['pageSize'] as int? ?? 10,
      state: json['state'] as String? ?? 'all',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (excludeAppStore != null) 'excludeAppStore': excludeAppStore,
      if (filters != null) 'filters': filters,
      if (name != null) 'name': name,
      'order': order,
      'orderBy': orderBy,
      'page': page,
      'pageSize': pageSize,
      'state': state ?? 'all',
    };
  }

  @override
  List<Object?> get props => [
        excludeAppStore,
        filters,
        name,
        order,
        orderBy,
        page,
        pageSize,
        state,
      ];
}

/// Alias for backward compatibility with older code paths
typedef Container = ContainerInfo;

/// 容器信息模型
class ContainerInfo extends Equatable {
  final String id;
  final String name;
  final String image;
  final String status;
  final String state;
  final List<String>? ports;
  final String? createTime;
  final String? ipAddress;
  final String? network;
  final String? cpuUsage;
  final String? memoryUsage;
  final List<String>? labels;
  final List<PortHelper>? portBindings;
  final List<VolumeHelper>? volumeBindings;
  final bool isFromApp;
  final bool isFromCompose;
  final String? checkStatus;
  final String? sourceImage;

  const ContainerInfo({
    required this.id,
    required this.name,
    required this.image,
    required this.status,
    required this.state,
    this.ports,
    this.createTime,
    this.ipAddress,
    this.network,
    this.cpuUsage,
    this.memoryUsage,
    this.labels,
    this.portBindings,
    this.volumeBindings,
    this.isFromApp = false,
    this.isFromCompose = false,
    this.checkStatus,
    this.sourceImage,
  });

  factory ContainerInfo.fromJson(Map<String, dynamic> json) {
    return ContainerInfo(
      // API uses different field names across endpoints (id vs containerID, etc.)
      id: (json['id'] ?? json['containerID']) as String? ?? '',
      name: json['name'] as String? ?? '',
      image: (json['image'] ?? json['imageName']) as String? ?? '',
      status: (json['status'] ?? json['runTime']) as String? ?? '',
      state: json['state'] as String? ?? '',
      ports: (json['ports'] is List)
          ? (json['ports'] as List).cast<String>()
          : null,
      createTime: json['createTime'] as String?,
      ipAddress: json['ipAddress'] as String?,
      // API returns network as List in some endpoints, String in others
      network: (json['network'] is List)
          ? (json['network'] as List).join(', ')
          : json['network'] as String?,
      cpuUsage: json['cpuUsage'] as String?,
      memoryUsage: json['memoryUsage'] as String?,
      labels: (json['labels'] as List?)?.cast<String>(),
      portBindings: (json['portBindings'] as List?)
          ?.map((item) => PortHelper.fromJson(item as Map<String, dynamic>))
          .toList(),
      volumeBindings: (json['volumeBindings'] as List?)
          ?.map((item) => VolumeHelper.fromJson(item as Map<String, dynamic>))
          .toList(),
      isFromApp: json['isFromApp'] as bool? ?? false,
      isFromCompose: json['isFromCompose'] as bool? ?? false,
      checkStatus: json['checkStatus'] as String?,
      sourceImage: json['sourceImage'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'status': status,
      'state': state,
      'ports': ports,
      'createTime': createTime,
      'ipAddress': ipAddress,
      'network': network,
      'cpuUsage': cpuUsage,
      'memoryUsage': memoryUsage,
      'labels': labels,
      'portBindings': portBindings?.map((item) => item.toJson()).toList(),
      'volumeBindings': volumeBindings?.map((item) => item.toJson()).toList(),
      'isFromApp': isFromApp,
      'isFromCompose': isFromCompose,
      if (checkStatus != null) 'checkStatus': checkStatus,
      if (sourceImage != null) 'sourceImage': sourceImage,
    };
  }

  @override
  List<Object?> get props => [
        id,
        name,
        image,
        status,
        state,
        ports,
        createTime,
        ipAddress,
        network,
        cpuUsage,
        memoryUsage,
        labels,
        portBindings,
        volumeBindings,
        isFromApp,
        isFromCompose,
        checkStatus,
        sourceImage,
      ];
}

/// 容器提交模型
class ContainerCommit extends Equatable {
  final String? author;
  final String? comment;
  final String containerID;
  final String containerName;
  final String newImageName;
  final bool? pause;
  final String? taskID;

  const ContainerCommit({
    this.author,
    this.comment,
    required this.containerID,
    required this.containerName,
    required this.newImageName,
    this.pause,
    this.taskID,
  });

  factory ContainerCommit.fromJson(Map<String, dynamic> json) {
    return ContainerCommit(
      author: json['author'] as String?,
      comment: json['comment'] as String?,
      containerID: json['containerID'] as String,
      containerName: json['containerName'] as String,
      newImageName: json['newImageName'] as String,
      pause: json['pause'] as bool?,
      taskID: json['taskID'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'author': author,
      'comment': comment,
      'containerID': containerID,
      'containerName': containerName,
      'newImageName': newImageName,
      'pause': pause,
      if (taskID != null) 'taskID': taskID,
    };
  }

  @override
  List<Object?> get props =>
      [author, comment, containerID, containerName, newImageName, pause, taskID];
}

/// 容器清理模型
class ContainerPrune extends Equatable {
  final String pruneType;
  final bool? withTagAll;
  final String? taskID;

  const ContainerPrune({
    required this.pruneType,
    this.withTagAll,
    this.taskID,
  });

  factory ContainerPrune.fromJson(Map<String, dynamic> json) {
    return ContainerPrune(
      pruneType: json['pruneType'] as String,
      withTagAll: json['withTagAll'] as bool?,
      taskID: json['taskID'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pruneType': pruneType,
      'withTagAll': withTagAll,
      if (taskID != null) 'taskID': taskID,
    };
  }

  @override
  List<Object?> get props => [pruneType, withTagAll, taskID];
}

/// 容器升级模型
class ContainerUpgrade extends Equatable {
  final bool? forcePull;
  final String image;
  final List<String> names;
  final String? taskID;

  const ContainerUpgrade({
    this.forcePull,
    required this.image,
    required this.names,
    this.taskID,
  });

  factory ContainerUpgrade.fromJson(Map<String, dynamic> json) {
    // API returns 'names' as List for batch ops, 'name' as String for single container
    final rawNames = json['names'];
    final parsedNames = rawNames is List
        ? rawNames.map((item) => item.toString()).toList()
        : <String>[];
    if (parsedNames.isEmpty && json['name'] != null) {
      parsedNames.add(json['name'].toString());
    }

    return ContainerUpgrade(
      forcePull: json['forcePull'] as bool?,
      image: json['image'] as String,
      names: parsedNames,
      taskID: json['taskID'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'forcePull': forcePull,
      'image': image,
      'names': names,
      'taskID': taskID,
    };
  }

  @override
  List<Object?> get props => [forcePull, image, names, taskID];
}

/// 容器重命名模型
class ContainerRename extends Equatable {
  final String name;
  final String newName;

  const ContainerRename({
    required this.name,
    required this.newName,
  });

  factory ContainerRename.fromJson(Map<String, dynamic> json) {
    return ContainerRename(
      name: json['name'] as String,
      newName: json['newName'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'newName': newName,
    };
  }

  @override
  List<Object?> get props => [name, newName];
}

/// 容器操作类型枚举
enum ContainerOperationType {
  up('up', '启动'),
  start('start', '开始'),
  stop('stop', '停止'),
  restart('restart', '重启'),
  kill('kill', '强制停止'),
  pause('pause', '暂停'),
  unpause('unpause', '恢复'),
  remove('remove', '删除');

  const ContainerOperationType(this.value, this.displayName);

  final String value;
  final String displayName;

  static ContainerOperationType fromString(String value) {
    return ContainerOperationType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => ContainerOperationType.start,
    );
  }
}

/// 容器状态枚举
enum ContainerState {
  all('all', '全部'),
  created('created', '已创建'),
  running('running', '运行中'),
  paused('paused', '已暂停'),
  restarting('restarting', '重启中'),
  removing('removing', '删除中'),
  exited('exited', '已退出'),
  dead('dead', '死亡状态');

  const ContainerState(this.value, this.displayName);

  final String value;
  final String displayName;

  static ContainerState fromString(String value) {
    return ContainerState.values.firstWhere(
      (state) => state.value == value,
      orElse: () => ContainerState.all,
    );
  }
}

/// 容器清理类型枚举
enum ContainerPruneType {
  container('container', '容器'),
  image('image', '镜像'),
  volume('volume', '卷'),
  network('network', '网络'),
  buildcache('buildcache', '构建缓存');

  const ContainerPruneType(this.value, this.displayName);

  final String value;
  final String displayName;

  static ContainerPruneType fromString(String value) {
    return ContainerPruneType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => ContainerPruneType.container,
    );
  }
}

/// Container Compose 模型

/// 容器命令创建模型
/// 容器检查请求模型
class InspectReq extends Equatable {
  final String id;
  final String type;

  /// 查看 Compose 项目内容时带上项目路径，上游请求体的 `detail` 字段。
  final String? detail;

  const InspectReq({
    required this.id,
    required this.type,
    this.detail,
  });

  factory InspectReq.fromJson(Map<String, dynamic> json) {
    return InspectReq(
      id: json['id'] as String,
      type: json['type'] as String,
      detail: json['detail'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      if (detail != null) 'detail': detail,
    };
  }

  @override
  List<Object?> get props => [id, type, detail];
}

/// 镜像构建模型
