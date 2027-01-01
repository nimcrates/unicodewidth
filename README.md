# unicodewidth — display widths for Nimony

![CI](https://github.com/NimCrates/unicodewidth/actions/workflows/ci.yml/badge.svg)

A **Nimony** port of the Rust [`unicode-width`](https://crates.io/crates/unicode-width) crate. Built for **Nimony 6.0.0**
(commit `a02d1c5c4`, 2026-12-29). See [status.md](status.md) for what is ported and how it differs.

## Installation

```sh
nimble install https://github.com/NimCrates/unicodewidth
# or, inside an Atlas workspace
atlas use https://github.com/NimCrates/unicodewidth
```

Then add the package to Nimony's search path: `nimony c -p:"$(nimble path unicodewidth)" app.nim`
(repeat `-p:` for each dependency).

## Dependencies

None.

## Development

```sh
nimble typecheck   # nimony check
nimble test        # test suite
nimble doctest     # run the examples below
nimble docs        # HTML docs in docs/
```

A port of the Rust `unicode-width` crate (v0.2.3, default `cjk` feature,
Unicode 18.0.0 tables): determine how many display columns a code point or
string occupies, per Unicode Standard Annex #11 — plus the crate's extra
rules for emoji ZWJ sequences, presentation selectors, script-specific
ligatures and `\r\n`. `charWidth` works on a single `Rune`; `strWidth` sums
the width of a whole string with the sequence machinery applied.

## Import

Each example imports what it needs — typically `import std/[syncio, assertions]`
for `echo`/`assert`, `import std/unicode` for `Rune`/`runeAt`, plus
`import unicodewidth`. Every ```nim block in this file is a
complete, runnable program; `nimble doctest` compiles and runs them all.

## API

| Symbol | Kind | Description |
|---|---|---|
| `charWidth(c: Rune): int` | func | `UnicodeWidthChar::width` — column width of one code point (-1 for controls) |
| `charWidthCjk(c: Rune): int` | func | Same, with East-Asian Ambiguous treated as wide |
| `strWidth(s: string): int` | func | `UnicodeWidthStr::width` — full string, sequences included |
| `strWidthCjk(s: string): int` | func | Same, with the CJK table |
| `widthOf(s: string): int` | func | Alias of `strWidth` |
| `widthOfCjk(s: string): int` | func | Alias of `strWidthCjk` |
| `widthOfRune(c: Rune): int` | func | Alias of `charWidth` |
| `widthOfRuneCjk(c: Rune): int` | func | Alias of `charWidthCjk` |
| `lookupWidth`/`lookupWidthCjk(c: Rune): (int, WidthInfo)` | func | Raw table lookup feeding the sequence state machine |
| `widthInGeneric(c; isCjk; nextIn: WidthInfo): (int, WidthInfo)` | func | The sequence state machine step (folds from the right) |

## Example 1 — character widths

```nim
import std/[syncio, assertions]
import std/unicode
import unicodewidth

# Widths are per Rune; get one with runeAt or toRunes.
assert charWidth("a".runeAt(0)) == 1          # narrow
assert charWidth("\u3042".runeAt(0)) == 2     # 'あ' Hiragana is wide
assert charWidth("\u0301".runeAt(0)) == 0     # combining acute occupies no cell
assert charWidth("\uFF48".runeAt(0)) == 2     # fullwidth 'ｈ'
assert charWidth("\u00AD".runeAt(0)) == 0     # soft hyphen is zero-width
echo "width of 'a': ", charWidth("a".runeAt(0))
# width of 'a': 1

# Control characters have no cell of their own: the crate returns None,
# this port returns -1 (in a string they count as width 1 — see Example 2):
assert charWidth("\x00".runeAt(0)) == -1
assert charWidth("\n".runeAt(0)) == -1

# Emoji render two columns wide:
assert charWidth("🥱".runeAt(0)) == 2
echo "character width example OK"
```

## Example 2 — string widths (sequences included)

```nim
import std/[syncio, assertions]
import unicodewidth

# strWidth applies the crate's sequence rules, so an emoji ZWJ sequence
# ("woman" + ZWJ + "microscope" = "woman scientist") is one 2-column glyph:
assert strWidth("hello") == 5
assert strWidth("") == 0
assert strWidth("\uFF48\uFF45\uFF4C\uFF4C\uFF4F") == 10 # fullwidth 'hello'
assert strWidth("👩\u200D🔬") == 2
assert strWidth("🧑\u200D🤝\u200D🧑") == 2 # people holding hands
echo "strWidth(\"👩\u200D🔬\") = ", strWidth("👩\u200D🔬")
# strWidth("👩‍🔬") = 2

# Combining marks and variation selectors contribute zero columns:
assert strWidth("a\u0301") == 1             # a + combining acute
assert strWidth("\u2018\uFE00") == 1         # ' + variation selector 1

# In string context, control characters occupy one column; the CRLF
# pair is a single line break of width 1:
assert strWidth("\r\n") == 1
assert strWidth("\x00") == 1
assert strWidth("1\t2\r\n3\u00854") == 7
echo "string width example OK"
```

## Example 3 — CJK mode and the aliases

```nim
import std/[syncio, assertions]
import std/unicode
import unicodewidth

# The *Cjk variants treat East-Asian Ambiguous code points as wide —
# the mode used by CJK terminals:
assert charWidth("\u00A1".runeAt(0)) == 1       # '¡' ambiguous
assert charWidthCjk("\u00A1".runeAt(0)) == 2
assert strWidth("\u2081\u2082\u2083\u2084") == 4 # subscript digits
assert strWidthCjk("\u2081\u2082\u2083\u2084") == 8

# Ambiguous quotes stay wide in CJK mode even when narrow otherwise:
assert strWidth("\u201C𘀀\u201D") == 4
assert strWidthCjk("\u201C𘀀\u201D") == 6
echo "strWidthCjk(\"\"\u201C𘀀\u201D\") = ", strWidthCjk("\u201C𘀀\u201D")
# strWidthCjk("𘀀) = 6

# widthOf / widthOfRune (+ Cjk variants) are aliases of the str/rune forms:
assert widthOf("a\u3042") == 3
assert widthOfRune("\u3042".runeAt(0)) == 2
assert widthOfCjk("\u00B7") == 2
assert widthOfRuneCjk("\u00B7".runeAt(0)) == 2
echo "CJK + aliases example OK"
```

## Notes

- `charWidth` returns `-1` where the Rust crate returns `None` for control
  characters; inside `strWidth` they count as 1, matching the crate's
  string-context behavior.
- The crate's iterator API (`char_iter_width`) and its
  normalization-equivalence/emoji-test.txt test suites are not ported; the
  tables are the crate's Unicode 18.0.0 generated data.
- See [status.md](status.md) for the full deviation list.

## Credits and license

Ported from [`unicode-width`](https://crates.io/crates/unicode-width); credit for the design belongs to its authors. The Nim port is by Ghazali.
License: `MIT OR Apache-2.0`. See [LICENSE](LICENSE).
