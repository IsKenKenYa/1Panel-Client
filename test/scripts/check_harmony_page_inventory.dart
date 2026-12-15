import 'dart:io';

import 'package:path/path.dart' as p;

/// 校验鸿蒙原生页面清单与 `ohos/entry/src/main/ets/native_ui` 下的页面文件一致。
///
/// 清单在 `ohos/entry/src/ohosTest/ets/test/PageInventory.test.ets` 里维护；
/// 页面新增或删除时两边必须同步，否则这个门禁失败。
void main() {
  final root = Directory.current.absolute.path;
  final pageDir = Directory(p.join(root, 'ohos/entry/src/main/ets/native_ui'));
  final testFile = File(
    p.join(root, 'ohos/entry/src/ohosTest/ets/test/PageInventory.test.ets'),
  );
  if (!pageDir.existsSync()) {
    stdout.writeln('找不到鸿蒙页面目录：${pageDir.path}');
    exitCode = 2;
    return;
  }
  if (!testFile.existsSync()) {
    stderr.writeln('找不到鸿蒙页面清单用例：${testFile.path}');
    exitCode = 1;
    return;
  }

  final pageNames = <String>{
    for (final entity in pageDir.listSync(recursive: true).whereType<File>())
      if (entity.path.endsWith('Page.ets'))
        p.basenameWithoutExtension(entity.path),
  };

  final literalPattern = RegExp(r"'([A-Za-z_][A-Za-z0-9_]*)'");
  final listed = <String>{
    for (final match in literalPattern.allMatches(testFile.readAsStringSync()))
      if (match.group(1)!.endsWith('Page')) match.group(1)!,
  };

  final missingInTest = pageNames.difference(listed);
  final staleInTest = listed.difference(pageNames);

  if (missingInTest.isEmpty && staleInTest.isEmpty) {
    stdout.writeln('鸿蒙页面清单一致：${pageNames.length} 个页面。');
    return;
  }
  if (missingInTest.isNotEmpty) {
    stderr.writeln('清单缺少页面：${missingInTest.join('、')}');
  }
  if (staleInTest.isNotEmpty) {
    stderr.writeln('清单多出页面：${staleInTest.join('、')}');
  }
  exitCode = 1;
}
