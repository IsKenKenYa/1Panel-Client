/// 仓库只读查询的短期缓存时长。
abstract final class ReadQueryTtl {
  /// 基础元数据：系统信息、节点信息、启动器与快捷入口。
  static const Duration metadata = Duration(seconds: 20);

  /// 列表查询：分组、主机列表。
  static const Duration list = Duration(seconds: 8);
}

/// 单进程只读查询缓存：内存、短期过期、同键并发合并、按前缀失效。
///
/// 只服务仓库层；UI 与 Provider 不直接访问。缓存键由调用方带上服务器标识
/// 与配置版本，默认实例供全部仓库共享，测试可构造独立实例隔离。
///
/// 并发规则：每次强刷、按前缀失效与整体清空都会递增 [_generation]；读请求
/// 记录发起时的代次，只有代次仍等于当前代次时才写回缓存，因此旧读完成或
/// 并发的两次强刷都不会覆盖更新的结果。在途请求按代次参与合并，失效之后
/// 的新读不会复用失效之前的在途结果。
class ReadQueryCache {
  ReadQueryCache({DateTime Function()? clock, int maxEntries = 128})
      : _clock = clock ?? DateTime.now,
        _maxEntries = maxEntries;

  static final ReadQueryCache instance = ReadQueryCache();

  final DateTime Function() _clock;
  final int _maxEntries;
  final Map<String, _CacheEntry> _entries = <String, _CacheEntry>{};
  final Map<String, _PendingQuery> _inflight = <String, _PendingQuery>{};
  int _generation = 0;

  Future<T> run<T>({
    required String key,
    required Duration ttl,
    required Future<T> Function() load,
    bool forceRefresh = false,
  }) async {
    if (key.isEmpty) {
      throw ArgumentError.value(key, 'key', '查询缓存键不能为空');
    }
    if (forceRefresh) {
      _generation++;
    }
    final generation = _generation;
    if (!forceRefresh) {
      final cached = _entries[key];
      if (cached != null && !cached.isExpired(_clock(), ttl)) {
        return cached.value as T;
      }
      final pending = _inflight[key];
      if (pending != null && pending.generation == generation) {
        return (await pending.future) as T;
      }
    }

    final pending = _PendingQuery(load(), generation);
    _inflight[key] = pending;
    try {
      final value = (await pending.future) as T;
      if (generation == _generation) {
        _store(key, value);
      }
      return value;
    } finally {
      if (identical(_inflight[key], pending)) {
        _inflight.remove(key);
      }
    }
  }

  void invalidatePrefix(String prefix) {
    _generation++;
    _entries.removeWhere((key, _) => key.startsWith(prefix));
  }

  void clear() {
    _generation++;
    _entries.clear();
    _inflight.clear();
  }

  void _store(String key, Object? value) {
    _entries.remove(key);
    _entries[key] = _CacheEntry(value, _clock());
    if (_entries.length <= _maxEntries) return;
    final oldest = _entries.keys.first;
    _entries.remove(oldest);
  }
}

class _CacheEntry {
  const _CacheEntry(this.value, this.storedAt);

  final Object? value;
  final DateTime storedAt;

  bool isExpired(DateTime now, Duration ttl) => now.difference(storedAt) >= ttl;
}

class _PendingQuery {
  const _PendingQuery(this.future, this.generation);

  final Future<Object?> future;
  final int generation;
}
