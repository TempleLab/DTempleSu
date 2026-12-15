#import "DAIHostRowIcon.h"
#import <objc/runtime.h>
#import <stdarg.h>

static const NSInteger kDAIIconTag   = 0x0DA17C0;
static const NSInteger kDAITitleTag  = 0x0DA17C1;
static const NSInteger kDAIDetailTag = 0x0DA17C2;
static const NSInteger kDAIRightTag  = 0x0DA17C3;
static NSString * const kDAIRowPrefix = @"com.dtemple.su.";

NSString *DAIRowIdentifier(NSString *suffix) {
    return [kDAIRowPrefix stringByAppendingString:suffix ?: @"row"];
}

#pragma mark - kvc

static id DAIRead(id obj, NSString *key) {
    if (!obj) return nil;
    @try { return [obj valueForKey:key]; } @catch (NSException *e) { return nil; }
}

static UIImage *DAIIconFor(id cell) {
    id img = DAIRead(DAIRead(cell, @"itemModel"), @"specificIconImage");
    return [img isKindOfClass:[UIImage class]] ? img : nil;
}

static BOOL DAIIsOurRow(id cell) {
    id ident = DAIRead(DAIRead(cell, @"itemModel"), @"identifier");
    return [ident isKindOfClass:[NSString class]] && [(NSString *)ident hasPrefix:kDAIRowPrefix];
}

#pragma mark - host views

static UIImageView *DAIHostIconView(id cell) {
    for (NSString *key in @[@"iconImageView", @"iconView", @"leftIconView"]) {
        id v = DAIRead(cell, key);
        if ([v isKindOfClass:[UIImageView class]] && ((UIView *)v).superview) return (UIImageView *)v;
    }
    return nil;
}

static UILabel *DAIHostLabel(id cell, NSArray<NSString *> *keys) {
    for (NSString *key in keys) {
        id v = DAIRead(cell, key);
        if ([v isKindOfClass:[UILabel class]] && ((UIView *)v).superview) return (UILabel *)v;
    }
    return nil;
}

// 宿主这一行没有做内容布局时，标题/副标题/图标都可能是空的或者 0 尺寸。
// 自己建一套并固定在左侧，避免依赖宿主什么时候铺 subview。
static UILabel *DAIEnsureLabel(UIView *content, NSInteger tag, NSString *text,
                               UIFont *font, UIColor *color, CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
    UILabel *label = (UILabel *)[content viewWithTag:tag];
    if (![label isKindOfClass:[UILabel class]]) {
        label = [[UILabel alloc] initWithFrame:CGRectMake(x, y, w, h)];
        label.tag = tag;
        label.backgroundColor = [UIColor clearColor];
        label.numberOfLines = 1;
        [content addSubview:label];
    }
    label.font = font;
    label.textColor = color;
    if (![label.text isEqualToString:text ?: @""]) label.text = text;
    CGFloat width = w > 10 ? w : content.bounds.size.width - x - 16;
    if (width < 20) width = 20;
    label.frame = CGRectMake(x, y, width, h);
    label.hidden = (text.length == 0);
    return label;
}

static UILabel *DAIFindLabelWithText(UIView *root, NSString *text);

static BOOL DAIContentHasText(UIView *root, NSString *text) {
    return DAIFindLabelWithText(root, text) != nil || !([text isKindOfClass:[NSString class]] && text.length);
}

static UILabel *DAIFindLabelWithText(UIView *root, NSString *text) {
    if (![text isKindOfClass:[NSString class]] || text.length == 0) return nil;
    for (UIView *v in root.subviews) {
        if ([v isKindOfClass:[UILabel class]] && [((UILabel *)v).text isEqualToString:text]) return (UILabel *)v;
        UILabel *found = DAIFindLabelWithText(v, text);
        if (found) return found;
    }
    return nil;
}

// 宿主的 cell 不知道我们在左边放了图标，把它自己的文字推到图标右边。
static void DAIShiftLabelRightOfIcon(UIView *cell, UILabel *label, UIImageView *icon) {
    if (!label || !label.superview || !icon || !icon.superview) return;
    CGRect iconInCell = [icon convertRect:icon.bounds toView:cell];
    CGRect labelInCell = [label convertRect:label.bounds toView:cell];
    CGFloat want = CGRectGetMaxX(iconInCell) + 10.0;
    if (CGRectGetMinX(labelInCell) >= want - 1.0) return;
    CGFloat dx = want - CGRectGetMinX(labelInCell);
    CGRect f = label.frame;
    f.origin.x += dx;
    f.size.width = MAX(60.0, f.size.width - dx);
    label.frame = f;
}

static void DAIHideRightViews(UIView *cell, UIView *v, CGFloat cellW, NSInteger rightTag) {
    if (cellW <= 1) return;
    for (UIView *s in v.subviews) {
        if (s.tag == rightTag) continue;
        CGRect f = [s convertRect:s.bounds toView:cell];
        BOOL narrow = f.size.width > 0 && f.size.width <= 36 && f.size.height > 0 && f.size.height <= 30;
        if (narrow && CGRectGetMinX(f) > cellW * 0.72) {
            s.hidden = YES;
        }
        DAIHideRightViews(cell, s, cellW, rightTag);
    }
}

// 宿主 cell 里的 iconImageView / iconView 会被 setItemModel: 塞上图，位置跟我画的图标错开一半，
// 屏幕上就是两个图标叠在一起。左侧只留我自己那张，其余一律清空隐藏。

static void DAIWrite(id obj, NSString *key, id val) {
    if (!obj) return;
    @try { [obj setValue:val forKey:key]; } @catch (NSException *e) {}
}

#pragma mark - press highlight

// 官方按下反馈只有一件事：AWESettingsTableViewCellContainer 的底色 白 -> 0.864/0.865/0.871。
// 它自带圆角和 16pt 内缩，所以直接改它的颜色，别自己画任何底块。

static UIColor *DAIPressedColor(void) {
    return [UIColor colorWithRed:0.864 green:0.865 blue:0.871 alpha:1.0];
}

static UIColor *DAINormalColorOf(UIView *container) {
    UIColor *c = objc_getAssociatedObject(container, "dtemplesu.normalcolor");
    return [c isKindOfClass:[UIColor class]] ? c : [UIColor whiteColor];
}

static UIView *DAIContainerOf(UIView *cell) {
    if (![cell isKindOfClass:[UIView class]]) return nil;
    NSMutableArray *queue = [NSMutableArray arrayWithObject:cell];
    NSInteger guard = 0;
    while (queue.count && guard++ < 300) {
        UIView *v = queue.firstObject;
        [queue removeObjectAtIndex:0];
        if ([NSStringFromClass([v class]) containsString:@"AWESettingsTableViewCellContainer"]) return v;
        [queue addObjectsFromArray:v.subviews];
    }
    return nil;
}

static void DAISetRowPressed(UIView *cell, BOOL pressed) {
    UIView *container = DAIContainerOf(cell);
    if (!container) return;
    if (!objc_getAssociatedObject(container, "dtemplesu.normalcolor")) {
        objc_setAssociatedObject(container, "dtemplesu.normalcolor",
                                 container.backgroundColor ?: [UIColor whiteColor],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    container.backgroundColor = pressed ? DAIPressedColor() : DAINormalColorOf(container);
}

@interface DAIPressProxy : NSObject
- (void)onPress:(UILongPressGestureRecognizer *)g;
@end

@implementation DAIPressProxy
- (void)onPress:(UILongPressGestureRecognizer *)g {
    switch (g.state) {
        case UIGestureRecognizerStateBegan:
        case UIGestureRecognizerStateChanged:
            DAISetRowPressed(g.view, YES);
            break;
        case UIGestureRecognizerStateEnded:
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateFailed:
            DAISetRowPressed(g.view, NO);
            break;
        default:
            break;
    }
}
@end

static const void *kDAIPressProxyKey = &kDAIPressProxyKey;
static NSString * const kDAIPressGestureName = @"dtemplesu.press";

// 宿主 selectionStyle 是 None，普通点击 UIKit 不会回调 setHighlighted:，只有长按才走。
// 用零时长长按手势接管这段视觉，cancelsTouchesInView=NO 所以点击动作照旧交给宿主。
static void DAIEnsurePressGesture(UIView *cell) {
    if (![cell isKindOfClass:[UIView class]]) return;
    for (UIGestureRecognizer *g in cell.gestureRecognizers) {
        if ([g.name isEqualToString:kDAIPressGestureName]) return;
    }
    DAIPressProxy *proxy = [DAIPressProxy new];
    UILongPressGestureRecognizer *g = [[UILongPressGestureRecognizer alloc] initWithTarget:proxy action:@selector(onPress:)];
    g.minimumPressDuration = 0.0;
    g.allowableMovement = CGFLOAT_MAX;
    g.cancelsTouchesInView = NO;
    g.delaysTouchesBegan = NO;
    g.delaysTouchesEnded = NO;
    g.name = kDAIPressGestureName;
    [cell addGestureRecognizer:g];
    objc_setAssociatedObject(cell, kDAIPressProxyKey, proxy, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void DAIRemovePressGesture(UIView *cell) {
    if (![cell isKindOfClass:[UIView class]]) return;
    for (UIGestureRecognizer *g in [cell.gestureRecognizers copy]) {
        if ([g.name isEqualToString:kDAIPressGestureName]) [cell removeGestureRecognizer:g];
    }
    objc_setAssociatedObject(cell, kDAIPressProxyKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

#pragma mark - apply

static void DAIApplyRowIcon(id cell) {
    @try {
        if (!DAIIsOurRow(cell)) return;
        // 缓存命中直接返回：只比较 model 指针和尺寸，不拼字符串、不扫子视图
        static char kCacheKey;
        id m0 = DAIRead(cell, @"itemModel");
        NSValue *sz = [NSValue valueWithCGSize:[(UIView *)cell bounds].size];
        NSArray *cache = objc_getAssociatedObject(cell, &kCacheKey);
        if ([cache count] == 2 && cache[0] == (m0 ?: [NSNull null]) && [cache[1] isEqualToValue:sz]) return;
        objc_setAssociatedObject(cell, &kCacheKey, @[m0 ?: [NSNull null], sz], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        id model = DAIRead(cell, @"itemModel");

        UIView *content = [cell isKindOfClass:[UITableViewCell class]]
                        ? ((UITableViewCell *)cell).contentView
                        : DAIRead(cell, @"contentView");
        if (!content) return;

        // 自绘的东西一律挂在 cell 本身上，坐标就是 cell 坐标，不做任何转换。
        UIView *host = [cell isKindOfClass:[UIView class]] ? (UIView *)cell : content;
        // 官方设置页的按下效果不是 UIKit 的选中灰：宿主 cell 的 selectionStyle 一直是 None，
        // 按下时只有 AWESettingsTableViewCellContainer 由白变 0.864/0.865/0.871（左右各内缩 16pt、自带圆角）。
        // 所以这里一个像素都不自己画，只挂一个零时长手势，手指落下就把那个 container 刷灰。
        if ([cell isKindOfClass:[UITableViewCell class]]) {
            if (!((UITableViewCell *)cell).userInteractionEnabled) ((UITableViewCell *)cell).userInteractionEnabled = YES;
            DAIEnsurePressGesture((UIView *)cell);
        }
        CGRect cellB = host.bounds;
        CGFloat cellW = cellB.size.width > 0 ? cellB.size.width : 320.0;
        CGFloat cellH = cellB.size.height > 0 ? cellB.size.height : 44.0;

        // 宿主自己把 container 撑开了，说明它已经按官方布局排好这一行（图标/标题/右按钮），
        // 那就把我们自绘的全部撤掉，交给官方渲染，位置天然是对的。
        UIView *container = nil;
        for (UIView *v in content.subviews) {
            if ([NSStringFromClass([v class]) containsString:@"AWESettingsTableViewCellContainer"]) { container = v; break; }
        }
        // 宿主铺开了这一行，图标和标题就用它自己的；但 rightButtonTitle 宿主不渲染，右侧文字仍由我们补。
        BOOL hostOwnsLayout = (container && container.bounds.size.height > 10);
        if (hostOwnsLayout) {
            for (NSNumber *tag in @[@(kDAIIconTag), @(kDAITitleTag), @(kDAIDetailTag)]) {
                UIView *v = [host viewWithTag:tag.integerValue];
                if (v) [v removeFromSuperview];
            }
        }

        CGFloat h = cellH;
        CGFloat contentW = cellW;

        const CGFloat sideV = 22.0;
        CGRect iconRect = CGRectMake(20.0, (cellH - sideV) / 2.0, sideV, sideV);

        UIImage *image = DAIIconFor(cell);
        NSString *titleText = DAIRead(model, @"title");
        NSString *detailText = DAIRead(model, @"detail");
        CGFloat left = iconRect.origin.x;
        const CGFloat side = sideV;
        BOOL drewIcon = NO;

        // ---- 右侧状态文字：宿主的右按钮不渲染，把箭头去掉自己写 ----
        NSString *aux = DAIRead(model, @"rightButtonTitle");
        if ([aux isKindOfClass:[NSString class]] && aux.length) {
            if ([cell isKindOfClass:[UITableViewCell class]]) {
                UITableViewCell *tc = (UITableViewCell *)cell;
                if (tc.accessoryType != UITableViewCellAccessoryNone) tc.accessoryType = UITableViewCellAccessoryNone;
                if (tc.accessoryView) { tc.accessoryView.hidden = YES; tc.accessoryView = nil; }
            }
            // 宿主在 cell 里埋了一排 hidden 的箭头/勾选视图，尺寸对不上，直接从右侧全部压掉。
            DAIHideRightViews(cell, cell, cellW, kDAIRightTag);
            if ([cell isKindOfClass:[UITableViewCell class]]) {
                DAIHideRightViews(cell, ((UITableViewCell *)cell).contentView, cellW, kDAIRightTag);
            }

            UILabel *right = (UILabel *)[host viewWithTag:kDAIRightTag];
            if (![right isKindOfClass:[UILabel class]]) {
                right = [[UILabel alloc] initWithFrame:CGRectZero];
                right.tag = kDAIRightTag;
                right.font = [UIFont systemFontOfSize:13.0];
                right.textAlignment = NSTextAlignmentRight;
                right.backgroundColor = [UIColor clearColor];
                [host addSubview:right];
            }
            BOOL negative = [aux containsString:@"未"];
            right.textColor = negative ? [UIColor systemRedColor] : [UIColor systemGreenColor];
            if (![right.text isEqualToString:aux]) right.text = aux;
            [right sizeToFit];
            CGFloat rw = MAX(28.0, right.bounds.size.width);
            CGRect rightInCell = CGRectMake(cellW - rw - 32.0, (cellH - 18.0) / 2.0, rw, 18.0);
            right.frame = rightInCell;
            right.hidden = NO;
        } else {
            UILabel *right = (UILabel *)[host viewWithTag:kDAIRightTag];
            if ([right isKindOfClass:[UILabel class]]) { right.text = @""; right.hidden = YES; }
        }

        // ---- 图标 ----
        // 宿主已经自己渲染图标和标题了，到此为止，只需要上面的右侧状态文字。
        if (hostOwnsLayout) return;
        // 宿主按 svgIconImageName 把官方 SVG 加载进自己的 iconImageView。取走那张图缓存到 model，
        // 然后把宿主视图里的图删掉——否则宿主那份和我这份会同时显示，就是两个图标叠在一起。
        UIImageView *hostIcon = DAIHostIconView(cell);
        UIImage *official = hostIcon.image;
        if ([official isKindOfClass:[UIImage class]] && official.size.width > 0) {
            DAIWrite(model, @"specificIconImage", official);
        } else {
            official = nil;
        }
        if (hostIcon && hostIcon.image) hostIcon.image = nil;

        UIImage *draw = official ?: DAIRead(model, @"specificIconImage");
        if (![draw isKindOfClass:[UIImage class]] || draw.size.width <= 0) draw = nil;

        UIImageView *mine = (UIImageView *)[host viewWithTag:kDAIIconTag];
        if (draw) {
            if (![mine isKindOfClass:[UIImageView class]]) {
                mine = [[UIImageView alloc] initWithFrame:iconRect];
                mine.tag = kDAIIconTag;
                mine.backgroundColor = [UIColor clearColor];
                mine.userInteractionEnabled = NO;
                [host addSubview:mine];
            }
            if (mine.image != draw) mine.image = draw;
            mine.tintColor = [UIColor labelColor];
            mine.contentMode = UIViewContentModeScaleAspectFit;
            mine.frame = iconRect;
            mine.hidden = NO;
            drewIcon = YES;
        } else if (mine) {
            mine.image = nil;
            mine.hidden = YES;
        }

        // ---- 标题 / 副标题：宿主自己会渲染，只有它没渲染时才补，避免描一遍重影 ----
        BOOL hostTitle = DAIContentHasText(cell, titleText);
        BOOL hostDetail = detailText.length == 0 ? YES : DAIContentHasText(cell, detailText);

        if (hostTitle && hostDetail) {
            UILabel *mineTitle = (UILabel *)[host viewWithTag:kDAITitleTag];
            if ([mineTitle isKindOfClass:[UILabel class]]) { mineTitle.text = @""; mineTitle.hidden = YES; }
            UILabel *mineDetail = (UILabel *)[host viewWithTag:kDAIDetailTag];
            if ([mineDetail isKindOfClass:[UILabel class]]) { mineDetail.text = @""; mineDetail.hidden = YES; }
            if (drewIcon) {
                UIImageView *icon = (UIImageView *)[host viewWithTag:kDAIIconTag];
                DAIShiftLabelRightOfIcon(cell, DAIFindLabelWithText(cell, titleText), icon);
                if (detailText.length) DAIShiftLabelRightOfIcon(cell, DAIFindLabelWithText(cell, detailText), icon);
            }
            return;
        }

        CGFloat textX = drewIcon ? left + side + 12.0 : left;
        BOOL hasDetail = detailText.length > 0;
        CGFloat textW = contentW - textX - 16.0;

        if ([titleText isKindOfClass:[NSString class]] && titleText.length && !hostTitle) {
            if (hasDetail) {
                DAIEnsureLabel(host, kDAITitleTag, titleText,
                               [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold],
                               [UIColor labelColor], textX, h / 2.0 - 20.0, textW, 20.0);
                if (!hostDetail) {
                    DAIEnsureLabel(host, kDAIDetailTag, detailText,
                                   [UIFont systemFontOfSize:12.5],
                                   [UIColor secondaryLabelColor], textX, h / 2.0 + 1.0, textW, 17.0);
                }
            } else {
                DAIEnsureLabel(host, kDAITitleTag, titleText,
                               [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold],
                               [UIColor labelColor], textX, (h - 20.0) / 2.0, textW, 20.0);
            }
        }
    } @catch (NSException *e) {
    }
}

static void DAIResetRowIcon(id cell) {
    @try {
        UIView *host = [cell isKindOfClass:[UIView class]] ? (UIView *)cell : DAIRead(cell, @"contentView");
        if (!host) return;
        if (DAIIsOurRow(cell)) return;   // 复用到我们自己的行，留着
        for (NSNumber *tag in @[@(kDAIIconTag), @(kDAITitleTag), @(kDAIDetailTag), @(kDAIRightTag)]) {
            UIView *v = [host viewWithTag:tag.integerValue];
            if (v) [v removeFromSuperview];
        }
        DAIRemovePressGesture(host);
        DAISetRowPressed(host, NO);
    } @catch (NSException *e) {}
}

#pragma mark - swizzles

typedef void (*DAIVoidIMP)(id, SEL);
typedef void (*DAIIdIMP)(id, SEL, id);
typedef void (*DAIBoolIMP)(id, SEL, BOOL);

static DAIVoidIMP gOrigLayout;
static DAIVoidIMP gOrigColor;
static DAIVoidIMP gOrigAfterLayout;
static DAIVoidIMP gOrigPrepare;
static DAIIdIMP gOrigSetItemModel;
static DAIBoolIMP gOrigSetHighlighted;

// 长按等场景 UIKit 会走到这里，颜色跟手势那边保持一致；普通点击靠手势，两边不会打架。
static void DAIHighlightSwizzle(id self, SEL _cmd, BOOL highlighted) {
    if (gOrigSetHighlighted) gOrigSetHighlighted(self, _cmd, highlighted);
    @try {
        if (![self isKindOfClass:[UIView class]]) return;
        DAISetRowPressed((UIView *)self, highlighted);
    } @catch (NSException *e) {}
}

static void DAILayoutSwizzle(id self, SEL _cmd) {
    if (gOrigLayout) gOrigLayout(self, _cmd);
    DAIApplyRowIcon(self);
}

static void DAIColorSwizzle(id self, SEL _cmd) {
    if (gOrigColor) gOrigColor(self, _cmd);
    DAIApplyRowIcon(self);
}

static void DAIAfterLayoutSwizzle(id self, SEL _cmd) {
    if (gOrigAfterLayout) gOrigAfterLayout(self, _cmd);
    DAIApplyRowIcon(self);
}

static void DAIPrepareSwizzle(id self, SEL _cmd) {
    if (gOrigPrepare) gOrigPrepare(self, _cmd);
    DAIResetRowIcon(self);
}

static void DAISetItemModelSwizzle(id self, SEL _cmd, id model) {
    if (gOrigSetItemModel) gOrigSetItemModel(self, _cmd, model);
    DAIApplyRowIcon(self);
}

static BOOL DAIHookVoid(Class cls, NSString *name, IMP repl, DAIVoidIMP *slot) {
    if (!cls || slot == NULL) return NO;
    SEL sel = NSSelectorFromString(name);
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return NO;
    *slot = (DAIVoidIMP)method_getImplementation(m);
    method_setImplementation(m, repl);
    return YES;
}

void DAIInstallHostRowIconHook(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class cls = NSClassFromString(@"AWESettingsTableViewCell");
        if (!cls) {
            return;
        }
        BOOL a = DAIHookVoid(cls, @"layoutSubviews", (IMP)DAILayoutSwizzle, &gOrigLayout);
        BOOL b = DAIHookVoid(cls, @"updateSubviewsColor", (IMP)DAIColorSwizzle, &gOrigColor);
        BOOL c = DAIHookVoid(cls, @"updateSubviewsAfterLayout", (IMP)DAIAfterLayoutSwizzle, &gOrigAfterLayout);
        BOOL d = DAIHookVoid(cls, @"prepareForReuse", (IMP)DAIPrepareSwizzle, &gOrigPrepare);

        SEL setSel = NSSelectorFromString(@"setItemModel:");
        Method setM = class_getInstanceMethod(cls, setSel);
        if (setM) {
            gOrigSetItemModel = (DAIIdIMP)method_getImplementation(setM);
            method_setImplementation(setM, (IMP)DAISetItemModelSwizzle);
        }

        SEL hlSel = NSSelectorFromString(@"setHighlighted:");
        Method hlM = class_getInstanceMethod(cls, hlSel);
        if (hlM) {
            gOrigSetHighlighted = (DAIBoolIMP)method_getImplementation(hlM);
            method_setImplementation(hlM, (IMP)DAIHighlightSwizzle);
        }
    });
}
