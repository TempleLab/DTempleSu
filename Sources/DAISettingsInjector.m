#import "DAISettingsInjector.h"
#import "DAIConfig.h"
#import "DAILoginPay.h"
#import "DAIStatusProbe.h"
#import "DTempleSuIconData.h"
#import "DAIRuntimeLog.h"
#import "DAIHostRowIcon.h"
#import "DAIEasterEgg.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <stdarg.h>
#import <string.h>

static const NSInteger kPageRoot = 0;

@implementation DAISettingsInjector

static IMP gOrigBaseViewWillAppear = NULL;

+ (void)install {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        DAIInstallHostRowIconHook();   // 行内已按 model 指针 + 尺寸缓存，命中即返回
        [self installHostPageHook];
    });
}

#pragma mark - log


#pragma mark - KVC

static id DTRead(id obj, NSString *key) {
    if (!obj) return nil;
    @try { return [obj valueForKey:key]; } @catch (NSException *e) { return nil; }
}

static BOOL DTWrite(id obj, NSString *key, id val) {
    if (!obj) return NO;
    @try { [obj setValue:val forKey:key]; return YES; } @catch (NSException *e) { return NO; }
}

#pragma mark - icon

static UIImage *DTEntryGlyph(void) {
    static UIImage *icon;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        UIImageSymbolConfiguration *cfg =
            [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightMedium];
        UIImage *base = [UIImage systemImageNamed:@"checkmark.seal.fill" withConfiguration:cfg];
        icon = [base imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    });
    return icon;
}

#pragma mark - navigation

static UITableView *DTFindTable(UIView *view);

static UIViewController *DTTopViewController(void) {
    UIViewController *vc = nil;
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        if (w.isKeyWindow) { vc = w.rootViewController; break; }
    }
    while (vc.presentedViewController) vc = vc.presentedViewController;
    int guard = 0;
    while (vc && guard++ < 8) {
        if ([vc isKindOfClass:[UINavigationController class]]) { vc = ((UINavigationController *)vc).topViewController; continue; }
        if ([vc isKindOfClass:[UITabBarController class]]) { vc = ((UITabBarController *)vc).selectedViewController; continue; }
        if (vc.childViewControllers.count == 1 && !vc.presentedViewController) { vc = vc.childViewControllers.firstObject; continue; }
        break;
    }
    return vc;
}

static UINavigationController *DTVisibleNavigation(void) {
    UIViewController *top = DTTopViewController();
    for (UIViewController *vc = top; vc; vc = vc.parentViewController) {
        if (vc.navigationController) return vc.navigationController;
    }
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        if (!w.isKeyWindow) continue;
        UIViewController *root = w.rootViewController;
        if ([root isKindOfClass:[UINavigationController class]] && !root.presentedViewController)
            return (UINavigationController *)root;
        if (root.navigationController && !root.presentedViewController) return root.navigationController;
        break;
    }
    return nil;
}

static void DTPush(UIViewController *vc) {
    if (!vc) return;
    UIViewController *top = DTTopViewController();
    if (!top) return;
    UINavigationController *nav = DTVisibleNavigation();
    if (nav && nav.topViewController == top) {
        [nav pushViewController:vc animated:YES];
        return;
    }
    UINavigationController *wrap = [[UINavigationController alloc] initWithRootViewController:vc];
    wrap.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak UINavigationController *weakWrap = wrap;
    if (!vc.navigationItem.leftBarButtonItem) {
        UIAction *back = [UIAction actionWithTitle:@"返回" image:[UIImage systemImageNamed:@"chevron.left"]
                                        identifier:nil handler:^(__unused UIAction *a) {
            UINavigationController *w = weakWrap; if (!w) return;
            [w dismissViewControllerAnimated:YES completion:nil];
        }];
        vc.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithPrimaryAction:back];
    }
    [top presentViewController:wrap animated:YES completion:nil];
}

static void DTAlert(NSString *title, NSString *message) {
    UIViewController *top = DTTopViewController();
    if (!top) return;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title
                                                              message:message
                                                       preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleCancel handler:nil]];
    [top presentViewController:a animated:YES completion:nil];
}

#pragma mark - pages

static NSString *DTPageTitle(NSInteger page) {
    (void)page;
    return @"DTempleSu";
}

static void DTRunAction(NSString *action);

static void DTRunAction(NSString *action) {
    if (![action isKindOfClass:[NSString class]] || action.length == 0) return;

    if ([action isEqual:@"telegram"]) {
        NSURL *u = [NSURL URLWithString:@"https://t.me/TempleSus"];
        if (u) {
            [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
        }
        return;
    }
    if ([action isEqual:@"egg"]) {
        DAIShowEasterEggPanel();
        return;
    }
    if ([action isEqual:@"account"]) {
        NSString *uid = DTCheckAccountIdentifier();
        BOOL logged = uid.length > 0;
        DTAlert(logged ? @"账号通行 · 已登录" : @"账号通行 · 未登录",
                logged
                  ? [NSString stringWithFormat:@"当前账号 UID：%@\n\n登录态由抖音自行维护，插件只读取、不改写。", uid]
                  : @"客户端里读不到登录账号。\n\n如需使用团购与付费，请先在抖音内完成登录。");
        return;
    }
    if ([action isEqual:@"groupon"]) {
        NSString *cls = DTCheckGrouponClass();
        BOOL logged = DTCheckAccountActive();
        if (cls.length > 0 && logged) {
            DTAlert(@"团购通行 · 已生效", @"团购能力已在客户端加载，账号已登录。");
        } else if (cls.length > 0) {
            DTAlert(@"团购通行 · 待登录", @"客户端具备团购能力，但当前未登录");
        } else {
            DTAlert(@"团购通行 · 不可用", @"这个版本的客户端里没有找到团购能力。");
        }
        return;
    }
    if ([action isEqual:@"pay"]) {
        NSString *cls = DTCheckPayClass();
        BOOL logged = DTCheckAccountActive();
        if (cls.length > 0 && logged) {
            DTAlert(@"付费通行 · 已生效", @"支付链路已在客户端加载，账号已登录。");
        } else if (cls.length > 0) {
            DTAlert(@"付费通行 · 待登录", @"客户端具备支付能力，但当前未登录账号，付款页无法拉起。");
        } else {
            DTAlert(@"付费通行 · 不可用", @"这个版本的客户端里没有找到支付能力。");
        }
        return;
    }
}

static NSArray<NSDictionary *> *DTPageSections(NSInteger page) {
    switch (page) {

    case kPageRoot: {
        BOOL account = DTCheckAccountActive();
        BOOL groupon = DTCheckGrouponActive();
        BOOL pay = DTCheckPayActive();
        BOOL gonOn = DAIPassGrouponEnabled();
        return @[
            @{@"title": @"通行凭证",
              @"footer": @"状态由插件实时检测客户端运行时得出。",
              @"rows": @[
                @{@"t": @"账号通行",
                  @"d": account ? @"账号已登录" : @"未登录 · 团购与付费不可用",
                  @"i": @"person.badge.key.fill",
                  @"svg": @"ic_personcircleclean_outlined_20",
                  @"aux": account ? @"已生效" : @"未登录",
                  @"auxA": @"account"},
                @{@"t": @"团购通行",
                  @"d": !DAIPassGrouponEnabled() ? @"未开启 · 在下方开启并重启抖音后生效"
                        : (groupon ? @"团购页可下单" : (DTCheckGrouponClass() ? @"待登录" : @"当前客户端无团购")),
                  @"i": @"ticket.fill",
                  @"svg": @"ic_docstamp_outlined_20",
                  @"aux": !DAIPassGrouponEnabled() ? @"未开启"
                        : (groupon ? @"已生效" : (DTCheckGrouponClass() ? @"待登录" : @"不可用")),
                  @"auxA": @"groupon"},
                @{@"t": @"付费通行",
                  @"d": pay ? @"收银台可拉起" : (DTCheckPayClass() ? @"待登录" : @"当前客户端无收银台"),
                  @"i": @"creditcard.fill",
                  @"svg": @"ic_rmbcircle_outlined_20",
                  @"aux": pay ? @"已生效" : (DTCheckPayClass() ? @"待登录" : @"不可用"),
                  @"auxA": @"pay"},
            ]},
            @{@"title": @"团购通行设置",
              @"footer": @"默认关闭；开启后必须完全退出并重新打开抖音才生效。",
              @"rows": @[
                @{@"t": @"启用团购通行",
                  @"d": gonOn ? @"已开启 · 重启抖音后生效" : @"默认关闭 · 开启后需重启抖音生效",
                  @"i": @"ticket.fill",
                  @"svg": @"ic_docstamp_outlined_20",
                  @"sw": @"dai_pass_groupon_enabled"},
            ]},
            @{@"title": @"关于", @"rows": @[
                @{@"t": @"关于DTempleSu", @"i": @"info.circle.fill",
                  @"svg": @"ic_docuser_outlined_20", @"a": @"egg"},
                @{@"t": @"Telegram 频道", @"d": @"t.me/TempleSus", @"i": @"paperplane.fill",
                  @"svg": @"ic_msg_outlined_20", @"a": @"telegram"},
            ]},
        ];
    }

    default:
        return @[];
    }
}

#pragma mark - native view controller subclass

static char kDTViewModelKey;
static char kDTOurVMKey;

static BOOL DTUseCard(id self, SEL _cmd) { return YES; }
static id DTViewModelGetter(id self, SEL _cmd) { return objc_getAssociatedObject(self, &kDTViewModelKey); }

static Class DTSubclass(void) {
    static Class sub = Nil;
    if (sub) return sub;
    Class base = NSClassFromString(@"AWESettingBaseViewController");
    if (!base) return Nil;
    sub = objc_allocateClassPair(base, "DTempleSuSettingsViewController", 0);
    if (!sub) return Nil;
    class_addMethod(sub, @selector(viewModel), (IMP)DTViewModelGetter, "@@:");
    class_addMethod(sub, @selector(useCardUIStyle), (IMP)DTUseCard, "B@:");
    objc_registerClassPair(sub);
    return sub;
}

#pragma mark - helpers

static Class DTSubclass(void);

static void DTScanVC(UIViewController *vc, void (^block)(UIViewController *)) {
    if (!vc || !block) return;
    block(vc);
    for (UIViewController *c in vc.childViewControllers) DTScanVC(c, block);
    if ([vc isKindOfClass:[UINavigationController class]]) {
        for (UIViewController *c in ((UINavigationController *)vc).viewControllers) DTScanVC(c, block);
    } else if ([vc isKindOfClass:[UITabBarController class]]) {
        for (UIViewController *c in ((UITabBarController *)vc).viewControllers) DTScanVC(c, block);
    }
    if (vc.presentedViewController) DTScanVC(vc.presentedViewController, block);
}

static id DTSectionTemplate(void) {
    static id cached = nil;
    if (cached) return cached;
    Class ours = DTSubclass();
    __block id result = nil;
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        if (!w.isKeyWindow || result) continue;
        DTScanVC(w.rootViewController, ^(UIViewController *vc) {
            if (result) return;
            if (ours && [vc isKindOfClass:ours]) return;
            if (![vc respondsToSelector:NSSelectorFromString(@"viewModel")]) return;
            id secs = DTRead(DTRead(vc, @"viewModel"), @"sectionDataArray");
            if ([secs isKindOfClass:[NSArray class]] && [(NSArray *)secs count]) result = [(NSArray *)secs firstObject];
        });
    }
    cached = result;
    return result;
}

#pragma mark - item / section builders

static id DTItem(NSString *title, NSString *detail, NSString *identifier,
                 NSString *iconName, NSString *svgName,
                 BOOL isSwitch, BOOL on, void (^tap)(void), void (^toggle)(BOOL)) {
    (void)iconName;
    Class cls = NSClassFromString(@"AWESettingItemModel");
    if (!cls) return nil;
    id item = nil;
    SEL initWithId = NSSelectorFromString(@"initWithIdentifier:");
    if ([cls instancesRespondToSelector:initWithId]) {
        item = ((id (*)(id, SEL, id))objc_msgSend)([cls alloc], initWithId, identifier ?: DAIRowIdentifier(@"row"));
    } else {
        item = [[cls alloc] init];
    }
    if (!item) return nil;

    DTWrite(item, @"identifier", identifier ?: DAIRowIdentifier(@"row"));
    DTWrite(item, @"title", title ?: @"");
    if (detail.length) DTWrite(item, @"detail", detail);
    DTWrite(item, @"colorStyle", @0);
    DTWrite(item, @"type", @0);
    DTWrite(item, @"isEnable", @YES);
    // 行高在 item 上，section 没有这个属性
    DTWrite(item, @"cellHeight", @56);
    if ([item respondsToSelector:NSSelectorFromString(@"setUseStandardArrowImage:")]) {
        DTWrite(item, @"useStandardArrowImage", @NO);
    }

    if (svgName.length) DTWrite(item, @"svgIconImageName", svgName);
    BOOL hasIcon = svgName.length > 0;
    DTWrite(item, @"cellType", @(isSwitch ? 6 : (hasIcon ? 3 : 0)));

    if (isSwitch) {
        DTWrite(item, @"isSwitchOn", @(on));
        if (toggle) DTWrite(item, @"switchChangedBlock", [toggle copy]);
    } else if (tap) {
        DTWrite(item, @"cellTappedBlock", [tap copy]);
    }
    return item;
}

static id DTSection(id template, NSString *header, NSString *footer, NSArray *items) {
    Class cls = NSClassFromString(@"AWESettingSectionModel");
    if (!cls) return nil;
    id sec = [[cls alloc] init];
    if (!sec) return nil;
    id tpl = template ?: DTSectionTemplate();
    if (tpl) {
        for (Class c = [tpl class]; c && c != [NSObject class]; c = class_getSuperclass(c)) {
            unsigned n = 0;
            objc_property_t *ps = class_copyPropertyList(c, &n);
            for (unsigned i = 0; i < n; i++) {
                NSString *k = @(property_getName(ps[i]));
                NSString *lower = k.lowercaseString;
                if ([lower containsString:@"item"] || [lower containsString:@"row"] ||
                    [lower containsString:@"data"] || [lower containsString:@"array"] ||
                    [lower containsString:@"header"] || [lower containsString:@"footer"]) continue;
                id v = DTRead(tpl, k);
                if (v) DTWrite(sec, k, v);
            }
            if (ps) free(ps);
        }
    }
    DTWrite(sec, @"sectionHeaderTitle", header ?: @"");
    DTWrite(sec, @"sectionFooterTitle", footer ?: @"");
    if (footer.length) DTWrite(sec, @"useNewFooterLayout", @YES);
    DTWrite(sec, @"itemArray", items);
    DTWrite(sec, @"type", @0);
    if (header.length) {
        DTWrite(sec, @"sectionHeaderTitleFont", [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]);
        DTWrite(sec, @"sectionHeaderTitleColor", [UIColor secondaryLabelColor]);
        DTWrite(sec, @"sectionHeaderTitleLeading", @0);
        DTWrite(sec, @"sectionHeaderHeight", @40);
    }
    return sec;
}

#pragma mark - page builder

static UIViewController *DTMakePage(NSInteger page) {
    Class sub = DTSubclass();
    Class vmCls = NSClassFromString(@"AWESettingsViewModel");
    if (!sub || !vmCls) {
        return nil;
    }

    NSArray<NSDictionary *> *raw = DTPageSections(page);
    NSMutableArray *sections = [NSMutableArray array];
    NSString *prefix = [NSString stringWithFormat:@"com.dtemple.su.page%ld.", (long)page];
    NSInteger rowIndex = 0;

    for (NSDictionary *sec in raw) {
        NSArray *rows = sec[@"rows"];
        if (![rows isKindOfClass:[NSArray class]]) continue;
        NSMutableArray *items = [NSMutableArray array];
        for (NSDictionary *row in rows) {
            rowIndex++;
            NSString *title = row[@"t"];
            NSString *detail = row[@"d"];
            NSString *svgName = row[@"svg"];
            NSString *action = row[@"a"];
            NSString *aux = row[@"aux"];
            NSString *auxAction = row[@"auxA"];
            NSString *swKey = [row[@"sw"] isKindOfClass:[NSString class]] ? row[@"sw"] : nil;
            NSString *ident = [prefix stringByAppendingFormat:@"%ld", (long)rowIndex];

            void (^tap)(void) = nil;
            if ([action isKindOfClass:[NSString class]] && action.length) {
                NSString *captured = [action copy];
                tap = ^{
                    dispatch_async(dispatch_get_main_queue(), ^{
                        DTRunAction(captured);
                    });
                };
            }

            void (^toggle)(BOOL) = nil;
            BOOL swOn = NO;
            if (swKey.length) {
                swOn = [[NSUserDefaults standardUserDefaults] boolForKey:swKey];
                NSString *capturedKey = [swKey copy];
                toggle = ^(BOOL on) {
                    [[NSUserDefaults standardUserDefaults] setBool:on forKey:capturedKey];
                    [[NSUserDefaults standardUserDefaults] synchronize];
                    dispatch_async(dispatch_get_main_queue(), ^{
                        DTAlert(@"团购通行", on ? @"已开启。\n\n请完全退出并重新打开抖音后生效。"
                                                : @"已关闭。\n\n请完全退出并重新打开抖音后生效。");
                    });
                };
            }
            id item = DTItem(title, detail, ident, row[@"i"], svgName, swKey.length > 0, swOn, tap, toggle);
            if (!item) continue;

            if ([aux isKindOfClass:[NSString class]] && aux.length) {
                DTWrite(item, @"rightButtonTitle", aux);
                BOOL negative = ([aux containsString:@"未"] || [aux containsString:@"不可"] || [aux containsString:@"待"]);
                DTWrite(item, @"rightButtonTextColor",
                        negative ? [UIColor systemRedColor] : [UIColor systemGreenColor]);
                NSString *capturedAux = [auxAction copy];
                DTWrite(item, @"rightButtonAction", ^{
                    dispatch_async(dispatch_get_main_queue(), ^{
                        DTRunAction(capturedAux);
                    });
                });
                // 宿主不会替这一行绑定点击，整行点击也走同一套动作，保证点哪都有反应
                DTWrite(item, @"cellTappedBlock", ^{
                    dispatch_async(dispatch_get_main_queue(), ^{
                        DTRunAction(capturedAux);
                    });
                });
            }
            [items addObject:item];
        }
        if (items.count) {
            id section = DTSection(nil, sec[@"title"], sec[@"footer"], items);
            if (section) [sections addObject:section];
        }
    }

    id vm = [[vmCls alloc] init];
    if (!vm) return nil;
    @try { [vm setValue:sections forKey:@"sectionDataArray"]; }
    @catch (NSException *e) {(void)e; return nil; }
    objc_setAssociatedObject(vm, &kDTOurVMKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UIViewController *vc = [[sub alloc] init];
    if (!vc) return nil;
    objc_setAssociatedObject(vc, &kDTViewModelKey, vm, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        [vc setValue:DTPageTitle(page) forKey:@"title"];
        vc.navigationItem.title = DTPageTitle(page);
    } @catch (NSException *e) {}
    [vc loadViewIfNeeded];

    return vc;
}

static void DTOpenPage(NSInteger page) {
    // 反复打开/关闭时复用同一个页面实例，避免每次重建整张表
    static NSMutableDictionary<NSNumber *, UIViewController *> *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSMutableDictionary dictionary]; });
    NSNumber *key = @(page);
    UIViewController *vc = cache[key];
    if (!vc) {
        vc = DTMakePage(page);
        if (vc) cache[key] = vc;
    }
    if (vc) DTPush(vc);
}

#pragma mark - entry row in host settings

static BOOL DTHasEntry(NSArray *sections) {
    for (id sec in sections) {
        id items = DTRead(sec, @"itemArray");
        if (![items isKindOfClass:[NSArray class]]) continue;
        for (id item in items) {
            id ident = DTRead(item, @"identifier");
            if ([ident isKindOfClass:[NSString class]] && [(NSString *)ident isEqualToString:DAIRowIdentifier(@"entry")]) return YES;
        }
    }
    return NO;
}

static NSArray *DTInjectEntry(NSArray *hostSections, Class sectionClass, Class itemClass) {
    if (![hostSections isKindOfClass:[NSArray class]] || hostSections.count == 0) return hostSections;
    if (!sectionClass || !itemClass) return hostSections;
    if (DTHasEntry(hostSections)) return hostSections;

    id entry = nil;
    SEL initSel = NSSelectorFromString(@"initWithIdentifier:");
    if ([itemClass instancesRespondToSelector:initSel]) {
        entry = ((id (*)(id, SEL, id))objc_msgSend)([itemClass alloc], initSel, DAIRowIdentifier(@"entry"));
    } else {
        entry = [[itemClass alloc] init];
    }
    if (!entry) return hostSections;
    if (![entry respondsToSelector:NSSelectorFromString(@"setCellTappedBlock:")]) return hostSections;

    DTWrite(entry, @"identifier", DAIRowIdentifier(@"entry"));
    DTWrite(entry, @"title", @"DTempleSu");
    DTWrite(entry, @"detail", @"通行凭证 · 关于");
    DTWrite(entry, @"cellType", @3);
    DTWrite(entry, @"colorStyle", @2);
    DTWrite(entry, @"type", @0);
    DTWrite(entry, @"isEnable", @YES);
    DTWrite(entry, @"cellHeight", @56);
    DTWrite(entry, @"svgIconImageName", @"ic_usershield_outlined_20");
    if (DTRead(entry, @"specificIconImage") == nil) {
        UIImage *icon = DTEntryGlyph();
        if (icon) DTWrite(entry, @"specificIconImage", icon);
    }

    DTWrite(entry, @"cellTappedBlock", ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            DTOpenPage(kPageRoot);
        });
    });

    id section = DTSection(hostSections.firstObject, @"DTempleSu", @"", @[entry]);
    if (!section) return hostSections;
    NSMutableArray *result = [NSMutableArray arrayWithObject:section];
    [result addObjectsFromArray:hostSections];
    return [result copy];
}

#pragma mark - hooks

static Class DTResolveSectionClass(NSArray *sections) {
    Class cls = NSClassFromString(@"AWESettingSectionModel");
    if (!cls && sections.count > 0) cls = [sections.firstObject class];
    return cls;
}

static Class DTResolveItemClass(NSArray *sections) {
    Class cls = NSClassFromString(@"AWESettingItemModel");
    if (!cls) {
        for (id sec in sections) {
            id items = DTRead(sec, @"itemArray");
            if ([items isKindOfClass:[NSArray class]] && [(NSArray *)items count]) { cls = [[(NSArray *)items firstObject] class]; break; }
        }
    }
    return cls;
}

static void DTInstallEntryOnController(UIViewController *vc) {
    if (!vc || !vc.view.window) return;
    id vm = DTRead(vc, @"viewModel");
    if (!vm) return;
    id secs = DTRead(vm, @"sectionDataArray");
    if (![secs isKindOfClass:[NSArray class]] || [(NSArray *)secs count] == 0) return;
    NSArray *host = (NSArray *)secs;
    if (DTHasEntry(host)) return;

    Class secCls = DTResolveSectionClass(host);
    Class itemCls = DTResolveItemClass(host);
    if (!secCls || !itemCls) return;

    NSArray *withEntry = DTInjectEntry(host, secCls, itemCls);
    if (![withEntry isKindOfClass:[NSArray class]] || withEntry == host) return;
    if (!DTWrite(vm, @"sectionDataArray", withEntry)) {
        return;
    }
    @try {
        SEL refresh = NSSelectorFromString(@"refreshAllCells");
        if ([vm respondsToSelector:refresh]) ((void (*)(id, SEL))objc_msgSend)(vm, refresh);
    } @catch (NSException *e) {}
    UITableView *tv = DTFindTable(vc.view);
    if (tv) [tv reloadData];
}

static void DTBaseViewWillAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (gOrigBaseViewWillAppear) ((void (*)(id, SEL, BOOL))gOrigBaseViewWillAppear)(self, _cmd, animated);
    Class ours = DTSubclass();
    if (ours && [self isKindOfClass:ours]) return;
    __weak UIViewController *weakVC = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DTInstallEntryOnController(weakVC);
    });
}

+ (void)installHostPageHook {
    Class cls = NSClassFromString(@"AWESettingBaseViewController");
    if (!cls) return;
    SEL sel = @selector(viewWillAppear:);
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    IMP orig = method_getImplementation(m);
    const char *types = method_getTypeEncoding(m);
    if (class_addMethod(cls, sel, (IMP)DTBaseViewWillAppear, types)) {
        gOrigBaseViewWillAppear = orig;
    } else {
        Method own = class_getInstanceMethod(cls, sel);
        gOrigBaseViewWillAppear = method_setImplementation(own, (IMP)DTBaseViewWillAppear);
    }
}

#pragma mark - table lookup

static UITableView *DTFindTable(UIView *view) {
    if ([view isKindOfClass:[UITableView class]]) return (UITableView *)view;
    for (UIView *sub in view.subviews) {
        UITableView *t = DTFindTable(sub);
        if (t) return t;
    }
    return nil;
}

@end
