# DTempleSu

> 抖音 iOS 客户端增强插件 · 纯 Objective-C Runtime 实现 · 零 `CydiaSubstrate` 依赖
>
> 支持**越狱抖音**（有根 / 无根 / 隐根）与**自签抖音**（注入 IPA / TrollStore）

[![Platform](https://img.shields.io/badge/Platform-iOS%2014.0%2B-blue.svg)](#兼容性)
[![Arch](https://img.shields.io/badge/Architecture-arm64-lightgrey.svg)](#兼容性)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

设置入口位于 **抖音 → 设置 → DTempleSu**。

本仓库仅托管源码与技术文档，**不提供预编译安装包或第三方下载链接**；如需使用，请按下方步骤自行编译。

---

## 功能

插件只做三件事，全部基于宿主运行时对象的真实读取，不做界面伪装。

### 账号通行

- 逐个询问宿主的用户服务单例（`AWEUserService` / `DYUserServiceImp` / `AWEAccountManager` / `IESLiveUserServiceImpl`），拿到 `userID` 才算真正登录。
- 命中时在设置页显示当前登录 UID；未命中显示「当前没有检测到登录账号」。
- 这是团购与付费两项的前提：账号不成立时，后两项直接判为不可用。

### 团购通行

- 检测客户端内团购能力的宿主类是否装载、对应能力对象是否可达。
- 状态为「团购能力可用 / 不可用」，并给出命中的宿主类名，便于排查是版本差异还是能力缺失。
- 能力必须与登录态同时成立才判定为生效，避免出现「有类无账号」的假阳性。

### 付费通行

- 检测支付链路的宿主类与能力对象。
- 状态为「支付能力可用 / 不可用」，同样附带宿主类名。
- 与账号通行联动判定：未登录时一律不可用。

三项状态在设置页的「通行凭证」页集中展示，逐项可点开查看明细（UID、类名、判定依据）。

### 彩蛋

设置页内置一枚彩蛋入口，具体内容自行体验。

### 宿主适配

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

不匹配的宿主在构造函数里直接返回，一条 hook 都不装。多开副本无需改 plist。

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

## 目录结构

```
DTempleSu/
├── Tweak.m                      入口：前缀判定 + 初始化
├── DTempleSu.plist              过滤规则
├── control                      Debian 包信息
├── Makefile                     Theos 构建（可选）
├── build_sushuo.sh              单文件编译脚本（作者自用，路径按环境改）
├── embed_icon.py                图标嵌入
├── selfcheck.py                 发布前自检（产物签名 / 架构 / 地址校验）
├── inject_all.py                注入脚本：全量
├── inject_early.py              注入脚本：早加载
└── Sources/
    ├── DAIConfig.h/.m           配置与元数据
    ├── DAIStatusProbe.h/.m      三项通行状态检测
    ├── DAISettingsInjector.h/.m 设置页入口与通行凭证页
    ├── DAIEasterEgg.h/.m        彩蛋
    ├── DAIHostRowIcon.h/.m      宿主设置行图标
    ├── DAIEnvCheck.m            运行时环境准备
    ├── DAILoginPay.h/.m         登录 / 支付链路环境适配
    ├── DAIRuntimeLog.h/.m       运行时日志（内存态）
    └── DTempleSuIconData.h      图标数据
```

---

## 从源码构建

### 方式一：Theos（推荐）

```sh
export THEOS=~/theos
make clean && make package
```

- 无根越狱：`THEOS_PACKAGE_SCHEME = rootless`，产物为 `iphoneos-arm64`。
- 隐根越狱：使用 roothide/theos 或对应 scheme，再 `make package`。
- 产物位于 `packages/` 目录下。

### 方式二：直接用 clang 编译单文件 dylib

```sh
sh build_sushuo.sh
```

脚本内部走 `clang -target arm64-apple-ios14.0 -dynamiclib`，然后用 `ldid -S` 签名、`selfcheck.py` 自检、`sha256sum` 输出摘要。

> 脚本里写死了作者的 SDK 路径、ldid 路径与输出目录（`/var/minis/...`），请按自己的环境修改后再跑。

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

## 工作原理

- **入口**：`Tweak.m` 的 constructor 里先判 bundle id 前缀，通过后才 `DAISessionStart()`、`DAIEnvPrepare()` 并异步安装设置页入口。
- **状态检测**：全部走 Objective-C Runtime——`NSClassFromString` 找类、`respondsToSelector:` 找单例入口、KVC 读 `userID`；不调用私有 API、不构造假对象。账号结果缓存 2 秒（页面重建会连续读 4~6 次）。
- **设置页注入**：取宿主设置页的 `AWESettingSectionModel` / `AWESettingItemModel` 模型，往宿主自己的 `sectionDataArray` 里插入一个 identifier 前缀为 `com.dtemple.su.` 的 section；子页面继承 `AWESettingBaseViewController`，与原生页面同风格。
- **图标**：宿主设置行沿用宿主的 `svgIconImageName`，找不到时回退到 SF Symbol。
- **日志**：`DAIRuntimeLog` 只存内存，不写沙盒文件。
- **环境适配**：`DAIEnvCheck` 在构造期做运行时环境整理；`DAILoginPay` 负责登录 / 支付链路的环境适配（cryptid 修正、bundle 身份、收据与路径等）。

---

## 声明

- 全部实现为独立编写，运行时读取全部基于公开的 Objective-C Runtime API。
- 本插件仅用于本机客户端状态读取与研究，不修改服务端数据、不伪造权益。
- 使用者需自行确认所在环境与账号的使用条款，作者不对使用后果负责。

---

## 许可证

[MIT](LICENSE) © TempleLab
