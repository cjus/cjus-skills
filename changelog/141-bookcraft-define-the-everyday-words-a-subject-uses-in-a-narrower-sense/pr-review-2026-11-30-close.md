## PR review: bookcraft: define the everyday words a subject uses in a narrower sense

Reviewed: `git diff origin/main...HEAD`, one commit (`e074a12`). No GitHub PR exists yet for the branch, so the objective in `PLAN.md` and the branch's `CHANGELOG.md` / `pr-summary-2026-11-30.md` were the description. No earlier `pr-review-*.md` in the plan folder, so this is a first review. Ticket: https://github.com/cjus/cjus-skills/issues/141 (`141-bookcraft-define-the-everyday-words-a-subject-uses-in-a-narrower-sense`).

### Summary

The branch changes `/createbook` and `/updatebook` instruction prose so that everyday words a subject uses in a narrower sense ("scanner", "run", "finding") are caught before binding. Four places change. The knowledge boundary's new side lists them on a line of their own. The outline gate shows that line for the operator to edit. The reader test asks for a list of words whose meaning the reader supplied itself, and the revision brief checks that list against the term ledger. A naming convention in the brief now also assigns a defining chapter. `/updatebook` keeps the boundary in step with the term ledger. It also adds a NOTES.md trial record, README sentences, and a minor version bump to 1.22.0.

### What is working well

- **The fix goes through rules that already work.** Putting narrowed words on the boundary's *new* side, rather than inventing a third list, means the existing machinery picks them up with no further wiring. That covers the handbook New terms invariant at `createbook/SKILL.md` § 2 ("Every term on the new side ... sits on some chapter's row"), the chapter-prose gloss rule, and the § 5 prompt item 2 that passes "both lists". It is the smallest change that closes the gap.
- **The terminology is right in both profiles.** Every new place that names the chapter row says "Defines under `primer` and New terms under the handbook profiles" (SKILL.md § 2 paragraph, reader-test.md brief bullet). This matches the row names actually in use at the primer row list and at the handbook row list in § 2.
- **The PR follows the "who sees the outline" boundary.** The reader still gets no outline. The PR notices that revisers don't get it either (reader-test.md § Revising lists what they do get), so it gives the outline and glossary edits to the session writing the brief. That deviates from PLAN.md's wording ("Revisers check each one against the term ledger"), and the deviation is a **justified improvement**: as worded, the plan would have asked revisers to consult a file they never receive. NOTES.md records the reason.
- **The list is designed around what the reader model can actually report.** It asks "where did this meaning come from" rather than "did this feel like a gap", and that is the real insight. Item 4's "not a list of complaints" sentence is exactly what stops the reader filtering out words it judges obvious.
- **The renumbering is clean.** Items 4–6 became 5–7. I searched the whole plugin for `item N` references: every outside hit points at `/createbook`'s § 5 chapter-agent prompt (items 1–15), never at the reader-test prompt. The one reference into the renumbered list, reader-test.md L7 "(item 4)", was written in this PR and points at the new item. `scripts/check-citations.py` reports 266 resolve, 0 broken, including the new `NOTES.md § Everyday words in a narrower sense, 2026-11-30` and the `createbook/SKILL.md § 2` citation in updatebook.

### Plan alignment

| PLAN.md checkbox | Status |
|---|---|
| § 2: new side lists narrowed everyday words; each on a Defines row or avoided | Satisfied (SKILL.md new paragraph after the boundary; primer Defines row amended with "(§ 2)", which resolves to § 2's boundary paragraph) |
| § 3: gate shows them on their own line, operator can strike/add | Satisfied (gate list "and its everyday words" plus new paragraph; added words go on a row before the gate closes) |
| Stumbles: narrowed word; passing mention counts as unexplained | Satisfied verbatim |
| Reading notes gain the words-already-knew list with first appearance; checked against ledger | Satisfied (item 4; brief bullet does the check, see the deviation noted above) |
| Brief: a naming convention names the defining chapter; row and glossary follow | Satisfied |
| updatebook § 2 "Adds or retires a term" row moves the boundary's new side | Satisfied, and the § 4 carry list was updated to match |
| NOTES.md trial record | Satisfied |
| Changelog entry and version bump | Satisfied (1.21.1 → 1.22.0; no other file pins the version) |

Every checkbox is met. Nothing planned is missing.

### Issues found

#### Critical

None.

#### Important

🟡 **§ 8b's outline of the reader test no longer matches the procedure it summarises**

📍 Location: `plugins/bookcraft/skills/createbook/SKILL.md` § 8b, first two bullets

**What I see:**
§ 8b calls itself the outline of `reader-test.md` ("`reference/reader-test.md` is the procedure, and this is its outline"). Its bullets list what the reader notes, "stumbles, unanswered questions, repeats, passages it could do without, formulaic passages and what worked", and what the brief holds, "book-wide conventions, assigned openings where they repeat, per-chapter changes, what to keep, and the budget". Neither bullet mentions the words-already-knew list or the brief's check of it. The README's reader-test paragraph *was* updated, so the README now says more than the skill's own summary.

**The risk:**
This PR introduced the drift: before it, the summary was complete. A session that runs step 8b from the summary, or that drafts the reader prompt from it before opening the reference, leaves out the one item this PR exists to add. That is the same failure mode NOTES.md describes: the safeguard is present in one file and missing from the path an agent actually follows.

**Suggested fix:**
```markdown
... formulaic passages and what worked, **lists every word whose meaning it took from its own knowledge rather than from the book**, then answers comprehension questions ...
...
before any chapter is touched: book-wide conventions, **the words the reader already knew, checked against the term ledger**, assigned openings where they repeat, per-chapter changes, what to keep, and the budget.
```

**Learning note:**
When a file declares itself a summary of another, every change to the source has a second home. Grep for the source's filename when you change it, and check each "this is its outline" site.

🟡 **The brief's case list for "words the reader already knew" skips the trial's own shape: a word used before its defining chapter**

📍 Location: `plugins/bookcraft/skills/createbook/reference/reader-test.md` § The revision brief, second bullet

**What I see:**
The bullet sorts each listed word into three cases: on the fluent side (nothing to do); given to a chapter that used it without defining it (per-chapter change); or no row at all (the outline missed it). Item 4 has the reader record "the chapter and the sentence where it first appears", but the brief never compares that chapter with the defining chapter the ledger names.

**The risk:**
In the trial, "scanner" first appeared in chapter 1, came up again in chapter 2, and chapter 3 was where the tool was discussed. Suppose the outline had given the word a chapter-3 row, and chapter 3 defined it properly. That word fits none of the three cases, so a session following the bullet literally would either drop it or file it as a chapter-3 change. The real fix is the one the trial applied: define it at first use in chapter 1. That means moving the ledger row, which only the brief-writing session can do, because revisers never see the outline. Stumbles ("a term used before it was explained") may still catch it, but a Stumble goes into per-chapter changes, and that path can't move a ledger row either.

**Suggested fix:**
Add a fourth case, for example: "A word whose first appearance comes before the chapter the ledger gives it is a ledger change: the session moves its row to the chapter of first use, or the brief tells the earlier chapters to stop using it before it is defined."

**Learning note:**
When you collect a datum, here "where it first appears", the procedure that consumes it should say what it is compared against. Otherwise the field gets recorded and never read.

Neither of these is a regression against the objective. Both are gaps in prose this PR authored, so they are in scope, but they do not block.

#### Suggestions

🟢 **reader-test.md L7 "(item 4)" points at only half of where the prompt asks for these words.** Item 3's Stumbles names "an everyday word the book uses in a narrower sense" explicitly, and item 4 is the general list. "(items 3 and 4)" would be more accurate.

🟢 **The two brief bullets disagree on whether a glossary exists.** The conventions bullet says "into the glossary where the book declares one". The words-already-knew bullet says the session adds "its glossary entry" with no condition. Adding the same qualifier keeps a glossary-less handbook from growing one by accident.

🟢 **PLAN.md L15 has a stray heading, ``## Deferred`, never as new scope.``** It is a fragment of the L13 sentence that became a heading, so the plan now has two `## Deferred` sections, an empty one before `## Plan` and the real one at L75. It is a branch working note and cosmetic only, but it is worth deleting before the plan is committed as history.

#### ⏭️ Deferred to follow-up

These do not affect the verdict.

- § 5 prompt item 12 findings could name an unlisted narrowed word. `createbook/SKILL.md` § 5. The plan already parked it as outside § 2/§ 3. theme: narrowed-word coverage in drafting. DROP: chapter-prose.md's "a new-side term the ledger gives to no chapter ... reported to the outline" already reaches it once the word is on the new side.
- `primer.md` / `chapter-prose.md` don't mention narrowed everyday words. theme: narrowed-word coverage in drafting. DROP: they reach these words through the boundary's new side, which the plan itself judges "may be enough". Nothing shows otherwise.
- The six-new-terms budget per row now also absorbs narrowed words. `createbook/SKILL.md` § 2 New terms row. theme: chapter term budget. DROP: arguable. There is no evidence any chapter is pushed over the budget.

### Questions

- Under `primer`, is there a per-row cap on Defines like the handbook's six? If so, should a narrowed everyday word count against it? (Informational only; not a finding.)

### Verdict

VERDICT: APPROVE

Every PLAN.md checkbox is delivered and nothing regresses. The § 8b summary drift and the missing first-use-before-definition case are each a sentence to add, and are worth adding before merge.
