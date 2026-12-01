#!/usr/bin/env python3
"""检查 project.pbxproj 的对象引用是否合法。

Xcode 对工程文件的错误极其不宽容，但报错往往只有一句
"The project is damaged and cannot be opened"，不告诉你哪一行有问题。
这个脚本按 isa 逐条核对引用类型，能定位到具体对象：

- 构建阶段的 files 必须是 PBXBuildFile（不能直接放 PBXFileReference）
- PBXBuildFile.fileRef 必须指向 PBXFileReference
- PBXGroup.children 必须存在
- NativeTarget.buildPhases 必须是 *BuildPhase

用法：
    python3 tools/validate_project.py [路径/to/project.pbxproj]
"""

from __future__ import annotations

import collections
import re
import sys
from pathlib import Path

DEFAULT = Path(__file__).resolve().parent.parent / "OpenCodeMobile.xcodeproj" / "project.pbxproj"

ID = r"[0-9A-F]{24}"
DEF_HEAD = re.compile(rf"\n\t\t({ID})[^\n]*?= \{{")


def parse_objects(text: str) -> dict[str, str]:
    """按花括号深度切出每个对象的定义体（单行与多行都由同一套逻辑处理）。"""
    start = text.index("objects = {")
    end = text.rindex("};")
    body = text[start + len("objects = {") : end]

    objects: dict[str, str] = {}
    pos = 0
    while True:
        m = DEF_HEAD.search(body, pos)
        if not m:
            break
        oid = m.group(1)
        open_brace = m.end() - 1
        depth = 0
        i = open_brace
        while i < len(body):
            ch = body[i]
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        objects[oid] = body[open_brace : i + 1]
        pos = i + 1
    return objects


def isa(body: str | None) -> str | None:
    if not body:
        return None
    m = re.search(r"isa = (\w+);", body)
    return m.group(1) if m else None


def ids_in(block: str | None) -> list[str]:
    return re.findall(rf"({ID})", block or "")


def main(argv: list[str]) -> int:
    path = Path(argv[1]) if len(argv) > 1 else DEFAULT
    text = path.read_text(encoding="utf-8")
    objects = parse_objects(text)

    counts = collections.Counter(isa(b) for b in objects.values())
    problems: list[str] = []

    for oid, body in objects.items():
        kind = isa(body)

        if kind and kind.endswith("BuildPhase") and kind != "PBXCopyFilesBuildPhase":
            field = re.search(r"files = \((.*?)\);", body, re.S)
            for fid in ids_in(field.group(1) if field else ""):
                actual = isa(objects.get(fid))
                if actual is None:
                    problems.append(f"{kind} {oid[:8]}: 引用了不存在的对象 {fid[:8]}")
                elif actual != "PBXBuildFile":
                    problems.append(
                        f"{kind} {oid[:8]}: files 里的 {fid[:8]} 是 {actual}，必须是 PBXBuildFile"
                    )

        elif kind == "PBXBuildFile":
            field = re.search(rf"fileRef = ({ID})", body)
            actual = isa(objects.get(field.group(1))) if field else None
            if actual != "PBXFileReference":
                problems.append(f"PBXBuildFile {oid[:8]}: fileRef 指向 {actual}，必须是 PBXFileReference")

        elif kind == "PBXGroup":
            field = re.search(r"children = \((.*?)\);", body, re.S)
            for cid in ids_in(field.group(1) if field else ""):
                if cid not in objects:
                    problems.append(f"PBXGroup {oid[:8]}: children 里的 {cid[:8]} 不存在")

        elif kind == "PBXNativeTarget":
            field = re.search(r"buildPhases = \((.*?)\);", body, re.S)
            for pid in ids_in(field.group(1) if field else ""):
                actual = isa(objects.get(pid)) or ""
                if not actual.endswith("BuildPhase"):
                    problems.append(f"PBXNativeTarget {oid[:8]}: buildPhases 里的 {pid[:8]} 是 {actual or '空'}")

    print(f"对象 {len(objects)} 个：" + "，".join(f"{k} {v}" for k, v in sorted(counts.items())))
    if problems:
        print(f"\n发现 {len(problems)} 个问题：")
        for p in problems:
            print("  -", p)
        return 1

    print("引用检查通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
