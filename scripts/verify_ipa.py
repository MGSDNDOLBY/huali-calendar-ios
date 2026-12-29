#!/usr/bin/env python3
"""Verify the unsigned HuaLi IPA produced by the cloud build."""
import os
import plistlib
import struct
import sys
import zipfile

path = sys.argv[1] if len(sys.argv) > 1 else r"D:/WorkBuddy/ChineseCalendar/build-out/HuaLi-unsigned.ipa"
z = zipfile.ZipFile(path)
names = z.namelist()
print("IPA:", path)
print("SIZE:", os.path.getsize(path), "bytes,", len(names), "entries, zip_ok =", z.testzip() is None)

app = next(n for n in names if n.endswith(".app/Info.plist")).rsplit("/", 1)[0]
info = plistlib.loads(z.read(app + "/Info.plist"))
for k in ["CFBundleIdentifier", "CFBundleDisplayName", "CFBundleShortVersionString", "CFBundleVersion",
          "MinimumOSVersion", "CFBundleExecutable", "UIDeviceFamily", "LSRequiresIPhoneOS"]:
    print(f"PLIST {k}: {info.get(k)}")

exe_path = app + "/" + info["CFBundleExecutable"]
exe = z.read(exe_path)
magic = struct.unpack_from("<I", exe, 0)[0]
cputype = struct.unpack_from("<I", exe, 4)[0]
print("EXE:", exe_path, len(exe), "bytes, magic", hex(magic), "cpu", hex(cputype),
      "arm64" if cputype == 0x0100000C else "NOT-ARM64")
print("EXEC_MODE:", oct((z.getinfo(exe_path).external_attr >> 16) & 0o777))
print("HAS_ICON:", any("AppIcon" in n for n in names))
print("HAS_LICENSE:", any(n.endswith("LICENSE-LunarSwift.txt") for n in names))
print("HAS_CODE_SIGNATURE:", any("CodeSignature" in n for n in names))
