# bookcraft: open every chapter with a summary of what it covers

## Overview

A reader new to a subject met each primer chapter's opening example before learning what the chapter was for, and the primer profile forbade telling them: `primer.md` said "Never open by promising what the reader will learn", and `check-book.sh` refused a primer that declared `overview`. The guide profile already solved this with a required `## In short` before the prose, and narration had it as an opt-in.

This branch makes a `## In short` chapter summary the rule for every new book in every profile. It is required for a primer whenever the book declares `overview` (which `/createbook` now always writes), on by default for a new narration book, and addable to an existing book in one `/updatebook` run. A primer's summary is one paragraph directly under the H1, covering that chapter only, with no carried-in line; the rule against opening on a recap of earlier chapters stays. Books that declare nothing are checked exactly as before.

## Key changes

- **`skills/createbook/scripts/check-book.sh`**
  - The refusal of `"profile": "primer"` with `"overview": true` is removed.
  - Under `primer`, `## In short` is recognised when it is the first H2 with nothing between it and the H1 (a primer has no header table). Its end is exact: the summary is one paragraph, ended at its blank line or at a heading, mark or fence that comes first.
  - Where a primer declares `overview`, a chapter fails with no section, with anything between the H1 and the section, with an empty section, or with a carried-in line.
  - The 120-word and shared-eight-word summary reports now run under `primer` as well as `guide`.
  - What sits above the heading is read with an awk that stops at the first matching line, instead of a sed range that never tested its first line (found by the pre-test review: a heading on the line right after the H1 ran the range to the end of the file).
  - The read time now adds the overview figure, as `SKILL.md § The read-time estimate` already said it did.
- **`skills/createbook/reference/primer.md`**: the "promising what the reader will learn" ban is replaced by a required `## In short` under the H1 and a new `§ In short`: one paragraph, this chapter only, the guide's summary rules otherwise, no mark. The assigned opening follows it and never repeats it.
- **`skills/createbook/SKILL.md`**: a new primer's `book.json` writes `"overview": true`; so does a new narration book (the guide template without `edition`). Step 6 writes the primer summaries. Every passage saying a primer leaves `overview` out is updated, as are the outline's "Opens with" row, the chapter file format, the step 7 checks and reports table, the step 9 report, `§ Sizing the book` (about 120 words a chapter for the summaries) and the read-time table. `§ 4` now says `/updatebook` writes only the `overview` key.
- **`skills/createbook/reference/narration.md`**: the section is on by default for a new book; a book that declares nothing carries no section and passes as before.
- **`skills/updatebook/SKILL.md`**: a new § 2 row and `§ Adding the chapter summaries`: one run sets `"overview": true` and writes `## In short` into every chapter, leaving everything below the section byte-identical. A primer that now runs past its budget is reported, not cut in the same run.
- **`skills/createbook/reference/reader-test.md`**: Stumbles gain "a chapter that began without saying what it was for"; a revised chapter's summary is rewritten after its reviser.
- **Fixtures**: `primer-overview` (three valid primer chapters: summary then a paragraph, summary on the line after the H1 then a section heading, summary then a fenced block with a blank line inside) and `primer-overview-failures` (one chapter per failure), with rows in `scripts/test-fixtures.sh`.
- **`README.md`**, **`NOTES.md § The chapter summary, 2026-11-30`** (the trial and the decisions), and the plugin version, 1.22.0 to 1.23.0.

## Code examples

Recognition, `plugins/bookcraft/skills/createbook/scripts/check-book.sh`:

```bash
ovw_before=$(printf '%s\n' "$body" | awk -v h="$ovw_heading" '{ t = $0; sub(/^[[:space:]]+/, "", t); sub(/[[:space:]]+$/, "", t) } t == h { exit } { print }' | grep -vE '^[[:space:]]*$' | tail -n 1)
if [ "$ovw_first_h2" = "$ovw_heading" ]; then
  if [ "$profile" = primer ]; then
    [ -z "$ovw_before" ] && ovw_present=1
  elif printf '%s' "$ovw_before" | grep -qE '^[[:space:]]*\|'; then
    ovw_present=1
  fi
fi
```

The exact end of a primer summary, same file:

```bash
ovw_end=$(printf '%s\n' "$body" | awk -v start="$ovw_start" '
  NR <= start { next }
  /^[[:space:]]*(#|<!--|```)/ { print NR; found = 1; exit }
  /^[[:space:]]*$/ { if (seen) { print NR; found = 1; exit } next }
  { seen = 1 }
  END { if (!found) print 0 }
')
```

The new primer rule, `plugins/bookcraft/skills/createbook/reference/primer.md`:

```markdown
- **Then `## In short`**, directly under the H1 with nothing between them (§ In short). It is required wherever `book.json` declares `overview`, which every new primer does.
- **Then open with the move the outline assigns.** The opening never repeats the summary ... Never open by summarising earlier chapters.
```

## Plan alignment

Every checkbox in `PLAN.md` is done as planned:

- **Phase 1 (primer)**: `primer.md`, `createbook/SKILL.md` steps 4 and 6, and `check-book.sh` all as listed.
- **Phase 2 (narration)**: `/createbook` writes `"overview": true` into a new narration book; `check-book.sh` is unchanged for a book that declares nothing.
- **Phase 3 (existing books)**: `/updatebook § Adding the chapter summaries`.
- **Phase 4 (budget and reader test)**: the summaries count toward the read time, sizing allows for them, and Stumbles gained the new line.
- **Phase 5 (housekeeping)**: fixtures, `NOTES.md`, changelog and version bump.

Both open questions were settled from the repo rather than by a guess: the narration default by Phase 2's own wording, and the version bump by precedent (the last three bookcraft PRs bumped only the plugin's `plugin.json`).

Decisions the plan did not spell out, stated so a reviewer can disagree:

- **A primer summary is one paragraph.** That is what lets the checker find its end exactly. A second paragraph surfaces as an unmarked unit, since every primer keeps `provenance`.
- **`overview` is opt-in for a primer at the checker**, as under narration, so a primer written before this change still passes untouched.
- **The read-time fix applies to every profile.** A guide book that declares a `reading_budget` now reports a slightly higher read time, which is what the docs already said it measured.
- **`/updatebook` writes one key of `book.json`**, where it previously wrote none, and does not cut prose to bring a book back under budget after adding summaries.

## Testing

Automated:

- `plugins/bookcraft/scripts/test-fixtures.sh --strict`: 34 passed, 0 failed (two new rows).
- `scripts/check-citations.py`: 284 resolve.
- The pre-test reviewer ran `main`'s and the branch's checkers over every existing createbook fixture and found byte-identical output, so guide and narration did not regress.
- CI passed all ten jobs on the first commit.

Edge cases exercised by fixture or scratch copy: summary followed by a paragraph, by a section heading, by a fenced block with a blank line inside; the heading on the line right after the H1; an unmarked fence after the summary (fails); a summary over 120 words and one repeating 11 words of the chapter (both reported); something before the heading, no section, an empty section, a carried-in line (each fails).

By hand:

1. Run `/bookcraft:createbook` for a short primer and confirm every chapter opens on its `## In short`, followed by an opening that does not repeat it, and that `check-book.sh` passes with the `overview` figure counted in the read time.
2. Run `/bookcraft:updatebook <book> "add a summary to every chapter"` on an existing narration book, and confirm `git diff` shows only lines added under each header table and one key added to `book.json`.

## Impact assessment

- 22 files changed, 518 insertions, 47 deletions, including the plan folder and fixtures.
- No new dependencies.
- No breaking change for existing books: a book that declares nothing is checked as before, and the only refusal removed is the primer-plus-`overview` one. The one behaviour change for an existing book is the read-time line for a book that declares a budget and carries `## In short`, which now counts those words.
- bookcraft 1.23.0, a minor bump because `/createbook`, `/updatebook` and the checker behave differently.

## Deferred work

None. `PLAN.md § Deferred` is empty. The pre-test review recorded one item as DROP: `/updatebook`'s wording of the `book.json` change as "one line", which this branch then reworded as one added key.
