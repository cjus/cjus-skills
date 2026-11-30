# bookcraft: illustrated books, with a figure layout catalog, a render check and screenshots

Start date: 2026-11-30 13:26:48 MST

An opt-in `"figures": "rich"` setting for an illustrated book, with a layout catalog and template SVGs, a render check that looks at each figure in colour and grey before binding, screenshot cropping, and a fix for raster figures that print stretched. Without the setting, the figure pass behaves as it does now.

## Changes

### 2026-11-30: Phase 1, the setting

- `book.json` takes `"figures": "rich"`. `/createbook` writes it at step 4 only when the argument or the operator asks for diagrams, illustrations or screenshots, and shows it at the step 3 gate. Step 9 says the chapters' text diagrams are drafts for the figure pass.
- `primer.md`'s device rule: chapter writers still draw a text diagram plainly, with a paragraph saying what it shows, because under "rich" the drawing is the figure pass's brief.
- `makebook/SKILL.md § Optional book.json` documents the key.
- **Decision: the binder refuses any value other than `"rich"`**, as it already does for `"edition"`, so a typo can't quietly leave a book with the sparse figure pass. The `labels` fixture binds with `"rich"` set and checks both refusals: a misspelt value and one that isn't a string.
- **Decision: `render-figures.py` and `crop-screens.py` will use the binder's Playwright Chromium**, so they add no new dependency (operator, 2026-11-30).

### 2026-11-30: Phase 2, the figure pass under "rich"

- `makebook/SKILL.md § Deciding where a figure helps`: under "rich", every concept with a shape gets a figure, and most chapters carry at least one. The existing limits still hold (no figure restates a table, decorates, or draws an unsourced fact), except one: under "rich", a linear flow with stages, gates or hand-offs gets a figure.
- **Decision: a redrawn text diagram's provenance moves to `diagrams/README.md`.** `check-book.sh` already exempts figures from marks and treats the README line as a figure's provenance, so the replaced block's mark sources go there and no checker changes. No paragraph tag moves, since neither a fence nor a figure takes one.
- Text diagrams are found by reading, not by script. A fence that draws is a diagram; code, commands, output and errors stay fenced. A warning for leftover text diagrams is deferred.
- `updatebook/SKILL.md § Rewriting one chapter`: in a "rich" book, a text diagram in a rewritten chapter is reported as due for the figure pass.

### 2026-11-30: Phase 3, the layout catalog

- `makebook/references/figure-patterns.md` sets the geometry for a 720-wide viewBox. Type is 15px for labels and 14px for notes, so 8.4 to 9pt in print, and nothing under 14px. Boxes an arrow joins sit at least 28px apart. The file also fixes what each mark means, each with a second signal that survives grey. It adds a table for choosing a layout and describes all ten layouts.
- Ten templates are under `makebook/references/patterns/`, all with generic labels. I rendered every one in colour and in grey with Playwright Chromium and looked at both before committing. That caught the swimlane's last box sitting on its lane border.
- **Decision: arrowheads are sized with `markerUnits="userSpaceOnUse"` and `refX="10"`.** `figure-template.svg`'s marker scales with the stroke, so its 10px head draws 20px long on a 2px line, which leaves too little shaft in a 28px gap. The catalog says so, and `figure-template.svg` is left as it is.
- **Decision: the templates were generated once by a scratch script and are committed as plain SVG.** They are meant to be copied and edited by hand like `figure-template.svg`. The script is not in the repo.
- A new fixture, `makebook/fixtures/patterns/run.sh`, checks that the catalog and the template folder match. It also checks each template's scaffolding, the 14px type floor, that arrowheads are sized in user space, and that every arrow ends in a segment of at least 20px. Then it binds all ten and asserts the binder's 8pt check finds nothing. I confirmed each static check fails on a template broken on purpose.
- `diagram-style.md` and `SKILL.md § Diagrams` point to the catalog.
