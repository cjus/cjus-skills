# bookcraft: define the everyday words a subject uses in a narrower sense

Start date: 2026-11-30 16:45:58 MST

## Overview

Make /createbook's outline and reader test catch everyday words that a subject uses in a
narrower sense, so a book defines each one, or avoids it, before it is bound. Covers the
knowledge boundary in `createbook/SKILL.md`, the reader prompt, its reading notes and the
revision brief in `reader-test.md`, and the term row in `updatebook/SKILL.md`.

The objective is fixed here and is immutable for the life of the branch. Later updates
refresh status only; newly discovered work goes under `## Deferred`, never as new scope.

## Plan

- [x] Phase 1: knowledge boundary (`createbook/SKILL.md` § 2 and § 3)
- [x] Phase 2: reader test (`reader-test.md`: Stumbles, words the reader already knew, revision brief)
- [x] Phase 3: `updatebook/SKILL.md` § 2 term row
- [x] Phase 4: `NOTES.md` trial record, changelog entry, version bump

Status, 2026-11-30: complete. Implemented in `e074a12`. The close review approved it, and
its two important findings were applied in the close commit: a word used before its defining
chapter, and § 8b's outline of the reader test. Fixture suite 32/0.

## Open Questions

- None yet.

## About Ticket

Issue #141: bookcraft: define the everyday words a subject uses in a narrower sense

A primer for a newcomer used "scanner" 15 times across all five chapters and in 4 of its 10 figures, and never defined it. A human reader found the gap after the book was bound.

Each safeguard missed it for its own reason:
- **The writing rule.** `primer.md` says "Define a new term when you first use it". That rule only reaches the terms the outline gives a chapter.
- **The outline.** `createbook/SKILL.md § 2` gives a chapter the terms on the new side of the reader's knowledge boundary: "Every term on the new side of the knowledge boundary that the book uses sits on some chapter's row". "Scanner" was on neither side. It looks like an everyday word, but the book used it for one specific kind of program.
- **The reader test.** This is the backstop, but its reader is a model that already knows the word. A passing clause about scanners read as enough.

No script can tell which everyday words a subject uses in a narrower sense, so the fix belongs in the outline and reader-test instructions. It builds on the reader test from https://github.com/cjus/cjus-skills/issues/129.

## The knowledge boundary names the subject's everyday words

- [x] `createbook/SKILL.md § 2`: the boundary's new side also lists everyday words the subject uses in a narrower sense, such as run, scan, commit or finding, wherever the book uses them. Each one goes on a chapter's Defines row, or the book avoids the word.
- [x] `createbook/SKILL.md § 3`: the gate shows these words on their own line under the boundary, so the operator can strike or add one.

## The reader lists what it took from outside the book

- [x] `reader-test.md § Its prompt carries`, under Stumbles: add an everyday word the book uses in a narrower sense without saying so. A term met only in passing, inside a sentence about something else, counts as unexplained.
- [x] The reading notes gain a list of words the reader already knew. Each entry is a word whose meaning in this book the reader took from its own knowledge rather than from the book, with where it first appears. Revisers check each one against the term ledger.

## A naming decision reaches the term ledger

- [x] `reader-test.md § The revision brief`: when a book-wide convention fixes one name for a thing, the brief also names the chapter that defines it. The term then goes on that chapter's Defines row and into the glossary.
- [x] `updatebook/SKILL.md § 2`, the "Adds or retires a term" row: the knowledge boundary's new side moves with the term ledger and the glossary.

## Housekeeping

- [x] `NOTES.md` records the trial below.
- [x] Changelog entry and version bump.

## Evidence from a trial

| | |
|---|---|
| Uses of "scanner" | 15, in all five chapters, and in 4 of the 10 figures |
| First use | Chapter 1, in a sentence about what the subject's standard is not. Chapter 2 used the word again before chapter 3 said anything about the tool |
| Knowledge boundary | 31 terms on the new side; "scanner" on neither side |
| Term ledger and glossary | No row and no entry, although three glossary definitions used the word |
| First reader | Noted that the book called one tool "scanning tool", "scanner" and "tool", and that a screen's word "collector" was never explained |
| Revision brief | Fixed "scanner" as the one name for the tool. It assigned no definition and added no ledger row |
| Second reader | Repeated the book's passing clause in its own answers and flagged nothing |
| Found by | A human reader, after binding |
| Fix | One sentence in chapter 1 defining the word in bold, plus the term ledger, the glossary, the index term list and the knowledge boundary |

## Deferred

- `createbook/SKILL.md § 5` prompt item 12 lists the findings a chapter agent writes, "a new-side term the ledger missed" among them. It could name an everyday word the boundary does not list as a finding too. Left out because it is outside § 2 and § 3.
- `reference/primer.md` and `reference/chapter-prose.md § The reader's knowledge boundary` are the writing rules a chapter agent follows. Neither mentions everyday words in a narrower sense. They reach them now only through the boundary's new side, which may be enough.
