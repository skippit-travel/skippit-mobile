#!/usr/bin/env python3
"""jpeg-size.py <file>: print "JPEG <width>x<height>" from the file's frame header; fails on a file that is not a JPEG."""
import struct
import sys

data = open(sys.argv[1], 'rb').read()
if data[:2] != b'\xff\xd8':
    raise SystemExit(f'jpeg-size: {sys.argv[1]} is not a JPEG')
at = 2
while at + 9 <= len(data):
    marker, length = data[at + 1], struct.unpack('>H', data[at + 2:at + 4])[0]
    if 0xc0 <= marker <= 0xcf and marker not in (0xc4, 0xc8, 0xcc):
        height, width = struct.unpack('>HH', data[at + 5:at + 9])
        print(f'JPEG {width}x{height}')
        break
    at += 2 + length
else:
    raise SystemExit(f'jpeg-size: no frame header in {sys.argv[1]}')
