# bookcraft: make figure size checks honour the 6.9in height cap

Start date: 2026-11-30 15:02:59 MST

Make the bind's figure checks agree with the printed page: `svg_legibility` measures a tall SVG
at the width it actually prints at under the 6.9in (6.4in wide) height cap, and
`render-figures.py` stops treating figure names that differ only by case as distinct.

## Changes

### 2026-11-30 15:14:28 MST

- `svg_legibility` takes `capped`, as `raster_metrics` does, and figures pass it: the measure is
  `min(column, cap × 72 × aspect)`. Slides pass nothing, since a slide has no height cap; capping
  them would report a 10.7pt slide label at 6.2pt.
- The legibility warning notes "held to 6.9in high" when the cap set the width, because a figure
  failing for being tall is fixed by drawing it shorter, not only by larger type.
- `build_css` writes `FIGURE_MAX_HEIGHT_IN` / `WIDE_FIGURE_MAX_HEIGHT_IN` into the stylesheet in
  place of the `6.9in` / `6.4in` literals. Checked byte-identical to main's at 11.8, 14 and 17pt.
- The wide cap is unreachable while `WIDE_ASPECT` is 2.6 (a wide figure is at most 2.7in high).
  Applied anyway so the checks follow the stylesheet; the fixture asserts it changes nothing.
- New fixture `makebook/height-cap`: also reads each label's printed size out of the PDF and
  holds it to the reported size within 0.05pt, so the formula is checked against the print.
- `unique()` in `render-figures.py` claims output files, compared case-folded: `clash` after
  `Clash` becomes `clash-2`. It also catches a figure named `x.grey`, whose colour render would
  have been `x`'s grey one: the same overwrite, so fixed in the same function.
- CI's checkers-floor job allowlists the new fixture's no-venv skip, as for raster-aspect.
- bookcraft bumped to 1.21.1.

### 2026-11-30 15:24:01 MST

- Pre-test review (pr-review-2026-11-30.md): APPROVE, no critical or important findings.
- Took both suggestions: `svg_legibility` now returns the cap it applied as a third value, so
  `emit` no longer repeats the cap decision to note "held to 6.9in high"; and the three prose
  spots spliced without reflow (SKILL.md, diagram-style.md, the fixtures.yml comment) are rewrapped.
- Dropped, as the review did: Unicode normalization collisions on APFS (NFC vs NFD) are outside
  what `casefold()` covers and too unlikely to ticket.
- 32 of 32 fixtures pass under --strict after the changes.
