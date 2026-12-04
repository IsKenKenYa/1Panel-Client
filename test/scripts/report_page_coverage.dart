import 'dart:io';

import 'package:path/path.dart' as p;

/// 统计页面与用例的对应关系，只输出报告，不阻断提交。
///
/// 口径：
/// - Dart 页面：`lib/features` 下 `*_page.dart` 与 `lib/features/*/pages/*.dart`，以及 `lib/ui` 下的页面文件。
/// - 原生页面：iOS 与 macOS 的 `*Page*.swift` 或 `*View*.swift`；Windows 的 `*Page*.cs`；鸿蒙的 `*Page*.ets`。
/// - 用例证据：页面声明的主类名或文件名主干出现在测试目录里的 `*_test.dart` / `*.swift` / `*.cs` / `*.ets`。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final strict = args.contains('--strict');
  final strictNative = args.contains('--strict-native');

  final dartPages = _dartPages(root);
  final dartTests = _readFiles(Directory(p.join(root, 'test')));
  final dartCovered = <String>{};
  final dartMissing = <String>[];
  for (final page in dartPages) {
    final names = _pageClassNames(File(page).readAsStringSync());
    final keys = <String>{
      p.basenameWithoutExtension(page),
      ...names,
    };
    final hit = dartTests.any((content) => keys.any(content.contains));
    if (hit) {
      dartCovered.add(page);
    } else {
      dartMissing.add(page);
    }
  }

  stdout.writeln('Dart 页面：${dartPages.length} 个');
  stdout.writeln('有用例：${dartCovered.length} 个');
  stdout.writeln('缺用例：${dartMissing.length} 个');
  for (final page in dartMissing) {
    stdout.writeln('  缺用例 $page');
  }

  final platforms = <String, _NativePlatform>{
    'iOS': _NativePlatform(
      pageDirs: <String>['ios/Runner/UI'],
      pageSuffixes: <String>['Page.swift', 'View.swift'],
      testDirs: <String>['ios/RunnerTests', 'ios/RunnerUITests'],
    ),
    'macOS': _NativePlatform(
      pageDirs: <String>['macos/Runner/UI'],
      pageSuffixes: <String>['Page.swift', 'View.swift'],
      testDirs: <String>['macos/RunnerTests'],
    ),
    'Windows': _NativePlatform(
      pageDirs: <String>['windows/runner/native_host'],
      pageSuffixes: <String>['Page.cs'],
      testDirs: <String>['windows/runner/native_host/OnePanelNativeHost.Tests'],
    ),
    'HarmonyOS': _NativePlatform(
      pageDirs: <String>['ohos/entry/src/main/ets/native_ui'],
      pageSuffixes: <String>['Page.ets'],
      testDirs: <String>['ohos/entry/src/ohosTest'],
    ),
  };

  var nativeMissing = 0;
  for (final entry in platforms.entries) {
    final platform = entry.value;
    final pages = <String>[];
    for (final dir in platform.pageDirs) {
      final directory = Directory(p.join(root, dir));
      if (!directory.existsSync()) {
        continue;
      }
      for (final entity in directory.listSync(recursive: true).whereType<File>()) {
        if (platform.pageSuffixes.any(entity.path.endsWith)) {
          pages.add(entity.path);
        }
      }
    }
    final testContents = <String>[
      for (final dir in platform.testDirs)
        ..._readFiles(Directory(p.join(root, dir))),
    ];
    final missing = <String>[];
    final typePattern = RegExp(r'(?:class|struct|enum)\s+([A-Za-z_][A-Za-z0-9_]*)');
    for (final page in pages) {
      final declaredNames = <String>{p.basenameWithoutExtension(page)};
      final source = File(page).readAsStringSync();
      for (final match in typePattern.allMatches(source)) {
        declaredNames.add(match.group(1)!);
      }
      final hit = testContents.any(
        (content) => declaredNames.any(content.contains),
      );
      if (!hit) {
        missing.add(page);
      }
    }
    nativeMissing += missing.length;
    stdout.writeln('${entry.key} 原生页面：${pages.length} 个，缺用例 ${missing.length} 个');
    for (final page in missing.take(20)) {
      stdout.writeln('  缺用例 ${p.relative(page, from: root)}');
    }
    if (missing.length > 20) {
      stdout.writeln('  …… 其余 ${missing.length - 20} 个见脚本输出');
    }
  }

  if (strict && dartMissing.isNotEmpty) {
    stderr.writeln('还有 ${dartMissing.length} 个 Dart 页面没有用例');
    exitCode = 1;
  }
  if (strictNative && nativeMissing > 0) {
    stderr.writeln('还有 $nativeMissing 个原生页面没有用例');
    exitCode = 1;
  }
}

List<String> _dartPages(String root) {
  final pages = <String>{};
  final pageClassPattern = RegExp(r'class\s+\w+Page\b');
  for (final entity in Directory(p.join(root, 'lib/features'))
      .listSync(recursive: true)
      .whereType<File>()) {
    if (!entity.path.endsWith('.dart')) {
      continue;
    }
    final name = p.basename(entity.path);
    final looksLikePage =
        name.endsWith('_page.dart') || entity.path.contains('/pages/');
    if (!looksLikePage) {
      continue;
    }
    if (!pageClassPattern.hasMatch(entity.readAsStringSync())) {
      continue;
    }
    pages.add(entity.path);
  }
  for (final entity in Directory(p.join(root, 'lib/ui'))
      .listSync(recursive: true)
      .whereType<File>()) {
    if (entity.path.endsWith('page.dart') || entity.path.endsWith('_page.dart')) {
      pages.add(entity.path);
    }
  }
  return pages.toList()..sort();
}

List<String> _readFiles(Directory dir) {
  if (!dir.existsSync()) {
    return const <String>[];
  }
  return <String>[
    for (final entity in dir.listSync(recursive: true).whereType<File>())
      if (entity.path.endsWith('.dart') ||
          entity.path.endsWith('.swift') ||
          entity.path.endsWith('.cs') ||
          entity.path.endsWith('.ets'))
        entity.readAsStringSync(),
  ];
}

Set<String> _pageClassNames(String source) {
  return <String>{
    for (final match
        in RegExp(r'class\s+([A-Za-z_][A-Za-z0-9_]*)').allMatches(source))
      match.group(1)!,
  };
}

class _NativePlatform {
  final List<String> pageDirs;
  final List<String> pageSuffixes;
  final List<String> testDirs;

  const _NativePlatform({
    required this.pageDirs,
    required this.pageSuffixes,
    required this.testDirs,
  });
}
