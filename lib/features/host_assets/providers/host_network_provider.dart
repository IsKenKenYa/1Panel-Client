import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/async_state_notifier.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/host_network_models.dart';
import 'package:onepanel_client/features/host_assets/services/host_network_service.dart';

/// 主机网络页面状态管理。
class HostNetworkProvider extends ChangeNotifier
    with SafeChangeNotifier, AsyncStateNotifier {
  HostNetworkProvider({HostNetworkService? service})
      : _service = service ?? HostNetworkService();

  final HostNetworkService _service;

  HostNetworkOverview _overview = const HostNetworkOverview();
  bool _isMutating = false;
  bool _isCheckingRoutes = false;
  final Map<String, HostNetworkRouteCheck> _routeCheckResults =
      <String, HostNetworkRouteCheck>{};

  HostNetworkOverview get overview => _overview;
  List<HostNetworkInterface> get interfaces => _overview.interfaces;
  List<HostNetworkRoute> get routes => _overview.routes;
  HostNetworkPersistence get persistence => _overview.persistence;
  bool get isMutating => _isMutating;
  bool get isCheckingRoutes => _isCheckingRoutes;

  static String routeKey(HostNetworkRoute route) =>
      '${route.family}|${route.destination}|${route.gateway}|${route.interfaceName}|${route.table}';

  HostNetworkRouteCheck? checkResultFor(HostNetworkRoute route) =>
      _routeCheckResults[routeKey(route)];

  Future<void> load({bool silent = false}) async {
    if (isDisposed) return;
    if (!silent) {
      setLoading();
    }
    try {
      final result = await _service.getOverview();
      if (isDisposed) return;
      _overview = result;
      setSuccess(
        isEmpty: result.interfaces.isEmpty && result.routes.isEmpty,
      );
    } catch (error, stackTrace) {
      if (isDisposed) return;
      appLogger.eWithPackage(
        'features.host_assets.providers.host_network',
        'load host network failed',
        error: error,
        stackTrace: stackTrace,
      );
      setError(error);
    }
  }

  Future<bool> addAddress(HostNetworkAddressChange request) =>
      _mutate('addAddress', () => _service.addAddress(request));

  Future<bool> deleteAddress(HostNetworkAddressChange request) =>
      _mutate('deleteAddress', () => _service.deleteAddress(request));

  Future<bool> addRoute(HostNetworkRouteChange request) =>
      _mutate('addRoute', () => _service.addRoute(request));

  Future<bool> deleteRoute(HostNetworkRouteChange request) =>
      _mutate('deleteRoute', () => _service.deleteRoute(request));

  Future<HostNetworkRouteCheck?> checkRoute(HostNetworkRoute route) async {
    if (isDisposed) return null;
    _isCheckingRoutes = true;
    notifyListeners();
    try {
      final result = await _service.checkRoute(route);
      if (isDisposed) return null;
      _routeCheckResults[routeKey(route)] = result;
      return result;
    } catch (error, stackTrace) {
      if (isDisposed) return null;
      appLogger.eWithPackage(
        'features.host_assets.providers.host_network',
        'checkRoute failed',
        error: error,
        stackTrace: stackTrace,
      );
      setError(error, notify: false);
      return null;
    } finally {
      if (!isDisposed) {
        _isCheckingRoutes = false;
        notifyListeners();
      }
    }
  }

  Future<bool> checkAllRoutes() async {
    if (isDisposed || _overview.routes.isEmpty) return false;
    _isCheckingRoutes = true;
    notifyListeners();
    try {
      final targets = List<HostNetworkRoute>.from(_overview.routes);
      final results = await _service.checkRoutes(targets);
      if (isDisposed) return false;
      for (var i = 0; i < targets.length && i < results.length; i++) {
        _routeCheckResults[routeKey(targets[i])] = results[i];
      }
      return true;
    } catch (error, stackTrace) {
      if (isDisposed) return false;
      appLogger.eWithPackage(
        'features.host_assets.providers.host_network',
        'checkAllRoutes failed',
        error: error,
        stackTrace: stackTrace,
      );
      setError(error, notify: false);
      return false;
    } finally {
      if (!isDisposed) {
        _isCheckingRoutes = false;
        notifyListeners();
      }
    }
  }

  Future<bool> _mutate(
    String action,
    Future<void> Function() operation,
  ) async {
    if (isDisposed) return false;
    _isMutating = true;
    clearError(notify: false);
    notifyListeners();
    try {
      await operation();
      if (isDisposed) return true;
      await load(silent: true);
      if (isDisposed) return errorMessage == null;
      return errorMessage == null;
    } catch (error, stackTrace) {
      if (isDisposed) return false;
      appLogger.eWithPackage(
        'features.host_assets.providers.host_network',
        '$action failed',
        error: error,
        stackTrace: stackTrace,
      );
      setError(error, notify: false);
      return false;
    } finally {
      if (!isDisposed) {
        _isMutating = false;
        notifyListeners();
      }
    }
  }
}
