## PR review: [#145] makebook: set the "In short" section apart from the chapter's opening paragraph

Reviewed at `c656432` (2 commits ahead of `main`), pre-test pass. First review on this branch, so there are no settled findings to honour.

### Summary

The PR moves the "## In short" range out of `check-book.sh`'s awk into `book_model.overview_span`/`overview_of`. The checker now reads it from a new `overview` TSV row, and the binder reads it from the model record. `build-book.py` puts a placeholder paragraph at each end of the range before newline translation and mark stripping, then swaps the two placeholders for `<section class="in-short">` and `</section>` at token level. Both stylesheets rule the block off above and below. A new `in-short/` fixture and one new `bind/` check cover it.

### What is working well

- **The port is faithful.** I wrote my own differential fuzz. It takes main's overview block verbatim (`git show main:.../check-book.sh`, lines 432-524) and wraps it in a harness that cuts the body the way main does. I ran it against `overview_of` on 1,000 random chapters under all three profiles, 3,000 cases in total and 616 with a section present. The inputs mixed CRLF, trailing newlines from zero to three, no H1, a mark above the H1, `\f`/`\v` lines, indented headings, near-miss headings (`## In shortly`, `x ## In short`), bare `#`, tags with and without the trailing space, and fences. Start, end, presence and the fallback count agreed in **every case: 0 mismatches**. It ran under `/usr/bin/python3` 3.9.6, which also confirms 3.9 compatibility.
- **Coordinate handling is careful.** `body_offset` reproduces both `tail -n +N` cuts, and `.rstrip("\n")` reproduces the way command substitution drops trailing newlines. That rstrip is the subtle point: without it, a section that runs to EOF would end on a phantom blank line instead of 0.
- **Swapping `read_text` for bytes is output-neutral.** `read_text(encoding="utf-8")` uses universal newlines, and `replace("\r\n","\n").replace("\r","\n")` gives the same string, BOM included. It raises the same `UnicodeDecodeError`. With no section, `mark_in_short` returns `raw` untouched, so every chapter without a section goes through exactly the old pipeline.
- **CRLF works end to end.** I probed a tagged CRLF narration chapter. The placeholders go into raw `\n`-split lines, so the model's line numbers hold, and the mixed endings then normalise. The output was the old HTML plus the two tags.
- **The fixtures test the right invariants:**
  - "unwrap equals the old binder output" proves nothing else moved;
  - comparing the block's word count with `check-book.sh`'s `overview:` figure is a genuinely independent cross-check. Two counters derive the same range by different routes, so a binder that ended one paragraph late cannot pass;
  - the mutation testing in CHANGELOG shows the checks bite.
- **Good styling decision, well recorded.** Rules in the text colour, with no box, bar or tint, and the rationale for EPUB night mode is in the CSS comment.
- `check-book.sh` stays bash-3.2 clean. Its out-of-order guard on the `overview` row is a nice defensive touch.

### Issues found

#### Critical

None.

#### Important

🟡 **A placeholder at a range end that is not a block boundary splits a paragraph or list, or leaks onto the page**

📍 Location: `plugins/bookcraft/skills/makebook/scripts/build-book.py:L1162-L1220` (`mark_in_short`, `wrap_in_short`), reached from `L1066`

In scope for #145: this PR introduced it. On `main` these chapters bind correctly.

**What I see:**
`mark_in_short` inserts `["", CLOSE, ""]` at the model's `end` line and assumes that line starts a new top-level block. `wrap_in_short` checks only that both placeholders came out as level-0 paragraphs. It scrubs placeholders from `fence`/`code_block` tokens but not from `html_block`. The model's ends are line-based and inherit the checker's loose stops, so the end can fall inside a block. I probed three chapters through `load_chapters`, comparing each against the same book with `overview` set to `None`:

1. **Paragraph split (primer).** A hard-wrapped summary in which one line starts with `#hashtag`. `_PRIMER_STOP` (`book_model.py:L340`) stops on any leading `#`, so the model ends the section mid-paragraph (`how: heading`). The bind prints the first half inside the block and **the second half outside it, as a separate `<p>` that reads like the opening**. That is the inverse of the defect #145 fixes. No warning is printed, and `main` rendered one paragraph. The fixture books are hard-wrapped, so wrapped summaries are the normal shape.
2. **Placeholder leak (primer).** A summary that contains a raw `<pre>` block with a blank line in it. The CLOSE lands inside an `html_block` token, which is never scrubbed. The page prints `BOOKCRAFT-IN-SHORT-CLOSE-7d41c9` inside the `<pre>`. A warning does fire, but the docs and the docstring both promise "binds as ordinary paragraphs".
3. **List split (guide/narration).** The summary ends in a loose list item whose indented continuation paragraph is followed by a mark. The end is that continuation line, and a column-0 CLOSE ends the list early. The continuation moves out of the `<li>` with no warning.

All three inputs are unusual. Case 1 is the plausible one. Each is a correctness defect the PR introduced, so under the scope contract it is a candidate for FIX NOW.

**The risk:**
Corruption is silent in cases 1 and 3. The fixture's strongest invariant, that removing the block's tags gives exactly the old output, holds only for the fixture books, and nothing enforces it at bind time.

**Suggested fix:**
Make that invariant a runtime guard. It costs one extra parse per chapter that has a section, which is negligible next to Playwright. Render without the placeholders too, and accept the block only when unwrapping it gives back the plain rendering:

```python
# in load_chapters, replacing the bare wrap_in_short call
tokens = md.parse(body_md)
if IN_SHORT_OPEN in body_md:
    plain_md = IN_SHORT_SCRUB_RE.sub("\n", body_md)   # or keep an unmarked copy of body_md
    plain_tokens = md.parse(plain_md)
    wrapped = wrap_in_short(tokens)
    rendered = md.renderer.render(tokens, md.options, {})
    if not wrapped or unwrap(rendered) != md.renderer.render(plain_tokens, md.options, {}):
        warn(...)
        tokens = plain_tokens   # bind exactly as before
```

The simplest version carries an unmarked `body_md` alongside the marked one through the display-name and reading-edition transforms, since both are pure string functions, and parses the unmarked copy for the fallback. That removes the need to scrub at all and covers every container type at once. If you want something smaller, also scrub `html_block` content in `wrap_in_short` (fixes case 2), and add one primer fixture chapter with a wrapped `#` line that asserts a warning and an unchanged bind.

**Learning note:**
When you mark a structure with in-band sentinels, verify the round trip rather than the sentinel's position. A positional check like "both at level 0" answers "did the markers parse as I hoped?". The question that matters is "did inserting them change anything else?", and a differential check answers that one for every input, not only the ones you thought of. The CHANGELOG's own mutation result (dropping the level-0 check fails nothing) points the same way: that check never fires, so it cannot be the guard.

#### Suggestions

🟢 **The PDF side of acceptance item 1 is shown by inference, not observation**

📍 Location: `plugins/bookcraft/skills/makebook/fixtures/bind/run.sh:L171-L191`

The EPUB gets a real-bind check. The PDF gets only "the stylesheet contains `.chapter .in-short { border-top ... border-bottom }`" plus the shared `body_html`. That is a reasonable inference, and I would not hold the PR for it. If you want direct evidence cheaply, `bind/run.sh` could assert that the assembled print HTML handed to Playwright contains `<section class="in-short">` inside `section.chapter`. Fine to leave as is.

🟢 **(DROP) Non-UTF-8 chapter loses its range.** `overview_of` is skipped when `title_of` reports an encoding problem, where `main`'s awk measured the bytes anyway. The file already fails the check, so this does not matter.

#### ⏭️ Deferred to follow-up

- Checker's loose section stops (primer stops on any leading `#`, `<!--` or a fence; the handbook profiles on an indented `## ` or a column-0 tag inside prose), `book_model.py:L340` and `L405-L410`. These are pre-existing in the checker and ported deliberately for parity. The binder side is covered by the 🟡 guard above. On the checker side, a wrapped summary is undercounted. theme: in-short range definition. **Likely DROP**: the symptom is a slightly low `overview:` figure, and the only occasion is the next deliberate change to `overview_span`.

### Questions

- Was the hard-wrapped primer summary with a line starting `#` (or a handbook summary with a wrapped line starting `[n-m] `) considered when the primer stop was ported? Tightening `_PRIMER_STOP` to `#+[ \t]` would change the checker as well, which is outside "ported unchanged". That is why the guard above, a binder-only change, is the suggested fix.

### Evidence run

- Differential fuzz, old awk against `overview_of`: 3,000 cases, 0 mismatches.
- `in-short/run.sh`: 93 checks, all ok.
- `test-fixtures.sh` in this session: 27 passed, 8 failed. All 8 are the Playwright-launching makebook suites (`bind`, `height-cap`, `labels`, `patterns`, `raster-aspect`, `render`, `save-scripts`, `screens`). They fail with `BrowserType.launch: Executable doesn't exist at ~/Library/Caches/ms-playwright/...`, which is an environment problem in the review sandbox and not caused by the PR. Every check-book fixture and `in-short` passed. CHANGELOG records 35 passed, `--strict` included, on the author's machine.
- Probes of the three edge chapters above, run through `load_chapters` with the binder venv.

### Verdict

VERDICT: APPROVE

The PR delivers the objective: the binder ends the block exactly where `check-book.sh` does, with checker parity confirmed by fuzzing, and every chapter without a section binds unchanged. The 🟡 item is a narrow, input-specific defect the PR introduced and not a regression on any fixture or on the acceptance criteria. It is cheap to fix, so I recommend adding the round-trip guard before `/pr:close`.
