#!/usr/bin/env bash
#
# Bind figures the height cap decides, and assert that the legibility check
# reports the type size each one prints at, and that the PDF agrees.
#
# A figure is capped at 6.9in high (6.4in when wide) and drawn at its own
# aspect inside the cap, so a tall one prints narrower than the 6.0in column
# and its type shrinks with it. svg_legibility used to measure every figure at
# the column, so a tall figure could pass the 8pt floor and print under it with
# no warning from the bind.
#
# What is checked, and against what:
#
#   tall, referenced   a 300x600 SVG with 8px labels: 11.5pt at the column,
#                      6.6pt under the cap. Reported at 6.6pt, held to 6.9in
#   tall, inline       the same shape in an svg fence with 7px labels: 5.8pt,
#                      held to 6.9in. The cap reaches an inline <svg> as it
#                      reaches an <img>, and the check follows both
#   tall, clear        the same shape with 12px labels: 9.9pt under the cap,
#                      so it passes and is not reported
#   wide               a 1040x400 SVG with 16px labels. Wide at 2.6:1, it stands
#                      2.7in high across 7.0in, well under its 6.4in cap, so it
#                      is measured at the full 7.0in: 7.8pt, with no cap noted.
#                      The wide cap cannot bite while WIDE_ASPECT is 2.6; this
#                      shows the capped measure leaves a wide figure alone
#   slide              a tall slide with 12px labels. A slide has no height cap,
#                      so it prints at 10.7pt in its 62% column and is not
#                      reported; measured as if capped it would read 6.2pt
#   print              each label's size in the PDF, read from its text matrix,
#                      is the size reported, within 0.05pt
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

pdf="$tmp/out/height-cap.pdf"
out=$("$py" "$binder" "Height Cap" "$tmp/book" --out "$pdf" --no-index 2>&1); rc=$?
if [ "$rc" -ne 0 ]; then
  report 1 "the book binds (exit $rc)"
  printf '%s\n' "$out" | sed 's/^/      | /'
  exit 1
fi
report 0 "the book binds"

# expect <description> <fixed string the bind output must carry>
expect() {
  if printf '%s\n' "$out" | grep -qF -- "$2"; then
    report 0 "$1"
  else
    report 1 "$1"
    printf '      | missing: %s\n' "$2"
    printf '%s\n' "$out" | grep -E 'Figure|Slide|figure\(s\)|slide\(s\)' | sed 's/^/      | /'
  fi
}
# absent <description> <fixed string the bind output must NOT carry>
absent() {
  if printf '%s\n' "$out" | grep -qF -- "$2"; then
    report 1 "$1"
    printf '%s\n' "$out" | grep -F -- "$2" | sed 's/^/      | /'
  else
    report 0 "$1"
  fi
}

expect "tall, referenced: reported at 6.6pt, held to the 6.9in cap" \
  "smallest label 6.6pt (viewBox 300 wide, held to 6.9in high) - A tall figure whose labels the cap shrinks"
expect "tall, inline: reported at 5.8pt, held to the 6.9in cap" \
  "smallest label 5.8pt (viewBox 300 wide, held to 6.9in high) - An inline tall figure the cap shrinks"
absent "tall, clear: 9.9pt under the cap, so not reported" \
  "A tall figure whose labels survive the cap"
expect "wide: measured at the full 7.0in, 7.8pt, with no cap noted" \
  "smallest label 7.8pt (viewBox 1040 wide) - A wide figure at the full bleed"
expect "count: exactly three figures reported" \
  "3 figure(s) will print text below 8pt"
absent "slide: no height cap, so its 10.7pt labels are not reported" \
  "slide(s) print text below"

# Each label's printed size, read from the PDF: the font size scaled by the
# text matrix and the transformation in force where it is drawn.
sizes=$("$py" - "$pdf" <<'PY'
import sys
from pypdf import PdfReader

r = PdfReader(sys.argv[1])
for page in r.pages:
    def visit(text, cm, tm, font, size):
        name = text.strip()
        if not name.endswith("Label"):
            return
        c = tm[2] * cm[0] + tm[3] * cm[2]
        d = tm[2] * cm[1] + tm[3] * cm[3]
        print(f"{name}\t{size * (c * c + d * d) ** .5:.2f}")
    page.extract_text(visitor_text=visit)
PY
)
# printed <label> <points> : the label prints within 0.05pt of that size
printed() {
  local got
  got=$(printf '%s\n' "$sizes" | awk -F'\t' -v k="$1" '$1 == k {print $2; exit}')
  if [ -n "$got" ] && awk -v g="$got" -v w="$2" 'BEGIN { d = g - w; if (d < 0) d = -d; exit !(d < 0.05) }'; then
    report 0 "print: $1 prints at ${got}pt, the ${2}pt the check reports"
  else
    report 1 "print: $1 should print at ${2}pt"
    printf '      | got: %s\n' "${got:-(not found)}"
  fi
}
printed TallCrampedLabel 6.62
printed InlineCrampedLabel 5.80
printed TallClearLabel 9.94
printed WideLabel 7.75
printed TallSlideLabel 10.71

exit "$fails"
