import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';

void main() {
  late DateTime now;

  ReadQueryCache createCache() => ReadQueryCache(
        clock: () => now,
        maxEntries: 8,
      );

  setUp(() {
    now = DateTime(2026, 1, 1);
  });

  test('命中缓存后不重复加载', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async {
      loads++;
      return 7;
    }

    future() => cache.run<int>(
          key: 's1|dashboard|base',
          ttl: const Duration(seconds: 10),
          load: load,
        );

    expect(await future(), 7);
    expect(await future(), 7);
    expect(loads, 1);
  });

  test('过期后重新加载', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async => ++loads;

    final first = await cache.run<int>(
      key: 's1|dashboard|base',
      ttl: const Duration(seconds: 10),
      load: load,
    );
    now = now.add(const Duration(seconds: 11));
    final second = await cache.run<int>(
      key: 's1|dashboard|base',
      ttl: const Duration(seconds: 10),
      load: load,
    );

    expect(first, 1);
    expect(second, 2);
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
      ttl: const Duration(seconds: 10),
      load: load,
    );
    final second = cache.run<int>(
      key: 's1|hosts|search',
      ttl: const Duration(seconds: 10),
      load: load,
    );
    completer.complete(42);

    expect(await first, 42);
    expect(await second, 42);
    expect(loads, 1);
  });

  test('不同服务器键不共享缓存', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async => ++loads;

    Future<int> read(String server) => cache.run<int>(
          key: '$server|groups|mysql',
          ttl: const Duration(seconds: 10),
          load: load,
        );

    expect(await read('s1'), 1);
    expect(await read('s2'), 2);
    expect(await read('s1'), 1);
  });

  test('加载失败不写入缓存', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async {
      loads++;
      if (loads == 1) throw StateError('boom');
      return loads;
    }

    await expectLater(
      cache.run<int>(
        key: 's1|dashboard|node',
        ttl: const Duration(seconds: 10),
        load: load,
      ),
      throwsStateError,
    );
    expect(
      await cache.run<int>(
        key: 's1|dashboard|node',
        ttl: const Duration(seconds: 10),
        load: load,
      ),
      2,
    );
  });

  test('强刷绕过缓存并更新结果', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async => ++loads;

    Future<int> read({bool force = false}) => cache.run<int>(
          key: 's1|dashboard|base',
          ttl: const Duration(seconds: 10),
          forceRefresh: force,
          load: load,
        );

    expect(await read(), 1);
    expect(await read(force: true), 2);
    expect(await read(), 2);
  });

  test('缓存命中显著快于模拟远端加载', () async {
    final cache = createCache();
    Future<List<int>> load() async {
      await Future<void>.delayed(const Duration(milliseconds: 40));
      return const <int>[1, 2, 3];
    }

    final missWatch = Stopwatch()..start();
    await cache.run<List<int>>(
      key: 's1|hosts|search',
      ttl: const Duration(seconds: 10),
      load: load,
    );
    missWatch.stop();

    final hitWatch = Stopwatch()..start();
    await cache.run<List<int>>(
      key: 's1|hosts|search',
      ttl: const Duration(seconds: 10),
      load: load,
    );
    hitWatch.stop();

    expect(hitWatch.elapsedMicroseconds, lessThan(missWatch.elapsedMicroseconds));
  });

  test('按前缀失效只清理目标服务器', () async {
    final cache = createCache();
    var loads = 0;
    Future<int> load() async => ++loads;

    Future<int> read(String server, String resource) => cache.run<int>(
          key: '$server|$resource|key',
          ttl: const Duration(seconds: 10),
          load: load,
        );

    expect(await read('s1', 'groups'), 1);
    expect(await read('s2', 'groups'), 2);
    cache.invalidatePrefix('s1|groups|');
    expect(await read('s1', 'groups'), 3);
    expect(await read('s2', 'groups'), 2);
  });
}
