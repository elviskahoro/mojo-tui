# Width table tooling (W0.3, decision D5)

Everything here regenerates the checked-in Unicode width/segmentation
tables and their goldens. The generated files are committed; regeneration
is only needed when the Unicode pin moves or the corpus grows.

## Layout

- `data/17.0.0/` — UCD 17.0.0 source files (checked in so regeneration
  needs no network): `EastAsianWidth.txt`, `emoji/emoji-data.txt`,
  `extracted/DerivedGeneralCategory.txt`,
  `auxiliary/GraphemeBreakProperty.txt`, `DerivedCoreProperties.txt`,
  `auxiliary/GraphemeBreakTest.txt` (official segmentation suite).
- `gen_tables.py` — parses the UCD files, validates the segmentation model
  and corpus reference against the official tests and the x/ansi goldens,
  then emits `src/term/unicode_tables.mojo` and
  `tests/w03_corpus_data.mojo`.
- `goldens/` — Go program that produces reference widths from the pinned
  upstream stack (`charmbracelet/x/ansi` v0.11.9 → displaywidth v0.11.0,
  uax29 v2.7.0, go-runewidth v0.0.27 via the module proxy).

## Regenerating after a corpus or UCD change

```bash
# 1. goldens from the pinned x/ansi (needs Go >= 1.24)
cd tools/width/goldens
go mod tidy && go build -o /tmp/goldens .
cd -
/tmp/goldens corpus testdata/golden/width/corpus.tsv \
    testdata/golden/width/goldens.tsv

# 2. regenerate tables + test data (self-validates: official
#    GraphemeBreakTest suite + corpus reference must pass or it exits 2)
python3 tools/width/gen_tables.py gen

# 3. re-run the Mojo suite
pixi run test
```

## Whole-codepoint comparison against the pinned stack

`check-dump` compares our per-codepoint classification with a dump of the
pinned x/ansi output (grapheme method via displaywidth's trie, wc method
via `ansi.StringWidthWc`). The expected result today is exactly the 76
documented D6 deviations (see `docs/decisions/D5-width-tables.md`):

```bash
/tmp/goldens dump /tmp/wc-dump.tsv
python3 tools/width/gen_tables.py check-dump /tmp/wc-dump.tsv
```

## Corpus format

`testdata/golden/width/corpus.tsv`: `label <TAB> codepoints in hex`, one
entry per line (`#` comments, empty list = empty string). Labels are stable
identifiers; the goldens and the generated Mojo data key off them.
