# bookcraft: illustrated books, with a figure layout catalog, a render check and screenshots

Start date: 2026-11-30 13:26:48 MST

## Overview

An opt-in `"figures": "rich"` setting for an illustrated book, with a layout catalog and template SVGs, a render check that looks at each figure in colour and grey before binding, screenshot cropping, and a fix for raster figures that print stretched. Without the setting, the figure pass behaves as it does now.

The objective is fixed here and is immutable for the life of the branch. Later updates
refresh status only; newly discovered work goes under `## Deferred`, never as new scope.

## Plan

- [x] Phase 1: the setting — `book.json` `"figures": "rich"`, written by `/createbook` step 4; `primer.md` device rule; `makebook/SKILL.md § Optional book.json`
- [x] Phase 2: the figure pass under "rich" — a figure for every concept with a shape, text diagrams redrawn as SVG, existing limits kept
- [x] Phase 3: the layout catalog — `figure-patterns.md` (geometry, mark meanings, ten layouts), template SVGs under `makebook/references/patterns/`, pointers from `diagram-style.md` and `§ Diagrams`
- [x] Phase 4: look before binding — `render-figures.py` (colour and grey PNGs), makebook step 4 runs it, two new checklist items
- [x] Phase 5: screenshots — `crop-screens.py` (framed crops, width and aspect limits, print-size report, stacked regions), `figure-patterns.md § Screenshots`
- [x] Phase 6: raster stretch — `object-fit: contain` on `figure.figure > img` in `build-book.py`, plus a tall-raster aspect fixture
- [x] Phase 7: housekeeping — plugin README, version bump, changelog entry

## Deferred

- A bind-time warning for a text diagram left in a book declaring `"rich"`. Telling a drawing from program output needs a heuristic, such as box-drawing characters or `-->` in a fence with no language, and a false positive on real output would be noise. Phase 2 leaves the check to reading the chapters. (Meant to be recorded in Phase 2; the edit that should have added this section did nothing, and the 2026-11-30 review round caught it.)
- The binder's SVG legibility check ignores the 6.9in height cap (`build-book.py:svg_legibility`), so a tall SVG can pass the 8pt check and print under it. Found by the 2026-11-30 review; it predates this branch. `render-figures.py` now renders under the cap, so the PNG shows the true size even where the bind's check does not.
- `crop-screens.py` frames a capture whose bytes do not decode as an image, and reports it `ok`. Its header gives a size, so it passes validation. Found by the 2026-11-30 review.
- `render-figures.py`'s `unique()` treats names differing only by case as distinct, so on macOS one figure's PNGs replace another's and the run still reports both rendered. Nothing is lost, since renders are rebuilt each run, but one figure goes unseen. Found by the second close-gate review.
- A crop name differing from its capture only by Unicode normalisation (accent encoding) may still pass the overwrite guard; not reproduced. A marker with `preserveAspectRatio="none"` or a keyword `refX` is mis-measured by the arrowhead check. A crop name holding a NUL character raises a traceback, not a FAIL line. All from the second close-gate review, which marked them DROP.

**Triage at `/pr:close`, 2026-11-30:** the height-cap legibility item and the case-only `unique()` item are filed together as #139 (operator's choice). The rest are dropped.

## Open Questions

- ~~What renders SVG to PNG in `render-figures.py`?~~ Resolved 2026-11-30 by the operator: the binder's existing Playwright Chromium, with a CSS `grayscale(1)` filter for the grey render. `crop-screens.py` frames its crops the same way, so neither script adds a dependency.

## About Ticket

Issue #137: bookcraft: illustrated books, with a figure layout catalog, a render check and screenshots

A request for "a book with diagrams and illustrations" gets few figures today, because the rules lean the other way. `createbook/reference/primer.md` tells a primer to draw "a small diagram drawn in text, in a fenced block". `makebook/SKILL.md § Deciding where a figure helps` says "The goal is not a figure per chapter" and "The honest answer is usually no". Those rules suit a book that should be sparing with figures. They don't suit a reader or a reviewer who asked for the material to be easier to take in, and the result is ASCII maps where a drawn figure was wanted.

This ticket adds an opt-in setting for an illustrated book. It also adds a catalog of the layouts that worked, a check that looks at each figure before binding, screenshot support, and a fix for raster figures that print stretched. Without the setting, the figure pass behaves as it does now.

## The setting

- [x] `book.json` takes `"figures": "rich"`. `/createbook` writes it at step 4 when the argument or the operator asks for diagrams, illustrations or screenshots. When it is absent, nothing changes.
- [x] `primer.md`'s rule on choosing a device says that under `"figures": "rich"`, the figure pass redraws a text diagram as SVG. Chapter writers keep drawing it plainly and saying what it shows.
- [x] `makebook/SKILL.md § Optional book.json` documents the key.

## The figure pass under "rich"

- [x] Every concept with a shape gets a figure, not only the shapes a reader can't hold in their head. Most chapters get at least one.
- [x] Every fenced text diagram is redrawn as an SVG figure that replaces the block and its provenance mark. The paragraph around it changes only where it described the text drawing.
- [x] The existing limits still hold: no figure restates a table, none decorates, and none draws a fact the prose and its sources don't hold.

## A layout catalog

- [x] `makebook/references/figure-patterns.md` sets the shared geometry for a 720-wide viewBox: type sizes, box sizes, and at least 28px between boxes an arrow joins.
- [x] The same file fixes what each mark means: blue for a step, amber for a gate or a sign-off, dashed grey for a way off the main path or something not built yet, and red only with a word or an X.
- [x] It describes ten layouts:
  - a path with gates and exits
  - a snaking pipeline
  - a two-sided swimlane
  - nested scope
  - converging sources
  - a side-by-side analogy
  - a fan-in trace
  - stages with group brackets
  - steps by role
  - a status map
- [x] Each layout gets a generic template SVG under `makebook/references/patterns/`, as a starting point like `figure-template.svg`.
- [x] `diagram-style.md` and `makebook/SKILL.md § Diagrams` point to the catalog.

## Look before binding

- [x] `makebook/scripts/render-figures.py` renders each SVG to PNG in colour and in grey. Step 4 of the makebook procedure runs it and looks at both images before binding.
- [x] `diagram-style.md`'s checklist adds two items: no arrowhead over text and no line past its box, in both renders.

## Screenshots

- [x] `makebook/scripts/crop-screens.py` crops 2x captures to the panels a spec names. Each crop is framed on a canvas at least 600 CSS px wide, and the canvas is never more than 1.15 times as tall as it is wide. The script reports the size the product's own text will print at.
- [x] A spec entry can stack several regions of one capture, each framed.
- [x] `figure-patterns.md § Screenshots` sets the rules. Capture at 2x in a light theme on demonstration data. Crop to the panel the paragraph discusses. Caption in the screen's own words. Record each capture's product version, data and scenario in `diagrams/README.md`.
- [x] Capturing stays with the operator's own tooling, since it depends on the product.

## Raster figures print stretched

- [x] `build-book.py` gives raster figures (`figure.figure > img`) `object-fit: contain`. Today the rule `width: 100%; height: auto; max-height: 6.9in` stretches any raster taller than about 1.15:1.
- [x] A fixture binds a tall raster and checks that the drawn aspect equals the file's own.

## Housekeeping

- [x] The plugin README lists the setting and the two new scripts.
- [x] Bump the version and add a changelog entry.

## Evidence from a trial

A five-chapter primer was bound with three text diagrams and no other figures. Its reviewer asked for more diagrams and for screenshots of the product's screens. The figures were then drawn by hand under the rules above.

| Measure | Before | After |
|---|---|---|
| Figures | 0, plus 3 diagrams drawn as text | 10 SVG diagrams and 14 screenshots |
| Pages | 42 | 59 |
| Prose words | 5,446 | 5,446 |
| Diagram labels under 8pt | none (no SVG figures) | none |
| Screenshots under 150 DPI | none (no screenshots) | none |

- **Where the time went:** the figure pass, not the chapters. Prose changed by one sentence, which had described a text diagram.
- **What rendering caught before binding:**
  - arrowheads landing on the next box's text where boxes stood 16px apart;
  - screenshot crops that clipped a panel's border.
- **How screenshot text printed:** crops 450 to 800 CSS px wide printed the product's 13px text at about 7 to 9.5pt. Two crops near 1,000 px printed it near 6.5pt.
- **The stretch, measured in Chromium with the binder's CSS:** a 400×900 raster drew at 576×662 CSS px, an aspect of 0.87 against the file's 0.44. With `object-fit: contain` it drew at 294×662, its true aspect. A wide raster (900×400) drew the same either way.
- **What couldn't be shown:** the open list of a native select menu didn't appear in any page screenshot, so the figure showed what the menu changes instead.
