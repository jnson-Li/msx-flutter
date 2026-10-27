#!/usr/bin/env python3
"""按现有资源与生成常量刷新迁移映射，不重命名资源或修改业务源码。"""

import argparse
import hashlib
import json
import re
from collections import defaultdict
from pathlib import Path


PATHS = "image_path_mapping.json"
CONSTANTS = "image_path_mapping.constant_mapping.json"
CONSTANT_PATHS = "image_path_mapping.constant_to_path.json"
HASHES = "image_path_mapping.md5.json"
FILES = (PATHS, CONSTANTS, CONSTANT_PATHS, HASHES)
REPORT = "image_path_mapping.unresolved.json"


def msx_name(value):
    return value.replace("mxcm", "msx").replace("Mxcm", "Msx").replace("MXCM", "MSX")


def read_map(path):
    value = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(value, dict) or not all(
        isinstance(k, str) and isinstance(v, str) for k, v in value.items()
    ):
        raise ValueError(f"Expected a string mapping: {path.name}")
    return value


def current_constants(root):
    source = (root / "lib/generated/jc_assets.dart").read_text(encoding="utf-8")
    classes = list(re.finditer(r"^class (\w+)\s*\{", source, re.MULTILINE))
    constants = {}
    assets_root = (root / "assets").resolve()
    for i, match in enumerate(classes):
        end = classes[i + 1].start() if i + 1 < len(classes) else len(source)
        block = source[match.end():end]
        for name, path in re.findall(
            r"static const String (\w+)\s*=\s*['\"]([^'\"]+)['\"]", block
        ):
            resource = (root / path).resolve()
            # 只接受 assets 内真实存在的资源，防止失效常量和越界路径进入输出。
            if assets_root in resource.parents and resource.is_file():
                constants[f"{match.group(1)}.{name}"] = path
    if not constants:
        raise ValueError("No existing asset constants found in jc_assets.dart")
    return constants


def refresh(root):
    scripts = root / "scripts"
    mappings = {name: read_map(scripts / name) for name in FILES}
    report_path = scripts / REPORT
    if report_path.exists():
        report = json.loads(report_path.read_text(encoding="utf-8"))
        if report.get("schemaVersion") != 1:
            raise ValueError("Unsupported unresolved mapping report")
        # 未解析项保存原查找键；再次运行时重试，后续补齐资源后可自动恢复到有效映射。
        for name, entries in report.get("unresolvedMappings", {}).items():
            if name not in mappings or not isinstance(entries, dict):
                raise ValueError("Invalid unresolved mapping report")
            for key, value in entries.items():
                if not isinstance(key, str) or not isinstance(value, str):
                    raise ValueError("Invalid unresolved mapping entry")
                mappings[name].setdefault(key, value)

    constants = current_constants(root)
    by_path = defaultdict(set)
    for name, path in constants.items():
        by_path[path].add(name)

    expected_constants = defaultdict(set)
    for old_constant, target in mappings[CONSTANT_PATHS].items():
        expected = msx_name(mappings[CONSTANTS].get(old_constant, ""))
        if expected in constants:
            expected_constants[msx_name(target)].add(expected)

    hashes_by_target = defaultdict(set)
    for digest, target in mappings[HASHES].items():
        if not re.fullmatch(r"[0-9a-fA-F]{32}", digest):
            raise ValueError("Invalid MD5 lookup key")
        hashes_by_target[msx_name(target)].add(digest.lower())

    content_paths = defaultdict(set)
    for path in by_path:
        digest = hashlib.md5((root / path).read_bytes()).hexdigest()
        content_paths[digest].add(path)

    resolved = {}

    def resolve(target):
        candidate = msx_name(target)
        if candidate in resolved:
            return resolved[candidate]
        # 优先按准确常量和路径匹配；扩展名变化可由现存常量确认，不采用相似名称猜测。
        names = expected_constants[candidate]
        paths = {constants[name] for name in names}
        if candidate in by_path:
            paths.add(candidate)
        if not paths:
            for digest in hashes_by_target[candidate]:
                paths.update(content_paths[digest])
        if len(paths) != 1:
            resolved[candidate] = None
            return None
        path = next(iter(paths))
        choices = {name for name in names if constants[name] == path} or by_path[path]
        if len(choices) != 1:
            resolved[candidate] = None
            return None
        result = (next(iter(choices)), path)
        resolved[candidate] = result
        return result

    outputs = {name: {} for name in FILES}
    unresolved = {name: {} for name in FILES}
    for name in FILES:
        for key, target in mappings[name].items():
            if name == CONSTANTS:
                source_path = mappings[CONSTANT_PATHS].get(key)
                if source_path is not None:
                    result = resolve(source_path)
                else:
                    candidate = msx_name(target)
                    result = (candidate, constants[candidate]) if candidate in constants else None
                value = result[0] if result else None
            else:
                result = resolve(target)
                value = result[1] if result else None
            if value is None:
                unresolved[name][key] = msx_name(target)
            else:
                outputs[name][key] = value

    # 四份映射只输出已确认目标；原查找键和 MD5 键不变，缺失或歧义项单独保留以免误修复。
    report = {
        "schemaVersion": 1,
        "description": "未找到现有文件或唯一生成常量的记录；不参与有效映射，补齐资源后可重新刷新。",
        "counts": {
            name: {
                "input": len(mappings[name]),
                "resolved": len(outputs[name]),
                "unresolved": len(unresolved[name]),
            }
            for name in FILES
        },
        "unresolvedMappings": unresolved,
    }
    outputs[REPORT] = report
    return outputs


def encode(value):
    return json.dumps(value, ensure_ascii=False, indent=2, sort_keys=True) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--check", action="store_true", help="仅校验映射是否需要刷新")
    args = parser.parse_args()
    root = args.root.resolve()
    outputs = refresh(root)
    changed = []
    for name, value in outputs.items():
        path = root / "scripts" / name
        expected = encode(value)
        if not path.exists() or path.read_text(encoding="utf-8") != expected:
            changed.append(name)
    if args.check:
        if changed:
            parser.exit(1, "Mappings require refresh: " + ", ".join(changed) + "\n")
        print("Resource mappings are current.")
        return
    for name in changed:
        (root / "scripts" / name).write_text(encode(outputs[name]), encoding="utf-8")
    print(json.dumps(outputs[REPORT]["counts"], ensure_ascii=False))


if __name__ == "__main__":
    main()
