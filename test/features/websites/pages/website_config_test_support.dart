import 'dart:async';

import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';

/// 网站配置类页面的共享数据替身：负载均衡、重定向与基础认证。
class FakeWebsiteConfigRepository extends WebsiteConfigRepository {
  FakeWebsiteConfigRepository({
    List<Map<String, dynamic>>? loadBalancers,
    List<Map<String, dynamic>>? redirectRules,
    List<Map<String, dynamic>>? authUsers,
    List<Map<String, dynamic>>? pathAuthUsers,
    this.failLoad = false,
    this.pendingLoadBalancers,
    this.pendingRedirectRules,
    this.pendingAuthConfig,
  }) : loadBalancers = loadBalancers ?? <Map<String, dynamic>>[],
       redirectRules = redirectRules ?? <Map<String, dynamic>>[],
       authUsers = authUsers ?? <Map<String, dynamic>>[],
       pathAuthUsers = pathAuthUsers ?? <Map<String, dynamic>>[];

  List<Map<String, dynamic>> loadBalancers;
  List<Map<String, dynamic>> redirectRules;
  List<Map<String, dynamic>> authUsers;
  List<Map<String, dynamic>> pathAuthUsers;
  bool authEnabled = true;
  bool failLoad;
  final Completer<List<Map<String, dynamic>>>? pendingLoadBalancers;
  final Completer<List<Map<String, dynamic>>>? pendingRedirectRules;
  final Completer<Map<String, dynamic>>? pendingAuthConfig;
  final List<Map<String, dynamic>> deletedBalancers = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> redirectUpdates = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> redirectFileWrites =
      <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> authUpdates = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> pathAuthUpdates = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> lbWrites = <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> getWebsiteLoadBalancers(
    int websiteId,
  ) async {
    if (pendingLoadBalancers != null) {
      return pendingLoadBalancers!.future;
    }
    if (failLoad) {
      throw Exception('load balancer load failed');
    }
    return List<Map<String, dynamic>>.of(loadBalancers);
  }

  @override
  Future<void> deleteWebsiteLoadBalancer(Map<String, dynamic> request) async {
    deletedBalancers.add(request);
    loadBalancers = loadBalancers
        .where((item) => item['name'] != request['name'])
        .toList(growable: false);
  }

  @override
  Future<void> createLoadBalancer(Map<String, dynamic> request) async {
    lbWrites.add(<String, dynamic>{'action': 'create', ...request});
    loadBalancers = <Map<String, dynamic>>[
      ...loadBalancers,
      Map<String, dynamic>.from(request),
    ];
  }

  @override
  Future<void> updateLoadBalancer(Map<String, dynamic> request) async {
    lbWrites.add(<String, dynamic>{'action': 'update', ...request});
    final name = request['name']?.toString() ?? '';
    loadBalancers = loadBalancers
        .map(
          (item) => item['name'] == name
              ? <String, dynamic>{...item, ...request}
              : item,
        )
        .toList(growable: false);
  }

  @override
  Future<void> saveLoadBalancerFile(Map<String, dynamic> request) async {
    lbWrites.add(<String, dynamic>{'action': 'file', ...request});
    final name = request['name']?.toString() ?? '';
    loadBalancers = loadBalancers
        .map(
          (item) => item['name'] == name
              ? <String, dynamic>{...item, 'content': request['content']}
              : item,
        )
        .toList(growable: false);
  }

  @override
  Future<List<Map<String, dynamic>>> getRedirectRules(int websiteId) async {
    if (pendingRedirectRules != null) {
      return pendingRedirectRules!.future;
    }
    if (failLoad) {
      throw Exception('redirect load failed');
    }
    return List<Map<String, dynamic>>.of(redirectRules);
  }

  @override
  Future<void> updateRedirectRules(Map<String, dynamic> request) async {
    redirectUpdates.add(request);
    final name = request['name']?.toString() ?? '';
    switch (request['operate']) {
      case 'create':
        redirectRules = <Map<String, dynamic>>[
          ...redirectRules,
          Map<String, dynamic>.from(request),
        ];
      case 'edit':
        redirectRules = redirectRules
            .map(
              (item) => item['name'] == name
                  ? <String, dynamic>{...item, ...request}
                  : item,
            )
            .toList(growable: false);
      case 'delete':
        redirectRules = redirectRules
            .where((item) => item['name'] != name)
            .toList(growable: false);
      case 'enable':
      case 'disable':
        redirectRules = redirectRules
            .map(
              (item) => item['name'] == name
                  ? <String, dynamic>{
                      ...item,
                      'enable': request['enable'] == true,
                    }
                  : item,
            )
            .toList(growable: false);
    }
  }

  @override
  Future<void> updateRedirectFile(Map<String, dynamic> request) async {
    redirectFileWrites.add(request);
    final name = request['name']?.toString() ?? '';
    redirectRules = redirectRules
        .map(
          (item) => item['name'] == name
              ? <String, dynamic>{...item, 'content': request['content']}
              : item,
        )
        .toList(growable: false);
  }

  @override
  Future<Map<String, dynamic>> getWebsiteAuthConfig(
    Map<String, dynamic> request,
  ) async {
    if (pendingAuthConfig != null) {
      return pendingAuthConfig!.future;
    }
    if (failLoad) {
      throw Exception('auth load failed');
    }
    return <String, dynamic>{
      'enable': authEnabled,
      'items': List<Map<String, dynamic>>.of(authUsers),
    };
  }

  @override
  Future<void> updateWebsiteAuthConfig(Map<String, dynamic> request) async {
    authUpdates.add(request);
    final username = request['username']?.toString() ?? '';
    final remark = request['remark']?.toString() ?? '';
    switch (request['operate']) {
      case 'create':
        authUsers = <Map<String, dynamic>>[
          ...authUsers,
          <String, dynamic>{'username': username, 'remark': remark},
        ];
      case 'edit':
        authUsers = authUsers
            .map(
              (item) => item['username'] == username
                  ? <String, dynamic>{
                      'username': item['username'],
                      'remark': remark,
                    }
                  : item,
            )
            .toList(growable: false);
      case 'delete':
        authUsers = authUsers
            .where((item) => item['username'] != username)
            .toList(growable: false);
      case 'enable':
        authEnabled = true;
      case 'disable':
        authEnabled = false;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getPathAuthConfig(
    Map<String, dynamic> request,
  ) async {
    if (failLoad) {
      throw Exception('path auth load failed');
    }
    return List<Map<String, dynamic>>.of(pathAuthUsers);
  }

  @override
  Future<void> updatePathAuthConfig(Map<String, dynamic> request) async {
    pathAuthUpdates.add(request);
    final name = request['name']?.toString() ?? '';
    final path = request['path']?.toString() ?? '';
    final username = request['username']?.toString() ?? '';
    final remark = request['remark']?.toString() ?? '';
    switch (request['operate']) {
      case 'create':
        pathAuthUsers = <Map<String, dynamic>>[
          ...pathAuthUsers,
          <String, dynamic>{
            'name': name,
            'path': path,
            'username': username,
            'remark': remark,
          },
        ];
      case 'edit':
        pathAuthUsers = pathAuthUsers
            .map(
              (item) => item['name'] == name
                  ? <String, dynamic>{
                      'name': item['name'],
                      'path': item['path'],
                      'username': username,
                      'remark': remark,
                    }
                  : item,
            )
            .toList(growable: false);
      case 'delete':
        pathAuthUsers = pathAuthUsers
            .where((item) => item['name'] != name)
            .toList(growable: false);
    }
  }
}

const List<Map<String, dynamic>> kRedirectEntries = <Map<String, dynamic>>[
  <String, dynamic>{
    'websiteID': 1,
    'name': 'old-domain',
    'domains': <String>['old.example.com'],
    'keepPath': true,
    'enable': true,
    'type': 'domain',
    'redirect': '301',
    'path': '',
    'target': 'https://example.com/new',
    'content': 'return 301 https://example.com/new;',
    'redirectRoot': false,
  },
  <String, dynamic>{
    'websiteID': 1,
    'name': 'blog-path',
    'domains': <String>[],
    'keepPath': false,
    'enable': true,
    'type': 'path',
    'redirect': '302',
    'path': '/blog',
    'target': 'https://example.com/news',
    'content': '',
    'redirectRoot': false,
  },
];

const List<WebsiteDomain> kDomainEntries = <WebsiteDomain>[
  WebsiteDomain(id: 1, domain: 'example.com', port: 80, ssl: false),
  WebsiteDomain(id: 2, domain: 'api.example.com', port: 443, ssl: true),
];

const List<Map<String, dynamic>> kAuthUserEntries = <Map<String, dynamic>>[
  <String, dynamic>{'username': 'alice', 'remark': 'ops'},
  <String, dynamic>{'username': 'bob', 'remark': 'dev'},
];

const List<Map<String, dynamic>> kPathAuthEntries = <Map<String, dynamic>>[
  <String, dynamic>{
    'name': 'admin-area',
    'path': '/admin',
    'username': 'ops',
    'remark': 'ops only',
  },
];
