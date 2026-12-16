#!/bin/sh
# 编译单文件 dylib（需要 iOS SDK + lld 链接器）
# 用法：SDK=/path/to/iPhoneOSXX.sdk OUT=DTempleSu.dylib sh build_sushuo.sh
set -eu
cd "$(dirname "$0")"

SDK="${SDK:-/tmp/sdk/iPhoneOS14.5.sdk}"
OUT="${OUT:-DTempleSu.dylib}"
VERSION="${VERSION:-1.0.3}"
BUILD_TIME="$(TZ=Asia/Shanghai date '+%Y-%m-%d')"

clang -target arm64-apple-ios14.0 -isysroot "$SDK" -dynamiclib -fobjc-arc \
  -fvisibility=hidden -Oz -fno-ident -fuse-ld=lld -Wl,-x -Wl,-S -Wl,-dead_strip \
  -ISources -Wno-deprecated-declarations \
  -DDAI_VERSION="\"$VERSION\"" -DDAI_BUILD_TIME="\"$BUILD_TIME\"" -DDAI_BUILD_TAG='"dtemplesu"' \
  -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore \
  -framework Security \
  Tweak.m Sources/*.m -o "$OUT"

llvm-strip -x "$OUT" 2>/dev/null || true
if [ -x /tmp/ldids/ldid ]; then
  /tmp/ldids/ldid -S "$OUT"
else
  ldid -S "$OUT"
fi
sha256sum "$OUT"
