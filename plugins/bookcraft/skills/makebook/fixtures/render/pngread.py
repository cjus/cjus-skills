"""Read an 8-bit RGB or RGBA PNG with nothing but the standard library.

Shared by the render and screens fixtures, which assert on pixels.
requirements.txt carries no image library, and a check should not add one.

    python3 pngread.py summary <png>...     name, width, height, most chroma
    python3 pngread.py pixel <png> <x> <y>  the pixel's #rrggbb
"""
import struct
import sys
import zlib
from pathlib import Path


def decode(path):
    """(width, height, bytes per pixel, rows), each row a bytearray."""
    data = Path(path).read_bytes()
    pos, idat = 8, b""
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        if kind == b"IHDR":
            w, h, depth, ctype = struct.unpack(">IIBB", body[:10])
            if depth != 8 or ctype not in (2, 6):
                raise ValueError(f"{path}: only 8-bit RGB or RGBA is read here")
            bpp = 3 if ctype == 2 else 4
        elif kind == b"IDAT":
            idat += body
        pos += 12 + n
    raw, stride = zlib.decompress(idat), w * bpp
    rows, prev, i = [], bytearray(stride), 0
    for _ in range(h):
        f, line = raw[i], bytearray(raw[i + 1:i + 1 + stride])
        i += 1 + stride
        for x in range(stride):
            a = line[x - bpp] if x >= bpp else 0
            b = prev[x]
            c = prev[x - bpp] if x >= bpp else 0
            if f == 1:
                line[x] = (line[x] + a) & 255
            elif f == 2:
                line[x] = (line[x] + b) & 255
            elif f == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line
    return w, h, bpp, rows


def chroma(rows, bpp):
    """The most any sampled pixel's channels differ: 0 for pure grey."""
    stride = len(rows[0])
    return max(max(r[x:x + 3]) - min(r[x:x + 3])
               for r in rows[::4] for x in range(0, stride, bpp * 4))


if __name__ == "__main__":
    if sys.argv[1] == "summary":
        for p in sys.argv[2:]:
            w, h, bpp, rows = decode(p)
            print(f"{Path(p).name}\t{w}\t{h}\t{chroma(rows, bpp)}")
    else:
        w, h, bpp, rows = decode(sys.argv[2])
        x, y = int(sys.argv[3]), int(sys.argv[4])
        print("#%02x%02x%02x" % tuple(rows[y][x * bpp:x * bpp + 3]))
