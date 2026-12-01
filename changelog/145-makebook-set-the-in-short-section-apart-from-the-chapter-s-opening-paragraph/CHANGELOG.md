# makebook: set the "In short" section apart from the chapter's opening paragraph

Start date: 2026-12-01 05:09:04 MST

Make `/bookcraft:makebook` render a chapter's `## In short` summary as a distinct block in the PDF and the EPUB, ending where `check-book.sh` ends it, so an opening paragraph with no heading of its own no longer reads as the summary's second paragraph.

## Changes

- **The section's range now lives in `book_model.py`** (`overview_span`, `overview_of`, `profile_of`). It is a port of `check-book.sh`'s awk with nothing changed, including its quirks: the presence test ignores fences, and under the handbook profiles any comment line counts as a mark. Lines are split on `\n` only and keep a trailing `\r`, and whitespace is ASCII only, as awk's is. The body is cut where the checker cuts it, with trailing newlines dropped, so a section that runs to the end of the file ends at 0 in both.
- **`check-book.sh` reads the range from a new `overview` TSV row**, sent right after its file's row and given in file lines. The checker shifts it into body lines and counts a handbook section that ends on a heading or at the end of the file as a fallback, as before. It still computes `ovw_seen`, `ovw_first_h2` and `ovw_before` itself, but only to explain in its diagnostics why a heading isn't the section.
- **Verified by parity.** The pre-change checker, instrumented, and the model agree on start and end for 84 chapters: every fixture book plus 45 synthetic chapters covering each way a section can end under every profile, CRLF, no H1, a mark above the H1, and a section that is not the first H2. The whole output of the old and new checkers (stdout, stderr and exit code) is identical on all 27 folders. `test-fixtures.sh`: 34 passed. Also runs under `/bin/bash` 3.2.
