class OllamaBindDomain {
  final int appInstallID;
  final String domain;
  final String? ipList;
  final int? sslID;
  final int? websiteID;

  OllamaBindDomain({
    required this.appInstallID,
    required this.domain,
    this.ipList,
    this.sslID,
    this.websiteID,
  });

  factory OllamaBindDomain.fromJson(Map<String, dynamic> json) {
    return OllamaBindDomain(
      appInstallID: json['appInstallID'] ?? 0,
      domain: json['domain'] ?? '',
      ipList: json['ipList'],
      sslID: json['sslID'],
      websiteID: json['websiteID'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'appInstallID': appInstallID,
      'domain': domain,
      if (ipList != null) 'ipList': ipList,
      if (sslID != null) 'sslID': sslID,
      if (websiteID != null) 'websiteID': websiteID,
    };
  }
}

class OllamaBindDomainReq {
  final int appInstallID;

  OllamaBindDomainReq({
    required this.appInstallID,
  });

  factory OllamaBindDomainReq.fromJson(Map<String, dynamic> json) {
    return OllamaBindDomainReq(
      appInstallID: json['appInstallID'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'appInstallID': appInstallID,
    };
  }
}

class OllamaBindDomainRes {
  final int? acmeAccountID;
  final List<String>? allowIPs;
  final String? connUrl;
  final String? domain;
  final int? sslID;
  final int? websiteID;

  OllamaBindDomainRes({
    this.acmeAccountID,
    this.allowIPs,
    this.connUrl,
    this.domain,
    this.sslID,
    this.websiteID,
  });

  factory OllamaBindDomainRes.fromJson(Map<String, dynamic> json) {
    return OllamaBindDomainRes(
      acmeAccountID: json['acmeAccountID'],
      allowIPs:
          json['allowIPs'] != null ? List<String>.from(json['allowIPs']) : null,
      connUrl: json['connUrl'],
      domain: json['domain'],
      sslID: json['sslID'],
      websiteID: json['websiteID'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (acmeAccountID != null) 'acmeAccountID': acmeAccountID,
      if (allowIPs != null) 'allowIPs': allowIPs,
      if (connUrl != null) 'connUrl': connUrl,
      if (domain != null) 'domain': domain,
      if (sslID != null) 'sslID': sslID,
      if (websiteID != null) 'websiteID': websiteID,
    };
  }
}

class OllamaModelName {
  final String name;
  final String? taskID;
  final String? description;

  OllamaModelName({
    required this.name,
    this.taskID,
    this.description,
  }) : assert(
          description == null || description.length <= 256,
          'description must be at most 256 characters',
        );

  factory OllamaModelName.fromJson(Map<String, dynamic> json) {
    return OllamaModelName(
      name: json['name'] ?? '',
      taskID: json['taskID'],
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    if (description != null && description!.length > 256) {
      throw ArgumentError('description must be at most 256 characters');
    }
    return {
      'name': name,
      if (taskID != null) 'taskID': taskID,
      if (description != null) 'description': description,
    };
  }
}

/// Ollama 模型描述更新请求（POST /ai/ollama/model/description）。
class OllamaModelDescriptionUpdateReq {
  final int id;
  final String description;

  const OllamaModelDescriptionUpdateReq({
    required this.id,
    required this.description,
  }) : assert(
          description.length <= 256,
          'description must be at most 256 characters',
        );

  factory OllamaModelDescriptionUpdateReq.fromJson(Map<String, dynamic> json) {
    return OllamaModelDescriptionUpdateReq(
      id: json['id'] as int? ?? 0,
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    if (description.length > 256) {
      throw ArgumentError('description must be at most 256 characters');
    }
    return {
      'id': id,
      'description': description,
    };
  }
}

class RoCEAddress {
  final String interfaceName;
  final String ip;

  const RoCEAddress({
    this.interfaceName = '',
    this.ip = '',
  });

  factory RoCEAddress.fromJson(Map<String, dynamic> json) {
    return RoCEAddress(
      interfaceName: json['interface'] as String? ?? '',
      ip: json['ip'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'interface': interfaceName,
      'ip': ip,
    };
  }
}

class ModelNUMANode {
  final int id;
  final String cpus;
  final bool memory;

  const ModelNUMANode({
    this.id = 0,
    this.cpus = '',
    this.memory = false,
  });

  factory ModelNUMANode.fromJson(Map<String, dynamic> json) {
    return ModelNUMANode(
      id: json['id'] as int? ?? 0,
      cpus: json['cpus'] as String? ?? '',
      memory: json['memory'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cpus': cpus,
      'memory': memory,
    };
  }
}

class ModelGPUDevice {
  final bool sharedMemory;
  final List<String> warnings;
  final int index;
  final String memoryUsed;
  final String memoryTotal;
  final String id;
  final String name;
  final String type;
  final String uuid;
  final bool available;
  final int? numaNode;

  const ModelGPUDevice({
    this.sharedMemory = false,
    this.warnings = const <String>[],
    this.index = 0,
    this.memoryUsed = '',
    this.memoryTotal = '',
    this.id = '',
    this.name = '',
    this.type = '',
    this.uuid = '',
    this.available = false,
    this.numaNode,
  });

  factory ModelGPUDevice.fromJson(Map<String, dynamic> json) {
    return ModelGPUDevice(
      sharedMemory: json['sharedMemory'] as bool? ?? false,
      warnings: (json['warnings'] as List<dynamic>?)
              ?.map((dynamic item) => item.toString())
              .toList() ??
          const <String>[],
      index: json['index'] as int? ?? 0,
      memoryUsed: json['memoryUsed'] as String? ?? '',
      memoryTotal: json['memoryTotal'] as String? ?? '',
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? '',
      uuid: json['uuid'] as String? ?? '',
      available: json['available'] as bool? ?? false,
      numaNode: json['numaNode'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (sharedMemory) 'sharedMemory': sharedMemory,
      if (warnings.isNotEmpty) 'warnings': warnings,
      'index': index,
      'memoryUsed': memoryUsed,
      'memoryTotal': memoryTotal,
      'id': id,
      'name': name,
      'type': type,
      if (uuid.isNotEmpty) 'uuid': uuid,
      'available': available,
      if (numaNode != null) 'numaNode': numaNode,
    };
  }
}

class ModelGPUDevices {
  final List<RoCEAddress> roceAddresses;
  final Map<String, List<String>> vendorWarnings;
  final List<ModelGPUDevice> devices;
  final List<String> warnings;
  final List<ModelNUMANode> numaNodes;

  const ModelGPUDevices({
    this.roceAddresses = const <RoCEAddress>[],
    this.vendorWarnings = const <String, List<String>>{},
    this.devices = const <ModelGPUDevice>[],
    this.warnings = const <String>[],
    this.numaNodes = const <ModelNUMANode>[],
  });

  factory ModelGPUDevices.fromJson(Map<String, dynamic> json) {
    final rawVendorWarnings = json['vendorWarnings'];
    final parsedVendorWarnings = <String, List<String>>{};
    if (rawVendorWarnings is Map) {
      rawVendorWarnings.forEach((key, value) {
        if (value is List) {
          parsedVendorWarnings[key.toString()] =
              value.map((dynamic item) => item.toString()).toList();
        }
      });
    }
    return ModelGPUDevices(
      roceAddresses: (json['roceAddresses'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) => RoCEAddress.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList() ??
          const <RoCEAddress>[],
      vendorWarnings: parsedVendorWarnings,
      devices: (json['devices'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) =>
                    ModelGPUDevice.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList() ??
          const <ModelGPUDevice>[],
      warnings: (json['warnings'] as List<dynamic>?)
              ?.map((dynamic item) => item.toString())
              .toList() ??
          const <String>[],
      numaNodes: (json['numaNodes'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) =>
                    ModelNUMANode.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList() ??
          const <ModelNUMANode>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (roceAddresses.isNotEmpty)
        'roceAddresses':
            roceAddresses.map((RoCEAddress item) => item.toJson()).toList(),
      if (vendorWarnings.isNotEmpty) 'vendorWarnings': vendorWarnings,
      'devices':
          devices.map((ModelGPUDevice item) => item.toJson()).toList(),
      'warnings': warnings,
      'numaNodes':
          numaNodes.map((ModelNUMANode item) => item.toJson()).toList(),
    };
  }
}

class GpuInfo {
  final String? fanSpeed;
  final String? gpuUtil;
  final int? index;
  final String? maxPowerLimit;
  final String? memTotal;
  final String? memUsed;
  final String? memoryUsage;
  final String? performanceState;
  final String? powerDraw;
  final String? powerUsage;
  final String? productName;
  final String? temperature;
  final bool? sharedMemory;
  final List<RoCEAddress> roceAddresses;
  final Map<String, List<String>> vendorWarnings;

  GpuInfo({
    this.fanSpeed,
    this.gpuUtil,
    this.index,
    this.maxPowerLimit,
    this.memTotal,
    this.memUsed,
    this.memoryUsage,
    this.performanceState,
    this.powerDraw,
    this.powerUsage,
    this.productName,
    this.temperature,
    this.sharedMemory,
    this.roceAddresses = const <RoCEAddress>[],
    this.vendorWarnings = const <String, List<String>>{},
  });

  factory GpuInfo.fromJson(Map<String, dynamic> json) {
    final rawVendorWarnings = json['vendorWarnings'];
    final parsedVendorWarnings = <String, List<String>>{};
    if (rawVendorWarnings is Map) {
      rawVendorWarnings.forEach((key, value) {
        if (value is List) {
          parsedVendorWarnings[key.toString()] =
              value.map((dynamic item) => item.toString()).toList();
        }
      });
    }
    return GpuInfo(
      fanSpeed: json['fanSpeed'],
      gpuUtil: json['gpuUtil'],
      index: json['index'],
      maxPowerLimit: json['maxPowerLimit'],
      memTotal: json['memTotal'],
      memUsed: json['memUsed'],
      memoryUsage: json['memoryUsage'],
      performanceState: json['performanceState'],
      powerDraw: json['powerDraw'],
      powerUsage: json['powerUsage'],
      productName: json['productName'],
      temperature: json['temperature'],
      sharedMemory: json['sharedMemory'] as bool?,
      roceAddresses: (json['roceAddresses'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) => RoCEAddress.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList() ??
          const <RoCEAddress>[],
      vendorWarnings: parsedVendorWarnings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (fanSpeed != null) 'fanSpeed': fanSpeed,
      if (gpuUtil != null) 'gpuUtil': gpuUtil,
      if (index != null) 'index': index,
      if (maxPowerLimit != null) 'maxPowerLimit': maxPowerLimit,
      if (memTotal != null) 'memTotal': memTotal,
      if (memUsed != null) 'memUsed': memUsed,
      if (memoryUsage != null) 'memoryUsage': memoryUsage,
      if (performanceState != null) 'performanceState': performanceState,
      if (powerDraw != null) 'powerDraw': powerDraw,
      if (powerUsage != null) 'powerUsage': powerUsage,
      if (productName != null) 'productName': productName,
      if (temperature != null) 'temperature': temperature,
      if (sharedMemory != null) 'sharedMemory': sharedMemory,
      if (roceAddresses.isNotEmpty)
        'roceAddresses':
            roceAddresses.map((RoCEAddress item) => item.toJson()).toList(),
      if (vendorWarnings.isNotEmpty) 'vendorWarnings': vendorWarnings,
    };
  }
}

class OllamaModel {
  final int? id;
  final String? name;
  final String? description;
  final String? size;
  final String? modified;

  OllamaModel({
    this.id,
    this.name,
    this.description,
    this.size,
    this.modified,
  });

  factory OllamaModel.fromJson(Map<String, dynamic> json) {
    return OllamaModel(
      id: json['id'] as int?,
      name: json['name'] as String?,
      description: json['description'] as String?,
      size: json['size'] as String?,
      modified: json['modified'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (size != null) 'size': size,
      if (modified != null) 'modified': modified,
    };
  }
}
