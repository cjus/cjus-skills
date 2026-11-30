## PR review: [#139] bookcraft: make figure size checks honour the 6.9in height cap

Close-gate review, 2026-11-30, of `git diff main...HEAD` at ea7d945 (PR #140, draft, CI green). I reviewed the whole diff independently. The earlier pre-test review (`pr-review-2026-11-30.md`, at 912b742) was read afterwards, only to see what it had settled. Its two suggestions were taken in ea7d945, and I confirmed both in the code.

### Summary

`svg_legibility` now takes a `capped` flag. Figures pass it and slides do not. The measure becomes `min(column, cap x 72 x w/h)`, and the function returns the cap it applied as a third value, so the warning can add "held to 6.9in high". `build_css` writes both height caps from `FIGURE_MAX_HEIGHT_IN` / `WIDE_FIGURE_MAX_HEIGHT_IN`, the same constants the checks read. `render-figures.py`'s `unique()` reserves output files (`<stem>.png`, `<stem>.grey.png`), compared case-folded. A case-only clash, or a figure named `x.grey`, therefore gets its own suffixed PNGs. A new `height-cap` fixture and a `names` case in the `render` fixture cover both changes.

### Verification performed

- `fixtures/height-cap/run.sh`: 12 of 12 ok. The PDF text-matrix sizes (6.62, 5.79, 9.92, 7.77, 10.71pt) all fall within 0.05pt of the reported sizes.
- `fixtures/render/run.sh`: 8 of 8 ok, including the new `names` case. The script sets `LC_ALL=C`, so its `ls | sort` comparison does not depend on the locale.
- `build_css()` at 9, 11.8, 14 and 17pt gives identical SHA-1s on `main` and the branch. I extracted both trees with `git archive` and loaded each module. Moving the caps into constants changes nothing that prints.
- Callers: `svg_legibility` has two callers, the figure path (`capped=True`, reads `legible[:2]` and `legible[2]`) and the slide path (reads `[0]` and `[1]` only). Both are compatible with the 3-tuple. Nothing else reads the figure records except the end-of-bind report, which reads `height_cap_in` through `.get`.
- I traced `unique()` through `X, x`, `x, x.grey`, `x.grey, x`, and `Flow, flow, flow-2`. The last one gives `flow-2-2` for the literal name. In every case the output stems are distinct, with no overwrite.
- The CSS cap applies to `figure.figure > svg` and `> img`, with `object-fit: contain` on the img. So the capped measure is right for inline SVG and for SVG referenced through `<img>` alike, and the PDF assertions confirm it for both.

### What is working well

- **The formula is checked against the printed page, not just restated.** Reading each label's size out of the PDF's text matrix means a wrong formula fails the fixture, rather than agreeing with itself.
- **Slides are kept out on purpose, and the fixture proves it.** Capping everything would have reported a 10.7pt slide label at 6.2pt. The `capped` default of `False` mirrors `raster_metrics`, so the two checks read the same way.
- **The caps now have one source.** The stylesheet, `svg_legibility`, `raster_metrics` and `render-figures.py` all read the same two constants. The drift that caused this bug class can no longer happen, so the fix covers more than this one instance.
- **The decision is returned, not re-derived.** Since ea7d945, `svg_legibility` says which cap it applied, and the caller stores that value instead of recomputing it. This is the right shape.
- **`unique()` reserves files, not names.** A figure writes two files, so it claims two. This catches the `x.grey` overwrite in the same function and with the same reasoning.
- **The wide cap is handled honestly.** The PR does not stage a test that cannot fire. It documents why `WIDE_ASPECT` 2.6 makes the 6.4in cap unreachable, applies the cap anyway, and asserts that applying it changes nothing.
- The CI checkers-floor allowlist and its comment were updated in the same change, so the no-venv job keeps passing.

### Issues found

#### Critical

None.

#### Important

None.

#### Suggestions

🟢 **Positional 3-tuple from `svg_legibility`**

📍 Location: `plugins/bookcraft/skills/makebook/scripts/build-book.py`, `svg_legibility` return and the figure caller (`legible[:2]`, `legible[2]`)

**What I see:** callers index the result by position: `[0]` is the size, `[1]` the viewBox width, `[2]` the cap.

**The risk:** low. There are only two callers, both in this file. A fourth field, or a reordering, would fail silently by position rather than loudly by name.

**Suggested fix:** optional. A `NamedTuple` (`pt`, `vb_width`, `held_in`) would make `legible.held_in` self-describing. Leaving it as it is matches `raster_metrics`'s existing style, which is a fair reason not to change it.

**Learning note:** once a tuple grows past two fields, give the fields names. The type then documents itself at each call site.

#### ⏭️ Deferred to follow-up

None. I found nothing out of scope that clears the TICKET bar. The NFC/NFD collision edge on APFS was already dropped at pre-test and is settled, so I do not re-raise it.

### Questions

None.

### Verdict

VERDICT: APPROVE

The PR delivers both halves of the #139 objective. Its fixtures pass here and fail on main, and the stylesheet output is byte-identical. Proceed with `/pr:close`.
