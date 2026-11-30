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
