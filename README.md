# DTempleSu

> 抖音 iOS 客户端增强插件 · 纯 Objective-C Runtime 实现 · 零 `CydiaSubstrate` 依赖
>
> 支持**越狱抖音**（有根 / 无根 / 隐根）与**自签抖音**（注入 IPA / TrollStore）

[![Platform](https://img.shields.io/badge/Platform-iOS%2014.0%2B-blue.svg)](#兼容性)
[![Arch](https://img.shields.io/badge/Architecture-arm64-lightgrey.svg)](#兼容性)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

iOS 抖音客户端增强插件，纯 Objective-C Runtime 实现，零 `CydiaSubstrate` 依赖。

当前版本 `1.0.3`，构建目标 `iOS 14.0+`、`arm64`，兼容有根越狱（Rootful）、无根越狱（Rootless）、隐根越狱（RootHide）以及巨魔 / 自签注入环境。设置入口位于 **抖音设置 → DTempleSu**。

---

## 功能

### 通行凭证

设置页「通行凭证」一栏，三项状态全部来自宿主运行时对象的真实读取：

- **账号通行**：向宿主的用户服务单例（`AWEUserService` / `DYUserServiceImp` / `AWEAccountManager` / `IESLiveUserServiceImpl`）读取 `currentLoginUser` / `currentUser`，拿到 `userID` 才算已登录，`detail` 里显示判定结果。
- **团购通行**：遍历 Objective-C 类表确认团购能力类存在（`GrouponContainerViewController` / `GrouponTabManager` / `GrouponImpl` / `GrouponSubPageVCManager` / `Groupon`），且账号已登录才判为生效。
- **付费通行**：同上，匹配 `PayServiceImpl` / `PayService` / `BDUGPayManager` / `IAPService` / `WalletService`。

三项均支持点开查看明细（UID、命中的宿主类名、判定依据）。

### 彩蛋

「关于 DTempleSu」入口内，连点礼盒 20 次触发，7 秒后自动收起。

---

## 宿主范围

只支持 `com.ss.iphone.ugc.Aweme` 前缀的包体，后缀不限：

```
com.ss.iphone.ugc.Aweme
com.ss.iphone.ugc.Aweme1
com.ss.iphone.ugc.Aweme08
com.ss.iphone.ugc.AwemeLite
```

运行时判定：

```objc
static BOOL DTSSupportedHost(void) {
    NSString *bid = [NSBundle mainBundle].bundleIdentifier ?: @"";
    return [bid hasPrefix:@"com.ss.iphone.ugc.Aweme"];
}
```

不匹配的宿主在构造函数里直接返回，不装任何 hook。多开副本无需改 plist。

---

## 兼容性

| 环境 | 支持 |
| --- | --- |
| iOS 14.0+ · arm64 | ✅ |
| 有根越狱（Rootful） | ✅ |
| 无根越狱（Rootless · iphoneos-arm64） | ✅ |
| 隐根越狱（RootHide · iphoneos-arm64e） | ✅ |
| 自签抖音 / TrollStore（注入 IPA） | ✅ |


---

## 实现说明

### 启动（构造函数，一次性）

构造函数里只做 hook 安装（NSBundle / 请求头 / HMD sweep）与设置页入口注册；需要 `vm_protect(VM_PROT_COPY)` 的三项内存改写延后到启动完成后 1 秒、主队列空闲时执行。

> 抖音 41.6 上，在 dyld 初始化阶段（构造函数）对主二进制 load command / dyld 镜像表做 `vm_protect` 会与 HMD 线程 turnstile 死锁，主线程回不来，启动 20 秒后被 SpringBoard 看门狗以 `0x8BADF00D` 杀掉（卡启动页）。所以把这三项从构造函数挪到 `dispatch_after(1s, main_queue)`。

| 步骤 | 时机 | 说明 |
|---|---|---|
| `DAIPatchCryptids` | 启动后 1s（主队列） | 遍历 `Aweme.app/` 下镜像的 `LC_ENCRYPTION_INFO(_64)`，把 `cryptid` 由 0 置 1 |
| `DAIHideInjectedLCs` | 启动后 1s（主队列） | 把 `Aweme.app/` 下非系统 `LC_LOAD_DYLIB` 的路径改写为系统库名 |
| `DAIEnvPrepare` | 启动后 1s（主队列） | 从 `dyld_all_image_infos` 中移除不在白名单内的镜像条目（白名单 29 项，最多 128 条） |
| `HMDPlaceHolder` 布尔 sweep | 0.25s 起每 0.25s 尝试，最多 40 次 | 命中后对相关布尔方法返回固定值，结束即停 |

### 全局 hook

| 目标 | 方法 | 说明 |
|---|---|---|
| `NSBundle` | `bundleIdentifier`、`infoDictionary`、`objectForInfoDictionaryKey:`、`pathForResource:ofType:`、`pathForResource:ofType:inDirectory:`、`URLForResource:withExtension:`、`appStoreReceiptURL` | 仅对主 bundle 生效并返回缓存的原始包身份（`CFBundleIdentifier` / `APP_STORE_APP_ID` / `CHANNEL_NAME` 等）；非主 bundle 直接透传 |
| `NSMutableURLRequest` | `setValue:forHTTPHeaderField:`、`addValue:forHTTPHeaderField:` | 请求头名为 `X-Bundle-ID` / `X-App-Bundle-ID` / `bundle_id` / `bundleId` / `bundle-identifier` / `bundle_identifier` / `app-bundle-id` 时改回原包名；判定结果按 header 名缓存（≤128 条），重复头名只做一次字典命中 |
| `NSURLSessionConfiguration` | `setHTTPAdditionalHeaders:` | 仅当字典里存在上述头名时才 `mutableCopy` 并改写 |

### 设置页

- 钩住 `AWESettingBaseViewController` 的 `viewWillAppear:`，出现 0.05s 后在 `sectionDataArray` 头部插入入口行（identifier `com.dtemple.su.entry`）。
- 凭证页使用宿主原生 `AWESettingBaseViewController` 子类（`DTempleSuSettingsViewController`）+ `AWESettingsViewModel` / `AWESettingSectionModel` / `AWESettingItemModel`，**不对宿主任何 cell 做 swizzle**，行内容由宿主自行渲染（`svgIconImageName` / `title` / `detail`）。
- 页面首次打开后缓存实例，反复进入不重复建表。

---

## 目录结构

```
DTempleSu/
├── Tweak.m                      入口：宿主前缀判定 + 初始化
├── DTempleSu.plist              过滤规则（Aweme / AwemeLite）
├── control                      Debian 包信息
├── Makefile                     Theos 构建
├── build_sushuo.sh              单文件 clang 编译脚本
└── Sources/
    ├── DAILoginPay.h/.m         cryptid / LC 隐藏 / NSBundle 身份 / 请求头改写 / HMDPlaceHolder sweep
    ├── DAIEnvCheck.m            dyld 镜像表准备（DAIEnvPrepare）
    ├── DAISettingsInjector.h/.m 设置页入口行注入 + 凭证页
    ├── DAIStatusProbe.h/.m      三项通行状态检测
    ├── DAIHostRowIcon.h/.m      行 identifier 前缀（界面渲染交宿主）
    ├── DAIEasterEgg.h/.m        彩蛋
    ├── DAIConfig.h/.m           配置项与数据模型
    ├── DAIRuntimeLog.h          日志宏（编译期空实现）
    └── DTempleSuIconData.h      图标数据
```

---

## 从源码构建

### Theos（Rootless · iphoneos-arm64）

```sh
export THEOS=~/theos
make clean && make package
```

### 直接编译 dylib（不走 Theos）

```sh
sh build_sushuo.sh
```

或手动执行：

```sh
clang -target arm64-apple-ios14.0 -isysroot /tmp/sdk/iPhoneOS14.5.sdk -dynamiclib -fobjc-arc \
  -fvisibility=hidden -Oz -fno-ident -fuse-ld=lld -Wl,-x -Wl,-S -Wl,-dead_strip \
  -ISources -Wno-deprecated-declarations \
  -DDAI_VERSION='"1.0.3"' -DDAI_BUILD_TIME='"2026-12-16"' -DDAI_BUILD_TAG='"dtemplesu"' \
  -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore \
  -framework Security Tweak.m Sources/*.m -o DTempleSu.dylib
llvm-strip -x DTempleSu.dylib
ldid -S DTempleSu.dylib
```

注入布局（自签 IPA）：

```
Payload/Aweme.app/Frameworks/DTempleSu.dylib
主二进制追加 LC_LOAD_DYLIB @executable_path/Frameworks/DTempleSu.dylib
```

注入后对整包重新签名即可安装。

---

## 注入

### 越狱环境

Theos 打包成 deb 安装后，MobileSubstrate / ElleKit 会按 `DTempleSu.plist` 的 `Filter`（`Executables = Aweme, AwemeLite`）自动加载。

### 自签抖音 / TrollStore（修改 IPA）

```sh
# 把 dylib 放进 Payload/Aweme.app/Frameworks/，主二进制追加 LC_LOAD_DYLIB
python3 inject_all.py 输入.ipa 输出.ipa DTempleSu.dylib

# 或插到加载命令最前面，让插件先于宿主框架执行
python3 inject_early.py 输入.ipa DTempleSu.dylib 输出.ipa
```

脚本会向主二进制追加 `@executable_path/Frameworks/DTempleSu.dylib` 的加载命令，并检查头部空间。


---

## 性能与续航说明

- 稳态无常驻定时器、无轮询线程、无 `CADisplayLink`。
- 启动期的 cryptid / LC / 镜像表 / HMD sweep / 设置页 hook 安装均为一次性动作。
- 运行期唯一的全局热路径是请求头的 bundle-id 判定，已做 header 名结果缓存。
- 设置页不对宿主 cell 做 swizzle，不做自绘 UI、不挂手势，`viewWillAppear:` 只触发一次入口行插入。

### 1.0.3 相对 1.0.3_fix 的删改

- 设置页：移除 `AWESettingsTableViewCell` 的全部 swizzle（原 `layoutSubviews` / `updateSubviewsColor` / `updateSubviewsAfterLayout` / `prepareForReuse` / `setItemModel:` / `setHighlighted:`）、移除自绘图标与标签、移除按下高亮手势及 container BFS。
- 请求头 hook：`isBundleHeader` 增加字典缓存；`setHTTPAdditionalHeaders:` 仅在命中时拷贝字典。
- 设置页：`DTSectionTemplate` 结果缓存；`NSBundle` 非主 bundle 快路径。
- `DAIStatusProbe`：类表扫描改用 `class_getName` + `strstr`，不再逐类构造 `NSString`。
- 移除未使用的 `DAIRuntimeLog.m`。

---

## 声明

- 全部实现为独立编写，运行时读取均基于公开的 Objective-C Runtime API。
- 本插件仅用于本机客户端状态读取与研究，不修改服务端数据、不伪造权益。
- 使用者需自行确认所在环境与账号的使用条款，作者不对使用后果负责。

---

## 许可证

[MIT](LICENSE) © TempleLab
