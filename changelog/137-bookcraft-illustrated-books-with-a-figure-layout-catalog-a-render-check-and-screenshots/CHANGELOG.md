# bookcraft: illustrated books, with a figure layout catalog, a render check and screenshots

Start date: 2026-11-30 13:26:48 MST

An opt-in `"figures": "rich"` setting for an illustrated book, with a layout catalog and template SVGs, a render check that looks at each figure in colour and grey before binding, screenshot cropping, and a fix for raster figures that print stretched. Without the setting, the figure pass behaves as it does now.

## Changes

### 2026-11-30: Phase 1, the setting

- `book.json` takes `"figures": "rich"`. `/createbook` writes it at step 4 only on request, shows it at the step 3 gate, and says at step 9 that text diagrams are drafts. `primer.md`: writers keep drawing text diagrams, as the figure pass's brief. `makebook/SKILL.md § Optional book.json` documents the key.
- **Decision:** the binder refuses any value but `"rich"`, as it does for `"edition"`. The `labels` fixture binds with it and checks both refusals.
- **Decision (operator):** both new scripts use the binder's Playwright Chromium, so there is no new dependency.

### 2026-11-30: Phase 2, the figure pass under "rich"

- `makebook/SKILL.md § Deciding where a figure helps`: every concept with a shape gets a figure. The existing limits are kept, except that a linear flow with stages, gates or hand-offs now qualifies. `updatebook` reports text diagrams in a rewritten "rich" chapter as due for the pass.
- **Decision:** a redrawn diagram's sources move to `diagrams/README.md`, which `check-book.sh` already treats as a figure's provenance. No checker changes, and no tag moves. Text diagrams are found by reading; a warning for leftovers is deferred.

### 2026-11-30: Phase 3, the layout catalog

- `figure-patterns.md`: 720-wide geometry with 14px minimum type and at least 28px between joined boxes, a fixed meaning for each mark with a grey-safe second signal, a table for choosing a layout, and ten layouts. Ten templates are under `patterns/`; each was rendered in colour and grey and looked at, which caught a swimlane box on its lane border.
- **Decision:** arrowheads use `markerUnits="userSpaceOnUse"` and `refX="10"`, because `figure-template.svg`'s stroke-scaled marker doubles on a 2px line. The template is left as it is.
- **Decision:** the templates were generated once by a scratch script and are committed as plain SVG. The script is not committed.
- Patterns fixture: catalog/template match, scaffolding, the 14px floor, user-space markers, at least 20px of final segment, and all ten bind with no 8pt warning. Each static check was shown to fail on a broken template. `diagram-style.md` and `§ Diagrams` point to the catalog.

### 2026-11-30: Phase 4, look before binding

- `render-figures.py` renders each figure at its printed width, as `<name>.png` and `<name>.grey.png`, into a temp folder (or `--out`), never into the book. It reports arrowheads on text as WARN, which doesn't change the exit code; an unrenderable figure exits 1. Lines past a box are left to the eye. Figure discovery and the head placement were reworked in the review round below.
- **Decision:** it loads `build-book.py` for its measures, wide rule and book model.
- Makebook step 4 runs it. `§ Diagrams` gains **Look before binding**, and `diagram-style.md` adds two checklist items. Render fixture: figure set, widths, grey with no colour, the expected warning, nothing written into the book, a missing file exits 1. The patterns fixture also renders the ten templates.

### 2026-11-30: Phase 5, screenshots

- `crop-screens.py` crops 2x captures to the CSS-px regions a JSON spec names. It stacks regions and frames each crop on a canvas at least 600 px wide. It reports print size and DPI with a warning under 8pt, and refuses out-of-bounds regions and missing captures while still writing the rest.
- **Decision:** a canvas that would be more than 1.15 times as tall as wide is widened, never resampled; 1.15 is the 6.9in cap over the 6.0in column. Chromium composes the crops at the capture's scale, and the print size uses the binder's measures and wide rule.
- `figure-patterns.md § Screenshots` sets the rules. Screens fixture: pixel-exact crops, stacking, the widening to 825x948, the wide measure, print sizes and warnings, and the refusals. The PNG decoder is shared as `fixtures/render/pngread.py`.

### 2026-11-30: Phase 6, raster stretch

- `object-fit: contain` on `figure.figure > img`. Reproduced first: a 400x900 raster drew at 432x496.5pt, aspect 0.870 against 0.444. It now draws at 220.5x496.5pt. SVGs and the EPUB need nothing.
- **Decision:** `raster_metrics(capped=True)` figures a tall figure's DPI from its printed width, so the test raster reads 130 DPI, needing 460px, where it read 67. Slides are unchanged, and the caps are named constants. The raster-aspect fixture reads drawn sizes from the PDF content stream and fails without the CSS line.

### 2026-11-30: Phase 7, housekeeping

- The README covers the setting, catalog and both scripts. It also fixes a stale fixture count ("Ten", when `main` had thirteen; now seventeen) and no longer calls `bind/` the only toolchain fixture. Version 1.20.1 → 1.21.0. `createbook/NOTES.md § Illustrated books` splits what was measured from what was asserted.

### 2026-11-30: review round (pr-review-2026-11-30.md)

- **Blocking, fixed:** a crop could replace its own capture, or another crop with the same name. Both are refused now, and the fixture checks the capture with `cmp`.
- **Decision:** `render-figures.py` now finds figures with the binder's own reading (`load_chapters`, then `figurize`'s four patterns in order). That fixes the nested fence, `./` slide and indented-code mismatches, which the render fixture now covers.
- Fixed: the arrowhead head is placed from `markerWidth` and `refX` along the path's last direction, and the test now fails if that geometry is zeroed. Tall SVGs render at `min(measure, cap × aspect)`, so the fixture's 720x1200 figure renders at 397 px.
- CI: the no-venv `checkers` job allowlists the four new fixtures' skips, and its stale comment is updated. Two doc suggestions were taken.
- Fixed in passing: PLAN.md had never had its `## Deferred` section, because the Phase 2 edit matched the Overview's mention of the heading. It does now.

### 2026-11-30: close-gate review round (pr-review-2026-11-30-close.md)

- **Blocking, fixed:** on macOS's case-insensitive volume, a crop named `Settings` still overwrote `settings.png`. **Decision:** paths are now compared resolved and case-folded, which errs toward refusing. The fixture adds `SCREEN` on `screen.png` and a `Dup` after `dup`; the previous script fails it.
- Fixed: a marker with its own `viewBox` has `refX` in viewBox units, now scaled by `markerWidth` over the viewBox width. `viewbox-arrow.svg` is reported now and was missed before.
- The second close-gate review (`pr-review-2026-11-30-close-2.md`) approved. Its suggestions and deferred items are parked in PLAN.md.
