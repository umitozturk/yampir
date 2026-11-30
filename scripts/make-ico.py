#!/usr/bin/env python3
"""Packs PNGs into one .ico (PNG-compressed entries, fine on Windows Vista and later).
Usage: make-ico.py out.ico in-16.png in-32.png ..."""
import struct, sys

out, pngs = sys.argv[1], sys.argv[2:]
images = [open(p, 'rb').read() for p in pngs]
header = struct.pack('<HHH', 0, 1, len(images))
offset = 6 + 16 * len(images)
entries = b''
for data in images:
    w, h = struct.unpack('>II', data[16:24])
    entries += struct.pack('<BBBBHHII', w % 256, h % 256, 0, 0, 1, 32, len(data), offset)
    offset += len(data)
with open(out, 'wb') as f:
    f.write(header + entries + b''.join(images))
