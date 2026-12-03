import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('database module keeps desktop column list and split detail layout',
      () async {
    final listSource = await File(
      'lib/features/databases/databases_page.dart',
    ).readAsString();
    final detailSource = await File(
      'lib/features/databases/databases_detail_page.dart',
    ).readAsString();
    final sectionsSource = await File(
      'lib/features/databases/widgets/database_detail_sections_widget.dart',
    ).readAsString();

    // 列表按宽度分成 1 到 3 列，桌面宽度用多列排布。
    expect(listSource.contains('final columns = switch (constraints.maxWidth)'),
        isTrue);
    expect(listSource.contains('>= 1360 => 3'), isTrue);
    expect(listSource.contains('>= 820 => 2'), isTrue);
    expect(listSource.contains('AdaptiveWidthContainer('), isTrue);

    // 详情页在宽屏切成左右两栏。
    expect(
        detailSource.contains('final isWide = constraints.maxWidth >= 1080;'),
        isTrue);
    expect(detailSource.contains('child: Row('), isTrue);

    // Redis 状态与信息卡片的排布控件仍在。
    expect(sectionsSource.contains('_RedisStatusGrid'), isTrue);
    expect(sectionsSource.contains('_InfoTile('), isTrue);
  });
}
