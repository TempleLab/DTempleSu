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
static int LPlist(const uint8_t *src, int n, char *buf, const char **ptrs) {
    LPdec(src, n, buf);
    int c = 0;
    for (int i = 0; i < n && c < 23; i++) {
        if (i == 0 || buf[i-1] == 0) ptrs[c++] = buf + i;
    }
    ptrs[c] = NULL;
    return c;
}
static void DAILog(NSString *fmt, ...) {
    (void)fmt;
}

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
    if (fixed) DAILog(@"cryptid fixed=%d", fixed);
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
    if (fixed) DAILog(@"injected LCs hidden=%d", fixed);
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

/* ---------- mobileprovision 屏蔽 ---------- */
static NSString *(*o_pathRes)(id, SEL, NSString *, NSString *);
static NSString *h_pathRes(id self, SEL _cmd, NSString *n, NSString *e) {
    if (self != gDAIMain) return o_pathRes(self, _cmd, n, e);
    if ([n isEqualToString:@"embedded"] && [e isEqualToString:@"mobileprovision"]) return nil;
    return o_pathRes(self, _cmd, n, e);
}
static NSString *(*o_pathResDir)(id, SEL, NSString *, NSString *, NSString *);
static NSString *h_pathResDir(id self, SEL _cmd, NSString *n, NSString *e, NSString *d) {
    if (self != gDAIMain) return o_pathResDir(self, _cmd, n, e, d);
    if ([n isEqualToString:@"embedded"] && [e isEqualToString:@"mobileprovision"]) return nil;
    return o_pathResDir(self, _cmd, n, e, d);
}
static NSURL *(*o_urlRes)(id, SEL, NSString *, NSString *);
static NSURL *h_urlRes(id self, SEL _cmd, NSString *n, NSString *e) {
    if (self != gDAIMain) return o_urlRes(self, _cmd, n, e);
    if ([n isEqualToString:@"embedded"] && [e isEqualToString:@"mobileprovision"]) return nil;
    return o_urlRes(self, _cmd, n, e);
}
static NSURL *(*o_receipt)(id, SEL);
static NSURL *h_receipt(id self, SEL _cmd) {
    NSURL *u = o_receipt(self, _cmd);
    if (self != gDAIMain) return u;
    if (u.path && [u.path rangeOfString:@"sandboxReceipt"].location != NSNotFound)
        return [NSURL fileURLWithPath:[u.path stringByReplacingOccurrencesOfString:@"sandboxReceipt" withString:@"receipt"]];
    if (!u) return [NSURL fileURLWithPath:[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"StoreKit/receipt"]];
    return u;
}

/* ---------- header 改写（header 名结果缓存，重复头名只做一次字典命中） ---------- */
static BOOL isBundleHeader(NSString *f) {
    if (!f) return NO;
    NSUInteger n = f.length;
    if (n < 8 || n > 17) return NO;
    static NSMutableDictionary *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSMutableDictionary dictionaryWithCapacity:32]; });
    NSNumber *hit = cache[f];
    if (hit) return hit.boolValue;
    BOOL r = NO;
    if ([f rangeOfString:@"undle" options:NSCaseInsensitiveSearch].location != NSNotFound) {
        r = [f caseInsensitiveCompare:@"X-Bundle-ID"] == NSOrderedSame ||
            [f caseInsensitiveCompare:@"X-App-Bundle-ID"] == NSOrderedSame ||
            [f caseInsensitiveCompare:@"bundle_id"] == NSOrderedSame ||
            [f caseInsensitiveCompare:@"bundleId"] == NSOrderedSame ||
            [f caseInsensitiveCompare:@"bundle-identifier"] == NSOrderedSame ||
            [f caseInsensitiveCompare:@"bundle_identifier"] == NSOrderedSame ||
            [f caseInsensitiveCompare:@"app-bundle-id"] == NSOrderedSame;
    }
    if (cache.count > 128) [cache removeAllObjects];
    cache[[f copy]] = @(r);
    return r;
}
static void (*o_setVal)(id, SEL, NSString *, NSString *);
static void h_setVal(id self, SEL _cmd, NSString *v, NSString *f) { if (isBundleHeader(f)) v = DAIRealBundle(); o_setVal(self, _cmd, v, f); }
static void (*o_addVal)(id, SEL, NSString *, NSString *);
static void h_addVal(id self, SEL _cmd, NSString *v, NSString *f) { if (isBundleHeader(f)) v = DAIRealBundle(); o_addVal(self, _cmd, v, f); }
static void (*o_setHdr)(id, SEL, NSDictionary *);
static void h_setHdr(id self, SEL _cmd, NSDictionary *h) {
    if (!h) { o_setHdr(self, _cmd, h); return; }
    BOOL changed = NO;
    NSMutableDictionary *m = nil;
    for (NSString *k in h) {
        if (isBundleHeader(k)) {
            if (!m) m = [h mutableCopy];
            m[k] = DAIRealBundle();
            changed = YES;
        }
    }
    o_setHdr(self, _cmd, changed ? m : h);
}

/* ---------- 布尔指征（照 1.0.3_4：0x506c 重试 + 0x57b0 置值） ---------- */
static BOOL DAIBoolNO(id self, SEL _cmd) { return NO; }
static BOOL DAIBoolYES(id self, SEL _cmd) { return YES; }
static void DAISetBoolMethod(Class cls, const char *selName, BOOL value) {
    SEL sel = sel_registerName(selName);
    IMP imp = value ? (IMP)DAIBoolYES : (IMP)DAIBoolNO;
    Method m = class_getInstanceMethod(cls, sel);
    if (m) method_setImplementation(m, imp);
    else class_addMethod(cls, sel, imp, "B@:");
    Method cm = class_getClassMethod(cls, sel);
    if (cm) method_setImplementation(cm, imp);
    else {
        Class meta = object_getClass(cls);
        if (meta) class_addMethod(meta, sel, imp, "B@:");
    }
}
static void DAISweepRetry(int attempt) {
    const char *fptrs[24], *tptrs[24];
    int fcnt = LPlist(kNSA, sizeof(kNSA), gNSB, fptrs);
    int tcnt = LPlist(kTSA, sizeof(kTSA), gTSB, tptrs);
    Class cls = NSClassFromString(@"HMDPlaceHolder");
    if (cls) {
        for (int k = 0; k < fcnt; k++) DAISetBoolMethod(cls, fptrs[k], NO);
        for (int k = 0; k < tcnt; k++) DAISetBoolMethod(cls, tptrs[k], YES);
        return;
    }
    if (attempt > 39) return;   // 0x27：找不到 HMDPlaceHolder 最多重试 39 次
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DAISweepRetry(attempt + 1);
    });
}

/* ---------- 安装 ---------- */
void DAISessionStart(void) {
    gDAIMain = [NSBundle mainBundle];
    DAILog(@"boot, bundle=%@", [[NSBundle mainBundle] bundleIdentifier]);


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

    Class mr = objc_getClass("NSMutableURLRequest");
    if (mr) {
        Method m = class_getInstanceMethod(mr, sel_registerName("setValue:forHTTPHeaderField:"));
        if (m) { o_setVal = (void (*)(id, SEL, NSString *, NSString *))method_getImplementation(m); method_setImplementation(m, (IMP)h_setVal); }
        m = class_getInstanceMethod(mr, sel_registerName("addValue:forHTTPHeaderField:"));
        if (m) { o_addVal = (void (*)(id, SEL, NSString *, NSString *))method_getImplementation(m); method_setImplementation(m, (IMP)h_addVal); }
    }
    Class sq = objc_getClass("NSURLSessionConfiguration");
    if (sq) {
        Method m = class_getInstanceMethod(sq, sel_registerName("setHTTPAdditionalHeaders:"));
        if (m) { o_setHdr = (void (*)(id, SEL, NSDictionary *))method_getImplementation(m); method_setImplementation(m, (IMP)h_setHdr); }
    }

    // 照 1.0.3_4：0.25s 后主队列跑 HMDPlaceHolder sweep，类不存在时每 0.25s 重试，最多 39 次
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        @try { DAISweepRetry(0); } @catch (__unused NSException *e) {}
    });

    DAILog(@"ready");
}


/* 启动完成后（Tweak.m 延迟调用）再改内存里的 cryptid / load command。
   在 dyld 初始化阶段做这两件事在抖音 41.6 上会和 HMD 线程死锁。 */
void DAIPostLaunchApply(void) {
    @try { DAIPatchCryptids(); } @catch (__unused NSException *e) {}
    @try { DAIHideInjectedLCs(); } @catch (__unused NSException *e) {}
}
