#!/usr/bin/env python3
"""png.py <file> <width> <height> <top rrggbb> [bottom rrggbb]: write a PNG of one color, or a top to bottom gradient."""
import struct
import sys
import zlib


def chunk(kind, data):
    return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)


path, width, height = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
top = bytes.fromhex(sys.argv[4])
bottom = bytes.fromhex(sys.argv[5]) if len(sys.argv) > 5 else top
rows = bytearray()
for y in range(height):
    mix = y / max(height - 1, 1)
    rows += b'\x00' + bytes(round(a + (b - a) * mix) for a, b in zip(top, bottom)) * width
with open(path, 'wb') as out:
    out.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 2, 0, 0, 0))
              + chunk(b'IDAT', zlib.compress(bytes(rows))) + chunk(b'IEND', b''))
