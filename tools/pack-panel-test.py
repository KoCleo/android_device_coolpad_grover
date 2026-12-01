#!/usr/bin/env python3
"""Build a separate, unsigned diagnostic boot image from a LineageOS ramdisk."""
import argparse
import gzip
import hashlib
import pathlib
import struct
import subprocess
import tempfile

root = pathlib.Path(__file__).resolve().parents[4]
out = root / 'out'
base = out / 'target/product/grover/boot.img'
kernel_out = out / 'target/product/grover/obj/KERNEL_OBJ'
boot = kernel_out / 'arch/arm/boot'
parser = argparse.ArgumentParser()
parser.add_argument('mode', nargs='?', choices=['panel-test', 'spifb'], default='panel-test')
mode = parser.parse_args().mode
compat = (b'zeusis,grover-st7789h-fb\0' if mode == 'spifb' else
          b'zeusis,grover-st7789h-smoke-test\0')
test_dtb = boot / f'dts/msm8909w-grover-010-{mode}.dtb'
mkbootimg = out / 'host/linux-x86/bin/mkbootimg'
output = base.with_name(f'boot-grover-010-{mode}.img')


def split(img):
    assert img[:8] == b'ANDROID!'
    k, ka, rd, ra, s, sa, ta, page, dt, os = struct.unpack_from('<10I', img, 8)
    assert (ka, ra, s, sa, ta, page, dt) == (
        0x80008000, 0x81000000, 0, 0x80f00000, 0x80000100, 2048, 0)
    pos = page + ((k + page - 1) // page) * page
    assert pos + rd <= len(img)
    return img[page:page+k], img[pos:pos+rd], os


original = base.read_bytes()
old_kernel, ramdisk, os = split(original)
assert b'lineage_grover' in gzip.decompress(ramdisk)
zimage = (boot / 'zImage').read_bytes()
assert 'CONFIG_FB_MSM_GROVER_PANEL_TEST=y' in (kernel_out / '.config').read_text().splitlines()
assert old_kernel.startswith(zimage)
if mode == 'panel-test':
    assert compat not in old_kernel[len(zimage):]
new_kernel = zimage + test_dtb.read_bytes()
assert new_kernel != old_kernel and new_kernel[36:40] == bytes.fromhex('18286f01')
pos = struct.unpack_from('<I', new_kernel, 44)[0]
assert new_kernel[pos:pos+4] == bytes.fromhex('d00dfeed')
assert pos + struct.unpack_from('>I', new_kernel, pos+4)[0] == len(new_kernel)
assert compat in new_kernel[pos:]
cmdline = (original[64:576].split(b'\0', 1)[0] +
           original[608:1632].split(b'\0', 1)[0]).decode('ascii')
assert 'androidboot.hardware=qcom' in cmdline and 'androidboot.bootdevice=7824900.sdhci' in cmdline
version = '.'.join(str((os >> i) & 0x7f) for i in (25, 18, 11))
# Legacy boot header stores only year and month of the patch level.
patch = f'{2000 + ((os >> 4) & 127):04d}-{os & 15:02d}-01'
with tempfile.TemporaryDirectory(dir=output.parent) as folder:
    rd = pathlib.Path(folder) / 'ramdisk.gz'
    trial = pathlib.Path(folder) / 'boot.img'
    kernel = pathlib.Path(folder) / 'zImage-dtb'
    kernel.write_bytes(new_kernel)
    rd.write_bytes(ramdisk)
    subprocess.run([str(mkbootimg), '--kernel', str(kernel), '--ramdisk', str(rd),
                    '--base', '0x80000000', '--pagesize', '2048',
                    '--kernel_offset', '0x8000', '--ramdisk_offset', '0x1000000',
                    '--second_offset', '0xf00000', '--tags_offset', '0x100',
                    '--cmdline', cmdline, '--os_version', version,
                    '--os_patch_level', patch, '--output', str(trial)], check=True)
    data = trial.read_bytes()
    assert len(data) <= 33554432 and split(data) == (new_kernel, ramdisk, os)
    trial.replace(output)
print(f'{output}: {len(data)} bytes SHA-256 {hashlib.sha256(data).hexdigest()}')
