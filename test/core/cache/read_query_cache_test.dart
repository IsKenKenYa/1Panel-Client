import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/dashboard_v2.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/repositories/dashboard_repository.dart';

class _StubDashboardV2Api extends DashboardV2Api {
  _StubDashboardV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int launcherLoads = 0;
  int launcherWrites = 0;

  @override
  Future<Response<List<Map<String, dynamic>>>> getAppLauncher() async {
    launcherLoads++;
    return Response<List<Map<String, dynamic>>>(
      data: const <Map<String, dynamic>>[
        <String, dynamic>{'key': 'nginx', 'name': 'Nginx', 'show': true},
      ],
      statusCode: 200,
      requestOptions: RequestOptions(path: '/dashboard/app/launcher'),
    );
  }

  @override
  Future<Response<Map<String, dynamic>>> updateAppLauncherShow({
    Map<String, dynamic>? request,
  }) async {
    launcherWrites++;
    return Response<Map<String, dynamic>>(
      data: <String, dynamic>{'show': request?['show']},
      statusCode: 200,
      requestOptions: RequestOptions(path: '/dashboard/app/launcher/show'),
    );
  }
}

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

  test('并发的强刷结果不会被更早发起的读覆写', () async {
    final cache = createCache();
    final slowRead = Completer<int>();
    final slowStarted = Completer<void>();
    final refresh = Completer<int>();

    final stale = cache.run<int>(
      key: 's1|dashboard|base',
      ttl: const Duration(seconds: 10),
      load: () {
        slowStarted.complete();
        return slowRead.future;
      },
    );
    await slowStarted.future;
    final fresh = cache.run<int>(
      key: 's1|dashboard|base',
      ttl: const Duration(seconds: 10),
      forceRefresh: true,
      load: () => refresh.future,
    );

    refresh.complete(2);
    expect(await fresh, 2);
    slowRead.complete(1);
    expect(await stale, 1);
    expect(
      await cache.run<int>(
        key: 's1|dashboard|base',
        ttl: const Duration(seconds: 10),
        load: () async => 3,
      ),
      2,
    );
  });

  test('按前缀失效后旧读完成不写回缓存', () async {
    final cache = createCache();
    final slowRead = Completer<int>();
    final slowStarted = Completer<void>();

    final stale = cache.run<int>(
      key: 's1|hosts|search|{}',
      ttl: const Duration(seconds: 10),
      load: () {
        slowStarted.complete();
        return slowRead.future;
      },
    );
    await slowStarted.future;
    // 写操作触发失效；随后发起的新读需要重新加载。
    cache.invalidatePrefix('s1|hosts|');
    final fresh = cache.run<int>(
      key: 's1|hosts|search|{}',
      ttl: const Duration(seconds: 10),
      load: () async => 2,
    );
    expect(await fresh, 2);

    slowRead.complete(1);
    expect(await stale, 1);
    expect(
      await cache.run<int>(
        key: 's1|hosts|search|{}',
        ttl: const Duration(seconds: 10),
        load: () async => 3,
      ),
      2,
    );
  });

  test('空键直接抛错，避免无服务器标识时误共享', () async {
    final cache = createCache();

    await expectLater(
      cache.run<int>(
        key: '',
        ttl: const Duration(seconds: 10),
        load: () async => 1,
      ),
      throwsArgumentError,
    );
  });

  test('两个仓库实例共享 ReadQueryCache.instance 时写操作失效另一处缓存', () async {
    final cache = ReadQueryCache.instance;
    cache.clear();
    addTearDown(cache.clear);
    final api = _StubDashboardV2Api();
    final server = ApiConfig(
      id: 's1',
      name: 's1',
      url: 'http://127.0.0.1',
      apiKey: 'key',
      revision: 'r1',
    );
    final repositoryA =
        DashboardRepository.forServer(server, api: api, cache: cache);
    final repositoryB =
        DashboardRepository.forServer(server, api: api, cache: cache);

    await repositoryB.getAppLaunchers();
    await repositoryA.getAppLaunchers();
    expect(api.launcherLoads, 1);

    await repositoryA.updateAppLauncherShow(key: 'nginx', show: false);
    await repositoryB.getAppLaunchers();
    expect(api.launcherWrites, 1);
    expect(api.launcherLoads, 2);
  });

  test('服务器配置 revision 变化后不复用旧缓存', () async {
    final cache = createCache();
    final api = _StubDashboardV2Api();
    final oldServer = ApiConfig(
      id: 's1',
      name: 's1',
      url: 'http://127.0.0.1',
      apiKey: 'key',
      revision: 'r1',
    );
    final newServer = ApiConfig(
      id: 's1',
      name: 's1',
      url: 'http://127.0.0.1',
      apiKey: 'key',
      revision: 'r2',
    );
    final oldRepository =
        DashboardRepository.forServer(oldServer, api: api, cache: cache);
    final newRepository =
        DashboardRepository.forServer(newServer, api: api, cache: cache);

    await oldRepository.getAppLaunchers();
    await oldRepository.getAppLaunchers();
    expect(api.launcherLoads, 1);

    await newRepository.getAppLaunchers();
    expect(api.launcherLoads, 2);
  });

  test('真 LRU 淘汰：命中旧键后刷新顺序，淘汰真正最久未访问的键', () async {
    final cache = ReadQueryCache(clock: () => now, maxEntries: 2);
    var loads = 0;
    Future<int> load() async => ++loads;

    expect(
      await cache.run<int>(key: 'k1', ttl: ReadQueryTtl.metadata, load: load),
      1,
    );
    expect(
      await cache.run<int>(key: 'k2', ttl: ReadQueryTtl.metadata, load: load),
      2,
    );
    // 访问 k1 使其成为最近使用，k2 变成最久未使用。
    expect(
      await cache.run<int>(key: 'k1', ttl: ReadQueryTtl.metadata, load: load),
      1,
    );
    expect(
      await cache.run<int>(key: 'k3', ttl: ReadQueryTtl.metadata, load: load),
      3,
    );

    final stats = cache.snapshotStats();
    expect(stats.evictions, 1);
    expect(stats.entries, 2);
    expect(cache.peek<int>('k1'), 1);
    expect(cache.peek<int>('k2'), isNull);
    expect(cache.peek<int>('k3'), 3);
  });

  test('peek 非阻塞返回未过期值且不改动统计计数', () async {
    final cache = createCache();
    expect(cache.peek<int>('s1|dashboard|base'), isNull);

    await cache.run<int>(
      key: 's1|dashboard|base',
      ttl: ReadQueryTtl.metadata,
      load: () async => 99,
    );
    final before = cache.snapshotStats();
    expect(cache.peek<int>('s1|dashboard|base', maxAge: ReadQueryTtl.metadata), 99);
    final after = cache.snapshotStats();
    expect(after.hits, before.hits);
    expect(after.misses, before.misses);

    now = now.add(const Duration(seconds: 21));
    expect(
      cache.peek<int>('s1|dashboard|base', maxAge: ReadQueryTtl.metadata),
      isNull,
    );
    expect(cache.peek<int>('s1|dashboard|base'), 99);
  });

  test('snapshotStats 与 resetStats 精确记录命中、未命中、合并与淘汰', () async {
    final cache = ReadQueryCache(clock: () => now, maxEntries: 2);
    final gate = Completer<int>();
    var loads = 0;

    final f1 = cache.run<int>(
      key: 'a',
      ttl: ReadQueryTtl.list,
      load: () {
        loads++;
        return gate.future;
      },
    );
    final f2 = cache.run<int>(
      key: 'a',
      ttl: ReadQueryTtl.list,
      load: () async => ++loads,
    );
    expect(cache.snapshotStats().inflight, 1);
    gate.complete(1);
    await Future.wait<int>(<Future<int>>[f1, f2]);

    await cache.run<int>(key: 'a', ttl: ReadQueryTtl.list, load: () async => 2);
    await cache.run<int>(key: 'b', ttl: ReadQueryTtl.list, load: () async => 2);
    await cache.run<int>(key: 'c', ttl: ReadQueryTtl.list, load: () async => 3);

    final stats = cache.snapshotStats();
    expect(loads, 1);
    expect(stats.misses, 3);
    expect(stats.coalesced, 1);
    expect(stats.hits, 1);
    expect(stats.evictions, 1);
    expect(stats.entries, 2);
    expect(stats.inflight, 0);
    expect(stats.totalRequests, 5);
    expect(stats.hitRate, closeTo(0.4, 1e-9));
    expect(stats.toJson()['totalRequests'], 5);

    cache.resetStats();
    final reset = cache.snapshotStats();
    expect(reset.hits, 0);
    expect(reset.misses, 0);
    expect(reset.coalesced, 0);
    expect(reset.evictions, 0);
    expect(reset.entries, 2);
  });

  test('100 路并发合并基准：仅触发 1 次远端加载且缓存命中显著加速', () async {
    final cache = ReadQueryCache(clock: () => now, maxEntries: 32);
    var loads = 0;
    Future<List<int>> simulatedRemote() async {
      loads++;
      await Future<void>.delayed(const Duration(milliseconds: 25));
      return List<int>.generate(100, (i) => i);
    }

    final coldWatch = Stopwatch()..start();
    final results = await Future.wait<List<int>>(
      List<Future<List<int>>>.generate(
        100,
        (_) => cache.run<List<int>>(
          key: 's1|containers|list',
          ttl: ReadQueryTtl.list,
          load: simulatedRemote,
        ),
      ),
    );
    coldWatch.stop();

    expect(loads, 1);
    expect(results.length, 100);
    final coalescedStats = cache.snapshotStats();
    expect(coalescedStats.misses, 1);
    expect(coalescedStats.coalesced, 99);

    final hitWatch = Stopwatch()..start();
    await Future.wait<List<int>>(
      List<Future<List<int>>>.generate(
        100,
        (_) => cache.run<List<int>>(
          key: 's1|containers|list',
          ttl: ReadQueryTtl.list,
          load: simulatedRemote,
        ),
      ),
    );
    hitWatch.stop();

    expect(loads, 1);
    expect(hitWatch.elapsedMicroseconds, lessThan(coldWatch.elapsedMicroseconds));
    final speedup = coldWatch.elapsedMicroseconds /
        (hitWatch.elapsedMicroseconds == 0 ? 1 : hitWatch.elapsedMicroseconds);
    // ignore: avoid_print
    print(
      'BENCH cache100: loads=$loads coalesced=${coalescedStats.coalesced} '
      'coldUs=${coldWatch.elapsedMicroseconds} '
      'hitUs=${hitWatch.elapsedMicroseconds} '
      'speedup=${speedup.toStringAsFixed(1)}x',
    );
  });
}
