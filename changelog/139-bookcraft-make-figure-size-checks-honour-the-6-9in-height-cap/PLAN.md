# bookcraft: make figure size checks honour the 6.9in height cap

Start date: 2026-11-30 15:02:59 MST

## Overview

Two bookcraft figure checks disagree with the printed page. `build-book.py` `svg_legibility`
measures a tall SVG at the full column width, though the height cap (6.9in, 6.4in for wide
figures) prints it narrower, so an SVG can pass the 8pt floor and print under it with no
warning. `render-figures.py` `unique()` treats names differing only by case as distinct, so on a
case-insensitive volume one figure's PNGs overwrite another's while both are reported rendered.
This branch makes both checks match what prints.

The objective is fixed here and is immutable for the life of the branch. Later updates
refresh status only; newly discovered work goes under `## Deferred`, never as new scope.

## About Ticket

Issue: [#139](https://github.com/cjus/cjus-skills/issues/139) — bookcraft: make figure size
checks honour the 6.9in height cap

> Follow-up from #137 (PR #138). Two places where a bookcraft figure check disagrees with the
> printed page.
>
> - **`build-book.py` `svg_legibility` ignores the height cap.** It measures a tall SVG at the
>   full column width, but a figure is capped at 6.9in high (6.4in when wide), so a tall one
>   prints narrower than the column. Such an SVG passes the 8pt check and prints under 8pt, with
>   no warning from the bind. This predates #137.
> - **`render-figures.py` `unique()` treats figure names that differ only by case as
>   distinct.** On a case-insensitive volume, the macOS default, one figure's PNGs replace
>   another's while the run still reports both rendered, so one figure goes unseen before
>   binding.
>
> Pick this up at the next change to `svg_legibility`, the figure height caps, or
> `render-figures.py`.

Relevant code:

- `plugins/bookcraft/skills/makebook/scripts/build-book.py` — `svg_legibility` (~L1890); height
  caps in CSS (`max-height: 6.9in` ~L418, `6.4in` wide ~L441)
- `plugins/bookcraft/skills/makebook/scripts/render-figures.py` — `unique()` (~L178)

## Plan

- [x] Phase 1: `svg_legibility` computes the printed width as `min(column width, cap × aspect)`
      using the 6.9in / 6.4in caps (single source shared with the CSS), and measures text size
      at that width
- [x] Phase 2: a fixture with a tall SVG that passes at column width but prints under 8pt under
      the cap, asserting the bind now warns; plus a wide variant at the 6.4in cap
- [x] Phase 3: `render-figures.py` `unique()` compares names case-insensitively so case-only
      collisions get distinct output names; fixture covering two names that differ only by case
- [x] Phase 4: docs touched where they describe the legibility check or render naming
      (makebook README / references), and existing fixtures still pass

## Open Questions

- ~~Should the height caps become one constant that both the CSS and `svg_legibility` read?~~
  Resolved: yes. `FIGURE_MAX_HEIGHT_IN` / `WIDE_FIGURE_MAX_HEIGHT_IN` already existed for
  `raster_metrics`; `build_css` now writes them into the stylesheet, which stays byte-identical.
- ~~For a case collision, rename (suffix) or fail?~~ Resolved: suffix, as Phase 3 states and as
  `unique()` already did for exact duplicates.

## Status

All four phases done, closing 2026-11-30. 32 of 32 fixtures pass under `--strict`; the new
`height-cap` fixture fails three assertions on main's binder, and the render fixture's `names` case
fails on main's `render-figures.py`. PR #140, CI green on all 10 jobs. Pre-test review and close
review both APPROVE (`pr-review-2026-11-30.md`, `pr-review-2026-11-30-close.md`).

Phase 2 note: the wide variant cannot reach its 6.4in cap. A figure is wide only at
`WIDE_ASPECT` 2.6 or more, so at 7.0in it stands at most 2.7in high. The fixture asserts the
capped measure leaves a wide figure at the full 7.0in instead.

## Deferred

- `svg_legibility` returns a plain 3-tuple; a NamedTuple would name the fields (close review, 🟢).
- APFS also folds Unicode normalization (NFC vs NFD), which `casefold()` in `unique()` does not
  (pre-test review, dropped there as too unlikely).

Triage at close (2026-11-30): all DROP, nothing ticketed. The NamedTuple is a readability
preference with no symptom; the NFC/NFD collision has no plausible occasion; the pre-test review's
question about naming the source file beside a suffixed render predates this branch.
