# makebook: set the "In short" section apart from the chapter's opening paragraph

## Overview

`/bookcraft:makebook` used to print a chapter's `## In short` summary as an ordinary H2 followed by ordinary paragraphs, with nothing marking where the summary ended. A chapter's opening paragraph has no heading of its own under `guide` and `narration`, and often under `primer`. So the bind printed that paragraph straight after the summary, under the same heading, and a reader took it for the summary's second paragraph. Every book declaring `overview` was exposed, and the markdown passed every check because nothing in it was wrong.

The binder now prints the section as a block of its own, ruled off above and below, in the PDF and the EPUB and in both editions. The block ends exactly where `check-book.sh` ends the section, because the two tools now read that end from one definition in `scripts/book_model.py`. Existing books are fixed by a rebind, and no chapter needs editing. Where the section's end falls where the markdown has no block boundary, the binder warns and binds the chapter exactly as before rather than splitting text.

## Key changes

- **`plugins/bookcraft/scripts/book_model.py`.** New `overview_span`, `overview_of`, `profile_of` and `body_offset` functions, and an `overview` record on each chapter-kind file.
  - They are a straight port of the awk in `check-book.sh`, quirks kept: the presence test ignores fences, and the handbook end treats any comment line as a mark. Lines split on `\n` only, and whitespace is ASCII only.
  - `--tsv` emits a new `overview <name> <start> <end> <how>` row straight after the file's row.
- **`plugins/bookcraft/skills/createbook/scripts/check-book.sh`.** Reads the section's range from that row instead of computing it, and shifts it from file lines to body lines. It still works out what its diagnostics need to explain why a heading isn't the section, but no longer decides the range itself.
- **`plugins/bookcraft/skills/makebook/scripts/build-book.py`.**
  - `load_chapters` reads each file as bytes and prepares it twice through the new `prepare_chapter`: once as written, and once with a placeholder paragraph at each end of the model's range (`mark_in_short`).
  - `wrap_in_short` swaps the placeholders for `<section class="in-short">` and `</section>`. It keeps the block only when removing those two tags gives exactly the unmarked render; otherwise the bind warns and uses the unmarked render.
  - New `.in-short` rules in both the PDF and the EPUB stylesheets.
- **`plugins/bookcraft/skills/makebook/fixtures/in-short/`.** New fixture (`run.sh`, 107 checks) plus three small books:
  - `marked/`: untagged narration, so the section ends on a provenance mark.
  - `no-boundary/` and `no-boundary-primer/`: five chapters whose section ends where markdown has no block boundary.
- **`plugins/bookcraft/skills/makebook/fixtures/bind/run.sh`.** One check on the EPUB a real bind writes.
- **`.github/workflows/fixtures.yml`.** The `checkers` job, which runs without the binder venv, allows `makebook/in-short/run.sh` to skip, as it already allows the other binder fixtures.
- **`plugins/bookcraft/skills/makebook/SKILL.md`.** New section, `§ The chapter summary`.
- **`plugins/bookcraft/.claude-plugin/plugin.json`.** Version 1.23.0 to 1.23.1.

## Code examples

The end of the section, now written once (`plugins/bookcraft/scripts/book_model.py`), here for the handbook profiles:

```python
pstart = 0
for n in range(start + 1, len(body) + 1):
    line = body[n - 1]
    if _H2.match(line):
        return {"start": start, "end": n, "how": "heading"}
    if _TAG.match(line):
        return {"start": start, "end": n, "how": "tag"}
    if _COMMENT.match(line):
        if pstart:
            return {"start": start, "end": pstart, "how": "mark"}
        continue
    if _BLANK.fullmatch(line):
        pstart = 0
        continue
    if not pstart:
        pstart = n
return {"start": start, "end": 0, "how": "eof"}
```

The guard that keeps the block from changing anything it holds (`plugins/bookcraft/skills/makebook/scripts/build-book.py`):

```python
html = md.renderer.render(tokens, md.options, {})
i = html.index(IN_SHORT_TAGS[0])
j = html.index(IN_SHORT_TAGS[1], i)
return (html[:i] + html[i + len(IN_SHORT_TAGS[0]):j]
        + html[j + len(IN_SHORT_TAGS[1]):]) == plain_html
```

The EPUB rule (`EPUB_CSS`). The borders take no colour, so they follow the text colour in a reader's night mode:

```css
.in-short {
  margin: 1.2em 0 1.4em; padding: 0.1em 0 0.6em;
  border-top: 1px solid; border-bottom: 1px solid; page-break-inside: avoid;
}
.in-short h2 { margin-top: 0.5em; }
.in-short p, .in-short + p { text-indent: 0; }
```

## Plan alignment

- **Phase 1, as planned.** The end-finding moved into `book_model.py`, and `check-book.sh` reads it from there.
  - Parity, before the switch: on 84 chapters (every fixture book plus 45 synthetic edge cases), the model's start and end matched an instrumented copy of the pre-change checker.
  - Parity, after the switch: the old and new checkers give identical output (stdout, stderr and exit code) on all 27 folders.
  - The review fuzzed main's awk against `overview_of` on 3,000 more cases under Python 3.9, with no difference.
- **Phase 2, as planned, with one addition.** The block is drawn in the PDF and the EPUB, both editions, with the end found before marks are stripped. The open question on styling was settled by the operator: rules above and below plus spacing, in the text colour, with no tint.
  - The addition came from the pre-test review: the comparison guard and the warning fallback. A placeholder dropped at a line where markdown has no block boundary split a paragraph or a list, or printed as text, in chapters that `main` binds correctly.
- **Phase 3, as planned.** Fixtures cover guide, narration and primer, each with a chapter whose opening has no heading, and a primer chapter that opens on a heading. Each acceptance criterion maps to a check in `in-short/run.sh`:
  - the summary is set apart, in both editions;
  - the reading edition shows the same boundary with the tags off;
  - the binder ends the section where `check-book.sh` does;
  - a chapter that opens on a heading binds as before, apart from the block.
- **One deviation to know about.** A `guide` or `narration` book with neither tags nor marks has no exact end. Its block runs on to the first part heading and takes in the opening paragraph, exactly as the checker's range does. The ticket asked for the binder to match the checker, and the checker already reports those chapters. The new docs say declaring `"tags"` fixes it.

## Testing

**By hand.** Bind one of the fixture books and look at a chapter opening, for example:

```
bookcraft-python plugins/bookcraft/skills/makebook/scripts/build-book.py "Guide" plugins/bookcraft/skills/createbook/fixtures/guide --out /tmp/guide.pdf --no-reading-edition
```

The "In short" heading and summary should sit between two rules, with the `[1-1]` opening paragraph below the lower one. Bind again without `--no-reading-edition`: the boundary is the same, with the tag gone. In the EPUB, `EPUB/chap_001.xhtml` should carry `<section class="in-short">`, closing right before the opening paragraph. A local bind needs Playwright's Chromium in the binder venv.

**Automated.**

- **`makebook/fixtures/in-short/run.sh` (new, 107 checks).** It runs four books through `load_chapters` in both editions and checks:
  - exactly the expected chapters carry one block;
  - the chapter's opening follows the block, with the tag off in the reading edition;
  - removing the block's two tags gives exactly the render with no section;
  - no placeholder reaches the page, the term harvest or the fence list;
  - the blocks' words equal `check-book.sh`'s `overview:` figure, which the checker counts independently from the markdown;
  - all five no-boundary chapters warn and bind unchanged;
  - both stylesheets carry the rules.
- **Mutation-tested:**
  - a block that runs to the chapter's end, or ends one line late, fails 23 checks;
  - the pre-change binder fails 29;
  - removing the comparison guard fails the list, tag and hash chapters;
  - removing one EPUB rule fails 1.
- **`makebook/fixtures/bind/run.sh`.** A real bind's EPUB carries the block, closing before `[1-1]`, and its stylesheet rules it off.
- **Full suite.** `test-fixtures.sh` passed 35 locally on 2026-12-01. On 2026-12-05 the eight Playwright fixtures could not run locally (the venv's Playwright wants a Chromium build the cache no longer has), so the bind is covered by CI's `fixtures` jobs. The CI `checkers` job was mirrored locally under system Python 3.9 with no venv: 25 passed, 0 failed.

**Edge cases considered.**

- **Every way the section can end:** under the handbook profiles at a tag, a mark, a part heading or the end of the file; under primer at a blank line, a heading, a mark, a fence or the end of the file.
- **File shapes:** CRLF files, a chapter with no H1, a mark above the H1, a heading that is not the first H2, indented headings, an empty section.
- **The five no-boundary cases:**
  - a fence holding a line that reads as a heading;
  - a loose list item continued before its mark;
  - a tag on the line straight after the summary;
  - a summary line that wraps onto a `#`;
  - a raw `<pre>` with a blank line.

## Impact assessment

20 files changed before this close's own artifacts: 927 lines added and 112 removed. About 300 of the added lines are the fixture script and its books, and about 190 are this branch's plan folder.

- **Dependencies:** none added. `book_model.py` stays standard library and Python 3.9.
- **Interfaces:**
  - `check-book.sh` reads one new TSV row type.
  - `load_chapters` keeps its signature.
  - Each chapter record from `book_model.read` gains an `overview` key.
- **Breaking changes:** none. The checker's output is unchanged on every fixture. In the binder, a chapter's HTML changes only by the block's two tags, and only when that changes nothing else.

## Deferred work

Nothing was parked under `## Deferred` in `PLAN.md`. The review raised three items that were not taken on:

- No check reads the PDF itself; the PDF is covered through its stylesheet and the HTML it shares with the EPUB.
- A chapter that isn't UTF-8 gets no section range, but such a file already fails the check.
- The checker's loose stop rules (a primer section stops on any line starting with `#`, and a handbook section on an indented `## ` or a tag at a line start) were ported on purpose to keep parity. On the checker side they only lower the overview figure, and the binder now refuses the block wherever one of them lands mid-block.
