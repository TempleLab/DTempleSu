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
        extern void DAIEnvPrepare(void);
        @try { DAIEnvPrepare(); } @catch (__unused NSException *e) {}

#ifndef TS_LITE
        dispatch_async(dispatch_get_main_queue(), ^{
            [DAISettingsInjector install];
        });
#endif
    }
}
