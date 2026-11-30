#!/usr/bin/env python3
"""Render every SVG figure in a book to PNG, in colour and in grey, to look at
before binding.

    render-figures.py path/to/book [--out DIR] [--scale N]
    render-figures.py figure.svg [figure.svg ...] [--out DIR] [--scale N]

A figure that renders wrong fails silently: the bind succeeds, the PDF opens,
and the arrowhead sitting on the next box's label is only seen by whoever reads
that page. This puts each figure in front of the person drawing it, at the width
it will print, once in colour and once in grey, before the bind.

Given a book folder, it renders every SVG figure the bind would place, found
by the binder's own reading of the chapters: each SVG a standalone image
references, and each inline SVG, fenced or raw. Images under the folder
book.json's `slide_figures` names are slides, not figures, and are skipped, as
are raster figures, which have nothing to render. Given SVG
files, it renders those, which is how a figure is checked before it is placed.

Each figure is drawn at the width it prints at: 6.0in, or 7.0in for one wide
enough to bleed, or less for one tall enough to reach the height cap, using the
binder's own measures, wide-figure rule and caps, so the type in the PNG is the
size the page will carry. `--scale` sets the device
pixel ratio, 2 by default, which is enough to read 8pt type in the image.

The grey render applies CSS `filter: grayscale(1)` to the figure, which is how
diagram-style.md already says to check one in a browser. It stands in for the
EPUB on an e-ink screen and for a monochrome printer. A figure whose marks only
differ by hue shows it here.

It also reports any arrowhead that lands on text. That is the defect the trial
behind figure-patterns.md caught by rendering, where boxes 16px apart left the
heads on the next box's label. It is measured, not judged: the head is placed
from its marker's size and reference point, along the path's last direction,
and its points are tested against each text element's box. A line that
runs past its box is not measured, because a line ending inside a lane or a
panel is often correct, so that one is for the eye.

Writes into a fresh temporary folder unless --out names one, and never into the
book folder, so nothing it makes can be bound or committed by accident.

Exits 0 when every figure rendered, whether or not it reported arrowheads, 1
when a figure could not be read or rendered, and 2 on a usage error.
"""
from __future__ import annotations

import argparse
import importlib.util
import sys
import tempfile
from pathlib import Path


def _load_binder():
    """build-book.py, for its measures, its wide rule and its book model.

    Loaded by path because its name has a hyphen in it. Loading it is what
    keeps the two scripts from disagreeing about how wide a figure prints or
    which files a book binds as chapters.
    """
    path = Path(__file__).resolve().parent / "build-book.py"
    spec = importlib.util.spec_from_file_location("build_book", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


bb = _load_binder()
from playwright.sync_api import sync_playwright  # noqa: E402  (bb checked it is installed)

PX_PER_PT = 4 / 3

# Run in the page, once per figure. For every element that draws an arrowhead,
# the head is placed from its marker: it ends at its tip, taken as the right
# edge of the marker's box, which lies (box width - refX) beyond the path's end
# along the path's last direction, and starts one box width back from there.
# Without a viewBox the box is markerWidth wide and refX is in those units. With
# one, the box is the viewBox, refX is in its units, and both scale by
# markerWidth / viewBox width (the smaller of the two axes' ratios, as the
# default preserveAspectRatio fits it). Either way the whole is scaled by the
# stroke unless the marker is sized in user space, which is the trap
# figure-patterns.md names. Five points from base to tip are tested against
# every text element's box.
ARROW_JS = r"""
() => {
  const svg = document.querySelector('#fig svg');
  const texts = [...svg.querySelectorAll('text')].map(t => ({
    box: t.getBoundingClientRect(), label: t.textContent.trim()}));
  const hits = [];
  for (const el of svg.querySelectorAll('path, line, polyline')) {
    const ref = el.getAttribute('marker-end') || getComputedStyle(el).markerEnd;
    if (!ref || ref === 'none') continue;
    const id = (ref.match(/#([^)"']+)/) || [])[1];
    const marker = id && svg.querySelector('#' + CSS.escape(id));
    let head = 10, over = 0;
    if (marker) {
      const mw = parseFloat(marker.getAttribute('markerWidth') || '3');
      const mh = parseFloat(marker.getAttribute('markerHeight') || '3');
      const refX = parseFloat(marker.getAttribute('refX') || '0');
      const k = marker.getAttribute('markerUnits') === 'userSpaceOnUse'
        ? 1 : (parseFloat(getComputedStyle(el).strokeWidth) || 1);
      const vb = (marker.getAttribute('viewBox') || '').trim().split(/[\s,]+/).map(Number);
      let minX = 0, boxW = mw, s = 1;
      if (vb.length === 4 && vb[2] > 0 && vb[3] > 0) {
        minX = vb[0]; boxW = vb[2];
        s = Math.min(mw / vb[2], mh / vb[3]);
      }
      head = boxW * s * k;
      over = (minX + boxW - refX) * s * k;
    }
    const len = el.getTotalLength();
    const end = el.getPointAtLength(len), back = el.getPointAtLength(Math.max(0, len - 1));
    const dx = end.x - back.x, dy = end.y - back.y, n = Math.hypot(dx, dy) || 1;
    const ux = dx / n, uy = dy / n;
    const m = el.getScreenCTM();
    for (let i = 0; i <= 4; i++) {
      const d = over - head * i / 4;          // distance past the path's end
      const px = end.x + ux * d, py = end.y + uy * d;
      const x = m.a * px + m.c * py + m.e, y = m.b * px + m.d * py + m.f;
      const t = texts.find(t => x >= t.box.left - 1 && x <= t.box.right + 1
                              && y >= t.box.top - 1 && y <= t.box.bottom + 1);
      if (t) { hits.push(t.label); break; }
    }
  }
  return hits;
}
"""


def chapter_figures(folder: Path) -> tuple[list[tuple[str, str]], list[str]]:
    """(name, svg source) for every SVG figure the book's chapters place, and
    the problems met finding them.

    Found the way the binder finds them, not by a reading of its own: each
    chapter is rendered by the binder's load_chapters, and the binder's four
    figure patterns run over that HTML in figurize's order, each match stashed
    so a later pattern cannot reach inside it. A fence inside a longer fence,
    an indented code block, a `./` before a slide's path: each is whatever the
    bind makes of it, because it is the bind's own reading.
    """
    book = bb.book_model.read(folder)
    slides = bb.slide_dir_of(book["config"])
    found: list[tuple[str, str]] = []
    problems: list[str] = []
    seen: set[Path] = set()
    for ch in bb.load_chapters(folder, book):
        stem, html, inline = ch["path"].stem, ch["body_html"], [0]

        def stash(svg: str) -> str:
            inline[0] += 1
            found.append((f"{stem}-inline-{inline[0]}", svg))
            return "@@RENDERFIG@@"

        html = bb.SVG_FENCE_RE.sub(
            lambda m: stash(bb.html_mod.unescape(m.group(1)).strip()), html)
        html = bb.SVG_PARA_RE.sub(lambda m: stash(m.group(1)), html)
        html = bb.SVG_BARE_RE.sub(lambda m: stash(m.group(1)), html)
        for m in bb.IMG_PARA_RE.finditer(html):
            ref = bb.SRC_RE.search(m.group(1))
            if not ref:
                continue
            raw = bb.html_mod.unescape(ref.group(1))
            if not raw.lower().endswith(".svg"):
                continue                      # a raster: nothing to render
            if slides and raw.lstrip("./").startswith(slides):
                continue                      # a slide, not a figure
            target = (folder / raw).resolve()
            if target in seen:
                continue
            if not target.is_file():
                problems.append(f"{ch['path'].name}: {raw} is not on disk")
                continue
            seen.add(target)
            found.append((Path(raw).stem, target.read_text(encoding="utf-8")))
    return found, problems


def unique(name: str, taken: set[str]) -> str:
    """A name for a figure's PNGs that no earlier figure's PNGs share.

    Compared without case, because the macOS default volume is
    case-insensitive: "Flow" and "flow" are two figures, and with only their
    case to tell them apart the second one's PNGs would land on the first
    one's while both were reported rendered. The later one gets a suffix and
    keeps its own case, "flow-2".

    `taken` holds the output files claimed so far, not the names, since a
    figure writes two: "x.png" and "x.grey.png". A figure named "x.grey"
    would write its colour render over x's grey one, so it too takes a suffix.
    """
    def files(stem: str) -> tuple[str, str]:
        return f"{stem}.png".casefold(), f"{stem}.grey.png".casefold()

    out, n = name, 1
    while any(f in taken for f in files(out)):
        n += 1
        out = f"{name}-{n}"
    taken.update(files(out))
    return out


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(
        description="Render a book's SVG figures to PNG, in colour and in grey.")
    ap.add_argument("targets", nargs="+", type=Path,
                    help="A book folder, or one or more SVG files")
    ap.add_argument("--out", type=Path, default=None,
                    help="Folder for the PNGs (default: a new temporary folder)")
    ap.add_argument("--scale", type=float, default=2.0,
                    help="Device pixel ratio for the renders (default: 2)")
    args = ap.parse_args(argv)

    figures: list[tuple[str, str]] = []
    problems: list[str] = []
    if len(args.targets) == 1 and args.targets[0].is_dir():
        try:
            figures, problems = chapter_figures(args.targets[0])
        except bb.book_model.ModelError as exc:
            print(f"error: {exc}", file=sys.stderr)
            return 2
    else:
        for t in args.targets:
            if t.is_dir():
                print(f"error: give one book folder or SVG files, not both: {t}",
                      file=sys.stderr)
                return 2
            if t.suffix.lower() != ".svg" or not t.is_file():
                print(f"error: not an SVG file: {t}", file=sys.stderr)
                return 2
            figures.append((t.stem, t.read_text(encoding="utf-8")))

    out = args.out or Path(tempfile.mkdtemp(prefix="render-figures-"))
    out.mkdir(parents=True, exist_ok=True)
    taken: set[str] = set()
    failed = len(problems)
    warned = rendered = 0
    for p in problems:
        print(f"FAIL  {p}")

    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True)
        page = browser.new_page(device_scale_factor=args.scale)
        for name, svg in figures:
            name = unique(name, taken)
            aspect = bb.svg_aspect(svg)
            if aspect is None:
                print(f"FAIL  {name}: no usable viewBox, so it cannot be sized to the column")
                failed += 1
                continue
            wide = aspect >= bb.WIDE_ASPECT
            # The measure, unless the figure is tall enough to reach the height
            # cap, which then decides its width, as it does on the page.
            measure_px = (bb.WIDE_MEASURE_PT if wide else bb.COLUMN_MEASURE_PT) * PX_PER_PT
            cap_px = (bb.WIDE_FIGURE_MAX_HEIGHT_IN if wide else bb.FIGURE_MAX_HEIGHT_IN) * 96
            width = round(min(measure_px, cap_px * aspect))
            hits: list[str] = []
            try:
                for grey in (False, True):
                    page.set_content(
                        "<!doctype html><html><head><style>"
                        "html,body{margin:0;background:#fff}"
                        f"#fig{{width:{width}px{';filter:grayscale(1)' if grey else ''}}}"
                        "#fig svg{display:block;width:100%;height:auto}"
                        f"</style></head><body><div id=\"fig\">{svg}</div></body></html>")
                    if page.locator("#fig svg").count() != 1:
                        raise ValueError("no single <svg> element to render")
                    page.locator("#fig").screenshot(
                        path=str(out / f"{name}{'.grey' if grey else ''}.png"))
                    if not grey:
                        hits = page.evaluate(ARROW_JS)
            except Exception as exc:  # a broken figure is reported, not fatal
                print(f"FAIL  {name}: {exc}")
                failed += 1
                continue
            rendered += 1
            kind = ("wide, " if wide else "") + f"{width / 96:.2f}in"
            print(f"ok    {name}: rendered at {kind} ({width}px), colour and grey")
            for label in dict.fromkeys(hits):
                print(f"WARN  {name}: an arrowhead lands on the text \"{label}\"")
                warned += 1
        browser.close()

    print(f"{rendered} of {len(figures)} figure(s) rendered "
          f"into {out}; {warned} arrowhead(s) on text")
    print("Look at both PNGs of every figure before binding.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
