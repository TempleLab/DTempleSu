#!/usr/bin/env python3
"""把多个插件的 LC_LOAD_DYLIB 插到加载命令最前面（官方 dylib 之前）。
用法: python3 inject_all.py 输入.ipa 输出.ipa 插件1.dylib [插件2.dylib ...]
插件会被放进 Payload/Aweme.app/Frameworks/，加载顺序按命令行给出的顺序。
"""
import sys, os, struct, zipfile

def build_lcs(names):
    out = b''
    for n in names:
        s = n.encode() + b'\0'
        size = (24 + len(s) + 7) & ~7
        lc = struct.pack('<6I', 0xC, size, 24, 2, 0x10000, 0x10000) + s
        out += lc + b'\0' * (size - len(lc))
    return out

def patch(binary, names):
    assert struct.unpack('<I', binary[:4])[0] == 0xfeedfacf, "不是 arm64 Mach-O"
    ncmds, sizeofcmds = struct.unpack('<2I', binary[16:24])
    lcs = build_lcs(names)
    p, ins = 32, None
    for _ in range(ncmds):
        cmd, cs = struct.unpack('<2I', binary[p:p+8])
        if cmd == 0x19:
            ins = p + cs
        p += cs
    ins = ins or 32
    assert ins + len(lcs) < 0x4000, "头部空间不足"
    h = bytearray(binary)
    h[16:20] = struct.pack('<I', ncmds + len(names))
    h[20:24] = struct.pack('<I', sizeofcmds + len(lcs))
    return bytes(h[:ins]) + lcs + bytes(binary[ins:])

def main():
    src, dst = sys.argv[1], sys.argv[2]
    dylibs = sys.argv[3:]
    assert dylibs, "至少给一个 dylib"
    names = ["@executable_path/Frameworks/" + os.path.basename(d) for d in dylibs]

    zin = zipfile.ZipFile(src)
    zout = zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED, compresslevel=6)
    for item in zin.infolist():
        data = zin.read(item.filename)
        if item.filename == "Payload/Aweme.app/Aweme":
            data = patch(data, names)
        zout.writestr(item, data)
    for d in dylibs:
        zout.write(d, "Payload/Aweme.app/Frameworks/" + os.path.basename(d))
    zout.close(); zin.close()
    print("OK ->", dst)
    for n in names:
        print("  首位加载:", n)

if __name__ == "__main__":
    main()
