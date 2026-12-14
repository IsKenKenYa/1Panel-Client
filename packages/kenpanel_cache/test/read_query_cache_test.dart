import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenpanel_cache/read_query_cache.dart';

/// 包内独立用例：只依赖 `ReadQueryCache` 本身，不引入主工程的仓库与网络层。
void main() {
  late DateTime now;

  ReadQueryCache createCache({int maxEntries = 16}) =>
      ReadQueryCache(clock: () => now, maxEntries: maxEntries);

  setUp(() {
    now = DateTime(2026, 1, 1, 12);
  });

  test('TTL 常量与仓库约定一致', () {
    expect(ReadQueryTtl.metadata, const Duration(seconds: 20));
    expect(ReadQueryTtl.list, const Duration(seconds: 8));
  });

  test('命中缓存后不重复加载', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async => ++loads;

    for (var i = 0; i < 3; i++) {
      final value = await cache.run<int>(
        key: 's1|dashboard|base',
        ttl: ReadQueryTtl.metadata,
        load: load,
      );
      expect(value, 1);
    }
    expect(loads, 1);
  });

  test('到达 TTL 边界后重新加载', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async => ++loads;

    expect(
      await cache.run<int>(
        key: 's1|hosts|list',
        ttl: ReadQueryTtl.list,
        load: load,
      ),
      1,
    );
    now = now.add(const Duration(seconds: 7));
    expect(
      await cache.run<int>(
        key: 's1|hosts|list',
        ttl: ReadQueryTtl.list,
        load: load,
      ),
      1,
    );
    now = now.add(const Duration(seconds: 1));
    expect(
      await cache.run<int>(
        key: 's1|hosts|list',
        ttl: ReadQueryTtl.list,
        load: load,
      ),
      2,
    );
    expect(loads, 2);
  });

  test('同键并发请求合并为一次加载', () async {
    final cache = createCache();
    final completer = Completer<int>();
    var loads = 0;
    Future<int> load() {
      loads++;
      return completer.future;
    }

    final first = cache.run<int>(
      key: 's1|hosts|search',
      ttl: ReadQueryTtl.list,
      load: load,
    );
    final second = cache.run<int>(
      key: 's1|hosts|search',
      ttl: ReadQueryTtl.list,
      load: load,
    );
    completer.complete(42);

    expect(await first, 42);
    expect(await second, 42);
    expect(loads, 1);
  });

  test('强刷穿透后旧读完成不覆盖新结果', () async {
    final cache = createCache();
    final staleCompleter = Completer<String>();
    var loads = 0;
    Future<String> load() {
      loads++;
      if (loads == 1) {
        return staleCompleter.future;
      }
      return Future<String>.value('fresh');
    }

    final stale = cache.run<String>(
      key: 's1|dashboard|base',
      ttl: ReadQueryTtl.metadata,
      load: load,
    );
    final refreshed = await cache.run<String>(
      key: 's1|dashboard|base',
      ttl: ReadQueryTtl.metadata,
      load: load,
      forceRefresh: true,
    );
    expect(refreshed, 'fresh');
    staleCompleter.complete('stale');
    expect(await stale, 'stale');

    expect(
      await cache.run<String>(
        key: 's1|dashboard|base',
        ttl: ReadQueryTtl.metadata,
        load: load,
      ),
      'fresh',
    );
    expect(loads, 2);
  });

  test('按前缀失效只清目标前缀，其他前缀保留', () async {
    final cache = createCache();
    var hostLoads = 0;
    var dashboardLoads = 0;

    await cache.run<int>(
      key: 's1|hosts|list',
      ttl: ReadQueryTtl.list,
      load: () async => ++hostLoads,
    );
    await cache.run<int>(
      key: 's1|dashboard|base',
      ttl: ReadQueryTtl.metadata,
      load: () async => ++dashboardLoads,
    );
    cache.invalidatePrefix('s1|hosts');
    now = now.add(const Duration(seconds: 1));

    expect(
      await cache.run<int>(
        key: 's1|dashboard|base',
        ttl: ReadQueryTtl.metadata,
        load: () async => ++dashboardLoads,
      ),
      1,
    );
    expect(
      await cache.run<int>(
        key: 's1|hosts|list',
        ttl: ReadQueryTtl.list,
        load: () async => ++hostLoads,
      ),
      2,
    );
  });

  test('不同服务器与版本前缀互不共享缓存', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async => ++loads;

    expect(
      await cache.run<int>(
        key: 's1|dashboard|base|v1',
        ttl: ReadQueryTtl.metadata,
        load: load,
      ),
      1,
    );
    expect(
      await cache.run<int>(
        key: 's2|dashboard|base|v1',
        ttl: ReadQueryTtl.metadata,
        load: load,
      ),
      2,
    );
    expect(
      await cache.run<int>(
        key: 's1|dashboard|base|v2',
        ttl: ReadQueryTtl.metadata,
        load: load,
      ),
      3,
    );
    expect(
      await cache.run<int>(
        key: 's1|dashboard|base|v1',
        ttl: ReadQueryTtl.metadata,
        load: load,
      ),
      1,
    );
  });

  test('加载失败不写缓存，下一次请求重新加载', () async {
    final cache = createCache();
    var loads = 0;
    var shouldFail = true;
    Future<int> load() async {
      loads++;
      if (shouldFail) {
        throw StateError('boom');
      }
      return 9;
    }

    await expectLater(
      cache.run<int>(
        key: 's1|hosts|list',
        ttl: ReadQueryTtl.list,
        load: load,
      ),
      throwsStateError,
    );
    shouldFail = false;
    expect(
      await cache.run<int>(
        key: 's1|hosts|list',
        ttl: ReadQueryTtl.list,
        load: load,
      ),
      9,
    );
    expect(loads, 2);
  });

  test('空缓存键抛出 ArgumentError', () async {
    final cache = createCache();
    await expectLater(
      cache.run<int>(
        key: '',
        ttl: ReadQueryTtl.list,
        load: () async => 1,
      ),
      throwsArgumentError,
    );
  });

  test('超出 maxEntries 时淘汰最旧条目', () async {
    final cache = createCache(maxEntries: 2);
    var loads = 0;
    Future<int> load() async => ++loads;

    Future<int> read(String key) => cache.run<int>(
          key: key,
          ttl: ReadQueryTtl.metadata,
          load: load,
        );

    expect(await read('k1'), 1);
    expect(await read('k2'), 2);
    expect(await read('k3'), 3);
    expect(await read('k1'), 4, reason: 'k1 已被淘汰重新加载');
    expect(await read('k3'), 3, reason: 'k3 仍在缓存');
  });

  test('clear 清空条目并让在途读结果不再写回', () async {
    final cache = createCache();
    final pending = Completer<int>();
    var loads = 0;
    Future<int> load() {
      loads++;
      if (loads == 1) {
        return pending.future;
      }
      return Future<int>.value(loads);
    }

    final inflight = cache.run<int>(
      key: 's1|hosts|list',
      ttl: ReadQueryTtl.list,
      load: load,
    );
    cache.clear();
    pending.complete(100);
    expect(await inflight, 100);

    expect(
      await cache.run<int>(
        key: 's1|hosts|list',
        ttl: ReadQueryTtl.list,
        load: load,
      ),
      2,
      reason: 'clear 之后旧读结果不写回缓存',
    );
  });
}
