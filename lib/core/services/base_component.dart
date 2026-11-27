import 'package:dio/dio.dart';
import '../network/api_client_manager.dart';
import '../utils/error_message_utils.dart';

typedef PermissionResolver = Future<bool> Function(String permission);

class BaseComponent {
  BaseComponent({
    ApiClientManager? clientManager,
    PermissionResolver? permissionResolver,
    Duration? defaultCacheTtl,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _permissionResolver = permissionResolver,
        _defaultCacheTtl = defaultCacheTtl ?? const Duration(minutes: 5);

  final ApiClientManager _clientManager;
  final PermissionResolver? _permissionResolver;
  final Duration _defaultCacheTtl;
  final Map<String, _CacheEntry<dynamic>> _cache = {};

  bool _initialized = false;
  bool _disposed = false;

  ApiClientManager get clientManager => _clientManager;
  bool get isDisposed => _disposed;

  Future<void> init() async {
    if (_initialized || _disposed) {
      return;
    }
    _initialized = true;
    await onInit();
  }

  Future<void> onInit() async {}

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _cache.clear();
    onDispose();
  }

  void onDispose() {}

  T? getCache<T>(String key, {Duration? ttl}) {
    final entry = _cache[key];
    if (entry == null) {
      return null;
    }
    final maxAge = ttl ?? _defaultCacheTtl;
    if (DateTime.now().difference(entry.timestamp) > maxAge) {
      _cache.remove(key);
      return null;
    }
    return entry.value as T?;
  }

  void setCache<T>(String key, T value) {
    _cache[key] = _CacheEntry<T>(value);
  }

  void clearCache({String? key}) {
    if (key == null) {
      _cache.clear();
      return;
    }
    _cache.remove(key);
  }

  Future<void> ensurePermission(String permission) async {
    final resolver = _permissionResolver;
    if (resolver == null) {
      return;
    }
    final allowed = await resolver(permission);
    if (!allowed) {
      throw Exception('权限不足');
    }
  }

  Future<T> runGuarded<T>(
    Future<T> Function() action, {
    String? permission,
  }) async {
    if (_disposed) {
      throw StateError('组件已释放');
    }
    if (!_initialized) {
      await init();
    }
    if (permission != null) {
      await ensurePermission(permission);
    }
    try {
      return await action();
    } on DioException catch (e) {
      throw Exception(ErrorMessageUtils.normalize(e));
    }
  }
}

class _CacheEntry<T> {
  _CacheEntry(this.value) : timestamp = DateTime.now();

  final T value;
  final DateTime timestamp;
}
