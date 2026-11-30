#!/usr/bin/env bash
#
# Run render-figures.py on book/ and assert what it rendered, and what it left
# alone.
#
# book/ places a referenced figure twice, an inline figure in an svg fence, a
# raw inline figure wide enough to bleed, a figure tall enough to reach the
# height cap, a slide under its slide_figures folder (once plainly and once
# with a leading ./), an image line inside a markdown fence, an svg fence inside
# a longer fence, an image line in an indented code block, and a figure whose
# path stops short of the next box's label while its arrowhead, sized by its
# stroke and set past the path's end by refX="0", lands on it; and one whose
# marker declares its own viewBox, so that refX is in viewBox units and the tip
# sits at the path's end, 4px inside the next box's label.
#
# What is checked, and against what:
#
#   figures        exactly six render, each in colour and in grey: the
#                  referenced figure once although it is placed twice, both
#                  inline figures, the tall one and the two bad arrows; not the
#                  slide either way it is written, and none of the three
#                  examples held in code, which the binder does not place
#                  either, so none of them fails as a missing file
#   width          each prints at its width: 576 CSS px for a column figure,
#                  672 for one wide enough to bleed, and 397 for the tall one,
#                  whose 6.9in cap decides it, at --scale 2
#   grey           every .grey.png has no colour left in it, and the colour
#                  render of the same figure does
#   arrowheads     both bad arrows are reported, each naming the label it lands
#                  on, and nothing else is. Only the head reaches the first
#                  label, so it is reported only if the head is placed from its
#                  marker; the second is reported only if refX is read in its
#                  viewBox's units, since read as markerWidth units it puts
#                  the tip 8px short of the label
#   book folder    nothing is written into it
#   names          case/ holds Clash.svg, clash.svg and Clash.grey.svg, in three
#                  folders. Rendered together they make six distinct PNGs:
#                  clash-2 for the one that differs only by case, since on a
#                  case-insensitive volume its PNGs would replace Clash's, and
#                  Clash.grey-2, since its colour render would be Clash's grey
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
want="01-figures-inline-1.grey.png 01-figures-inline-1.png 01-figures-inline-2.grey.png 01-figures-inline-2.png bad-arrow.grey.png bad-arrow.png good.grey.png good.png tall.grey.png tall.png viewbox-arrow.grey.png viewbox-arrow.png "
if [ "$got" = "$want" ]; then
  report 0 "figures: six render in colour and grey; slides and examples held in code do not"
else
  report 1 "figures: rendered files differ"
  printf '      | want: %s\n      | got:  %s\n' "$want" "$got"
fi

# Width, and colour, read from the PNGs by pngread.py, with nothing but the
# standard library.
pngs=$("$py" "$here/pngread.py" summary "$tmp"/png/*.png | cut -f1,2,4)
width_of() { printf '%s\n' "$pngs" | awk -F'\t' -v n="$1" '$1 == n {print $2}'; }
if [ "$(width_of good.png)" = 1152 ] && [ "$(width_of 01-figures-inline-1.png)" = 1152 ] \
  && [ "$(width_of 01-figures-inline-2.png)" = 1344 ] && [ "$(width_of tall.png)" = 794 ]; then
  report 0 "width: 576 CSS px in the column, 672 for the figure that bleeds, 397 under the height cap"
else
  report 1 "width: expected 1152px for column figures, 1344px for the wide one and 794px for the tall one"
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
want_warns='WARN  viewbox-arrow: an arrowhead lands on the text "Viewbox label"
WARN  bad-arrow: an arrowhead lands on the text "Overrun label"'
if [ "$warns" = "$want_warns" ]; then
  report 0 "arrowheads: both heads on labels are reported, viewBox marker included, and nothing else is"
else
  report 1 "arrowheads: expected exactly two WARNs, for viewbox-arrow and bad-arrow"
  printf '%s\n' "${warns:-(none)}" | sed 's/^/      | /'
fi

after=$(cd "$tmp/book" && find . | sort)
if [ "$before" = "$after" ]; then
  report 0 "book folder: nothing written into it"
else
  report 1 "book folder: files appeared"
  diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | sed 's/^/      | /'
fi

# Three figures whose PNG names would collide: two that differ only by case,
# and one whose name ends the way a grey render's does. Each must keep its own
# pair of PNGs, on a case-insensitive volume as on any other.
out=$("$py" "$script" "$here/case/upper/Clash.svg" "$here/case/lower/clash.svg" \
  "$here/case/grey/Clash.grey.svg" --out "$tmp/case" 2>&1); rc=$?
got=$(cd "$tmp/case" && ls | sort | tr '\n' ' ')
want="Clash.grey-2.grey.png Clash.grey-2.png Clash.grey.png Clash.png clash-2.grey.png clash-2.png "
if [ "$rc" -eq 0 ] && [ "$got" = "$want" ] \
  && ! cmp -s "$tmp/case/Clash.png" "$tmp/case/clash-2.png" \
  && ! cmp -s "$tmp/case/Clash.grey.png" "$tmp/case/Clash.grey-2.png"; then
  report 0 "names: a case-only clash and a .grey clash each get their own PNGs"
else
  report 1 "names: expected six distinct PNGs for three clashing names (exit $rc)"
  printf '      | want: %s\n      | got:  %s\n' "$want" "$got"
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
