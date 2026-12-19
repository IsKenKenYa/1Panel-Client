import 'package:flutter/widgets.dart';
import 'package:onepanel_client/core/services/logger/diagnostic_center.dart';

/// 轻量路由观察者：将具名路由导航事件写入内存诊断面包屑。
class DiagnosticRouteObserver extends NavigatorObserver {
  DiagnosticRouteObserver({DiagnosticCenter? diagnosticCenter})
      : _diagnosticCenter = diagnosticCenter ?? DiagnosticCenter.instance;

  final DiagnosticCenter _diagnosticCenter;

  void _record(Route<dynamic>? route, {required String action}) {
    final name = route?.settings.name?.trim();
    if (name == null || name.isEmpty) {
      return;
    }
    _diagnosticCenter.recordBreadcrumb(
      category: 'nav',
      action: name,
      detail: action,
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _record(route, action: 'push');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _record(newRoute, action: 'replace');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _record(previousRoute, action: 'pop');
  }
}
