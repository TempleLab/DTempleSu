#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// 宿主设置页行的图标补丁。
///
/// 抖音的 AWESettingsTableViewCell 只从图标资源名（iconImageName / svgIconImageName）
/// 加载图标，从不读取 AWESettingItemModel.specificIconImage，所以往 model 里塞图片
/// 是看不见的。这里按 ThemeDuo 的做法 hook cell 的布局时机，在宿主自己排完版之后
/// 把 specificIconImage 手动画上去；宿主没建图标视图时就自己补一个。
void DAIInstallHostRowIconHook(void);

/// 我们的行统一用这个 identifier 前缀，cell 补丁只认这个前缀，不碰抖音自己的行。
NSString *DAIRowIdentifier(NSString *suffix);

NS_ASSUME_NONNULL_END
