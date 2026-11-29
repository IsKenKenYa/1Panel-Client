import argparse
import hashlib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_CHANGELOG = ROOT / "CHANGELOG.md"

# 与 lib/data/panels/panel_registry.dart 及 lib/features/server/panels/panel_presentation.dart 保持一致。
PANELS = (
    ("1Panel", "完整适配", "V2 API 全量覆盖（34 个模块、425+ 端点）"),
    ("DPanel", "基础适配", "面板概览与容器工作区（容器、镜像、网络、存储卷、Compose）"),
)

ABI_ROWS = (
    ("arm64-v8a", "64 位手机与平板（首选）"),
    ("armeabi-v7a", "32 位 Android 设备"),
    ("x86_64", "Android 模拟器与 x86_64 设备"),
)

CATEGORY_LABELS = {
    "Added": "新增 / Added",
    "Changed": "变更 / Changed",
    "Fixed": "修复 / Fixed",
    "Removed": "移除 / Removed",
    "Deprecated": "废弃 / Deprecated",
    "Security": "安全 / Security",
    "Overview": "概览 / Overview",
}

CATEGORY_ALIASES = {
    "新增": "Added",
    "变更": "Changed",
    "修复": "Fixed",
    "移除": "Removed",
    "废弃": "Deprecated",
    "安全": "Security",
    "概览": "Overview",
    "性能": "Performance",
    "兼容性": "Compatibility",
    "已知问题": "Known Issues",
    "升级提示": "Upgrade Notes",
    "文档": "Docs",
}

KIND_DESCRIPTIONS = {
    "release": "正式版本，面向日常使用，建议优先安装。",
    "pre-release": "候选发布版本，用于正式版发布前的验证。",
    "beta": "公开测试版本，功能与接口仍可能继续调整。",
    "debug": "内部调试版本，仅用于开发与回归验证。",
}

ANDROID_API_NAMES = {
    21: "5.0",
    23: "6.0",
    24: "7.0",
    26: "8.0",
    28: "9",
    29: "10",
    30: "11",
    31: "12",
    32: "12L",
    33: "13",
    34: "14",
    35: "15",
    36: "16",
}

H2_PATTERN = re.compile(r"^##\s+(.*)$")
CATEGORY_PATTERN = re.compile(r"^###\s+(.*)$")
SUBSECTION_PATTERN = re.compile(r"^####\s+(.*)$")
HEADING_PATTERN = re.compile(r"^(#{1,5})\s+(.*)$")
CJK_PATTERN = re.compile(r"[\u4e00-\u9fff]")
LANGUAGE_SUFFIX_PATTERN = re.compile(r"\s*（中文）\s*$")


def normalize_version(value):
    text = value.strip()
    if text.lower() == "unreleased":
        return "unreleased"
    return text[1:] if text[:1] in ("v", "V") else text


def section_identifier(heading):
    text = heading.strip()
    bracket = re.match(r"^\[(.+?)\]", text)
    value = bracket.group(1).strip() if bracket else text.split()[0]
    return normalize_version(value)


def split_sections(text):
    sections = {}
    duplicates = []
    current = None
    for line in text.splitlines():
        match = H2_PATTERN.match(line)
        if match:
            current = section_identifier(match.group(1))
            if current in sections and current not in duplicates:
                duplicates.append(current)
            sections.setdefault(current, [])
            continue
        if current is not None:
            sections[current].append(line)
    return sections, duplicates


def load_section(changelog_path, version):
    text = Path(changelog_path).read_text(encoding="utf-8")
    sections, duplicates = split_sections(text)
    return sections.get(normalize_version(version)), duplicates


def category_key(heading):
    text = LANGUAGE_SUFFIX_PATTERN.sub("", heading).strip()
    if text in CATEGORY_ALIASES:
        return CATEGORY_ALIASES[text]
    first = text.split()[0].rstrip("/")
    if first in CATEGORY_ALIASES:
        return CATEGORY_ALIASES[first]
    if first in CATEGORY_LABELS:
        return first
    return None


def split_categories(section_lines):
    preamble = []
    categories = []
    current = None
    for line in section_lines:
        match = CATEGORY_PATTERN.match(line)
        if match:
            heading = match.group(1).strip()
            current = (category_key(heading), heading, [])
            categories.append(current)
            continue
        if current is None:
            preamble.append(line)
        else:
            current[2].append(line)
    return preamble, categories


def split_blocks(lines):
    blocks = []
    buffer = []
    for line in lines:
        if line.strip():
            buffer.append(line)
        elif buffer:
            blocks.append(buffer)
            buffer = []
    if buffer:
        blocks.append(buffer)
    return blocks


def has_cjk(text):
    return bool(CJK_PATTERN.search(text))


def demote_headings(lines):
    result = []
    for line in lines:
        match = HEADING_PATTERN.match(line)
        if match:
            level = min(len(match.group(1)) + 1, 6)
            result.append("#" * level + " " + match.group(2))
        else:
            result.append(line)
    return "\n".join(result)


def split_segments(lines):
    segments = [(None, [])]
    for line in lines:
        match = SUBSECTION_PATTERN.match(line)
        if match:
            segments.append((match.group(1).strip(), []))
        else:
            segments[-1][1].append(line)
    return segments


def validate_section(section_lines, version, changelog_path, duplicates):
    normalized = normalize_version(version)
    duplicate_errors = []
    duplicate_warnings = []
    if normalized in duplicates:
        duplicate_errors.append(f"{Path(changelog_path).name} 存在重复的版本条目：{version}。")
    other_duplicates = [item for item in duplicates if item != normalized]
    if other_duplicates:
        duplicate_warnings.append(
            f"{Path(changelog_path).name} 存在重复条目：" + "、".join(other_duplicates)
        )
    if section_lines is None:
        return (
            duplicate_errors
            + [
                f"{Path(changelog_path).name} 缺少版本 {version} 的条目。"
                f"请把 [Unreleased] 条目改写为 [{version}] - YYYY-MM-DD，"
                "或新增该版本标题并补齐分类条目。"
            ],
            duplicate_warnings,
        )
    _, categories = split_categories(section_lines)
    if not categories:
        return (
            duplicate_errors
            + [
                f"版本 {version} 条目没有任何分类标题。",
                "允许的分类：" + "、".join(CATEGORY_LABELS),
            ],
            duplicate_warnings,
        )
    errors = list(duplicate_errors)
    warnings = list(duplicate_warnings)
    for key, heading, body in categories:
        if not any(line.strip() for line in body):
            errors.append(f"分类 {heading} 没有条目内容。")
        if key is None:
            warnings.append(
                f"分类 {heading} 不在约定范围内，发布说明将按原样输出标题。"
            )
    return errors, warnings


def render_group(lines):
    visible = []
    hidden = []
    for block in split_blocks(lines):
        text = "\n".join(block).strip()
        if not text:
            continue
        if has_cjk(text):
            visible.append(text)
        else:
            hidden.append(text)
    return visible, hidden


def render_details(hidden_parts):
    if not hidden_parts:
        return ""
    content = "\n\n".join(part for part in hidden_parts if part).strip()
    if not content:
        return ""
    return (
        "<details>\n<summary>English</summary>\n\n"
        + content
        + "\n\n</details>"
    ).strip()


def render_category(key, heading, lines):
    label = CATEGORY_LABELS.get(
        key, LANGUAGE_SUFFIX_PATTERN.sub("", heading).strip()
    )
    visible_parts = []
    hidden_parts = []
    for heading, body in split_segments(lines):
        if heading is None:
            visible, hidden = render_group(body)
            visible_parts.extend(visible)
            hidden_parts.extend(hidden)
            continue
        heading_text = LANGUAGE_SUFFIX_PATTERN.sub("", heading).strip()
        body_text = demote_headings(body).strip()
        part = f"##### {heading_text}"
        if body_text:
            part += "\n\n" + body_text
        if has_cjk(heading_text) or has_cjk(body_text):
            visible_parts.append(part)
        else:
            hidden_parts.append(part)
    if not visible_parts:
        visible_parts, hidden_parts = hidden_parts, []
    body = "\n\n".join(part for part in visible_parts if part).strip()
    details = render_details(hidden_parts)
    rendered = f"#### {label}"
    if body:
        rendered += "\n\n" + body
    if details:
        rendered += "\n\n" + details
    return rendered.strip()


def render_changelog_section(section_lines):
    preamble, categories = split_categories(section_lines)
    parts = []
    visible, hidden = render_group(preamble)
    if visible:
        parts.append("\n\n".join(visible))
    if hidden:
        details = render_details(hidden)
        if details:
            parts.append(details)
    for key, heading, body in categories:
        parts.append(render_category(key, heading, body))
    return "\n\n".join(parts).strip()


def sha256_of(path):
    digest = hashlib.sha256()
    with Path(path).open("rb") as handle:
        for chunk in iter(lambda: handle.read(8192), b""):
            digest.update(chunk)
    return digest.hexdigest()


def collect_artifacts(prefix):
    artifacts = []
    for abi, devices in ABI_ROWS:
        path = Path(f"{prefix}-{abi}.apk")
        if not path.is_file():
            raise FileNotFoundError(f"缺少安装包：{path}")
        artifacts.append(
            {
                "abi": abi,
                "devices": devices,
                "path": path,
                "size": path.stat().st_size,
                "sha256": sha256_of(path),
            }
        )
    return artifacts


def android_requirement(min_sdk):
    name = ANDROID_API_NAMES.get(min_sdk)
    if name is None:
        return f"Android API {min_sdk} 及以上"
    return f"Android {name}（API {min_sdk}）及以上"


def build_notes(args):
    changelog_path = Path(args.changelog)
    section_lines, duplicates = load_section(changelog_path, args.version)
    errors, warnings = validate_section(
        section_lines, args.version, changelog_path, duplicates
    )
    for warning in warnings:
        print(warning, file=sys.stderr)
    if errors:
        raise ValueError("\n".join(errors))

    artifacts = collect_artifacts(args.prefix)

    lines = []
    lines.append(f"## KenPanel {args.version} · {args.channel}")
    lines.append("")
    lines.append(
        "KenPanel 是面向主流 Linux 运维面板的跨平台客户端，"
        "当前已适配 1Panel 与 DPanel，并通过社区适配器持续扩展更多面板。"
    )
    lines.append("")
    lines.append(
        "> KenPanel 是独立第三方客户端，与 1Panel、DPanel 等面板官方无隶属关系；"
        "面板名称仅用于说明兼容范围。"
    )
    lines.append("")
    lines.append(KIND_DESCRIPTIONS[args.kind])
    lines.append("")
    lines.append("### 支持的面板")
    lines.append("")
    lines.append("| 面板 | 适配状态 | 能力范围 |")
    lines.append("| --- | --- | --- |")
    for name, status, scope in PANELS:
        lines.append(f"| {name} | {status} | {scope} |")
    lines.append("")
    lines.append("### 下载")
    lines.append("")
    lines.append("| 架构 | 适用设备 | 文件 | 大小 | SHA-256 |")
    lines.append("| --- | --- | --- | --- | --- |")
    for artifact in artifacts:
        lines.append(
            f"| `{artifact['abi']}` | {artifact['devices']} "
            f"| `{artifact['path'].name}` | {artifact['size'] / 1000000:.1f} MB "
            f"| `{artifact['sha256']}` |"
        )
    lines.append("")
    lines.append("**安装说明**")
    lines.append("")
    lines.append(
        "- 64 位设备优先安装 `arm64-v8a`；32 位设备安装 `armeabi-v7a`；"
        "Android 模拟器与 x86_64 设备安装 `x86_64`。"
    )
    lines.append(
        "- 三个安装包共用同一发布证书，可直接覆盖安装旧版本；"
        "更换签名证书时需要先卸载旧版本。"
    )
    lines.append(f"- 系统要求：{android_requirement(args.min_sdk)}。")
    lines.append("")
    lines.append("### 本次更新")
    lines.append("")
    lines.append(render_changelog_section(section_lines))
    lines.append("")
    lines.append("### 构建与签名")
    lines.append("")
    lines.append(f"- **Tag**: `{args.tag}`")
    lines.append(f"- **Version**: `{args.version}`")
    lines.append(f"- **Channel**: `{args.channel}`")
    lines.append(f"- **Source Branch**: `{args.branch}`")
    lines.append(
        f"- **Commit**: [`{args.commit[:7]}`]"
        f"(https://github.com/{args.repository}/commit/{args.commit})"
    )
    lines.append("- **Signing**: `release keystore`（CI 各渠道共用发布签名）")
    if args.signer_dn:
        lines.append(f"- **Signer DN**: `{args.signer_dn}`")
    if args.cert_sha256:
        lines.append(f"- **Cert SHA-256**: `{args.cert_sha256}`")
    lines.append("")
    lines.append("### 相关链接")
    lines.append("")
    lines.append(
        f"- [完整更新日志](https://github.com/{args.repository}/blob/{args.tag}/CHANGELOG.md)"
    )
    lines.append(f"- [问题反馈](https://github.com/{args.repository}/issues)")
    lines.append("")
    return "\n".join(lines)


def command_validate(args):
    changelog_path = Path(args.changelog)
    section_lines, duplicates = load_section(changelog_path, args.version)
    errors, warnings = validate_section(
        section_lines, args.version, changelog_path, duplicates
    )
    for warning in warnings:
        print(warning, file=sys.stderr)
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    _, categories = split_categories(section_lines)
    print(
        f"CHANGELOG 校验通过：{normalize_version(args.version)}"
        f"（{len(categories)} 个分类）"
    )
    return 0


def command_render(args):
    try:
        notes = build_notes(args)
    except (ValueError, FileNotFoundError) as error:
        print(error, file=sys.stderr)
        return 1
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(notes, encoding="utf-8")
    print(f"发布说明已写入 {output}（{len(notes)} 字符）")
    return 0


def parse_args():
    parser = argparse.ArgumentParser(prog="render_release_notes")
    subparsers = parser.add_subparsers(dest="command", required=True)

    validate = subparsers.add_parser("validate", help="校验 CHANGELOG 版本条目")
    validate.add_argument("--version", required=True)
    validate.add_argument("--changelog", default=str(DEFAULT_CHANGELOG))
    validate.set_defaults(handler=command_validate)

    render = subparsers.add_parser("render", help="生成 GitHub Release 正文")
    render.add_argument("--version", required=True)
    render.add_argument("--tag", required=True)
    render.add_argument(
        "--kind", required=True, choices=["debug", "beta", "pre-release", "release"]
    )
    render.add_argument("--channel", required=True)
    render.add_argument("--branch", required=True)
    render.add_argument("--prefix", required=True)
    render.add_argument("--repository", required=True)
    render.add_argument("--commit", required=True)
    render.add_argument("--min-sdk", required=True, type=int)
    render.add_argument("--signer-dn", default="")
    render.add_argument("--cert-sha256", default="")
    render.add_argument("--changelog", default=str(DEFAULT_CHANGELOG))
    render.add_argument("--output", required=True)
    render.set_defaults(handler=command_render)

    return parser.parse_args()


def main():
    args = parse_args()
    return args.handler(args)


if __name__ == "__main__":
    sys.exit(main())
