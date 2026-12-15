#define DAILog(...) do {} while (0)
// DAILoginPay.m
// 诉说抖音助手 · 登录/支付模块
// 移植自 DDAllInOne v19：cryptid 内存修正 + mobileprovision 屏蔽 + bundle 伪装 + receipt + header + 布尔
// 默认常开，不提供开关（避免用户误关导致登录失败）

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#import <mach-o/dyld_images.h>
#import <mach-o/loader.h>
#import <mach/mach.h>
#include <dlfcn.h>
#include <string.h>

static const char *LPdec(const uint8_t *src, int n, char *out);
static const uint8_t kRBA[] = {0x08,0x04,0x06,0x45,0x18,0x18,0x45,0x02,0x1b,0x03,0x04,0x05,0x0e,0x45,0x1e,0x0c,0x08,0x45,0x2a,0x1c,0x0e,0x06,0x0e};
static NSString *DAIRealBundle(void) {
    static NSString *v = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        char b[24];
        LPdec(kRBA, sizeof(kRBA), b);
        v = @(b);
    });
    return v;
}
static __unsafe_unretained NSBundle *gDAIMain = nil;

static const uint8_t kIDA[] = {0x28,0x2d,0x29,0x1e,0x05,0x0f,0x07,0x0e,0x22,0x0f,0x0e,0x05,0x1f,0x02,0x0d,0x02,0x0e,0x19,0x6b,0x08,0x04,0x06,0x45,0x18,0x18,0x45,0x02,0x1b,0x03,0x04,0x05,0x0e,0x45,0x1e,0x0c,0x08,0x45,0x2a,0x1c,0x0e,0x06,0x0e,0x6b,0x2a,0x1b,0x1b,0x22,0x0f,0x0e,0x05,0x1f,0x02,0x0d,0x02,0x0e,0x19,0x3b,0x19,0x0e,0x0d,0x02,0x13,0x6b,0x58,0x21,0x3f,0x3b,0x2e,0x2a,0x5f,0x3e,0x3e,0x5c,0x45,0x6b,0x28,0x23,0x2a,0x25,0x25,0x2e,0x27,0x34,0x25,0x2a,0x26,0x2e,0x6b,0x2a,0x1b,0x1b,0x4b,0x38,0x1f,0x04,0x19,0x0e,0x6b,0x2a,0x3b,0x3b,0x34,0x38,0x3f,0x24,0x39,0x2e,0x34,0x2a,0x3b,0x3b,0x34,0x22,0x2f,0x6b,0x5a,0x5a,0x59,0x53,0x6b,0x38,0x38,0x2a,0x1b,0x1b,0x22,0x2f};
static const uint8_t kNSA[] = {0x02,0x18,0x2a,0x1b,0x1b,0x38,0x1f,0x04,0x19,0x0e,0x39,0x0e,0x08,0x0e,0x02,0x1b,0x1f,0x38,0x0a,0x05,0x0f,0x09,0x04,0x13,0x6b,0x02,0x18,0x38,0x02,0x06,0x1e,0x07,0x0a,0x1f,0x04,0x19,0x6b,0x02,0x18,0x21,0x0a,0x02,0x07,0x09,0x19,0x04,0x00,0x0e,0x05,0x6b,0x02,0x18,0x21,0x0a,0x02,0x07,0x29,0x19,0x0e,0x0a,0x00,0x6b,0x02,0x18,0x21,0x0a,0x02,0x07,0x29,0x19,0x04,0x00,0x0e,0x05,0x6b,0x02,0x18,0x21,0x0a,0x02,0x07,0x09,0x19,0x0e,0x0a,0x00,0x6b,0x03,0x0a,0x18,0x21,0x0a,0x02,0x07,0x29,0x19,0x0e,0x0a,0x00,0x2d,0x02,0x07,0x0e,0x18,0x6b,0x02,0x18,0x22,0x05,0x01,0x0e,0x08,0x1f,0x0e,0x0f,0x6b,0x02,0x18,0x3b,0x07,0x1e,0x0c,0x22,0x05,0x01,0x0e,0x08,0x1f,0x0e,0x0f,0x6b,0x02,0x18,0x29,0x0e,0x02,0x05,0x0c,0x2f,0x0e,0x09,0x1e,0x0c,0x0c,0x0e,0x0f,0x6b,0x02,0x18,0x3b,0x0e,0x19,0x18,0x04,0x05,0x38,0x02,0x0c,0x05,0x6b,0x03,0x0a,0x18,0x3b,0x0e,0x19,0x18,0x04,0x05,0x38,0x02,0x0c,0x05,0x6b,0x02,0x18,0x28,0x19,0x0a,0x08,0x00,0x0e,0x0f,0x6b,0x02,0x18,0x3f,0x0a,0x06,0x1b,0x0e,0x19,0x0e,0x0f,0x6b,0x02,0x18,0x28,0x03,0x0a,0x05,0x05,0x0e,0x07,0x3f,0x0e,0x18,0x1f,0x2d,0x07,0x02,0x0c,0x03,0x1f,0x6b,0x02,0x18,0x3f,0x0e,0x18,0x1f,0x2d,0x07,0x02,0x0c,0x03,0x1f,0x2a,0x1b,0x1b,0x22,0x05,0x18,0x1f,0x0a,0x07,0x07,0x0e,0x0f};
static const uint8_t kTSA[] = {0x02,0x18,0x2d,0x19,0x04,0x06,0x2a,0x1b,0x1b,0x38,0x1f,0x04,0x19,0x0e,0x6b,0x02,0x18,0x2d,0x19,0x04,0x06,0x2a,0x1b,0x1b,0x18,0x1f,0x04,0x19,0x0e,0x6b,0x02,0x18,0x2a,0x1b,0x1b,0x38,0x1f,0x04,0x19,0x0e,0x29,0x1e,0x02,0x07,0x0f,0x6b,0x02,0x18,0x2a,0x1b,0x1b,0x38,0x1f,0x04,0x19,0x0e,0x28,0x03,0x0a,0x05,0x05,0x0e,0x07,0x6b,0x02,0x18,0x28,0x03,0x0a,0x05,0x05,0x0e,0x07,0x2a,0x1b,0x1b,0x38,0x1f,0x04,0x19,0x0e,0x6b,0x02,0x18,0x28,0x03,0x0a,0x05,0x05,0x0e,0x07,0x3f,0x0e,0x18,0x1f,0x2d,0x07,0x02,0x0c,0x03,0x1f,0x24,0x19,0x2a,0x1b,0x1b,0x38,0x1f,0x04,0x19,0x0e,0x6b,0x02,0x18,0x2d,0x19,0x04,0x06,0x02,0x3f,0x1e,0x05,0x0e,0x18};
static char gIDB[128], gNSB[240], gTSB[125];

static const char *LPdec(const uint8_t *src, int n, char *out) {
    for (int i = 0; i < n; i++) out[i] = (char)(src[i] ^ 0x6B);
    out[n] = 0;
    return out;
}
static const char **LPlist(const uint8_t *src, int n, char *buf, int *count) {
    static const char *ptrs[24];
    LPdec(src, n, buf);
    int c = 0;
    for (int i = 0; i < n && c < 23; i++) {
        if (i == 0 || buf[i-1] == 0) ptrs[c++] = buf + i;
    }
    ptrs[c] = NULL;
    if (count) *count = c;
    return ptrs;
}
/* 付费通行开关：关闭时回执与布尔指征全部放行原始实现 */
static BOOL DAIPayOn(void) { return YES; }

static void DAIMakeWritable(void *a, size_t l) {
    if (!l) return;
    vm_address_t pg = (vm_address_t)a & ~(vm_page_size - 1);
    vm_size_t sz = (((vm_address_t)a + l) - pg + vm_page_size - 1) & ~(vm_page_size - 1);
    vm_protect(mach_task_self(), pg, sz, false, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
}

/* ---------- cryptid 0->1（登录决定性） ---------- */
static int DAIPatchCryptids(void) {
    int fixed = 0;
    uint32_t n = _dyld_image_count();
    for (uint32_t i = 0; i < n; i++) {
        const char *name = _dyld_get_image_name(i);
        if (!name || !strstr(name, "/Aweme.app/")) continue;
        const struct mach_header_64 *h = (const struct mach_header_64 *)_dyld_get_image_header(i);
        if (!h || h->magic != MH_MAGIC_64) continue;
        uintptr_t cur = (uintptr_t)(h + 1);
        for (uint32_t j = 0; j < h->ncmds; j++) {
            struct load_command *lc = (struct load_command *)cur;
            if (!lc->cmdsize) break;
            if (lc->cmd == LC_ENCRYPTION_INFO_64) {
                struct encryption_info_command_64 *ei = (void *)lc;
                if (ei->cryptid == 0) { DAIMakeWritable(&ei->cryptid, 4); ei->cryptid = 1; fixed++; }
            } else if (lc->cmd == LC_ENCRYPTION_INFO) {
                struct encryption_info_command *ei = (void *)lc;
                if (ei->cryptid == 0) { DAIMakeWritable(&ei->cryptid, 4); ei->cryptid = 1; fixed++; }
            }
            cur += lc->cmdsize;
        }
    }
if (fixed) {}
    return fixed;
}




static BOOL DAINonSystemDylib(const char *p) {
    if (!p || !*p) return NO;
    /* 官方主程序里的加载项只有这三类前缀 */
    if (!strncmp(p, "/usr/lib/", 9)) return NO;
    if (!strncmp(p, "/System/", 8)) return NO;
    if (!strncmp(p, "@rpath/", 7)) return NO;
    return YES;
}

static void DAIHandleLoadCommand(struct load_command *lc, char *path) {
    static const char *fake = "/usr/lib/libSystem.B.dylib";
    DAIMakeWritable(lc, lc->cmdsize);
    size_t avail = lc->cmdsize - offsetof(struct dylib_command, dylib);
    if (avail > strlen(fake) + 1) {
        memset(path, 0, avail);
        strcpy(path, fake);
    } else {
        memset(path, 0, avail);      // 放不下就留空，扫描侧看不到插件名
    }
}

/* ---------- 抹掉注入产生的 LC_LOAD_DYLIB ---------- */
// 官方主二进制只有系统库/@rpath 的加载项；注入包会多出插件自身那条。
// dyld 已加载完毕，改写内存里的头只影响 App 自己的扫描，不影响运行。
static void DAIHideInjectedLCs(void) {
    int fixed = 0;
    uint32_t total = _dyld_image_count();
    for (uint32_t i = 0; i < total; i++) {
        const char *iname = _dyld_get_image_name(i);
        if (!iname) continue;
        /* 只处理主可执行与 AwemeCore 这类宿主镜像，跳过系统库 */
        if (!strstr(iname, "/Aweme.app/")) continue;
        const struct mach_header_64 *h = (const struct mach_header_64 *)_dyld_get_image_header(i);
        if (!h || h->magic != MH_MAGIC_64) continue;
        uintptr_t cur = (uintptr_t)(h + 1);
        for (uint32_t j = 0; j < h->ncmds; j++) {
            struct load_command *lc = (struct load_command *)cur;
            if (!lc->cmdsize) break;
            if (lc->cmd == LC_LOAD_DYLIB || lc->cmd == 0x80000018 /* weak */ ||
                lc->cmd == 0x8000001f /* reexport */ || lc->cmd == 0x80000023 /* upward */) {
                struct dylib_command *dc = (struct dylib_command *)lc;
                char *path = (char *)lc + dc->dylib.name.offset;
                if (DAINonSystemDylib(path)) {
                    DAIHandleLoadCommand(lc, path);
                    fixed++;
                }
            }
            cur += lc->cmdsize;
        }
    }
if (fixed) {}
}

/* ---------- bundle 身份 ---------- */
// 官方包 Info.plist 原值（41.4.0 实测）
static NSDictionary *DAIIdentityKeys(void) {
    static NSDictionary *d = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        LPdec(kIDA, sizeof(kIDA), gIDB);
        char *p = gIDB;
        NSString *k1 = @(p); p += strlen(p) + 1;
        NSString *v1 = @(p); p += strlen(p) + 1;
        NSString *k2 = @(p); p += strlen(p) + 1;
        NSString *v2 = @(p); p += strlen(p) + 1;
        NSString *k3 = @(p); p += strlen(p) + 1;
        NSString *v3 = @(p); p += strlen(p) + 1;
        NSString *k4 = @(p); p += strlen(p) + 1;
        NSString *v4 = @(p); p += strlen(p) + 1;
        NSString *k5 = @(p);
        d = @{
            k1: v1,
            k2: v2,
            k3: v3,
            k4: @1142110895,
            k5: v4,
        };
    });
    return d;
}

static NSString *(*o_bid)(id, SEL);
static NSString *h_bid(id self, SEL _cmd) { if (self == gDAIMain) return DAIRealBundle(); return o_bid(self, _cmd); }

static NSDictionary *(*o_info)(id, SEL);
static NSDictionary *h_info(id self, SEL _cmd) {
    NSDictionary *d = o_info(self, _cmd);
    if (self != gDAIMain || !d) return d;
    static NSDictionary *cached = nil;
    if (!cached) {
        NSMutableDictionary *m = [d mutableCopy];
        if (m) {
            [m addEntriesFromDictionary:DAIIdentityKeys()];
            cached = [m copy];
        }
    }
    return cached ?: d;
}

static id (*o_key)(id, SEL, NSString *);
static id h_key(id self, SEL _cmd, NSString *k) {
    if (self == gDAIMain) {
        id v = DAIIdentityKeys()[k];
        if (v) return v;
    }
    return o_key(self, _cmd, k);
}

static NSBundle *(*o_main)(id, SEL);
static NSBundle *h_main(id self, SEL _cmd) { return o_main(self, _cmd); }

/* ---------- mobileprovision 屏蔽 ---------- */
static BOOL isProv(NSString *p) {
    if (!p) return NO;
    NSUInteger n = p.length;
    if (n < 6 || n > 400) return NO;
    if ([p hasSuffix:@"embedded.mobileprovision"]) return YES;

    // fileExistsAtPath: 是热路径，每次调用都做 UTF8String 转换会持续吃 CPU。
    // 这里改成栈上取串 + 结果缓存：同样的路径只扫一次。
    static NSCache<NSString *, NSNumber *> *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSCache new]; cache.countLimit = 512; });
    NSNumber *hit = [cache objectForKey:p];
    if (hit) return hit.boolValue;

    char buf[420];
    BOOL prov = NO;
    if ([p getCString:buf maxLength:sizeof(buf) encoding:NSUTF8StringEncoding]) {
        if (strstr(buf, "jb") || strstr(buf, "JB") || strstr(buf, "jail") ||
            strstr(buf, "ydia") || strstr(buf, "strate") || strstr(buf, "rida") ||
            strstr(buf, "ycript") || strstr(buf, "elkit")) {
            static const char *bad[] = {"jailbreakd.plist", "libjailbreak", "/jb/", "injectme.plist",
                                        "cydia", "substrate", "frida", "cycript", "/var/jb/", "ellekit", NULL};
            for (int i = 0; bad[i]; i++) if (strcasestr(buf, bad[i])) { prov = YES; break; }
        }
    }
    [cache setObject:@(prov) forKey:p];
    return prov;
}

static NSString *(*o_pathRes)(id, SEL, NSString *, NSString *);
static NSString *h_pathRes(id self, SEL _cmd, NSString *n, NSString *e) {
    if ([n isEqualToString:@"embedded"] && [e isEqualToString:@"mobileprovision"]) return nil;
    return o_pathRes(self, _cmd, n, e);
}
static NSString *(*o_pathResDir)(id, SEL, NSString *, NSString *, NSString *);
static NSString *h_pathResDir(id self, SEL _cmd, NSString *n, NSString *e, NSString *d) {
    if ([n isEqualToString:@"embedded"] && [e isEqualToString:@"mobileprovision"]) return nil;
    return o_pathResDir(self, _cmd, n, e, d);
}
static NSURL *(*o_urlRes)(id, SEL, NSString *, NSString *);
static NSURL *h_urlRes(id self, SEL _cmd, NSString *n, NSString *e) {
    if ([n isEqualToString:@"embedded"] && [e isEqualToString:@"mobileprovision"]) return nil;
    return o_urlRes(self, _cmd, n, e);
}
static NSURL *(*o_receipt)(id, SEL);
static NSURL *h_receipt(id self, SEL _cmd) {
    if (!DAIPayOn()) return o_receipt(self, _cmd);
    NSURL *u = o_receipt(self, _cmd);
    if (self == gDAIMain) {
        if (u.path && [u.path rangeOfString:@"sandboxReceipt"].location != NSNotFound)
            return [NSURL fileURLWithPath:[u.path stringByReplacingOccurrencesOfString:@"sandboxReceipt" withString:@"receipt"]];
        if (!u) return [NSURL fileURLWithPath:[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"StoreKit/receipt"]];
    }
    return u;
}

/* ---------- header 改写 ---------- */
static BOOL isBundleHeader(NSString *f) {
    if (!f) return NO;
    NSUInteger n = f.length;
    if (n < 8 || n > 17) return NO;
    // 每个请求头都会走这里，用 C 串比较而不是 ICU 的 caseInsensitiveCompare
    const char *c = f.UTF8String;
    if (!c) return NO;
    char c0 = (char)(c[0] | 0x20);           // 只可能是 x / b / a 开头
    if (c0 != 'x' && c0 != 'b' && c0 != 'a') return NO;
    static const char *names[] = {"X-Bundle-ID", "X-App-Bundle-ID", "bundle_id", "bundleId",
                                  "bundle-identifier", "bundle_identifier", "app-bundle-id", NULL};
    for (int i = 0; names[i]; i++) if (strcasecmp(c, names[i]) == 0) return YES;
    return NO;
}
static void (*o_setVal)(id, SEL, NSString *, NSString *);
static void h_setVal(id self, SEL _cmd, NSString *v, NSString *f) { if (isBundleHeader(f)) v = DAIRealBundle(); o_setVal(self, _cmd, v, f); }
static void (*o_addVal)(id, SEL, NSString *, NSString *);
static void h_addVal(id self, SEL _cmd, NSString *v, NSString *f) { if (isBundleHeader(f)) v = DAIRealBundle(); o_addVal(self, _cmd, v, f); }
static NSDictionary *(*o_getHdr)(id, SEL);
static NSDictionary *h_getHdr(id self, SEL _cmd) { return o_getHdr(self, _cmd); }
static void (*o_setHdr)(id, SEL, NSDictionary *);
static void h_setHdr(id self, SEL _cmd, NSDictionary *h) {
    if (!h) { o_setHdr(self, _cmd, h); return; }
    NSMutableDictionary *m = [h mutableCopy];
    for (NSString *k in h) if (isBundleHeader(k)) m[k] = DAIRealBundle();
    o_setHdr(self, _cmd, m);
}

/* ---------- 布尔指征 ---------- */
static void force_no(Method m) {
    if (!m) return;
    const char *t = method_getTypeEncoding(m);
    if (!t || (t[0] != 'c' && t[0] != 'B' && t[0] != 'i')) return;
    method_setImplementation(m, imp_implementationWithBlock(^BOOL(id _s){ return NO; }));
}
static void force_yes(Method m) {
    if (!m) return;
    const char *t = method_getTypeEncoding(m);
    if (!t || (t[0] != 'c' && t[0] != 'B' && t[0] != 'i')) return;
    method_setImplementation(m, imp_implementationWithBlock(^BOOL(id _s){ return YES; }));
}
static void DAISweepBools(void) {
    int fcnt = 0, tcnt = 0;
    const char **falseSels = LPlist(kNSA, sizeof(kNSA), gNSB, &fcnt);
    const char **trueSels = LPlist(kTSA, sizeof(kTSA), gTSB, &tcnt);
    Class cls = NSClassFromString(@"HMDPlaceHolder");
    if (!cls) { DAILog(@"HMDPlaceHolder missing"); return; }
    int fh = 0, th = 0;
    for (int k = 0; k < fcnt; k++) { Method m = class_getInstanceMethod(cls, sel_registerName(falseSels[k])); if (m) { force_no(m); fh++; } }
    for (int k = 0; k < tcnt; k++) { Method m = class_getInstanceMethod(cls, sel_registerName(trueSels[k])); if (m) { force_yes(m); th++; } }
}

/* ---------- 安装 ---------- */
void DAISessionStart(void) {
    gDAIMain = [NSBundle mainBundle];

    @try { DAIPatchCryptids(); } @catch (__unused NSException *e) {}
    @try { DAIHideInjectedLCs(); } @catch (__unused NSException *e) {}

    Class nb = objc_getClass("NSBundle");
    if (nb) {
        Method m;
        m = class_getInstanceMethod(nb, sel_registerName("bundleIdentifier"));
        if (m) { o_bid = (NSString *(*)(id, SEL))method_getImplementation(m); method_setImplementation(m, (IMP)h_bid); }
        m = class_getInstanceMethod(nb, sel_registerName("infoDictionary"));
        if (m) { o_info = (NSDictionary *(*)(id, SEL))method_getImplementation(m); method_setImplementation(m, (IMP)h_info); }
        m = class_getInstanceMethod(nb, sel_registerName("objectForInfoDictionaryKey:"));
        if (m) { o_key = (id (*)(id, SEL, NSString *))method_getImplementation(m); method_setImplementation(m, (IMP)h_key); }
        m = class_getInstanceMethod(nb, sel_registerName("pathForResource:ofType:"));
        if (m) { o_pathRes = (NSString *(*)(id, SEL, NSString *, NSString *))method_getImplementation(m); method_setImplementation(m, (IMP)h_pathRes); }
        m = class_getInstanceMethod(nb, sel_registerName("pathForResource:ofType:inDirectory:"));
        if (m) { o_pathResDir = (NSString *(*)(id, SEL, NSString *, NSString *, NSString *))method_getImplementation(m); method_setImplementation(m, (IMP)h_pathResDir); }
        m = class_getInstanceMethod(nb, sel_registerName("URLForResource:withExtension:"));
        if (m) { o_urlRes = (NSURL *(*)(id, SEL, NSString *, NSString *))method_getImplementation(m); method_setImplementation(m, (IMP)h_urlRes); }
        m = class_getInstanceMethod(nb, sel_registerName("appStoreReceiptURL"));
        if (m) { o_receipt = (NSURL *(*)(id, SEL))method_getImplementation(m); method_setImplementation(m, (IMP)h_receipt); }
    }

    // fileExistsAtPath: 不再挂钩：它是全 App 最高频的调用之一（图片缓存、资源检查），
    // 挂上去等于每次文件判断都多一次缓存查找。越狱路径隐藏只对越狱设备有意义，
    // 自签/TrollStore 环境不需要，去掉后 mobileprovision 仍由 NSBundle 那两道挡住。

    // 会话级 header：抖音有部分请求通过 configuration 下发包名，必须一并改回官方值。
    // 每个会话只读一次，不构成热路径。
    Class sq = objc_getClass("NSURLSessionConfiguration");
    if (sq) {
        Method m = class_getInstanceMethod(sq, sel_registerName("HTTPAdditionalHeaders"));
        if (m) {
            o_getHdr = (NSDictionary *(*)(id, SEL))method_getImplementation(m);
            method_setImplementation(m, (IMP)h_getHdr);
        }
        m = class_getInstanceMethod(sq, sel_registerName("setHTTPAdditionalHeaders:"));
        if (m) {
            o_setHdr = (void (*)(id, SEL, NSDictionary *))method_getImplementation(m);
            method_setImplementation(m, (IMP)h_setHdr);
        }
    }

    Class mr = objc_getClass("NSMutableURLRequest");
    if (mr) {
        Method m = class_getInstanceMethod(mr, sel_registerName("setValue:forHTTPHeaderField:"));
        if (m) { o_setVal = (void (*)(id, SEL, NSString *, NSString *))method_getImplementation(m); method_setImplementation(m, (IMP)h_setVal); }
        m = class_getInstanceMethod(mr, sel_registerName("addValue:forHTTPHeaderField:"));
        if (m) { o_addVal = (void (*)(id, SEL, NSString *, NSString *))method_getImplementation(m); method_setImplementation(m, (IMP)h_addVal); }
    }

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        @try { DAIPatchCryptids(); DAISweepBools(); } @catch (__unused NSException *e) {}
    });
}
