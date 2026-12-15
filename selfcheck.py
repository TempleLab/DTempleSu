#!/usr/bin/env python3
"""DTempleSu · 发布前自检
1) 用真实 Mach-O 复算 fishhook 的地址计算，越界即报错
2) 扫描源码里的已知崩溃模式
3) 校验产物签名与架构
"""
import struct, sys, re, subprocess
from pathlib import Path

ROOT = Path('/var/minis/workspace/DTempleSu')
TARGET = Path('/tmp/dy/Payload/Aweme.app/Frameworks/AwemeCore.framework/AwemeCore')
SELF = Path(sys.argv[1]) if len(sys.argv) > 1 else Path('/var/minis/attachments/SuShuo_custom_v20.dylib')

MH_MAGIC_64 = 0xfeedfacf
LC_SEGMENT_64 = 0x19
LC_SYMTAB = 0x2
LC_DYSYMTAB = 0xb
S_LAZY = 0x7
S_NONLAZY = 0x6

TARGETS = {'open', 'openat', 'fopen', 'stat', 'lstat', 'access', 'stat$INODE64', 'lstat$INODE64'}

def parse(path):
    data = path.read_bytes()
    magic, cputype, _ = struct.unpack_from('<Iii', data, 0)
    assert magic == MH_MAGIC_64, f'{path}: not 64-bit mach-o'
    ncmds = struct.unpack_from('<I', data, 16)[0]
    off = 32
    segs, symtab, dysym = [], None, None
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from('<II', data, off)
        if cmd == LC_SEGMENT_64:
            segname = data[off+8:off+24].rstrip(b'\0').decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<QQQQ', data, off+24)
            nsects = struct.unpack_from('<I', data, off+64)[0]
            sects = []
            so = off + 72
            for _ in range(nsects):
                sname = data[so:so+16].rstrip(b'\0').decode()
                addr, size = struct.unpack_from('<QQ', data, so+32)
                offset = struct.unpack_from('<I', data, so+48)[0]
                flags, reserved1, reserved2 = struct.unpack_from('<III', data, so+64)
                sects.append(dict(name=sname, addr=addr, size=size, offset=offset,
                                  flags=flags, r1=reserved1, r2=reserved2))
                so += 80
            segs.append(dict(name=segname, vmaddr=vmaddr, vmsize=vmsize,
                             fileoff=fileoff, filesize=filesize, sects=sects))
        elif cmd == LC_SYMTAB:
            symtab = struct.unpack_from('<IIII', data, off+8)
        elif cmd == LC_DYSYMTAB:
            dysym = struct.unpack_from('<IIIIII', data, off+8)
        off += cmdsize
    return data, segs, symtab, dysym

def simulate(path):
    """按照 C 实现同一套算法复算，检查地址是否落在段内"""
    data, segs, symtab, dysym = parse(path)
    if not symtab or not dysym:
        return 0, 0, []
    symoff, nsyms, stroff, strsize = symtab
    tocoff, ntoc, modtaboff, nmodtab, indirectsymoff, nindirectsyms = dysym
    errs, hits = [], []
    for seg in segs:
        for s in seg['sects']:
            if (s['flags'] & 0xff) not in (S_LAZY, S_NONLAZY):
                continue
            if s['size'] == 0:
                continue
            base = s['addr']                      # hdr(已滑动) + addr
            if not (seg['vmaddr'] <= base and base + s['size'] <= seg['vmaddr'] + seg['vmsize']):
                errs.append(f"{path.name}:{seg['name']},{s['name']} 越界 base=0x{base:x}")
                continue
            n = s['size'] // 8
            idx_base = s['r1']
            if idx_base + n > nindirectsyms:
                errs.append(f"{path.name}:{s['name']} 间接符号越界")
                continue
            for k in range(n):
                si = struct.unpack_from('<I', data, indirectsymoff + (idx_base + k) * 4)[0]
                if si in (0x80000000, 0x40000000) or si >= nsyms:
                    continue
                n_strx = struct.unpack_from('<I', data, symoff + si * 16)[0]
                if n_strx == 0 or n_strx >= strsize:
                    continue
                end = data.find(b'\0', stroff + n_strx)
                name = data[stroff + n_strx:end].decode('latin1')
                if name.startswith('_') and name[1:] in TARGETS:
                    hits.append(name)
    return len(hits), len(errs), errs, hits

def check_sources():
    problems = []
    src = ROOT / 'Sources'
    for f in list(src.glob('*.m')) + [ROOT / 'Tweak.m']:
        t = f.read_text(errors='replace')
        # %@ 传 C 字符串
        for m in re.finditer(r'stringWithFormat:@"[^"]*%@[^"]*"[^;]{0,200}', t):
            seg = m.group(0)
            if re.search(r'@[A-Z_]*VERSION\b', seg) and '@"v' not in seg and '@DAI' not in seg:
                problems.append(f'{f.name}: %@ 可能收到 C 字符串 -> {seg[:70]}')
        # method_setImplementation 前是否检查类型编码
        for m in re.finditer(r'method_setImplementation\(([^,]+), \(IMP\)?\s*imp_implementationWithBlock', t):
            ctx = t[max(0, m.start()-600):m.start()]
            if 'method_getTypeEncoding' not in ctx:
                problems.append(f'{f.name}: method_setImplementation 缺少类型编码检查')
    return problems

def check_main_thread():
    bad = []
    for f in list((ROOT/'Sources').glob('*.m')) + [ROOT/'Tweak.m']:
        t = f.read_text(errors='replace')
        for m in re.finditer(r'dispatch_get_main_queue\(\)[^;]{0,400}', t, re.S):
            seg = m.group(0)
            if 'objc_getClassList' in seg or 'class_copyMethodList' in seg:
                bad.append(f'{f.name}: 主线程上遍历类表')
    return bad


def check_hook_arity():
    bad = []
    for f in list((ROOT/'Sources').glob('*.m')) + [ROOT/'Tweak.m']:
        t = f.read_text(errors='replace')
        for m in re.finditer(r'imp_implementationWithBlock\(\^([^)]*)\)', t):
            params = m.group(1)
            nargs = params.count(',') + (1 if params.strip() else 0) - 1   # 去掉 self
            ctx = t[max(0, m.start()-500):m.start()]
            sels = re.findall(r'sel_registerName\("([^"]+)"\)', ctx)
            selname = sels[-1] if sels else ''      # 取最近的一个选择器
            if selname:
                need = selname.count(':')
                if nargs != need:
                    bad.append(f'{f.name}: -{selname} 需要 {need} 参，块写了 {nargs}')
    return bad


def check_binary():
    out = []
    if not SELF.exists():
        return ['产物不存在']
    r = subprocess.run(['file', str(SELF)], capture_output=True, text=True)
    if 'Mach-O 64-bit arm64' not in r.stdout:
        out.append('产物不是 arm64 Mach-O')
    code = SELF.read_bytes()
    if b'__LLVM' in code[:0x4000]:
        out.append('产物含可疑段')
    return out

def main():
    fails = 0
    print('== 1. fishhook 地址复算 ==')
    for p in (SELF,):
        if not p.exists():
            print(f'  skip {p.name}'); continue
        hits, nerr, errs, names = simulate(p)
        print(f'  {p.name}: 命中符号 {hits} 个, 越界 {nerr}')
        if names:
            print('     ', sorted(set(names)))
        for e in errs[:5]:
            print('     ✗', e)
        fails += nerr
    if TARGET.exists():
        hits, nerr, errs, names = simulate(TARGET)
        print(f'  [参考] {TARGET.name}: 间接符号 {hits}, 越界 {nerr}（链式绑定，本插件不再遍历）')
    print('== 2. 源码崩溃模式 ==')
    probs = check_sources()
    for p in probs[:20]:
        print('  ✗', p)
    if not probs:
        print('  通过')
    fails += len(probs)
    print('== 2b. 主线程开销 ==')
    mt = check_main_thread()
    for x in mt[:10]:
        print('  ✗', x)
    if not mt:
        print('  通过')
    fails += len(mt)
    print('== 2c. 钩子参数个数 ==')
    ha = check_hook_arity()
    for x in ha[:10]:
        print('  ✗', x)
    if not ha:
        print('  通过')
    fails += len(ha)
    print('== 3. 产物校验 ==')
    bp = check_binary()
    for p in bp:
        print('  ✗', p)
    if not bp:
        print('  通过')
    fails += len(bp)
    print()
    print('结果:', 'PASS' if fails == 0 else f'FAIL ({fails} 项)')
    return 0 if fails == 0 else 1

if __name__ == '__main__':
    sys.exit(main())
