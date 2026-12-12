## PR review: [#145] makebook: set the "In short" section apart from the chapter's opening paragraph

Reviewed at `7a4fcbc` (4 commits ahead of `main`), close pass. This is a re-review, so it covers the delta since `pr-review-2026-12-05-pre-test.md` (reviewed at `c656432`), which is commits `4f9a2dd` and `7a4fcbc`, plus that review's one Important finding. The port parity of `book_model.overview_span` against main's awk was fuzzed in the earlier review and is not repeated here.

### Summary

The earlier review approved with one Important finding: a placeholder at a range end that is not a block boundary could split a paragraph or list, or print as text. `4f9a2dd` replaces the positional check with a round-trip guard. `load_chapters` now prepares each chapter twice through the new `prepare_chapter`, once as written and once with the placeholders in. `wrap_in_short` keeps the block only when removing its two tags gives exactly the unmarked render. Otherwise the bind warns and prints the unmarked render. `7a4fcbc` moves `prepare_chapter` below `load_chapters`, because `fixtures/display-names/run.sh` execs the source from `CODE_SPAN_RE` up to `def load_chapters(` under the system Python 3.9. That range skips the file's `from __future__ import annotations` at L43, so a `dict[str, str] | None` annotation inside it would fail at def time.

### What is working well

- **The fix is the general one, not a patch per case.** The earlier finding listed three ways a placeholder could corrupt a chapter. Instead of three scrubs, the guard compares against the unmarked render, which by construction is what `main` printed. It covers every container type at once, and it caught a fourth case the review had missed: a tag on the line straight after the summary, which markdown joins into the summary's paragraph. The fallback is the unmarked token stream, not a scrubbed copy of the marked one, so a refused chapter is byte-identical to `main`. I verified that on all five no-boundary chapters in both editions.
- **Deleting code made it safer.** `IN_SHORT_LINE_RE`, `IN_SHORT_SCRUB_RE`, the fence/code_block scrub and the level-0 test are all gone. `harvest_md` and `fenced` now come from the unmarked text, so a placeholder cannot reach the term harvest or the fence list by any path. Before, that relied on a regex strip.
- **Ordering is consistent.** Both renders that the comparison uses happen before `find_scripts` mutates tokens, and the renderer (`gfm-like` plus tasklists) keeps no state between renders, so rendering three times is deterministic. Nothing downstream reads `token.map`, so the line shift the placeholders cause in the marked token stream is harmless.
- **The fixtures test the refusal path the way it matters.** Each `no-boundary*` chapter asserts that the warning names it, that no block or placeholder appears, and that the body equals the no-overview bind. CHANGELOG records that removing the comparison fails the list, tag and hash cases, so the new checks bite.
- **The SKILL.md paragraph now matches the behaviour**, naming the five shapes that are refused, and the CI skip list gains the new fixture, which fixes the pre-test `checkers (python system)` failure.
- **The `7a4fcbc` diagnosis is correct.** I confirmed that the extracted range starts after the future import, and that `display-names/run.sh` passes under `/usr/bin/python3` 3.9.6.

### Does the earlier finding hold as settled?

Yes. All three of the earlier review's cases (hash wrap, raw `<pre>`, list continuation) are now fixtures, and each warns and binds exactly as `main` does. I also probed chapters outside the fixtures, comparing each against the same book with `overview` set to `None`. Every one kept its block, with unwrap equal to old, and none leaked:

- primer, summary followed directly by `---`. This is a setext heading in the source, and the block holds the `<h2>` exactly as `main` rendered it.
- primer, a wrapped summary with a reference link defined at the end of the file, plus emphasis.
- primer, a summary that is a tight list.
- narration, tagged, CRLF, with a two-paragraph summary.
- narration, tagged, a summary that is a wrapped block quote.

The reading edition of the no-boundary fixtures also refuses cleanly. The fixture only checks the default edition there, but my probe covered both.

The guard can only fail safe. `wrap_in_short` locates the first `<section class="in-short">\n` and the next `</section>\n`. If a chapter's own raw HTML carried those exact strings, the unwrap would remove the wrong pair. That makes the comparison fail and the bind refuse the block, so the worst outcome is an unnecessary warning, never a corrupted page. It is too unlikely to file (DROP).

### Issues found

#### Critical

None.

#### Important

None. The earlier 🟡 is settled, and the delta introduces no regression.

#### Suggestions

🟢 **Say why `prepare_chapter` sits below `load_chapters`**

📍 Location: `plugins/bookcraft/skills/makebook/scripts/build-book.py:L1073`

**What I see:** A helper defined after its only caller, with no comment. The reason it sits there is in the commit message and nowhere in the code.

**The risk:** A later tidy-up moves it back above its caller, and only the `checkers (python system)` CI job notices. CI does catch it, so this is cosmetic.

**Suggested fix:** Add one line above the def: `# Kept below load_chapters: display-names/run.sh execs the source up to "def load_chapters(" under Python 3.9, without the __future__ import.`

**Learning note:** When code is placed to satisfy a constraint that lives in another file, put a comment at the placement. The commit log is not where the next editor looks.

🟢 **Earlier CHANGELOG bullet now describes removed code.** The Phase 3 entry still says the top-level check "stays as a safety net" and names `fence-end/`. Both are gone, and the later entry explains why. It is a running log, so leaving it is defensible. A parenthetical "(replaced by the round-trip guard, below)" would save a reader from confusion.

#### ⏭️ Deferred to follow-up

None new. The earlier review's deferred item (the checker's loose section stops, `book_model.py`) stands as recorded, and is likely DROP. With the round-trip guard in place, its only remaining symptom is a slightly low `overview:` figure on the checker side.

### Questions

None.

### Evidence run

- `makebook/fixtures/in-short/run.sh` under the binder venv: 107 ok, 0 FAIL, exit 0.
- `makebook/fixtures/display-names/run.sh` under `/usr/bin/python3` 3.9.6: exit 0.
- Probe of five extra chapters (primer setext, reference link, tight list; narration CRLF, block quote) and of all five no-boundary chapters in both editions through `load_chapters`, each compared against a no-overview bind. All matched expectations.
- I did not run the Playwright suites (a Chromium version mismatch in the local venv); CI covers them.

### Verdict

VERDICT: APPROVE

The round-trip guard settles the earlier finding for every shape tried, not only the three fixtures, and the delta introduces no regression; the two 🟢 items are optional.
