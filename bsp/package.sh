#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/dist
cp build/game.elf build/dist/
{
    sed -n '4,39p' memory/tlsf/tlsf.h
    head -n 36 "$GYRO_HW/ip_keyboard/axi_ps2_1.0/drivers/axi_ps2_v1_0/src/axi_ps2.c"
    python3 - <<'PY'
from pathlib import Path
import re
root = Path('build/embeddedsw')
dirs = [root / 'lib/bsp/standalone/src' / name for name in ('microblaze', 'common')]
dirs.extend(root / 'XilinxProcessorIPLib/drivers' / name / 'src'
            for name in ('intc', 'tmrctr', 'axidma', 'axivdma'))
notices = set()
for directory in dirs:
    for path in directory.glob('*.[chS]'):
        for comment in re.findall(r'/\*.*?\*/', path.read_text(errors='replace'), re.S):
            if 'copyright' in comment.lower() and 'permission is hereby' in comment.lower():
                notices.add(comment)
assert notices
print('\n'.join(sorted(notices)))
PY
    cat "${NOTICE_DIR:-/opt/microblaze/notices}"/COPYING*
} > build/dist/THIRD_PARTY_NOTICES.txt
cd build/dist
sha256sum game.elf THIRD_PARTY_NOTICES.txt > SHA256SUMS
sha256sum -c SHA256SUMS
