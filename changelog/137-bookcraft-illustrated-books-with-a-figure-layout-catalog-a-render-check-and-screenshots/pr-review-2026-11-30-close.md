## PR review (close round): bookcraft: illustrated books, with a figure layout catalog, a render check and screenshots

Issue: cjus/cjus-skills#137 · PR: cjus/cjus-skills#138 · Head: `e8c0a3a`

### Summary

This is a re-review. It covers the delta since `pr-review-2026-11-30.md`, which is commit `e8c0a3a`, and checks each claim in that commit against the code. The earlier round's blocking finding, crops overwriting captures, is fixed only on a case-sensitive filesystem. On macOS's default case-insensitive APFS, a crop whose name differs from its capture's only by case still replaces the capture silently. I reproduced it. The three 🟡 items from the earlier round are fixed and covered by fixtures, though the arrowhead check still has a gap of its own (below). The fixture suite passes locally (31 passed, 0 failed, 0 skipped), and every CI check on `e8c0a3a` is green, including the `checkers (macos-latest, python system)` job that failed last round.

### What is working well

- **Figure discovery now goes through the binder's reading, so the two can't disagree.** `chapter_figures` runs `bb.load_chapters` and then the binder's four regexes, in `figurize`'s order (`build-book.py:2220-2223`), stashing each match so a later pattern can't reach inside an earlier one. That makes the CHANGELOG's "can't disagree" claim true by construction rather than by care. The slide test copies the binder's `.lstrip("./")`, and the file is resolved against the book folder with the unescaped `src`, as `from_img` does. The fixture adds all three mismatches from the last review: a nested fence, a `./` slide, and an indented image line.
- **The tall-SVG width is right, and I checked it against the stylesheet, not just the code.** `figure.figure > svg` carries `max-height: 6.9in` (`build-book.py:415-418`) and keeps its aspect through the viewBox, so the drawn width is `min(measure, cap × aspect)`. That matches `raster_metrics(capped=True)` exactly. 720x1200 gives 6.9 × 96 × 0.6 = 397.4, which rounds to 397, and the fixture asserts 794px at scale 2.
- **The arrowhead fixture now tests head placement.** The bad arrow's path ends at x=236, 10px short of the label. Only the head, placed from `refX="0"` and the stroke-scaled `markerWidth`, reaches it. Dropping the `refX` overrun puts every sample behind x=236, and the test fails.
- **The overwrite fixture checks the outcome.** It uses `cmp` on the capture and checks the size of the surviving `dup.png`, so it would catch a refusal message printed after the damage was already done.
- **The CI allowlist names each new fixture**, and the comment above it now says why. All ten checks pass on `e8c0a3a`.
- **The CHANGELOG reads like an honest record.** It says which tests failed against the old code and which decisions were made, and it records the missing `## Deferred` section that slipped through in Phase 2.

### Issues found

#### Critical

🔴 **crop-screens.py still overwrites a capture whose name differs from the crop's only by case (macOS default filesystem)**

📍 Location: `plugins/bookcraft/skills/makebook/scripts/crop-screens.py:L190-L191`, `L204-L214`

**What I see:**
```python
captures = {(root / c["capture"]).resolve() for c in spec["crops"] ...}
...
target = (out / f"{name}.png").resolve()
if target in captures:
```
`Path.resolve()` does not canonicalise letter case on macOS. On a case-insensitive volume, `out/Settings.png` and `out/settings.png` are the same file, but they compare unequal as `Path` objects.

**The risk:** I reproduced it in a scratch folder on this machine. The capture was `settings.png` (1600x1200), the spec named a crop `Settings`, and `out` was left at its default. The run printed `ok ... Settings: 600x248 CSS px canvas`, exited 0, and left a single `settings.png` with a different md5, now the 600x248 crop. The original capture was gone. This is the data loss the earlier round blocked on, and the CHANGELOG now says it is fixed ("crops never overwrite captures"). macOS is the platform the operator runs this on, and case-insensitive APFS is its default. A capitalised capture name, such as one from a screenshot tool or a product's own page name, with a kebab-case crop name is an ordinary combination. The same gap lets two crops named `Dup` and `dup` overwrite each other.

**Suggested fix:** key both sets case-insensitively. Refusing `A` against `a` on a case-sensitive Linux volume is a harmless false refusal, so the conservative key is fine everywhere:
```python
def key(p: Path) -> str:
    return str(p.resolve()).casefold()

captures = {key(root / c["capture"]) for c in spec["crops"]
            if isinstance(c, dict) and isinstance(c.get("capture"), str)}
targets: set[str] = set()
...
target = out / f"{name}.png"
if key(target) in captures: ...
if key(target) in targets: ...
targets.add(key(target))
```
(`target.exists() and target.samefile(capture)` also works for captures, but not for two crops in the same run before either is written. The casefold key covers both.) Add a case to `fixtures/screens/run.sh`, a crop named `SCREEN` on `screen.png`, and assert the refusal and an unchanged capture with `cmp`. The rest of the fixture runs on case-sensitive Linux CI too, so the refusal message, not the overwrite, is what that case should assert there.

**Learning note:** path equality is not file identity. On any filesystem that folds case or normalises Unicode, two different strings can name one file. A guard against overwriting has to compare the way the filesystem does, or compare conservatively, which here means casefolding.

#### Important

🟡 **The arrowhead check misplaces the head for a marker with its own viewBox, the most common marker idiom**

📍 Location: `plugins/bookcraft/skills/makebook/scripts/render-figures.py:L90-L98` (`ARROW_JS`)

**What I see:** `over = (mw - refX) * k` treats `refX` as if it were in `markerWidth` units. When the marker declares a `viewBox`, `refX` is in viewBox units. Take the idiom most hand-written and generated SVG uses: `viewBox="0 0 10 10" refX="10" markerWidth="6"`. That gives `over = (6 - 10) × 2 = -8`, so the five samples sit 8 to 20px behind the real tip.

**The risk:** I reproduced a false negative. A path ends at x=250 inside a label that starts at x=246. The real head spans 238 to 250 and sits on the label, but the run reports `0 arrowhead(s) on text`. This is the defect the check exists to report, and it is silent on the marker shape an author is most likely to paste. The catalog's own templates all omit a marker viewBox, so the fixtures don't reach this. It doesn't block, because the procedure still requires looking at both PNGs.

**Suggested fix:** when the marker has a viewBox, convert `refX` to marker units before subtracting:
```js
const vb = marker.viewBox && marker.viewBox.baseVal;
const sx = vb && vb.width ? mw / vb.width : 1;   // viewBox -> marker units
const refXm = (vb && vb.width ? refX - vb.x : refX) * sx;
head = mw * k; over = (mw - refXm) * k;
```
(This ignores `preserveAspectRatio` letterboxing, which is fine for a head whose viewBox matches its aspect.) Add a viewBox marker to `render/book/diagrams/` that only warns when this conversion is right.

**Learning note:** SVG marker attributes live in two coordinate systems. `markerWidth` and `markerHeight` are in stroke or user units, and `refX` and `refY` are in the marker's viewBox units once one is declared. A measurement has to convert between them before mixing them.

#### Suggestions

🟢 **The fixture's claim that the check "passes only if the head is placed from its marker" holds for `refX` but not for stroke scaling.** I mutated the scale factor `k` to a constant 1 in a copy of the script and rendered `bad-arrow.svg`. It still warned: `over` = 10 puts the tip at x=246, which is within the 1px tolerance of the label's left edge. The `markerUnits` branch is still not discriminated. A second figure with the same geometry and `markerUnits="userSpaceOnUse"`, asserted not to warn, would pin it, which is what the earlier review suggested. Alternatively, soften the header comment in `fixtures/render/run.sh`.

🟢 **PLAN.md lists the two deferred items twice.** They appear once as orphan bullets after the `## Plan` checklist and again under `## Deferred`. Keep only the `## Deferred` copy.

#### ⏭️ Deferred to follow-up

- A remote or `data:` SVG `src` is reported as `FAIL ... not on disk` by render-figures (`render-figures.py:L157`), while the binder binds it unchecked. It's rare in a book, and the bind's own report is the authority. DROP. theme: figure discovery parity
- A crop can still overwrite a non-capture file already in `out`, such as another spec's capture. The guard covers only captures named in this spec (`crop-screens.py:L190`). The doc says to keep captures and crops apart. DROP unless the operator wants the stricter "refuse an `out` holding any capture" rule. theme: crop output safety
- The CI allowlist matches each new fixture's skip line by name, so a patterns fixture whose static checks also started skipping would be hidden (`.github/workflows/fixtures.yml:L193-L196`). This predates the branch for `bind/` and the others. DROP. theme: CI skip allowlist

The two items already in PLAN.md `## Deferred` (binder SVG legibility ignores the height cap; an undecodable capture is framed as `ok`) are settled from the last round and are not re-raised.

### Checked and confirmed from the earlier round

| Earlier finding | Claim in `e8c0a3a` | Verified |
|---|---|---|
| 🔴 crop overwrites its capture | refused, fixture with `cmp` | **Partly.** It holds for an exact-case match. On case-insensitive APFS it still overwrites; see the 🔴 above |
| 🟡 discovery disagrees with binder | uses `load_chapters` and the binder's regexes | Yes. Same order, stashing, `./` slide rule, three fixture cases |
| 🟡 head-length logic untested | head placed from marker, fixture stops short | Mostly. `refX` is tested and stroke scaling is not; the viewBox-marker gap is new (🟡 above) |
| 🟡 tall SVG rendered too wide | `min(measure, cap × aspect)` | Yes. Matches the svg `max-height` rule; fixture asserts 397px |
| CI checkers job failing | allowlist extended | Yes. All checks are green on `e8c0a3a` |
| 🟢 28px wording, README venv note | reworded | Yes |

### Questions

- Do you want crop names restricted to lowercase kebab-case (`[a-z0-9-]+`) instead? That would close the case-folding gap at validation and match the catalog's naming, but it is a stricter contract than the casefold comparison.

### Verdict

VERDICT: REQUEST_CHANGES

Make the overwrite guard in crop-screens.py compare paths case-insensitively and add a mixed-case fixture case. The viewBox-marker fix to the arrowhead check is worth doing in the same pass but doesn't block.
