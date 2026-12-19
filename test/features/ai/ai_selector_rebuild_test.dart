import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/services/ai/mcp_server_service.dart';
import 'package:onepanel_client/data/models/ai_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/mcp_models.dart';
import 'package:onepanel_client/data/repositories/ai_repository.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/features/ai/ai_page.dart';
import 'package:onepanel_client/features/ai/providers/ai_provider.dart';
import 'package:onepanel_client/features/ai/providers/mcp_server_provider.dart';
import 'package:onepanel_client/features/ai/providers/model_downloader_provider.dart';
import 'package:onepanel_client/features/ai/widgets/ai_domain_tab_widget.dart';
import 'package:onepanel_client/features/ai/widgets/ai_gpu_tab_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';

class _FixtureAIRepository extends AIRepository {
  List<GpuInfo> gpus = [
    GpuInfo(index: 0, productName: 'Test GPU', temperature: '40C'),
  ];
  List<OllamaModel> models = [
    OllamaModel(id: 1, name: 'llama3:8b'),
  ];

  @override
  Future<List<GpuInfo>> loadGpuInfo() async => gpus;

  @override
  Future<PageResult<OllamaModel>> searchOllamaModels({
    required int page,
    required int pageSize,
    String? info,
  }) async {
    return PageResult<OllamaModel>(items: models, total: models.length);
  }
}

class _FixtureMcpServerService extends McpServerService {
  List<McpServerDTO> servers = const [];

  @override
  Future<McpServerSnapshot> loadSnapshot({String? keyword}) async {
    return McpServerSnapshot(
      servers: servers,
      binding: const McpBindDomainRes(),
    );
  }
}

class _ActiveServerController extends CurrentServerController {
  final ApiConfig _server = ApiConfig(
    id: 'server-1',
    name: 'demo',
    url: 'https://example.test',
    apiKey: 'TEST_TOKEN',
  );

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _server;

  @override
  String? get currentServerId => _server.id;
}

class _RebuildProbe {
  _RebuildProbe(this._root);

  final Element _root;

  factory _RebuildProbe.selectorCache(WidgetTester tester, Finder target) {
    final selector = _onlyChild(tester.element(target));
    return _RebuildProbe(_onlyChild(selector));
  }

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

Element _onlyChild(Element parent) {
  Element? child;
  parent.visitChildElements((e) => child = e);
  return child!;
}

bool _isDescendantOf(Element element, Element ancestor) {
  var found = false;
  element.visitAncestorElements((candidate) {
    if (identical(candidate, ancestor)) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

Widget _app(Widget body, AIProvider aiProvider) {
  return ChangeNotifierProvider<AIProvider>.value(
    value: aiProvider,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(body: body),
    ),
  );
}

void main() {
  late _FixtureAIRepository aiRepo;
  late _FixtureMcpServerService mcpService;
  late AIProvider aiProvider;
  late McpServerProvider mcpProvider;

  setUp(() {
    aiRepo = _FixtureAIRepository();
    mcpService = _FixtureMcpServerService();
    aiProvider = AIProvider(repository: aiRepo);
    mcpProvider = McpServerProvider(service: mcpService);
  });

  tearDown(() {
    aiProvider.dispose();
    mcpProvider.dispose();
  });

  testWidgets('AIGpuTabWidget 不因 Ollama 模型列表更新而重建', (tester) async {
    await aiProvider.loadGpuInfo();
    await tester.pumpWidget(_app(const AIGpuTabWidget(), aiProvider));
    await tester.pumpAndSettle();

    final probe =
        _RebuildProbe.selectorCache(tester, find.byType(AIGpuTabWidget));

    final unrelated = await probe.measure(tester, () async {
      aiRepo.models = [OllamaModel(id: 2, name: 'qwen2:7b')];
      await aiProvider.searchOllamaModels();
    });
    expect(unrelated, 0);

    final related = await probe.measure(tester, () async {
      aiRepo.gpus = [
        GpuInfo(index: 0, productName: 'Test GPU 2', temperature: '55C'),
      ];
      await aiProvider.loadGpuInfo();
    });
    expect(related, greaterThan(0));
  });

  testWidgets('AIDomainTabWidget 不因 GPU 信息更新而重建', (tester) async {
    await tester.pumpWidget(_app(const AIDomainTabWidget(), aiProvider));
    await tester.pumpAndSettle();

    final probe =
        _RebuildProbe.selectorCache(tester, find.byType(AIDomainTabWidget));

    final unrelated = await probe.measure(tester, () async {
      aiRepo.gpus = [
        GpuInfo(index: 1, productName: 'Updated GPU', temperature: '60C'),
      ];
      await aiProvider.loadGpuInfo();
    });
    expect(unrelated, 0);
  });

  testWidgets('AIPage 不因 McpServerProvider 更新而重建 TabBarView', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CurrentServerController>(
            create: (_) => _ActiveServerController(),
          ),
          ChangeNotifierProvider<AIProvider>.value(value: aiProvider),
          ChangeNotifierProvider<McpServerProvider>.value(value: mcpProvider),
          ChangeNotifierProvider<ModelDownloaderProvider>(
            create: (_) => ModelDownloaderProvider(),
          ),
          ChangeNotifierProvider<AgentsProvider>(
            create: (_) => AgentsProvider(),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: AIPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final tabBarViewProbe =
        _RebuildProbe(tester.element(find.byType(TabBarView)));

    final unrelated = await tabBarViewProbe.measure(tester, () async {
      mcpService.servers = const [McpServerDTO(id: 1, name: 'demo-mcp')];
      await mcpProvider.load();
    });
    expect(unrelated, 0);
  });
}
