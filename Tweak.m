#import <UIKit/UIKit.h>
#import "DAIConfig.h"
#import "DAISettingsInjector.h"
#import "DAILoginPay.h"

// DTempleSu · 只做三件事：帐号通行 / 团购通行 / 付费通行的真实状态检测，
// 以及把这些状态挂进抖音自己的设置页。其余功能模块已全部移除。

/// 只认 com.ss.iphone.ugc.Aweme 前缀，后缀不限（Aweme1 / Aweme08 / AwemeLite …）
static BOOL DTSSupportedHost(void) {
    NSString *bid = [NSBundle mainBundle].bundleIdentifier ?: @"";
    return [bid hasPrefix:@"com.ss.iphone.ugc.Aweme"];
}


__attribute__((constructor))
static void DAIInit(void) {
    @autoreleasepool {
        if (!DTSSupportedHost()) return;
        @try { DAISessionStart(); } @catch (__unused NSException *e) {}

        // 41.6 上 dyld 初始化阶段做 vm_protect(VM_PROT_COPY)（改 cryptid / 隐藏注入 LC /
        // 改 dyld 镜像表）会和 HMD 线程 turnstile 死锁，启动 20 秒后被看门狗杀掉。
        // 统一挪到启动完成、主队列空闲后（延迟 1 秒）再做。
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            @autoreleasepool {
                @try { DAIPostLaunchApply(); } @catch (__unused NSException *e) {}
                extern void DAIEnvPrepare(void);
                @try { DAIEnvPrepare(); } @catch (__unused NSException *e) {}
            }
        });

#ifndef TS_LITE
        dispatch_async(dispatch_get_main_queue(), ^{
            [DAISettingsInjector install];
        });
#endif
    }
}
