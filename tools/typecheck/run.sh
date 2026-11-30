#!/usr/bin/env bash
#
# 在 Linux 上对 iOS 工程做「全量类型检查」。
#
# 原理：用 shims/ 里的 SwiftUI / UIKit / Combine 桩模块（签名与真实框架一致，
# 含 @MainActor 隔离）替代 Apple 框架，再对 OpenCodeMobile/ 下所有 .swift
# 执行 `swiftc -typecheck`。没有渲染、没有链接，但类型、协议一致性、
# 参数标签、泛型推导、并发隔离都会被真正检查。
#
# 用法：
#   ./tools/typecheck/run.sh            # 需要 PATH 里有 swiftc
#   SWIFT=/path/to/swiftc ./tools/typecheck/run.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HERE="$ROOT/tools/typecheck"
WORK="$ROOT/.typecheck"
SWIFT="${SWIFT:-swiftc}"

if ! command -v "$SWIFT" >/dev/null 2>&1; then
  echo "找不到 swiftc，请先安装 Swift 工具链或设置 SWIFT=/path/to/swiftc" >&2
  exit 1
fi

rm -rf "$WORK"
mkdir -p "$WORK/modules" "$WORK/src"

echo "· 编译桩模块"
"$SWIFT" -emit-module -module-name Combine \
  -emit-module-path "$WORK/modules/Combine.swiftmodule" \
  "$HERE/shims/Combine.swift"

"$SWIFT" -emit-module -module-name SwiftUI -I "$WORK/modules" \
  -emit-module-path "$WORK/modules/SwiftUI.swiftmodule" \
  "$HERE/shims/SwiftUI.swift" \
  "$HERE/shims/UIKitTypes.swift" \
  "$HERE/shims/ColorView.swift" \
  "$HERE/shims/AttributeBridge.swift"

"$SWIFT" -emit-module -module-name UIKit -I "$WORK/modules" \
  -emit-module-path "$WORK/modules/UIKit.swiftmodule" \
  "$HERE/shims/UIKit.swift"

"$SWIFT" -emit-module -module-name UniformTypeIdentifiers -I "$WORK/modules" \
  -emit-module-path "$WORK/modules/UniformTypeIdentifiers.swiftmodule" \
  "$HERE/shims/UniformTypeIdentifiers.swift"

"$SWIFT" -emit-module -module-name Security \
  -emit-module-path "$WORK/modules/Security.swiftmodule" \
  "$HERE/shims/Security.swift"

echo "· 复制源码并打 Linux 兼容补丁"
cp -R "$ROOT/OpenCodeMobile" "$WORK/src/app"
cp "$HERE/shims/LinuxCompat.swift" "$WORK/src/app/LinuxCompat.swift"

python3 - "$WORK/src/app" <<'PY'
import glob, re, sys

root = sys.argv[1]
for path in glob.glob(root + '/**/*.swift', recursive=True):
    with open(path) as fh:
        src = fh.read()
    original = src

    # corelibs-foundation 的 URLSession 在 FoundationNetworking 里
    if re.search(r'^import Foundation$', src, re.M):
        src = src.replace(
            'import Foundation',
            '#if canImport(FoundationNetworking)\nimport FoundationNetworking\n#endif\nimport Foundation',
            1,
        )

    # #selector 需要 ObjC 运行时，Linux 上没有
    src = src.replace(
        """        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil, from: nil, for: nil
        )""",
        "        _ = UIApplication.shared",
    )

    # 桩里 Color 因为 View 一致性被推成 MainActor，真实 SDK 里它是 Sendable/非隔离的
    src = src.replace(
        'extension Color {\n    init(hex: UInt32, alpha: Double = 1)',
        'extension Color {\n    nonisolated init(hex: UInt32, alpha: Double = 1)',
    )
    src = src.replace(
        'extension UIColor {\n    convenience init(hex: UInt32)',
        'extension UIColor {\n    nonisolated convenience init(hex: UInt32)',
    )

    if src != original:
        with open(path, 'w') as fh:
            fh.write(src)
PY

echo "· 类型检查"
cd "$WORK/src/app"
set +e
"$SWIFT" -typecheck -I "$WORK/modules" $(find . -name '*.swift' | sort) 2>&1 | tee "$WORK/report.txt"
STATUS=${PIPESTATUS[0]}
set -e

ERRORS=$(grep -c "error:" "$WORK/report.txt" || true)
WARNINGS=$(grep -c "warning:" "$WORK/report.txt" || true)
FILES=$(find . -name '*.swift' | wc -l | tr -d ' ')

echo
echo "文件 $FILES 个 · error $ERRORS · warning $WARNINGS · 报告 $WORK/report.txt"
exit $STATUS
