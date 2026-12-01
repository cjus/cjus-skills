---
name: createbook
description: Write a whole book from a one-line description of what the book should be. Plans a chapter outline, then narrates every chapter into its own markdown file, named so that a plain filename sort is the reading order. The finished folder is ready for /makebook. Use when asked to "write a book on X", "create a book about X", or to turn a subject into a multi-chapter set of narrations.
argument-hint: <what the book should be> [output-folder] | --recreate <old-folder> <new-folder>
---

# /createbook

Create a book about: $ARGUMENTS

A book here is a folder of markdown files, one file per chapter, named so that sorting the filenames gives the reading order. Each chapter is written against the rules for the book's profile, all in this skill's own folder: `reference/primer.md` alone for a primer, the default, and `reference/chapter-prose.md` with `reference/guide.md` or `reference/narration.md` on top for the two handbook profiles. The finished folder is the input `/makebook` expects.

**The prose specification lives here, in full, in four files.** `reference/primer.md` is the whole rule set for a primer chapter, read instead of the core and borrowing only its mark and tag grammar. For the handbook profiles, `reference/chapter-prose.md` holds the rules every chapter follows, and `reference/guide.md` and `reference/narration.md` hold each profile's own. Together they are the authority on shape, voice, budgets and the before-sending checks, and no rule about the prose comes from outside this folder. It was forked from the `/ne` skill and has since departed from it, so `/ne` is history rather than a dependency and the two are free to diverge. What still comes from outside is the pair of format constraints `/makebook` imposes on any chapter it binds, below. `NOTES.md` records what the fork changed and which of the numbers were ever measured. Copying `createbook/` and `makebook/` into another repo is enough to write and bind a book there.

## Arguments

| Argument | Meaning |
|---|---|
| First (required) | A description of the book: subject, and where useful the reader and the angle. "A practical guide to Docker for first-year CS students." Name no reader and the skill asks for one; see § 1. |
| Second (optional) | Output folder. Defaults to `books/<book-slug>/` at the repo root. |
| `--source <path>` (repeatable) | A resource the book is written against: a repo file, a folder, a PDF. See § The sources are an argument. |
| `--minutes <N>` (optional) | How long the reader has. Sizes the book. See § Sizing the book. |
| `--no-tags` (optional) | Write the book without paragraph tags. See § Paragraph tags; tagging is otherwise on. |
| `--recreate <old-folder>` | Rewrite an existing book into the output folder, which is then required and must be new. Takes no description. See § Recreating a book. |

With no first argument and no `--recreate`, ask what the book should be about and stop.

## The sources are an argument

**Under the handbook profiles, a book is a guide to a set of resources first, and to its subject second.** The resources are the authority; what the model knows fills what they leave out; the reader can tell which is which. That is what `reference/chapter-prose.md § The sources come first` asks of the prose and what steps 2 and 5 below build the machinery for.

**Under `primer`, the subject comes first.** The book's job is to get its reader up to speed on the subject, and the context the operator gave sets the scope and is the authority for every fact it covers. What the model adds is the teaching: which ideas carry the most weight, the order a learner needs them in, and how each is best explained. The context is still never contradicted and never blurred with the model's own knowledge, and the marks say which is which (`reference/primer.md § Where facts come from`). A primer is not a tour of its context, so the outline decides what to leave out as carefully as what to teach (§ 2).

**Ask for the sources when none are given.** A book written with no resources at all is entirely filled in, which is a legitimate book and a different one, so it is the operator's call rather than a default to slide into. Say what you are asking and why: without sources there is nothing to check a claim against, and every chapter's header will read `Fills in: everything`.

**A URL is stored only once it has been fetched and its words found on the page.** Online material reaches a book through the research ledger, `research/ledger.json` (§ Research the subject): each page the book draws on, from a domain the operator approved, with the verbatim words on it that support what the book takes. `research-ledger.sh verify` fetches every page and finds every quote before a chapter may cite it, so no URL in a book was written from memory. A chapter cites a ledger page as `web <id>` in its mark and links it where the reader meets the fact.

**Links rot, and the ledger is how a book finds out.** Each entry records the date it was read and the words that supported it, and `research-ledger.sh verify`, run again later, fails a page that is gone or no longer carries its quote. That is the recheck. A page read online and not entered in the ledger is still `fill`, as it always was.

**What a later run can open is a repo file, a PDF or a ledger page**, because `check-references.sh`, `check-provenance.sh` and a later `/updatebook` can read each again. The source ledger in step 2 records which context sources are re-openable, so nobody later mistakes a remembered web page for a citation.

## The two constraints everything else follows from

Both were measured against `${CLAUDE_PLUGIN_ROOT}/skills/makebook/scripts/build-book.py`, not assumed.

**Chapter numbers must be zero-padded.** `/makebook` takes its chapters from the book model, which orders them with `sorted()` on the filenames (`book_model.py:classify`), a plain lexicographic sort. Unpadded numbers misorder: `bk-1-a.md`, `bk-10-c.md`, `bk-2-b.md` is the sorted order Python actually returns. Pad to two digits, or to three if the book runs past 99 chapters.

**The H1 must be the file's first line.** `/makebook` reads the chapter title from the first line once provenance marks are stripped, and only when it starts with `# ` (`book_model.py:title_of`). Anything else, a blank first line or YAML frontmatter included, drops the file to a prettified filename instead. `prettify` strips only a *leading* number (`book_model.py:prettify`), so `docker-basics-03-layers.md` would title the chapter "Docker basics 03 layers" on the contents page.

A chapter heads its parts with H2s (`reference/chapter-prose.md § Headings`), so the H1 naming the chapter is the file's first line and its only heading of that level.

## Chapter file format

```markdown
# Layers and the Build Cache

| | |
|---|---|
| **Act on this** | Order the Dockerfile so the lines that change least often come first. |
| **Draws on** | `Dockerfile`; `docs/build.md` § Caching; the `docker build` output measured 2026-09-10 |
| **Fills in** | How the cache key is computed, which the project's own docs do not describe. |

## In short

Carried in: **image** (ch. 1), the packaged filesystem a container starts from. **Dockerfile**
(ch. 2), the recipe whose lines are run in order to build one.

Week three covers the build cache: why one edit rebuilds in two seconds on one line of a
Dockerfile and in four minutes on another. Each line produces a layer, a stored snapshot of the
files that line changed. A rebuild reuses every layer above the edited line and redoes every
layer below it. The cache key, a fingerprint of a line and the files it reads, decides which
layers can be reused, and the chapter ends on where that fingerprint stops matching.

[3-1] Every image you have ever pulled arrived in pieces, and the pieces are the
reason a rebuild that changes one line finishes in two seconds...
<!-- src: Dockerfile; fill (the framing) -->

## What a layer holds

[3-2] ...
<!-- src: docs/build.md § Caching -->

[3-3] ...
<!-- src: fill -->

## Where the cache stops helping

[3-4] ...
<!-- src: assertion 3 (the docker build output) -->

## Suggested reading

Concepts this chapter stops short of. Each is a term to search, with the reason.

- **Content-addressable storage**: why two images that share a layer share it on disk.
```

This is a `guide` chapter. First line is the H1, taken from the outline. One blank line. Then the header table (`reference/chapter-prose.md § The chapter header`): three rows under `guide`, and four under `narration`, which adds a `This chapter` row above `Act on this`. Then `## In short`, required under `guide` and present under `narration` wherever the book declares `overview`, which every new narration book does. It is the first H2 in the body and carries no tag and no mark (`reference/chapter-prose.md § In short`). Then the prose, whose two or three parts each carry an H2, and whose every paragraph opens with its tag and is followed by its provenance mark, on the line directly under it. The file ends with `## Suggested reading` and its list of concepts. A chapter may also carry a list, table, fenced code block, bolded phrase or inline code span where `reference/chapter-prose.md § Never` allows one, and a figure reference on a line of its own. A `guide` chapter may also carry an H3 inside a part and up to four labelled callouts (`reference/guide.md § Headings`, `reference/guide.md § Callouts`). Nothing else: no H3s under `narration`, no frontmatter, no trailing metadata block.

**A list, a table, a fenced block, a figure, a provenance mark and the `## In short` section each take no tag and advance no paragraph number**, the same way a heading does not. A tag is an address other files cite, so dropping a table into the middle of a finished chapter must not renumber everything after it. `check-book.sh` counts them this way, so the rule is enforced rather than remembered.

**The header and the concept list are the reader's second reading**, the one who is not following the argument tonight but wants a fact out of the chapter or wants to know what it left out. Neither is optional in a book that declares them, and neither replaces the prose: a header that could stand in for the chapter means the chapter became a briefing.

**`## In short` is a third reading**, and it points the other way: the reader who has not read this chapter at all, or who read the ones before it long ago. It is the one part of the file derived from the finished chapter rather than from a source. Under `guide` it is the chapter's only summary, so it opens by saying what the chapter covers and may use the chapter's own terms with a short definition (`reference/guide.md § In short`). Under `narration` it may use no term the chapter glosses (`reference/narration.md § In short`). Under `primer` it follows the guide's summary, narrowed to this chapter alone: no carried-in line (`reference/primer.md § In short`).

**A primer chapter is simpler.** The H1 on line 1, then `## In short` directly under it, then the prose, with as many `##` sections as the explanation needs and an `###` inside one where it helps, then `## Sources and further reading` last: the context sources the chapter drew on, by the names a reader would use, and the concepts it stopped short of, each a term to search. It carries no header table, and by default no paragraph tags. Its `## In short` is one paragraph with no tag and no mark, and the opening move the outline assigns comes after it and never repeats it. Every unit still carries its provenance mark. `reference/primer.md § Shape and length` has the rest.

The two levels do different jobs and must not be confused. The H1 is the chapter title `/makebook` reads from `lines[0]`, and it is the only H1 in the file. The H2s are the part boundaries, chosen by the chapter agent against `reference/chapter-prose.md § Headings` and the profile file, and the outline does not fix them the way it fixes the terms and anchors.

## Paragraph tags

In a tagged book, which is the default, every paragraph opens with a tag naming it, then one space, then the prose:

```
[<chapter>-<paragraph>] The paragraph text begins here.
```

`[3-14]` is the fourteenth paragraph of chapter 3. The point is address: a book is long, "the bit about the cache key" is not a location, and a tag lets a person or a model say exactly which paragraph is under discussion. It is the same reason a verse gets a number.

- **The chapter half is the chapter's own number,** the one in the filename. It makes the tag unique across the whole book, which is what lets a tag be cited without also naming a file.
- **The paragraph half counts 1, 2, 3 through the chapter body** and restarts at 1 in the next chapter. Count every paragraph in order, including the opening one.
- **Headings take no tag.** The H1 and the H2s are not paragraphs. The counter ignores them and does not skip a number for them.
- **No leading zeros, and a plain ASCII hyphen.** The filename pads its chapter number so that a lexicographic sort orders the book; a tag gets typed into a conversation instead, so `[3-7]` rather than `[03-7]`. Two spellings would give one paragraph two names.
- **A chapter is tagged throughout or not at all,** and so is a book.
- **A revision may add a paragraph with a lettered tag**, `[3-14a]` after `[3-14]`, so no existing tag moves (`reference/chapter-prose.md § Paragraph tags`). This skill never writes one; `/updatebook` does, and every checker that reads a tag accepts the form.

**Tagging is on unless the operator passes `--no-tags`, except under `primer`, where it is off unless the operator asks for it.** A primer is read, not cited by paragraph. Turn it off for a book meant to read as an ordinary book, where an address at the head of every paragraph is noise the reader did not ask for. Keep it on for anything that will be discussed rather than only read: a reference, a course guide, a document someone will argue with a model about. Ask if the argument gives no signal, since it is cheap to ask now and costs a rewrite later.

**Whichever way it goes, record it in `book.json` as `"tags": true` or `"tags": false`.** That is what lets `check-book.sh` check the book strictly without being handed a flag, and what tells a later session which kind of book it is holding. A book that declares nothing is checked in the weakest mode available, and the checker says so on its summary rather than letting the weaker run read as a pass.

**The tag is not markdown, and it reaches the bound book.** `[3-14]` is a CommonMark shortcut reference link only when a matching `[3-14]: url` definition exists, and chapter prose has none, so it renders as literal text. Verified against `/makebook`'s own renderer (`build-book.py:markdown_renderer`) rather than a stand-in: the tag survives into the HTML, the PDF and the EPUB, and through `strip_markdown` as well. That is intended. A reader citing a paragraph from the PDF reads the same address the markdown carries.

**The reported prose figure measures prose, so `check-book.sh` strips the tags before counting.** Left in, `wc -w` scores each tag as a word and a chapter's reported length drifts up by its paragraph count.

## Filenames

```
<book-slug>-<NN>-<chapter-slug>.md
```

- `<book-slug>` comes from the book title, lowercased, non-alphanumerics collapsed to single hyphens. Hold it to about four words so filenames stay readable.
- `<NN>` is the zero-padded chapter number, starting at `01`.
- `<chapter-slug>` is the chapter title through the same slug rule.
- Dashes only. No spaces, no underscores, no capitals.

**The book slug may not contain a digit, and the checker enforces it.** The chapter number is found by taking the filename's first digit run, so `docker-101-guide-01-layers.md` offers two candidates and the read is ambiguous. The chapter slug may still hold digits (`...-07-normalization-from-1nf-to-bcnf.md`), because everything after the number is unambiguous. **An appendix is the exception, and is read before this rule is tried:** `<book-slug>-appendix-N-<slug>.md` numbers in its own sequence, so its N is an appendix number rather than a chapter one. Every tool reads a filename through the plugin's book model (`scripts/book_model.py`), which branches on that first, which is what keeps appendix 1 from colliding with chapter 1.

This is a hard rule rather than a preference, and it is why a course book about DB300 is titled "Teaching DB300 Data Modeling" and slugged `teaching-data-modeling`. Shorten the slug; the title keeps the number.

Example, for "Docker for First-Year Students":

```
docker-first-year-01-what-a-container-actually-is.md
docker-first-year-02-images-and-layers.md
docker-first-year-03-the-build-cache.md
```

## The assertions file

A book rests on its sources and on everything it was told or settled along the way. `book.json` records the sources, and a later run can open them again. **`assertions.json`, beside it, records the rest**: every claim the book stands behind that a fresh run of this skill would not reproduce from the brief and the sources alone. That test decides what goes in, and it keeps the file small. A claim a source makes stays out, because the source is already its record. The model's own `fill` stays out until the operator adopts it.

The file is for the recreate. While a book is only patched, the prose holding those claims stays where it is and nothing is lost. A recreate writes every chapter fresh from the outline and the sources, and whatever lived only in the old prose goes with it: a premise that changed, a recommendation the operator acted on, a ruling with no source, an answer key that was derived and then corrected.

**Write it through the helper, never by hand.** The helper is the file's only writer, and its `check` is the only definition of the format. Where this section and `check` disagree, `check` is right.

```bash
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/assertions.sh <command> books/<book-slug> [options]
```

| Command | What it does |
|---|---|
| `init` | Creates the file with its `created` and `brief` blocks and no entries. Refuses a folder that already has one |
| `brief` | Records a correction to the persona or to where it or the profile came from. Fills an argument a backfill left `null`, and never replaces one |
| `add` | Appends one entry under the next ID |
| `supersede <id>` | Appends the replacement and writes both links in one step |
| `retire <id>` | Takes an entry out of force, with the reason |
| `correct <id>` | Changes one answer in a `settled` entry's set, recording the date and the answer it replaced |
| `expect <id>...` | Turns `legacy` entries into `expected`. `--all` turns every one that holds, which is what a recreate does |
| `list` | The table to show the operator at a gate. Show this, never the raw JSON |
| `check` | Every rule of the format. Exits 0 when the file passes, 1 when it does not, 2 when there is nothing to check |

`assertions.sh <command> --help` lists the flags, and each flag writes the key of the same name, with a hyphen for the underscore. Pass a value that may begin with a hyphen, such as the argument, as `--flag="value"`. **Every write checks the whole file before and after**, so the helper cannot leave a file `check` rejects, and a flag left off comes back as the key it would have written. A file declaring a newer `format` than this bookcraft knows stops every command with a message to update bookcraft.

**One writer at a time, and it is the session running the skill.** Each write reads the whole file, changes it and writes it back, so two writers at once lose one of the changes with nothing saying so. That is why a chapter agent never writes the file (§ 5).

**The file never names a chapter number or a paragraph tag**, because a recreate renumbers both. An entry says what is true, never where the book says it.

| Block | Rule |
|---|---|
| `format` | `1` |
| `created` | `date` and `how`: `createbook`, or `backfill` with `from` (what it read), `candidates` and `confirmed`. Required even with no entries, because it is what tells a file that searched and found nothing from one written to get past a presence check |
| `brief` | `argument`, the `/createbook` argument verbatim. `reader`, the persona as one sentence. `reader_origin` and `profile_origin`, each `argument`, `operator` or `inferred`. `reader_inferred`, where part of a given persona was inferred, names that part. The profile's value stays in `book.json`. A backfill may write the argument as `null` and an origin as `unrecorded`, because a book written before this file existed never saved them, and a paraphrase recorded as the argument is what the field exists to prevent |
| `next_id` | The ID the next entry gets. Entries are retired, never deleted, so every ID below it is present and a mark citing one never comes to mean a different claim |
| `entries` | The entries, below |

| Kind | Holds | For example |
|---|---|---|
| `given` | A fact the operator supplied that no source file holds | A class roster, read from a portal behind sign-in |
| `ruling` | A decision on how to treat the sources or the scope: which source wins, a conflict left open, something included or excluded | The live site outranks the older PDF. No compensation figures |
| `premise` | A fact the book's plans are built on, sourced or not. Changing one is a rewrite (`updatebook § When to stop editing in place`), not a patch | The class size. The date of the first session |
| `adopted` | A recommendation the book made that the operator accepted or acted on | An exam window worked back from a testing center's lead time |
| `measured` | A live measurement: what was run, on what, and the result | A command's output on this machine |
| `settled` | A misreading a review corrected, or a derived answer that was checked. Kept so a fresh reading does not make the same mistake | A corrected answer key. A PDF whose printed page numbers are offset from its page index |

| Field | Rule |
|---|---|
| `id` | A whole number the helper allocates. Never reused, even after its entry is retired |
| `kind` | One of the six above |
| `statement` | The claim, in one sentence |
| `origin` | `by` (`operator`, `book` or `measurement`), an optional `how`, and `date`. A `given` entry is by the `operator`, and `measurement` is a `measured` entry's origin and no other kind's |
| `applies_to` | `prose` when sentences rest on the entry and their marks should cite it. `book` when it governs the whole book, such as an exclusion or a ruling on which source wins |
| `citation` | On a `prose` entry only. `expected`, or `legacy` when the prose resting on the entry was written before the file existed, so no mark cites it yet. Only a backfilled file carries `legacy` |
| `status` | `holds`, `superseded` with `superseded_by`, or `retired` with `retired_reason`. The replacement carries `supersedes`, the two links must agree, and an entry supersedes only an older one |
| `reaches`, `search` | Required on a `premise`: what it reaches, and phrases that find prose built on it, so a superseded premise can be swept for. A replacement needs phrases of its own, since the old ones find the old value |
| `measurement` | Required on a `measured` entry: `ran`, `on` and `result` |
| `acted_on` | Required on an `adopted` entry: what the operator did with the recommendation |
| `corrects`, `answers` | Optional on a `settled` entry. `corrects` holds the reading the entry replaces. `answers` is a set of `item` and `answer` pairs, no item twice. A corrected item also carries `corrected`, the date, and `was`, the answer it replaced, so the old mistake stays on record for a fresh derivation that makes it again |

**No other key is allowed anywhere in the file.** A misspelt key is the likeliest error, and `check` names the nearest key that exists.

**Marks cite entries.** A unit resting on an entry names it in its provenance mark as `assertion <id>`, one entry to a component (`reference/chapter-prose.md § Provenance`). The link runs one way, from the prose to the file, and `check-provenance.sh` reads it at step 7. No `sources` key or `unsourced` label may start with `assertion`, or be `web` or start with `web `, because both words are reserved.

## Procedure

### 1. Derive the book

From the argument, settle the title, the slug, the reader, and the angle. The reader is load-bearing: a chapter is written for one specific tired person (`reference/chapter-prose.md § The reader`), so "first-year CS students" and "senior engineers new to containers" produce different books from the same subject.

**When the argument names no reader, ask before going further.** Three questions: who they are, what they must be able to do when they finish, and what they can be assumed to know already. The last is the one that changes the book, since it sets what every chapter may leave unglossed: it becomes the reader's knowledge boundary at § 2. The second becomes the coverage ledger's items, where the book serves no course whose graded work would set them. **Ask now, for the reason the other two underspecified inputs are asked about now** (§ Sizing the book, § Paragraph tags): it is one answer at this point and a rewrite of every chapter after. Where the operator declines to answer, infer a persona and mark it inferred at the gate (§ 3).

**This asks for the domain persona, not the reading posture.** Under the handbook profiles, the posture at `reference/chapter-prose.md § The reader` — attentive, short on working memory, reading once straight through and returning later for one fact — is fixed by design for every book this skill writes. It is not the operator's to change here and not a chapter agent's to renegotiate. What the argument supplies, and what the three questions above ask for, is who that person is and what they already know.

**Settle the profile here too.** Three rule sets exist. `reference/primer.md` stands alone. `reference/guide.md` and `reference/narration.md` are the handbook profiles, each read on top of `reference/chapter-prose.md`. Which one a book is written under is a book-level fact, not a chapter's choice:

| Profile | For | Reads like |
|---|---|---|
| `primer` (the default) | A short book that gets a reader up to speed on a subject, built from the context given at creation time. The reader has an hour or two and reads it through. | A selected subject in the order a learner needs it, each idea started from a problem the reader can see and explained with the device that suits it: a demonstration, a worked trace, a small table. Paragraphs and chapters as long as their content, under ceilings. |
| `guide` | A handbook opened at one chapter the week it is needed, scanned under time pressure, returned to with a specific question, whose job is fidelity to a set of documents. A preparation guide, a runbook. | Chapters that stand alone, headings that carry the point, callouts marking what kind of sentence you are reading, numbered procedures, reference matter in appendices. |
| `narration` | A handbook read once, straight through, in order, built closely on its documents. A long-form argument. | Chapters chained noun to noun, headings redundant with the prose, every part exiting on a weakness. |

**The first test is what the book is for.** A book that should get someone up to speed on a subject is a primer, whatever the context looks like. A book whose job is to stay faithful to a set of documents, so a reader can act on them, a course's dates and keys, a system's runbook, is a handbook, and the two handbook profiles are for that. `NOTES.md § The primer profile, 2026-11-18` records the trial behind the split.

**Between the two handbook profiles, the test is whether the reader opens the book at chapter one.** Someone preparing to teach week nine opens chapter nine, on a Saturday, having read chapter eight a month ago. Everything the narration rules buy that reader costs them instead, which is the finding `NOTES.md § The guide profile` records.

**Decide it before the outline and never after the chapters exist.** It is one word in `book.json` at this point and a rewrite of every chapter afterwards, which is why it goes to the operator at the gate (§ 3) alongside the tag decision and for the same reason. Where the argument does not say and the subject does not obviously answer it, **write `primer`** and say at the gate that you did.

**`primer` is the default this skill writes, and `narration` is what the checker assumes when the key is absent.** Those are two different defaults and both are deliberate. A new book gets `"profile": "primer"` in `book.json` because the commonest request is a small book that gets someone up to speed. Before the primer existed the default was `guide`, for a book built from a set of sources and opened at the chapter somebody needs. That is still the right profile for such a book. `check-book.sh` still reads an absent key as `narration`, because every book written before profiles existed has to keep passing untouched, and re-checking one under rules it was not written to would fail it on a `## In short` section nobody had asked for. So the default changes what gets **written**, never how an existing book is **read** (`NOTES.md § The guide profile`).

**Choose `guide` where the book's job is fidelity to documents a reader will act on**, and `narration` where such a book is read start to finish, a long-form argument whose chapters build one case. Say so at the gate the same way.

**Then start `assertions.json`, before the outline exists** (§ The assertions file):

```bash
mkdir -p books/<book-slug>
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/assertions.sh init books/<book-slug> \
  --how createbook --argument="<the whole argument, verbatim>" \
  --reader "<the persona, as one sentence>" --reader-origin <argument|operator|inferred> \
  [--reader-inferred "<the part of a given persona you supplied>"] \
  --profile-origin <argument|operator|inferred>
```

**The argument goes in verbatim, flags and all.** It is the only record of what was asked for. The outline paraphrases it, and a recreate that starts from a paraphrase starts from a different book. The origins are what § 3 states at the gate, so write them the way § 3 will say them, and when the gate corrects the persona or an origin, record the correction with `assertions.sh brief`.

### Under the primer profile

The procedure below is the same for every profile: derive the book, plan and confirm the outline, write `book.json` and a sample, draft, check, report. A primer changes what several steps decide, and this section is where those changes live. Where a step below speaks of the header table, the carried-in line, part counts, handoff nouns or the anchor and term budgets, those are handbook rules and do not reach a primer chapter. `## In short` does reach it, without the carried-in line (`reference/primer.md § In short`).

**Size from a reading budget** (§ Sizing the book). Ask the operator how long the reader has, and default to 60 to 90 minutes. A primer chapter came to about 2,000 words on the page in the trial, prose, code and tables together, which is about eleven minutes at 175 words a minute. So the chapter count is roughly the budget in minutes divided by eleven: eight chapters for ninety minutes. The budget binds the whole book. It goes into `book.json` as `reading_budget` (§ 4), `check-book.sh` reports a book that runs past it, and step 9 reports the book against it.

**Selection comes first in the outline** (§ 2), before the chapter list and beside the source ledger. Sort everything the context covers into three columns:

| Teach | Mention, with a pointer | Leave to the source |
|---|---|---|
| The ideas that carry the most weight, explained in full | Ideas the reader should know exist: one or two sentences each, and where to read more | Refinements, history, detail the reader does not need to get up to speed |

Where the context measures what its ideas are worth, let that guide the sort. The gate (§ 3) shows the selection with a reason beside each cut, and leads with it.

**Order the chapters by what a learner must understand first**, never by the order the context's documents use. Where the book is drawn from a larger one, the outline says how the two are told apart: this book's chapters by number, the source's by title or as "the full-length book's chapter N", and any numbering of the source's own (stages, versions) explained once, in the chapter that first needs it.

**Each chapter row in a primer outline carries:**

- **Number, title and filename.**
- **Job:** two or three sentences on what this chapter explains, specific enough that someone else could write it.
- **Teaches, mentions, leaves:** the chapter's share of the selection.
- **Context:** the context files the chapter draws on, by path, with sections where that helps.
- **Defines** and **uses plainly:** the terms this chapter defines, the knowledge boundary's everyday words among them (§ 2), and the terms earlier chapters defined that it may use without defining again.
- **Owns:** the demonstrations and measured results this chapter shows. No other chapter shows them.
- **Opens with:** the move the chapter makes first after its `## In short`: a concrete problem, a scene, a measurement, a question put directly, a position or input where the obvious answer fails. **Neighbouring chapters open differently, and no chapter opens by summarising earlier ones.** Parallel chapter agents cannot see each other, so left alone they converge: before openings were assigned, seven of eight trial chapters opened on a recap.
- **Try it:** whether the chapter ends its explanation with a short section of commands the reader can run. Only where the context gives commands worth running, and never every chapter by default.
- **Carries:** the IDs of the `prose` entries in `assertions.json` this chapter rests on, as for any profile (§ 2). Prompt item 9 hands them to the agent.
- **Fills in:** what this chapter supplies that the context does not. Prompt item 10.
- **Stops short of:** the concepts the closing section lists as terms to search. Prompt item 11.

**Book-wide conventions** sit at the top of the outline. Each recurring device the book relies on, a unit, a notation, a numbering scheme, a tool's output format, is explained once, in a named chapter, and used plainly after it. Each convention goes into every chapter agent's prompt (§ 5).

**`book.json` for a primer** (§ 4) is the template with `"profile": "primer"`, `"tags": false` unless the operator asked for tags, and `"overview": true`, so every chapter opens on `## In short` (`reference/primer.md § In short`). `edition` is left out, since the profile does not use it. Keep `provenance` and `suggested_reading`. Under `primer` the closing section `suggested_reading` declares is `## Sources and further reading`, and `glossary` is optional.

**The chapter agent's prompt** (§ 5) carries `reference/primer.md` alone at item 1, never `chapter-prose.md` beside it, since the two disagree on purpose. Item 3 is the chapter's job and its assigned opening move. Item 6's file format is the primer's (§ Chapter file format). Items about handoff nouns and anchor budgets do not apply. The book-wide conventions go in with the terms at item 4.

**Step 6** writes `about-this-book.md` as for any book, a glossary only where the book declares one, and then `## In short` in every chapter from the finished chapters, as for a guide. A primer's summary carries no carried-in line.

**`check-book.sh` reads the profile** (§ 7). Under `primer` it allows any number of `##` sections and an `###` inside one, and allows appendices. It reports a paragraph past 100 words and never fails one. It requires `## Sources and further reading` last where the book declares `suggested_reading`. Where the book declares `overview`, it requires `## In short` directly under the H1 with nothing between, fails one that is empty or opens on a carried-in line, and reports a summary over 120 words or one sharing a run of eight words with the chapter, as under `guide`. It still fails an em dash, a block quote, a missing mark and every structural fault it fails for the other profiles. The closing section must carry a bulleted list.

**At step 8, read the openings side by side**, all of them in a row, for a move repeated across chapters, and the closes the same way. A habit the outline did not assign shows up there and nowhere else.

### Sizing the book

**Nothing caps a chapter's length** (`reference/chapter-prose.md § Length`), so sizing is an estimate made for the operator at step 3 and never a budget handed to a chapter agent. The only book-scale evidence is the reference book: eighteen chapters running 1,675 to 1,984 words of prose, averaging 1,895, measured with `check-book.sh` on 2026-09-13. At the 175 words a minute the spec assumes, that is about eleven minutes a chapter.

**Read that average as a floor rather than a prediction.** Those chapters were written under a 2,000-word ceiling that no longer exists, and fifteen of the eighteen ran past the 1,800-word aim it carried while the longest stopped 16 words short of the ceiling itself. That distribution says what chapters ran when something was stopping them, which is not the same as what they will run now (`NOTES.md § The ceiling removed, 2026-09-13`).

**Size from what the reader has, not from how broad the subject is.**

| The operator gave you | Do this |
|---|---|
| `--minutes N` | Chapters ≈ `N / 11`, rounded to the nearest whole, under every profile. Ninety minutes is eight chapters, three hours is sixteen. |
| Sources but no minutes | Size to what the sources actually oblige the book to carry, from the ledger in step 2, and report the resulting read time at step 3 so the operator can push back. |
| Neither | Ask. Then default short: **six to ten chapters**. |

**The default is short, and this is a change from how this skill used to size a book.** It sized by breadth, which asks how much there is to say rather than how much the reader has time to hear, and a survey-shaped default is how a preparation guide becomes a three-hour read that nobody finishes. Breadth belongs in the concept list at the end of each chapter, where it costs the reader nothing.

**Allow for the summaries when sizing a primer.** Every chapter opens on `## In short`, about 120 words at most, which is about 40 seconds at 175 a minute: five chapters cost about three and a half minutes, and eight about five and a half. In a tight budget that is a real share. The trial primer used 44 of its 45 minutes before it had summaries (`NOTES.md § The chapter summary, 2026-11-30`), so a budget sized to the edge leaves no room for them. Size the chapter count so the summaries fit, rather than cutting them to make the budget.

**Time is a target and never a gate.** Do not cut a chapter the sources oblige the book to carry in order to hit a number, and do not pad to reach one. Where the two genuinely conflict, say so at step 3 and let the operator choose: the honest options are a longer book, a narrower subject, or more of the material pushed into the concept lists.

### The read-time estimate

**It counts every word on the page**, not only the prose: tables, lists, chapter headers, concept lists, the overview section and any slide notes. All of it is on the page and the reader goes through all of it.

| Where | What to divide by 175 |
|---|---|
| Step 3, before the chapters exist, under `primer` | Chapters × about 2,000 words on the page: prose, code and tables together, as measured on the trial primer (`NOTES.md § The primer profile, 2026-11-18`), plus about 120 words a chapter for `## In short`. No 1.8 factor, since the figure already counts everything |
| Step 3, before the chapters exist, under the handbook profiles | Chapters × about 1,900 words of prose — **an estimator's constant, never a drafting target** — **× 1.8 for everything else on the page** |
| Step 9, from the finished book | `check-book.sh`'s `prose`, `structure` and `overview` figures added together, which is the `read time` line it prints for a primer and for any book declaring a budget |

**The 1,900 is an input to this arithmetic and nothing else.** It is the reference book's measured average (§ Sizing the book), here to turn a chapter count into a read time before any chapter exists. It is not a length a chapter should come out at, not a line for the outline, and not a number to put in a chapter agent's prompt. `reference/chapter-prose.md § Length` sets no ceiling, no target and no floor, and `check-book.sh` reports both word figures without capping either. **A plan that says a chapter stays at about 1,900 words has turned this estimate into a budget**, which is what § Sizing the book forbids; the fix is to strike the number, not to hold the chapters to it.

**The 1.8 is one measurement on one book and it is the weakest number here.** The reference book ran 61,723 words across eighteen chapters with 34,281 of them prose, so the prose was 55.5% of the page and everything else was the rest (`NOTES.md § What the read-time estimate counts`). Report the estimate as a range where it matters, and prefer step 9's real figures to step 3's factor whenever both exist.

**This is a change, and the old estimate was understating.** It divided prose alone by 175, so a book whose header tables, session grids and concept lists came to nearly half its words was reported at a little over half its real reading time. Nothing about the book changed; the number was measuring the wrong thing.

### Research the subject

**Under `primer`, research the subject after reading the context and before writing the outline.** The context sets what the book covers. Research finds out how each idea is best taught, and brings in the general facts the context leaves unstated. Under the handbook profiles the step is optional, run where the operator asks for it.

**Propose a trusted-source list first.** A list of domains, each with what it is trusted for: the project's own documentation, a standard, a well-kept reference, papers. A sound seed is the domains the context itself cites. A domain is a host, which admits its subdomains, or a host and a path prefix such as `github.com/an-org`. The list goes into the ledger's `trusted` block, and the operator approves or edits it at the gate (§ 3). Nothing off the list is ever cited, and a page that looks valuable off the list is named to the operator rather than used.

**Run research as subagents, one per group of chapters**, so the pages read stay out of this session's context. Each agent reads its chapters' context, then researches, for every concept its chapters teach:

- **the way in**, the problem the idea solves as a learner meets it;
- **the best example or demonstration**, the context's own first;
- **what beginners get wrong**, and **what has to be understood first**;
- **a suggested device**: a worked trace, a small diagram, a table, an excerpt, a command to run;
- **general facts worth stating** that the context does not, each with its ledger entry;
- **disagreements** between an outside source and the context, or inside the context. Reported, never resolved.

Each agent writes its notes to `research/notes-<chapters>.md` and its entries to the ledger, then runs `research-ledger.sh verify` and fixes or drops its own entries until they pass. The notes are advice to the chapter writer, never bound: `check-book.sh` and `/makebook` read the book folder one level deep, so `research/` is invisible to them, as `outline-findings/` is, and `check-provenance.sh` reads only `research/ledger.json` there. **Two agents never write one file at once.** Give each its own file, `research/ledger-<group>.json`, holding the approved `trusted` block and an ID range of its own (101 up, 201 up, and so on), and have it check and verify that file with `--file research/ledger-<group>.json`. Merge the files into `research/ledger.json` when they finish, and run `verify` on the merged file once.

```bash
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/research-ledger.sh verify books/<book-slug>
```

**A research agent searches with the subject's own generic terms**, never the operator's name, the project's name or anything private from the context, since every query goes to an outside service.

**A trusted site that blocks automated fetching** answers the check with a page too short to search. The operator can save the page by hand into `research/pages/` and name it in the entry's `page_file`. `verify` then reads that copy and says so on its line. Otherwise the source is dropped.

**The ledger records which pages each chapter may cite**, through each entry's `chapters`, and the outline rows name them alongside the context each chapter draws on.

### 2. Plan the outline, and write it down

Write `OUTLINE.md` in the book folder before any chapter exists.

**The source ledger comes first, before the chapter list.** It is the artifact everything else in this skill derives from, and writing it is how you find out whether the book you were asked for is the book the resources support.

| Column | Holds |
|---|---|
| **Source** | The file, document or search terms. A repo path with its section, a PDF with its page count, or the terms for something read online. |
| **Re-openable** | Yes for a repo file or a PDF, which `check-references.sh` and a later `/updatebook` can read again. No for anything web-derived and not in the research ledger, which is filled-in tier. A ledger page is cited through the research ledger, not this table. **Every `Yes` row becomes an entry in `book.json`'s `sources` map at step 4**, keyed by the shorthand the marks will use, which is what lets `check-provenance.sh` open it again. |
| **What the book owes it** | The specific claims, figures, tables or policies this source is the authority for. Not a summary of the source: a list of what the book takes from it. |
| **Paid by** | The chapters that carry them, filled in once the chapter list exists. |

Then, below it, two things the ledger produces:

- **What the sources do not cover.** The gaps, named as concepts. These become the chapters' concept lists (`reference/chapter-prose.md § Suggested reading`), so writing them here is what stops twenty chapters each inventing their own edge.
- **What the book fills in, and where.** The stretches the model's own knowledge supplies. A chapter that is mostly filled in is recorded here as such rather than discovered at drafting.

**Then the coverage ledger: everything the reader must be able to do or answer, each mapped to the chapter that teaches it.** For a course, the items are its graded work, taken from the sources: each assignment, exam, quiz and pass-off. Otherwise they are the outcomes the brief names, the answer to § 1's second question. Where neither states them, propose the items yourself and mark them inferred at § 3, as a persona is. A ledger built from memory of what courses usually grade is a guess, for the reason the source ledger is read from the sources.

| Column | Holds |
|---|---|
| **Item** | What the reader must do or answer, specific enough to check: an assignment by name, a question type, a task. |
| **Stated in** | Where the item comes from: a ledger source with its locator, or the brief. |
| **Taught in** | The chapter that teaches it, and the part where the outline already knows it. |

**An unmapped item is a defect**, shown at § 3 and fixed before the gate closes. A row mapped to a chapter whose brief never mentions the item is unmapped in all but name, so read each row against the brief it points at. The fix is a chapter that teaches the item, a brief widened to cover it, or the operator striking the item.

**Under `guide`, a teaching chapter has a shape worth offering.** `reference/guide.md § A shape for a teaching chapter` sets out three sections: at a glance, the concepts in teaching order, each explained to the reader, and grading, with any key in an appendix. **Offer it and never enforce it.** It fits a chapter that prepares someone to run a session and fits nothing else, and a chapter that fills every heading with a sentence each has produced furniture. Where a chapter's job is different, let its shape be different.

**Read every source before writing the ledger.** A ledger built from filenames is a guess, and every chapter brief below inherits it. This is the step that costs real time and the one that pays for itself: a claim the sources do not actually support is cheapest to catch here, before twenty chapters rest on it.

**Record each claim no source holds as an entry before it reaches the outline.** Reading the sources is where most of them turn up, and each is one `assertions.sh add`:

| What turned up | Kind | `applies_to` |
|---|---|---|
| Something you measured: a command run on this machine, a count taken by hand | `measured` | `prose` |
| A fact the plans will rest on that no source states, such as a class size you had to assume. Give `search` the phrases the prose will use for it | `premise`, by `book` | `prose` |
| Two sources that disagree, and which one the book follows, or that it states the conflict and leaves it open | `ruling`, by `book` | `book` |
| Something the book keeps out: a name, a figure, a code | `ruling`, by `book` | `book` |

Each of these is yours to propose and the operator's to settle at § 3. **The outline holds no register of its own.** Measurements, rulings, exclusions and settled decisions live in the file and nowhere else, and an outline row cites one by its ID where it needs to. A recreate writes a new outline, so a decision kept only in the old one goes with it.

For every chapter the outline then carries:

- **Number, title, and filename.**
- **The brief:** two or three sentences on what this chapter explains, specific enough that someone else could write it.
- **Draws on:** the ledger rows this chapter pays, which become the chapter header's Draws-on row.
- **Fills in:** what this chapter supplies that the sources do not, which becomes its Fills-in row.
- **Carries:** the IDs of the `prose` entries this chapter rests on, the way Draws on lists its sources. The chapter agent is given them and cites them (§ 5). A `book` entry governs every chapter and goes on no row.
- **Concept list:** the gaps this chapter ends on, taken from the ledger and checked against the term ledger so no item names something a later chapter teaches.
- **Scope** (`guide` only): where this chapter sits in the book or the course, such as the week, the session or the stage. The opening paragraph and the first sentence of `## In short` both name it, for a reader who opens the book at this chapter (`reference/guide.md § Opening`). A guide outline records no handoff nouns: its chapters do not chain.
- **Opens on** (`narration` only): the exact noun this chapter's first paragraph starts from. For chapter 1 this is the book's hook. For every later chapter it is the noun the previous chapter closed on. **Check it against the term ledger.** Where the noun is a technical term no earlier chapter's row glosses, record on this chapter's row that it glosses the noun on arrival, at no cost against its six (`reference/narration.md § What the reader arrives with, under narration`): the handoff grants the word and never the definition, and an outline that hands forward an unglossed term is how a chapter comes to open on a definite noun phrase the reader has never met. Measured on the reference book's own outline: of sixteen handoff nouns, one was glossed on an earlier row before being handed forward and six are technical terms glossed on nobody's row, the rest ordinary words bar one technical term covered by an adjacent gloss a chapter earlier. Those six are what the gate at § 3 counts, so count technical terms rather than nouns.
- **Closes on** (`narration` only): the noun this chapter hands forward, and the named weakness it exits on. Each part exits on a weakness rather than a success (`reference/narration.md § Every part does five things`); at book scale that weakness is what the next chapter answers.
- **Teaches:** the coverage ledger's items this chapter is responsible for. A chapter agent explains each one in full, and the gate reads this row against the ledger.
- **New terms:** the terms this chapter is responsible for glossing, and the terms it may use freely because an earlier chapter already glossed them. Every term on the new side of the knowledge boundary that the book uses sits on some chapter's row. **A row with more than six is a chapter drawn too wide**: split it here, or show it at § 3 for the operator to decide (`reference/chapter-prose.md § Spend these deliberately`).
- **Anchors and numbers:** the checkable names, cases, and figures this chapter owns.
- **Shared content owned:** the sequence, grid or schedule this chapter owns for a scope other chapters touch, or the chapter that owns it when this one only points at it. Empty for most chapters.

Also record, once at the top: the book title, subtitle, reader, **where the reader came from**, **the reader's knowledge boundary**, **the profile**, and the running term ledger in chapter order. Provenance is recorded rather than remembered because § 3 has to state it and § 3 may run in a later session than this one: an outline that records the persona but not its origin leaves the gate reconstructing from memory the one thing it exists to check.

**The knowledge boundary is two short lists**: what the reader is fluent in, and what is new to them. Write it from the persona's answer to what they can be assumed to know (§ 1), naming the subject's own terms on the new side. "Programs in Python, has used a relational database through an ORM, has never written SQL by hand" sets a boundary a chapter can draft against; "technical" does not. Every chapter agent is given it (§ 5), and `reference/chapter-prose.md § The reader's knowledge boundary` is what it does with it.

**The new side also lists the everyday words the subject uses in a narrower sense**, such as run, scan, commit or finding, wherever the book uses them. A reader already owns each of these in a looser meaning, so none of them looks new, and a word that sits on neither list is never defined: the reader brings the everyday meaning and nothing tells them the book means something narrower. Write them on a line of their own under the new side's terms. Each one goes on a chapter's row like any other new-side term, Defines under `primer` and New terms under the handbook profiles, or the book avoids the word and says what it means in words it has already defined. In one trial a primer used "scanner" for one kind of program 15 times, in all five chapters and in 4 of its 10 figures, and never defined it. Its boundary listed 31 new terms, and "scanner" was on neither side (`NOTES.md § Everyday words in a narrower sense, 2026-11-30`).

**Under `narration`, fixing the handoff nouns in the outline is what lets chapters be written in parallel.** Without it, chapter 7 cannot start until chapter 6 exists, because it has to open on chapter 6's closing noun. A `guide` chapter opens on its own scope, so it depends on no neighbour's wording.

The term and anchor ledgers exist because the budgets are per chapter and none of them pools: at most two checkable anchors in a chapter, and more than six new terms is a chapter drawn too wide (`reference/chapter-prose.md § Spend these deliberately` and `§ Every budget is per chapter`). Without a ledger every chapter re-glosses "container" and spends its anchors on the same example.

**Content spanning several chapters is assigned to exactly one owning chapter, and every other chapter points at it.** A sequence, grid or schedule covering a scope that more than one chapter touches is a third kind of shared content, and unlike the terms and anchors above it has no budget to exhaust: each chapter whose scope overlaps it can write the whole thing, and each one will. Name the owner on its outline row, and record on the others that they refer to it rather than restate it. Measured on the reference book: three week-4 chapters were each briefed to propose a four-evening teaching sequence for the same week, caught mid-draft at the cost of edits to three chapters plus a new section in the outline.

### 3. Confirm the outline with the operator

**Resolve the ledger before showing it.**

```bash
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/check-provenance.sh --ledger-only books/<book-slug>
```

It reads `OUTLINE.md` alone: every row marked re-openable names a file that is on disk, and every locator written into a row resolves against the source that row names. It needs no `book.json`, which step 4 has not written yet, and it reads no chapter, because none exists.

**Run it here rather than at step 7, because the ledger is the contract every chapter brief is derived from.** An error in a row is not one chapter's error. It is handed to every agent drawing on that row, at the same time, and each writes prose around it. Five reached the fan-out on one 21-chapter run: three page locators off by one, an anchor attributed to the wrong document, and a ledger row contradicting a prose note two lines below it. They were caught only because § 5 tells each agent to open its sources instead of writing from the brief, which turns the drafting agents into independent checks on the contract. That is luck rather than design, and it costs a chapter agent's whole context each time. This check costs about a second and does not grow with the chapter count.

**Fix what it reports before the gate, not after.** A locator corrected here is corrected once; the same locator corrected at step 7 is corrected in every chapter that copied it, and in `OUTLINE.md` and `book.json` besides.

**What it does not reach:** a row whose prose is wrong about a source it correctly names, and a row that contradicts a note elsewhere in `OUTLINE.md`. Both need a reader. Resolving the ledger narrows what the gate has to be read for; it does not replace reading it.

Then show the source ledger, **the entries beside it as `assertions.sh list` prints them**, **the coverage ledger**, the chapter list, the title, the reader with **the knowledge boundary** and its everyday words, **the profile**, the output folder, whether the book is tagged, whether it is illustrated (`"figures": "rich"`, § 4), and the estimated read time (§ The read-time estimate). Say that the estimate is a floor, for the reason at § Sizing the book. Stop and wait.

**Where the book was researched, show the trusted-source list and the research ledger's size, and every disagreement the research found.** The operator approves the list, and settles each disagreement: the context wins in the prose unless they say otherwise, and their ruling becomes a `ruling` entry in `assertions.json`, by the `operator`. A disagreement inside the context is the operator's to settle too, since only they know which document is current.

**Lead with the ledger, not the chapter list.** The chapter list is what the operator expects to review and the ledger is what they can actually correct: a source you were not given, a source you read wrongly, a gap you propose to fill that they would rather you left open. A wrong chapter list costs twenty chapters, and a wrong ledger costs the same twenty plus every claim inside them.

**Show the entries next, and never as raw JSON.** They are what the book will stand behind with no source to check them against, so the operator sees every one before a chapter rests on it.

**Then the coverage ledger, with every unmapped item first.** Each one is something the reader will be graded on, or asked to do, that no chapter explains, so it is a defect in the outline and never a note on it. Name the fix you propose for each, and let the operator choose it or strike the item.

**Name any chapter whose row assigns more than six new terms**, as a chapter drawn too wide, with the split you would make. The operator may keep it whole. Its agent then glosses every term and does not drop one to fit (`reference/chapter-prose.md § Spend these deliberately`).

**Every answer the gate produces becomes an entry before it reaches the outline.** A fact the operator supplies that no source holds is `given`. A call on which source wins, a conflict to leave open, or something to include or keep out is a `ruling` by the `operator`. A recommendation of yours they accept is `adopted`, with `acted_on` saying what they did with it. A premise of yours they correct is superseded, never edited: `assertions.sh supersede <id>`, with `search` phrases for the new value. An entry you proposed and they reject is retired, with their reason. Then update the outline rows that cite them. A correction that reached only the outline is lost at the first recreate.

**State the reader as a sentence, and say where it came from.** Show the knowledge boundary under it, because its new side decides what every chapter glosses. "Written for a second-year apprentice electrician who has wired domestic circuits but never opened a three-phase board" invites the correction. `Reader: apprentice electricians` does not, because a label reads as something already settled. In the same breath, say where that persona came from: the argument, the operator's answer to the ask at § 1, or your own inference from the subject and the sources. **A persona can be part given and part inferred**, and that case is the quiet one: an argument naming "apprentice electricians" and nothing else fires no ask, because a reader was named, while what they can be assumed to know is still yours to guess. Say which part you supplied rather than calling the whole persona given. All of this is on the outline's top line (§ 2), so read it from there rather than from memory. Whatever the operator corrects here, the persona or where it or the profile came from, goes into the file with `assertions.sh brief` and onto the outline's top line in the same pass.

**Show the everyday words on their own line under the boundary**, each with the chapter whose row defines it, or a note that the book avoids it (§ 2). Mixed in with the new side's terms, they read as more terms and nobody checks them. On a line of their own, the operator can strike a word this reader already knows in the subject's sense, and add one you missed. You already know every one of these words in the subject's sense, which makes you badly placed to notice which of them the subject has narrowed. A word the operator adds goes on a chapter's row before the gate closes.

**An inferred persona is what this line is for.** Checking that a persona exists fires only when the field is empty, and from a subject plus a folder of sources a plausible reader is almost always available, so the failure that costs a book is a confident wrong persona rather than a missing one. By the time chapters exist it is at the top of the outline (§ 2) and in every chapter agent's prompt (§ 5), reading exactly like a persona the operator supplied. A wrong reader is not a wrong chapter. It is every chapter pitched at the wrong person, which is the one defect a rewrite cannot localise.

**State the profile and what it changes.** One line: `primer`, `guide` or `narration`, and the one-sentence version of why this book is that one. Under `primer`, show the selection and its cut list before the chapter list, with the reading budget and the book-wide conventions (§ Under the primer profile). Say where it came from on the same terms as the reader — the argument, the operator's answer, or your own read of the subject — because an inferred profile has the same failure mode an inferred persona does. **This is the cheapest correction in the whole run and the most expensive one to miss**: one word here, every chapter afterwards.

**Under `guide`, a book past the six-to-ten default needs the shortest path named.** Where the outline runs longer, ask the operator which chapters a reader short of time can skip, and record the answer; it lands in `about-this-book.md § How to read it` at step 6. A guide nobody finishes is the failure § Sizing the book names, and for this reader the fix is a path through the book rather than a shorter book.

**Say plainly what the book will fill in**, and flag any chapter that will be mostly filled in. That is a decision the operator may want to make differently, by supplying another source or by cutting the chapter.

**Under `narration`, say how many handoff nouns are technical terms glossed by no row.** Each one is an opening paragraph the reader will reread, and this gate is the last place the fix is free: after the chapters exist it is a rewrite of every opening paragraph that inherited the hole. Read the sixteen or twenty rows against the ledger by hand rather than reaching for a script, which is how the substring match that called "the query plan" glossed by "query planner" got caught.

This is the first of the skill's two blocking stops, and the sample at the end of § 4 is the second. It earns its place: the outline is cheap and the chapters are not, so a wrong outline caught here costs one message instead of twenty chapters. The tag decision belongs at this gate for the same reason. It is one word to change here and a rewrite of every chapter afterwards, since a book is tagged throughout or not at all.

### 4. Write `book.json`

**Under `primer`, the default, this is the whole file.** Write it as it stands, with the `sources` map filled from the step 2 ledger:

```json
{
  "subtitle": "...",
  "byline": "Claude Opus 5",
  "profile": "primer",
  "description": ["One or two paragraphs for the cover."],
  "tags": false,
  "provenance": true,
  "suggested_reading": true,
  "overview": true,
  "reading_budget": 90,
  "exclude": ["OUTLINE.md"],
  "sources": {
    "build guide": {"path": "../docs/build.md", "display": "the build guide"}
  }
}
```

`reading_budget` is the minutes the gate settled for the whole book; `check-book.sh` prints the book's read time against it and reports when the book runs past it. `tags` is `true` only where the operator asked for tags. `glossary` is added only where the book carries one. `overview` is `true`, so every chapter opens on `## In short` (`reference/primer.md § In short`). `edition` is left out, because the primer does not use it.

**Under `guide`, this is the whole file.** Write it as it stands, with the `sources` map filled from the step 2 ledger:

```json
{
  "subtitle": "...",
  "byline": "Claude Opus 5",
  "profile": "guide",
  "description": ["One or two paragraphs for the cover."],
  "tags": true,
  "provenance": true,
  "suggested_reading": true,
  "overview": true,
  "glossary": true,
  "edition": "reading",
  "exclude": ["OUTLINE.md"],
  "sources": {
    "syllabus": {"path": "../sources/data-modeling-syllabus.pdf", "display": "the syllabus"},
    "Week 5 deck": "../sources/week-5-deck.pptx",
    "[L1] to [L5]": ["...Week 1 Lab...", "...Week 2 Lab..."]
  }
}
```

**The byline is the one field not written as it stands.** Write the name of the model writing the chapters, as that model knows itself — `Claude Opus 5`, `Claude Sonnet 5` — rather than a person's name, because that is who wrote them. The template carries a name instead of a placeholder because a placeholder is a thing that gets copied onto a cover; read the value as the shape rather than as the string, and write your own. It prints under the title on the PDF cover and becomes the EPUB's author field, so it is metadata as well as cover text.

**Where the operator names a byline, use theirs without asking.** The field is theirs: a book they commissioned, own and may publish is one whose cover they get to sign, and an EPUB bound for a store wants the name on the account rather than the name of the model. The model name is the default for the case where nobody said, not a rule about what a byline may be.

**A later revision does not change it.** `/updatebook` reads `book.json` and writes only its `overview` key, when told to add the chapter summaries (`updatebook/SKILL.md § Adding the chapter summaries`), so a book revised by a different model keeps the byline of the one that wrote it. That is the honest reading of a byline and not an oversight: what the revision changes belongs in `about-this-book.md`, which is prose and can say both.

**A key outside the template is never a default.** Add one only when the sentence beside it is true of this book; JSON carries no comments, so the split is here rather than in the file.

| Key | Add it when | Leaving it out means |
|---|---|---|
| `"slide_figures": "diagrams/slides"` | The book carries slide art in that folder | No slides; every image is a numbered figure |
| `"cited_as": ["Field Guide"]` | A file that cites this book also cites another, and declares which (§ When the book supersedes one that already exists) | `check-references.sh` cannot match a declared file to this book, so it fails the file unread |
| `"figures": "rich"` | The argument or the operator asks for diagrams, illustrations or screenshots | `/makebook`'s figure pass stays sparing: a figure only where a reader could not otherwise hold the shape |

**`"figures": "rich"` makes the book an illustrated one, and only a request does that.** Write it when the argument asks for diagrams, illustrations or screenshots, or when the operator does at the gate (§ 3), and never because a subject seems visual. It changes nothing this skill writes: chapter agents draw a diagram in text exactly as `reference/primer.md § Explaining` says, under either setting. What it changes is `/makebook`'s figure pass, which then gives every concept with a shape a figure and redraws each text diagram as SVG (`makebook/SKILL.md` § Optional `book.json`). The only value is `"rich"`. The binder refuses any other, so a misspelling cannot leave the book with the sparse pass nobody asked for.

**`"edition": "reading"` is in the template for a `guide` book, and left out of a `narration` one.** It is `/makebook`'s key (`makebook/SKILL.md § The reading edition`), and it only changes what a bind with no flag produces. A guide is handed to readers, and the paragraph tags and source rows are the operator's, so a guide binds the reading edition by default and the operator's copy is the one that takes a flag. A narration book leaves the key out and binds the default edition, with `--reading-edition` for the times you want the other. Where a guide's operator wants the tagged copy as the default, they drop the key.

**`profile` selects the rule set**: `reference/primer.md` alone, or `reference/guide.md` or `reference/narration.md`, each on top of `reference/chapter-prose.md`. `"primer"` is what a new book gets unless the operator chose otherwise at step 3 (§ 1). `"guide"` and `"narration"` are the others, and a narration book's file is the guide template without `edition`. It keeps `"overview": true`, so a new narration book carries `## In short` by default; the operator drops the key to leave it out. **Write the key explicitly whichever it is, rather than relying on its absence**: an absent key reads as `narration` to `check-book.sh`, so a primer or guide book that omits it is checked against the wrong rule set and passes, which is the silent failure the explicit key exists to prevent. The checker prints the profile first on its summary line so a run against the wrong set is visible.

**A `guide` book must also declare `overview`**, since `## In short` is required under that profile rather than opt-in. `check-book.sh` refuses a book that sets `"profile": "guide"` alongside `"overview": false`, because the two declarations contradict each other and guessing which the operator meant is not the checker's call.

**`sources` is what makes the marks checkable in the other direction.** Each key is the shorthand the marks use, spelled exactly as the book spells it; each value is a path relative to the book folder, a list of them where one shorthand names several files, or an object carrying a reader-facing name beside the path.

**The object form exists because a mark key is not a thing to show a reader.** A key is chosen for the tooling and is often a repo path: `check-provenance.sh` opens it, and the prose was then citing the same string, so a reader of the bound book was shown `CLAUDE.md § Teaching Calendar` in monospace and had nothing to do with it. Where a source carries a `display` name, **the prose cites the display name and the mark cites the key**:

```json
"sources": {
  "CLAUDE.md § Teaching Calendar": {
    "path": "../../../CLAUDE.md",
    "display": "the course calendar"
  }
}
```

The bare string form stays valid and unchanged, for every source whose key already reads as something a reader could be told. Add a `display` only where the key does not. `check-book.sh` flags a source key that looks like a repo path appearing in a chapter's prose, which is the case the display name exists to fix. Write it from the step 2 ledger, in the same pass that fixes the citation spellings, because the ledger already holds every re-openable source and its path. Without it a mark can be checked for grammar and nothing else, and `check-provenance.sh` says so rather than printing OK. `unsourced` extends the built-in `fill` with any other word the book uses for a component that names no external source. **Use it for a method, never for a fact.** A measurement, an email, a page behind a sign-in: each is a claim no later run can reopen, so each is an entry in `assertions.json` cited as `assertion <id>`, which `check-provenance.sh` resolves. It never opens anything behind an `unsourced` label.

**`provenance` and `suggested_reading` declare the resource-first format**: every unit carries a `<!-- src: ... -->` mark, and every chapter ends with its concept list, which a primer heads `## Sources and further reading`. Both default to absent, which means a book written before the format existed still passes; `check-book.sh` holds a book to each only where it declares it, with no inference and no flag. Set both `true` for any book written against sources, which is every book this skill now writes by default.

**`overview` declares that every chapter carries `## In short`** (`reference/chapter-prose.md § In short`), directly under the header table, or under the H1 in a primer, and before the opening paragraph. It defaults to absent on the same terms and for the same reason: a book written before the section existed still passes untouched, and no flag infers it. **What makes the heading a section is where it sits**, first H2 with the header table immediately before it, or under a primer with nothing at all before it, so a book that uses those two words for a part heading later on is counted and swept exactly as it was. The declaration is what makes the section *checked*: the position rules, the ceiling and the glossary cross-check all need it. Set it `true` for every new book under every profile. Under a primer there is no header table, so the section sits directly under the H1 with nothing between (`reference/primer.md § In short`). Where the book also declares `glossary`, the checker additionally resolves each carried-in term against the glossary and requires it to point at an earlier chapter, so the two keys together buy more than either does alone.

**`glossary` declares that this book carries one**, which makes a missing `glossary.md` an error at bind time rather than a book that ships without the thing it promised. Drop the key for a book that wants none. See step 6.

**`tags` records whether this book carries paragraph tags**: under `primer`, `false` unless the operator asked for tags; otherwise `true` unless `--no-tags` was given. `/makebook` reads every key it wants through `cfg.get` and ignores the rest (`book_model.py:load_config`), so the key costs the bind nothing; `check-book.sh` reads it to decide what to check.

**`exclude` is not optional here.** `/makebook` turns every `*.md` in the folder into a chapter unless it is skipped (`build-book.py:load_chapters`), so `OUTLINE.md` would otherwise be bound into the book as a chapter. Any other non-chapter markdown added to the folder goes in the same list.

**Then draft one sample part, and stop again.** With `book.json` written, one part of one chapter is drafted and approved before any other chapter starts. It waits for this step because the sample's marks and source names come from the `sources` map. Choose a part that teaches a concept where the book has one, since that is where a direction to an explainer slips in for the explanation. Run it as a chapter agent with the § 5 prompt, told to write that one part to `<book>/sample/<chapter file stem>.md`. Every checker and `/makebook` read the book folder one level deep, so the subfolder is invisible to them.

**The operator approves the sample or corrects it, and a correction reaches every agent.** A correction to the register, such as a passage pitched as a direction or a why swapped for an example, goes into every § 5 prompt. A correction to the facts goes into `assertions.json` and the outline, as at § 3. Redraft and show it again until it is approved. A fan-out started without that copies one fault into every chapter: the sample costs a message, and the fault costs a rewrite of twenty chapters.

### 5. Draft the chapters

Run each chapter as its own subagent, in batches of about four, so the prose is written in parallel and stays out of this session's context. Each agent writes its own file with the Write tool, writes anything it found wrong with the outline to a findings file of its own, and reports only those two paths and the word count.

**Do not downgrade chapter agents to a cheaper model.** Chapter prose makes factual claims a reader will take as taught, and work whose output a reader takes as taught stays on the session's own tier; its quality is not cheaply verifiable from the outside either. The structural checks in step 7 catch format, never accuracy.

Each agent's prompt carries, in full:

1. **Under `primer`, read `${CLAUDE_PLUGIN_ROOT}/skills/createbook/reference/primer.md` and follow every rule in it**, and give the agent that one path (§ Under the primer profile). **Under the handbook profiles, read `${CLAUDE_PLUGIN_ROOT}/skills/createbook/reference/chapter-prose.md`, then the book's profile file, and follow every rule in both** for the body prose. The profile file is `reference/guide.md` for a `guide` book and `reference/narration.md` for a `narration` one. **Name the profile in the prompt and give the agent those two paths and no third.** The profile file wins where it names a rule in the core, and everything else in the core applies in full. Never hand a guide chapter `narration.md`, or the reverse: the two disagree on purpose, and an agent given both follows whichever it read at more length. Together the two files already cover everything a chapter does differently from a standalone piece.
2. The book title, the reader, and this chapter's brief. **Under `primer`, the reader is the one the outline names, as `primer.md § The reader` describes, and nothing more needs saying about posture.** **Under the handbook profiles, say that this reader is the book's domain persona and that it does not modify the reading posture**, which `chapter-prose.md § The reader` fixes and item 1 has just told the agent to follow. The two carry the same name and the agent meets both in one prompt, so an agent left to reconcile them will read the persona as licence to adjust the posture. Pass the persona's provenance too where it was inferred, since a chapter written against a guessed reader is the one this book is most likely to revise. **Pass the knowledge boundary with it**, both lists, from the outline's top line: it is what tells the agent which terms to use plainly and which to gloss (`reference/chapter-prose.md § The reader's knowledge boundary`).
3. **Under `primer`, the chapter's job and the opening move the outline assigns it.** **Under `narration`, the noun to open on and the noun to close on**, from the outline. **Under `guide`, the chapter's scope** from the outline, and the titles of the chapters before and after it, so the opening can orient a reader who starts here. Never give a guide chapter a handoff noun: its opening orients the reader instead (`reference/guide.md § Opening`).
4. The terms already glossed by earlier chapters, to be used without re-glossing and without counting toward this chapter's six new terms.
5. The anchors and numbers already spent elsewhere, not to be reused. **Under `primer`, the demonstrations and measured results this chapter owns, from its Owns row, and those other chapters own**, which this chapter does not show.
6. The exact output path, and the file format above: under `primer`, `# Title` as the first line, the prose with its sections, and `## Sources and further reading` last; otherwise `# Title` as the first line, the header table, the prose with its per-part H2s, and the concept list last. **Where the book declares `overview`, say that `## In short` is added at step 6 and that this agent does not write it.** The section is read off the finished chapter and takes its words from a glossary that does not exist yet, so an agent that writes it here invents the definitions the section exists to avoid inventing.
7. **When the book is tagged, this chapter's number and the instruction to tag every paragraph.** The rule itself is at `reference/chapter-prose.md § Paragraph tags`, but the chapter number is not in that file and the agent cannot infer it, so the prompt has to supply it. Under `--no-tags`, say the book carries no tags rather than leaving the item out, since the spec describes tagging as the normal case.
8. **The sources themselves, and the ledger rows this chapter pays.** Give paths the agent can open rather than summaries: the agent has to read the source to write a claim against it, and a summary passed down the chain is a claim nobody can check. Say which sources are re-openable and which were read online, since a page read online and not in the research ledger is filled-in tier however confident it feels. **Where the book was researched, give the agent its chapters' research notes and the path to `research/ledger.json`**, with the IDs of the entries its chapters may cite, and say that it cites them as `web <id>`, links each where the reader meets the fact, and writes no URL the ledger does not hold.
9. **The entries this chapter carries, and every `book` entry**, each with its ID and statement as `assertions.sh list` prints them. Say that they outrank the agent's own `fill`, that a unit resting on one cites it as `assertion <id>` (`reference/chapter-prose.md § Provenance`), and that a `book` entry binds every chapter, so nothing an exclusion keeps out appears in any of them. Say too that the agent never writes `assertions.json`: a measurement it makes, or an entry it finds a source contradicting, goes in its findings file.
10. **What this chapter fills in**, from the outline, and that saying so plainly is the requirement rather than a caveat to minimise.
11. **The concept list this chapter ends on**, from the ledger, with the instruction that it names concepts and search terms and never a URL.
12. **The findings path, `<book>/outline-findings/<chapter file stem>.md`, and the instruction to write anything wrong with the outline there rather than in the reply.** Say that nothing to report means no file. An agent told to report a problem and given nowhere to put it will put it in the return, which is where it is lost. A new-side term the ledger missed, and a chapter needing more than six new terms, are both findings.
13. **The coverage items this chapter teaches**, from its Teaches row, each with the place it is stated. Say that each is explained in full, and that an item the agent cannot teach from its sources and its brief is a finding.
14. **The approved sample part from § 4, as the register to match and never as wording to copy.** A phrase from it repeated in twenty chapters is the template `check-book.sh` reports. The agent drafting the sample's own chapter keeps the approved part as it stands, corrections included, and writes the rest of the chapter around it.
15. **When `/updatebook` rewrites a chapter, the figures and slides the old chapter placed**, from the list it records before drafting (`updatebook/SKILL.md § Rewriting one chapter`): each one as the old chapter wrote it, an image's line or an inline SVG's whole block, and what the paragraph beside it said. The agent never sees the old chapter, so this list is the only way they reach the new one. Say that the agent opens each image to see what it shows, and that the draft places each one where the new prose needs it, copied unchanged: a figure on a line of its own after the paragraph stating what it shows, and a slide on a line of its own directly before the paragraph that explains it. Say too that an inline SVG keeps its block as it stands, which is the one exception to `reference/chapter-prose.md § Never`'s rule against inline HTML. Where the lesson still needs a slide, the agent writes that explanation as it drafts, said to the reader and never as what to say over the slide in a room (`reference/guide.md § A shape for a teaching chapter`). One the new chapter no longer needs is left out, and named with the reason in the findings file at item 12. **A first draft and a recreate carry none, so leave the item out there**: drafting a new chapter places no figure and no slide (§ Recreating a book).

**Findings go to a file, never into the return message.** An agent that opens its sources will sometimes find the outline wrong: a ledger row that contradicts the source, a page locator off by one, an anchor attributed to the wrong document. Those are worth more than the chapter that found them, because one bad ledger row is paid by every chapter drawing on it. They must not travel in the reply. A return carrying prose can exceed the harness's return cap, and a truncated return arrives empty rather than short, so the findings are lost with nothing saying they ever existed. Three agents' findings went that way on the reference book, had to be chased afterwards, and some were never recovered. Give each agent a path of its own, `<book>/outline-findings/<chapter file stem>.md`, and say that an agent with nothing to report writes no file. One path per agent rather than one shared file, because the batch drafts in parallel and four agents appending to one file interleave. The folder is invisible to everything that reads the book: `check-book.sh`, `check-provenance.sh` and `/makebook` each glob the book folder one level deep, which is why `claim-checks/` can already sit there.

**Read that folder when the batches finish, before step 6. An absent folder is the all-clear**, since an agent with nothing to report writes no file. Most of what would otherwise land there is already gone, because § 3 resolved the ledger before the gate; what reaches this folder is what only a reader could have found. A ledger row that is wrong is wrong in `OUTLINE.md` and in `book.json` too, so fixing it only in the chapter that noticed leaves it in place for every later run and for `/updatebook`.

**A finding about an entry is written to the file here, by this session.** A measurement an agent made becomes an entry, and the mark on the paragraph resting on it changes to cite the new ID. An entry a source contradicts goes to the operator: the entry and the source are both authorities, and neither wins without their say. Their answer supersedes the entry or retires it, and the outline rows that cite it follow.

**Every claim in a chapter is written from the source, not from the prompt.** The agent opens what it was given. A brief is a plan for a chapter, and a chapter that rests on the brief rather than on the material is a chapter of confident paraphrase with nothing behind it. This is why chapter agents get paths.

**The chapter agent writes a plan before any prose (`reference/chapter-prose.md § The plan`), and the outline has already made part of it.** The spec says so itself, and the prompt should say it again with the specifics, or a chapter agent will re-derive decisions the outline fixed and quietly break the parallel drafting that depends on them. The outline row supplies the chapter's terms and its anchors, and under `narration` its opening and closing nouns; the agent must take those as given rather than choosing its own. What the agent still owes is the rest of the plan at chapter scale: the one claim this chapter lands, the concepts inside it in dependency order, the cuts, each concept's why and the question this reader would ask next, and where each wrong model sits. A chapter whose claim cannot be stated in one sentence is a chapter the outline split wrongly, and that is worth reporting back rather than writing around.

**No chapter is ever briefed to read another chapter of this book.** What an agent is given about a sibling is that sibling's outline row, never its file. Batches draft in parallel, so a prompt saying "read the finished chapter 4 so you do not repeat it" races the agent writing chapter 4, and when the two sit in one batch the file is usually still absent when the reader looks. The agent then finds nothing, writes as though the chapter did not exist, and produces exactly the repetition the instruction was meant to prevent, with nothing in the run saying it happened. Everything a chapter needs to know about its neighbours is already in the prompt and was fixed at step 2: the handoff nouns or the neighbouring titles at item 3, the terms already glossed at item 4, and the anchors and numbers already spent at item 5. Those cost nothing to read and do not move while the batch runs.

**Nothing in the prompt needs to describe how a chapter differs from a standalone piece.** Those differences used to travel as a delta table against `/ne`; they are now written into the spec itself, at `chapter-prose.md § What the reader arrives with` for what the reader arrives with, `guide.md § Opening` and `narration.md § Open` for the opening, `guide.md § Close` and `narration.md § Close` for the close, `chapter-prose.md § Glosses` and `chapter-prose.md § Spend these deliberately` for glossing only the assigned terms, and `chapter-prose.md § Paragraph tags` for the tags. A prompt that restates them risks stating them differently, which is the failure the fork was meant to end.

### 6. Write the front matter and the glossary

**`about-this-book.md` in the book folder**, for every book written against sources. It is what the header rows are at book scale, and it is the one place a reader learns what they are holding before they start:

- **What this book is for**, and what someone who finishes it can do. Two or three sentences.
- **What it was built from**, the source ledger's first column in prose, each entry specific enough to open.
- **What it fills in**, and where the sources were thin enough that a chapter is mostly the model's own knowledge.
- **What it does not cover**, the honest edge, pointing at the per-chapter concept lists rather than repeating them.
- **How to read it**, when the book has a shorter path through it worth naming.

`/makebook` binds it after the contents, and both tools skip it by name the way they skip the glossary, so it needs no `exclude` entry. It carries no paragraph tags, no provenance marks and no concept list: it is not a chapter and none of the chapter rules reach it.

**Write it from the ledger after the chapters exist**, for the reason the header is written last. Written first it is a plan, and the gap between the plan and the book is exactly what a reader trusts this page not to have.

Then the glossary, only for a book that carries one. Skip to step 7 otherwise, and leave `glossary` out of `book.json`.

**The term list is the outline's term ledger, not a fresh reading of the chapters.** The ledger already names every term the book glosses and which chapter owns it, fixed before a word was drafted so chapters could be written in parallel. Re-deriving it by reading twenty finished chapters produces a second list that disagrees with the first, and then two documents claim to say what the book defines.

**Each definition restates the chapter's own gloss.** `reference/chapter-prose.md § Glosses` requires every assigned term to be glossed inside the sentence that first uses it, so a definition already exists at a known place, and in a tagged book the paragraph tag names that place exactly. Read that sentence and write the entry from it. A glossary entry that says something the chapter does not is worse than no entry, because the reader who checks will not know which one the book meant.

`glossary.md` in the book folder, one entry per paragraph:

```markdown
# Glossary

**access method** (ch. 4) The strategy the query planner picks to reach the rows
a query asks for, such as a full scan or an index lookup.

**anomaly** (ch. 10) An update, insertion or deletion that leaves a table saying
two different things at once.
```

- **A definition is a sentence or two, and it is the reminder rather than the teaching.** The chapter does the teaching; this entry is what a reader needs when the term surfaces four chapters later and the name alone has gone.
- **The chapter number is the chapter that glosses the term**, which the ledger gives directly. `/makebook` prints it in the PDF and links it in the EPUB, and a number the book does not have stops the build.
- **Sorting does not matter here.** `/makebook` sorts case-insensitively and groups under letter dividers. Write the file in ledger order if that is easier to check against.

The file is back matter, never a chapter. Both the checker and `/makebook` skip it by name, so it needs no `exclude` entry.

Then `## In short` in every chapter, for a book declaring `overview`. It comes last in this step because it draws on everything the step has just produced.

**It is added to the finished chapters rather than drafted with them.** A chapter agent cannot write it: the summary has to be read off the finished chapter, and the carried-in line takes its words from the glossary, which did not exist until a moment ago. That is why step 5's prompt tells the agent to leave it out, and why this is not a rule the chapter agents could have been trusted with in parallel.

**Work one chapter at a time, in chapter order**, with the finished file and that chapter's row in the term ledger in front of you. The ledger row gives the candidate carried-in terms, the glossary gives their words, and the chapter itself gives the summary. The carried-in line is specified at `reference/chapter-prose.md § In short`: the `Carried in: ` prefix, the cap of three and the `(ch. N)` citation. The summary follows the profile file. **Under `guide`** (`reference/guide.md § In short`), its first sentence says what the chapter covers and where it sits, it may use the chapter's terms with a short definition, it stays near 120 words, and it reuses no sentence of the chapter. **Under `narration`** (`reference/narration.md § In short`), the walk may use no term the chapter glosses. **Under `primer`** (`reference/primer.md § In short`), the summary follows the guide's rules and covers this chapter alone: one paragraph, no carried-in line, so every chapter is written the way chapter 1 is under the other profiles.

**Chapter 1 takes the summary and no carried-in line,** having nothing behind it to carry.

**Where the book carries no glossary,** the carried-in words come from the chapter's own gloss sentence, which is what the glossary entry would have been written from in any case. The prefix, the cap and the summary's rules all still apply; only the cross-check in step 7 goes quiet, because it has nothing to resolve against.

### 7. Check the folder

```bash
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/check-book.sh books/<book-slug>
```

It checks what is mechanically checkable: filenames match the pattern, chapter numbers are zero-padded and contiguous from 01, the sorted filename order is the chapter order, every file's first line is an H1 and the body holds no second one, the body's part headings are H2s and number two or three, no body carries the markdown the spec still bans (block quotes, read outside fenced blocks, so a shell session's `> ` prompt in a code block is not one), no code fence is left unclosed, no HTML comment is left open, no file carries an em dash, and no two chapters share a title. It does not count or ration the lists, tables, fenced blocks and bold that `reference/chapter-prose.md § Never` allows, because whether one earns its place is a judgment about the prose around it. On the tags it checks that every paragraph in a tagged chapter carries one, that the chapter half is this chapter, that the paragraph half counts from 1 with no gap or repeat, and that neither number is padded. On a `glossary.md` it checks that every entry reads `**term** (ch. N) definition`, that no term is defined twice, and that no entry points at a chapter the book does not have.

Where `book.json` declares `provenance`, it checks that every paragraph, table, list and fenced block is followed by a `<!-- src: ... -->` line, and that every mark is one line and matches that grammar. Where it declares `suggested_reading`, it checks that each chapter ends with `## Suggested reading`, that nothing follows it, and that it carries items. Where it declares `overview`, it checks that each chapter carries `## In short`, that it is the first H2 in the body with the header table immediately before it (under `primer`, with nothing before it), and that a carried-in line names at most three terms (under `primer`, that there is none). Where the book declares `glossary` as well, it additionally resolves each carried-in term against the glossary and requires the chapter it points at to be earlier than this one, which catches a reminder pointing forward and one naming a term the book never glossed. All three are exempt from the paragraph-tag count and from the prose figure, and so is the chapter header. It exits non-zero on any failure.

**Under `guide`, a paragraph over 90 words fails the book**, named by its tag. The spec has always called 90 a hard stop, and a paragraph is counted exactly, so the checker holds a guide to it. Under `narration` the same paragraph is reported rather than failed, so every narration book written before the check existed keeps passing.

**Reports are lines to read, and none of them fails a run.** Each starts `REPORT`, and a count of them follows the summary line:

| Report | Profile | What it points at |
|---|---|---|
| A paragraph over 90 words | `narration` | The stop above, which a guide fails on |
| A sentence over 45 words | both | `reference/chapter-prose.md § Voice`. A sentence boundary is a script's guess, so this never fails |
| A callout over four sentences | `guide` | `reference/guide.md § Callouts`: one idea per callout |
| A `## In short` summary over 120 words | `guide`, `primer` | `reference/guide.md § In short` |
| A run of eight or more words shared by `## In short` and the chapter | `guide`, `primer` | The summary reusing the chapter's sentences |
| A four-word phrase recurring in three or more chapters | both | A passage written from a template, most often the wrong model's |
| A repo-path source key with no display name in the chapter header | both | A path the bound book would print, since `/makebook` can only swap a key that has a name |

**Read every report before binding.** Most name something to fix. The recurring-phrase report also finds a book's own vocabulary, which is meant to recur, and only a reader can tell a term from a tic.

**Prose, structure and the overview are reported separately and none is capped.** The summary line carries all three, and a second line carries the mean chapter and the longest one by name. The overview figure is the total words in the `## In short` sections, kept apart from the prose because the section is a summary of the chapter rather than part of its argument, and folding it in would make every chapter read as longer than it argues. A table is consulted rather than read, so folding it into a figure meant to measure sentences would push chapters into narrating tables the reader wanted whole. The numbers are there for a human to notice a book turning into a briefing, or one chapter the outline drew too wide, and neither of those is a judgment a threshold could make.

**The glossary checks duplicate `/makebook`'s parser deliberately.** That parser is the authority and rejects the same faults at bind time, but bind time is too late: this step runs long before anyone binds, and step 9 says not to bind unless asked, so a glossary broken here would otherwise sit undetected until the PDF was wanted. If the two ever disagree, `/makebook` is right.

**No flag is needed when `book.json` declares `tags`,** which is why step 4 writes it. The checker reads the declaration and holds the book to it: `true` fails a book with no tags, `false` fails a book that has them. `--require-tags` and `--no-tags` say the same two things on the command line and override the file, for a folder whose `book.json` is missing or not yet written.

**A book that declares nothing is checked in the weakest mode**, inferring the expectation from the chapters, which catches the chapter that forgot its tags while its neighbours have them but reads a book where *every* chapter forgot as an untagged book. The checker prints a note saying so, because a run that quietly got weaker reads exactly like a run that passed.

The heading count is the one place the shape rule is mechanically checkable: two or three parts and never one or four (`reference/chapter-prose.md § Shape`) is invisible to a script until the parts carry headings. The two H2s that are not parts, `## In short` at the top and `## Suggested reading` at the bottom, come out of the count before the rule runs. A body with zero H2s also passes, because chapters written before parts were headed at all are still correct prose and still bind.

**Read the `content-checked` count, not just the exit code.** The summary line reports how many chapters reached the content checks against how many were found, and the run fails when those differ, naming each file it never opened and why. A file whose filename is rejected gets no content check at all, so a book with bad filenames can report filename errors and nothing else. That count is the difference between "this book passed" and "this book was examined". The `tagged` figure on the same line reads `<tagged>/<checked> (<mode>)`, where the mode is `required`, `forbidden` or `inferred`. A tagged book should read `n/n (required)` and an untagged one `0/n (forbidden)`; anything ending `(inferred)` means the book never declared itself.

This guard exists because it was needed. An earlier version read the chapter number with a `sed` that returns its input unchanged on no-match, so a digit in the book slug produced a non-numeric value, the arithmetic that followed aborted the loop, and the script printed `OK structure is sound` and exited 0 having examined nothing. Measured at the time: three chapters each missing an H1 and carrying a banned H3 passed silently. A checker that can report OK without running is worse than no checker, because it is trusted.

A clean run means the folder will bind correctly. It says nothing about whether the book is any good.

The checker needs bash, coreutils, awk and `python3` 3.9 or newer. It reads `book.json`, and what each file in the folder is, through the plugin's book model, the same module `/makebook`, `check-provenance.sh` and `check-references.sh` read, so the four never disagree about which file is a chapter, an appendix or neither. **A `python3` that is missing, or on PATH but unable to run, stops the check outright**, rather than falling back: every declaration would read as absent and the book would be held to the weakest mode while `book.json` plainly declared otherwise, which is indistinguishable on the summary line from a book that declared nothing.

**If this book replaces one that already existed**, run `check-references.sh` as well and read § When the book supersedes one that already exists. Neither this checker nor the seam read looks outside the book folder, so a stale citation in an answer key or a syllabus survives a clean run here.

**Then check the marks against the sources they name**, which `check-book.sh` cannot do, because it reads nothing outside the book folder:

```bash
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/check-provenance.sh books/<book-slug>
```

It resolves every component of every mark through `book.json`'s `sources` map and asserts three things in ascending order of worth: the named source is declared and on disk, the locator resolves (`p. 4` inside the PDF's page count, `slide 9` inside the deck's, `§ Join Algorithms` a heading the file carries, `Q19` an item the quiz defines, `[16-4]` a paragraph this book defines), and every quotation of 25 characters or more appears in one of the sources its unit's mark names. The first two fail a run; the third reports and counts.

**The quotation check reports REVIEW rather than failing, and that was measured.** Against the reference book a hard failure fired ten times and was wrong ten times: four quotations differed from the source in punctuation alone, because this book bans the em dash its sources use; three were the book quoting a reader's imagined sentence; one quoted the book's own recommendation; one was a substitution the mark itself declares in a parenthetical no script can read. None is separable from a real misquotation by machine, so it prints them and leaves the judgment to a person.

**Read the last three census lines, not the exit code.** They report how many components were `fill`, how many locators went unparsed, and how many quotations could not be searched at all. A source with no text layer is the case that matters: the reference book's syllabus, Canvas setup guide and CSC220 syllabus are images of text, so 28 of its quotations are unverifiable by any tool and the run names the number rather than passing them. An absence found in a document nothing can read is not evidence. **A quotation counts as unverifiable when *any* source its mark names is unreadable, not only when all of them are** — 12 of those 28 name a readable source too, and a search that could not open one of the named sources cannot tell "not there" from "not readable".

**Read the `web` count and the link failures too.** A mark citing a ledger entry the ledger lacks fails, a cited entry the chapter never links fails, and a URL in a chapter's prose that is not a ledger URL fails. A URL in a fenced block or a code span is code and is not read. Before binding a researched book, run `research-ledger.sh verify` once more: a page that changed or vanished since it was read fails there, and the chapter citing it needs a new source or a rewrite.

**Read the `assertions` line too.** A mark citing an entry that is missing, superseded or retired fails the run. Two things are reported rather than failed, as REVIEW lines. The first is every passage matching a superseded premise's `search` phrases, in any markdown file in the book folder, `diagrams/README.md` or a figure. The second is every entry that holds, rests in the prose, is `expected`, and has no mark citing it; after a recreate, that list is what the new book dropped. Both run over the whole book even under `--chapters`. The sweep runs even on a book that declares no `provenance`, whose marks are not read, since it needs only the file and the folder. Where a premise changed more than once, a report's "now:" names the end of the chain. A book with no `assertions.json` reads `assertions NOT CHECKED` there, and the OK line says so too. The script never creates the file.

**A page locator that resolves is not a page locator that is right.** The assertion is that the number falls inside the PDF's page count, which is the most a script can settle without reading the page. Where a PDF's printed page numbers differ from its page index, and one cover page is enough to cause that, a citation to the wrong page resolves clean. Three did on the reference book, each landing the reader a page early: the mark reads `p. 6`, the checker counts to the PDF's sixth page, and the page printed `6` is the seventh. Nothing in the folder records which of the two a mark meant, so the check cannot be tightened. Open the source when writing the mark, and prefer a locator the file carries in its own text, such as a heading or a numbered item, wherever the source offers one.

**What it does not reach is a paraphrase.** A mark can resolve perfectly, quote nothing, and sit beside a sentence the named section does not support. Only a model reading both can settle that, and `--emit-worklist` is what hands it the work:

```bash
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/check-provenance.sh \
  --emit-worklist <dir> [--chapters 7,8] books/<book-slug>
```

It writes one JSON file per chapter, each holding that chapter's units and a pointer to every source their marks name, plus an `index.json` carrying counts and no prose. **One file per chapter is the point**: a reading pass gives each agent one chapter, so the book's prose never lands in a single context. Against the reference book that is 551 units and 49,509 words. `--chapters` scopes the emission, which is what an `/updatebook` run wants, since it already knows which chapters its edit reached. A chapter is named by its number and an appendix by `A` and its number, as in `--chapters 2,13,A1`: the two number in separate sequences, so `2` alone means chapter 2 and never appendix 2.

**It emits pointers, not excerpts, and the reading agent opens the source itself.** The line is what the Read tool can open: markdown and PDF directly, an image-only PDF through its `pages` parameter, which renders the page visually. A `.pptx` it cannot open, so a deck citation is the one kind carrying its text inline. The script's own docstring records why an excerpt is not on offer: none of its three source readers keeps text at a locator, and slicing one would mean trusting a page boundary the quotation check already refuses to trust.

**`/check-claims` is what runs the pass over that worklist**, one agent per chapter, writing its report to `<book>/claim-checks/<date>.md`. It is not run from here and nothing gates on it, for the same reason step 9 does not bind the PDF: it costs real time and the decision is the operator's. Name it when reporting at step 9, the way you name the `/makebook` command.

### 8. Read the seams

The checker cannot see continuity, so read the first and last paragraph of every chapter in order. What you read for depends on the profile.

**Under `guide`, read each opening as a reader who started the book there.** It names where the chapter sits and what it settles, and it points at nothing only an earlier chapter explains. A guide chapter opening on the previous chapter's last noun is the failure this read catches, and the checker cannot see it. Read each close against its whole chapter: it lands the main point or the next step, and it is true of everything the chapter covered (`reference/guide.md § Close`).

**Under `narration`, two failures show up here and nowhere else**: a chapter that re-introduces the subject as though the reader arrived cold, and a handoff noun that drifted, where chapter 5 closes on "the cache" but chapter 6 opens on "image layers".

Fix by rewriting the paragraph, not by regenerating the chapter.

### 8b. Test the book on a reader

**Under `primer`, every book is tested on a reader before it is reported.** Under the handbook profiles the step is optional and worth running for any book a reader will learn from. `reference/reader-test.md` is the procedure, and this is its outline:

- **A fresh agent reads the finished chapters as the book's reader**, with nothing else: no outline, no rules, no sources, no web. It notes stumbles, unanswered questions, repeats, passages it could do without, formulaic passages and what worked, and lists every word whose meaning it took from its own knowledge rather than from the book, then answers comprehension questions written from the outline's coverage ledger, and rates the book. Its notes go to `<book>/reader/reading-notes-<N>.md`.
- **Its notes become a revision brief**, `<book>/reader/revision-brief-<N>.md`, before any chapter is touched: book-wide conventions, each name it fixes with the chapter that defines it, the words the reader already knew checked against the term ledger and the knowledge boundary, assigned openings where they repeat, per-chapter changes, what to keep, and the budget.
- **Revisers work in groups that follow dependencies**, under the profile's rules and the same sourcing rules as a first draft, and **a fix adds nothing net**: an explanation that goes in is paid for with a cut in the same chapter.
- **A second reader, never shown the first one's notes, confirms the revision.** Stop when every question is answered from the book alone, no stumble blocks a taught concept, no factual error a reader found remains, and the book is within its `reading_budget` where it declares one. Two rounds at most: after the second reader, one more revision if its notes need one, then report what is still open to the operator.

**This step is where a reader-facing problem is found, and nothing earlier can find it.** Every check before it is a compliance check. In the trial behind this step, the first reader found two chapters that listed techniques instead of teaching them, output shown four chapters before it was explained, and seven of eight chapters opening on a recap. The second found two factual errors the revision had introduced or kept. No checker saw any of them (`NOTES.md § The reader test, 2026-11-18`).

**`reader/` is invisible to the checkers and the binder**, which read the book folder one level deep, so the notes and briefs never bind as chapters.

### 9. Report

Give the folder, the profile, the chapter count, the prose, structure and overview word counts, **the read time over the three added together** at 175 words a minute (§ The read-time estimate), against the `reading_budget` where the book declares one, and **before and after the reader test's revision** where it ran, **the reader test's outcome**: how many questions each reader answered, its rating, and anything left for the operator, how many chapters are mostly filled in, the glossary term count where there is one, how many entries `assertions.json` holds, anything the checkers flagged, and the `/makebook` command to bind it:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/bookcraft-python \
  ${CLAUDE_PLUGIN_ROOT}/skills/makebook/scripts/build-book.py \
  "Book Title" books/<book-slug>
```

**Say which edition that command writes, and how to get the other.** A `guide` book declares `"edition": "reading"`, so the command binds the reader's copy: no tags, source rows in endnotes, display names in place of source keys. Give the operator's copy as a second command, with `--no-reading-edition` and its own `--out`, so the two do not overwrite each other (`makebook/SKILL.md § The reading edition`). Name both files in the report: the first is the one to hand readers, the second is the one to edit from and cite by tag. A `narration` book binds the default edition, and the report says so.

**That binds at 14pt, which is `/makebook`'s default.** Say so when reporting the command, and name the two editions a reader might want instead: `--type-size 17` for large print and `--type-size 11.8` for a compact one. The page count between those two differs by nearly double. `makebook/SKILL.md` § Type size has the sizes.

Do not run `/makebook` unless asked. Binding the PDF is a separate decision, and `/makebook`'s own procedure wants figures chosen against the finished chapters first. Where the book declares `"figures": "rich"`, say so: the text diagrams the chapters carry are drafts the figure pass will redraw as SVG, not the book's final figures.

## Adding to a book that already exists

Point the second argument at the existing folder. **A folder with no `assertions.json` stops here**: backfill it (§ Backfilling the assertions file) and commit it before planning anything. Where the file exists, run `assertions.sh list` first: the new chapters' outline rows carry entries the way § 2 describes, and every answer the operator gives becomes an entry before it reaches the outline, as at § 3. Read `OUTLINE.md` and every existing chapter's opening and closing paragraph before planning, so new chapters inherit the term ledger, and under `narration` the handoff nouns, rather than restarting them. Renumbering an existing chapter renames its file **and rewrites every tag inside it**, since the chapter half of a tag is the chapter number, so prefer appending; if a chapter must be inserted, renumber every file after it in one pass, retag each one, and rerun the checker, which catches a file whose tags kept the old number.

Renumbering also breaks any tag already cited elsewhere, in a conversation, a note or another document, the same way it breaks a `ch. N` citation. That is a second reason to append rather than insert.

**Match the book you are adding to.** Read `book.json`'s `tags` and write the new chapters the same way, since a book is tagged throughout or not at all. Where the book declares nothing, read a chapter to see which it is and add the declaration in the same pass. Changing a book's mind means retagging or untagging every existing chapter, so raise it with the operator rather than tagging half a book.

**Pointing the second argument at an existing folder only ever adds to it.** Rewriting every chapter is a recreate, below, and it takes its own flag, so one misread folder can never turn an append into a rewrite.

## Recreating a book

```
/createbook --recreate <old-folder> <new-folder>
```

A recreate writes every chapter fresh, under the rules the book is now written to, from the old book's `assertions.json` and its sources. It is due when the chapters' boundaries or order change, or the rules the book was written under do (`updatebook § When to stop editing in place`). `/updatebook` never runs it. It names this command.

**It takes no description, and it writes into a new folder.**

- **No first argument.** The brief in `assertions.json` is the request, and a different request is a new book rather than a recreate.
- **`<new-folder>` is required, and it must not exist yet or must be empty. It is never the old folder.** A recreate is due when the chapters' boundaries or order change, so the filenames change too, and in place the old chapter files would sit beside the new ones for `/makebook` to bind. The old book also stays readable for repointing citations (§ When the book supersedes one that already exists). The operator deletes it once satisfied. This skill never does.
- **The old folder must carry an `assertions.json` that passes `check`.** Without one, stop and backfill it first (§ Backfilling the assertions file), in the old folder, and commit it there. A recreate from the outline and the sources alone drops every claim the file exists to carry.

**The procedure is § Procedure, with these differences:**

| Step | In a recreate |
|---|---|
| 1 | No `init`. Copy `<old-folder>/assertions.json` into the new folder unchanged, IDs and all, and run `list`. Take the reader, the argument and both origins from its brief, and the title, subtitle and slug from the old `OUTLINE.md`. Settle the profile afresh, because changed rules are the usual reason for a recreate. Where the brief's argument is `null`, say so at the gate, and record it with `assertions.sh brief --argument` if the operator has it |
| 2 | Read every source again and write a new ledger, since the sources may have changed. **Carry every entry that holds.** Each `prose` entry goes on the Carries row of the chapter that will rest on it, and every `book` entry reaches every chapter agent. The old chapters are not an input: the file and the sources are, and a chapter drafted from the old prose rebuilds the shape the recreate exists to leave |
| 3 | The gate adds the five things below |
| 4 | Start `book.json` from the old one. Rewrite every source path relative to the new folder, and write the profile the gate settled. **Where it names a `slide_figures` folder, copy that folder into the new one unchanged**, or the key names a folder that is not there. Slides are source material rather than figures drawn from the prose, so they are the one part of `diagrams/` a recreate carries |
| 7 | Before the checks, turn every carried entry to `expected` with `assertions.sh expect <new-folder> --all`, because every mark in the new book was written to cite. `check-provenance.sh`'s uncited report then names each entry the new book dropped. Write each one into the chapter that should carry it, or retire it with the operator's say |
| 9 | Name `/makebook`'s figure pass as due before the new book is bound, with the old folder as the source of its candidates and the figure count from the gate (below). Where step 4 copied slides, list each one as not yet placed, and name `/updatebook` as the way to place them (below) |

**At the gate, add five things to § 3's list:**

- **How many entries were carried**, of how many hold.
- **Which chapter carries each `prose` entry**, from the Carries rows. An entry no row carries is a drop in the making. Name it, and let the operator say whether it belongs in a chapter or is retired.
- **Which entries a source now contradicts**, such as a new document stating the class size an entry records. The operator settles each one, and neither the entry nor the source wins without their say. Their answer supersedes the entry, retires it, or keeps it with a `ruling` saying which one wins.
- **How many figures the old book placed**, by either of its records. Count every image an old chapter references, every inline `<svg>`, and every figure `<old-folder>/diagrams/README.md` records as placed, counting a figure in both once. Leave out the slide folder in either record. Say whether the README exists and how many chapters it records as passed over. Name each figure only one record holds: one in the chapters that the README never recorded, or one the README records that no chapter places. None of them reaches the new folder (below), so this is the count the figure pass answers to (`makebook/SKILL.md § Deciding where a figure helps`).
- **How many slides step 4 will copy**, from the folder the old `book.json`'s `slide_figures` names, or that it names none. The new chapters will place none of them (below).

**Then, once the copied slides are placed (below), repoint every outside citation** through § When the book supersedes one that already exists, because a recreate renumbers every tag.

**A recreate carries no figure, so the figure pass is due before the new book is bound.** Every figure the old book placed was drawn against the old prose. It shows the old worked examples, its record in the old README cites the old tags, and it sits after a paragraph the new book does not have. A figure is checked the way prose is (`makebook/SKILL.md § Deciding where a figure helps`), and an old one copied across is a wrong figure in the place a reader trusts most. So the new folder holds no figure and no `diagrams/README.md` until `/makebook`'s figure pass reads the new chapters and writes them, which is the rule step 2 already applies to the old chapters. A copied README would also silence the bind's warning that a book's figure decisions were never recorded, before anyone had made them.

**Hand that pass the old folder, with the figures the gate counted as its candidates.** Each figure the old book placed, whether its chapters or its README hold it, is either drawn again from the new prose or recorded in the new README as passed over, with the reason, so a figure leaves the book by decision rather than by drift. The old README alone is not the list, because a figure placed without the figure pass is in the chapters and nowhere else. The pass reads the old chapters for the figures they place and never for their prose, so step 2's rule holds. The operator keeps the old folder until the pass is done, because the pass reads it, it holds the only copy of every old figure, and a person may have drawn or tuned some of them.

**The copied slides arrive unplaced, and the operator places them through `/updatebook`.** Drafting places no slide. A slide goes where the new chapter's lesson needs it, which is a judgment about the finished chapter, and the old placement can name a chapter the recreate no longer has. So step 9's report lists every copied slide as not yet placed, and the operator places them with `/updatebook` (`updatebook/SKILL.md § Placing slides`). A slide line takes no tag and advances no count, so placing slides moves no tag, before or after the figure pass. A placing run can still rewrite a paragraph to explain a slide, which changes what a citation of its tag reaches, so place the slides before repointing the outside citations, and each rewritten paragraph is repointed once. No check names an unplaced slide: only step 9's report does, and then the placing run's. The bind's `slides:` line counts only the slides a chapter places, and prints nothing when none does.

## Backfilling the assertions file

A book written before `assertions.json` existed has none, and the claims it would hold are scattered through the outline, the marks and the history. **A backfill gathers them into the file, once per book.** Three skills stop and run it when a book folder has a `book.json` and no `assertions.json`:

- this skill, pointed at an existing folder to add chapters or to recreate
- `/updatebook`, at its step 0
- `/check-claims`, at its step 1, because it reads the file

`/makebook` never does, because it binds any folder of markdown and reads nothing from the file. No script ever does, because a backfill needs judgement, and no flag skips it. The cost is one backfill per book, paid by the first run that touches the book, even when that run is a one-word fix.

**A backfill writes `assertions.json` and nothing else.** It never edits a chapter, because `/updatebook` keeps untouched chapters byte-identical. Every `prose` entry it writes is `legacy`: the prose resting on it predates the file, so no mark cites it yet. A mark keeps its `unsourced` label until its paragraph is rewritten, and the rewrite cites the entry instead.

**What goes in is the test in § The assertions file**: a claim the book stands behind that a fresh run would not reproduce from the brief and the sources alone. A claim a source makes stays out, and so does the model's own `fill`, unless the operator adopted it. So does a fact first read from a live system that a later, re-openable export now carries, and anything read on the open web, which a fresh run reads again.

### 1. Gather the candidates

Read these, in this order, and write down each candidate as you find it:

| Where | What it yields |
|---|---|
| `OUTLINE.md`: any section recording measurements, decisions, names or exclusions, and the house rules | `measured`, `ruling` and `settled` candidates |
| The source ledger's rows, for asides that rule on a source: which one wins, what to leave out | `ruling` |
| The revision notes on the outline's chapter rows | Whatever each revision established. Often a `premise` that changed, or a `given` |
| Marks naming an `unsourced` label (`book.json`), where the label stands for a fact, not a method: an email, a page behind sign-in, a live system behind sign-in read on a date | One `given` per fact the label stands for, never one per mark |
| `claim-checks/*.md` | `settled`: a finding the operator ruled on, especially one raised on every run |
| `git log -p` of the chapters and the outline | What a revision put only into the prose, and every correction to a derived answer. Start with the commits that changed a chapter and left `OUTLINE.md` alone, since those facts reached nowhere else |

For each candidate, prepare:

- a proposed kind
- the claim as a full sentence
- a proposed origin, with its date taken from the commit that introduced the fact:

  ```bash
  git log --reverse --format='%as %h' -S'<a phrase the fact uses>' -- "$BOOK" | head -1
  ```

- its evidence: an outline section, a commit, or a mark's location

**Two shapes are gathered whole, never split:**

- **A premise that changed is a pair**, the old value and the one that replaced it.
- **A derived answer key is one `settled` entry with an `answers` set**, never one entry per item. For each item a later commit corrected, note the answer as first derived, the corrected answer, and that commit's date.

### 2. Check each against the book as it stands

**A revision note whose change is still in the chapter text is current. One whose text is gone is possibly reversed.** That is the case the operator's confirmation exists for, since a note can record an edit that was later undone, and checking it here settles it mechanically instead of from memory. Do the same for every candidate that names wording: find it in the chapters now, or say that it is gone.

**Check an exclusion the other way round**, by searching the chapters for what it keeps out. Finding it means the exclusion was broken or quietly lifted, and only the operator can say which: a lifted one is written and then retired with their reason.

### 3. Ask the doubtful ones individually

Ask these one at a time, or four to a call with AskUserQuestion, because each needs an answer only the operator has:

- **Every possibly reversed candidate**: keep, drop, or the value it holds now.
- **Every ruling whose author the evidence does not settle.** Was it the operator's call or the book's own judgement? That is `origin.by`.
- **For each premise that changed, `search` phrases for both values**: the phrases the prose uses for the old value and for the new one. **Propose them from a sweep of the bare value word, never from memory.** Grep the folder for the value itself, in words and in figures (`twenty` and `20`, not `room of twenty`), sort what it finds into the phrasings that are about the premise, and show the operator which of those lines the proposed phrases would still leave unmatched. Arithmetic built on a premise rarely repeats its canonical phrase. A written entry's phrases cannot be amended later, so this is the one time to get them right.
- **The original `/createbook` argument.** A book written before this file existed never saved it in the book folder. Look first for a saved copy beside it, such as a prompts or notes file holding the invocation, and confirm it with the operator. Where nobody has it, it is written `null`, never as the outline's paraphrase.
- **The persona's and the profile's origins**, where the outline does not record them. `unrecorded` is an honest answer.

### 4. Show the rest grouped by kind, for striking

One table per kind, each candidate numbered, with its full sentence, its evidence and its proposed origin, never as a bare label (§ 3, on why a label reads as settled). The operator strikes by number and corrects in words: "drop 4 and 9; 12 was mine, not the book's".

### 5. Ask what it missed

**A backfill reads only what reached the repo.** A ruling given in conversation and never written down is invisible to it, so ask for anything missing, and add each answer as a candidate.

### 6. Write the file in one pass

Nothing written can be deleted, since the helper only retires and never reuses an ID. So write only once every candidate is settled:

```bash
A=${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/assertions.sh
$A init "$BOOK" --how backfill --from OUTLINE.md --from "provenance marks" \
  --from claim-checks --from "git log" --candidates <gathered> --confirmed <kept> \
  --reader "<the persona>" --reader-origin <origin> --profile-origin <origin> \
  [--argument="<the argument, if the operator has it>"]
$A add "$BOOK" --kind <kind> --statement "<sentence>" --by <by> --date <commit date> \
  --applies-to prose --citation legacy [the kind's own flags]
```

- **`--from` names only what was actually read.**
- **`--candidates` counts everything gathered, including what was struck. `--confirmed` counts what is written.**
- **A premise that changed is added as the old value, then `supersede`d by the new one with `--citation legacy`**, each dated to its own commit, with the `search` phrases from step 3. `supersede` does not carry `citation` over, and left to its default the new value comes out `expected`: uncited on every run from then on, with nothing that can turn it back.
- **A corrected answer key is added with the answers as first derived, then each correction is replayed** with `correct <id> --item "<item>" --answer <answer> --date <the fixing commit's date>`. That records `was` and `corrected` exactly as the history had them.
- **A `book` entry takes no `--citation`.**

### 7. Sweep each premise that changed

Run `check-provenance.sh "$BOOK"`, and show every `REVIEW` line its sweep prints for a superseded premise: each is a passage still built on the old value. **Say that the fix is a rewrite of each chapter it reaches, or the recreate, never a patch** (`updatebook § When to stop editing in place`). The backfill itself changes none of them.

### 8. Confirm, then commit the file on its own

Show `assertions.sh list "$BOOK"` as the final confirmation. Once the operator accepts it, commit `assertions.json` alone, before the work that stopped for it resumes. `/updatebook`'s step 0 refuses a folder with uncommitted changes, and its step 5 proves untouched chapters untouched with a `git diff` that a new file would muddy. The order is always the same: backfill, confirm, commit, then resume.

## When the book supersedes one that already exists

A book that replaces another leaves every reference to the old one pointing at nothing: answer keys citing it by chapter, a syllabus naming it, another book quoting it. Those references live outside the book folder, so nothing in step 7 or step 8 looks at them.

**Repointing a citation by number is the easy half, and it is the half that looks finished.** The hard half is that the old book's chapters and the new book's chapters are not the same chapters. A topic book and a book organised by teaching week do not map one to one, the new book says things in its own words, and a note quoting the old wording still reads as evidence after its pointer has been moved.

So the rule is: **verify a repointed reference against what the target says, not against whether the target exists.** Those are different claims and only one of them is worth anything.

```bash
${CLAUDE_PLUGIN_ROOT}/skills/createbook/scripts/check-references.sh [--since <ref> | --no-baseline] <book-folder> <referring-file>...
```

It runs four checks and reports them separately so a weaker one cannot stand in for a stronger. Every `ch. N` names a chapter the book has; every quotation attributed to the book appears in it; every `[N-M]` paragraph tag cited names a paragraph the book defines; and that paragraph is still the one it was at the baseline, which defaults to `HEAD`. Needs `python3`, and check 4 additionally needs the book to be in a git repository. Pass the book's own `OUTLINE.md` and `diagrams/README.md` as referring files too: tags are cited there like anywhere else, and only the chapter itself holds them as definitions. A quotation whose nearest attribution is a named markdown file is read against that file instead of the book, and fails in a key row or reviews in prose when the file does not carry it. Every file in the book's repository carrying that name is read, except the file doing the quoting, and the report says when more than one was; a `file.md:NN` line number is not checked.

**A file that cites two books has to say which is which**, or every citation in it is resolved against the one book the run was given: another book's tags resolve silently against this book's paragraphs, and its chapter numbers against this book's chapters. Declare each book the file cites on a line of its own, and mark the one its bare citations cite as the default:

```markdown
<!-- cites: Field Guide (default) -->
<!-- cites: SQLite Guide -->
```

Each book that file is checked against then lists, in its `book.json`, the names other files use for it (`"cited_as": ["Field Guide"]`); a name is matched case-insensitively, as a phrase, with a leading "the" dropped. A tag belongs to the default book whatever is written beside it. A chapter reference belongs to the book named nearest it in its own block, and to the default when the block names none; a missing chapter fails when the name shares the reference's sentence, and reviews when the name sits only elsewhere in the block, as does a key-row quotation resting on such a reference. A citation of the other book is counted, named and left to that book's own run. A declaration the run cannot read against this book fails the file and checks nothing in it: none of its names is in `cited_as`, the book has no `cited_as`, a line names no book, or two or more books carry other than one `(default)`. A file that declares nothing is read as citing only the book it is checked against, as before.

**What no script here can catch is the one that matters most for a resource-first book: a claim attributed to a source that the source does not make.** The mark says where a sentence came from and nothing verifies that it came from there. That check is `reference/chapter-prose.md § Before sending`, done by reading, and it is the reason step 5 hands chapter agents paths rather than summaries.

**What it cannot catch, and you have to check by reading:** a reference that resolves to a real but wrong chapter. If nothing is quoted, `ch. 8` and `ch. 10` are equally valid to a script and only one is right. Read every repointed reference against the chapter it now names, and be most careful where the old and new numbering happen to overlap, because those are the ones that look correct. Check 4 narrows this for tags but does not close it: it sees a cited paragraph whose wording changed, so it catches a tag that slid under an insert, and it says nothing about a tag repointed by hand from one real paragraph to another real one.

**Wording quoted from the retired book has to be re-sourced or dropped.** The new book makes the same point differently, so the honest options are to quote the new sentence or to state the point without quotation marks. Leaving the old sentence under a new pointer attributes words to a chapter that never wrote them.

## Notes

- The book folder holds chapters, `OUTLINE.md`, `book.json`, `assertions.json` beside it (§ The assertions file), `about-this-book.md` where the book was written against sources, and `glossary.md` where it carries a glossary. Figures land in `diagrams/` only when `/makebook` runs and decides a figure earns its place. A recreate is no exception: it copies the slide folder and no figure, so the new book's figures come from that same pass, with every figure the old book placed as its candidates, and its slides are placed afterwards through `/updatebook` (§ Recreating a book).
- `books/` at the repo root is the default home for books that belong to no course. A book that supports a course belongs under that course instead, the way `courses/<course>/instructor-guide/` does.
- Paragraph tags reach the bound PDF and EPUB, because they are text rather than markup. That is deliberate: the address a reader cites from the printed page is the address the markdown carries. It is also the reason `--no-tags` exists, since a book meant only to be read shows the reader an address they have no use for.
- A chapter carrying more than the one claim the outline gave it is telling you the outline is wrong. Split it into two rather than writing around it, and never by cutting until it fits, which trims the glosses and the hedges first (`reference/chapter-prose.md § Before sending`).
- **The skill folder is the whole dependency.** `SKILL.md`, the three files in `reference/`, `NOTES.md` and `scripts/` are self-contained, and `/makebook` reaches back for nothing here either, so the pair can be lifted into another repo unchanged. Keep it that way: a rule that belongs to writing a chapter goes in `reference/`, in `chapter-prose.md` when every chapter follows it and in the profile file when only one profile does, and never in a sibling skill. The reasoning behind a rule goes in `NOTES.md`, so the files an agent reads at draft time stay short.
