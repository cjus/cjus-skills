# Figure patterns

A catalog of the layouts that have worked in a bound book, each with a template
under `patterns/` to copy and edit. **Read `diagram-style.md` first**: its
sizing rule, palette, grey-screen rule and scaffolding still apply to every
figure. This file adds what `diagram-style.md` leaves open: one shared
geometry, a fixed meaning for each mark, and a starting shape for each layout.

The catalog is most use in an illustrated book (`"figures": "rich"`, see
`SKILL.md § Deciding where a figure helps`), where the figure pass draws many
figures and they should look like one set. A sparing book can use it too.

## Geometry

Every template is drawn on a **viewBox 720 wide**, at whatever height the
layout needs. At 720 a figure in the 6.0in column prints at 0.6 of its written
size (`diagram-style.md § The sizing rule`), so:

| Use | Size | Prints at |
|---|---|---|
| Box label, `.lbl`; code, `.cd` | 15px | 9.0pt |
| Group and lane names, `.hd` (bold, letter-spaced, capitals) | 15px | 9.0pt |
| Role names in a narrow column, `.role` | 14px bold | 8.4pt |
| Second line in a box, labels on arrows, asides, `.note` (italic) | 14px | 8.4pt |
| **The floor** | 13.5px | 8.0pt |

Never write a size under 14px. 13.5px clears the floor exactly, which leaves
nothing for a figure later redrawn wider.

A figure at least 2.6 times as wide as it is tall, which at 720 means under
277 high, takes the wide measure and bleeds into the margins
(`diagram-style.md § Wide figures`). It then prints about 17 percent larger, so
these sizes are a minimum for it, not a target.

| Element | Size |
|---|---|
| Margin from the viewBox edge to any mark | 24px |
| Box height, one line of label | 48 to 52px |
| Box height, a label and a second line | 64px |
| Box width | at least 92px, and the label plus 12px each side |
| Corner radius: a step or a plain box / a gate | 6px / 0 |
| Stroke: a box / a gate / an arrow / a bracket | 2px / 3px / 2px / 1.5px |
| Arrowhead | 10px long, 8px wide |
| **Space between two boxes an arrow joins** | **at least 28px** |
| Space between two boxes nothing joins | at least 16px |
| Inset of a box inside a lane, panel or scope | at least 16px |
| Line pitch inside a box | 20px |

**The 28px is the rule that bites.** In the trial behind this catalog (issue
#137), boxes stood 16px apart and rendering the figures showed the arrowheads
landing on the next box's label. A 16px gap holds a 10px head with 6px of shaft
only if the head is exactly 10px and stops exactly at the border; a head scaled
by its stroke, or set past the path's end, crosses it. At 28px a 10px head has
at least 16px of shaft and room to stop clear of the border.

**Size the arrowhead in user space.** A `<marker>` scales with the stroke by
default, so the 10px head in `figure-template.svg` draws 20px long on a 2px
line. Every template here declares `markerUnits="userSpaceOnUse"` with
`refX="10"`, so the tip lands exactly where the path ends. End each path 2px
short of the box it points at.

**Centre a label on its box** with `text-anchor="middle"` and a baseline 5px
below the box's centre line, which puts 15px capitals on the middle. A second
line goes 20px below the first, with the pair centred together.

## What each mark means

The same mark means the same thing in every figure in a book, so a reader who
learns it once reads the rest faster. Each meaning has a second signal besides
its hue, because the EPUB is read in grey (`diagram-style.md § Colour on an
e-ink screen`).

| Mark | Means | Drawn as | Survives grey by |
|---|---|---|---|
| Blue box | A step: something done | Fill `#EBF0F6`, stroke `#2F5FA0` 2px, rounded | Its dark border against hairline boxes |
| Amber box | A gate or a sign-off: work stops until someone decides | Fill `#F7D9A5`, stroke `#C08A1E` 3px, square corners | Square corners and the heavier border, and a label naming the decision |
| Dashed grey | A way off the main path, or something not built yet | Stroke `#6B7280` 2px, `stroke-dasharray="6 4"`, white fill, label in `#4B5563` | The dash |
| Plain box | A thing, a source or a part, with no action of its own | Fill `#FFFFFF` or `#F9FAFB`, hairline `#D1D5DB` | Its pale border |
| Red | Something wrong: broken, refused, a failure | Stroke or text `#B4261E`, **always with a word or a drawn X** | The word or the X, never the red |
| Tinted band | A lane, a panel or a scope | Fill `#F9FAFB` or `#F3F4F6`, hairline border | The border |

Red never appears alone. Blue and red are 0.5 grey steps apart, so on an e-ink
screen a red box is a blue box, and only the word or the X still says it is
wrong. Draw the X as two strokes rather than a glyph, so it does not depend on
a font.

Do not invent a fifth meaning for a hue in one figure. Where a figure needs
another distinction, give it a label.

## Choosing a layout

| The idea is... | Layout |
|---|---|
| One path, with decisions on it and ways off it | A path with gates and exits |
| A sequence too long for one row | A snaking pipeline |
| Two parties handing work back and forth | A two-sided swimlane |
| Things contained in things, and what each can reach | Nested scope |
| Several inputs that become one output | Converging sources |
| A new idea explained by a familiar one | A side-by-side analogy |
| Many starting points narrowing, step by step, to one | A fan-in trace |
| A sequence whose steps fall into named phases | Stages with group brackets |
| A procedure where who does each step matters | Steps by role |
| Where each part of a system stands | A status map |

None of these fits? Start from `figure-template.svg` and keep the geometry and
the marks above.

## The layouts

Each template uses generic labels ("Step one", "Component") so nothing in it
can be mistaken for a fact. Copy it into the book's `diagrams/` folder, rename
its id prefix, and replace every label, the `<title>` and the `<desc>`. Keep
the coordinates unless the labels need wider boxes, and recheck the 28px when
they do.

### A path with gates and exits

`patterns/path-with-gates.svg`. Four boxes in a row, the third an amber gate.
Exits drop straight down from the box they leave, dashed, to a dashed box, with
an italic note beside the line saying when the exit is taken ("if refused").

Use it for a process with a decision on it: a review, an approval, a check that
can send work back. Put the exits below the path, never above it, so the eye
reads the main path first. A row holds five boxes at most: five at 28px apart
are 112px each, and a sixth takes every box under the 92px minimum. Past five,
switch to a snaking pipeline.

### A snaking pipeline

`patterns/snaking-pipeline.svg`. Ten numbered stages in rows of four. The first
row runs left to right, the second right to left beneath it, the third left to
right again, and each row turns down at its end.

Use it for a sequence of more than five stages, which no single row at 720
can hold. Number the stages: a reversed row is read correctly only
because the numbers say so.

### A two-sided swimlane

`patterns/two-sided-swimlane.svg`. Two tinted lanes, one per side, with the
side's name at the left. One step per column, so every hand-off is an elbow
arrow that crosses into the other lane through an empty column and never
crosses a box.

Use it for a request and its response, a hand-off between two teams, or any
exchange where who holds the work matters. With three or more parties, use
steps by role.

### Nested scope

`patterns/nested-scope.svg`. Three nested rectangles, each with its name at its
top left in capitals, and an item at each level. Each level is a different tint
with a hairline border, because the tints are too close in grey to separate
themselves.

Use it for scope in a language, permissions in an organisation, or a folder
inside a project inside a workspace. Each level costs 24px of inset on every
side, so a fourth leaves the innermost scope little room for what it holds.

### Converging sources

`patterns/converging-sources.svg`. Sources stacked on the left; a line from
each meets a vertical bar, and one arrow runs from the bar to the result.

The bar is the point of the layout. Three arrows converging on one box put
three arrowheads on one spot and none of them reads. Label the single arrow
with what happens to the sources ("combined", "checked against").

### A side-by-side analogy

`patterns/side-by-side-analogy.svg`. A panel for the familiar thing and a
panel for the new one. Matching parts share a row, joined by a dashed line
marked "is like". A part of the new thing with no counterpart is dashed, and
its empty place on the left says "nothing here".

Use it where the prose explains a new idea through one the reader already
knows. **Always show where the analogy stops.** An analogy drawn with no limit
tells the reader it holds everywhere, which is how they carry it too far.

### A fan-in trace

`patterns/fan-in-trace.svg`. Four entries on the left join in pairs, the pairs
join into one shared step, and the shared step leads to the outcome. Each join
uses the bar from converging sources.

Use it for many routes into one place: four commands that all end in the same
function, four inputs that pass the same check. Read right to left, it is the
trace back from an outcome to everything that can cause it.

### Stages with group brackets

`patterns/stages-with-brackets.svg`. Five stages in a row, with brackets above
grouping them into named phases. A bracket is a line with a tick down at each
end, spanning its stages' outer edges, with its name centred above.

Use it when the steps matter and so does which phase each belongs to. The
groups go above the steps, so the row of stages reads the same with or without
them.

### Steps by role

`patterns/steps-by-role.svg`. A band per role, names at the left. Numbered
steps, one per column, each in the band of the role that does it. The arrows
run in step order, crossing bands through the next step's empty column.

Use it for a procedure whose point is who does what. Number the steps, since
the order runs across bands as well as along them. Five steps is the most that
fits beside a role column at 720.

### A status map

`patterns/status-map.svg`. Components in a grid, each with its name and its
status written as a second line. A legend below repeats the four marks with
their words: built, awaiting sign-off, not built yet, broken.

Use it for where a system stands: what exists, what is waiting, what is
planned, what is broken. The status word is what carries the meaning. The mark
only repeats it for a reader who sees colour.

## Screenshots

A screenshot is the one figure a book cannot draw: it shows what the product
looks like, so the reader can recognise it. The rules below are what made
fourteen of them print legibly in the trial behind this catalog.

**Capturing stays with the operator's own tooling.** How to reach a screen,
sign in and load the right data depends on the product, so this skill takes
captures as given and does the rest. Ask for them with these rules:

- **Capture at 2x**, a device pixel ratio of 2, so a crop has the pixels to
  print sharply. At 2x, a canvas 600 CSS px wide prints at 200 DPI in the
  column, clear of the binder's 150 DPI warning.
- **Use a light theme.** A dark screen prints as a block of ink, and on a grey
  e-ink display its text and its panels sink into one tone.
- **Use demonstration data.** Never a real customer, a real name or a real
  record. A book is handed on, and a screenshot is the part of it nobody thinks
  to check.

**Crop to the panel the paragraph discusses**, never the whole window. A
window 1,440 CSS px wide prints the product's 13px text under 4pt. Make crops
with `scripts/crop-screens.py` from a spec beside the captures:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/bookcraft-python \
  ${CLAUDE_PLUGIN_ROOT}/skills/makebook/scripts/crop-screens.py books/<book-slug>/diagrams/screens.json
```

```json
{
  "scale": 2,
  "text_px": 13,
  "crops": [
    {"name": "settings-panel", "capture": "captures/settings.png",
     "regions": [[24, 96, 480, 320]]},
    {"name": "before-and-after", "capture": "captures/editor.png",
     "regions": [[0, 40, 560, 120], [0, 400, 560, 120]]}
  ]
}
```

Each region is `[x, y, width, height]` in CSS px, as the browser's inspector
measures them. Several regions of one capture stack on one canvas, each
framed: that is how to show two parts of a screen that sit far apart without
the empty space between them. The script frames every crop with a hairline on
a light grey canvas at least 600 CSS px wide, and never lets that canvas grow
more than 1.15 times as tall as it is wide. Past that, the binder's 6.9in
height cap would shrink the figure, and its text with it. It refuses a region
that runs past the edge of its capture.

**Read the print-size report.** For each crop, it gives the size the product's
own text will print at, worked out from the binder's own measures, and a WARN
under 8pt. Crop width decides it. In the trial, crops 450 to 800 CSS px wide
printed 13px text at about 7 to 9.5pt, and two crops near 1,000 px printed
it near 6.5pt. A crop under 8pt reads, but
badly: crop tighter, or stack two narrower regions in place of one wide one.

**Look at every crop.** The script cannot see a panel's border clipped by a
region drawn a few pixels short, which the trial's renders caught, nor a label
cut in half. Open each PNG before placing it.

**Caption in the screen's own words.** A raster has no `<title>`, so its
caption is the alt text: `![The Members tab, with Invite at the top
right](diagrams/settings-panel.png)`. Name what is on the screen as the screen
names it, so a reader can find it in the product.

**Record each capture in `diagrams/README.md`**: the product's version, the
demonstration data loaded, and the scenario on screen. A screenshot goes stale
as soon as the product changes, and that line is what lets a later
`/updatebook` run know which captures to retake.

**Show what changes when a screen cannot be captured.** Some things never
appear in a page screenshot. In the trial, the open list of a native select
menu was one: no page screenshot showed it. Show the
screen before and after the choice, stacked as two regions, and let the prose
name the choice.
