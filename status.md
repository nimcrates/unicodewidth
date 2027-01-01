# unicodewidth (Nimony port)

> Compiler: Nimony 6.0.0 (commit `a02d1c5c4`, 2026-12-29). Usage and API: [README.md](README.md).

Port of the Rust `unicode-width` crate (v0.2.3, default `cjk` feature):
the displayed width of strings and code points per Unicode Standard
Annex #11, including the crate's sequence rules (emoji ZWJ sequences,
emoji/text presentation sequences, script-specific ligatures, `\r\n`)
— based on the crate's generated Unicode 18.0.0 tables, converted
mechanically into `unicodewidth_tables.nim`.

API: `charWidth(Rune)` / `charWidthCjk` (single code point),
`strWidth(string)` / `strWidthCjk` (full sequence machinery, folding
from the right like the crate's `rfold`), plus the aliases
`widthOf`/`widthOfRune` (+ CJK variants).

Deviations from the crate:
- `charWidth` returns -1 for control characters where the crate returns
  `None` (in string context they are width 1, matching the crate).
- Operates on `Rune` (code point), not Rust `char`; arguments are
  valid UTF-8 strings.
- Not ported: `char_iter_width` (iterator API), the normalization-
  equivalence tests (need a normalizer) and the emoji-test.txt file
  scan; the crate's huge generated `tables_test` data is likewise not
  ported. The deterministic `assert_width!` vectors from
  tests/tests.rs are ported (a representative subset covering every
  feature family), plus a dense + sampled char/str consistency check.

Run: `nimble test`
