#!/usr/bin/env python3
"""校验 IPA / .app / Mach-O 是"真机包"而不是"模拟器包"。

背景：用 `-destination 'generic/platform=iOS Simulator'` 构建出来的 Mach-O，
其 LC_BUILD_VERSION 里 platform = 7 (IOSSIMULATOR)。这种二进制拖到真机上，
dyld 会在启动瞬间抛：

    Library not loaded: '/usr/lib/libSystem.B.dylib'
    Reason: tried: ... (wrong platform to load into process)

因为进程被判定为 Simulator 平台，系统库却被判定为 iOS 平台。
TrollStore 不做平台校验，会照装不误，然后一开就闪退。

用法：
    python3 tools/verify_ipa.py <file.ipa | App.app | Mach-O>
退出码 0 = 真机包，1 = 模拟器包或解析失败。
"""

import os
import plistlib
import struct
import sys
import tempfile
import zipfile

CPU_TYPE_ARM64 = 0x0100000C
CPU_TYPE_X86_64 = 0x01000007

LC_UUID = 0x1B
LC_BUILD_VERSION = 0x32
LC_VERSION_MIN_IPHONEOS = 0x24
LC_CODE_SIGNATURE = 0x1D

PLATFORM_IOS = 2
PLATFORM_NAMES = {
    1: "macOS", 2: "iOS", 3: "tvOS", 4: "watchOS", 5: "bridgeOS",
    6: "Mac Catalyst", 7: "iOS Simulator", 8: "tvOS Simulator",
    9: "watchOS Simulator", 10: "DriverKit", 11: "visionOS",
    12: "visionOS Simulator",
}


def _fmt_version(v: int) -> str:
    return f"{v >> 16}.{(v >> 8) & 0xFF}.{v & 0xFF}"


def _uuid_str(raw: bytes) -> str:
    return "-".join([
        raw[0:4].hex(), raw[4:6].hex(), raw[6:8].hex(),
        raw[8:10].hex(), raw[10:16].hex(),
    ]).upper()


def parse_thin(blob: bytes, cpu_hint: str = "") -> dict:
    if len(blob) < 32 or blob[:4] != b"\xcf\xfa\xed\xfe":
        raise ValueError("不是 64 位小端 Mach-O")
    cputype = struct.unpack("<I", blob[4:8])[0]
    cpu_name = {CPU_TYPE_ARM64: "arm64", CPU_TYPE_X86_64: "x86_64"}.get(
        cputype, cpu_hint or hex(cputype))
    ncmds = struct.unpack("<I", blob[16:20])[0]
    off = 32
    out = {"uuid": None, "platform": None, "minos": None, "signed": False}
    for _ in range(ncmds):
        if off + 8 > len(blob):
            break
        cmd, size = struct.unpack("<II", blob[off:off + 8])
        if cmd == LC_UUID:
            out["uuid"] = _uuid_str(blob[off + 8:off + 24])
        elif cmd == LC_BUILD_VERSION:
            platform, minos = struct.unpack("<II", blob[off + 8:off + 16])
            out["platform"] = platform
            out["minos"] = _fmt_version(minos)
        elif cmd == LC_VERSION_MIN_IPHONEOS:
            # 老式 load command，没有 platform 字段，隐含 iPhoneOS
            out["platform"] = PLATFORM_IOS
            out["minos"] = _fmt_version(struct.unpack("<I", blob[off + 8:off + 12])[0])
        elif cmd == LC_CODE_SIGNATURE:
            out["signed"] = True
        if size <= 0:
            break
        off += size
    out["cpu"] = cpu_name
    return out


def parse_macho(blob: bytes) -> list:
    magic = struct.unpack(">I", blob[:4])[0]
    if magic in (0xCAFEBABE, 0xCAFEBABF):
        n = struct.unpack(">I", blob[4:8])[0]
        slices = []
        for i in range(n):
            cpu, _sub, offs, size, _align = struct.unpack(
                ">IIIII", blob[8 + i * 20:28 + i * 20])
            name = {CPU_TYPE_ARM64: "arm64", CPU_TYPE_X86_64: "x86_64"}.get(
                cpu, hex(cpu))
            try:
                slices.append(parse_thin(blob[offs:offs + size], name))
            except ValueError:
                continue
        return slices
    return [parse_thin(blob, "thin")]


def locate(target: str):
    """返回 (可执行文件字节, 显示名, 可选 Info.plist dict)。"""
    if os.path.isdir(target):
        app = target
        plist_path = os.path.join(app, "Info.plist")
        info = None
        if os.path.exists(plist_path):
            with open(plist_path, "rb") as f:
                info = plistlib.load(f)
        exe = info.get("CFBundleExecutable") if info else None
        if not exe:
            raise SystemExit(f"{target} 里读不到 CFBundleExecutable")
        with open(os.path.join(app, exe), "rb") as f:
            return f.read(), f"{target}/{exe}", info

    if target.endswith(".ipa") or zipfile.is_zipfile(target):
        with zipfile.ZipFile(target) as zf:
            names = zf.namelist()
            apps = [n for n in names
                    if n.startswith("Payload/") and n.count("/") == 2
                    and n.endswith(".app/")]
            if not apps:
                # ditto --keepParent 生成的 zip 里直接就是 Xxx.app/
                apps = [n for n in names
                        if n.count("/") == 1 and n.endswith(".app/")]
            if not apps:
                raise SystemExit("压缩包里找不到 .app 目录")
            base = apps[0]
            plist_name = base + "Info.plist"
            info = plistlib.loads(zf.read(plist_name))
            exe = info.get("CFBundleExecutable")
            if not exe:
                raise SystemExit("Info.plist 里没有 CFBundleExecutable")
            data = zf.read(base + exe)
            return data, f"{target}:{base}{exe}", info

    with open(target, "rb") as f:
        return f.read(), target, None


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 1
    data, label, info = locate(sys.argv[1])
    print(f"文件: {label}")

    if info:
        print(f"  CFBundleIdentifier : {info.get('CFBundleIdentifier')}")
        print(f"  MinimumOSVersion   : {info.get('MinimumOSVersion')}")
        print(f"  UIDeviceFamily     : {info.get('UIDeviceFamily')}")
        print(f"  UIRequiredDeviceCapabilities: "
              f"{info.get('UIRequiredDeviceCapabilities')}")

    slices = parse_macho(data)
    if not slices:
        print("  [失败] 没有解析到任何架构")
        return 1

    bad = []
    for s in slices:
        pname = PLATFORM_NAMES.get(s["platform"], str(s["platform"]))
        flag = "OK" if s["platform"] == PLATFORM_IOS else "错误"
        print(f"  [{s['cpu']}] UUID={s['uuid']} platform={s['platform']}"
              f"({pname}) minos={s['minos']} 签名段={'有' if s['signed'] else '无'}"
              f" -> {flag}")
        if s["platform"] != PLATFORM_IOS:
            bad.append(f"{s['cpu']} 的 platform 是 {pname}，不是 iOS")

    if bad:
        print("\n[失败] 这是模拟器构建，装到真机会闪退：")
        for b in bad:
            print(f"  - {b}")
        print("  模拟器包必须用 -destination 'generic/platform=iOS' 重新归档。")
        return 1

    if not any(s["cpu"] == "arm64" for s in slices):
        print("\n[失败] 没有 arm64 slice，真机装不上。")
        return 1

    print("\n[通过] 真机包：platform=iOS，包含 arm64。")
    return 0


if __name__ == "__main__":
    sys.exit(main())
