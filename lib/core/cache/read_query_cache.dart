/// 仓库只读查询的短期缓存时长。
abstract final class ReadQueryTtl {
  /// 基础元数据：系统信息、节点信息、启动器与快捷入口。
  static const Duration metadata = Duration(seconds: 20);

  /// 列表查询：分组、主机列表。
  static const Duration list = Duration(seconds: 8);
}

/// 单进程只读查询缓存：内存、短期过期、同键并发合并、按前缀失效。
///
/// 只服务仓库层；UI 与 Provider 不直接访问。切换服务器通过缓存键隔离。
class ReadQueryCache {
  ReadQueryCache({DateTime Function()? clock, int maxEntries = 128})
      : _clock = clock ?? DateTime.now,
        _maxEntries = maxEntries;

  static final ReadQueryCache instance = ReadQueryCache();

  final DateTime Function() _clock;
  final int _maxEntries;
  final Map<String, _CacheEntry> _entries = <String, _CacheEntry>{};
  final Map<String, Future<dynamic>> _inflight = <String, Future<dynamic>>{};

  Future<T> run<T>({
    required String key,
    required Duration ttl,
    required Future<T> Function() load,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = _entries[key];
      if (cached != null && !cached.isExpired(_clock(), ttl)) {
        return cached.value as T;
      }
      final pending = _inflight[key];
      if (pending != null) {
        return await pending as T;
      }
    }

    final next = load();
    _inflight[key] = next;
    try {
      final value = await next;
      _store(key, value);
      return value;
    } finally {
      _inflight.remove(key);
    }
  }

  void invalidatePrefix(String prefix) {
    _entries.removeWhere((key, _) => key.startsWith(prefix));
  }

  void clear() {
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
