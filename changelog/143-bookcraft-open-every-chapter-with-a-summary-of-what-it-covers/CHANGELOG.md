# bookcraft: open every chapter with a summary of what it covers

Start date: 2026-11-30 17:49:19 MST

Make a `## In short` chapter summary the rule for every new book in every profile: required for
a primer, on by default for narration, and addable to an existing book through `/updatebook`.
The rule against recapping earlier chapters stays.

## Changes

### 2026-11-30 18:40:00 MST

- **`check-book.sh`**: a primer may declare `overview`; the refusal is gone. Under `primer`, `## In short` is recognised as the first H2 with nothing between it and the H1, and its end is exact: the summary is one paragraph, ended at its blank line. The handbook profiles' end search (first tag or mark, falling back to the next H2) would land inside a fenced block of output with a blank line in it, and a primer may open on a section heading. Where the book declares `overview`, a primer chapter fails with no section, with anything between the H1 and the section, with an empty section, or with a carried-in line. The 120-word and shared-eight-word reports now run under `primer` as well as `guide`.
- **`check-book.sh` read time** now adds the overview figure. `SKILL.md § The read-time estimate` already said it counted; the code had left it out.
- **`primer.md`**: "Never open by promising what the reader will learn" replaced by a required `## In short` under the H1, and a new `§ In short` (one paragraph, this chapter only, no carried-in line, the guide's summary rules otherwise, no mark). The opening follows and never repeats it. The recap ban stays.
- **`createbook/SKILL.md`**: a new primer's `book.json` writes `"overview": true`, and so does a new narration book's (the guide template without `edition`). Step 6 writes the primer summaries. Every passage saying a primer leaves `overview` out is changed, as is the outline's "Opens with" row. `§ Sizing the book` allows about 120 words a chapter for the summaries, and the read-time table counts them. `§ 4` says `/updatebook` writes only `overview`.
- **`narration.md`**: the section is on by default for a new book; a book declaring nothing passes as before.
- **`updatebook/SKILL.md`**: a new row in § 2 and a new `§ Adding the chapter summaries`. It sets `"overview": true` (the one key in `book.json` the skill writes) and writes `## In short` into every chapter in one run. Below the section, every chapter comes back byte-identical. If the book now runs past its budget, the run reports it and makes no cuts in the same pass.
- **`reader-test.md`**: Stumbles gain "a chapter that began without saying what it was for"; a revised chapter's summary is rewritten after the reviser.
- Fixtures `primer-overview` (three valid primers: summary then paragraph, then section, then a fenced block with a blank line inside) and `primer-overview-failures` (one chapter per failure). README updated. `NOTES.md § The chapter summary, 2026-11-30` records the trial. Version 1.23.0.
- Fixture suite (`--strict`): 34 passed, 0 failed. `scripts/check-citations.py`: 284 resolve.

### 2026-11-30 19:05:00 MST

- Pre-test review (`pr-review-2026-11-30-pre-test.md`): REQUEST_CHANGES, one blocking bug. A primer `## In short` on the line straight after the H1 was not recognised. The checker read what sits above the heading with a sed range, and sed never tests a range's first line against its closing pattern, so the range ran to the end of the file. Both places now use an awk that stops at the first matching heading. The `primer-overview` fixture's chapter 2 now puts the heading on line 2.
- Also from the review: under `primer`, the over-120-words report no longer mentions a carried-in line. `createbook/SKILL.md`'s step 9 report adds the overview figure to the read time. `/updatebook` describes the `book.json` change as one added key rather than one changed line.
- Not changed: with provenance off, a second paragraph in a primer summary passes silently. Every primer keeps `provenance` (`SKILL.md § Under the primer profile`), and with provenance on, that paragraph fails as an unmarked unit.
- Fixture suite (`--strict`): 34 passed, 0 failed.
