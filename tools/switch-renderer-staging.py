#!/usr/bin/env python3
"""Archive stale Grover renderer files before switching variants in the same out/.

Run with no build in progress; this touches only named installed files, not
kernel objects, common intermediates or the device.
"""
import argparse
from pathlib import Path
from tempfile import mkdtemp

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('renderer', choices=('adreno', 'mesa'))
args = parser.parse_args()
board = Path(__file__).resolve().parents[1]
root = board.parents[2]
if board != root / 'device/coolpad/grover':
    parser.error('expected to run from the Grover device tree')
out = root / 'out/target/product/grover'
if not out.is_dir() or out.resolve() != out:
    parser.error('expected a real out/target/product/grover directory')

if args.renderer == 'adreno':
    names = [f'vendor/lib/egl/lib{name}_lp.so' for name in ('EGL', 'GLESv1_CM', 'GLESv2')]
    names.append('vendor/lib/libgallium_dri.so')
else:
    names = []
    for line in (board / 'grover-adreno.mk').read_text().splitlines():
        value = line.strip().split()
        if value and value[0].startswith(('lib/', 'firmware/')):
            names.append('vendor/' + value[0])
    names.append('vendor/lib/hw/gralloc.msm8909.so')
    names.extend(f'system/lib/lib{name}.so' for name in ('memalloc', 'qdMetaData', 'qdutils', 'qservice'))

stale = [out / n for n in names if (out / n).exists()]
if not stale:
    print(f'Grover staging already compatible with {args.renderer}')
    raise SystemExit(0)
# Discard neither the existing images nor their lists. Moving these named
# outputs forces Make to generate fresh ones from the selected staging set.
for rel in ('vendor.img', 'installed-files-vendor.txt', 'installed-files-vendor.json'):
    if (out / rel).exists():
        stale.append(out / rel)
if any((out / n).exists() for n in names if n.startswith('system/')):
    for rel in ('system.img', 'installed-files.txt', 'installed-files.json'):
        if (out / rel).exists():
            stale.append(out / rel)
for path in stale:
    if not path.is_file() or path.resolve() != path or not path.is_relative_to(out):
        parser.error(f'refusing to move unexpected path: {path}')
archive = Path(mkdtemp(prefix=f'renderer-before-{args.renderer}-', dir=out))
for path in stale:
    dest = archive / path.relative_to(out)
    dest.parent.mkdir(parents=True, exist_ok=True)
    path.rename(dest)
print(f'Archived {len(stale)} installed files/outputs in {archive}')
