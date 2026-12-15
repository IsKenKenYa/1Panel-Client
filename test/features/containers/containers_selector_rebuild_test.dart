import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/services/containers/container_service.dart';
import 'package:onepanel_client/core/services/orchestration/orchestration_service.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_extension_models.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/features/containers/containers_page.dart';
import 'package:onepanel_client/features/containers/containers_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/compose_page.dart';
import 'package:onepanel_client/features/containers/orchestration/compose_template_page.dart';
import 'package:onepanel_client/features/containers/orchestration/image_page.dart';
import 'package:onepanel_client/features/containers/orchestration/network_page.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/compose_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/compose_template_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/image_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/network_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/providers/volume_provider.dart';
import 'package:onepanel_client/features/containers/orchestration/volume_page.dart';
import 'package:onepanel_client/features/containers/tabs/config_tab.dart';
import 'package:onepanel_client/features/containers/tabs/containers_tab.dart';
import 'package:onepanel_client/features/containers/tabs/overview_tab.dart';
import 'package:onepanel_client/features/containers/tabs/repos_tab.dart';
import 'package:onepanel_client/features/containers/tabs/templates_tab.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 容器模块的固定数据服务替身。
///
/// Provider 的状态流转是真实实现，只有数据来源换成本用例控制的快照，这样“某个
/// 字段变化”可以精确触发，而不会触达真实主机。
class _FixtureContainerService extends ContainerService {
  List<ContainerInfo> containers = const [_container];
  List<ContainerRepo> repos = const [_repo];
  List<ContainerTemplate> templates = const [_template];
  ContainerStatus status = _status;
  String daemonJson = _daemonJson;

  @override
  Future<List<ContainerInfo>> listContainers() async => containers;

  @override
  Future<List<ContainerImage>> listImages() async => const [];

  @override
  Future<List<ContainerRepo>> listRepos() async => repos;

  @override
  Future<List<ContainerTemplate>> listTemplates() async => templates;

  @override
  Future<ContainerStatus> getContainerStatus() async => status;

  @override
  Future<PageResult<ComposeProject>> listComposesPage({
    int page = 1,
    int pageSize = 100,
    bool forceRefresh = false,
  }) async {
    return PageResult<ComposeProject>(
      items: const [],
      total: 0,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<List<ContainerListStats>> listContainerStats() async => const [];

  @override
  Future<String> getDaemonJson() async => daemonJson;
}

/// 编排模块的固定数据服务替身。
class _FixtureOrchestrationService extends OrchestrationService {
  List<DockerImage> images = const [_image];
  List<DockerNetwork> networks = const [];
  List<DockerVolume> volumes = const [];
  List<ComposeProject> composes = const [];
  List<ContainerTemplate> templates = const [];
  List<ContainerRepo> repos = const [];

  @override
  Future<List<DockerImage>> loadImages() async => images;

  @override
  Future<List<DockerNetwork>> loadNetworks() async => networks;

  @override
  Future<List<DockerVolume>> loadVolumes() async => volumes;

  @override
  Future<List<ComposeProject>> loadComposes({
    int page = 1,
    int pageSize = PagedQuery.defaultPageSize,
  }) async {
    return composes;
  }

  @override
  Future<List<ContainerTemplate>> loadTemplates() async => templates;

  @override
  Future<List<ContainerRepo>> loadRepos() async => repos;
}

/// 已选中服务器的控制器替身，让容器页渲染真实列表而不是“请选择服务器”。
class _ActiveServerController extends CurrentServerController {
  static final ApiConfig _server = ApiConfig(
    id: 'server-1',
    name: 'demo-panel',
    url: 'https://demo.example.com',
    apiKey: 'fixture-key',
  );

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _server;

  @override
  String? get currentServerId => _server.id;
}

/// 目标子树的重建计数。
///
/// 生产代码里没有任何计数器：这里挂上 Flutter 的脏元素重建钩子，统计目标子树内
/// 元素在本帧真正重建的次数。外层改成按字段切片后，无关字段变化不会把子树标记为
/// 脏，计数保持 0。
class _RebuildProbe {
  _RebuildProbe._(this._root);

  /// 页签 build 直接返回 `Selector`：观测点是它缓存内容用的 `Builder` 元素。
  ///
  /// `Selector` 自己的元素每次通知都会重建；切片没有变化时它复用同一个 `Builder`
  /// widget，`Builder` 元素不会进入重建，这正是“切片是否生效”的观测点。
  factory _RebuildProbe.selectorCache(WidgetTester tester, Finder page) {
    final selector = _onlyChildElement(tester.element(page));
    return _RebuildProbe._(_onlyChildElement(selector));
  }

  /// 直接观测目标元素及其子树的重建，用于容器页里的容器列表区块。
  factory _RebuildProbe.subtree(WidgetTester tester, Finder target) {
    return _RebuildProbe._(tester.element(target));
  }

  final Element _root;

  Future<int> measure(
    WidgetTester tester,
    Future<void> Function() mutate,
  ) async {
    var rebuilds = 0;
    debugOnRebuildDirtyWidget = (element, _) {
      if (identical(element, _root) || _isDescendantOf(element, _root)) {
        rebuilds += 1;
      }
    };
    try {
      await mutate();
      await tester.pump();
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    return rebuilds;
  }
}

Element _onlyChildElement(Element parent) {
  Element? child;
  parent.visitChildElements((element) => child = element);
  final resolved = child;
  if (resolved == null) {
    throw StateError('目标元素没有子元素，无法观测重建');
  }
  return resolved;
}

bool _isDescendantOf(Element element, Element ancestor) {
  var isDescendant = false;
  element.visitAncestorElements((candidate) {
    if (identical(candidate, ancestor)) {
      isDescendant = true;
      return false;
    }
    return true;
  });
  return isDescendant;
}

Widget _shell(Widget home) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: home,
  );
}

Widget _app(Widget body) => _shell(Scaffold(body: body));

Future<void> _pumpTab<T extends ChangeNotifier>(
  WidgetTester tester,
  Widget page,
  T provider,
) async {
  await tester.pumpWidget(
    _app(ChangeNotifierProvider<T>.value(value: provider, child: page)),
  );
  await tester.pump();
}

const ContainerInfo _container = ContainerInfo(
  id: 'c1',
  name: 'web-proxy',
  image: 'nginx:1.27',
  status: 'Up 2 hours',
  state: 'running',
);

const ContainerInfo _otherContainer = ContainerInfo(
  id: 'c2',
  name: 'db-mysql',
  image: 'mysql:8.4',
  status: 'Up 5 hours',
  state: 'running',
);

const ContainerRepo _repo = ContainerRepo(
  id: 1,
  name: 'dockerhub',
  downloadUrl: 'https://registry.example.com',
  createdAt: '2026-03-29T00:00:00Z',
  updatedAt: '2026-03-29T00:00:00Z',
);

const ContainerRepo _otherRepo = ContainerRepo(
  id: 2,
  name: 'ghcr',
  downloadUrl: 'https://ghcr.io',
  createdAt: '2026-03-30T00:00:00Z',
  updatedAt: '2026-03-30T00:00:00Z',
);

const ContainerTemplate _template = ContainerTemplate(
  id: 9,
  name: 'wordpress',
  description: 'wordpress stack',
  content: 'services:\n  app: wordpress',
  createdAt: '2026-03-29T00:00:00Z',
  updatedAt: '2026-03-29T00:00:00Z',
);

const ContainerTemplate _otherTemplate = ContainerTemplate(
  id: 10,
  name: 'hugo',
  description: 'hugo site',
  content: 'services:\n  web: nginx',
  createdAt: '2026-03-30T00:00:00Z',
  updatedAt: '2026-03-30T00:00:00Z',
);

const ContainerStatus _status = ContainerStatus(
  all: 1,
  composeCount: 0,
  composeTemplateCount: 0,
  containerCount: 1,
  created: 0,
  dead: 0,
  exited: 0,
  imageCount: 0,
  imageSize: 0,
  networkCount: 0,
  paused: 0,
  removing: 0,
  repoCount: 1,
  restarting: 0,
  running: 1,
  volumeCount: 0,
);

const ContainerStatus _otherStatus = ContainerStatus(
  all: 2,
  composeCount: 0,
  composeTemplateCount: 0,
  containerCount: 2,
  created: 0,
  dead: 0,
  exited: 0,
  imageCount: 0,
  imageSize: 0,
  networkCount: 0,
  paused: 0,
  removing: 0,
  repoCount: 1,
  restarting: 0,
  running: 2,
  volumeCount: 0,
);

const String _daemonJson = '{"debug":false}';
const String _otherDaemonJson = '{"debug":true}';

const DockerImage _image = DockerImage(
  id: 'sha256:aaa',
  tags: ['nginx:1.27'],
  size: 1234,
  created: '2026-03-29T00:00:00Z',
);

const DockerImage _otherImage = DockerImage(
  id: 'sha256:bbb',
  tags: ['redis:7'],
  size: 4321,
  created: '2026-03-30T00:00:00Z',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
  });

  group('容器页签按字段切片', () {
    late _FixtureContainerService service;
    late ContainersProvider provider;

    setUp(() {
      service = _FixtureContainerService();
      provider = ContainersProvider(service: service);
      addTearDown(provider.dispose);
    });

    testWidgets('容器统计更新不重建仓库列表', (tester) async {
      await provider.loadAll();
      await _pumpTab(tester, const ReposTab(), provider);
      expect(find.text('dockerhub'), findsOneWidget);
      final probe = _RebuildProbe.selectorCache(tester, find.byType(ReposTab));

      final unrelated = await probe.measure(tester, () async {
        service.containers = const [_otherContainer];
        await provider.loadContainers();
      });
      expect(unrelated, 0);

      final related = await probe.measure(tester, () async {
        service.repos = const [_otherRepo];
        await provider.loadRepos();
      });
      expect(related, greaterThan(0));
    });

    testWidgets('容器统计更新不重建模版列表', (tester) async {
      await provider.loadAll();
      await _pumpTab(tester, const TemplatesTab(), provider);
      expect(find.text('wordpress'), findsOneWidget);
      final probe =
          _RebuildProbe.selectorCache(tester, find.byType(TemplatesTab));

      final unrelated = await probe.measure(tester, () async {
        service.containers = const [_otherContainer];
        await provider.loadContainers();
      });
      expect(unrelated, 0);

      final related = await probe.measure(tester, () async {
        service.templates = const [_otherTemplate];
        await provider.loadTemplates();
      });
      expect(related, greaterThan(0));
    });

    testWidgets('仓库更新不重建概览统计', (tester) async {
      await provider.loadAll();
      await _pumpTab(tester, const OverviewTab(), provider);
      expect(find.text('1'), findsWidgets);
      final probe = _RebuildProbe.selectorCache(tester, find.byType(OverviewTab));

      final unrelated = await probe.measure(tester, () async {
        service.repos = const [_otherRepo];
        await provider.loadRepos();
      });
      expect(unrelated, 0);

      final related = await probe.measure(tester, () async {
        service.status = _otherStatus;
        await provider.loadStatus();
      });
      expect(related, greaterThan(0));
    });

    testWidgets('仓库更新不重建配置表单', (tester) async {
      await _pumpTab(tester, const ConfigTab(), provider);
      // TextField 标签动画结束前每帧都会重建 InputDecorator，先走完动画再计数。
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      final probe = _RebuildProbe.selectorCache(tester, find.byType(ConfigTab));

      final unrelated = await probe.measure(tester, () async {
        service.repos = const [_otherRepo];
        await provider.loadRepos();
      });
      expect(unrelated, 0);

      final related = await probe.measure(tester, () async {
        service.daemonJson = _otherDaemonJson;
        await provider.loadConfig();
      });
      expect(related, greaterThan(0));
    });

    testWidgets('仓库更新不重建容器列表', (tester) async {
      await provider.loadAll();
      await tester.pumpWidget(
        _shell(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<CurrentServerController>.value(
                value: _ActiveServerController(),
              ),
            ],
            child: ContainersPage(containersProvider: provider),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(ContainersTab), findsOneWidget);
      final probe = _RebuildProbe.subtree(tester, find.byType(ContainersTab));

      final unrelated = await probe.measure(tester, () async {
        service.repos = const [_otherRepo];
        await provider.loadRepos();
      });
      expect(unrelated, 0);

      final related = await probe.measure(tester, () async {
        service.containers = const [_otherContainer];
        await provider.loadContainers();
      });
      expect(related, greaterThan(0));
    });
  });

  group('编排页按字段切片', () {
    late _FixtureOrchestrationService service;

    setUp(() {
      service = _FixtureOrchestrationService();
    });

    testWidgets('仓库数据变化不重建镜像页', (tester) async {
      final provider = DockerImageProvider(service: service);
      addTearDown(provider.dispose);
      await provider.loadImages();
      await _pumpTab(tester, const ImagePage(), provider);
      await tester.pump();
      final probe = _RebuildProbe.selectorCache(tester, find.byType(ImagePage));

      final unrelated = await probe.measure(tester, () async {
        service.repos = const [_otherRepo];
        await provider.loadRepos();
      });
      expect(unrelated, 0);

      final related = await probe.measure(tester, () async {
        service.images = const [_otherImage];
        await provider.loadImages();
      });
      expect(related, greaterThan(0));
    });

    testWidgets('网络页只在网络数据变化时重建', (tester) async {
      final provider = NetworkProvider(service: service);
      addTearDown(provider.dispose);
      await provider.loadNetworks();
      await _pumpTab(tester, const NetworkPage(), provider);
      final probe = _RebuildProbe.selectorCache(tester, find.byType(NetworkPage));

      final unchanged = await probe.measure(tester, () async {
        provider.notifyListeners();
      });
      expect(unchanged, 0);

      final related = await probe.measure(tester, () async {
        service.networks = const [
          DockerNetwork(id: 'n1', name: 'bridge', driver: 'bridge'),
        ];
        await provider.loadNetworks();
      });
      expect(related, greaterThan(0));
    });

    testWidgets('存储卷页只在存储卷数据变化时重建', (tester) async {
      final provider = VolumeProvider(service: service);
      addTearDown(provider.dispose);
      await provider.loadVolumes();
      await _pumpTab(tester, const VolumePage(), provider);
      final probe = _RebuildProbe.selectorCache(tester, find.byType(VolumePage));

      final unchanged = await probe.measure(tester, () async {
        provider.notifyListeners();
      });
      expect(unchanged, 0);

      final related = await probe.measure(tester, () async {
        service.volumes = const [DockerVolume(name: 'data', driver: 'local')];
        await provider.loadVolumes();
      });
      expect(related, greaterThan(0));
    });

    testWidgets('编排项目页只在项目数据变化时重建', (tester) async {
      final provider = ComposeProvider(service: service);
      addTearDown(provider.dispose);
      await provider.loadComposes();
      await _pumpTab(tester, const ComposePage(), provider);
      final probe = _RebuildProbe.selectorCache(tester, find.byType(ComposePage));

      final unchanged = await probe.measure(tester, () async {
        provider.notifyListeners();
      });
      expect(unchanged, 0);

      final related = await probe.measure(tester, () async {
        service.composes = const [
          ContainerCompose(id: 'compose-1', name: 'wordpress'),
        ];
        await provider.loadComposes();
      });
      expect(related, greaterThan(0));
    });

    testWidgets('编排模版页只在模版数据变化时重建', (tester) async {
      final provider = ComposeTemplateProvider(service: service);
      addTearDown(provider.dispose);
      await provider.loadTemplates();
      await _pumpTab(tester, const ComposeTemplatePage(), provider);
      final probe =
          _RebuildProbe.selectorCache(tester, find.byType(ComposeTemplatePage));

      final unchanged = await probe.measure(tester, () async {
        provider.notifyListeners();
      });
      expect(unchanged, 0);

      final related = await probe.measure(tester, () async {
        service.templates = const [_otherTemplate];
        await provider.loadTemplates();
      });
      expect(related, greaterThan(0));
    });
  });
}
