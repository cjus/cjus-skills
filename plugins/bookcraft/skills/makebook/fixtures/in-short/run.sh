#!/usr/bin/env bash
#
# The chapter's "## In short" summary, set apart as a block of its own (#145),
# tested through load_chapters without a bind.
#
# Before #145 the summary bound as an ordinary H2 and ordinary paragraphs, and
# a chapter's opening paragraph, which under guide and narration has no heading
# of its own, printed as the summary's second paragraph. The binder now wraps
# the section in <section class="in-short">, ending it where check-book.sh ends
# it, because both ask the book model (scripts/book_model.py:overview_span).
#
# Four books, one per way the section ends:
#
#   createbook/fixtures/guide            guide, tagged: ends at the first tag
#   createbook/fixtures/overview         narration, tagged: the same
#   createbook/fixtures/primer-overview  primer: ends after its one paragraph,
#                                        and chapter 2 opens on a heading
#   marked/                              narration, untagged: ends at the
#                                        first paragraph a provenance mark
#                                        follows
#
# For each, in the default edition and the reading edition:
#
#   - exactly the chapters with the section carry one block, opening on the
#     "In short" heading (the guide's appendix has none)
#   - what follows the block is the chapter's opening: its first paragraph, tag
#     and all in the default edition and with the tag off in the reading
#     edition, or the heading a primer opened on
#   - taking the block's two tags away leaves exactly what the binder renders
#     with no section at all, so a chapter that opens on a heading binds as it
#     did before, apart from the block
#   - neither placeholder reaches the page, the term harvest or the fence list
#   - nothing is warned
#
# And per book, the words inside the blocks equal check-book.sh's "overview:"
# figure. The two are counted apart, the checker from the markdown and this
# from the binder's HTML, so a block that swallowed an opening paragraph, or
# stopped short of the summary's last line, shows up as a different number.
#
# no-boundary/ and no-boundary-primer/ hold the cases where the section's end
# is a line the checker stops on but markdown has no block boundary at: a
# fenced block holding a line that reads as a part heading, a loose list item
# whose continuation a mark follows, a tag on the line right after the summary,
# a summary line wrapping onto a "#", and a raw <pre> with a blank line in it.
# A placeholder there would split a paragraph or a list, or print as text. For
# each chapter the bind warns and names it, sets nothing apart, and prints
# exactly what it prints for the chapter with no section at all.
#
# Both stylesheets, the PDF's and the EPUB's, have to carry the block's rules,
# or the block is markup nobody sees. bind/ checks the EPUB a real bind writes.
#
# Importing the binder pulls in Playwright and ebooklib, so this runs under the
# venv install.sh builds. Without it this prints skip and exits 0, and --strict
# (implied by $CI) turns that skip into a failure.
#
# Usage: ./run.sh          (from anywhere; paths are resolved from the script)
# Exits 0 when every assertion holds, 1 otherwise.

set -uo pipefail
export LC_ALL=C

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
binder="$here/../../scripts/build-book.py"
check="$here/../../../createbook/scripts/check-book.sh"
fx="$here/../../../createbook/fixtures"

py="${XDG_CACHE_HOME:-$HOME/.cache}/bookcraft/venv/bin/python"
if [ ! -x "$py" ]; then
  echo "skip  no binder venv at $py; run scripts/install.sh to bind"
  exit 0
fi

# <folder>=<check-book.sh's overview figure> for each book. A checker that
# fails, or prints no figure, stops the run: the comparison needs both sides.
specs=()
for d in "$fx/guide" "$fx/overview" "$fx/primer-overview" "$here/marked"; do
  out=$("$check" "$d" 2>&1); rc=$?
  words=$(printf '%s\n' "$out" | grep -oE 'overview: [0-9]+' | head -n 1 | cut -d' ' -f2)
  if [ "$rc" -ne 0 ] || [ -z "$words" ]; then
    echo "FAIL  check-book.sh exits $rc on $(basename "$d") or prints no overview figure"
    printf '%s\n' "$out" | tail -n 5 | sed 's/^/      | /'
    exit 1
  fi
  specs+=("$d=$words")
done

"$py" - "$binder" "$here/no-boundary" "$here/no-boundary-primer" "${specs[@]}" <<'PYEOF'
import contextlib, copy, html, importlib.util, io, re, sys
from pathlib import Path

spec = importlib.util.spec_from_file_location("build_book", sys.argv[1])
bb = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bb)
model = bb.book_model

OPEN = '<section class="in-short">\n'
CLOSE = "</section>\n"
SENTINEL = "BOOKCRAFT-IN-SHORT"
TAG = re.compile(r"^<p>\[A?\d+-\d+[a-z]?\] ")

# What each chapter's opening starts with, after the block, in the default
# edition. The reading edition expects the same with the tag taken off.
AFTER = {
    "guide": {"1": "<p>[1-1] A set of prose rules",
              "2": "<p>[2-1] A script can find a literal string"},
    "overview": {"1": "<p>[1-1] A chapter opens with its title",
                 "2": "<p>[2-1] The line above names two things"},
    "primer-overview": {"1": "<p>The opening move comes next",
                        "2": "<h2>A section that opens the chapter</h2>",
                        "3": "<pre><code>status: PASSED"},
    "marked": {"1": "<p>The opening paragraph has no heading of its own"},
}

fails = 0


def report(ok, label, detail=""):
    global fails
    print(f"{'ok   ' if ok else 'FAIL '} {label}")
    if not ok:
        fails = 1
        for line in str(detail).splitlines():
            print(f"      | {line}")


def bind(src, book, reading):
    """load_chapters, with what it warned."""
    err = io.StringIO()
    with contextlib.redirect_stderr(err):
        chapters = bb.load_chapters(src, book, reading=reading)
    return chapters, err.getvalue()


def without_overview(book):
    plain = copy.deepcopy(book)
    for rec in model.chapters(plain):
        rec["overview"] = None
    return plain


def unwrap(body):
    """The body with the block's two tags taken away, and nothing else."""
    i = body.find(OPEN)
    if i < 0:
        return body
    j = body.index(CLOSE, i)
    return body[:i] + body[i + len(OPEN):j] + body[j + len(CLOSE):]


for arg in sys.argv[4:]:
    folder, words = arg.rsplit("=", 1)
    src = Path(folder)
    name = src.name
    book = model.read(src)
    want = AFTER[name]
    for reading in (False, True):
        ed = "reading" if reading else "default"
        chapters, warned = bind(src, book, reading)
        before, _ = bind(src, without_overview(book), reading)
        report(not warned, f"{name}, {ed}: nothing is warned", warned)
        have = {c["unit"] for c in chapters if OPEN in c["body_html"]}
        report(have == set(want),
               f"{name}, {ed}: the block is in chapters {sorted(want)} and no other",
               f"found in {sorted(have)}")
        block_words = 0
        for ch, old in zip(chapters, before):
            body, unit = ch["body_html"], ch["unit"]
            leaked = [k for k in ("body_html", "plain") if SENTINEL in ch[k]]
            leaked += ["fenced"] if any(SENTINEL in ln for ln in ch["fenced"]) else []
            report(not leaked, f"{name} {unit}, {ed}: no placeholder reaches the book",
                   f"found in {leaked}")
            report(unwrap(body) == old["body_html"],
                   f"{name} {unit}, {ed}: only the block is new; the rest binds as before")
            if unit not in want:
                continue
            report(body.count(OPEN) == 1 and body.split(OPEN, 1)[1].startswith("<h2>In short</h2>"),
                   f"{name} {unit}, {ed}: one block, opening on the \"In short\" heading")
            if OPEN not in body:
                continue
            i = body.index(OPEN)
            j = body.index(CLOSE, i)
            after = body[j + len(CLOSE):]
            expect = TAG.sub("<p>", want[unit]) if reading else want[unit]
            report(after.startswith(expect),
                   f"{name} {unit}, {ed}: the chapter's opening follows the block",
                   f"want: {expect!r}\ngot:  {after[:len(expect) + 20]!r}")
            inner = body[i + len(OPEN):j].replace("<h2>In short</h2>", "", 1)
            block_words += len(html.unescape(re.sub(r"<[^>]+>", " ", inner)).split())
        if not reading:
            report(block_words == int(words),
                   f"{name}: the blocks hold the {words} words check-book.sh counts as the section",
                   f"the binder's blocks hold {block_words}")

# Sections whose end is no block boundary: no block, a warning naming the
# chapter, and the chapter exactly as it binds with no section.
for folder in sys.argv[2:4]:
    src = Path(folder)
    book = model.read(src)
    recs = model.chapters(book)
    report(len(recs) > 0 and all(r["overview"] for r in recs),
           f"{src.name}: every chapter has a section for the bind to refuse")
    chapters, warned = bind(src, book, False)
    before, _ = bind(src, without_overview(book), False)
    for rec, ch, old in zip(recs, chapters, before):
        body, name = ch["body_html"], rec["name"]
        report(f"warning: {name}: the \"In short\" section could not be set apart" in warned,
               f"{name}: the bind warns that the section could not be set apart", warned)
        report(OPEN not in body and SENTINEL not in body,
               f"{name}: nothing is set apart and no placeholder reaches the page")
        report(body == old["body_html"],
               f"{name}: the chapter binds exactly as it would with no section",
               f"got:\n{body}\nwant:\n{old['body_html']}")

css_pdf = Path(sys.argv[1]).read_text(encoding="utf-8")
report(re.search(r"\.chapter \.in-short \{[^}]*border-top[^}]*border-bottom", css_pdf)
       is not None, "the PDF stylesheet rules the block off above and below")
report(re.search(r"\.in-short \{[^}]*border-top[^}]*border-bottom", bb.EPUB_CSS)
       is not None, "the EPUB stylesheet rules the block off above and below")

sys.exit(fails)
PYEOF
