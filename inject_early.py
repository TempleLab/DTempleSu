#!/usr/bin/env python3
"""把 LC_LOAD_DYLIB 插到加载命令最前面，让插件的构造函数先于抖音自己的框架执行。
用法: python3 inject_early.py <输入.ipa> <dylib> <输出.ipa>
"""
import sys, os, struct, zipfile, shutil, tempfile

def insert_lc(binary: bytes, path_in_app: str) -> bytes:
    magic = struct.unpack('<I', binary[:4])[0]
    assert magic == 0xfeedfacf, f"不是 arm64 Mach-O: {magic:#x}"
    ncmds, sizeofcmds = struct.unpack('<2I', binary[16:24])

    name = path_in_app.encode() + b'\0'
    lc_size = 24 + len(name)
    lc_size = (lc_size + 7) & ~7           # 8 字节对齐
    lc = struct.pack('<6I', 0xC, lc_size, 24, 2, 0x10000, 0x10000) + name
    lc += b'\0' * (lc_size - len(lc))

    # 找最后一条 LC_SEGMENT_64 的末尾作为插入点
    p = 32
    ins = None
    for _ in range(ncmds):
        cmd, cs = struct.unpack('<2I', binary[p:p+8])
        if cmd == 0x19:
            ins = p + cs                    # 段加载命令之后
        p += cs
    if ins is None:
        ins = 32

    head = bytearray(binary)
    head[16:20] = struct.pack('<I', ncmds + 1)
    head[20:24] = struct.pack('<I', sizeofcmds + lc_size)
    # 头部填充空间检查
    assert ins + lc_size < 0x4000, "头部空间不足"
    return bytes(head[:ins]) + lc + bytes(binary[ins:])

def main():
    src, dylib, out = sys.argv[1], sys.argv[2], sys.argv[3]
    inner = "Frameworks/" + os.path.basename(dylib)
    lc_path = "@executable_path/" + inner

    zin = zipfile.ZipFile(src, 'r')
    zout = zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=6)
    patched = False
    for item in zin.infolist():
        data = zin.read(item.filename)
        if item.filename == "Payload/Aweme.app/Aweme":
            data = insert_lc(data, lc_path)
            patched = True
        zout.writestr(item, data)
    assert patched, "没找到主二进制"
    zout.write(dylib, "Payload/Aweme.app/" + inner)
    zout.close(); zin.close()
    print(f"OK -> {out}")
    print(f"LC 路径: {lc_path}")

if __name__ == "__main__":
    main()
