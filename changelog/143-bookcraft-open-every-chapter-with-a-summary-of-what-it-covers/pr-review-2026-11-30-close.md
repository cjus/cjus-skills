## PR review: [#143] bookcraft: open every chapter with a summary of what it covers

Close review, 2026-11-30. Branch `feature/143-bookcraft-open-every-chapter-with-a-summary-of-what-it-covers`, two commits ahead of `main` (`c87d763`, `3edfdef`), 0 behind. PR #144 (draft), CI passing.

This is a re-review. The prior review (`pr-review-2026-11-30-pre-test.md`) covered all of `c87d763` and returned REQUEST_CHANGES on one blocking bug. Following the scope contract, this review covers the delta (`3edfdef`) and checks the prior must-fix. It does not re-audit the first commit.

### Summary

The PR makes `## In short` the rule for new books under every profile. A primer must now carry the summary directly under its H1, `/createbook` writes `"overview": true` for new primer and narration books, and `/updatebook` gains a one-run "add the summaries" instruction. The follow-up commit `3edfdef` fixes the blocking bug from the pre-test review: a primer heading on the line right after the H1 is now recognised. It also applies two of the three suggestions and explains, in the branch CHANGELOG, why it declined the third.

### Prior findings: status

| Prior finding | Status | Evidence |
|---|---|---|
| 🔴 Primer `## In short` on body line 1 rejected, with a misleading message (`check-book.sh:472`, `:1113`) | **Fixed** | Both `sed -n "1,/re/p" \| sed '$d'` ranges are replaced with an awk that trims each line and exits at the first line equal to the heading (`check-book.sh:476`, `:1121`). Fixture `primer-overview-02` now puts `## In short` on line 2, and `test-fixtures.sh` asserts the folder passes with `overview: 118 (required)` |
| 🟢 Step 9 report says read time covers two figures | **Fixed** | `createbook/SKILL.md:772` now reads "prose, structure and overview word counts, the read time over the three added together" |
| 🟢 Over-length report mentions a carried-in line under primer | **Fixed** | `check-book.sh:919-923` uses a primer-specific message. I confirmed the output: `"## In short" runs 126 words; the summary stops near 120` |
| 🟢 One-paragraph rule enforced only indirectly | **Declined, with a reason** | CHANGELOG: every primer keeps `provenance`, so a second paragraph fails as an unmarked unit. That is reasonable, and the item is settled |
| DROP: `/updatebook` "changing one line" inexact | Tidied anyway | Now reads "Add the one key" and "`book.json` gaining the one key and nothing else" |

### What is working well

- **The fix goes after the root cause, not the symptom.** The author could have special-cased "heading on line 1". Instead they replaced the construct that cannot test line 1, and the code comment above `:476` explains why in terms the next maintainer will understand ("sed never tests a range's first line against its closing pattern"). A comment that records the trap prevents someone from "simplifying" the code back to the sed form.
- **The awk compares literal strings, not a regex.** Comparing the trimmed line with `t == h` removes any risk of regex metacharacters in `ovw_heading` and matches the whitespace tolerance of the `grep -qE` presence test at `:469`. The two checks agree on what counts as the heading.
- **The fixture change is minimal and targeted.** It moves an existing valid chapter onto the new shape instead of adding a fourth chapter. Coverage of the regression stays within the fixture row's existing assertions, and the `book.json` description records why chapter 2 differs.
- **The guide and narration paths are still byte-identical.** I ran `main`'s checker (from an exported tree of `main`, so its helper scripts resolve) and the branch's checker over every existing createbook fixture outside `primer-overview*`. All 16 outputs matched.

### Verification I ran

- `plugins/bookcraft/scripts/test-fixtures.sh --strict`: **34 passed, 0 failed, 0 skipped.**
- `check-book.sh` on `fixtures/primer-overview`: OK, overview 118 (required). On `fixtures/primer-overview-failures`: all four expected failure messages, and the "found before it" text quotes the real offending line ("A scene comes before the summary here...").
- Probe: primer chapter 1 with the blank line after the H1 removed and trailing spaces after `## In short`. **Passes.**
- Probe: guide chapter with the header table removed, so `## In short` sits on the line after the H1. Main and branch give the **same** three failures, including `"## In short" has no chapter header table before it`. The awk change does not alter the handbook message in the one shape where the old sed result was garbage.
- Probe: primer summary of 126 words. The primer-specific report fires.

### Issues found

#### Critical

None.

#### Important

None.

#### Suggestions

🟢 **The "everything above the heading" awk is written out twice**

📍 Location: `plugins/bookcraft/skills/createbook/scripts/check-book.sh:476` and `:1121`

**What I see:** the same awk program appears in both places. The only difference is the `grep -vE` filter after it (blank lines at `:476`; blank lines and comments at `:1121`).

**The risk:** low. If the heading-match rule changes later, for example to accept a different heading level, one copy could be updated and the other missed. The two would then disagree about where the section starts. This is the same drift that let the sed bug sit in two places.

**Suggested fix (optional):** capture the lines above the heading once at `:476`, for example `ovw_above=$(printf '%s\n' "$body" | awk ...)`, derive `ovw_before` from it there, and derive `ovw_before_text` from `$ovw_above` at `:1121`.

**Learning note:** when two call sites must agree on a definition, here "where the section starts", computing it once makes that agreement structural instead of a matter of discipline.

#### ⏭️ Deferred to follow-up

None. The awk exits at the first line equal to the heading, so an `## In short` inside a fenced block above the real one would be picked up first. That behaviour predates this PR (the sed range had it too), and no profile puts a fenced block above the summary. DROP.

### Questions

- The pre-test review asked whether the blank line after the H1 is meant to be required. The checker now accepts both shapes, which is the right outcome, so the question no longer affects anything. It is only a possible wording tweak in `primer.md` and needs no action.

### Verdict

VERDICT: APPROVE

The blocking bug is fixed at its root, with a fixture that covers the case, and the suite passes 34/0. Main and branch output is byte-identical for every existing guide and narration fixture. Proceed with `/pr:close`.
