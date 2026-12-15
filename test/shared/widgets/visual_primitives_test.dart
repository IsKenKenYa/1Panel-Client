import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

void main() {
  Widget wrap(Widget child, {bool disableAnimations = false}) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('zh'),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(body: child),
      ),
    );
  }

  testWidgets('AppSkeletonCard 在减弱动态效果模式下可平稳 pumpAndSettle', (tester) async {
    await tester.pumpWidget(
      wrap(const AppSkeletonCard(lines: 3), disableAnimations: true),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppSkeletonCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('OsDistroKind.detect 能识别常见 Linux 发行版与系统平台', () {
    expect(
      OsDistroKind.detect(os: 'Linux', platform: 'Ubuntu'),
      OsDistroKind.ubuntu,
    );
    expect(
      OsDistroKind.detect(os: 'Linux', platform: 'Debian GNU/Linux'),
      OsDistroKind.debian,
    );
    expect(
      OsDistroKind.detect(os: 'Linux', platform: 'CentOS Stream'),
      OsDistroKind.centos,
    );
    expect(
      OsDistroKind.detect(os: 'Linux', platform: 'Rocky Linux'),
      OsDistroKind.rocky,
    );
    expect(
      OsDistroKind.detect(os: 'Linux', platform: 'AlmaLinux'),
      OsDistroKind.alma,
    );
    expect(
      OsDistroKind.detect(os: 'Linux', platform: 'Arch Linux'),
      OsDistroKind.arch,
    );
    expect(
      OsDistroKind.detect(os: 'Linux', platform: 'Alpine Linux'),
      OsDistroKind.alpine,
    );
    expect(
      OsDistroKind.detect(os: 'Linux', platform: 'openSUSE'),
      OsDistroKind.openSuse,
    );
    expect(
      OsDistroKind.detect(os: 'Windows', platform: 'Microsoft Windows'),
      OsDistroKind.windows,
    );
    expect(
      OsDistroKind.detect(os: 'Darwin', platform: 'macOS'),
      OsDistroKind.darwin,
    );
    expect(
      OsDistroKind.detect(os: 'Unknown', platform: null),
      OsDistroKind.linux,
    );
  });

  testWidgets('OsDistroBadge 与 SmoothAreaChart、AnimatedLinearMeter 渲染正常', (
    tester,
  ) async {
    final now = DateTime(2026, 11, 28, 12, 0, 10);
    await tester.pumpWidget(
      wrap(
        Column(
          children: [
            OsDistroBadge.fromSystemInfo(os: 'Linux', platform: 'Ubuntu'),
            const AnimatedLinearMeter(percent: 64.5, color: Colors.green),
            SmoothAreaChart(
              now: now,
              series: [
                SmoothAreaSeries(
                  color: Colors.blue,
                  points: [
                    SmoothChartPoint(
                      time: now.subtract(const Duration(seconds: 10)),
                      value: 1024,
                    ),
                    SmoothChartPoint(
                      time: now.subtract(const Duration(seconds: 5)),
                      value: 4096,
                    ),
                    SmoothChartPoint(time: now, value: 2048),
                  ],
                ),
              ],
            ),
          ],
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OsDistroBadge), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(SmoothAreaChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SmoothAreaChart 的曲线绘制由 RepaintBoundary 隔离重绘', (tester) async {
    final now = DateTime(2026, 11, 28, 12, 0, 10);
    await tester.pumpWidget(
      wrap(
        SmoothAreaChart(
          now: now,
          series: [
            SmoothAreaSeries(
              color: Colors.blue,
              points: [
                SmoothChartPoint(
                  time: now.subtract(const Duration(seconds: 5)),
                  value: 4096,
                ),
                SmoothChartPoint(time: now, value: 2048),
              ],
            ),
          ],
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SmoothAreaChart), findsOneWidget);
    final chartPaint = find.descendant(
      of: find.byType(SmoothAreaChart),
      matching: find.byType(CustomPaint),
    );
    expect(chartPaint, findsOneWidget);
    Widget? nearestAncestor;
    tester.element(chartPaint).visitAncestorElements((ancestor) {
      nearestAncestor = ancestor.widget;
      return false;
    });
    expect(nearestAncestor, isA<RepaintBoundary>());
    expect(tester.takeException(), isNull);
  });

  testWidgets('TextPreviewSheet 支持切换行号显示', (tester) async {
    await tester.pumpWidget(
      wrap(
        const TextPreviewSheet(
          title: 'config.yaml',
          content: 'port: 8080\nmode: release',
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1'), findsNothing);
    await tester.tap(find.byIcon(Icons.format_list_numbered_rounded));
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('port: 8080'), findsOneWidget);
  });
}
