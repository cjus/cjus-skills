# bookcraft: define the everyday words a subject uses in a narrower sense

Start date: 2026-11-30 16:45:58 MST

Make /createbook's outline and reader test catch everyday words that a subject uses in a
narrower sense, so a book defines each one, or avoids it, before it is bound.

## Changes

### 2026-11-30 16:53:40 MST

- **`createbook/SKILL.md § 2`**: the knowledge boundary's new side lists, on a line of their own, the everyday words the subject uses in a narrower sense. Each one goes on a chapter's Defines or New terms row, or the book avoids the word. The primer's Defines row names them too.
- **`createbook/SKILL.md § 3`**: the gate shows those words on their own line, each with its defining chapter, so the operator can strike one or add one. The reason: the model drafting the outline knows every one of these words in the subject's sense, so it is the worst placed to notice which ones the subject has narrowed.
- **`reference/reader-test.md`**: Stumbles now include a narrowed everyday word and a term met only in passing. A new prompt item 4, "Words it already knew", asks for a list for the whole book, and items 4 to 6 are renumbered 5 to 7. The revision brief checks every word on that list against the term ledger and the boundary. A convention that fixes one name also names the chapter that defines it. Revisers never see the outline, so the session writing the brief makes the outline and glossary changes itself.
- **`updatebook/SKILL.md`**: the boundary's new side moves with the term ledger, in the § 2 "Adds or retires a term" row and in § 4's carry list.
- `NOTES.md § Everyday words in a narrower sense, 2026-11-30` records the trial. Also the README's gate and reader-test paragraphs, and version 1.22.0, a minor bump because the instructions behave differently.
- Fixture suite: 32 passed, 0 failed.

### 2026-11-30 17:01:00 MST

- The close review: APPROVE (`pr-review-2026-11-30-close.md`). Applied its two important findings:
  - The revision brief catches a word first used in an earlier chapter than the one the ledger gives it.
  - `createbook/SKILL.md § 8b` names the "words it already knew" list and the brief's check of it.
- Also from the review: `reader-test.md` now cites "items 3 and 4", and the glossary entry applies only where the book declares a glossary.
- A stray line in `PLAN.md` removed. A script editing the plan had matched a backticked mention of `## Deferred` in the prose instead of the heading.
