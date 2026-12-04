import 'package:equatable/equatable.dart';

class WebsiteConfig extends Equatable {
  final int? id;
  final int? websiteId;
  final String? configType;
  final String? content;
  final String? createTime;
  final String? updateTime;

  const WebsiteConfig({
    this.id,
    this.websiteId,
    this.configType,
    this.content,
    this.createTime,
    this.updateTime,
  });

  factory WebsiteConfig.fromJson(Map<String, dynamic> json) {
    return WebsiteConfig(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as int?,
      configType: json['configType'] as String?,
      content: json['content'] as String?,
      createTime: json['createTime'] as String?,
      updateTime: json['updateTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'configType': configType,
      'content': content,
      'createTime': createTime,
      'updateTime': updateTime,
    };
  }

  @override
  List<Object?> get props =>
      [id, websiteId, configType, content, createTime, updateTime];
}

/// Website rewrite rule model
class WebsiteRewrite extends Equatable {
  final int? id;
  final int? websiteId;
  final String? name;
  final String? content;
  final String? createTime;

  const WebsiteRewrite({
    this.id,
    this.websiteId,
    this.name,
    this.content,
    this.createTime,
  });

  factory WebsiteRewrite.fromJson(Map<String, dynamic> json) {
    return WebsiteRewrite(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as int?,
      name: json['name'] as String?,
      content: json['content'] as String?,
      createTime: json['createTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'name': name,
      'content': content,
      'createTime': createTime,
    };
  }

  @override
  List<Object?> get props => [id, websiteId, name, content, createTime];
}

/// Website proxy model
class WebsiteProxy extends Equatable {
  final int? id;
  final int? websiteId;
  final String? type;
  final String? address;
  final int? port;
  final String? path;
  final bool? enable;
  final String? createTime;

  const WebsiteProxy({
    this.id,
    this.websiteId,
    this.type,
    this.address,
    this.port,
    this.path,
    this.enable,
    this.createTime,
  });

  factory WebsiteProxy.fromJson(Map<String, dynamic> json) {
    return WebsiteProxy(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as int?,
      type: json['type'] as String?,
      address: json['address'] as String?,
      port: json['port'] as int?,
      path: json['path'] as String?,
      enable: json['enable'] as bool?,
      createTime: json['createTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'type': type,
      'address': address,
      'port': port,
      'path': path,
      'enable': enable,
      'createTime': createTime,
    };
  }

  @override
  List<Object?> get props =>
      [id, websiteId, type, address, port, path, enable, createTime];
}

/// Website traffic statistics model
class WebsiteTraffic extends Equatable {
  final int? websiteId;
  final String? date;
  final int? visits;
  final int? bandwidth;
  final int? requests;

  const WebsiteTraffic({
    this.websiteId,
    this.date,
    this.visits,
    this.bandwidth,
    this.requests,
  });

  factory WebsiteTraffic.fromJson(Map<String, dynamic> json) {
    return WebsiteTraffic(
      websiteId: json['websiteId'] as int?,
      date: json['date'] as String?,
      visits: json['visits'] as int?,
      bandwidth: json['bandwidth'] as int?,
      requests: json['requests'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'websiteId': websiteId,
      'date': date,
      'visits': visits,
      'bandwidth': bandwidth,
      'requests': requests,
    };
  }

  @override
  List<Object?> get props => [websiteId, date, visits, bandwidth, requests];
}

/// Website authentication model
class WebsiteAuth extends Equatable {
  final int? id;
  final int? websiteId;
  final String? username;
  final String? password;
  final String? remark;
  final bool? enable;
  final String? createTime;
  final String? updateTime;

  const WebsiteAuth({
    this.id,
    this.websiteId,
    this.username,
    this.password,
    this.remark,
    this.enable,
    this.createTime,
    this.updateTime,
  });

  factory WebsiteAuth.fromJson(Map<String, dynamic> json) {
    return WebsiteAuth(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as int?,
      username: json['username'] as String?,
      password: json['password'] as String?,
      remark: json['remark'] as String?,
      enable: json['enable'] as bool?,
      createTime: json['createTime'] as String?,
      updateTime: json['updateTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'username': username,
      'password': password,
      'remark': remark,
      'enable': enable,
      'createTime': createTime,
      'updateTime': updateTime,
    };
  }

  @override
  List<Object?> get props => [
        id,
        websiteId,
        username,
        password,
        remark,
        enable,
        createTime,
        updateTime
      ];
}

/// Website authentication path model
class WebsiteAuthPath extends Equatable {
  final int? id;
  final int? websiteId;
  final String? path;
  final String? content;
  final String? remark;
  final bool? enable;
  final String? createTime;
  final String? updateTime;

  const WebsiteAuthPath({
    this.id,
    this.websiteId,
    this.path,
    this.content,
    this.remark,
    this.enable,
    this.createTime,
    this.updateTime,
  });

  factory WebsiteAuthPath.fromJson(Map<String, dynamic> json) {
    return WebsiteAuthPath(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as int?,
      path: json['path'] as String?,
      content: json['content'] as String?,
      remark: json['remark'] as String?,
      enable: json['enable'] as bool?,
      createTime: json['createTime'] as String?,
      updateTime: json['updateTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'path': path,
      'content': content,
      'remark': remark,
      'enable': enable,
      'createTime': createTime,
      'updateTime': updateTime,
    };
  }

  @override
  List<Object?> get props =>
      [id, websiteId, path, content, remark, enable, createTime, updateTime];
}

/// Website database model
class WebsiteDatabase extends Equatable {
  final int? id;
  final String? websiteId;
  final String? database;
  final String? username;
  final String? password;
  final String? remark;
  final String? createTime;
  final String? updateTime;

  const WebsiteDatabase({
    this.id,
    this.websiteId,
    this.database,
    this.username,
    this.password,
    this.remark,
    this.createTime,
    this.updateTime,
  });

  factory WebsiteDatabase.fromJson(Map<String, dynamic> json) {
    return WebsiteDatabase(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as String?,
      database: json['database'] as String?,
      username: json['username'] as String?,
      password: json['password'] as String?,
      remark: json['remark'] as String?,
      createTime: json['createTime'] as String?,
      updateTime: json['updateTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'database': database,
      'username': username,
      'password': password,
      'remark': remark,
      'createTime': createTime,
      'updateTime': updateTime,
    };
  }

  @override
  List<Object?> get props => [
        id,
        websiteId,
        database,
        username,
        password,
        remark,
        createTime,
        updateTime
      ];
}

/// Website directory model
class WebsiteDirectory extends Equatable {
  final String? path;
  final String? permission;
  final String? user;
  final String? group;

  const WebsiteDirectory({
    this.path,
    this.permission,
    this.user,
    this.group,
  });

  factory WebsiteDirectory.fromJson(Map<String, dynamic> json) {
    return WebsiteDirectory(
      path: json['path'] as String?,
      permission: json['permission'] as String?,
      user: json['user'] as String?,
      group: json['group'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'permission': permission,
      'user': user,
      'group': group,
    };
  }

  @override
  List<Object?> get props => [path, permission, user, group];
}

/// Website load balancer model
class WebsiteLoadBalancer extends Equatable {
  final int? id;
  final String? name;
  final String? type;
  final String? address;
  final int? port;
  final String? path;
  final bool? enable;
  final List<String>? upstreams;
  final String? createTime;
  final String? updateTime;

  const WebsiteLoadBalancer({
    this.id,
    this.name,
    this.type,
    this.address,
    this.port,
    this.path,
    this.enable,
    this.upstreams,
    this.createTime,
    this.updateTime,
  });

  factory WebsiteLoadBalancer.fromJson(Map<String, dynamic> json) {
    return WebsiteLoadBalancer(
      id: json['id'] as int?,
      name: json['name'] as String?,
      type: json['type'] as String?,
      address: json['address'] as String?,
      port: json['port'] as int?,
      path: json['path'] as String?,
      enable: json['enable'] as bool?,
      upstreams: (json['upstreams'] as List?)?.map((e) => e as String).toList(),
      createTime: json['createTime'] as String?,
      updateTime: json['updateTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'address': address,
      'port': port,
      'path': path,
      'enable': enable,
      'upstreams': upstreams,
      'createTime': createTime,
      'updateTime': updateTime,
    };
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        address,
        port,
        path,
        enable,
        upstreams,
        createTime,
        updateTime
      ];
}

/// Website leech protection model
class WebsiteLeech extends Equatable {
  final int? id;
  final int? websiteId;
  final List<String>? extensions;
  final List<String>? domains;
  final bool? enable;
  final String? remark;
  final String? createTime;
  final String? updateTime;

  const WebsiteLeech({
    this.id,
    this.websiteId,
    this.extensions,
    this.domains,
    this.enable,
    this.remark,
    this.createTime,
    this.updateTime,
  });

  factory WebsiteLeech.fromJson(Map<String, dynamic> json) {
    return WebsiteLeech(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as int?,
      extensions:
          (json['extensions'] as List?)?.map((e) => e as String).toList(),
      domains: (json['domains'] as List?)?.map((e) => e as String).toList(),
      enable: json['enable'] as bool?,
      remark: json['remark'] as String?,
      createTime: json['createTime'] as String?,
      updateTime: json['updateTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'extensions': extensions,
      'domains': domains,
      'enable': enable,
      'remark': remark,
      'createTime': createTime,
      'updateTime': updateTime,
    };
  }

  @override
  List<Object?> get props => [
        id,
        websiteId,
        extensions,
        domains,
        enable,
        remark,
        createTime,
        updateTime
      ];
}

/// Website log model
class WebsiteLog extends Equatable {
  final String? path;
  final String? type;
  final int? lines;
  final String? content;

  const WebsiteLog({
    this.path,
    this.type,
    this.lines,
    this.content,
  });

  factory WebsiteLog.fromJson(Map<String, dynamic> json) {
    return WebsiteLog(
      path: json['path'] as String?,
      type: json['type'] as String?,
      lines: json['lines'] as int?,
      content: json['content'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'type': type,
      'lines': lines,
      'content': content,
    };
  }

  @override
  List<Object?> get props => [path, type, lines, content];
}

/// Website real IP model
class WebsiteRealIP extends Equatable {
  final int? id;
  final int? websiteId;
  final String? header;
  final String? addr;
  final bool? enable;
  final String? createTime;
  final String? updateTime;

  const WebsiteRealIP({
    this.id,
    this.websiteId,
    this.header,
    this.addr,
    this.enable,
    this.createTime,
    this.updateTime,
  });

  factory WebsiteRealIP.fromJson(Map<String, dynamic> json) {
    return WebsiteRealIP(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as int?,
      header: json['header'] as String?,
      addr: json['addr'] as String?,
      enable: json['enable'] as bool?,
      createTime: json['createTime'] as String?,
      updateTime: json['updateTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'header': header,
      'addr': addr,
      'enable': enable,
      'createTime': createTime,
      'updateTime': updateTime,
    };
  }

  @override
  List<Object?> get props =>
      [id, websiteId, header, addr, enable, createTime, updateTime];
}

/// Website redirect model
class WebsiteRedirect extends Equatable {
  final int? id;
  final int? websiteId;
  final String? type;
  final String? domain;
  final String? path;
  final String? target;
  final bool? keepPath;
  final int? statusCode;
  final bool? enable;
  final String? createTime;
  final String? updateTime;

  const WebsiteRedirect({
    this.id,
    this.websiteId,
    this.type,
    this.domain,
    this.path,
    this.target,
    this.keepPath,
    this.statusCode,
    this.enable,
    this.createTime,
    this.updateTime,
  });

  factory WebsiteRedirect.fromJson(Map<String, dynamic> json) {
    return WebsiteRedirect(
      id: json['id'] as int?,
      websiteId: json['websiteId'] as int?,
      type: json['type'] as String?,
      domain: json['domain'] as String?,
      path: json['path'] as String?,
      target: json['target'] as String?,
      keepPath: json['keepPath'] as bool?,
      statusCode: json['statusCode'] as int?,
      enable: json['enable'] as bool?,
      createTime: json['createTime'] as String?,
      updateTime: json['updateTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'websiteId': websiteId,
      'type': type,
      'domain': domain,
      'path': path,
      'target': target,
      'keepPath': keepPath,
      'statusCode': statusCode,
      'enable': enable,
      'createTime': createTime,
      'updateTime': updateTime,
    };
  }

  @override
  List<Object?> get props => [
        id,
        websiteId,
        type,
        domain,
        path,
        target,
        keepPath,
        statusCode,
        enable,
        createTime,
        updateTime
      ];
}

/// Website resource model
class WebsiteResource extends Equatable {
  final int id;
  final String type;
  final String name;

  const WebsiteResource({
    required this.id,
    required this.type,
    required this.name,
  });

  factory WebsiteResource.fromJson(Map<String, dynamic> json) {
    return WebsiteResource(
      id: json['resourceID'] as int,
      type: json['type'] as String,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'resourceID': id,
      'type': type,
      'name': name,
    };
  }

  @override
  List<Object?> get props => [id, type, name];
}

/// 自定义伪静态操作。上游 `request.CustomRewriteOperate`。
class WebsiteCustomRewrite extends Equatable {
  final String operate;
  final String name;
  final String content;

  const WebsiteCustomRewrite({
    required this.operate,
    required this.name,
    required this.content,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'operate': operate,
        'name': name,
        'content': content,
      };

  @override
  List<Object?> get props => <Object?>[operate, name, content];
}

/// 防跨站攻击开关。上游 `request.CrossSiteAccessOp`。
class WebsiteCrossSiteOp extends Equatable {
  final int websiteID;
  final String operation;

  const WebsiteCrossSiteOp({
    required this.websiteID,
    required this.operation,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'websiteID': websiteID,
        'operation': operation,
      };

  @override
  List<Object?> get props => <Object?>[websiteID, operation];
}

/// 执行 Composer 命令。上游 `request.ExecComposerReq`。
class WebsiteExecuteComposer extends Equatable {
  final int websiteID;
  final String command;
  final String mirror;
  final String dir;
  final String user;
  final String taskID;
  final String? extCommand;

  const WebsiteExecuteComposer({
    required this.websiteID,
    required this.command,
    required this.mirror,
    required this.dir,
    required this.user,
    required this.taskID,
    this.extCommand,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'websiteID': websiteID,
      'command': command,
      'mirror': mirror,
      'dir': dir,
      'user': user,
      'taskID': taskID,
      if (extCommand != null && extCommand!.isNotEmpty)
        'extCommand': extCommand,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        websiteID,
        command,
        mirror,
        dir,
        user,
        taskID,
        extCommand,
      ];
}

/// 批量设置 HTTPS。上游 `request.BatchWebsiteHttps` 的常用字段。
class WebsiteBatchHttps extends Equatable {
  final List<int> ids;
  final String taskID;
  final bool enable;
  final String type;
  final int? websiteSSLId;
  final String httpConfig;
  final bool hsts;
  final bool hstsIncludeSubDomains;
  final String algorithm;
  final List<String> sslProtocol;

  const WebsiteBatchHttps({
    required this.ids,
    required this.taskID,
    required this.enable,
    this.type = 'existed',
    this.websiteSSLId,
    this.httpConfig = 'HTTPToHTTPS',
    this.hsts = true,
    this.hstsIncludeSubDomains = false,
    this.algorithm = _defaultAlgorithm,
    this.sslProtocol = const <String>['TLSv1.3', 'TLSv1.2'],
  });

  static const String _defaultAlgorithm =
      'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:'
      'ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:'
      'ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:'
      'DHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES128-GCM-SHA256:'
      '!aNULL:!eNULL:!EXPORT:!DSS:!DES:!RC4:!3DES:!MD5:!PSK';

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'ids': ids,
      'taskID': taskID,
      'enable': enable,
      'type': type,
      if (websiteSSLId != null) 'websiteSSLId': websiteSSLId,
      'httpConfig': httpConfig,
      'hsts': hsts,
      'hstsIncludeSubDomains': hstsIncludeSubDomains,
      'algorithm': algorithm,
      'SSLProtocol': sslProtocol,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        ids,
        taskID,
        enable,
        type,
        websiteSSLId,
        httpConfig,
        hsts,
        hstsIncludeSubDomains,
        algorithm,
        sslProtocol,
      ];
}
