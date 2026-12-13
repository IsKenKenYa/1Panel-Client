import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/dashboard_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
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
}
