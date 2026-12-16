#import "DAIHostRowIcon.h"

// UI 精简：设置页整行交给宿主自己的 AWESettingsTableViewCell 渲染（svgIconImageName / title / detail
// 都会被宿主读取）。不再 swizzle 宿主 cell 的任何布局方法，也不再自己加 UIImageView / UILabel /
// 手势 / 改 container 底色 —— 这些每次 cell 布局都会跑，设置页越卡越费电。

static NSString * const kDAIRowPrefix = @"com.dtemple.su.";

NSString *DAIRowIdentifier(NSString *suffix) {
    return [kDAIRowPrefix stringByAppendingString:suffix ?: @"row"];
}

void DAIInstallHostRowIconHook(void) {
    // 有意留空：宿主 cell 不做任何 hook。
}
