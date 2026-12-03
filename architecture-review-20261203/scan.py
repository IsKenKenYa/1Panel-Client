import json
import re
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIB = ROOT / "lib"
OUT = Path(__file__).resolve().parent


def dart_files(base: Path) -> list[Path]:
    files = []
    for path in base.rglob("*.dart"):
        name = path.name
        if name.endswith(".g.dart") or name.endswith(".freezed.dart"):
            continue
        if "l10n/generated" in str(path):
            continue
        files.append(path)
    return files


def rel(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def loc(path: Path) -> int:
    try:
        text = path.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        return 0
    return sum(1 for line in text.splitlines() if line.strip() and not line.strip().startswith("//"))


def area_of(path_str: str) -> str:
    parts = path_str.split("/")
    if len(parts) >= 3 and parts[0] == "lib" and parts[1] == "features":
        return "features/" + parts[2]
    if len(parts) >= 3 and parts[0] == "lib":
        return parts[1]
    return parts[0]


files = dart_files(LIB)
loc_by_area = defaultdict(int)
file_locs = {}
for path in files:
    n = loc(path)
    file_locs[rel(path)] = n
    loc_by_area[area_of(rel(path))] += n

largest = sorted(file_locs.items(), key=lambda item: item[1], reverse=True)[:40]

import_re = re.compile(r"^import\s+'([^']+)'", re.MULTILINE)
edges = Counter()
direct_api = defaultdict(set)
direct_repo = defaultdict(set)
feature_cross = Counter()
self_imports = []
for path in files:
    source = rel(path)
    source_area = area_of(source)
    text = path.read_text(encoding="utf-8")
    for target in import_re.findall(text):
        if not target.startswith("package:onepanel_client/"):
            continue
        target_path = "lib/" + target[len("package:onepanel_client/"):]
        target_area = area_of(target_path)
        if target_area == source_area:
            self_imports.append((source, target))
            continue
        edges[(source_area, target_area)] += 1
        if target_area == "api":
            direct_api[source_area].add(source)
        if target_area == "data" and "/repositories/" in target_path:
            direct_repo[source_area].add(source)
        if source_area.startswith("features/") and target_area.startswith("features/"):
            feature_cross[(source_area, target_area)] += 1

feature_sizes = {}
for area in loc_by_area:
    if not area.startswith("features/"):
        continue
    module = area.split("/")[1]
    feature_sizes[module] = feature_sizes.get(module, 0) + loc_by_area[area]

lib_texts = {}
for path in files:
    lib_texts[rel(path)] = path.read_text(encoding="utf-8")

annotations = Counter()
api_methods = Counter()
for path in sorted((LIB / "api" / "v2").glob("*.dart")):
    text = path.read_text(encoding="utf-8")
    for match in re.findall(r"@(GET|POST|PUT|DELETE|PATCH|HEAD)\s*\(", text):
        annotations[match] += 1
    api_methods[path.name] = len(re.findall(r"Future<[^>]+>\s+\w+\s*\(", text))

adoption = Counter()
adoption_specs = {
    "SectionCard": r"SectionCard\(",
    "AppCard": r"AppCard\(",
    "ModuleEmptyStateWidget": r"ModuleEmptyStateWidget\(",
    "AsyncStatePageBodyWidget": r"AsyncStatePageBodyWidget\(",
    "PartialErrorToastListener": r"PartialErrorToastListener\(",
    "SnackBarUtils": r"SnackBarUtils\.",
    "ErrorMessageUtils": r"ErrorMessageUtils\.",
    "AdaptiveWidthContainer": r"AdaptiveWidthContainer\(",
    "AppSkeleton": r"AppSkeleton",
    "ListTile": r"ListTile\(",
    "Card": r"\bCard\(",
    "TabBar": r"\bTabBar\(",
    "SegmentedButton": r"SegmentedButton",
    "ModalBottomSheet": r"showModalBottomSheet",
    "DioInstantiation": r"\bDio\(",
    "http_package_import": r"package:http/http\.dart",
    "on_catch": r"on\s+\w[\w<>?, ]*\s+catch",
    "plain_catch": r"catch\s*\(e(?:rror)?\)",
}
for name, pattern in adoption_specs.items():
    regex = re.compile(pattern)
    adoption[name] = sum(len(regex.findall(text)) for text in lib_texts.values())

class_re = re.compile(r"class\s+(\w+)")
class_locations = defaultdict(list)
for path in files:
    text = path.read_text(encoding="utf-8")
    for name in class_re.findall(text):
        class_locations[name].append(rel(path))
duplicate_classes = {name: locs for name, locs in class_locations.items() if len(locs) > 1}

patterns = {}
pattern_specs = {
    "showSnackBar": r"ScaffoldMessenger\.of\([^)]*\)\.showSnackBar",
    "showSnackBarAny": r"\.showSnackBar",
    "print": r"\bprint\(",
    "debugPrint": r"\bdebugPrint\(",
    "hardcoded_color": r"Color\(0x",
    "colors_const": r"Colors\.",
    "edgeinsets_all_number": r"EdgeInsets\.all\([0-9]+",
    "method_channel": r"MethodChannel\(",
    "try_block": r"\btry\s*\{",
    "catch_any": r"catch\s*\(",
    "ignore_lint": r"// ignore",
    "todo": r"TODO",
    "fixme": r"FIXME",
    "hack": r"HACK",
    "deprecated_word": r"deprecated|Deprecated",
    "legacy_word": r"legacy|Legacy",
    "compat_word": r"兼容",
    "navigator_push": r"Navigator\.(?:of\([^)]*\)\.)?push",
    "setState": r"setState\(",
    "provider_watch": r"context\.watch",
    "provider_read": r"context\.read",
    "dynamic_type": r"\bdynamic\b",
    "todo_comment": r"//\s*TODO",
}
lib_texts = {}
for path in files:
    lib_texts[rel(path)] = path.read_text(encoding="utf-8")

for name, pattern in pattern_specs.items():
    regex = re.compile(pattern)
    total = sum(len(regex.findall(text)) for text in lib_texts.values())
    patterns[name] = total

provider_files = [p for p in file_locs if "provider" in Path(p).name]
change_notifier_classes = sum(
    1 for text in lib_texts.values() if "extends ChangeNotifier" in text
)
uses_method_channel_outside_core = [
    p for p, text in lib_texts.items() if "MethodChannel(" in text and not p.startswith("lib/core/channel")
]

route_constants = 0
route_file = ROOT / "lib/config/app_route_constants.dart"
if route_file.exists():
    route_constants = len(re.findall(r"static const String\s+\w+", route_file.read_text(encoding="utf-8")))

test_files = list((ROOT / "test").rglob("*.dart"))
test_loc = sum(loc(p) for p in test_files)
skips = 0
for p in test_files:
    text = p.read_text(encoding="utf-8", errors="ignore")
    skips += len(re.findall(r"skip\s*:", text))

l10n_arb = list((ROOT / "lib/l10n").rglob("*.arb"))
l10n_keys = 0
for p in l10n_arb:
    try:
        data = json.loads(p.read_text(encoding="utf-8"))
        l10n_keys += len([k for k in data if not k.startswith("@")])
    except json.JSONDecodeError:
        pass

feature_detail = {}
for module_dir in sorted((LIB / "features").iterdir()):
    if not module_dir.is_dir():
        continue
    module_files = [
        p for p in module_dir.rglob("*.dart")
        if not p.name.endswith(".g.dart") and not p.name.endswith(".freezed.dart")
    ]
    subdirs = sorted({p.parent.name for p in module_files})
    feature_detail[module_dir.name] = {
        "files": len(module_files),
        "loc": sum(loc(p) for p in module_files),
        "subdirs": subdirs,
        "providers": len([p for p in module_files if "providers" in p.parts or p.name.endswith("_provider.dart")]),
        "pages": len([p for p in module_files if "pages" in p.parts or p.name.endswith("_page.dart")]),
        "widgets": len([p for p in module_files if p.name.endswith("_widget.dart") or p.name.endswith("_sheet.dart")]),
        "max_file_loc": max((loc(p) for p in module_files), default=0),
    }

platform_totals = {}
for folder in ["android", "ios", "macos", "linux", "windows", "ohos", "web", "shared"]:
    base = ROOT / folder
    if not base.exists():
        continue
    total = 0
    count = 0
    for path in base.rglob("*"):
        if not path.is_file():
            continue
        if "oh_modules" in path.parts or "build" in path.parts or "Pods" in path.parts or ".dart_tool" in path.parts:
            continue
        if path.suffix.lower() not in {".swift", ".ets", ".ts", ".cs", ".dart", ".kt", ".java", ".m", ".mm", ".cpp", ".h", ".xaml"}:
            continue
        try:
            total += sum(1 for line in path.read_text(encoding="utf-8", errors="ignore").splitlines() if line.strip())
            count += 1
        except OSError:
            pass
    platform_totals[folder] = {"files": count, "loc": total}

result = {
    "lib_files": len(files),
    "lib_loc": sum(file_locs.values()),
    "loc_by_area": dict(sorted(loc_by_area.items(), key=lambda item: item[1], reverse=True)),
    "largest_files": largest,
    "feature_sizes": dict(sorted(feature_sizes.items(), key=lambda item: item[1], reverse=True)),
    "import_edges": {f"{a}->{b}": n for (a, b), n in sorted(edges.items(), key=lambda item: item[1], reverse=True)},
    "direct_api_imports": {area: sorted(files) for area, files in sorted(direct_api.items())},
    "direct_repository_imports": {area: sorted(files) for area, files in sorted(direct_repo.items())},
    "feature_cross_imports": {f"{a}->{b}": n for (a, b), n in sorted(feature_cross.items(), key=lambda item: item[1], reverse=True)},
    "self_imports": len(self_imports),
    "http_annotations": dict(annotations),
    "api_method_counts": dict(sorted(api_methods.items(), key=lambda item: item[1], reverse=True)),
    "duplicate_class_count": len(duplicate_classes),
    "duplicate_classes_sample": {name: locs for name, locs in sorted(duplicate_classes.items(), key=lambda item: len(item[1]), reverse=True)[:40]},
    "patterns": patterns,
    "adoption": dict(adoption),
    "feature_detail": feature_detail,
    "provider_files": len(provider_files),
    "change_notifier_classes": change_notifier_classes,
    "method_channel_outside_core": uses_method_channel_outside_core,
    "route_constants": route_constants,
    "test_files": len(test_files),
    "test_loc": test_loc,
    "test_skip_markers": skips,
    "l10n_arb_files": [rel(p) for p in l10n_arb],
    "l10n_keys": l10n_keys,
    "platform_totals": platform_totals,
}

(OUT / "metrics.json").write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")

lines = []
lines.append("# 自动扫描指标\n")
lines.append(f"- lib 非生成 Dart 文件：{len(files)}")
lines.append(f"- lib 非生成逻辑行：{sum(file_locs.values())}")
lines.append(f"- test Dart 文件：{len(test_files)}，逻辑行：{test_loc}")
lines.append(f"- provider 文件名匹配：{len(provider_files)}，ChangeNotifier 子类文件：{change_notifier_classes}")
lines.append(f"- 路由常量：{route_constants}，l10n key：{l10n_keys}（{len(l10n_arb)} 个 arb）")
lines.append(f"- API 注解：{dict(annotations)}")
lines.append(f"- 同名类（跨文件重复定义）：{len(duplicate_classes)}")
lines.append("")
lines.append("## 分区逻辑行\n")
for area, n in sorted(loc_by_area.items(), key=lambda item: item[1], reverse=True)[:40]:
    lines.append(f"- {area}: {n}")
lines.append("")
lines.append("## 最大文件\n")
for path, n in largest[:30]:
    lines.append(f"- {path}: {n}")
lines.append("")
lines.append("## 代码模式计数\n")
for name, n in patterns.items():
    lines.append(f"- {name}: {n}")
lines.append("")
lines.append("## 直接 import lib/api 的功能区文件数\n")
for area, paths in sorted(direct_api.items()):
    lines.append(f"- {area}: {len(paths)}")
lines.append("")
lines.append("## 功能模块之间 import 次数前 40\n")
for key, n in list(sorted(feature_cross.items(), key=lambda item: item[1], reverse=True))[:40]:
    lines.append(f"- {key[0]} -> {key[1]}: {n}")
lines.append("")
lines.append("## 个平台代码行\n")
for folder, data in platform_totals.items():
    lines.append(f"- {folder}: {data['files']} 文件 / {data['loc']} 行")
(OUT / "metrics.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
print("written")
