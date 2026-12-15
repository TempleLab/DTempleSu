#!/bin/sh
set -eu
cd /var/minis/workspace/DTempleSu
clang -target arm64-apple-ios14.0 -isysroot /tmp/sdk/iPhoneOS14.5.sdk -dynamiclib -fobjc-arc \
  -fvisibility=hidden -Oz -fno-ident -fuse-ld=lld -Wl,-x -Wl,-S -Wl,-dead_strip \
  -ISources -Wno-deprecated-declarations \
  -DDAI_VERSION='"1.0.3"' -DDAI_BUILD_TIME='"2026-12-12"' -DDAI_BUILD_TAG='"dtemplesu"' \
  -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore \
  -framework Security \
  Tweak.m Sources/*.m -o ${OUT:-/var/minis/attachments/DTempleSu.dylib}
llvm-strip -x ${OUT:-/var/minis/attachments/DTempleSu.dylib} 2>/dev/null || true
/tmp/ldids/ldid -S ${OUT:-/var/minis/attachments/DTempleSu.dylib}
python3 selfcheck.py ${OUT:-/var/minis/attachments/DTempleSu.dylib} || { echo "自检未通过，停止发布"; exit 1; }
sha256sum ${OUT:-/var/minis/attachments/DTempleSu.dylib}
