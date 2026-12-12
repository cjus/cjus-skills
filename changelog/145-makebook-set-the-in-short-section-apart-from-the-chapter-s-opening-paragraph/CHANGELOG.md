# makebook: set the "In short" section apart from the chapter's opening paragraph

Start date: 2026-12-01 05:09:04 MST

Make `/bookcraft:makebook` render a chapter's `## In short` summary as a distinct block in the PDF and the EPUB, ending where `check-book.sh` ends it, so an opening paragraph with no heading of its own no longer reads as the summary's second paragraph.

## Changes

### 2026-12-01: Phases 1 to 3

- **The section's range lives in `book_model.py`** (`overview_span`, `overview_of`, `profile_of`, `body_offset`).
  - It is a port of `check-book.sh`'s awk, quirks included: the presence test ignores fences, and under the handbook profiles any comment line counts as a mark.
  - Lines split on `\n` alone and keep a trailing `\r`, and whitespace is ASCII only, as in awk. The body is cut where the checker cuts it.
  - `--tsv` sends an `overview` row, in file lines, after each file's row. `check-book.sh` shifts it into body lines and keeps its fallback count. It still computes `ovw_seen`, `ovw_first_h2` and `ovw_before`, but only for its diagnostics.
- **Parity.** An instrumented copy of the pre-change checker and the model agreed on 84 chapters: the fixtures plus 45 synthetic edge cases. Full checker output (stdout, stderr and exit code) was identical on all 27 folders, and the checker runs under `/bin/bash` 3.2.
- **The binder sets the section apart.** Placeholders go in at the model's file lines before anything moves a line, and become `<section class="in-short">` once parsed. The file is now read as bytes and its newlines translated as `read_text` did.
- **Styling, settled by the operator: rules above and below, in the text colour.**
  - PDF: `.chapter .in-short`, 0.75pt `#1a1a1a`, kept whole on a page.
  - EPUB: `.in-short`, a 1px border with no colour, so it follows night mode. Neither the summary nor the paragraph after it is indented.
  - A box and a left bar were ruled out because callouts and block quotes already use them, and a tint because night mode drops it.
- **Known limit.** A handbook book with neither tags nor marks ends at the first part heading, as the checker does, so its block takes in the opening paragraph. The checker reports those chapters, and the docs say to declare `"tags"`.
- **Fixtures.**
  - `makebook/fixtures/in-short/run.sh` runs guide, tagged narration, primer and a new untagged narration book, `marked/`, through `load_chapters` in both editions.
  - Its checks: one block in exactly the expected chapters; the opening follows the block, tag off in the reading edition; removing the block's tags gives the old output; no placeholder leaks; the blocks' words equal the checker's independently counted `overview:` figure; both stylesheets carry the rules.
  - `bind/run.sh` gains one check on a real bind's EPUB.
- **Docs and version.** New `makebook/SKILL.md § The chapter summary`, and bookcraft goes to 1.23.1. `test-fixtures.sh`: 35 passed, `--strict` included.

### 2026-12-05: Pre-test, review fix, close

- **Draft PR #146.** CI's `checkers` job, which runs without the binder venv, failed because `in-short/run.sh` was not on its skip allow-list. Added to `.github/workflows/fixtures.yml`.
- **Pre-test review: APPROVE, one Important finding.** A placeholder at a line that is no block boundary split a paragraph or list, or printed as text, where `main` binds correctly. All three cases reproduced: a primer summary wrapping onto `#`, a raw `<pre>` with a blank line, and a loose list item continued before its mark.
- **Fix: a comparison guard.**
  - `load_chapters` prepares each chapter twice through `prepare_chapter`, once as written and once marked.
  - `wrap_in_short` keeps the block only when removing its two tags gives exactly the unmarked render. Otherwise the bind warns and prints the unmarked render.
  - The guard also refuses a tag on the line straight after the summary, which markdown joins into the summary's paragraph.
  - The earlier top-level token check and the fence scrub are gone, since the comparison covers both.
- **Fixtures for the fix.**
  - `fence-end/` became `no-boundary/` (fence, list and tag cases), and the new `no-boundary-primer/` holds the hash and `<pre>` cases. `in-short/run.sh` now runs 107 checks.
  - Mutation-tested:
    - a block ending at the chapter's end, or one line late, fails 23 checks;
    - the pre-change binder fails 29;
    - removing the guard fails the list, tag and hash cases;
    - removing one EPUB rule fails 1.
  - The fence and `<pre>` cases are caught earlier, because the placeholders don't arrive as two paragraphs.
- **CI fix.** `display-names/run.sh` execs the binder's source up to `def load_chapters(` under bare Python 3.9, without the file's future import, so `prepare_chapter`'s annotation failed there. Moved it below `load_chapters`, with a comment saying why. A local mirror of the `checkers` job (system Python 3.9, no venv) passed 25 with nothing extra skipped.
- **Local environment.** The eight Playwright fixtures could not launch Chromium locally, because the venv's Playwright wants build 1234 and the cache holds 1243. CI's `fixtures` jobs cover the bind.
- **Close review: APPROVE, nothing blocking.** Its two optional suggestions, the placement comment and this changelog's stale bullet, are taken.
- **Left as is (review suggestions):**
  - no check reads the PDF itself;
  - a non-UTF-8 chapter gets no range, but it already fails the check;
  - the checker's loose stop rules were kept for parity. They only lower the overview figure, and the binder refuses the block wherever one lands mid-block.
