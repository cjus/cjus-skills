# makebook: set the "In short" section apart from the chapter's opening paragraph

Start date: 2026-12-01 05:09:04 MST

Make `/bookcraft:makebook` render a chapter's `## In short` summary as a distinct block in the PDF and the EPUB, ending where `check-book.sh` ends it, so an opening paragraph with no heading of its own no longer reads as the summary's second paragraph.

## Changes

- **The section's range now lives in `book_model.py`** (`overview_span`, `overview_of`, `profile_of`). It is a port of `check-book.sh`'s awk with nothing changed, including its quirks: the presence test ignores fences, and under the handbook profiles any comment line counts as a mark. Lines are split on `\n` only and keep a trailing `\r`, and whitespace is ASCII only, as awk's is. The body is cut where the checker cuts it, with trailing newlines dropped, so a section that runs to the end of the file ends at 0 in both.
- **`check-book.sh` reads the range from a new `overview` TSV row**, sent right after its file's row and given in file lines. The checker shifts it into body lines and counts a handbook section that ends on a heading or at the end of the file as a fallback, as before. It still computes `ovw_seen`, `ovw_first_h2` and `ovw_before` itself, but only to explain in its diagnostics why a heading isn't the section.
- **Verified by parity.** The pre-change checker, instrumented, and the model agree on start and end for 84 chapters: every fixture book plus 45 synthetic chapters covering each way a section can end under every profile, CRLF, no H1, a mark above the H1, and a section that is not the first H2. The whole output of the old and new checkers (stdout, stderr and exit code) is identical on all 27 folders. `test-fixtures.sh`: 34 passed. Also runs under `/bin/bash` 3.2.
- **The binder sets the section apart (Phase 2).** `load_chapters` puts a placeholder paragraph at each end of the model's range before anything moves a line, since the range is in file lines and under the handbook profiles the first mark is what ends it. After parsing, `wrap_in_short` swaps the two placeholders for `<section class="in-short">` and `</section>`, working on tokens so it can require both to sit at the top level. If they can't make a block that nests, the bind warns, removes them and scrubs any that landed in a fence. The term harvest and the fence list are read with the placeholders taken out. The file is now read as bytes so the model's line numbers hold, and newlines are then translated as `read_text` did.
- **Styling: rules above and below, in the text colour.** In the PDF that is `.chapter .in-short`, 0.75pt `#1a1a1a`, kept whole on a page. In the EPUB it is `.in-short` with `border: 1px solid` and no colour set, so the rules follow the reader's text colour in night mode, and the summary and the paragraph after it are not indented. A box, a left bar and a tint were all ruled out: the first two are already used for guide callouts and block quotes, and a tint disappears in night mode.
- **A handbook book with neither tags nor marks** still ends at the first part heading, as `check-book.sh` does, so its block takes in the opening paragraph. The checker already reports those chapters, and the makebook docs say so.
- **Fixtures (Phase 3).** `makebook/fixtures/in-short/run.sh` runs four books (guide, narration tagged, primer, and a new untagged narration book `marked/` that ends on a mark) through `load_chapters` in both editions, 93 checks:
  - exactly the expected chapters carry one block;
  - the chapter's opening follows the block, with the tag off in the reading edition;
  - removing the block's two tags gives exactly the old binder output;
  - no placeholder leaks;
  - the blocks' words equal `check-book.sh`'s `overview:` figure, which the checker counts independently from the markdown;
  - `fence-end/` warns and binds unchanged;
  - both stylesheets carry the rules.

  Mutation-tested:
  - the block running to the chapter's end, or ending a line late, fails 23 checks;
  - no block at all fails 29;
  - dropping one EPUB rule fails 1;
  - dropping the top-level check fails none, because the placeholders are always unindented lines after a blank, which nothing can nest. It stays as a safety net.

  `bind/run.sh` gains one check, on the EPUB a real bind writes.
- **Docs and version.** New section `makebook/SKILL.md § The chapter summary`. bookcraft goes to 1.23.1. `test-fixtures.sh`: 35 passed, `--strict` included.
- **Pre-test (2026-12-05).** Draft PR #146 opened. CI passed everywhere except `checkers (macos-latest, python system)`. That job runs without the binder venv and keeps a list of binder fixtures allowed to skip, and the new `in-short` fixture wasn't on it. Added it to `.github/workflows/fixtures.yml`.
- **Review finding fixed: a placeholder could split a paragraph or list, or print as text.** The review approved the branch with one Important finding, and I reproduced all three of its cases: a primer summary wrapping onto a `#`, a raw `<pre>` with a blank line, and a loose list item continued before its mark. `main` binds all three correctly, so this was a regression introduced on this branch.
  - The fix, as the reviewer suggested: `load_chapters` now prepares each chapter twice through the new `prepare_chapter`, once as written and once marked. `wrap_in_short` keeps the block only if removing its two tags gives exactly the unmarked render. Otherwise the bind warns and prints the unmarked render, which is what the binder printed before the block existed.
  - With the plain render as the fallback, the fence scrubbing and the placeholder-stripping regexes went away.
  - The comparison also refuses a fourth case: a tag on the line straight after the summary, which markdown joins into the summary's paragraph and which the first version split.
- **Fixtures for the fix.** `fence-end/` became `no-boundary/` (fence, list and tag cases), and a new `no-boundary-primer/` holds the hash and `<pre>` cases. `in-short/run.sh` now runs 107 checks. With the comparison removed, the list, tag and hash cases fail all their checks. The fence and `<pre>` cases are caught earlier by the structural check, which needs the open and close placeholders to arrive as two paragraphs in that order.
- **Left as is (review suggestions):** no check reads the PDF itself, and a non-UTF-8 chapter gets no range (it already fails the check). The checker's own loose stop rules were ported on purpose to keep parity. They only undercount the overview figure, and the binder now refuses the block wherever one of them lands mid-block.

