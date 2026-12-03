import json
import re
import subprocess
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = Path(__file__).resolve().parent
DOCS = ROOT / "docs" / "development"


def git_date(path: Path) -> str:
    try:
        result = subprocess.run(
            ["git", "log", "-1", "--format=%ad", "--date=short", "--", str(path.relative_to(ROOT))],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
        return result.stdout.strip()
    except OSError:
        return ""


def summary(path: Path) -> str:
    text = path.read_text(encoding="utf-8", errors="ignore")
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("# "):
            return line[2:].strip()
    return ""


entries = []
for path in sorted(DOCS.glob("*.md")):
    rel = path.relative_to(ROOT).as_posix()
    entries.append({
        "path": rel,
        "lines": len(path.read_text(encoding="utf-8", errors="ignore").splitlines()),
        "mtime": datetime.fromtimestamp(path.stat().st_mtime).strftime("%Y-%m-%d"),
        "last_commit": git_date(path),
        "title": summary(path),
    })

module_dirs = []
for directory in sorted((DOCS / "modules").iterdir()):
    if not directory.is_dir() or directory.name == "__pycache__":
        continue
    files = list(directory.rglob("*.md"))
    module_dirs.append({
        "name": directory.name,
        "files": len(files),
        "lines": sum(len(p.read_text(encoding="utf-8", errors="ignore").splitlines()) for p in files),
    })

qualification = {
    "authoritative": [e for e in entries if e["mtime"] >= "2026-11-01"],
    "recent": [e for e in entries if "2026-10-01" <= e["mtime"] < "2026-11-01"],
    "historical": [e for e in entries if "2026-05-01" <= e["mtime"] < "2026-10-01"],
    "stale": [e for e in entries if e["mtime"] < "2026-05-01"],
}

result = {"top_level": entries, "module_dirs": module_dirs, "qualification": {k: len(v) for k, v in qualification.items()}}
(OUT / "doc_inventory.json").write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")

lines = ["# 文档盘点", ""]
lines.append(f"- docs/development 顶层文档：{len(entries)}")
lines.append(f"- 模块文档目录：{len(module_dirs)}，文件 {sum(m['files'] for m in module_dirs)}，行数 {sum(m['lines'] for m in module_dirs)}")
lines.append("")
lines.append("| 文档 | 行数 | 修改时间 | 最近提交 | 标题 |")
lines.append("| --- | --- | --- | --- | --- |")
for e in entries:
    lines.append(f"| {Path(e['path']).name} | {e['lines']} | {e['mtime']} | {e['last_commit']} | {e['title']} |")
lines.append("")
lines.append("| 模块目录 | 文件数 | 行数 |")
lines.append("| --- | --- | --- |")
for m in module_dirs:
    lines.append(f"| {m['name']} | {m['files']} | {m['lines']} |")
(OUT / "doc_inventory.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
print("docs", len(entries), "module dirs", len(module_dirs))
for e in entries[:5]:
    print(e)
