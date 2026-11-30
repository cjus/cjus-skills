#!/usr/bin/env bash
#
# Hold the layout templates under references/patterns/ to the rules
# references/figure-patterns.md sets for them. A template is copied into books
# as it stands, so a defect in one is a defect in every figure drawn from it.
#
# What is checked, and against what:
#
#   catalog        every patterns/<name>.svg the catalog names exists, and every
#                  template on disk is named in the catalog
#   scaffolding    each template has a 720-wide viewBox, role="img",
#                  aria-labelledby naming its own <title> and <desc>, and a
#                  white background rect
#   type           no font size under 14px, the catalog's own floor
#   arrowheads     every marker is sized in user space, so a 2px stroke does
#                  not double its head; and every arrow's last segment is at
#                  least 20px, so the 10px head has shaft behind it rather than
#                  landing on a label
#   bind           all ten bind as figures in one chapter, and the binder's own
#                  legibility check finds none below 8pt
#   render         render-figures.py renders all ten and finds no arrowhead
#                  landing on text in any of them
#
# The static checks need only python3. The bind needs the binder's venv: with
# none this prints skip for it and exits 0, and --strict in the suite (implied
# by $CI) turns that skip into a failure.
#
# Usage: ./run.sh          (from anywhere; paths are resolved from the script)
# Exits 0 when every assertion holds, 1 otherwise.

set -uo pipefail
export LC_ALL=C

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
refs="$here/../../references"
binder="$here/../../scripts/build-book.py"
renderer="$here/../../scripts/render-figures.py"

fails=0
report() {
  if [ "$1" -eq 0 ]; then echo "ok    $2"; else echo "FAIL  $2"; fails=1; fi
}

# --- static checks -------------------------------------------------------------
static=$(python3 - "$refs" <<'EOF'
import re, sys
from pathlib import Path

refs = Path(sys.argv[1])
named = set(re.findall(r"`patterns/([a-z0-9-]+\.svg)`",
                       (refs / "figure-patterns.md").read_text(encoding="utf-8")))
on_disk = {p.name for p in (refs / "patterns").glob("*.svg")}

def line(check, problems):
    print(f"{check}\t{len(problems)}\t" + "; ".join(problems))

line("catalog", [f"named but missing: {n}" for n in sorted(named - on_disk)]
     + [f"on disk but not in the catalog: {n}" for n in sorted(on_disk - named)]
     + (["fewer than ten layouts"] if len(on_disk) < 10 else []))

scaff, small, marks, short = [], [], [], []
for name in sorted(on_disk):
    svg = (refs / "patterns" / name).read_text(encoding="utf-8")
    m = re.search(r'aria-labelledby="(\S+) (\S+)"', svg)
    if not re.search(r'viewBox="0 0 720 \d+"', svg):
        scaff.append(f"{name}: viewBox is not 720 wide")
    if 'role="img"' not in svg:
        scaff.append(f"{name}: no role=img")
    if not m or f'<title id="{m.group(1)}">' not in svg or f'<desc id="{m.group(2)}">' not in svg:
        scaff.append(f"{name}: aria-labelledby does not name its title and desc")
    if not re.search(r'<rect width="720" height="\d+" fill="#FFFFFF"/>', svg):
        scaff.append(f"{name}: no white background rect")
    for px in re.findall(r'font(?:-size)?\s*:[^;{}"]*?([\d.]+)px', svg):
        if float(px) < 14:
            small.append(f"{name}: {px}px")
    for mk in re.findall(r"<marker\b[^>]*>", svg):
        if 'markerUnits="userSpaceOnUse"' not in mk:
            marks.append(f"{name}: a marker scales with the stroke")
    # The last segment of every path that ends in an arrowhead.
    for d in re.findall(r'<path d="([^"]+)"[^>]*marker-end=', svg):
        x = y = px_ = py_ = 0.0
        for cmd, args in re.findall(r"([MHVL])\s*([-\d.,\s]+)", d):
            nums = [float(v) for v in re.split(r"[\s,]+", args.strip()) if v]
            px_, py_ = x, y
            if cmd in "ML":
                x, y = nums[-2], nums[-1]
            elif cmd == "H":
                x = nums[-1]
            else:
                y = nums[-1]
        seg = abs(x - px_) + abs(y - py_)
        if seg < 20:
            short.append(f"{name}: {d} ends in a {seg:g}px segment")

line("scaffolding", scaff)
line("type", small)
line("markers", marks)
line("shafts", short)
print(f"count\t{len(on_disk)}\t")
EOF
)
check() {  # <check name> <message when it holds>
  local row n detail
  row=$(printf '%s\n' "$static" | awk -F'\t' -v k="$1" '$1 == k')
  n=$(printf '%s' "$row" | cut -f2)
  detail=$(printf '%s' "$row" | cut -f3)
  if [ -n "$row" ] && [ "$n" = 0 ]; then
    report 0 "$2"
  else
    report 1 "$2"
    printf '%s\n' "${detail:-the static check did not run}" | tr ';' '\n' | sed 's/^ */      | /'
  fi
}
check catalog "catalog: every template it names exists, and it names every template"
check scaffolding "scaffolding: 720-wide viewBox, role, title, desc and white ground in each"
check type "type: no template writes a size under 14px"
check markers "arrowheads: every marker is sized in user space"
check shafts "arrowheads: every arrow ends in a segment of at least 20px"
count=$(printf '%s\n' "$static" | awk -F'\t' '$1 == "count" {print $2}')

# --- bind ------------------------------------------------------------------------
py="${XDG_CACHE_HOME:-$HOME/.cache}/bookcraft/venv/bin/python"
if [ ! -x "$py" ]; then
  echo "skip  no binder venv at $py; run scripts/install.sh to bind"
  exit "$fails"
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
book="$tmp/book"
mkdir -p "$book/diagrams"
cp "$refs"/patterns/*.svg "$book/diagrams/"
{
  printf '# The layouts\n\nEach template, placed as a figure.\n\n'
  for f in "$book"/diagrams/*.svg; do
    printf 'The next figure is %s.\n\n![](diagrams/%s)\n\n' "$(basename "$f" .svg)" "$(basename "$f")"
  done
} > "$book/01-layouts.md"

out=$("$py" "$binder" "Patterns" "$book" --out "$tmp/out/patterns.pdf" --no-index 2>&1); rc=$?
if [ "$rc" -ne 0 ]; then
  report 1 "bind: the ten templates bind (exit $rc)"
  printf '%s\n' "$out" | tail -5 | sed 's/^/      | /'
  exit 1
fi
if printf '%s\n' "$out" | grep -q "^figures: $count,"; then
  report 0 "bind: all $count templates bind as numbered figures"
else
  report 1 "bind: expected 'figures: $count' in the report"
  printf '%s\n' "$out" | grep -E '^figures' | sed 's/^/      | /'
fi
if printf '%s\n' "$out" | grep -q 'need their type scaled up'; then
  report 1 "bind: the binder's legibility check finds no template under 8pt"
  printf '%s\n' "$out" | grep -A10 'need their type scaled up' | sed 's/^/      | /'
else
  report 0 "bind: the binder's legibility check finds no template under 8pt"
fi

out=$("$py" "$renderer" "$refs"/patterns/*.svg --out "$tmp/png" 2>&1); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "^$count of $count figure(s) rendered .*; 0 arrowhead(s) on text$"; then
  report 0 "render: all $count render, and no arrowhead lands on text"
else
  report 1 "render: every template should render with no arrowhead on text (exit $rc)"
  printf '%s\n' "$out" | grep -E '^(FAIL|WARN)|rendered' | sed 's/^/      | /'
fi

exit "$fails"
