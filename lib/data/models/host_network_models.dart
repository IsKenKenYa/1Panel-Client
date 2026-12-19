import 'package:equatable/equatable.dart';

/// 主机网络持久化能力信息（1Panel v2.6.1 `dto.HostNetworkPersistence`）。
class HostNetworkPersistence extends Equatable {
  const HostNetworkPersistence({
    this.supported = false,
    this.os = '',
    this.reason = '',
  });

  final bool supported;
  final String os;
  final String reason;

  factory HostNetworkPersistence.fromJson(Map<String, dynamic> json) {
    return HostNetworkPersistence(
      supported: json['supported'] as bool? ?? false,
      os: json['os'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'supported': supported,
        'os': os,
        'reason': reason,
      };

  @override
  List<Object?> get props => <Object?>[supported, os, reason];
}

/// 主机网卡地址（1Panel v2.6.1 `dto.HostNetworkAddress`）。
class HostNetworkAddress extends Equatable {
  const HostNetworkAddress({
    this.editable = false,
    this.reason = '',
    required this.address,
    this.family = 'IPv4',
    this.scope = '',
    this.managed = false,
    this.applied = false,
  });

  final bool editable;
  final String reason;
  final String address;
  final String family;
  final String scope;
  final bool managed;
  final bool applied;

  factory HostNetworkAddress.fromJson(Map<String, dynamic> json) {
    return HostNetworkAddress(
      editable: json['editable'] as bool? ?? false,
      reason: json['reason'] as String? ?? '',
      address: json['address'] as String? ?? '',
      family: json['family'] as String? ?? 'IPv4',
      scope: json['scope'] as String? ?? '',
      managed: json['managed'] as bool? ?? false,
      applied: json['applied'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'editable': editable,
        'reason': reason,
        'address': address,
        'family': family,
        'scope': scope,
        'managed': managed,
        'applied': applied,
      };

  @override
  List<Object?> get props => <Object?>[
        editable,
        reason,
        address,
        family,
        scope,
        managed,
        applied,
      ];
}

/// 主机网卡信息（1Panel v2.6.1 `dto.HostNetworkInterface`）。
class HostNetworkInterface extends Equatable {
  const HostNetworkInterface({
    this.backend = '',
    this.reason = '',
    this.index = 0,
    required this.name,
    this.state = '',
    this.linkState = '',
    this.mac = '',
    this.mtu = 0,
    this.flags = const <String>[],
    this.addresses = const <HostNetworkAddress>[],
  });

  final String backend;
  final String reason;
  final int index;
  final String name;
  final String state;
  final String linkState;
  final String mac;
  final int mtu;
  final List<String> flags;
  final List<HostNetworkAddress> addresses;

  factory HostNetworkInterface.fromJson(Map<String, dynamic> json) {
    return HostNetworkInterface(
      backend: json['backend'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      index: json['index'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      state: json['state'] as String? ?? '',
      linkState: json['linkState'] as String? ?? '',
      mac: json['mac'] as String? ?? '',
      mtu: json['mtu'] as int? ?? 0,
      flags: (json['flags'] as List<dynamic>?)
              ?.map((dynamic item) => item.toString())
              .toList(growable: false) ??
          const <String>[],
      addresses: (json['addresses'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) => HostNetworkAddress.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false) ??
          const <HostNetworkAddress>[],
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'backend': backend,
        'reason': reason,
        'index': index,
        'name': name,
        'state': state,
        'linkState': linkState,
        'mac': mac,
        'mtu': mtu,
        'flags': flags,
        'addresses':
            addresses.map((HostNetworkAddress item) => item.toJson()).toList(),
      };

  @override
  List<Object?> get props => <Object?>[
        backend,
        reason,
        index,
        name,
        state,
        linkState,
        mac,
        mtu,
        flags,
        addresses,
      ];
}

/// 主机网卡地址变更请求（1Panel v2.6.1 `dto.HostNetworkAddressChange`）。
class HostNetworkAddressChange extends Equatable {
  const HostNetworkAddressChange({
    required this.interfaceName,
    required this.address,
    this.previousAddress = '',
    required this.confirmation,
  });

  final String interfaceName;
  final String address;
  final String previousAddress;
  final String confirmation;

  void validate() {
    if (interfaceName.trim().isEmpty || interfaceName.trim().length > 15) {
      throw ArgumentError('interface must be 1..15 characters');
    }
    if (address.trim().isEmpty) {
      throw ArgumentError('address (CIDR) is required');
    }
    if (confirmation.trim().isEmpty) {
      throw ArgumentError('confirmation is required');
    }
  }

  Map<String, dynamic> toJson() {
    validate();
    return <String, dynamic>{
      'interface': interfaceName.trim(),
      'address': address.trim(),
      if (previousAddress.isNotEmpty) 'previousAddress': previousAddress,
      'confirmation': confirmation.trim(),
    };
  }

  @override
  List<Object?> get props =>
      <Object?>[interfaceName, address, previousAddress, confirmation];
}

/// 路由下一跳（1Panel v2.6.1 `dto.HostNetworkRouteNextHop`）。
class HostNetworkRouteNextHop extends Equatable {
  const HostNetworkRouteNextHop({
    this.gateway = '',
    this.interfaceName = '',
    this.weight = 0,
  });

  final String gateway;
  final String interfaceName;
  final int weight;

  factory HostNetworkRouteNextHop.fromJson(Map<String, dynamic> json) {
    return HostNetworkRouteNextHop(
      gateway: json['gateway'] as String? ?? '',
      interfaceName: json['interface'] as String? ?? '',
      weight: json['weight'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'gateway': gateway,
        'interface': interfaceName,
        'weight': weight,
      };

  @override
  List<Object?> get props => <Object?>[gateway, interfaceName, weight];
}

/// 主机路由条目（1Panel v2.6.1 `dto.HostNetworkRoute`）。
class HostNetworkRoute extends Equatable {
  const HostNetworkRoute({
    this.editable = false,
    this.reason = '',
    this.source = '',
    required this.destination,
    this.gateway = '',
    this.interfaceName = '',
    this.metric = 0,
    this.table = '',
    this.protocol = '',
    this.scope = '',
    this.family = 'IPv4',
    this.readOnly = false,
    this.nextHops = const <HostNetworkRouteNextHop>[],
    this.managed = false,
    this.applied = false,
  });

  final bool editable;
  final String reason;
  final String source;
  final String destination;
  final String gateway;
  final String interfaceName;
  final int metric;
  final String table;
  final String protocol;
  final String scope;
  final String family;
  final bool readOnly;
  final List<HostNetworkRouteNextHop> nextHops;
  final bool managed;
  final bool applied;

  void validate() {
    if (destination.trim().isEmpty) {
      throw ArgumentError('destination is required');
    }
    if (family != 'IPv4' && family != 'IPv6') {
      throw ArgumentError('family must be IPv4 or IPv6');
    }
    if (interfaceName.length > 15) {
      throw ArgumentError('interface must be at most 15 characters');
    }
  }

  factory HostNetworkRoute.fromJson(Map<String, dynamic> json) {
    return HostNetworkRoute(
      editable: json['editable'] as bool? ?? false,
      reason: json['reason'] as String? ?? '',
      source: json['source'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      gateway: json['gateway'] as String? ?? '',
      interfaceName: json['interface'] as String? ?? '',
      metric: json['metric'] as int? ?? 0,
      table: json['table'] as String? ?? '',
      protocol: json['protocol'] as String? ?? '',
      scope: json['scope'] as String? ?? '',
      family: json['family'] as String? ?? 'IPv4',
      readOnly: json['readOnly'] as bool? ?? false,
      nextHops: (json['nextHops'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) => HostNetworkRouteNextHop.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false) ??
          const <HostNetworkRouteNextHop>[],
      managed: json['managed'] as bool? ?? false,
      applied: json['applied'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'editable': editable,
        'reason': reason,
        'source': source,
        'destination': destination,
        if (gateway.isNotEmpty) 'gateway': gateway,
        if (interfaceName.isNotEmpty) 'interface': interfaceName,
        'metric': metric,
        'table': table,
        'protocol': protocol,
        'scope': scope,
        'family': family,
        'readOnly': readOnly,
        if (nextHops.isNotEmpty)
          'nextHops': nextHops
              .map((HostNetworkRouteNextHop item) => item.toJson())
              .toList(),
        'managed': managed,
        'applied': applied,
      };

  @override
  List<Object?> get props => <Object?>[
        editable,
        reason,
        source,
        destination,
        gateway,
        interfaceName,
        metric,
        table,
        protocol,
        scope,
        family,
        readOnly,
        nextHops,
        managed,
        applied,
      ];
}

/// 主机路由变更请求（1Panel v2.6.1 `dto.HostNetworkRouteChange`）。
class HostNetworkRouteChange extends Equatable {
  const HostNetworkRouteChange({
    required this.route,
    this.previous,
    required this.confirmation,
  });

  final HostNetworkRoute route;
  final HostNetworkRoute? previous;
  final String confirmation;

  void validate() {
    route.validate();
    if (confirmation.trim().isEmpty) {
      throw ArgumentError('confirmation is required');
    }
  }

  Map<String, dynamic> toJson() {
    validate();
    return <String, dynamic>{
      'editable': route.editable,
      'reason': route.reason,
      'source': route.source,
      'destination': route.destination,
      if (route.gateway.isNotEmpty) 'gateway': route.gateway,
      if (route.interfaceName.isNotEmpty) 'interface': route.interfaceName,
      'metric': route.metric,
      'table': route.table,
      'protocol': route.protocol,
      'scope': route.scope,
      'family': route.family,
      'readOnly': route.readOnly,
      if (route.nextHops.isNotEmpty)
        'nextHops': route.nextHops
            .map((HostNetworkRouteNextHop item) => item.toJson())
            .toList(),
      'managed': route.managed,
      'applied': route.applied,
      if (previous != null) 'previous': previous!.toJson(),
      'confirmation': confirmation.trim(),
    };
  }

  @override
  List<Object?> get props => <Object?>[route, previous, confirmation];
}

/// 批量路由连通性检查请求（最多 16 条，匹配 Go `min=1,max=16`）。
class HostNetworkRouteBatchCheck extends Equatable {
  const HostNetworkRouteBatchCheck({required this.routes});

  static const int maxBatchSize = 16;

  final List<HostNetworkRoute> routes;

  void validate() {
    if (routes.isEmpty || routes.length > maxBatchSize) {
      throw ArgumentError('routes must contain between 1 and $maxBatchSize items');
    }
    for (final route in routes) {
      route.validate();
    }
  }

  Map<String, dynamic> toJson() {
    validate();
    return <String, dynamic>{
      'routes':
          routes.map((HostNetworkRoute item) => item.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => <Object?>[routes];
}

/// 路由可达性检查结果（1Panel v2.6.1 `dto.HostNetworkRouteCheck`）。
class HostNetworkRouteCheck extends Equatable {
  const HostNetworkRouteCheck({
    this.skipped = false,
    this.failed = false,
    this.reachable = false,
    this.message = '',
  });

  final bool skipped;
  final bool failed;
  final bool reachable;
  final String message;

  factory HostNetworkRouteCheck.fromJson(Map<String, dynamic> json) {
    return HostNetworkRouteCheck(
      skipped: json['skipped'] as bool? ?? false,
      failed: json['failed'] as bool? ?? false,
      reachable: json['reachable'] as bool? ?? false,
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (skipped) 'skipped': skipped,
        if (failed) 'failed': failed,
        'reachable': reachable,
        'message': message,
      };

  @override
  List<Object?> get props => <Object?>[skipped, failed, reachable, message];
}

/// 主机网络总览响应（1Panel v2.6.1 `dto.HostNetworkOverview`）。
class HostNetworkOverview extends Equatable {
  const HostNetworkOverview({
    this.persistence = const HostNetworkPersistence(),
    this.interfaces = const <HostNetworkInterface>[],
    this.routes = const <HostNetworkRoute>[],
  });

  final HostNetworkPersistence persistence;
  final List<HostNetworkInterface> interfaces;
  final List<HostNetworkRoute> routes;

  factory HostNetworkOverview.fromJson(Map<String, dynamic> json) {
    final rawPersistence = json['persistence'];
    return HostNetworkOverview(
      persistence: rawPersistence is Map
          ? HostNetworkPersistence.fromJson(
              Map<String, dynamic>.from(rawPersistence),
            )
          : const HostNetworkPersistence(),
      interfaces: (json['interfaces'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) => HostNetworkInterface.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false) ??
          const <HostNetworkInterface>[],
      routes: (json['routes'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (item) => HostNetworkRoute.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false) ??
          const <HostNetworkRoute>[],
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'persistence': persistence.toJson(),
        'interfaces': interfaces
            .map((HostNetworkInterface item) => item.toJson())
            .toList(),
        'routes':
            routes.map((HostNetworkRoute item) => item.toJson()).toList(),
      };

  @override
  List<Object?> get props => <Object?>[persistence, interfaces, routes];
}
