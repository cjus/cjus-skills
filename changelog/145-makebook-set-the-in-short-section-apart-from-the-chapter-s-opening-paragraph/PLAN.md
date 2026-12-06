# makebook: set the "In short" section apart from the chapter's opening paragraph

Start date: 2026-12-01 05:09:04 MST

## Overview

Make `/bookcraft:makebook` render a chapter's `## In short` summary as a distinct block in the PDF and the EPUB, ending exactly where `check-book.sh` ends it, so an opening paragraph with no heading of its own no longer reads as the summary's second paragraph. Existing books are fixed by a rebind; no chapter needs editing.

The objective is fixed here and is immutable for the life of the branch. Later updates
refresh status only; newly discovered work goes under `## Deferred`, never as new scope.

## Plan

- [x] Phase 1: Move the "In short" end-finding into `scripts/book_model.py` (end of its one paragraph under `primer`; first paragraph tag or provenance mark under `guide` and `narration`), and have `check-book.sh` use it.
- [x] Phase 2: In `build-book.py`, find the section's end before provenance marks are stripped, and render it as a distinct block in the PDF and the EPUB, including the reading edition.
- [x] Phase 3: Fixtures for `guide`, `narration` and `primer`, each with a chapter whose opening has no heading, plus a chapter that opens on a heading; assert the binder's boundary matches `check-book.sh`'s.

## Open Questions

- ~~What styling sets the block apart (rule, box, background, spacing) so it holds in both the PDF and EPUB readers?~~ Resolved 2026-12-01 by the operator: rules above and below plus spacing, in the text colour, no tint (a tint is lost in EPUB night mode, and a left bar or box would read as a block quote or a guide callout).

## About Ticket

Issue #145: makebook: set the "In short" section apart from the chapter's opening paragraph

### Problem

`/bookcraft:makebook` renders `## In short` as an ordinary H2 followed by ordinary paragraphs, with nothing marking where the section ends. When a chapter's opening paragraph has no heading of its own, the bind prints it directly after the summary, under the same "In short" heading, and a reader takes the opening for the summary's second paragraph.

An opening with no heading is the normal shape under `guide` and `narration` (`check-book.sh`, the comment beginning "the opening paragraph carries no heading of its own"), and `primer` allows it. So every book that declares `overview` is exposed. The markdown passes every check, because nothing in it is wrong; the defect shows only on the bound page.

### Seen in

- A five-chapter `primer` bound with 1.23.0 after `/bookcraft:updatebook` added the summaries. Chapter 2 opens on a paragraph with no heading, and the PDF printed it as part of "In short". Worked around by adding an H2 above the opening and rebinding.
- A tagged `narration` book. Chapter 1's opening paragraph `[1-1]` prints under "In short" in the PDF, and the EPUB's chapter file has `<h2>In short</h2>`, the summary `<p>`, then the `[1-1]` `<p>`, with no boundary between them. The paragraph tag is the only cue, and the reading edition strips it.

`build-book.py` in 1.23.0 does nothing special with the section; "In short" appears in it only in a comment.

### Proposed fix

- Render the `## In short` section as a distinct block in both the PDF and the EPUB, ending exactly where `check-book.sh` ends it: at the end of its one paragraph under `primer`, and at the first paragraph tag or provenance mark under `guide` and `narration`.
- Move that end-finding into `scripts/book_model.py`, so `check-book.sh` and `build-book.py` share one definition, as they already do for what counts as a chapter.
- Find the end before the binder strips provenance marks, since under the handbook profiles the first mark is the end signal.

### Acceptance

- [x] Fixtures for `guide`, `narration` and `primer`, each with a chapter whose opening has no heading, bind with the summary visibly set apart from the opening in the PDF and the EPUB.
- [x] The reading edition shows the same boundary with the tags removed.
- [x] On every fixture, the binder ends the section where `check-book.sh` does.
- [x] A chapter that opens on a heading binds as it does today, apart from the section's new styling.

## Deferred
