# bookcraft: illustrated books, with a figure layout catalog, a render check and screenshots

## Overview

A request for "a book with diagrams and illustrations" used to get few figures, because bookcraft's rules lean the other way. The primer draws diagrams in text, and `/makebook`'s figure pass says the honest answer to "would a picture help?" is usually no. This PR adds an opt-in `"figures": "rich"` setting to `book.json`. Under it, the figure pass gives every concept with a shape a figure and redraws each text diagram as SVG. Without it, nothing changes.

Around the setting, the PR adds:

- a layout catalog, with ten template SVGs to copy;
- `render-figures.py`, which renders every figure in colour and in grey before binding and reports arrowheads that land on text;
- `crop-screens.py`, which crops 2x screen captures to framed panels and reports the size the product's text will print at;
- a fix for tall raster figures, which printed stretched sideways.

The work follows the trial recorded in the ticket, issue #137: a five-chapter primer whose figures were drawn by hand under these rules.

## Key changes

| Area | Files | What changed |
|---|---|---|
| The setting | `createbook/SKILL.md`, `createbook/reference/primer.md`, `makebook/SKILL.md § Optional book.json`, `build-book.py` | `"figures": "rich"`. Step 4 writes it only on request, and the step 3 gate shows it. Chapter writers still draw text diagrams, as the figure pass's brief. The binder refuses any value other than `"rich"`. |
| The figure pass | `makebook/SKILL.md § Deciding where a figure helps`, `updatebook/SKILL.md` | Under "rich": every concept with a shape gets a figure; a linear flow with stages, gates or hand-offs qualifies. A four-step procedure redraws each text diagram as SVG in place, and its sources move to `diagrams/README.md`. The existing limits are kept. |
| Layout catalog | `makebook/references/figure-patterns.md`, `makebook/references/patterns/*.svg` (10) | Geometry for a 720-wide viewBox, with 14px minimum type and at least 28px between boxes an arrow joins. A fixed meaning for each mark, each with a second signal that survives grey. Ten layouts, each with a template. |
| Look before binding | `makebook/scripts/render-figures.py`, `makebook/SKILL.md` step 4 and `§ Diagrams`, `diagram-style.md` | Renders each figure the bind would place at its printed width, in colour and in grey, into a temp folder. Finds figures with the binder's own reading and reports arrowheads on text. Adds two checklist items. |
| Screenshots | `makebook/scripts/crop-screens.py`, `figure-patterns.md § Screenshots` | Crops from a JSON spec onto a framed canvas at least 600 CSS px wide and no more than 1.15 times as tall as wide. Stacks regions, reports print size and DPI, refuses out-of-bounds regions and never overwrites a capture, comparing names case-insensitively for macOS. Sets the rules for capture, cropping, captions and records. |
| Raster stretch | `build-book.py` | `object-fit: contain` on `figure.figure > img`. Raster DPI for figures is now figured from the printed width, so a tall figure is judged at the width the height cap leaves it. |
| Tests | `makebook/fixtures/{patterns,render,screens,raster-aspect}/`, `fixtures/render/pngread.py`, `fixtures/labels/` | Four new `run.sh` fixtures, and a stdlib PNG reader that two of them share. The labels fixture now binds with `"rich"` set and checks both refusals. |
| CI | `.github/workflows/fixtures.yml` | The no-venv `checkers` job allowlists the four new fixtures' skips, exactly as it does `bind/`. |
| Docs | `README.md`, `createbook/NOTES.md`, `plugin.json` | README figures section, fixture count and file list. A NOTES entry splitting what was measured from what was asserted. Version 1.20.1 → 1.21.0. |

## Code examples

The stretch, `plugins/bookcraft/skills/makebook/scripts/build-book.py`:

```css
figure.figure > svg,
figure.figure > img {
  display: block; width: 100%; height: auto;
  max-height: 6.9in; margin: 0 auto;
}
/* added: the capped box keeps the image's own aspect */
figure.figure > img { object-fit: contain; }
```

A 400x900 raster drew at 432x496.5pt, an aspect of 0.870 against the file's 0.444. It now draws at 220.5x496.5pt.

Figure discovery in `plugins/bookcraft/skills/makebook/scripts/render-figures.py` reuses the binder's reading rather than its own:

```python
for ch in bb.load_chapters(folder, book):
    html = ch["body_html"]
    html = bb.SVG_FENCE_RE.sub(lambda m: stash(bb.html_mod.unescape(m.group(1)).strip()), html)
    html = bb.SVG_PARA_RE.sub(lambda m: stash(m.group(1)), html)
    html = bb.SVG_BARE_RE.sub(lambda m: stash(m.group(1)), html)
    for m in bb.IMG_PARA_RE.finditer(html):
        ...  # skip rasters and slides, as figurize does; read each SVG once
```

A crop's canvas widens rather than shrinking the screen, `plugins/bookcraft/skills/makebook/scripts/crop-screens.py`:

```python
width = max(MIN_CANVAS_PX, math.ceil(inner_w + 2 * PAD_PX))
height = math.ceil(sum(r[3] for r in regions) + PAD_PX * (len(regions) + 1))
if height > MAX_TALL * width:          # 1.15: the 6.9in cap over the 6.0in column
    width = math.ceil(height / MAX_TALL)
```

## Plan alignment

All seven phases in `PLAN.md` are delivered, and every acceptance item copied from the ticket is ticked.

**Delivered as planned:** the setting; the figure pass under "rich"; the catalog and its ten templates; the render check with its two checklist items; screenshot cropping and its rules; the raster fix and its fixture; README, version and notes.

**Deviations, each recorded in `CHANGELOG.md`:**

- **The binder refuses a misspelt `"figures"` value.** The ticket asked only for documentation. Without the refusal, a typo would read as absent and leave the book with the sparse figure pass nobody chose.
- **Raster DPI changed along with the stretch.** Once tall rasters stopped stretching, the DPI check, which assumed the full column width, under-reported them by about half. Figures now use the printed width; slides keep the old calculation.
- **`render-figures.py` reports arrowheads on text automatically.** The ticket asked for a render to look at. The automatic report covers the defect the trial caught, and lines past their box are left to the eye.
- **The arrowhead in the catalog is sized in user space.** The existing `figure-template.svg` sizes its marker by the stroke, which doubles the head on a 2px line. The catalog explains this, and the template is left as it is.
- **Two review rounds changed both scripts.** `crop-screens.py` no longer writes over a capture, even through a name that differs only by case. `render-figures.py` finds figures the binder's way, places arrowheads from their marker (`viewBox` included) and honours the height cap.

**Open question resolved:** by the operator, the renderer is the binder's existing Playwright Chromium, so no dependency was added.

## Testing

**Automated:** `plugins/bookcraft/scripts/test-fixtures.sh` passes 31 of 31 locally with the venv. Without a venv, as the `checkers` CI job runs, it passes 23 with 8 skipped, all on the allowlist. Each new assertion was also checked to fail where it should:

- the patterns fixture against templates broken on purpose;
- the raster fixture against the binder without the CSS line;
- the arrowhead check with the head geometry zeroed;
- the overwrite cases against each earlier `crop-screens.py`;
- the `viewBox` arrowhead case against the previous `render-figures.py`.

| Fixture | Asserts |
|---|---|
| `makebook/fixtures/patterns/` | Catalog and templates match; scaffolding; no type under 14px; markers in user space; every arrow ends in at least 20px of segment; all ten bind with no 8pt warning and render with no arrowhead on text |
| `makebook/fixtures/render/` | Exactly the figures the bind places (slides, `./` slide paths, nested fences and indented code excluded); printed widths 576, 672 and 397 CSS px; grey renders hold no colour; two arrowhead warnings, one reachable only by a head placed from its marker and one only by reading `refX` in its marker's `viewBox` units; nothing written into the book; a missing file exits 1 |
| `makebook/fixtures/screens/` | Pixel-exact crops (panel colour to its edge, frame, canvas); stacking; the 1.15 widening; the wide measure; print sizes and warnings; out-of-bounds and missing captures refused; no crop written over its capture or an earlier crop, including through a name differing only by case |
| `makebook/fixtures/raster-aspect/` | Drawn sizes read from the PDF content stream: the tall raster at its own aspect, 6.9in high, narrower than the column; the wide raster at full width; the DPI line |
| `makebook/fixtures/labels/` | Binds with `"rich"`; refuses `"Rich"` and `true` |

**By hand:**

1. Set `"figures": "rich"` in a book with text diagrams, run `/makebook`'s figure pass, and check that each text diagram is redrawn and recorded in `diagrams/README.md`.
2. Run `render-figures.py` on the book and open both PNGs of a few figures.
3. Crop a real 2x capture with `crop-screens.py` and compare its print-size line against the bound page.

**Edge cases considered:** a figure placed twice renders once. A raw SVG inside a paragraph is found, as the binder finds it. A wide figure renders at 7.0in, and a tall one under its cap. A crop past its capture's edge is refused rather than framing empty canvas. Two crops sharing a name are refused.

## Impact assessment

- **Size:** 43 files changed, 2,922 lines added and 21 removed, before the close's own commit. About 530 of the additions are this plan folder: plan, changelog, this summary and two reviews.
- **Dependencies:** none added. Both scripts use the Playwright Chromium the binder already installs, and the fixtures read PNG and PDF files with the stdlib and the existing `pypdf`.
- **Breaking changes:** none for a book without the key. Two binder behaviours change for existing books:
  - a raster figure taller than about 1.15:1 now prints at its own aspect, narrower than the column, where it used to be stretched;
  - such a figure's reported DPI rises to the true value.

  A `book.json` carrying a `"figures"` value other than `"rich"` now stops the bind, but no such key existed before.
- **Version:** bookcraft 1.21.0.

## Assertions

The repo configures no assertions file (`docs.assertionsFile` is `null`), so there is no assertion audit.

## Deferred work

Three items are parked under `## Deferred` in `PLAN.md`.

The first is a bind-time warning for a text diagram left unredrawn in a "rich" book. It would need a heuristic to tell a drawing from program output, and false positives on real output would be noise, so the procedure says to read the chapters' fenced blocks instead.

The second is from the review and predates this branch. The binder's own SVG legibility check ignores the 6.9in height cap, so a tall SVG can pass the 8pt check and print under it. `render-figures.py` now shows such a figure at its true size, but the bind's warning still misses it.

The third, also from the review, is that `crop-screens.py` frames a capture whose header gives a size but whose bytes do not decode, and reports it as `ok`.
