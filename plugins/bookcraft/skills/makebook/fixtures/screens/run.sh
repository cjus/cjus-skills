#!/usr/bin/env bash
#
# Run crop-screens.py on a capture made here and assert on the crops it writes.
#
# The capture is generated rather than committed: a 900x1000 CSS px screen at
# scale 2, white, with four flat-coloured panels whose edges are known to the
# pixel. A crop that lands exactly on a panel then shows that panel's colour
# right up to its frame, so an off-by-one or a resample shows as a wrong pixel.
#
# What is checked, and against what:
#
#   crop           a 300x200 panel lands on a 600 CSS px canvas, the minimum
#                  width, centred, with its colour at its own edge pixel, the
#                  hairline frame one pixel outside, and canvas beyond that
#   stacked        two regions of one capture stack on one canvas, each in place
#   tall           a 260x900 panel is framed on a canvas widened to keep it no
#                  more than 1.15 times as tall as it is wide
#   wide           an 840x120 panel bleeds to the wide measure, and the report
#                  says so
#   print size     13px text reported at 9.4pt for the 600px canvas, and a WARN
#                  for each crop that takes it under 8pt
#   refusals       a region past the capture's edge and a capture not on disk
#                  each fail, naming the crop, while the rest are still written
#   overwrites     a crop named after its own capture, in the folder the
#                  capture sits in, is refused and the capture is left byte for
#                  byte as it was, and so is one whose name differs from the
#                  capture's only by case, since macOS's default volume ignores
#                  it; so is a second crop with an earlier one's name, in any case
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
script="$here/../../scripts/crop-screens.py"
pngread="$here/../render/pngread.py"

fails=0
report() {
  if [ "$1" -eq 0 ]; then echo "ok    $2"; else echo "FAIL  $2"; fails=1; fi
}

py="${XDG_CACHE_HOME:-$HOME/.cache}/bookcraft/venv/bin/python"
if [ ! -x "$py" ]; then
  echo "skip  no binder venv at $py; run scripts/install.sh to crop"
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/captures"

# The capture, and the spec that crops it. Panels in CSS px: x, y, w, h, colour.
"$py" - "$tmp" <<'EOF'
import json, struct, sys, zlib
from pathlib import Path

root = Path(sys.argv[1])
scale, W, H = 2, 900, 1000
panels = [(40, 40, 300, 200, (0x2F, 0x5F, 0xA0)),    # blue
          (40, 300, 300, 200, (0x2E, 0x7D, 0x32)),   # green
          (600, 40, 260, 900, (0xC0, 0x8A, 0x1E)),   # amber, tall
          (40, 720, 840, 120, (0x00, 0x83, 0x8F))]   # teal, wide
rows = []
for py_ in range(H * scale):
    row = bytearray(b"\xff\xff\xff" * (W * scale))
    for x, y, w, h, rgb in panels:
        if y * scale <= py_ < (y + h) * scale:
            row[x * scale * 3:(x + w) * scale * 3] = bytes(rgb) * (w * scale)
    rows.append(b"\x00" + bytes(row))

def chunk(kind, body):
    return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

png = (b"\x89PNG\r\n\x1a\n"
       + chunk(b"IHDR", struct.pack(">IIBBBBB", W * scale, H * scale, 8, 2, 0, 0, 0))
       + chunk(b"IDAT", zlib.compress(b"".join(rows), 6)) + chunk(b"IEND", b""))
(root / "captures" / "screen.png").write_bytes(png)

spec = {"scale": 2, "text_px": 13, "out": "crops", "crops": [
    {"name": "single", "capture": "captures/screen.png", "regions": [[40, 40, 300, 200]]},
    {"name": "stacked", "capture": "captures/screen.png",
     "regions": [[40, 40, 300, 200], [40, 300, 300, 200]]},
    {"name": "tall", "capture": "captures/screen.png", "regions": [[600, 40, 260, 900]]},
    {"name": "wide", "capture": "captures/screen.png", "regions": [[40, 720, 840, 120]]},
    {"name": "outside", "capture": "captures/screen.png", "regions": [[800, 40, 200, 100]]},
    {"name": "missing", "capture": "captures/nope.png", "regions": [[0, 0, 100, 100]]},
]}
(root / "screens.json").write_text(json.dumps(spec, indent=2))
EOF

out=$("$py" "$script" "$tmp/screens.json" 2>&1); rc=$?
crops="$tmp/crops"
has() { printf '%s\n' "$out" | grep -qF -- "$1"; }

if [ "$rc" -eq 1 ] && has "4 of 6 crop(s) written"; then
  report 0 "the run writes the four good crops and exits 1 for the two bad ones"
else
  report 1 "expected exit 1 and four of six crops written (exit $rc)"
  printf '%s\n' "$out" | sed 's/^/      | /'
fi

size() { "$py" "$pngread" summary "$crops/$1.png" 2>/dev/null | cut -f2,3 | tr '\t' x; }
size_of() { "$py" "$pngread" summary "$1" 2>/dev/null | cut -f2,3 | tr '\t' x; }
pixel() { "$py" "$pngread" pixel "$crops/$1.png" "$2" "$3" 2>/dev/null; }

# single: a 300x200 region centred on a 600x248 canvas, so at scale 2 its left
# edge is pixel 300; the frame is the CSS pixel outside it, pixels 298 and 299.
if [ "$(size single)" = 1200x496 ] \
  && [ "$(pixel single 600 248)" = "#2f5fa0" ] && [ "$(pixel single 300 248)" = "#2f5fa0" ] \
  && [ "$(pixel single 298 248)" = "#d1d5db" ] && [ "$(pixel single 290 248)" = "#f3f4f6" ]; then
  report 0 "crop: on a 600px canvas, panel colour to its edge, then the frame, then canvas"
else
  report 1 "crop: expected 1200x496 with blue to pixel 300, frame at 298, canvas at 290"
  printf '      | size %s; centre %s, edge %s, frame %s, canvas %s\n' "$(size single)" \
    "$(pixel single 600 248)" "$(pixel single 300 248)" "$(pixel single 298 248)" "$(pixel single 290 248)"
fi

if [ "$(size stacked)" = 1200x944 ] \
  && [ "$(pixel stacked 600 248)" = "#2f5fa0" ] && [ "$(pixel stacked 600 696)" = "#2e7d32" ]; then
  report 0 "stacked: two regions on one 600x472 canvas, each where it belongs"
else
  report 1 "stacked: expected 1200x944, blue at y 248 and green at y 696"
  printf '      | size %s; first %s, second %s\n' "$(size stacked)" \
    "$(pixel stacked 600 248)" "$(pixel stacked 600 696)"
fi

# tall: 900 + 48 = 948 high, so the canvas widens to ceil(948 / 1.15) = 825.
if [ "$(size tall)" = 1650x1896 ] && [ "$(pixel tall 825 948)" = "#c08a1e" ] \
  && has "tall: 825x948 CSS px canvas"; then
  report 0 "tall: the canvas widens to 825px, keeping it within 1.15 times as tall as wide"
else
  report 1 "tall: expected an 825x948 canvas (1650x1896 pixels), amber at its centre"
  printf '      | size %s; centre %s\n' "$(size tall)" "$(pixel tall 825 948)"
fi

if [ "$(size wide)" = 1776x336 ] && has "wide: 888x168 CSS px canvas, prints at wide, 7.0in"; then
  report 0 "wide: an 888x168 canvas takes the wide measure"
else
  report 1 "wide: expected an 888x168 canvas reported at the wide measure"
  printf '%s\n' "$out" | grep -E '^(ok|WARN)  wide' | sed 's/^/      | /'
fi

if has "single: 600x248 CSS px canvas, prints at 6.0in: 13px text at 9.4pt, 200 DPI" \
  && has "WARN  tall: the product's text prints at 6.8pt" \
  && has "WARN  wide: the product's text prints at 7.4pt" \
  && [ "$(printf '%s\n' "$out" | grep -c '^WARN')" = 2 ]; then
  report 0 "print size: 9.4pt at 600px, and a WARN for each crop under 8pt"
else
  report 1 "print size: expected 9.4pt for single and WARNs for tall and wide only"
  printf '%s\n' "$out" | grep -E '^(ok|WARN)' | sed 's/^/      | /'
fi

if has "FAIL  outside: region [800, 40, 200, 100] runs past the capture, which is 900x1000 CSS px at scale 2" \
  && has "FAIL  missing: capture captures/nope.png is not on disk" \
  && [ ! -e "$crops/outside.png" ] && [ ! -e "$crops/missing.png" ]; then
  report 0 "refusals: a region past the edge and a missing capture each fail, naming the crop"
else
  report 1 "refusals: expected FAIL lines for outside and missing, and no file for either"
  printf '%s\n' "$out" | grep -E '^FAIL' | sed 's/^/      | /'
fi

# A second spec writing into the captures' own folder: a crop named after its
# capture would replace it, and two crops sharing a name would replace each
# other.
cp "$tmp/captures/screen.png" "$tmp/captures/before.png"
cat > "$tmp/captures/same-folder.json" <<'JSON'
{"crops": [
  {"name": "screen", "capture": "screen.png", "regions": [[40, 40, 300, 200]]},
  {"name": "SCREEN", "capture": "screen.png", "regions": [[40, 40, 300, 200]]},
  {"name": "dup", "capture": "screen.png", "regions": [[40, 40, 300, 200]]},
  {"name": "Dup", "capture": "screen.png", "regions": [[40, 300, 300, 200]]}
]}
JSON
out=$("$py" "$script" "$tmp/captures/same-folder.json" 2>&1); rc=$?
if [ "$rc" -eq 1 ] \
  && has "FAIL  screen: screen.png would be written over a capture the spec names" \
  && has "FAIL  SCREEN: SCREEN.png would be written over a capture the spec names" \
  && has "FAIL  Dup: an earlier crop in this spec is already named Dup, ignoring case" \
  && cmp -s "$tmp/captures/screen.png" "$tmp/captures/before.png" \
  && [ "$(size_of "$tmp/captures/dup.png")" = 1200x496 ]; then
  report 0 "overwrites: no crop replaces its capture or an earlier crop, in any case, and the capture is untouched"
else
  report 1 "overwrites: expected three refusals, an untouched capture and one dup.png (exit $rc)"
  printf '%s\n' "$out" | grep -E '^(ok|FAIL)' | sed 's/^/      | /'
fi

exit "$fails"
