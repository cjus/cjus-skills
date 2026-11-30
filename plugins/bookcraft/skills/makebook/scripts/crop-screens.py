#!/usr/bin/env python3
"""Crop screen captures to the panels a spec names, and frame each crop as a
figure the binder prints at a readable size.

    crop-screens.py path/to/screens.json [--out DIR]

A full-window capture placed as a figure prints the product's text at 5 or 6pt,
because the page shrinks the whole window to a 6.0in column. A figure wants the
one panel the paragraph is about, framed, at a width where its text survives the
shrink. This makes those crops from 2x captures, and says what size the
product's own text will print at, so a crop that will not read is caught here
and not on the bound page.

The spec is a JSON file. Paths in it are relative to the spec itself:

    {
      "scale": 2,
      "text_px": 13,
      "out": ".",
      "crops": [
        {"name": "settings-panel", "capture": "captures/settings.png",
         "regions": [[24, 96, 480, 320]]},
        {"name": "before-and-after", "capture": "captures/editor.png",
         "regions": [[0, 40, 560, 120], [0, 400, 560, 120]]}
      ]
    }

- `regions` are `[x, y, width, height]` in CSS px, the units the browser's own
  inspector measures in, not in capture pixels. Two or more regions of one
  capture are stacked top to bottom on one canvas, each framed.
- `scale` is the device pixel ratio the captures were taken at, 2 by default.
- `text_px` is the product's body text in CSS px, 13 by default. It is what the
  print-size report is measured against.
- `out` is where the crops are written, the spec's own folder by default;
  `--out` overrides it. Each crop is written as `<name>.png`. A crop whose file
  would land on a capture the spec names, or on an earlier crop in the same
  run, is refused, so a capture is never replaced by its own crop. Names are
  compared ignoring case, because macOS's default volume ignores it.

Each region is drawn with a hairline border on a light grey canvas with 24 CSS
px around it and between stacked regions. The canvas is at least 600 CSS px
wide. It is never more than 1.15 times as tall as it is wide, because the binder
caps a figure at 6.9in high in a 6.0in column, and a taller figure is shrunk to
fit, taking its text down with it. A crop that would be taller gets a wider
canvas instead, and the report shows what that costs.

The crops are composed and written by the Chromium the binder already runs,
at the capture's own scale, so no capture pixel is resampled and no image
library is needed.

Exits 0 when every crop was written, whatever the report says about print size,
1 when any crop could not be made, and 2 on a usage error.
"""
from __future__ import annotations

import argparse
import base64
import importlib.util
import json
import math
import sys
from pathlib import Path


def _load_binder():
    """build-book.py, for its measures, its wide rule and its floors, so a crop
    is judged by the numbers the bind will use."""
    path = Path(__file__).resolve().parent / "build-book.py"
    spec = importlib.util.spec_from_file_location("build_book", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


bb = _load_binder()
from playwright.sync_api import sync_playwright  # noqa: E402  (bb checked it is installed)

MIN_CANVAS_PX = 600      # CSS px; at 6.0in that prints 13px text at 9.4pt
MAX_TALL = 1.15          # height over width: the binder's 6.9in cap over 6.0in
PAD_PX = 24              # around each region, and between stacked ones
CANVAS = "#F3F4F6"       # diagram-style.md's panel tint
FRAME = "#D1D5DB"        # and its hairline
PT_PER_PX = 0.75

MEDIA = {"png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg",
         "webp": "image/webp", "gif": "image/gif"}


class SpecError(Exception):
    pass


def same_file_key(path: Path) -> str:
    """A key two paths share when they can name the same file: resolved, then
    case-folded, since the default volume on macOS ignores case. On a
    case-sensitive volume this refuses a few crops that would not have
    collided, which is the cheap direction to be wrong in."""
    return str(path.resolve()).casefold()


def layout(regions: list[list[float]]) -> tuple[int, int, list[tuple[float, float]]]:
    """Canvas width and height in CSS px, and each region's top-left on it."""
    inner_w = max(r[2] for r in regions)
    width = max(MIN_CANVAS_PX, math.ceil(inner_w + 2 * PAD_PX))
    height = math.ceil(sum(r[3] for r in regions) + PAD_PX * (len(regions) + 1))
    # Too tall for the page: widen rather than shrink, so the capture keeps
    # every pixel and the report can say what the wider canvas costs.
    if height > MAX_TALL * width:
        width = math.ceil(height / MAX_TALL)
    spots, y = [], PAD_PX
    for r in regions:
        spots.append(((width - r[2]) / 2, y))
        y += r[3] + PAD_PX
    return width, height, spots


def check_crop(crop: dict, root: Path, scale: float) -> tuple[str, Path, list, tuple[int, int]]:
    if not isinstance(crop, dict):
        raise SpecError(f"a crop must be an object, not: {crop!r}")
    name = crop.get("name")
    if not isinstance(name, str) or not name or "/" in name or name.startswith("."):
        raise SpecError(f"a crop needs a plain file name as \"name\", not: {name!r}")
    cap = crop.get("capture")
    if not isinstance(cap, str) or not cap:
        raise SpecError(f"{name}: \"capture\" must name a file")
    path = (root / cap).resolve()
    if not path.is_file():
        raise SpecError(f"{name}: capture {cap} is not on disk")
    if path.suffix.lower().lstrip(".") not in MEDIA:
        raise SpecError(f"{name}: capture {cap} is not a PNG, JPEG, WebP or GIF")
    dims = bb.image_size(path.read_bytes())
    if dims is None:
        raise SpecError(f"{name}: cannot read the size of {cap}")
    css_w, css_h = dims[0] / scale, dims[1] / scale
    regions = crop.get("regions")
    if not isinstance(regions, list) or not regions:
        raise SpecError(f"{name}: \"regions\" must be a list of [x, y, width, height]")
    for r in regions:
        if (not isinstance(r, list) or len(r) != 4
                or not all(isinstance(v, (int, float)) and not isinstance(v, bool) for v in r)):
            raise SpecError(f"{name}: a region must be [x, y, width, height], not: {r!r}")
        x, y, w, h = r
        if w <= 0 or h <= 0 or x < 0 or y < 0:
            raise SpecError(f"{name}: region {r} needs a positive size and a position on the capture")
        # A region past the capture's edge would frame empty canvas as if it
        # were screen, and hide that the panel was clipped.
        if x + w > css_w or y + h > css_h:
            raise SpecError(f"{name}: region {r} runs past the capture, which is "
                            f"{css_w:g}x{css_h:g} CSS px at scale {scale:g}")
    return name, path, regions, (css_w, css_h)


def page_html(path: Path, cap_css: tuple[float, float], regions: list,
              width: int, height: int, spots: list) -> str:
    data = base64.b64encode(path.read_bytes()).decode("ascii")
    src = f"data:{MEDIA[path.suffix.lower().lstrip('.')]};base64,{data}"
    cells = []
    for (x, y, w, h), (left, top) in zip(regions, spots):
        # The frame sits outside the region, so the border never covers a
        # pixel of the screen it frames.
        cells.append(
            f'<div style="position:absolute;left:{left - 1}px;top:{top - 1}px;'
            f'width:{w}px;height:{h}px;border:1px solid {FRAME};overflow:hidden;background:#fff">'
            f'<img src="{src}" style="position:absolute;left:{-x}px;top:{-y}px;'
            f'width:{cap_css[0]}px;height:{cap_css[1]}px;max-width:none"></div>')
    return ("<!doctype html><html><head><style>html,body{margin:0}</style></head><body>"
            f'<div id="canvas" style="position:relative;width:{width}px;height:{height}px;'
            f'background:{CANVAS}">{"".join(cells)}</div></body></html>')


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(
        description="Crop screen captures to named panels and frame them as figures.")
    ap.add_argument("spec", type=Path, help="The crop spec, a JSON file")
    ap.add_argument("--out", type=Path, default=None,
                    help="Folder for the crops (default: the spec's \"out\", else its folder)")
    args = ap.parse_args(argv)

    try:
        spec = json.loads(args.spec.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError, UnicodeDecodeError) as exc:
        print(f"error: cannot read {args.spec}: {exc}", file=sys.stderr)
        return 2
    if not isinstance(spec, dict) or not isinstance(spec.get("crops"), list):
        print(f"error: {args.spec} must hold an object with a \"crops\" list", file=sys.stderr)
        return 2
    root = args.spec.resolve().parent
    scale, text_px = spec.get("scale", 2), spec.get("text_px", 13)
    for key, val in (("scale", scale), ("text_px", text_px)):
        if not isinstance(val, (int, float)) or isinstance(val, bool) or val <= 0:
            print(f"error: \"{key}\" must be a positive number, not: {val!r}", file=sys.stderr)
            return 2
    out = args.out or (root / spec.get("out", "."))
    out.mkdir(parents=True, exist_ok=True)

    # Every capture the spec names, so no crop is written over one. A crop
    # named after its capture, in the folder the captures sit in, would replace
    # the only copy of a screen that may not be capturable again.
    # Compared case-folded: macOS's default volume ignores case, so a crop named
    # Settings.png lands on the capture settings.png although the two paths
    # differ as strings.
    captures = {same_file_key(root / c["capture"]) for c in spec["crops"]
                if isinstance(c, dict) and isinstance(c.get("capture"), str)}
    targets: set[str] = set()
    failed = written = small = 0
    with sync_playwright() as pw:
        browser = pw.chromium.launch(headless=True)
        page = browser.new_page(device_scale_factor=scale)
        for crop in spec["crops"]:
            try:
                name, path, regions, cap_css = check_crop(crop, root, scale)
            except SpecError as exc:
                print(f"FAIL  {exc}")
                failed += 1
                continue
            target = (out / f"{name}.png").resolve()
            key = same_file_key(target)
            if key in captures:
                print(f"FAIL  {name}: {target.name} would be written over a capture the spec "
                      f"names; rename the crop or set \"out\" to another folder")
                failed += 1
                continue
            if key in targets:
                print(f"FAIL  {name}: an earlier crop in this spec is already named {name}, "
                      f"ignoring case")
                failed += 1
                continue
            targets.add(key)
            width, height, spots = layout(regions)
            page.set_viewport_size({"width": width, "height": height})
            page.set_content(page_html(path, cap_css, regions, width, height, spots))
            page.wait_for_function(
                "[...document.images].every(i => i.complete && i.naturalWidth)")
            page.locator("#canvas").screenshot(path=str(target))
            written += 1

            wide = width / height >= bb.WIDE_ASPECT
            measure = bb.WIDE_MEASURE_PT if wide else bb.COLUMN_MEASURE_PT
            # The canvas prints at the measure's width unless the height cap
            # bites first; the 1.15 limit above is what keeps it from biting.
            text_pt = text_px * measure / width
            dpi = width * scale / (measure / 72)
            where = "wide, 7.0in" if wide else "6.0in"
            stacked = f", {len(regions)} regions stacked" if len(regions) > 1 else ""
            print(f"ok    {name}: {width}x{height} CSS px canvas{stacked}, prints at "
                  f"{where}: {text_px:g}px text at {text_pt:.1f}pt, {dpi:.0f} DPI")
            if text_pt < bb.MIN_LEGIBLE_PT:
                small += 1
                print(f"WARN  {name}: the product's text prints at {text_pt:.1f}pt, "
                      f"under the {bb.MIN_LEGIBLE_PT:.0f}pt floor figure labels are held to; "
                      f"crop to a narrower panel, or stack narrower regions")
        browser.close()

    print(f"{written} of {len(spec['crops'])} crop(s) written to {out}; "
          f"{small} print the product's text under {bb.MIN_LEGIBLE_PT:.0f}pt")
    print("Look at every crop: a clipped border or a cut-off label shows only there.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
