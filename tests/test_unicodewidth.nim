## Tests for unicodewidth, porting the deterministic test vectors from
## the crate's tests/tests.rs (the `assert_width!` cases: both the
## non-CJK and the CJK width). Non-portable crate tests skipped:
## emoji-test.txt file scan, normalization tests, ValueExt, fuzzing.
import std/[syncio, assertions, unicode]
import unicodewidth

proc cw(s: string): int =
  ## single-rune helper: charWidth of s's first rune
  charWidth(s.runeAt(0))

proc cwC(s: string): int =
  charWidthCjk(s.runeAt(0))

proc main =
  # -- test_str ----------------------------------------------------------
  assert strWidth("\uFF48\uFF45\uFF4C\uFF4C\uFF4F") == 10 # ｈｅｌｌｏ
  assert strWidthCjk("\uFF48\uFF45\uFF4C\uFF4C\uFF4F") == 10
  assert strWidth("\0\0\0\x01\x01") == 5
  assert strWidth("") == 0
  assert strWidth("\u2081\u2082\u2083\u2084") == 4
  assert strWidthCjk("\u2081\u2082\u2083\u2084") == 8

  # -- test_emoji ----------------------------------------------------------
  assert strWidth("👩") == 2 # Woman
  assert strWidth("🔬") == 2 # Microscope
  assert strWidth("👩\u200D🔬") == 2 # Woman scientist

  # -- test_halfwidth_katakana -------------------------------------------------
  assert strWidth("\uFF8A\uFF9F\uFF78\uFF9E") == 4 # ﾊﾟｸﾞ (Pa-Gu)

  # -- test_bad_devanagari (README) -------------------------------------------------
  assert strWidth("\u0915") == 1 # Devanagari letter Ka
  assert strWidth("\u0937") == 1 # Devanagari letter Ssa
  assert strWidth("\u0915\u094D\u0937") == 2 # Ka + Virama + Ssa

  # -- test_char -------------------------------------------------------------
  assert cw("\uFF48") == 2 and cwC("\uFF48") == 2 # 'ｈ'
  assert cw("\x00") == -1 and cwC("\x00") == -1
  assert cw("\x01") == -1 and cwC("\x01") == -1
  assert cw("\u2081") == 1 and cwC("\u2081") == 2

  # -- test_char2 -----------------------------------------------------------------
  assert cw("\x0A") == -1
  assert cw("w") == 1 and cwC("w") == 1
  assert cw("\uFF48") == 2 and cwC("\uFF48") == 2
  assert cw("\u00AD") == 0 and cwC("\u00AD") == 0
  assert cw("\u1160") == 0 and cwC("\u1160") == 0
  assert cw("\u00A1") == 1 and cwC("\u00A1") == 2
  assert cw("\u0300") == 0 and cwC("\u0300") == 0
  assert cw("\uFF9E") == 1 and cwC("\uFF9E") == 1
  assert cw("\uFF9F") == 1 and cwC("\uFF9F") == 1

  # -- unicode_12 -----------------------------------------------------------------
  assert cw("🥱") == 2 and cwC("🥱") == 2

  # -- test_default_ignorable ------------------------------------------------------
  assert cw("\u1160") == 0 and cw("\u3164") == 0 and cw("\uFFA0") == 0 and
      cw("󠀀") == 0
  assert cwC("\u1160") == 0 and cwC("\u3164") == 0 and cwC("\uFFA0") == 0 and
      cwC("󠀀") == 0

  # -- test_ambiguous ------------------------------------------------------------------
  assert strWidth("\u00B7") == 1 and strWidthCjk("\u00B7") == 2
  assert strWidth("\u0387") == 1 and strWidthCjk("\u0387") == 2
  assert strWidth("\u00A8") == 1 and strWidthCjk("\u00A8") == 1
  assert strWidth("\u02C9") == 1 and strWidthCjk("\u02C9") == 1

  # -- test_jamo ---------------------------------------------------------------------------
  assert cw("\u1100") == 2 and cwC("\u1100") == 2
  assert cw("\uA97C") == 2 and cwC("\uA97C") == 2
  assert cw("\u115F") == 2 and cwC("\u115F") == 2 # HANGUL CHOSEONG FILLER
  assert cw("\u1160") == 0 and cwC("\u1160") == 0
  assert cw("\uD7C6") == 0 and cwC("\uD7C6") == 0
  assert cw("\u11A8") == 0 and cwC("\u11A8") == 0
  assert cw("\uD7FB") == 0 and cwC("\uD7FB") == 0

  # -- test_prepended_concatenation_marks ---------------------------------------------
  for c in ["\u0600", "\u0601", "\u0602", "\u0603", "\u0604", "\u06DD",
            "𑂽", "𑃍"]:
    assert cw(c) == 1 and cwC(c) == 1

  # -- test_gcb_prepend ------------------------------------------------------------------
  assert strWidth("\u0D4E\u0D09") == 1 and strWidthCjk("\u0D4E\u0D09") == 1
  assert cw("𑪉") == 0 and cwC("𑪉") == 0

  # -- test_interlinear_annotation_chars -----------------------------------------------------
  assert cw("\uFFF9") == 1 and cw("\uFFFA") == 1 and cw("\uFFFB") == 1
  assert cwC("\uFFF9") == 1 and cwC("\uFFFA") == 1 and cwC("\uFFFB") == 1

  # -- test_hieroglyph_format_controls ---------------------------------------------------------
  assert cw("𓐰") == 1 and cw("𓐶") == 1 and cw("𓐼") == 1
  assert cwC("𓐰") == 1 and cwC("𓐶") == 1 and cwC("𓐼") == 1

  # -- test_marks -----------------------------------------------------------------------------------
  assert cw("\u0301") == 0 # nonspacing mark
  assert cw("\u20DD") == 0 # enclosing mark
  assert cw("\u09CB") == 1 # spacing mark with width 1
  assert cw("\u09BE") == 0 # spacing mark with width 0

  # -- test_devanagari_caret ------------------------------------------------------------------------------
  assert cw("\uA8FA") == 0 and cwC("\uA8FA") == 0

  # -- test_solidus_overlay (subset) -----------------------------------------------------------------------
  assert strWidth("<\u0338") == 1 and strWidthCjk("<\u0338") == 2
  assert strWidth("=\u0338") == 1 and strWidthCjk("=\u0338") == 2
  assert strWidth(">\u0338") == 1 and strWidthCjk(">\u0338") == 2
  assert strWidth("=\u0301\u0338") == 1 and strWidthCjk("=\u0301\u0338") == 2
  assert strWidth("=\u0338\u0301") == 1 and strWidthCjk("=\u0338\u0301") == 2
  assert strWidth("=\uFE0F\u0338") == 1 and strWidthCjk("=\uFE0F\u0338") == 2
  assert strWidth("#\uFE0F\u0338") == 2 and strWidthCjk("#\uFE0F\u0338") == 2
  assert strWidth("#\u0338\uFE0F") == 1 and strWidthCjk("#\u0338\uFE0F") == 1
  assert strWidth("\u06B8\u0338\u0627") == 1 and
      strWidthCjk("\u06B8\u0338\u0627") == 1
  assert strWidth("=\u0338\u0627") == 2 and strWidthCjk("=\u0338\u0627") == 3

  # -- test_emoji_presentation ----------------------------------------------------------------------
  assert cw("\u0023") == 1 and cwC("\u0023") == 1
  assert cw("\uFE0F") == 0 and cwC("\uFE0F") == 0
  assert strWidth("\u0023\uFE0F") == 2 and strWidthCjk("\u0023\uFE0F") == 2
  assert strWidth("a\u0023\uFE0Fa") == 4 and strWidthCjk("a\u0023\uFE0Fa") == 4
  assert strWidth("\u0023a\uFE0F") == 2 and strWidthCjk("\u0023a\uFE0F") == 2
  assert strWidth("a\uFE0F") == 1 and strWidthCjk("a\uFE0F") == 1
  assert strWidth("\u0023\u0023\uFE0Fa") == 4 and
      strWidthCjk("\u0023\u0023\uFE0Fa") == 4
  assert strWidth("\u002A\uFE0F") == 2 and strWidthCjk("\u002A\uFE0F") == 2
  assert strWidth("\u23F9\uFE0F") == 2 and strWidthCjk("\u23F9\uFE0F") == 2
  assert strWidth("\u24C2\uFE0F") == 2 and strWidthCjk("\u24C2\uFE0F") == 2
  assert strWidth("🛳\uFE0F") == 2 and strWidthCjk("🛳\uFE0F") == 2
  assert strWidth("🜀\uFE0F") == 1 and strWidthCjk("🜀\uFE0F") == 1
  assert strWidth("\u002A\u0301\uFE0F") == 1 and strWidthCjk("\u002A\u0301\uFE0F") == 1
  # -- test_text_presentation (subset) ---------------------------------------------------------------------------
  assert cw("\uFE0E") == 0 and cwC("\uFE0E") == 0
  assert cw("\u2648") == 2 and cwC("\u2648") == 2
  assert strWidth("\u2648\uFE0E") == 1 and strWidthCjk("\u2648\uFE0E") == 2
  assert strWidth("\u2648\uFE0E\uFE0F") == 1 and strWidthCjk("\u2648\uFE0E\uFE0F") == 2
  assert strWidth("\u2648\uFE0F\uFE0E") == 2 and strWidthCjk("\u2648\uFE0F\uFE0E") == 2
  assert strWidth("🈚\uFE0E") == 2 and strWidthCjk("🈚\uFE0E") == 2
  assert strWidth("\u0301\uFE0E") == 0 and strWidthCjk("\u0301\uFE0E") == 0
  assert strWidth("a\uFE0E") == 1 and strWidthCjk("a\uFE0E") == 1
  assert strWidth("𘀀\uFE0E") == 2 and strWidthCjk("𘀀\uFE0E") == 2

  # -- test_control_line_break ---------------------------------------------------------------------------------
  assert cw("\u2028") == 1 and cw("\u2029") == 1
  assert cw("\r") == -1 and cw("\n") == -1
  assert strWidth("\r") == 1 and strWidth("\n") == 1
  assert strWidth("\r\n") == 1
  assert strWidth("\0") == 1
  assert strWidth("1\t2\r\n3\u00854") == 7
  assert strWidth("\r\uFE0F\n") == 2 and strWidthCjk("\r\uFE0F\n") == 2
  assert strWidth("\r\u200D\n") == 2 and strWidthCjk("\r\u200D\n") == 2

  # -- test_lisu_tones (subset) -----------------------------------------------------------------------------------
  assert strWidth("\uA4F9\uA4FC") == 1 and strWidthCjk("\uA4F9\uA4FC") == 1
  assert strWidth("\uA4EA\uA4F9\uA4F9") == 3 and strWidthCjk("\uA4EA\uA4F9\uA4F9") == 3

  # -- test_hebrew_alef_lamed (subset) -----------------------------------------------------------------------------
  assert strWidth("\u05D0") == 1 and strWidth("\u05DC") == 1
  assert strWidth("\u05D0\u05DC") == 2
  assert strWidth("\u05D0\u200D\u05DC") == 1 and strWidthCjk("\u05D0\u200D\u05DC") == 1

  # -- test_arabic_lam_alef (subset) ---------------------------------------------------------------------------------
  assert strWidth("\u0644\u0627") == 1 and strWidthCjk("\u0644\u0627") == 1
  assert strWidth("\u0644\u065F\u065E\u0623") == 1 and
      strWidthCjk("\u0644\u065F\u065E\u0623") == 1
  assert strWidth("\u0644\u200D\u0623") == 2 and strWidthCjk("\u0644\u200D\u0623") == 2

  # -- test_buginese_a_i_ya (subset) -----------------------------------------------------------------------------------
  assert strWidth("\u1A15\u1A17\u200D\u1A10") == 1 and
      strWidthCjk("\u1A15\u1A17\u200D\u1A10") == 1

  # -- test_tifinagh_biconsonants (subset) ------------------------------------------------------------------------------
  assert strWidth("\u2D4F\u200D\u2D3E") == 1 and strWidthCjk("\u2D4F\u200D\u2D3E") == 1
  assert strWidth("\u2D4F\u2D7F\u2D3E") == 1 and strWidthCjk("\u2D4F\u2D7F\u2D3E") == 1
  assert strWidth("\u2D4F\u2D3E") == 2 and strWidthCjk("\u2D4F\u2D3E") == 2

  # -- test_old_turkic_ligature ---------------------------------------------------------------------------------------------
  assert strWidth("𐰲\u200D𐰃") == 1 and
      strWidthCjk("𐰲\u200D𐰃") == 1

  # -- test_khmer ---------------------------------------------------------------------------------------------------------------
  assert strWidth("\u179B") == 1 and strWidth("\u1784") == 1
  assert strWidth("\u179B\u1784") == 2
  assert strWidth("\u179B\u17D2\u1784") == 1
  assert cw("\u17A4") == 2 and cwC("\u17A4") == 2 # KHMER INDEPENDENT VOWEL QAA
  assert cw("\u17D8") == 3 and cwC("\u17D8") == 3 # KHMER SIGN BEYYAL

  # -- test_emoji_modifier -------------------------------------------------------------------------------------------------------
  assert strWidth("👪") == 2
  assert strWidth("🏻") == 2
  assert strWidth("👪🏻") == 2 and
      strWidthCjk("👪🏻") == 2

  # -- test_emoji_zwj (subset) -----------------------------------------------------------------------------------------------------
  assert strWidth("🧑\u200D🤝\u200D🧑") == 2
  assert strWidthCjk("🧑\u200D🤝\u200D🧑") == 2
  assert strWidth("🇮🇴🕊\uFE0F🇵🇸") == 6
  assert strWidth("🏴\u200D🏴\u200D🏴") == 2
  assert strWidth("🇦🇦\u200D🇦🇦") == 2 and
      strWidthCjk("🇦🇦\u200D🇦🇦") == 2
  assert cw("🏴") == 2 and cwC("🏴") == 2
  assert strWidth("󠀱") == 0 and strWidth("󠁣") == 0 and
      strWidth("󠁿") == 0
  assert strWidth("*\uFE0F") == 2 and strWidth("*\u20E3") == 1
  assert strWidth("*\uFE0F\u20E3") == 2 and strWidthCjk("*\uFE0F\u20E3") == 2
  assert strWidth("\u231A\uFE0F\u20E3\u200D😀") == 4 and
      strWidthCjk("\u231A\uFE0F\u20E3\u200D😀") == 4
  assert strWidth("1\uFE0F\u20E3\u200D😀") == 2 and
      strWidthCjk("1\uFE0F\u20E3\u200D😀") == 2
  assert strWidth("#\uFE0F\u20E3\u200D😀") == 2 and
      strWidthCjk("#\uFE0F\u20E3\u200D😀") == 2
  assert strWidth("a\uFE0F\u20E3\u200D😀") == 3 and
      strWidthCjk("a\uFE0F\u20E3\u200D😀") == 3

  # -- ambiguous_line_break ---------------------------------------------------------------------------------------------------------
  assert cw("\u24EA") == 1 and cwC("\u24EA") == 2
  assert cw("\u2616") == 1 and cwC("\u2616") == 2
  assert cw("\u2780") == 1 and cwC("\u2780") == 2

  # -- test_vs1_vs2_vs3 (subset) ------------------------------------------------------------------------------------------------------
  assert cw("\uFE00") == 0 and cw("\uFE01") == 0 and cw("\uFE02") == 0
  assert cw("\u2018") == 1 and cwC("\u2018") == 2
  assert strWidth("\u2018\uFE00") == 1 and strWidthCjk("\u2018\uFE00") == 1
  assert strWidth("\u2018\uFE01") == 2 and strWidthCjk("\u2018\uFE01") == 2

  # -- README examples ----------------------------------------------------------------------------------------------------------------
  assert strWidth("\uFF28\uFF45\uFF4C\uFF4C\uFF4F, \uFF57\uFF4F\uFF52\uFF4C\uFF44!") == 23
  assert strWidth("\u201C𘀀\u201D") == 4
  assert strWidthCjk("\u201C𘀀\u201D") == 6

  # -- char_str_consistent (crate), dense over the first pages + sampled ------------------------------
  # (surrogate code points are skipped, like Rust's `char` range)
  for cp in 0 .. 0x2FFF:
    if cp >= 0xD800 and cp <= 0xDFFF:
      continue
    let r = Rune(cp)
    let cwv = charWidth(r)
    let expect = if cwv < 0: 1 else: cwv
    assert strWidth($r) == expect
    let cwc = charWidthCjk(r)
    let expectC = if cwc < 0: 1 else: cwc
    assert strWidthCjk($r) == expectC
  var i = 0x3000
  while i <= 0x10FFFF:
    if i >= 0xD800 and i <= 0xDFFF:
      i = 0xE000 # skip surrogates (Rust's char excludes them)
    else:
      let r = Rune(i)
      let cwv = charWidth(r)
      let expect = if cwv < 0: 1 else: cwv
      assert strWidth($r) == expect
      let cwc = charWidthCjk(r)
      let expectC = if cwc < 0: 1 else: cwc
      assert strWidthCjk($r) == expectC
      inc(i, 9973)
    if i >= 0xD800 and i <= 0xDFFF:
      i = 0xE000

  # -- task-suggested aliases --------------------------------------------------------------------------------------------------------
  assert widthOf("a\u3042") == 3
  assert widthOfRune("\u3042".runeAt(0)) == 2
  assert widthOfCjk("\u00B7") == 2
  assert widthOfRuneCjk("\u00B7".runeAt(0)) == 2

  echo "unicodewidth: all tests passed"

main()
