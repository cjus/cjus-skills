## PR review (close round 2): bookcraft: illustrated books, with a figure layout catalog, a render check and screenshots

Issue: cjus/cjus-skills#137 · PR: cjus/cjus-skills#138 · Head: `993aa54`

### Summary

This is a re-review of the delta since `pr-review-2026-11-30-close.md`, which is commit `993aa54`. That round blocked on one finding: `crop-screens.py` overwrote a capture whose name differed from the crop's only by case. It also raised one 🟡: the arrowhead check misread markers that declare their own `viewBox`. I checked both fixes against the code and worked through the geometry by hand. Both are correct, and each has a fixture case that would have failed on the previous script, on macOS and on case-sensitive Linux alike. I looked for anything new the fixes introduced and found nothing blocking. I did reproduce one 🟢: the same case-folding gap still exists in `render-figures.py`'s output names. The cost there is a PNG nobody looks at, not lost data. The fixture suite passes locally on macOS (31 passed, 0 failed, 0 skipped), with `render/` and `screens/` included.

### What is working well

- **The case-fold key is in the right place, and it errs in the right direction.** `same_file_key` (`crop-screens.py:L93-L98`) resolves the path, then casefolds it. Both the capture set and the target set now go through it, so one helper closes both gaps the last review named: crop over capture, and `Dup` over `dup`. The docstring says out loud that a case-sensitive volume will refuse a few harmless crops, and why that's acceptable. A reader won't take that refusal for a bug and "fix" it later.
- **The screens fixture discriminates on both platforms.** Before the fix, on macOS `SCREEN.png` would have replaced `screen.png`, so `cmp` fails. On Linux `SCREEN.png` would have been written alongside it, so the `has "FAIL  SCREEN: ..."` check fails. The fixture asserts the refusal message, the unchanged capture and the surviving `dup.png` size (1200x496, the first `dup`'s 200px region plus 2x24 padding at scale 2). That makes it an outcome test, not a message test.
- **The viewBox arithmetic is right, including the case the comment is vague about.** With the default `xMidYMid meet`, a viewBox whose aspect differs from `markerWidth:markerHeight` is centred along the slack axis. That translation applies to the tip and to `refX` equally, so it cancels out of `over = (minX + boxW - refX) * s * k`. Using `Math.min` for `s` is exactly the meet scale. The new fixture discriminates. Under the new code: head = 10 × 0.6 × 2 = 12, over = 0, so the head spans x=238..250 and the label starts at 246, a hit. Under the old reading: over = (6 − 10) × 2 = −8, so the samples span 230..242 and miss the label even with the 1px tolerance. "8px short", as the header says, is accurate.
- **The `WARN` assertion is exact-match on both lines in chapter order.** A spurious third warning, or one that went missing, fails the test.
- **The CHANGELOG entry states the decision and its cost** ("the cheap direction to be wrong in") and names the failing-before case for each fix.
- **CI is green on `993aa54`** across fixtures (macOS, Ubuntu), checkers and tests. Two `iac` macOS jobs were still pending when I checked.

### Issues found

#### Critical

None.

#### Important

None.

#### Suggestions

🟢 **`render-figures.py` output names collide by case on macOS, so one figure's PNGs silently replace another's**

📍 Location: `plugins/bookcraft/skills/makebook/scripts/render-figures.py:L178-L184` (`unique`), `L252-L253`

**What I see:**
```python
def unique(name: str, taken: set[str]) -> str:
    out, n = name, 1
    while out in taken:
```
`taken` compares exactly, so `Fig` and `fig` are both "unique". On case-insensitive APFS they write the same `Fig.png` / `Fig.grey.png`.

**The risk:** I reproduced it. I passed `a/Fig.svg` (`good.svg`) and `b/fig.svg` (`tall.svg`) with `--out`. The run printed `ok` for both and "2 of 2 figure(s) rendered", but the folder held only `Fig.png` and `Fig.grey.png`, both 794x1324: the tall figure. The first figure's renders were gone, and the procedure says to look at both PNGs of *every* figure. Nothing is lost, since the renders are derived and the default `--out` is a fresh temp folder, and it takes two figures whose stems differ only by case, so this doesn't block. It's the same class as the defect this round fixed in the sibling script, though, so it's worth closing in the same pass.

**Suggested fix:** key `taken` case-insensitively and keep the original spelling for the file name:
```python
def unique(name: str, taken: set[str]) -> str:
    out, n = name, 1
    while out.casefold() in taken:
        n += 1
        out = f"{name}-{n}"
    taken.add(out.casefold())
    return out
```
A one-line fixture case would pin it: two SVG files `Fig.svg` and `fig.svg` passed directly, asserting four PNGs.

**Learning note:** once you've found a filesystem-equality bug in one place, grep for every other place the same code family turns a user-supplied name into a path. The second instance is usually one directory over.

🟢 **PLAN.md still lists the two deferred items twice** (orphan bullets after the `## Plan` checklist, and again under `## Deferred`). This was raised last round. Keep only the `## Deferred` copy.

#### ⏭️ Deferred to follow-up

- Crop name vs capture name differing only by Unicode normalisation (NFC vs NFD) still slips past `same_file_key` on APFS, which is normalisation-insensitive (`crop-screens.py:L98`). Not reproduced, and needs an accented name typed two ways. DROP. theme: crop output safety
- The arrowhead check assumes default `preserveAspectRatio` and numeric `refX`. A marker with `preserveAspectRatio="none"` and a mismatched aspect, or SVG2 keyword `refX="right"` (NaN, so silently no samples), is mis-measured (`render-figures.py:L99-L109`). Rare in hand-written figures, and the PNG look is the backstop. DROP. theme: arrowhead check fidelity
- A crop name with an embedded NUL raises an uncaught `ValueError` traceback rather than a `FAIL` line (`crop-screens.py:L121`, `L216`). Spec files are hand-written. DROP. theme: crop spec validation

Settled from earlier rounds and not re-raised: binder SVG legibility ignoring the height cap; undecodable capture framed `ok`; remote/`data:` SVG reported as not on disk; crop over a non-capture file in `out`; the CI skip allowlist matching by name; the stroke-scaling (`k`) discrimination 🟢, which was not taken. The header comment now says only that the head "is placed from its marker", which is accurate.

### Checked and confirmed from the previous round

| Previous finding | Claim in `993aa54` | Verified |
|---|---|---|
| 🔴 case-only crop name overwrites capture on APFS | resolved and case-folded comparison, `SCREEN` and `Dup` fixture cases | **Yes.** Both sets keyed by `same_file_key`. The fixture fails against the prior script on both macOS and Linux |
| 🟡 arrowhead misplaced for viewBox markers | box = viewBox, scale = min axis ratio | **Yes.** The arithmetic holds, including the meet translation cancelling. `viewbox-arrow.svg` fails under the old formula (8px short) |
| 🟢 `k` scaling not discriminated | (not taken) | Settled; comment softened |
| 🟢 PLAN.md duplicate deferred bullets | (not taken) | Still present; repeated above as 🟢 |

### Questions

None.

### Verdict

VERDICT: APPROVE

The blocking finding and the 🟡 from the last round are fixed and pinned by fixtures that discriminate. The casefold fix to `unique()` in render-figures and the PLAN.md cleanup are optional, and worth doing in the same pass if there's one.
