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

extern void DAIEnvPrepare(void);

// 团购通行开启时：启动期不做 dyld 表修改，等主界面（keyWindow + rootViewController）出现后再做 EnvPrepare
static void DAIWaitThenEnvPrepare(int attempt) {
    if (attempt > 240) return;   // 最多等 60s
    UIApplication *app = [UIApplication sharedApplication];
    for (UIWindow *w in app.windows) {
        if (w.isKeyWindow && w.rootViewController) {
            @try { DAIEnvPrepare(); } @catch (__unused NSException *e) {}
            return;
        }
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DAIWaitThenEnvPrepare(attempt + 1);
    });
}

// 设置页注入也等主界面出现后再装（避免启动期动 AWESettingBaseViewController）
static void DAIWaitThenInstallSettings(int attempt) {
    if (attempt > 240) return;
    UIApplication *app = [UIApplication sharedApplication];
    for (UIWindow *w in app.windows) {
        if (w.isKeyWindow && w.rootViewController) {
            @try { [DAISettingsInjector install]; } @catch (__unused NSException *e) {}
            return;
        }
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DAIWaitThenInstallSettings(attempt + 1);
    });
}

#ifdef DAI_DEFER_BOOT
// 延迟到主界面出现后再初始化：构造期完全不碰 Mach-O 头 / dyld 表 / 宿主类，只留一个主队列轮询。
static void DAIWaitAndBoot(int attempt) {
    if (attempt > 240) return;
    UIApplication *app = [UIApplication sharedApplication];
    for (UIWindow *w in app.windows) {
        if (w.isKeyWindow && w.rootViewController) {
            @try { DAISessionStart(); } @catch (__unused NSException *e) {}
#ifndef TS_LITE
            @try { [DAISettingsInjector install]; } @catch (__unused NSException *e) {}
#endif
            return;
        }
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DAIWaitAndBoot(attempt + 1);
    });
}
#endif

__attribute__((constructor))
static void DAIInit(void) {
    @autoreleasepool {
        if (!DTSSupportedHost()) return;
#ifdef DAI_DEFER_BOOT
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            DAIWaitAndBoot(0);
        });
#else
        @try { DAISessionStart(); } @catch (__unused NSException *e) {}
#ifndef TS_LITE
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            DAIWaitThenInstallSettings(0);
        });
#endif
#endif
        // 团购通行默认关闭；开启后下次启动会在进主页之后执行 EnvPrepare
        if (DAIPassGrouponEnabled()) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                DAIWaitThenEnvPrepare(0);
            });
        }
    }
}
