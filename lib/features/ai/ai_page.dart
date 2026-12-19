import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/ai/agents/widgets/ai_agents_tab_widget.dart';
import 'package:onepanel_client/features/ai/providers/mcp_server_provider.dart';
import 'package:onepanel_client/features/ai/providers/model_downloader_provider.dart';
import 'package:onepanel_client/features/ai/widgets/ai_domain_tab_widget.dart';
import 'package:onepanel_client/features/ai/widgets/ai_gpu_tab_widget.dart';
import 'package:onepanel_client/features/ai/widgets/ai_mcp_tab_widget.dart';
import 'package:onepanel_client/features/ai/widgets/ai_ollama_tab_widget.dart';
import 'package:onepanel_client/features/ai/widgets/model_downloader_tab_widget.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';

import 'package:provider/provider.dart';

import 'providers/ai_provider.dart';

class AIPage extends StatefulWidget {
  const AIPage({super.key});

  @override
  State<AIPage> createState() => _AIPageState();
}

class _AIPageState extends State<AIPage> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return ServerAwarePageScaffold(
      title: l10n.serverModuleAi,
      // 切换服务器后每个分页的数据来源都变了：模型列表、GPU 指标、
      // 模型下载器缓存、MCP 服务列表与智能体账号都要按新连接重读，
      // 只刷新模型列表会让其余分页继续显示上一台服务器的数据。
      onServerChanged: () async {
        final aiProvider = context.read<AIProvider>();
        aiProvider.searchOllamaModels();
        aiProvider.loadGpuInfo();
        context.read<ModelDownloaderProvider>().onServerChanged();
        context.read<McpServerProvider>().load();
      },
      bottom: TabBar(
        controller: _tabController,
        // 六个分页在手机宽度下无法等分，标签会被截断成 "Mode"、"Doma"，
        // 第六个「模型下载」完全不可见。
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        indicatorPadding: const EdgeInsets.symmetric(
          horizontal: 3,
          vertical: 6,
        ),
        tabs: [
          Tab(text: l10n.aiTabModels),
          Tab(text: l10n.aiTabGpu),
          Tab(text: l10n.aiTabModelDownloader),
          Tab(text: l10n.aiTabDomain),
          Tab(text: l10n.aiTabAgents),
          Tab(text: l10n.aiTabMcp),
        ],
      ),
      body: Selector<AIProvider, String?>(
        selector: (_, p) => p.errorMessage,
        builder: (context, errorMessage, child) => PartialErrorToastListener(
          errorMessage: errorMessage,
          hasCachedData: true,
          onRetry: context.read<AIProvider>().clearError,
          child: child!,
        ),
        child: Column(
          children: [
            Selector<AIProvider, bool>(
              selector: (_, p) => p.isLoading,
              builder: (_, isLoading, _) => isLoading
                  ? const LinearProgressIndicator(minHeight: 2)
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  AIOllamaTabWidget(),
                  AIGpuTabWidget(),
                  ModelDownloaderTabWidget(),
                  AIDomainTabWidget(),
                  AIAgentsTabWidget(),
                  AIMcpTabWidget(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
