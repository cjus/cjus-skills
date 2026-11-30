#!/usr/bin/env bash
#
# Run render-figures.py on book/ and assert what it rendered, and what it left
# alone.
#
# book/ places a referenced figure twice, an inline figure in an svg fence, a
# raw inline figure wide enough to bleed, a slide under its slide_figures
# folder, an image line inside a markdown fence, and a figure whose arrowhead,
# sized by its stroke, lands on the next box's label across a 16px gap.
#
# What is checked, and against what:
#
#   figures        exactly four render, each in colour and in grey: the
#                  referenced figure once although it is placed twice, both
#                  inline figures, and the bad arrow; not the slide, and not
#                  the image line inside the fence
#   width          each prints at its measure: 576 CSS px for a column figure
#                  and 672 for one wide enough to bleed, at --scale 2
#   grey           every .grey.png has no colour left in it, and the colour
#                  render of the same figure does
#   arrowheads     the bad arrow is reported, naming the label it lands on,
#                  and nothing else is
#   book folder    nothing is written into it
#   missing file   a figure line naming a file not on disk exits 1, naming it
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
script="$here/../../scripts/render-figures.py"

fails=0
report() {
  if [ "$1" -eq 0 ]; then echo "ok    $2"; else echo "FAIL  $2"; fails=1; fi
}

py="${XDG_CACHE_HOME:-$HOME/.cache}/bookcraft/venv/bin/python"
if [ ! -x "$py" ]; then
  echo "skip  no binder venv at $py; run scripts/install.sh to render"
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R "$here/book" "$tmp/book"
before=$(cd "$tmp/book" && find . | sort)

out=$("$py" "$script" "$tmp/book" --out "$tmp/png" 2>&1); rc=$?
if [ "$rc" -ne 0 ]; then
  report 1 "the book renders (exit $rc)"
  printf '%s\n' "$out" | sed 's/^/      | /'
  exit 1
fi
report 0 "the book renders"

got=$(cd "$tmp/png" && ls | sort | tr '\n' ' ')
want="01-figures-inline-1.grey.png 01-figures-inline-1.png 01-figures-inline-2.grey.png 01-figures-inline-2.png bad-arrow.grey.png bad-arrow.png good.grey.png good.png "
if [ "$got" = "$want" ]; then
  report 0 "figures: four render in colour and grey; the slide and the fenced image line do not"
else
  report 1 "figures: rendered files differ"
  printf '      | want: %s\n      | got:  %s\n' "$want" "$got"
fi

# Width, and colour, read from the PNGs with nothing but the standard library:
# requirements.txt carries no image library, and the check should not add one.
pngs=$("$py" - "$tmp/png" <<'EOF'
import struct, sys, zlib
from pathlib import Path

def decode(path):
    data = path.read_bytes()
    pos, idat, w = 8, b"", 0
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        if kind == b"IHDR":
            w, h, depth, ctype = struct.unpack(">IIBB", body[:10])
            bpp = {2: 3, 6: 4}[ctype]
            assert depth == 8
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
            b, c = prev[x], prev[x - bpp] if x >= bpp else 0
            if f == 1: line[x] = (line[x] + a) & 255
            elif f == 2: line[x] = (line[x] + b) & 255
            elif f == 3: line[x] = (line[x] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line
    chroma = max(max(r[x:x + 3]) - min(r[x:x + 3]) for r in rows[::4] for x in range(0, stride, bpp * 4))
    return w, chroma

for p in sorted(Path(sys.argv[1]).glob("*.png")):
    w, chroma = decode(p)
    print(f"{p.name}\t{w}\t{chroma}")
EOF
)
width_of() { printf '%s\n' "$pngs" | awk -F'\t' -v n="$1" '$1 == n {print $2}'; }
if [ "$(width_of good.png)" = 1152 ] && [ "$(width_of 01-figures-inline-1.png)" = 1152 ] \
  && [ "$(width_of 01-figures-inline-2.png)" = 1344 ]; then
  report 0 "width: 576 CSS px in the column, 672 for the figure that bleeds, at scale 2"
else
  report 1 "width: expected 1152px for column figures and 1344px for the wide one"
  printf '%s\n' "$pngs" | sed 's/^/      | /'
fi
grey_bad=$(printf '%s\n' "$pngs" | awk -F'\t' '$1 ~ /\.grey\.png$/ && $3 > 2 {print $1}')
colour_flat=$(printf '%s\n' "$pngs" | awk -F'\t' '$1 !~ /\.grey\.png$/ && $3 < 40 {print $1}')
if [ -z "$grey_bad" ] && [ -z "$colour_flat" ]; then
  report 0 "grey: every grey render is grey, and every colour render keeps its colour"
else
  report 1 "grey: colour left in ${grey_bad:-none}; colour missing from ${colour_flat:-none}"
fi

warns=$(printf '%s\n' "$out" | grep '^WARN' || true)
if [ "$warns" = 'WARN  bad-arrow: an arrowhead lands on the text "Overrun label"' ]; then
  report 0 "arrowheads: the head on the label is reported, and nothing else is"
else
  report 1 "arrowheads: expected exactly one WARN, for bad-arrow"
  printf '%s\n' "${warns:-(none)}" | sed 's/^/      | /'
fi

after=$(cd "$tmp/book" && find . | sort)
if [ "$before" = "$after" ]; then
  report 0 "book folder: nothing written into it"
else
  report 1 "book folder: files appeared"
  diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | sed 's/^/      | /'
fi

printf '\nA missing one.\n\n![](diagrams/not-there.svg)\n' >> "$tmp/book/01-figures.md"
out=$("$py" "$script" "$tmp/book" --out "$tmp/png2" 2>&1); rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'diagrams/not-there.svg is not on disk'; then
  report 0 "missing file: exits 1, naming the figure that is not on disk"
else
  report 1 "missing file: should exit 1 naming diagrams/not-there.svg (exit $rc)"
  printf '%s\n' "$out" | grep -E 'FAIL|error' | sed 's/^/      | /'
fi

exit "$fails"
