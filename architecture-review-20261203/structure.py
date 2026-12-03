import json
import re
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIB = ROOT / "lib"
OUT = Path(__file__).resolve().parent


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8", errors="ignore")


def loc(path: Path) -> int:
    return sum(1 for line in read(path).splitlines() if line.strip() and not line.strip().startswith("//"))


repo_files = sorted((LIB / "data" / "repositories").glob("*.dart"))
repo_detail = {}
for path in repo_files:
    text = read(path)
    methods = re.findall(r"\n\s+(?:Future<[^\n]+>|[\w<>,? ]+)\s+(\w+)\s*\(", text)
    api_lines = len(re.findall(r"\b_?api\.", text)) + len(re.findall(r"\b_api\.", text))
    ensure = "ensureApi" in text
    repo_detail[path.name] = {
        "loc": loc(path),
        "methods": len(methods),
        "api_call_lines": api_lines,
        "has_ensure": ensure,
        "method_names": methods[:12],
    }

provider_files = sorted(p for p in LIB.rglob("*.dart") if "provider" in p.name and not p.name.endswith(".g.dart"))
provider_detail = {}
for path in provider_files:
    text = read(path)
    imports = re.findall(r"^import\s+'([^']+)'", text, re.MULTILINE)
    uses_service = [i for i in imports if "_service" in i]
    uses_repo = [i for i in imports if "repositor" in i]
    uses_api = [i for i in imports if "/api/" in i or "api/v2" in i]
    uses_provider = [i for i in imports if "provider" in i and "provider" not in path.name]
    provider_detail[path.relative_to(ROOT).as_posix()] = {
        "loc": loc(path),
        "service_imports": len(uses_service),
        "repository_imports": len(uses_repo),
        "api_imports": len(uses_api),
        "other_provider_imports": len(uses_provider),
        "extends_notifier": "extends ChangeNotifier" in text or "extends SafeChangeNotifier" in text,
    }

service_files = sorted(p for p in LIB.rglob("*_service.dart"))
service_detail = {}
for path in service_files:
    text = read(path)
    imports = re.findall(r"^import\s+'([^']+)'", text, re.MULTILINE)
    api_imports = [i for i in imports if "/api/" in i or "api/v2" in i]
    repo_imports = [i for i in imports if "repositor" in i]
    service_detail[path.relative_to(ROOT).as_posix()] = {
        "loc": loc(path),
        "api_imports": len(api_imports),
        "repository_imports": len(repo_imports),
        "methods": len(re.findall(r"\n\s+(?:Future<[^\n]+>|[\w<>,? ]+)\s+\w+\s*\(", text)),
    }

module_layout = {}
for module_dir in sorted((LIB / "features").iterdir()):
    if not module_dir.is_dir():
        continue
    files = [p for p in module_dir.rglob("*.dart") if not p.name.endswith(".g.dart")]
    groups = Counter()
    for p in files:
        groups[p.parent.name] += 1
    module_layout[module_dir.name] = dict(groups)

route_consts = read(LIB / "config" / "app_route_constants.dart")
route_names = re.findall(r"static const String\s+(\w+)", route_consts)
route_entries = read(LIB / "config" / "app_route_entries.dart")
route_refs = re.findall(r"AppRoutes\.(\w+)", route_entries)
unused_routes = sorted(set(route_names) - set(route_refs))
used_not_defined = sorted(set(route_refs) - set(route_names))
router_pages = read(LIB / "config" / "app_router_pages.dart")
router_page_refs = re.findall(r"AppRoutes\.(\w+)", router_pages)

router_files = {
    "app_router.dart": read(LIB / "config" / "app_router.dart"),
    "app_router_pages.dart": router_pages,
    "route_registry.dart": read(LIB / "ui" / "routing" / "route_registry.dart"),
    "ui_route_host.dart": read(LIB / "ui" / "routing" / "ui_route_host.dart"),
}

result = {
    "repository_detail": repo_detail,
    "provider_detail": provider_detail,
    "service_detail": service_detail,
    "module_layout": module_layout,
    "routes": {
        "constants": len(route_names),
        "entry_refs": len(route_refs),
        "unused_constants_in_entries": unused_routes,
        "refs_without_constant": used_not_defined,
        "router_page_refs": len(router_page_refs),
    },
}
(OUT / "structure.json").write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")

thin_repos = [
    name for name, data in repo_detail.items()
    if data["methods"] <= 2 and data["api_call_lines"] <= 3
]
print("repository files:", len(repo_files))
print("thin repositories:", len(thin_repos), thin_repos[:20])
print("repository loc total:", sum(d["loc"] for d in repo_detail.values()))
print("provider files:", len(provider_files))
print("providers importing services:", sum(1 for d in provider_detail.values() if d["service_imports"]))
print("providers importing repositories:", sum(1 for d in provider_detail.values() if d["repository_imports"]))
print("providers importing api directly:", sum(1 for d in provider_detail.values() if d["api_imports"]))
print("providers importing other providers:", sum(1 for d in provider_detail.values() if d["other_provider_imports"]))
print("services importing api directly:", sum(1 for d in service_detail.values() if d["api_imports"]))
print("services importing repositories:", sum(1 for d in service_detail.values() if d["repository_imports"]))
print("routes:", result["routes"]["constants"], "unused in entries:", len(unused_routes), "refs without constant:", used_not_defined[:10])
print("route_registry refs:", len(re.findall(r"AppRoutes\.\w+", router_files["route_registry.dart"])))
print("ui_route_host refs:", len(re.findall(r"AppRoutes\.\w+", router_files["ui_route_host.dart"])))
