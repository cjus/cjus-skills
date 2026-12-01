## PR review: [#143] bookcraft: open every chapter with a summary of what it covers

Pre-test review, 2026-11-30. Branch `feature/143-bookcraft-open-every-chapter-with-a-summary-of-what-it-covers`, one commit (`c87d763`) ahead of `main`. PR #144 (draft). No prior `pr-review-*.md` in the plan folder, so this is a full first review.

### Summary

The PR makes `## In short` the rule for new books under every profile. A primer may now declare `overview`, and `/createbook` writes `"overview": true` for new primer and narration books. `check-book.sh` recognises a primer's section as the first H2 with nothing between it and the H1. The section ends exactly at the end of its single paragraph, and the checker fails a missing, misplaced, empty or carried-in summary. The 120-word and shared-eight-word reports now run under primer too, and the read time counts the overview figure. `/updatebook` gains a one-run "add the summaries" instruction that writes only the `overview` key.

### What is working well

- **The primer end-of-section detection is the right design.** The handbook profiles look for the first tag or mark and fall back to the next H2. Under primer that search would stop inside a fenced block of output that has a blank line in it, and it would treat a section heading as a fallback. Ending at the paragraph's blank line, or at a heading, mark or fence, gives an exact result. Fixture 03 (a fenced block with a blank line inside it, straight after the summary) tests the exact case that motivated the design. This is the kind of fixture worth having.
- **The guide and narration paths are unchanged in behaviour.** The `if/elif` restructure at `check-book.sh:473-479` and `:1111-1122` is equivalent for the handbook profiles. I ran `main`'s checker and the branch's checker over every existing createbook fixture and the output was byte-identical.
- **The failure messages are clear.** "must sit directly under the H1; found before it: A scene comes ..." filters out comments to show the real offending text, and the `!overview-failures-03-a-carried-in-line.md: 1 units` negative assertion checks that a carried-in line is not also reported as an unmarked unit.
- **The read-time fix reconciles code with an existing doc claim.** It does not invent a new rule. `SKILL.md § The read-time estimate` already said the overview counted.
- **The docs are thorough and consistent.** I searched for leftover "a primer has no `## In short`" and "/updatebook never writes book.json" passages and found none. `primer.md`, `narration.md`, `reader-test.md`, both SKILL files, the README and NOTES all agree with the checker on position, the one-paragraph rule, no carried-in line, no mark, and the 120/8 reports.
- The suite passes with `--strict` (34/0).

### Issues found

#### Critical

🔴 **A primer `## In short` on the line right after the H1 is rejected, with a misleading message**

📍 Location: `plugins/bookcraft/skills/createbook/scripts/check-book.sh:472` (and the same expression at `:1113`)

**What I see:**

```bash
ovw_before=$(printf '%s\n' "$body" | sed -n "1,/^[[:space:]]*${ovw_heading}[[:space:]]*\$/p" | sed '$d' | grep -vE '^[[:space:]]*$' | tail -n 1)
```

`body` starts on the line after the H1. In a `sed` address range `1,/re/`, the closing regex is only tried from line 2 onwards. If the heading is on body line 1 (`# Title` followed directly by `## In short`, no blank line), the range does not close there. It runs to the next match or to the end of the file, `sed '$d'` removes the last line, and `ovw_before` becomes the last line of the chapter that has content.

I reproduced this on a scratch copy of `fixtures/primer-overview` by deleting the blank line after chapter 1's H1:

```
FAIL  primer-overview-01-...md: 1 units carry no provenance mark (first is the paragraph at line 3) ...
FAIL  primer-overview-01-...md: "## In short" must sit directly under the H1; found before it: - `reference/primer.md`, for the rule this chapt
```

**The risk:**

This shape was unreachable under guide and narration, because a header table always comes first. This PR makes it reachable, and it is the most literal way to follow the rule the PR writes. `primer.md` says "directly under the H1 with nothing between them", `createbook/SKILL.md` says "`## In short` directly under it", and `/updatebook` says "gaining lines directly under its H1". A session that takes "nothing between" to rule out the blank line writes a valid chapter, and the checker then fails it twice:

- the section is not recognised, so the summary is counted as prose and flagged as an unmarked unit
- the "found before it" text quotes the chapter's last bullet, which points the author at the wrong place

Under `/createbook` this becomes a fix-and-recheck loop with nothing in the output that leads to the cause. This is the core recognition rule of Phase 1 ("accept `## In short` as the first H2 directly under the H1"), and it does not work for this valid shape.

**Suggested fix:**

Stop at the first line that equals the heading, starting from line 1. Use the same replacement in both places (`:472` and `:1113`):

```bash
ovw_before=$(printf '%s\n' "$body" | awk -v h="$ovw_heading" '{ t = $0; gsub(/^[[:space:]]+|[[:space:]]+$/, "", t) } t == h { exit } { print }' | grep -vE '^[[:space:]]*$' | tail -n 1)
```

I applied this to a scratch copy of the plugin. The no-blank-line case then passes, and every `primer-overview-failures` message is unchanged. The full `test-fixtures.sh --strict` run against the patched copy passes 34/0. Also add a fourth chapter to `fixtures/primer-overview` with `## In short` directly on line 2, so the fixture row covers this case.

**Learning note:**

`sed -n '1,/re/p'` is a common way to say "up to the first match", but it never tests line 1 against the closing regex. GNU sed has `0,/re/` for this; BSD sed (macOS) does not. When the target can be on line 1, use `awk` with an explicit `exit`, which behaves the same on every platform.

#### Important

None.

#### Suggestions

🟢 **The step 10 report still says read time is prose plus structure**

📍 Location: `plugins/bookcraft/skills/createbook/SKILL.md:772`

**What I see:** "the prose and structure word counts, **the read time over the two added together**". This PR changed the checker and `§ The read-time estimate` (step 9 row) to add the `overview` figure as well.

**The risk:** if the session follows this line and computes the read time itself, its figure comes out lower than the `read time` line the checker prints. That matters most in a primer at the edge of its budget, which is the case the trial was about.

**Suggested fix:** "the prose, structure and overview word counts, **the read time over the three added together**", or simply "the `read time` line `check-book.sh` prints".

🟢 **The over-length report mentions a carried-in line a primer cannot have**

📍 Location: `check-book.sh` (the `ovw_n -gt ovw_words_max` report, about line 916)

**What I see:** under primer it prints `"## In short" runs 162 words past its carried-in line; the summary stops near 120`.

**The risk:** it is only a wording problem, but the message describes a structure the primer rules forbid, which could confuse a reader of the output.

**Suggested fix:** under primer, print `"## In short" runs N words; the summary stops near 120`. A `[ "$profile" = primer ]` branch on the message is enough.

🟢 **The one-paragraph rule is enforced only indirectly**

📍 Location: `check-book.sh:487-497`

With `provenance` on (the primer default), a second summary paragraph is flagged as an unmarked unit, which points in roughly the right direction. With provenance off it passes silently as the chapter's opening. Optional: report a non-blank line directly after the summary's end. This is not needed for the objective.

#### Deferred to follow-up

None. Everything I found is either in scope above, or is a DROP noted here for the record:

- `/updatebook`'s "`book.json` changing one line" is inexact when appending the key also needs a comma on the previous line. DROP: arguable, and it has no user-visible symptom.

### Questions

- Is the blank line after the H1 meant to be required? If so, a one-line clarification in `primer.md § Shape and length` ("one blank line, then `## In short`") would make it explicit. The checker should still accept both shapes, since both are valid Markdown.

### Verdict

VERDICT: REQUEST_CHANGES

Fix the `1,/re/` range at `check-book.sh:472` and `:1113` so a primer heading on body line 1 is recognised, and add a fixture chapter for that shape. Everything else is ready.
