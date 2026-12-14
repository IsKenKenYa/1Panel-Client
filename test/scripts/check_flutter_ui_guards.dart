import 'dart:io';

const int _maxCodeLines = 1500;

const List<String> _allLibRoots = <String>['lib'];
const List<String> _apiIsolationRoots = <String>[
  'lib/features',
  'lib/pages',
  'lib/ui',
];
const List<String> _noRawDioRoots = <String>[
  'lib/features',
  'lib/pages',
  'lib/data/panels',
  'lib/data/repositories',
  'lib/core/channel',
  'lib/core/services',
];

const Set<String> _dialogPrimitivePaths = <String>{
  'lib/shared/widgets/forms/app_form_dialog.dart',
  'lib/shared/widgets/forms/app_form_panel.dart',
  'lib/shared/widgets/forms/app_form_sheet.dart',
  'lib/shared/widgets/operations/confirm_action_sheet_widget.dart',
  'lib/shared/widgets/text_preview_sheet.dart',
};

const Set<String> _snackBarPrimitivePaths = <String>{
  'lib/core/utils/snackbar_utils.dart',
};

const Set<String> _legacyRawDialogFiles = <String>{};

const Set<String> _legacyRawScaffoldMessengerFiles = <String>{};

const Set<String> _legacyOversizedFiles = <String>{};

const Set<String> _legacyDirectApiImportFiles = <String>{};

/// 语义状态色必须走 AppDesignTokens 或 ColorScheme；仅主题种子色板与图表参考线序列保留 Material 命名色。
const Set<String> _rawStatusColorAllowedFiles = <String>{
  'lib/features/settings/pages/theme_settings_page.dart',
  'lib/features/monitoring/widgets/monitor_chart.dart',
};

const Map<String, int> _rawUiBaselineCeilings = <String, int>{
  'Card(': 104,
  'ListTile(': 114,
  'Scaffold(': 112,
};

final RegExp _rawDialogPattern = RegExp(
  r'\b(?:showDialog|showModalBottomSheet|showGeneralDialog)\s*[<(\s]|\b(?:AlertDialog|SimpleDialog|Dialog)\s*[.(]',
);
final RegExp _rawScaffoldMessengerPattern = RegExp(r'\bScaffoldMessenger\.of\(');
final RegExp _rawSnackBarPattern = RegExp(r'\bSnackBar\s*\(');
final RegExp _rawDioPattern = RegExp(r'\bDio\s*\(');
final RegExp _dioEscapePattern = RegExp(r'\.dio\b');
final RegExp _repoDirectHttpPattern = RegExp(r'\bclient\.(?:get|post|put|delete)\s*[(<]');
final RegExp _rawCardPattern = RegExp(r'\bCard\s*\(');
final RegExp _rawListTilePattern = RegExp(r'\bListTile\s*\(');
final RegExp _rawScaffoldPattern = RegExp(r'\bScaffold\s*\(');
final RegExp _rawStatusColorPattern = RegExp(
  r'\bColors\.(?:red|green|orange|amber|redAccent|blue|indigo|teal|cyan|lightBlue|lightGreen|lime|yellow|deepOrange|pink|purple|deepPurple|brown|blueGrey|grey)\b',
);
final RegExp _directApiImportPattern = RegExp(r'''import\s+['"].*api/v2/''');
final RegExp _directDioImportPattern = RegExp(
  r'''import\s+['"]package:dio/dio\.dart['"]''',
);
final RegExp _allowedApiLayerFilePattern = RegExp(
  r'(_service|_repository|_provider|_datasource|_controller|_mixin|_provider_[a-z0-9_]+_part)\.dart$',
);

List<File> _collectDartFiles(List<String> roots) {
  final seen = <String>{};
  final result = <File>[];
  for (final root in roots) {
    final directory = Directory(root);
    if (!directory.existsSync()) continue;
    final files = directory
        .listSync(recursive: true, followLinks: false)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => !file.path.endsWith('.g.dart'))
        .where((file) => !file.path.endsWith('.freezed.dart'))
        .where((file) => !file.path.replaceAll('\\', '/').startsWith('lib/l10n/generated/'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final path = file.path.replaceAll('\\', '/');
      if (seen.add(path)) {
        result.add(file);
      }
    }
  }
  return result;
}

void main() {
  final failures = <String>[];
  final existingLibFiles = <String>{};

  for (final file in _collectDartFiles(_allLibRoots)) {
    final path = file.path.replaceAll('\\', '/');
    existingLibFiles.add(path);
    final lines = file.readAsLinesSync();
    final codeLoc = _countCodeLines(lines);

    if (codeLoc > _maxCodeLines && !_legacyOversizedFiles.contains(path)) {
      failures.add('$path 超出 $_maxCodeLines LOC 上限 (当前 $codeLoc 行)');
    } else if (codeLoc <= _maxCodeLines && _legacyOversizedFiles.contains(path)) {
      failures.add('$path 已降至 $_maxCodeLines LOC 以下，请从 _legacyOversizedFiles 移除');
    }

    if (!_dialogPrimitivePaths.contains(path) &&
        !_legacyRawDialogFiles.contains(path)) {
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        if (_rawDialogPattern.hasMatch(lines[i])) {
          failures.add(
            '$path:${i + 1} 禁止直接调用 showDialog / showModalBottomSheet / AlertDialog / Dialog，'
            '请复用 AppFormDialog / AppFormPanel / showAppDialog / showAppTextInputDialog / showAdaptiveFormPanel / ConfirmActionSheetWidget / TextPreviewSheet',
          );
        }
      }
    }

    if (!_snackBarPrimitivePaths.contains(path) &&
        !_legacyRawScaffoldMessengerFiles.contains(path)) {
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        if (_rawScaffoldMessengerPattern.hasMatch(lines[i]) ||
            _rawSnackBarPattern.hasMatch(lines[i])) {
          failures.add(
            '$path:${i + 1} 禁止直接调用 ScaffoldMessenger.of 或构造 SnackBar，请使用 SnackBarUtils',
          );
        }
      }
    }

    if ((path.startsWith('lib/features/') || path.startsWith('lib/pages/')) &&
        !_rawStatusColorAllowedFiles.contains(path)) {
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        if (_rawStatusColorPattern.hasMatch(lines[i])) {
          failures.add(
            '$path:${i + 1} 禁止直接使用 Material 状态命名色，请改用 AppDesignTokens 或 ColorScheme',
          );
        }
      }
    }
  }

  for (final file in _collectDartFiles(_noRawDioRoots)) {
    final path = file.path.replaceAll('\\', '/');
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].trimLeft().startsWith('//')) continue;
      if (_rawDioPattern.hasMatch(lines[i])) {
        failures.add(
          '$path:${i + 1} 禁止直接实例化 Dio()，请复用 ApiClientManager / DioClient / PanelHttpClient',
        );
      }
      if (_dioEscapePattern.hasMatch(lines[i])) {
        failures.add(
          '$path:${i + 1} 禁止逃逸访问 .dio 实例，请直接调用 DioClient 封装方法',
        );
      }
    }
  }

  for (final file in _collectDartFiles(_apiIsolationRoots)) {
    final path = file.path.replaceAll('\\', '/');
    if (_allowedApiLayerFilePattern.hasMatch(path) ||
        _legacyDirectApiImportFiles.contains(path)) {
      continue;
    }
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].trimLeft().startsWith('//')) continue;
      if (_directApiImportPattern.hasMatch(lines[i])) {
        failures.add('$path:${i + 1} UI 层禁止直接导入 api/v2/，请通过 Service/Repository 访问');
      }
      if (_directDioImportPattern.hasMatch(lines[i])) {
        failures.add('$path:${i + 1} UI 层禁止直接导入 package:dio/dio.dart，请通过 Service/Repository 访问');
      }
    }
  }

  for (final file in _collectDartFiles(const <String>['lib/data/repositories'])) {
    final path = file.path.replaceAll('\\', '/');
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].trimLeft().startsWith('//')) continue;
      if (_repoDirectHttpPattern.hasMatch(lines[i])) {
        failures.add(
          '$path:${i + 1} Repository 禁止绕过 *V2Api 直接调用 client.get/post，请复用对应 API 客户端',
        );
      }
    }
  }

  var cardCount = 0;
  var listTileCount = 0;
  var scaffoldCount = 0;
  for (final file in _collectDartFiles(const <String>['lib/features', 'lib/pages'])) {
    for (final line in file.readAsLinesSync()) {
      if (line.trimLeft().startsWith('//')) continue;
      if (_rawCardPattern.hasMatch(line)) cardCount++;
      if (_rawListTilePattern.hasMatch(line)) listTileCount++;
      if (_rawScaffoldPattern.hasMatch(line)) scaffoldCount++;
    }
  }
  final actualCounts = <String, int>{
    'Card(': cardCount,
    'ListTile(': listTileCount,
    'Scaffold(': scaffoldCount,
  };
  for (final entry in _rawUiBaselineCeilings.entries) {
    final actual = actualCounts[entry.key]!;
    if (actual > entry.value) {
      failures.add(
        'lib/features 与 lib/pages 中手写 ${entry.key} 数量超出基线上限 ($actual > ${entry.value})，请复用共享组件',
      );
    }
  }

  for (final file in _legacyOversizedFiles) {
    if (!existingLibFiles.contains(file)) {
      failures.add('超大文件基线中已不存在的文件请移除: $file');
    }
  }

  if (failures.isNotEmpty) {
    for (final failure in failures) {
      stderr.writeln(failure);
    }
    stderr.writeln('Flutter UI 复用与分层守卫检查失败: ${failures.length} 项');
    exitCode = 1;
    return;
  }

  stdout.writeln('Flutter UI 复用与分层守卫检查通过: ${existingLibFiles.length} 个文件');
}

int _countCodeLines(List<String> lines) {
  var count = 0;
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('//')) continue;
    count++;
  }
  return count;
}
