# bookcraft: open every chapter with a summary of what it covers

Start date: 2026-11-30 17:49:19 MST

Ticket: #143

## Overview

Make a `## In short` chapter summary the rule for every new book in every profile: required for
a primer, on by default for narration, and addable to an existing book through `/updatebook`.
The rule against recapping earlier chapters stays.

The objective is fixed here and is immutable for the life of the branch. Later updates
refresh status only; newly discovered work goes under `## Deferred`, never as new scope.

## Plan

- [x] Phase 1: Primer profile
  - [x] `primer.md`: replace "Never open by promising what the reader will learn" with a required `## In short` directly under the H1; keep "Never open by summarising earlier chapters" (this chapter only, no carried-in line)
  - [x] Summary follows `guide.md § In short`: first sentence says what the chapter covers and where it sits; the rest says what it settles, a defined term may appear with a short definition in the same clause; about 120 words or five sentences at most; no sentence reused from the chapter
  - [x] The opening move the outline assigns comes after the summary and never repeats it
  - [x] `createbook/SKILL.md`: step 4 writes `"overview": true` for a new primer; step 6 writes the summaries from the finished chapters, as for a guide; passages saying a primer leaves `overview` out change to match
  - [x] `check-book.sh`: stop refusing a primer that declares `overview`; accept `## In short` as the first H2 directly under the H1 when the book has no chapter header table
- [x] Phase 2: Narration
  - [x] `overview` defaults to `true` for a new narration book; a book that declares nothing passes as it does today
- [x] Phase 3: Existing books
  - [x] `/updatebook`: an instruction to add the summaries sets `"overview": true` and writes `## In short` into every chapter in one run
- [x] Phase 4: Reading budget and the reader test
  - [x] The summary counts toward the read time; `createbook/SKILL.md § Sizing the book` allows for it when sizing a primer
  - [x] `reader-test.md § Its prompt carries`: Stumbles gains "a chapter that began without saying what it was for"
- [x] Phase 5: Housekeeping
  - [x] Fixtures: a primer with `## In short` passes; a primer chapter without one fails when the book declares `overview`
  - [x] `NOTES.md` records the trial
  - [x] Changelog entry and version bump

## About Ticket

A reader new to a subject meets a primer chapter's opening example before learning what the chapter is for. The primer profile forbids telling them. `primer.md` says "Never open by promising what the reader will learn", and `check-book.sh` refuses a primer that declares `overview`.

The guide profile already solves this: `## In short` is required and comes before the prose. Narration has the same section as an opt-in. This ticket makes a chapter summary the rule for every new book in every profile. The rule against recapping earlier chapters stays.

### Evidence from a trial

| Profile | Summary before the prose today |
|---|---|
| guide | `## In short`, required |
| narration | `## In short`, only where the book declares `overview` |
| primer | Not allowed, and `check-book.sh` refuses `overview` |

| | |
|---|---|
| The book | A five-chapter primer for a newcomer, with a 45-minute reading budget |
| Openings | A scene, a refusal on screen, a verdict on screen, a question, and a wrong assumption. None says what its chapter covers |
| Chapter 3 | Opens on a section headed "A verdict before anyone has asked" and a screen's verdict on a file: a percentage, a status in capitals, four counts and the definition of a pass rate. The title names the chapter's scope in two terms the chapter has yet to define |
| First reader | "Every chapter opens on a scene ... by chapter 3 the pattern is visible." Chapter 3's opening used three terms before the chapter explained them |
| Found by | A human reader after binding: the reader is left guessing what the chapter will be about |
| Recorded rationale | `NOTES.md § The primer profile, 2026-11-18` explains why the outline assigns openings: seven of eight trial chapters opened by recapping earlier ones. It records no finding against a summary of the chapter itself |
| Cost | At most about 600 words across five chapters, about 3.5 minutes at 175 words a minute, in a book that already used 44 of its 45 minutes |

## Open Questions

- ~~Narration default~~ Resolved 2026-11-30: `/createbook` writes `"overview": true` into a new narration book's `book.json`; `check-book.sh` is unchanged for a book that declares nothing (Phase 2's own wording rules out the checker defaulting it).
- ~~Version bump~~ Resolved 2026-11-30: the bookcraft plugin version only (1.22.0 → 1.23.0), as #138, #140 and #142 did; the marketplace manifest carries no bookcraft version.

## Deferred
