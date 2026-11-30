#!/usr/bin/env python3
"""Render every SVG figure in a book to PNG, in colour and in grey, to look at
before binding.

    render-figures.py path/to/book [--out DIR] [--scale N]
    render-figures.py figure.svg [figure.svg ...] [--out DIR] [--scale N]

A figure that renders wrong fails silently: the bind succeeds, the PDF opens,
and the arrowhead sitting on the next box's label is only seen by whoever reads
that page. This puts each figure in front of the person drawing it, at the width
it will print, once in colour and once in grey, before the bind.

Given a book folder, it renders every figure the chapters place: each SVG an
image line on its own references, and each inline SVG, fenced or raw. Images
under the folder book.json's `slide_figures` names are slides, not figures, and
are skipped, as are raster figures, which have nothing to render. Given SVG
files, it renders those, which is how a figure is checked before it is placed.

Each figure is drawn at the width it prints at, 6.0in, or 7.0in for one wide
enough to bleed, using the binder's own measures and its wide-figure rule, so
the type in the PNG is the size the page will carry. `--scale` sets the device
pixel ratio, 2 by default, which is enough to read 8pt type in the image.

The grey render applies CSS `filter: grayscale(1)` to the figure, which is how
diagram-style.md already says to check one in a browser. It stands in for the
EPUB on an e-ink screen and for a monochrome printer. A figure whose marks only
differ by hue shows it here.

It also reports any arrowhead that lands on text. That is the defect the trial
behind figure-patterns.md caught by rendering, where boxes 16px apart left the
heads on the next box's label. It is measured, not judged: the head's points,
read from the rendered geometry, against each text element's box. A line that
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
import re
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

FENCE_RE = re.compile(r"^\s*(```|~~~)\s*(\S*)")
IMAGE_LINE_RE = re.compile(r'^\s*!\[[^\]]*\]\(\s*([^)\s]+)(?:\s+"[^"]*")?\s*\)\s*$')
PX_PER_PT = 4 / 3

# Run in the page, once per figure. Every element that draws an arrowhead is
# sampled along its last head-length of path, at the tip, the middle and the
# base, and each point is tested against every text element's box. The head's
# length comes from its marker: markerWidth, scaled by the stroke unless the
# marker is sized in user space, which is the trap figure-patterns.md names.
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
    let head = 10;
    if (marker) {
      const mw = parseFloat(marker.getAttribute('markerWidth') || '3');
      const sw = parseFloat(getComputedStyle(el).strokeWidth) || 1;
      head = marker.getAttribute('markerUnits') === 'userSpaceOnUse' ? mw : mw * sw;
    }
    const len = el.getTotalLength();
    const m = el.getScreenCTM();
    for (const back of [0, head / 2, head]) {
      const p = el.getPointAtLength(Math.max(0, len - back));
      const x = m.a * p.x + m.c * p.y + m.e, y = m.b * p.x + m.d * p.y + m.f;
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
    the problems met finding them."""
    book = bb.book_model.read(folder)
    slides = bb.slide_dir_of(book["config"])
    found: list[tuple[str, str]] = []
    problems: list[str] = []
    seen: set[Path] = set()
    for rec in bb.book_model.chapters(book):
        path = folder / rec["name"]
        lines = path.read_text(encoding="utf-8").splitlines()
        stem, inline, i = path.stem, 0, 0
        while i < len(lines):
            line = lines[i]
            fence = FENCE_RE.match(line)
            if fence:
                # A fenced block is skipped whole, so an image line inside one
                # is code, not a figure. An svg fence is an inline figure.
                mark, info = fence.group(1), fence.group(2).lower()
                j = i + 1
                while j < len(lines) and not lines[j].lstrip().startswith(mark):
                    j += 1
                if info == "svg":
                    inline += 1
                    found.append((f"{stem}-inline-{inline}", "\n".join(lines[i + 1:j])))
                i = j + 1
                continue
            if line.lstrip().startswith("<svg"):
                j = i
                while j < len(lines) and "</svg>" not in lines[j]:
                    j += 1
                inline += 1
                found.append((f"{stem}-inline-{inline}", "\n".join(lines[i:j + 1])))
                i = j + 1
                continue
            img = IMAGE_LINE_RE.match(line)
            if img:
                ref = img.group(1)
                if ref.lower().endswith(".svg") and not (slides and ref.startswith(slides)):
                    target = (folder / ref).resolve()
                    if target in seen:
                        pass
                    elif not target.is_file():
                        problems.append(f"{rec['name']}: {ref} is not on disk")
                    else:
                        seen.add(target)
                        found.append((Path(ref).stem, target.read_text(encoding="utf-8")))
            i += 1
    return found, problems


def unique(name: str, taken: set[str]) -> str:
    out, n = name, 1
    while out in taken:
        n += 1
        out = f"{name}-{n}"
    taken.add(out)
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
            width = round((bb.WIDE_MEASURE_PT if wide else bb.COLUMN_MEASURE_PT) * PX_PER_PT)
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
            kind = "wide, 7.0in" if wide else "6.0in"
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
