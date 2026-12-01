#!/usr/bin/env python3
"""Extract the checksummed Grover printk slot from a Recovery pad dump."""
import argparse
import pathlib
import zlib

p = argparse.ArgumentParser(description=__doc__)
p.add_argument('image', type=pathlib.Path)
p.add_argument('output', type=pathlib.Path)
a = p.parse_args()
with a.image.open('rb') as src:
    data = src.read(65536)
header = data[:4096].split(b'\0', 1)[0].splitlines()
if not header or header[0] != b'GROVER-PADLOG-V1':
    p.exit(1, 'No Grover padlog signature; no valid snapshot found.\n')
try:
    meta = dict(line.split(b'=', 1) for line in header[1:])
    length = int(meta[b'bytes'])
    checksum = int(meta[b'crc32'], 16)
except (KeyError, ValueError):
    p.exit(1, 'Malformed Grover padlog header.\n')
if not 0 < length <= 65536 - 4096 or len(data) < 4096 + length:
    p.exit(1, 'Invalid Grover padlog length.\n')
log = data[4096:4096 + length]
if zlib.crc32(log) != checksum:
    p.exit(1, 'Grover padlog checksum mismatch (possibly interrupted in progress).\n')
a.output.write_bytes(log)
print(f'{length} bytes, snapshot step {meta.get(b"step", b"?").decode()}: {a.output}')
