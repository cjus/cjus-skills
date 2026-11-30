# bookcraft: make figure size checks honour the 6.9in height cap

## Overview

Two of bookcraft's figure checks disagreed with the printed page. The bind's legibility check
measured every SVG figure at the full column width, but the stylesheet caps a figure at 6.9in high
and draws a tall one at its own aspect inside the cap, so it prints narrower than the column. A
300x600 figure with 8px labels read 11.5pt to the check and printed at 6.6pt, under the 8pt floor,
with no warning. Separately, `render-figures.py` treated figure names that differ only by case as
distinct, so on a case-insensitive volume (the macOS default) one figure's PNGs replaced another's
while the run reported both rendered.

This branch makes both checks match what prints. The legibility check now measures a figure at the
width the height cap leaves it, says so in the warning, and leaves slides alone, since a slide has
no height cap. The stylesheet takes its cap values from the same constants the checks use. The
render script now claims each figure's output files case-insensitively, and also catches a figure
named `x.grey`, whose colour PNG would have overwritten figure `x`'s grey one.

## Key changes

- `plugins/bookcraft/skills/makebook/scripts/build-book.py`
  - `svg_legibility` takes `capped` (as `raster_metrics` already did) and returns a third value, the
    cap in inches when it set the width.
  - Figures pass `capped=True`; the slide path passes nothing.
  - The legibility warning appends "held to 6.9in high" for a figure the cap decided.
  - `build_css` writes `FIGURE_MAX_HEIGHT_IN` and `WIDE_FIGURE_MAX_HEIGHT_IN` into the stylesheet
    in place of the `6.9in` / `6.4in` literals. The output is byte-identical to main's.
- `plugins/bookcraft/skills/makebook/scripts/render-figures.py`: `unique()` tracks claimed output
  files (`<name>.png`, `<name>.grey.png`), case-folded.
- `plugins/bookcraft/skills/makebook/fixtures/height-cap/` (new): binds five figures the cap
  decides, or does not, and holds the reported sizes to the sizes read out of the PDF.
- `plugins/bookcraft/skills/makebook/fixtures/render/`: a `names` case with `Clash.svg`,
  `clash.svg` and `Clash.grey.svg` in three folders.
- `.github/workflows/fixtures.yml`: the checkers-floor job, which has no binder venv, allowlists
  the new fixture's skip, as it does for `raster-aspect`.
- Docs: `references/diagram-style.md` (the sizing rule, with the capped measure and a note on the
  new warning text), `SKILL.md` (render naming, and tall figures), the plugin `README.md`.
- `plugins/bookcraft/.claude-plugin/plugin.json`: 1.21.0 to 1.21.1.

## Code examples

The measure, in `build-book.py` `svg_legibility`:

```python
measure_pt = WIDE_MEASURE_PT if wide else COLUMN_MEASURE_PT
held = None
if capped and nums[3] > 0:
    cap_in = WIDE_FIGURE_MAX_HEIGHT_IN if wide else FIGURE_MAX_HEIGHT_IN
    under_cap = cap_in * 72.0 * nums[2] / nums[3]
    if under_cap < measure_pt:
        measure_pt, held = under_cap, cap_in
return smallest * measure_pt / nums[2], nums[2], held
```

The warning, before and after, for the same tall figure:

```
before:  (nothing reported; measured at 11.5pt)
after:   Figure 1.2: smallest label 6.6pt (viewBox 300 wide, held to 6.9in high) - A tall figure ...
```

`render-figures.py` `unique()`:

```python
def files(stem: str) -> tuple[str, str]:
    return f"{stem}.png".casefold(), f"{stem}.grey.png".casefold()

out, n = name, 1
while any(f in taken for f in files(out)):
    n += 1
    out = f"{name}-{n}"
taken.update(files(out))
```

## Plan alignment

- **Phase 1** (printed width under the caps, one source shared with the CSS): done as planned. The
  constants already existed for `raster_metrics`; the stylesheet now reads them. A `capped` flag
  keeps slides uncapped, which the plan did not spell out but the stylesheet requires.
- **Phase 2** (tall-SVG fixture, plus a wide variant at the 6.4in cap): done, with one deviation.
  The wide variant cannot reach its cap. A figure is wide only at 2.6:1 or flatter, so at 7.0in
  across it stands at most 2.7in high. The fixture asserts instead that the capped measure leaves a
  wide figure at the full 7.0in. The cap is still applied in code, so the checks follow the
  stylesheet if either number changes.
- **Phase 3** (case-insensitive `unique()`, with a fixture): done. It also covers the `.grey`
  suffix collision, the same overwrite in the same function.
- **Phase 4** (docs, existing fixtures pass): done. 32 of 32 fixtures pass under `--strict`.
- Both open questions resolved without operator input: one shared constant (yes, it already
  existed), and rename rather than fail on a collision (as Phase 3 states).
- Beyond the plan: the "held to 6.9in high" note in the warning, so an author can tell a figure
  that fails for being tall from one whose type is simply too small.

## Testing

Automated:

- `fixtures/height-cap/run.sh` (new, 12 assertions). It fails 3 on main's binder (both tall
  figures unreported, and the count) and passes here. Its `print` assertions read each label's
  size from the PDF's text matrices: 6.62, 5.79, 9.92, 7.77 and 10.71pt, each within 0.05pt of what
  the check reports.
- `fixtures/render/run.sh` gained a `names` case. On main it writes three files for three figures
  and exits 0; here it writes six distinct PNGs, and the clashing pairs differ in content.
- Full suite: `plugins/bookcraft/scripts/test-fixtures.sh --strict`, 32 passed, 0 failed,
  0 skipped. CI is green on all 10 jobs.

By hand:

1. Bind a book with a tall SVG figure (viewBox 300x600, 8px labels). Expect a legibility warning
   ending "held to 6.9in high", at about 6.6pt.
2. Run `render-figures.py a/Flow.svg b/flow.svg --out /tmp/x` and expect `Flow.png`,
   `Flow.grey.png`, `flow-2.png` and `flow-2.grey.png`.

Edge cases considered: a tall slide (not capped), a tall figure that still clears 8pt (not
reported), inline `<svg>` as well as a referenced `<img>` (both capped by the stylesheet), a wide
figure (cap unreachable), collision orders (x before x.grey and the reverse; X, x, x-2).

## Impact assessment

22 files changed, 532 insertions, 35 deletions, most of them the new fixture, the plan folder and
docs. Code changes are about 75 lines across `build-book.py` and `render-figures.py`. No
dependency changes.

Behaviour change: books with tall figures may now get legibility warnings they did not get before.
That is the intended correction, not a regression. `svg_legibility` now returns three values; its
only callers are in `build-book.py`, both updated. Render output names change only where two
figures would have collided.

## Deferred work

None parked. The review dropped one edge: APFS also ignores Unicode normalization differences
(NFC vs NFD), which `casefold()` does not cover. Two figure names that differ only in how an
accented letter is encoded could still collide; judged too unlikely to track.
