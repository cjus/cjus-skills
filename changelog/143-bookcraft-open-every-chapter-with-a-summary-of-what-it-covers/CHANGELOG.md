# bookcraft: open every chapter with a summary of what it covers

Start date: 2026-11-30 17:49:19 MST

Make a `## In short` chapter summary the rule for every new book in every profile: required for
a primer, on by default for narration, and addable to an existing book through `/updatebook`.
The rule against recapping earlier chapters stays.

## Changes

### 2026-11-30 18:40:00 MST

- **`check-book.sh`**: a primer may declare `overview`; the refusal is gone. Under `primer`, `## In short` is recognised as the first H2 with nothing above it, and its end is exact (one paragraph, ended at its blank line). The handbook profiles' end search (tag, mark, next H2) would land inside a fenced block of output with a blank line in it, and a primer may open on a heading. Where the book declares `overview`, a primer chapter fails with no section, something above the section, an empty section, or a carried-in line. The 120-word and shared-run reports now run under `primer` too. The read time adds the overview figure, which `SKILL.md § The read-time estimate` already said it counted.
- **Rules**: `primer.md` replaces "promising what the reader will learn" with a required `## In short` and a new `§ In short` (one paragraph, this chapter only, no carried-in line, no mark); the recap ban stays. `createbook/SKILL.md` writes `"overview": true` for new primer and narration books, adds the primer summaries at step 6, sizes primers with about 120 words a chapter for them, and says `/updatebook` writes only `overview`. `narration.md`: on by default. `updatebook/SKILL.md § Adding the chapter summaries`: one run, every chapter, nothing below the section changes, no cuts for the budget in the same pass. `reader-test.md`: the new Stumble, and summaries rewritten after revision.
- Fixtures `primer-overview` and `primer-overview-failures`, README, `NOTES.md § The chapter summary, 2026-11-30`, version 1.23.0. Fixture suite `--strict` 34/0; citations 284 resolve.

### 2026-11-30 19:05:00 MST

- Pre-test review: REQUEST_CHANGES on one bug. A primer `## In short` on the line straight after the H1 was not recognised, because a sed range never tests its first line against its closing pattern. Both places now use an awk that stops at the first matching heading; fixture chapter 2 covers it.
- From the same review: the primer over-120 report drops "past its carried-in line", step 9's report counts the overview in the read time, and `/updatebook` describes the `book.json` change as one added key. Not changed: a second primer summary paragraph passes silently only with provenance off, and every primer keeps provenance.

### 2026-11-30 19:30:00 MST

- `/pr:close`: summary written, PR #144 MERGEABLE and CI green on all ten jobs, close review APPROVE (`pr-review-2026-11-30-close.md`). Its one suggestion, sharing the twice-written awk, and its one drop, an `## In short` inside a code block above the real heading (already true on `main`, unreachable by any book shape), are not acted on.
