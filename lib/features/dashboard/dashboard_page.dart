import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import '../../core/i18n/l10n_x.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/page_visibility_listener.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';
import 'widgets/widgets.dart';
import 'dashboard_provider.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final provider = context.read<DashboardProvider>();
    return ServerAwarePageScaffold(
      title: l10n.dashboardTitle,
      actions: [
        // 自动刷新设置
        PopupMenuButton<Duration>(
          icon: const Icon(Icons.timer),
          tooltip: l10n.dashboardRefreshInterval,
          onSelected: (duration) {
            context.read<DashboardProvider>().setRefreshInterval(duration);
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: const Duration(seconds: 3),
              child: Text(l10n.dashboardInterval3s),
            ),
            PopupMenuItem(
              value: const Duration(seconds: 5),
              child: Text(l10n.dashboardInterval5s),
            ),
            PopupMenuItem(
              value: const Duration(seconds: 10),
              child: Text(l10n.dashboardInterval10s),
            ),
            PopupMenuItem(
              value: const Duration(seconds: 30),
              child: Text(l10n.dashboardInterval30s),
            ),
            PopupMenuItem(
              value: const Duration(minutes: 1),
              child: Text(l10n.dashboardInterval1m),
            ),
          ],
        ),
        IconButton(
          icon: const Icon(Icons.refresh_outlined),
          tooltip: l10n.commonRefresh,
          onPressed: () => context.read<DashboardProvider>().refresh(),
        ),
      ],
      body: PageVisibilityListener(
        key: ObjectKey(provider),
        onChanged: (visible) => provider.setPageVisible(this, visible),
        child: const _DashboardBody(),
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody();

  @override
  Widget build(BuildContext context) {
    final (status, error) = context.select((DashboardProvider provider) =>
        (provider.status, provider.errorMessage));
    switch (status) {
      case DashboardStatus.initial:
      case DashboardStatus.loading:
        return const DashboardLoadingView();
      case DashboardStatus.error:
        return ModuleErrorStateWidget(
          message: error,
          onRetry: context.read<DashboardProvider>().refresh,
        );
      case DashboardStatus.loaded:
        return PartialErrorToastListener(
          errorMessage: error,
          hasCachedData: PageVisibilityListener.routeIsVisible(context),
          onRetry: context.read<DashboardProvider>().refresh,
          child: const _DashboardContent(),
        );
    }
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent();

  @override
  Widget build(BuildContext context) {
    final spec = AdaptiveLayoutSpec.of(context);
    return RefreshIndicator(
      onRefresh: context.read<DashboardProvider>().refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: spec.pagePadding,
        child: AdaptiveWidthContainer(
          maxWidth: spec.dashboardMaxWidth,
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = SizedBox(height: 16);
              final shortcuts = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const QuickActionsCard(),
                  gap,
                  Builder(
                    builder: (context) => ActivityCard(
                      activities: context.select(
                        (DashboardProvider p) => p.activities,
                      ),
                    ),
                  ),
                ],
              );

              if (constraints.maxWidth >= 1080) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HealthOverviewSection(),
                          gap,
                          _ResourceOverviewSection(),
                          _DiskPartitionsSection(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _NetworkSpeedSection(),
                          gap,
                          _TopProcessesSection(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _ServerInfoSection(),
                          gap,
                          shortcuts,
                        ],
                      ),
                    ),
                  ],
                );
              }

              const main = _DashboardMetrics();
              if (constraints.maxWidth < 840) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [main, gap, shortcuts],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(flex: 2, child: main),
                  const SizedBox(width: 16),
                  Expanded(child: shortcuts),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HealthOverviewSection extends StatelessWidget {
  const _HealthOverviewSection();

  @override
  Widget build(BuildContext context) {
    context.select(
      (DashboardProvider p) => (
        p.data.cpuPercent,
        p.data.memoryPercent,
        p.data.diskPercent,
        p.data.load,
      ),
    );
    return HealthOverviewGrid(data: context.read<DashboardProvider>().data);
  }
}

class _ResourceOverviewSection extends StatelessWidget {
  const _ResourceOverviewSection();

  @override
  Widget build(BuildContext context) {
    context.select(
      (DashboardProvider p) => (
        p.data.cpuPercent,
        p.data.memoryPercent,
        p.data.diskPercent,
        p.data.memoryUsage,
        p.data.diskUsage,
      ),
    );
    return ResourceCard(data: context.read<DashboardProvider>().data);
  }
}

class _NetworkSpeedSection extends StatelessWidget {
  const _NetworkSpeedSection();

  @override
  Widget build(BuildContext context) {
    context.select(
      (DashboardProvider p) => (
        p.data.netBytesSent,
        p.data.netBytesRecv,
        p.data.uploadSpeedBytesPerSec,
        p.data.downloadSpeedBytesPerSec,
        p.data.uploadSpeedHistory,
        p.data.downloadSpeedHistory,
        p.data.lastUpdated,
      ),
    );
    return NetworkSpeedCard(data: context.read<DashboardProvider>().data);
  }
}

class _DiskPartitionsSection extends StatelessWidget {
  const _DiskPartitionsSection();

  @override
  Widget build(BuildContext context) {
    final disks = context.select((DashboardProvider p) => p.data.disks);
    if (disks.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        DiskPartitionsCard(disks: disks),
      ],
    );
  }
}

class _ServerInfoSection extends StatelessWidget {
  const _ServerInfoSection();

  @override
  Widget build(BuildContext context) {
    context.select(
      (DashboardProvider p) => (
        p.data.systemInfo,
        p.data.uptimeSeconds,
        p.data.uptime,
        p.data.load,
        p.data.load5,
        p.data.load15,
        p.data.lastUpdated,
      ),
    );
    return ServerInfoCard(data: context.read<DashboardProvider>().data);
  }
}

class _TopProcessesSection extends StatelessWidget {
  const _TopProcessesSection();

  @override
  Widget build(BuildContext context) {
    final (cpu, memory, loading) = context.select(
      (DashboardProvider p) => (
        p.data.topCpuProcesses,
        p.data.topMemoryProcesses,
        p.isLoadingTopProcesses &&
            p.data.topCpuProcesses.isEmpty &&
            p.data.topMemoryProcesses.isEmpty,
      ),
    );
    return TopProcessesCard(
      cpuProcesses: cpu,
      memoryProcesses: memory,
      isLoading: loading,
      onRefresh: context.read<DashboardProvider>().loadTopProcesses,
    );
  }
}

class _DashboardMetrics extends StatelessWidget {
  const _DashboardMetrics();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HealthOverviewSection(),
        SizedBox(height: 16),
        _ResourceOverviewSection(),
        SizedBox(height: 16),
        _NetworkSpeedSection(),
        _DiskPartitionsSection(),
        SizedBox(height: 16),
        _ServerInfoSection(),
        SizedBox(height: 16),
        _TopProcessesSection(),
      ],
    );
  }
}
