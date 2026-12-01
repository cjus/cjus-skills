# bookcraft: define the everyday words a subject uses in a narrower sense

## Overview

A primer written for a newcomer used "scanner" 15 times, in all five chapters and in 4 of its 10 figures, for one specific kind of program, and never said what it meant. A human reader found the gap after the book was bound. Every safeguard `/createbook` had passed the word, each for its own reason. The writing rule reaches only the terms the outline assigns. The outline assigns only the terms on the new side of the reader's knowledge boundary, and "scanner" looked like an everyday word, so it was on neither side. The reader test's reader is a model that already knows the word.

This branch changes the instructions so that a word like this is caught before binding. The knowledge boundary names the everyday words the subject narrows, and the outline gate shows them on their own line for the operator to check. The reader test asks for a list of every word whose meaning the reader took from its own knowledge. A naming decision in the revision brief now also assigns a defining chapter. `/updatebook` keeps the boundary in step with the term ledger. No script is involved: which words a subject narrows is a judgement about the subject and the reader.

## Key changes

- **`plugins/bookcraft/skills/createbook/SKILL.md`**
  - § 2: a new paragraph after the knowledge boundary. The new side lists, on a line of their own, the everyday words the subject uses in a narrower sense (run, scan, commit, finding). Each one goes on a chapter's row, Defines under `primer` and New terms under the handbook profiles, or the book avoids the word.
  - The primer's Defines row names those words.
  - § 3: the gate lists the boundary's everyday words, and a new paragraph says to show them on their own line, each with its defining chapter, so the operator can strike or add one.
- **`plugins/bookcraft/skills/createbook/reference/reader-test.md`**
  - Stumbles include a narrowed everyday word and a term met only in passing.
  - A new prompt item 4, "Words it already knew", asks for a list for the whole book, and the reader's reply counts the list. Items 4 to 6 are renumbered 5 to 7, and nothing outside the file cited them by number.
  - The revision brief checks every word on that list against the term ledger and the boundary.
  - A convention that fixes one name now also names the chapter that defines it. Revisers never see the outline, so the session writing the brief makes the outline and glossary changes itself.
- **`plugins/bookcraft/skills/updatebook/SKILL.md`**
  - The "Adds or retires a term" row in § 2 now moves the knowledge boundary's new side.
  - § 4's carry list says the boundary moves with the term ledger.
- **`plugins/bookcraft/skills/createbook/NOTES.md`**: a new entry, `§ Everyday words in a narrower sense, 2026-11-30`, with the trial measurements, why each safeguard missed the word, and the decisions.
- **`plugins/bookcraft/README.md`**: the gate paragraph and the reader-test paragraph each gain a sentence.
- **`plugins/bookcraft/.claude-plugin/plugin.json`**: version 1.21.1 to 1.22.0.

## Code examples

`plugins/bookcraft/skills/createbook/SKILL.md`, § 2, after the knowledge boundary paragraph:

```markdown
**The new side also lists the everyday words the subject uses in a narrower sense**, such as
run, scan, commit or finding, wherever the book uses them. A reader already owns each of these
in a looser meaning, so none of them looks new, and a word that sits on neither list is never
defined: ... Each one goes on a chapter's row like any other new-side term, Defines under
`primer` and New terms under the handbook profiles, or the book avoids the word ...
```

`plugins/bookcraft/skills/createbook/reference/reader-test.md`, the new prompt item:

```markdown
4. **Words it already knew**, a list for the whole book, kept as it reads: each word whose
   meaning in this book it took from its own knowledge rather than from the book, with the
   chapter and the sentence where it first appears. ...
```

`plugins/bookcraft/skills/updatebook/SKILL.md`, § 2, before and after:

```markdown
| **Adds or retires a term** | Nothing moves | The term ledger row, and `glossary.md`. See § The glossary |
| **Adds or retires a term** | Nothing moves | The term ledger row, the knowledge boundary's new side on the outline's top line, and `glossary.md`. See § The glossary |
```

## Plan alignment

Every item in `PLAN.md` was completed as planned: the four phases, and each checkbox carried over from the issue.

- **One addition beyond the plan's wording.** In `updatebook/SKILL.md`, besides the § 2 row the plan names, § 4's carry list also says the boundary moves with the term ledger. It is the same rule, stated where the carry-over actually happens.
- **Applied from the close review** (`pr-review-2026-11-30-close.md`, APPROVE):
  - The brief now also catches a word first used in an earlier chapter than the one the ledger gives it. That was the trial's own shape: first use in chapter 1, explained in chapter 3.
  - `createbook/SKILL.md § 8b`'s outline of the reader test names the new list and the brief's check of it.
  - Two wording fixes in `reader-test.md`.
- **Where the reader-list check lives.** The plan says "Revisers check each one against the term ledger". Revisers are never given the outline (`reader-test.md § Revising`), so the check sits in the revision brief, which the session writes with the outline open. The brief hands revisers the result.

## Testing

- `plugins/bookcraft/scripts/test-fixtures.sh`: 32 passed, 0 failed, 0 skipped. Every change is to instruction files, so no fixture exercises the new behaviour directly, and none was added.
- The commit hook's citation check: 266 resolve, 11 skipped as untracked.
- The `§` cross-references added were checked by hand against their targets: `NOTES.md § Everyday words in a narrower sense, 2026-11-30`, `createbook/SKILL.md § 2`, and reader-test item 4.
- **To verify by hand:** run `/createbook` on a subject whose vocabulary narrows everyday words, such as security scanning or version control.
  1. At the gate, the boundary shows those words on their own line, each with the chapter that defines it.
  2. After the reader test, `reader/reading-notes-1.md` carries a "words it already knew" list.
  3. `reader/revision-brief-1.md` resolves each word on that list against the term ledger.

## Impact assessment

- 8 files changed, 165 insertions, 13 deletions. Of those, 95 lines are the plan folder, and the plugin itself is 6 files, 70 insertions and 13 deletions.
- No scripts, no dependencies, and no change to `book.json` or any file format.
- No breaking change. Existing books are read exactly as before. An existing outline without an everyday-words line is simply a boundary with an empty list.
- Behaviour changes for new `/createbook` runs, the reader test and `/updatebook`, so the plugin takes a minor bump to 1.22.0.

## Deferred work

- **The findings item.** `createbook/SKILL.md § 5`, prompt item 12, lists the findings a chapter agent writes, including a new-side term the ledger missed. It could also name an everyday word the boundary does not list. This was left out because it is outside the plan's § 2 and § 3 scope.
- **The writing rules.** `reference/primer.md` and `reference/chapter-prose.md § The reader's knowledge boundary` do not mention narrowed everyday words directly. They now reach them through the boundary's new side, which may be enough on its own.
