# bookcraft

Four Claude Code skills that write a book, bind it, revise it, and check that it told the truth.

They share one folder format, so each one's output is the next one's input. You can use any of them alone, but the value is in the chain: a book that was written against real sources, carries a record of which claim came from where, and can be corrected later without breaking the citations pointing into it.

---

## Contents

- [Install](#install)
- [Quick start](#quick-start)
- [The book folder](#the-book-folder)
- [`/createbook`](#createbook)
- [`/makebook`](#makebook)
- [`/updatebook`](#updatebook)
- [`/check-claims`](#check-claims)
- [Provenance, and the four checkers](#provenance-and-the-four-checkers)
- [Troubleshooting](#troubleshooting)
- [What ships here](#what-ships-here)

---

## Install

```bash
claude plugin marketplace add cjus/cjus-skills
claude plugin install bookcraft@cjus-skills
```

Restart Claude Code. All four slash commands become available.

**Plugin skills are namespaced by their plugin**, so you invoke them as `/bookcraft:createbook`, `/bookcraft:makebook`, `/bookcraft:updatebook` and `/bookcraft:check-claims`. A bare `/createbook` does not resolve unless you happen to have a separate skill of that name. The prefix is what keeps two plugins from fighting over a common name; this page writes it out in every command you would type, and drops it when referring to a skill by name in prose.

### One-time setup for `/makebook`

Only `/makebook` needs third-party packages. The other three use the Python standard library, at 3.9 or newer, which is macOS's own `python3`, and bash, and work the moment the plugin is installed.

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/install.sh
```

From an ordinary shell, where `$CLAUDE_PLUGIN_ROOT` is not set:

```bash
"$(claude plugin list --json | jq -r '.[] | select(.id | startswith("bookcraft@")) | .installPath')"/scripts/install.sh
```

| Requirement | Why | If missing |
|---|---|---|
| **Python 3.12+** | `build-book.py` uses PEP 701 nested same-quote f-strings, so an older interpreter fails while *parsing* the file | `install.sh` refuses and says so. macOS ships 3.9 at `/usr/bin/python3`; `brew install python@3.12` or newer |
| **`pdftotext`** (poppler) | The builder reads the rendered PDF back to resolve page numbers | Required. `brew install poppler` |
| **Chromium** | Renders the PDF | `install.sh` fetches it through Playwright |
| **`epubcheck`** | Verifying a built EPUB rather than trusting it | Optional. `brew install epubcheck` |
| **A Palatino-class serif** | The body font stack the page measurements assume | Not fatal. Chromium falls back and the book still binds, but the type metrics shift. See [Fonts](#fonts) |

The virtualenv lands at `~/.cache/bookcraft/venv`, honoring `XDG_CACHE_HOME`. It is deliberately **outside** the plugin: Claude Code installs each plugin version into its own directory, so a venv kept inside one would be discarded on every update and rebuilt at about 170 MB plus a Chromium download. One venv at a stable path serves every version and every project. `scripts/bookcraft-python` is the wrapper that finds it, which is why the commands below name that rather than an interpreter path.

Re-running `install.sh` is safe.

---

## Quick start

Write a book, check it, bind it:

```
/bookcraft:createbook "A practical guide to Docker for first-year CS students" --source Dockerfile --source docs/
```

That plans an outline, asks you to approve it, drafts one sample part for you to approve, then narrates each chapter into its own file under `books/<book-slug>/`.

```bash
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/check-book.sh books/docker-guide
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/check-provenance.sh books/docker-guide
```

Then bind it:

```
/bookcraft:makebook "A Practical Guide to Docker" books/docker-guide
```

You get `a-practical-guide-to-docker.pdf` and `.epub` in the same folder.

Later, when something changes:

```
/bookcraft:updatebook books/docker-guide "chapter 5's Compose version has moved to v2.35"
```

And when you want to know whether the sources actually say what the book says they say:

```
/bookcraft:check-claims books/docker-guide --chapters 5
```

---

## The book folder

Everything here operates on one folder shape. `/createbook` writes it; the others read it.

```
books/<book-slug>/
  <slug>-01-<chapter-slug>.md     one file per chapter, filename sort = reading order
  <slug>-02-<chapter-slug>.md
  ...
  OUTLINE.md                      the plan each chapter was written against
  book.json                       title, byline, sources, tags on/off, front matter
  assertions.json                 what the book was told or settled that no source holds
  about-this-book.md              where the book's material came from
  glossary.md                     derived from the outline's term ledger
  diagrams/                       hand-authored SVG figures, written by /makebook
  diagrams/README.md              why each figure is there, and each chapter passed over
```

Two rules the format depends on, both measured against the builder rather than assumed:

- **Chapter numbers are zero-padded.** Chapters are collected with a plain lexicographic sort, so `bk-1-a.md`, `bk-10-c.md`, `bk-2-b.md` is the order an unpadded set actually produces.
- **The H1 is the file's first line.** The builder reads the chapter title from line 1 and only when it starts with `# `. A blank first line or YAML frontmatter drops the chapter to a prettified filename on the contents page.

### Everything a build needs is in the folder

**The builder reads nothing from the project you happen to be working in.** Every figure, image and cover reference resolves against the book folder you pass it, never against a repository root, a config file, or a path relative to your shell. A book folder is portable on its own: move it anywhere, point the builder at it, and you get the same PDF.

That is why figures belong in the folder rather than beside it. A chapter referencing `diagrams/01-something.svg` gets `<book-folder>/diagrams/01-something.svg`, and the EPUB packages that file into the archive. A reference climbing out with `../` still resolves and still packages correctly, so nothing breaks today; what you lose is the portability, because the folder now depends on a file that does not travel with it.

A reference that resolves to nothing is handled rather than shipped: the build warns with `N image(s) were not found and are not in the package`, naming each one, and the EPUB prints `[missing image: <path>]` where the figure would have been. That is deliberate, since leaving a dangling `src` in the archive would fail the whole book on `epubcheck`'s `RSC-007` instead of showing you one visible gap.

Nothing is fetched at build time either. Figures are hand-authored SVG rendered by the Chromium the builder already runs, so there is no diagram binary to install, no JS bundle, and no network access in a build. What a build touches is the book folder, the plugin, the venv, `pdftotext`, and the fonts on the machine.

### Paragraph tags

In a tagged book, which is the default, every paragraph opens with its address:

```
[3-1] Every image you have ever pulled arrived in pieces, and the pieces are
the reason a rebuild that changes one line finishes in two seconds.
```

`[3-1]` is chapter 3, paragraph 1. These reach the printed page, because they are text rather than markup, so the address a reader cites off paper is the address the markdown carries. That is the whole reason `/updatebook` edits in place: other files cite these, and regenerating the book would silently repoint every one of them.

Pass `--no-tags` to `/createbook` for a book meant only to be read.

---

## `/createbook`

Writes a whole book from a one-line description.

```
/bookcraft:createbook <what the book should be> [output-folder]
```

| Argument | Meaning |
|---|---|
| First (required) | What the book is: subject, and where useful the reader and the angle. Name no reader and the skill asks for one |
| Second (optional) | Output folder. Defaults to `books/<book-slug>/` |
| `--source <path>` (repeatable) | A resource the book is written against: a repo file, a folder, a PDF |
| `--minutes <N>` | How long the reader has. Sizes the book |
| `--no-tags` | Write without paragraph tags |
| `--recreate <old-folder>` | Rewrite an existing book, from its `assertions.json` and its sources, into a new output folder. Slides are copied, and placed afterwards through `/updatebook`. Figures are not: `/makebook` redraws them against the new chapters, with the old book's figures as candidates |

**The sources are the authority.** Under the default `primer` profile the subject comes first: the context you give sets the scope and is the authority for every fact it covers, and the skill decides what to teach, in what order, and how. Under the handbook profiles a book is a guide to a set of resources first and to its subject second: the resources are the authority, what the model knows fills what they leave out, and the reader can tell which is which. With no sources at all you get a legitimate but different book, one where every chapter header reads `Fills in: everything`, so the skill asks before going that way.

**Outside sources are researched and cited, never recalled.** Before the outline, research agents find out how each idea is best taught and which general facts the context leaves out, from a list of trusted domains you approve at the gate. Every page the book draws on goes into a research ledger, `research/ledger.json`, with the words on the page that support it, and `research-ledger.sh verify` fetches each page and finds those words before any chapter may cite it. A chapter cites the page as `web <id>` in its mark and links it where the reader meets the fact; `check-provenance.sh` fails a citation the ledger lacks and a URL it does not hold. Your context outranks every outside source, and each disagreement between them comes to you at the gate. Running `verify` again later is the link-rot check.

It plans the outline first and stops for your approval before narrating anything. That gate shows you the reader it settled on, and says where it came from — your argument, your answer to the question it asked, or its own inference — because an inferred persona reaches every chapter looking exactly like one you supplied. Under the reader it shows the **knowledge boundary**, what the reader is fluent in and what is new to them, since every term on the new side gets defined where it first appears. The everyday words the subject uses in a narrower sense, such as run, scan or finding, sit on a line of their own there, so you can strike one or add one it missed: a word that looks familiar is the one a book forgets to define.

The gate also shows a **coverage ledger**: everything the reader must be able to do or answer, such as a course's graded work, each mapped to the chapter that teaches it. An item no chapter teaches is shown as a defect to fix before anything is drafted. Once you approve the outline, it drafts **one sample part** and stops again, so a fault in how the chapters explain things is caught in one part rather than in twenty chapters.

**A primer is then tested on a reader.** A fresh agent reads only the finished chapters, as the book's reader, notes where it stumbled, what it could have done without and which words it took from its own knowledge rather than from the book, and answers questions written from the coverage ledger. Its notes become a revision brief, the chapters are revised under it with every addition paid for by a cut, and a second reader who never saw the first one's notes confirms the result. `check-book.sh` prints the book's read time against the `reading_budget` you set at the gate, and reports when it runs past.

**Every chapter explains each concept to its reader**: the idea, how it works, why it matters, and the mistake it prevents, with the reader's likely next question answered where it arises. It never writes directions to someone who will explain the subject later. Nothing rations the analogies, numbers, wrong models or hedges an explanation needs, though a `narration` book keeps its one required wrong model.

**What the book stands behind without a source is recorded as it goes**, in `assertions.json` beside `book.json`. That covers your argument word for word, anything it measured, anything the book is to keep out, which source wins where two disagree, and every answer you give at the gate. The gate shows those entries next to the source ledger. Chapters cite them in their marks, so when one changes, `check-provenance.sh` finds the prose still built on the old value.

### Three profiles

The gate also shows you the **profile**, which is the rule set the whole book is written under. It is one word in `book.json` at that point and a rewrite of every chapter afterwards.

| Profile | For | What it changes |
|---|---|---|
| `primer` (default for a new book) | A short book that gets a reader up to speed on a subject in an hour or two, built from the context you give | The outline selects what to teach, mention or leave out, orders chapters by what a learner needs first, assigns each chapter a different opening, and fixes book-wide conventions. Chapters start from a problem the reader can see, choose a device per idea, take as many sections as they need, and close on `## Sources and further reading`. Lengths are ceilings, not bands. Every chapter opens on a one-paragraph `## In short` saying what it covers, then the opening its outline assigns. No header table, no tags by default. Its rules are `reference/primer.md` alone |
| `guide` | A handbook opened at one chapter the week it is needed, faithful to the documents a reader will act on. A preparation guide, a runbook | Chapters stand alone instead of chaining: each opens by orienting the reader and closes on its main point or next step; headings pass a contents-page test; `## In short` is the one summary; four labelled callouts, one idea each; numbered procedures; reference matter moves to appendices |
| `narration` | A handbook read once, straight through. A long argument built on its documents | Nothing. These are the rules every book was written under before profiles existed. A new narration book carries `## In short` by default |

**The first test is what the book is for.** A book that should get someone up to speed is a primer. A book whose job is fidelity to a set of documents is a handbook, and between the two handbooks **the test is whether the reader opens the book at chapter one.** Someone preparing to teach week nine opens chapter nine, having read chapter eight a month ago. Everything the narration rules buy that reader costs them instead.

Set it with `"profile"` in `book.json`. **A new book gets `"primer"`**, because the commonest request is a small book that gets someone up to speed. Say so at the gate to get `"guide"` or `"narration"` instead.

**An absent key still reads as `narration`, and that is not the same default.** It is what every book written before profiles existed is held to, so those keep passing untouched: re-checking one under the guide rules would fail it on a `## In short` section nobody had asked for. `/createbook` therefore writes the key explicitly rather than leaning on its absence, and `check-book.sh` prints the profile first on its summary line so a run against the wrong rule set is visible rather than silent.

---

## `/makebook`

Binds a folder of markdown into a PDF and a matching EPUB.

```
/bookcraft:makebook "Book Title" path/to/folder
```

Or directly:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/bookcraft-python \
  ${CLAUDE_PLUGIN_ROOT}/skills/makebook/scripts/build-book.py \
  "Book Title" path/to/folder
```

| Flag | Effect |
|---|---|
| `--out path/to/book.pdf` | Write elsewhere. The EPUB follows, taking the same path with an `.epub` suffix |
| `--type-size <N>` | Paragraph size, 11.8 to 17. Default 14 |

**Every run writes both formats.** There is no flag to pick one, because a book worth binding is worth having in both and a flag is one more thing to remember.

What it produces: a cover, a contents page, one chapter per file in filename order, hand-authored SVG figures where a concept needs one, a glossary where the folder carries one, and a back-of-book index whose page numbers are read back out of the rendered PDF rather than guessed. The build reports when page numbers have settled, meaning a re-read of the finished PDF reproduces every printed number.

**The PDF carries an outline**, which a Kindle Scribe shows as an expandable table of contents. Each chapter and appendix is a collapsed entry that opens its chapter and expands to that chapter's sections. The cover, contents, figures, glossary and index are entries of their own. A bind whose outline comes back short fails rather than ship one. Every row on the contents page and the list of figures is a link, and so is every page number in the index, so a tap jumps to the page it names.

### The reading edition

`--reading-edition`, or `"edition": "reading"` in `book.json`, binds the same folder with the workshop marks taken down: paragraph tags off the page, and the chapter header's `Draws on` and `Fills in` rows moved to endnotes. **The markdown is never touched**, so the tags other files cite keep resolving and both editions bind from one folder.

**A guide book binds the reading edition by default.** `/createbook` writes the key into every `guide` book's `book.json`, because a guide is handed to readers. The operator's tagged copy is `--no-reading-edition` with its own `--out`.

**Path-like source keys print as their display names** in the header's `Draws on` and `Fills in` rows, in either edition and so in the reading edition's endnotes, wherever `book.json` gives the source a `display` name. A key that already reads as a name, such as `syllabus`, is left as written. And the invisible markers the build uses to find page numbers are hidden in the finished PDF, so a screen reader or a copy no longer picks up strings like `ZQCH001QZ`.

**A book can number its own chapters**, with `"labels"` in `book.json`: one string per chapter, such as `""`, `"1"`, `"1.1"`, `"2"`, which replaces the sequential number on the contents page, the opening pages, the outline, the figure numbers and the EPUB. An empty label prints no number, for an introduction bound as a chapter. **Wide code can wrap**: `"code_wrap": true` wraps a fenced line past the margin instead of cutting it off, and `"code_pt"` sets fenced code at a fixed size. See `makebook/SKILL.md` § Optional `book.json`.

### Type size

| `--type-size` | Characters/line | Use |
|---|---|---|
| `11.8` | 80.6 | The compact edition |
| **14** (default) | **67.6** | Closest to the classical optimum of 66 |
| `17` | 55.2 | Large print |

14pt is the default because it lands nearest the 45-to-75 range's ideal and is the last size whose justification stays where the book already justifies. 17pt costs +96% paper against the floor. `references/type-size.md` carries the full arithmetic, including what each end of the range spends and why the ceiling is where it is.

### Fonts

The body stack is `Palatino, "Palatino Linotype", "Iowan Old Style", Georgia, serif`, and **the characters-per-line figures above were measured with it resolving to real Palatino.** On a machine where none of the first three faces are installed, the book still binds and nothing warns you, but the measure changes under it.

Measured at 40pt on one string: the stack and Palatino both give 1054.06px, Georgia gives 1063.84px, and the generic serif fallback gives 979.06px. So Georgia sets about 1% wider and a bare serif fallback about 7% narrower, which moves the line length and the page count away from the table.

This is worth knowing in two situations. If your page counts disagree with the table, check which face you actually got. And if a book is bound on more than one machine, bind it on the same one each time, or the pagination will not match between runs.

Headings, captions, the running footer and the contents page use `system-ui`, and code uses `"SF Mono", Menlo, Consolas, "Liberation Mono", monospace`. Both have wide fallbacks and neither carries a measurement that depends on the exact face.

### Figures

Figures are hand-authored SVG, rendered by the Chromium the builder already runs, so a book with diagrams needs no diagram toolchain. The sizing rule is the one that bites: an SVG scales to its container, so the font size written in the SVG is not the size that reaches the page.

```
rendered_pt = svg_font_px × (measure_pt ÷ viewBox_width)
```

**8pt is the floor for a figure label**, and the builder fails you on it rather than leaving it to inspection. A figure tall enough to reach the 6.9in height cap prints narrower than the column, and the builder measures its type at that width, noting "held to 6.9in high" when it warns. Design at a viewBox width of 640 to 900; slide-sized art at 1280 and up with 14px labels renders around 4.5pt in a book column, which is unreadable. `references/diagram-style.md` has the multiplier table, the palette, and the accessibility scaffolding every figure carries.

Raster figures (`.png`, `.jpg`, `.gif`, `.webp`) bind and package, but the builder cannot read the type inside one, so it lists them as *not checked* against the legibility floor rather than passing them silently. A passing DPI number is not a legibility pass. A tall raster that reaches the 6.9in height cap is drawn at its own aspect inside it, never stretched to the column's width, and its resolution is figured from the width it prints at.

**An illustrated book asks for more figures.** By default the figure pass is sparing: a figure only where a reader could not otherwise hold the shape. `"figures": "rich"` in `book.json` turns that around, so every concept with a shape gets a figure, and every diagram a chapter drew in text is redrawn as SVG in its place. `/createbook` writes the key when the request asks for diagrams, illustrations or screenshots, and the binder refuses any other value. The limits hold either way: no figure restates a table, decorates, or draws a fact the prose and its sources do not hold.

**`references/figure-patterns.md` is the layout catalog.** It sets one geometry for a 720-wide viewBox, with at least 28px between boxes an arrow joins, and fixes what each mark means: blue for a step, amber for a gate or a sign-off, dashed grey for a way off the main path or something not built yet, and red only with a word or an X. It describes ten layouts, from a path with gates and exits to a status map, each with a template under `references/patterns/`.

**Every figure is looked at before the bind.** `render-figures.py` draws each figure the chapters place at the width it prints at, once in colour and once in grey, into a temporary folder, and reports any arrowhead that lands on text:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/bookcraft-python \
  ${CLAUDE_PLUGIN_ROOT}/skills/makebook/scripts/render-figures.py books/<book-slug>
```

**Screenshots are cropped, not shrunk.** `crop-screens.py` crops 2x captures to the panels a JSON spec names, frames each one on a canvas at least 600 CSS px wide and no more than 1.15 times as tall as it is wide, and reports the size the product's own text will print at. Capturing stays with your own tooling. `references/figure-patterns.md` § Screenshots has the rules: light theme, demonstration data, captions in the screen's own words.

**The figure decisions are recorded in `diagrams/README.md`**: each figure placed, and each chapter passed over, with the reason. A book that rightly has no figures writes it too. The builder warns when a folder set up as a book, one with a `book.json` or an `assertions.json`, has no such file, because a book bound without the figure pass looks complete either way. That is how a recreate lost every figure of an eight-figure book without a warning. A plain folder of notes is never asked for one.

---

## `/updatebook`

Revises a book in place.

```
/bookcraft:updatebook <book-folder> <what to change>
```

| Argument | Meaning |
|---|---|
| First (required) | The folder holding the book |
| Second (required) | What to change, in your words: `"add a chapter on partitioning"`, `"chapter 5's SQLite version has moved"` |

**A chapter the instruction does not reach comes back byte-identical.** Not similar, and provably so: the skill diffs against the starting state to show it. That is the guarantee the whole skill exists for, because paragraph tags are addresses other files cite and a rerun would renumber them silently.

Three things travel with an edit, or the record stops being one:

- **`OUTLINE.md`** is what the book was written against, so a change to a chapter's scope, terms or anchors moves the outline in the same run.
- **`glossary.md`** is derived from the outline's term ledger, so a term that arrives or retires reaches it in the same run.
- **`assertions.json`** holds what the book stands behind with no source to check it against. An instruction that supplies such a fact, rules on the sources, adopts a recommendation or changes a premise writes an entry in the same run, before the prose changes.

**A new paragraph takes a lettered tag, so nothing renumbers.** A paragraph added after `[5-12]` is `[5-12a]`, and `[5-13]` stays where it is. A paragraph grows only while it stays at 90 words, and new text never goes into a callout, table or list just because those take no tag.

**Adding the chapter summaries is one instruction for the whole book.** `"add a summary to every chapter"` sets `"overview": true` in `book.json`, the one key the skill writes, and puts `## In short` into every chapter in one run. The section takes no tag, so nothing below it in any chapter changes.

**Some changes are not edits.** When a fact a chapter's plans are built on changes, or a chapter needs several new paragraphs at once, the skill rewrites that one chapter, keeping its number and repointing citations into it. When the chapters' boundaries or order change, or the rules the book was written under do, it names the command for a recreate, `/createbook --recreate`, and stops. Either way the facts the rewrite must keep are already entries in `assertions.json`, so neither one drops them. A rewritten chapter keeps its figures and slides too: the chapter agent re-places each one, a kept figure is re-checked against its new paragraph, and one the chapter no longer needs leaves with its reason.

It runs both checkers before the edit as well as after, because a failure that was already there is not yours and finding that out afterwards costs an hour. It stops on uncommitted changes in the book folder, since those poison the proof that untouched chapters are untouched. **A book with no `assertions.json` stops the first run that touches it, even a one-word fix,** for a backfill you confirm: the skill gathers what the book was told or settled from its outline, marks and history, asks about the doubtful ones, and commits the file before the edit begins.

A rebind is not automatic: an in-place edit leaves the bound PDF and EPUB stale, and the skill reports that with the command to fix it rather than running it for you.

---

## `/check-claims`

Checks paraphrased claims against the sources their marks name, one agent per chapter, each reading the real source.

```
/bookcraft:check-claims <book-folder> [--chapters N,M]
```

This catches the failure no script can reach: **a mark that names a real file, points at a real page, quotes nothing, and sits beside a sentence that page never supports.** The three mechanical checks below it verify that the source is declared and on disk, that the locator resolves, and that long quotations appear where they claim to. None of them touches a paraphrase. Only a model reading both settles it.

Three things it is not:

- **Not a gate.** It reports; nothing fails on a finding. The quotation check one rung below was built as a hard failure, fired ten times against the reference book, and was wrong ten times. It reports now for that reason, and a paraphrase judgement is softer still.
- **Not a prose review.** Prose quality is explicitly out of scope in `reference/judgement.md`.
- **Not cheap.** One agent per chapter reading real sources is minutes of wall time and real tokens. Nothing runs it for you.

Pass `--chapters` to scope it. An `/updatebook` run already knows which chapters its edit reached.

It reads the book's `assertions.json` too, and stops for a backfill where there is none. Each agent gets the entries its chapter's marks cite, so a claim resting on one is never reported against the source beside it, and every `settled` entry, so a finding a review already ruled on is not raised again.

---

## Provenance, and the four checkers

Every unit in a book carries a mark saying where its claims came from:

```markdown
<!-- src: docs/build.md § Caching -->
<!-- src: Dockerfile; fill (the framing) -->
<!-- src: docker build output, measured 2026-09-10 -->
```

`fill` means the model supplied it and nothing can re-check it later. The format asks a book to declare that honestly rather than hiding it.

Four checks run over a book, in ascending order of what they are worth. The first three are scripts; the fourth is `/check-claims`.

| Checker | Direction | Answers |
|---|---|---|
| `check-book.sh` | Inside the book | Filenames, ordering, the H1, the H2 per part, the paragraph tags, the markdown a chapter may not carry |
| `check-provenance.sh` | Marks pointing **out** | Is the named source declared and present? Does the locator resolve? Does every quotation of 25+ characters appear in a source the mark names? Does every `assertion <id>` a mark cites still hold, and is any prose still built on a superseded premise? |
| `check-references.sh` | Citations pointing **in** | Do `ch. N` and `[N-M]` citations from other files resolve to chapters and paragraphs that exist? Does a quotation attributed to a chapter appear in *that* chapter, and one attributed to a named file in that file? In a file that declares it cites two books, is each citation read against the book it names? |
| `/check-claims` | Both, with a reader | Does the source actually support the paraphrase beside the mark? |

```bash
check-book.sh [--require-tags | --no-tags] <book-folder>
check-provenance.sh [--locators-only|--quotes-only] [--emit-worklist DIR] [--chapters N,M] <book-folder>
check-references.sh [--since <ref> | --no-baseline] <book-folder> <referring-file>...
render-report.py <findings-dir> <book-folder> [--worklist <dir>] [--command "<the command>"]
```

All of them live under `${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/`, except `render-report.py`, which is `/check-claims`'s and sits under that skill.

**Read the census lines, not only the exit code.** `check-provenance.sh` reports how many components were `fill`, how many locators went unparsed, how many quotations could not be verified, and how many `assertions.json` entries no mark cites, or `assertions NOT CHECKED` for a book without the file. Those numbers move without moving the exit code, and a rise in them is worth a sentence even though neither fails a run.

**A `REVIEW` item is not a failure and not an all-clear.** The tools report `OK*` when nothing failed but review items are still unread, which is deliberate: it is not a pass until someone has been through them.

### Fixtures

`skills/createbook/fixtures/` holds small books that exercise the checkers. One command runs every folder and asserts what each is supposed to report:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/test-fixtures.sh            # every folder, every assertion
${CLAUDE_PLUGIN_ROOT}/scripts/test-fixtures.sh --strict   # a skipped check is a failure
```

That is what CI runs on every push and pull request. Give it a plugin path to grade an installed copy rather than the source tree, which is how a packaging defect is caught — a lost executable bit, or a file that did not ship at all.

The folders are also the fastest way to see what a single failure looks like:

```bash
cd ${CLAUDE_PLUGIN_ROOT}/skills/createbook
./scripts/check-book.sh fixtures/fence                    # exits 0
./scripts/check-book.sh fixtures/guide                    # exits 0, the guide profile
./scripts/check-book.sh fixtures/guide-under-narration    # exits 1, five failures by design
./scripts/check-book.sh fixtures/provenance               # exits 0
./scripts/check-provenance.sh fixtures/provenance         # exits 1, seven failures by design
./scripts/check-provenance.sh fixtures/provenance --chapters 1   # exits 0, chapter 1 is clean
./scripts/check-provenance.sh fixtures/research           # exits 1, three citation failures by design
./fixtures/research/run.sh                                # exits 0, the ledger's format, offline verify and trusted domains
./scripts/check-book.sh fixtures/guide-reports            # exits 0, with seven REPORT lines
./scripts/check-book.sh fixtures/primer                   # exits 0, the primer profile, with a clustering REPORT
./fixtures/python-unrunnable/run.sh                       # exits 0, the python3 guard still fires
./fixtures/book-model/run.sh                              # exits 0, every tool classifies every file as the book model does
./fixtures/ledger/run.sh                                  # exits 0, --ledger-only still fires
./fixtures/paragraph-stop/run.sh                          # exits 0, the stop fails a guide and reports under narration
./fixtures/lettered-tags/run.sh                           # exits 0, every checker accepts [1-2a]
./fixtures/attribution/run.sh                             # exits 0, each citation is read against the book or file it names
./fixtures/assertions/run.sh                              # exits 0, the helper rebuilds its file and the checks read it
../makebook/fixtures/display-names/run.sh                 # exits 0, the binder swaps only the source rows
../makebook/fixtures/bind/run.sh                          # exits 0, binds three books, the guide twice; skips without install.sh's venv
../makebook/fixtures/save-scripts/run.sh                  # exits 0, attaches seven scripts and warns about two saves it cannot cover
../makebook/fixtures/labels/run.sh                        # exits 0, the book's own chapter labels print everywhere, and wide code wraps
```

Chapter 1 of the provenance fixture holds only passing marks, so a run reporting anything against it is a regression. Chapter 2 holds one of each failing shape, named in the line above it.

**`guide` and `guide-under-narration` are the same chapters under different profiles.** The first declares `"profile": "guide"` and passes; the second declares nothing, so the narration rules apply and every guide-only construct in it fails. Running both is what shows the profile is doing the work rather than the checker having gone quiet.

**An expected exit code is not an assertion on its own.** `fixtures/provenance/` exited 1 under `check-book.sh` for a year, for a structural reason unrelated to provenance, and an exit-code-only suite would have passed it the whole time while reporting nothing about what the folder exists to check. So `test-fixtures.sh` pairs every expectation with a string the output has to carry, and a folder covered by neither a manifest row nor a `run.sh` fails the run rather than going quiet.

**`guide-reports` passes and draws every report.** A `REPORT` line fails nothing: it is a long sentence, a callout holding two ideas, a summary copying its chapter, a phrase recurring across chapters, or a path-like source key in a header. The manifest row names each one, so a report that stops firing fails the suite.

**Seventeen fixtures are scripts rather than folders to check.** A book folder cannot express a `PATH` to manipulate or a mutated copy to compare against, so those carry a `run.sh` beside them and the suite runs it. `python-unrunnable/run.sh` runs `check-book.sh` three times against its own fully-declared book: with a working `python3`, expecting the three modes to read `required`; with a `python3` that exits 126, expecting the run to stop; and with no `python3` on `PATH` at all, expecting it to stop too. No one of the three passes for the right reason alone — without the second the guard could be deleted and nothing would say so, without the first a checker that rejected every book would pass, and without the third a fallback could come back unnoticed. `book-model/run.sh` hands the binder and all three checkers the same filenames, one folder each, and requires every one to classify each file as `scripts/book_model.py` does, the ticket's four malformed appendix names among them; it also fails if any of them carries a filename rule of its own again. `ledger/run.sh` covers `check-provenance.sh --ledger-only`, and `check-claims/fixtures/appendix/run.sh` covers the appendix rules. `paragraph-stop/run.sh` runs one chapter under both profiles, because the 90-word stop fails a guide book and only reports under narration. `lettered-tags/run.sh` runs a revised chapter through all three checkers and mutates it three ways, one broken lettering sequence each. `assertions/run.sh` rebuilds its `assertions.json` from the helper's own commands and requires it byte-identical to the committed one, fails `check` on each file in `malformed/` by name, and runs `check-provenance.sh` over the folder and over mutated copies: a citation of a superseded or retired entry, a missing file, a reserved source name, a premise changed twice, a book whose marks are not read, a figure spelling a space as an entity. It also checks that `--emit-worklist` carries the entries `/check-claims` agents read, that a write keeps the file's mode, and that `init --how createbook` refuses a folder that already holds a book. Its passing run carries three REVIEW lines, an uncited `expected` entry and the superseded premise swept out of a chapter and a figure, and must carry none for its two uncited `legacy` entries. `makebook/fixtures/display-names/run.sh` lifts the binder's display-name swap out of `build-book.py` and runs it under plain `python3`, so its cases are pinned exactly and run anywhere. `makebook/fixtures/bind/run.sh` binds a copy of `fixtures/guide` twice. As declared, it asserts that both formats are written, that page 2 is Contents so the cover did not spill, and that the EPUB's cover art is a PNG rasterised from the PDF cover. With a `cover_image` added, which keeps the EPUB's text cover page, it asserts that the PDF's cover and `EPUB/cover.xhtml` carry the same `Created:` stamp. It also binds two small books kept beside it, regression tests for two binder fixes: `appendix-slug/`, whose `sql-02-appendix-1-of-the-standard.md` must list in Contents as chapter 2 rather than a second A1, and `appendix-table/`, whose appendix table must print every long word whole, read back off its page, with no warning from the binder. It needs the binder's toolchain: without `install.sh`'s venv or `pdftotext` it prints `skip`, which `--strict` and CI fail.

**Four more hold the figure tooling to its word.** `makebook/fixtures/patterns/run.sh` checks every template in the catalog for its scaffolding, the 14px type floor and arrowheads that leave shaft before the next box, then binds and renders all ten. `render/run.sh` renders a small book and checks which figures it picked up, their printed widths, that the grey renders hold no colour, and the one arrowhead it should report. `screens/run.sh` crops a capture it generates and checks the crops to the pixel. `raster-aspect/run.sh` binds a tall raster and a wide one and reads each image's drawn size back out of the PDF. Like `bind/`, each needs the binder's venv for what it binds, renders or crops, and without it prints `skip`, which `--strict` and CI fail; the patterns fixture's static checks run either way.

---

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `SyntaxError: f-string: unmatched '['` | Python older than 3.12 | Run `install.sh`, which checks the version and says what to do |
| `bookcraft: no interpreter at ...` | Setup has not run, or the cache was cleared | `${CLAUDE_PLUGIN_ROOT}/scripts/install.sh` |
| `missing dependency: <name>` | The venv exists but is incomplete | Re-run `install.sh`; it upgrades in place |
| Page numbers wrong in the index | `pdftotext` is not on PATH | `brew install poppler` |
| makebook stopped working after a plugin update | Should not happen, since the venv is outside the plugin. If it does, the cache path was cleared | Re-run `install.sh` |
| Figures warn about type below 8pt | The SVG was designed at slide width | Redesign against a viewBox of 640 to 900. Widening the figure buys only 17% |
| `warning: no diagrams/README.md in the book folder` | The figure pass never ran, or never wrote its record. After a recreate this is expected until it does | Run `/makebook`'s figure pass, which writes the file. A book with no figures still lists the chapters it passed over |
| A chapter titles itself from its filename | The H1 is not line 1 | Move it to the first line; no blank line, no frontmatter above it |
| Page counts disagree with the type-size table, or differ between machines | The body font stack fell back to something other than Palatino | Install a Palatino-class serif, or bind the book on one machine consistently. See [Fonts](#fonts) |
| `warning: N image(s) were not found and are not in the package` | A figure reference resolves to nothing | Fix the path. The EPUB prints `[missing image: <path>]` in the text rather than shipping a dangling `src`, which would fail the whole book on `epubcheck`'s `RSC-007` |
| Chapters bind out of order | Unpadded chapter numbers | Zero-pad them, to three digits past 99 chapters |

---

## What ships here

```
.claude-plugin/plugin.json          name, version, metadata
scripts/install.sh                  one-time venv setup, with the Python 3.12 gate
scripts/bookcraft-python            runs a bookcraft script under that venv
scripts/test-fixtures.sh            runs every fixture folder and asserts what it reports
scripts/book_model.py               what each file in a book folder is, for the binder and every checker
skills/
  createbook/
    SKILL.md                        the procedure
    NOTES.md                        what is measured and what is asserted
    reference/primer.md             the whole rule set for a primer chapter, the default profile
    reference/reader-test.md        the reader test, the revision brief and when to stop
    reference/chapter-prose.md      the prose rules every handbook chapter follows: shape, voice, budgets
    reference/guide.md              the guide profile's own rules, with examples
    reference/narration.md          the narration profile's handoff rules
    scripts/check-book.sh           structure
    scripts/check-provenance.sh     marks pointing out
    scripts/check-references.sh     citations pointing in
    scripts/assertions.sh           the only writer of assertions.json, and its format's definition
    scripts/research-ledger.sh      checks research/ledger.json, and verifies each page carries its quotes
    fixtures/                       books that exercise the checkers, plus the run.sh
                                    fixtures for what a book folder cannot express
  makebook/
    SKILL.md                        the procedure
    requirements.txt                playwright, markdown-it-py, mdit-py-plugins, EbookLib
    scripts/build-book.py           the builder
    references/type-size.md         the arithmetic behind 14pt and the range
    scripts/render-figures.py       renders each figure in colour and grey to look at before binding
    scripts/crop-screens.py         crops screen captures to framed panels, with a print-size report
    references/diagram-style.md     figure sizing, palette, scaffolding
    references/figure-patterns.md   the layout catalog: geometry, what each mark means, ten layouts, screenshots
    references/patterns/            a template SVG for each of the ten layouts
    references/figure-template.svg  a starting point for a figure none of them fits
  updatebook/
    SKILL.md, NOTES.md
  check-claims/
    SKILL.md
    reference/judgement.md          what a verdict means and what is in scope
    scripts/render-report.py        turns per-chapter findings into one report
    fixtures/                       the appendix-versus-chapter collision, and its runner
```

`NOTES.md` files are not loaded at runtime. They record which numbers in a spec were measured and which were asserted, so anyone tightening a rule knows which kind they are touching. Read the relevant one before changing a ceiling.

---

## License

MIT. See the [repository root](https://github.com/cjus/cjus-skills).
