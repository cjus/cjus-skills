#!/usr/bin/env bash
#
# Bind a tall raster and a wide one, and assert that each is drawn in the PDF
# at its own aspect.
#
# The binder sizes a figure's <img> to the column's width and caps its height
# at 6.9in. Without object-fit: contain, a raster taller than about 1.15:1 hit
# the cap and was drawn at the full width and the capped height, stretched
# sideways: a 400x900 file drew at an aspect of 0.87 against its own 0.44.
#
# The two PNGs are generated here rather than committed. Each image's drawn
# size is read out of the PDF's content stream: the transformation in force
# where the image is painted, through any form XObject it sits inside.
#
# What is checked, and against what:
#
#   tall           a 400x900 raster draws at 0.444, its own aspect, 6.9in
#                  high and narrower than the 6.0in column
#   wide           a 900x400 raster draws at 2.25, full width, as it always did
#   resolution     the tall one's DPI is figured from the width it prints at,
#                  3.07in, not the column's 6.0in: 130 DPI, needing 460px
#
# The toolchain is optional on a laptop and required in CI, as in bind/: with no
# venv this prints skip and exits 0, and --strict (implied by $CI) turns that
# into a failure.
#
# Usage: ./run.sh          (from anywhere; paths are resolved from the script)
# Exits 0 when every assertion holds, 1 otherwise.

set -uo pipefail
export LC_ALL=C

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
binder="$here/../../scripts/build-book.py"

fails=0
report() {
  if [ "$1" -eq 0 ]; then echo "ok    $2"; else echo "FAIL  $2"; fails=1; fi
}

py="${XDG_CACHE_HOME:-$HOME/.cache}/bookcraft/venv/bin/python"
if [ ! -x "$py" ]; then
  echo "skip  no binder venv at $py; run scripts/install.sh to bind"
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R "$here/book" "$tmp/book"
mkdir -p "$tmp/book/diagrams"

"$py" - "$tmp/book/diagrams" <<'PY'
import struct, sys, zlib
def write(path, w, h):
    rows = [b"\x00" + b"".join(bytes((0x2F, 0x5F, 0xA0) if ((x // 50) + (y // 50)) % 2
                                     else (0xEB, 0xF0, 0xF6)) for x in range(w))
            for y in range(h)]
    def chunk(k, b):
        return struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n"
                           + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(b"".join(rows))) + chunk(b"IEND", b""))
write(f"{sys.argv[1]}/tall.png", 400, 900)
write(f"{sys.argv[1]}/wide.png", 900, 400)
PY

pdf="$tmp/out/rasters.pdf"
bind_out=$("$py" "$binder" "Rasters" "$tmp/book" --out "$pdf" --no-index 2>&1); rc=$?
if [ "$rc" -ne 0 ]; then
  report 1 "the book binds (exit $rc)"
  printf '%s\n' "$bind_out" | sed 's/^/      | /'
  exit 1
fi
report 0 "the book binds"

# One line per painted image: file pixels, drawn width and height in points.
drawn=$("$py" - "$pdf" <<'PY'
import sys
from pypdf import PdfReader
from pypdf.generic import ContentStream

def mul(m, n):
    a, b, c, d, e, f = m
    A, B, C, D, E, F = n
    return [a*A + b*C, a*B + b*D, c*A + d*C, c*B + d*D, e*A + f*C + E, e*B + f*D + F]

def walk(content, resources, reader, ctm):
    xobjs = resources.get("/XObject", {}) if resources else {}
    stack = []
    for operands, op in ContentStream(content, reader).operations:
        if op == b"q":
            stack.append(ctm[:])
        elif op == b"Q":
            ctm = stack.pop()
        elif op == b"cm":
            ctm = mul([float(v) for v in operands], ctm)
        elif op == b"Do":
            x = xobjs[operands[0]].get_object()
            if x["/Subtype"] == "/Image":
                w = (ctm[0] ** 2 + ctm[1] ** 2) ** .5
                h = (ctm[2] ** 2 + ctm[3] ** 2) ** .5
                print(f'{x["/Width"]}x{x["/Height"]}\t{w:.1f}\t{h:.1f}')
            elif x["/Subtype"] == "/Form":
                m = [float(v) for v in x.get("/Matrix", [1, 0, 0, 1, 0, 0])]
                walk(x, x.get("/Resources"), reader, mul(m, ctm))

r = PdfReader(sys.argv[1])
for page in r.pages:
    walk(page.get_contents(), page["/Resources"], r, [1, 0, 0, 1, 0, 0])
PY
)
# check <pixels> <file aspect> <description> <extra awk condition on w and h>
check() {
  local row
  row=$(printf '%s\n' "$drawn" | awk -F'\t' -v k="$1" '$1 == k' | head -1)
  if [ -n "$row" ] && printf '%s\n' "$row" | awk -F'\t' -v want="$2" \
      "{ a = \$2 / \$3; d = a - want; if (d < 0) d = -d; exit !(d < 0.01 && ($4)) }"; then
    report 0 "$3"
  else
    report 1 "$3"
    printf '      | drawn: %s\n' "${row:-(not found)}"
  fi
}
check 400x900 0.444 "tall: drawn at its own aspect, 6.9in high and narrower than the column" \
  '$3 > 495 && $3 < 498 && $2 < 431'
check 900x400 2.25 "wide: drawn at its own aspect across the full column" \
  '$2 > 431 && $2 < 433'

if printf '%s\n' "$bind_out" | grep -qE 'Figure 1\.1: 130 DPI \(400px wide, needs 460px\)'; then
  report 0 "resolution: the tall raster's DPI comes from the 3.07in it prints at"
else
  report 1 "resolution: expected Figure 1.1 at 130 DPI, needing 460px"
  printf '%s\n' "$bind_out" | grep -E 'DPI' | sed 's/^/      | /'
fi

exit "$fails"
