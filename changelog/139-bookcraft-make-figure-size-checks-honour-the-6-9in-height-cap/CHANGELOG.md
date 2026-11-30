# bookcraft: make figure size checks honour the 6.9in height cap

Start date: 2026-11-30 15:02:59 MST

Make the bind's figure checks agree with the printed page: `svg_legibility` measures a tall SVG
at the width it actually prints at under the 6.9in (6.4in wide) height cap, and
`render-figures.py` stops treating figure names that differ only by case as distinct.

## Changes

### 2026-11-30 15:14:28 MST

- `svg_legibility` takes `capped`, as `raster_metrics` does, and measures at
  `min(column, cap × 72 × aspect)`. Figures pass it; slides do not, having no height cap.
- The legibility warning adds "held to 6.9in high" when the cap set the width, since a figure
  failing for being tall is fixed by drawing it shorter.
- `build_css` writes the two cap constants into the stylesheet in place of literals;
  byte-identical to main's at 11.8, 14 and 17pt.
- The wide cap is unreachable while `WIDE_ASPECT` is 2.6; applied anyway, and the fixture shows it
  changes nothing.
- New fixture `makebook/height-cap`, which also holds each label's size read from the PDF to the
  reported size within 0.05pt.
- `unique()` claims output files case-folded (`clash` after `Clash` becomes `clash-2`), and so
  also catches a figure named `x.grey` overwriting `x`'s grey render.
- CI's checkers-floor job allowlists the new fixture's no-venv skip. bookcraft 1.21.1.

### 2026-11-30 15:24:01 MST

- Pre-test review APPROVE. Took both suggestions: `svg_legibility` returns the cap it applied, so
  `emit` no longer repeats the decision; three spliced prose spots rewrapped.
- NFC vs NFD name collisions dropped as too unlikely. 32 of 32 fixtures pass.
