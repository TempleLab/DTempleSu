from pathlib import Path
# 图标数据已内联在 Sources/DTempleSuIconData.h，这里仅保留脚本占位。
# 如需重新嵌入，把图片放到下面路径再执行 build_sushuo.sh。
p = Path('/var/minis/attachments/uploads/1000189654_3.jpg')
if not p.exists():
    raise SystemExit('icon source missing: %s' % p)
b = p.read_bytes()
out = Path('/tmp/SuShuoIcon.h')
out.write_text('#pragma once\nstatic const unsigned char kDAIFloatingBearIconJPG[] = {'
              + ','.join(str(x) for x in b) + '};\n'
              + 'static const unsigned int kDAIFloatingBearIconJPGLen = %d;\n' % len(b))
print('Embedded image:', len(b))
