## unicodewidth — a port of the Rust `unicode-width` crate (v0.2.3,
## default `cjk` feature) to Nimony: determine the displayed width of
## strings and code points according to Unicode Standard Annex #11 and
## the crate's extra rules (emoji ZWJ sequences, presentation
## sequences, script-specific ligatures, `\r\n`, ...), based on the
## crate's generated Unicode 18.0.0 tables.
##
## Public API:
## - `charWidth(c)` / `charWidthCjk(c)` — `UnicodeWidthChar::width`
##   (Rune-based). Control characters return -1 where the crate returns
##   `None` (documented deviation).
## - `strWidth(s)` / `strWidthCjk(s)` — `UnicodeWidthStr::width` with the
##   crate's full sequence machinery (folds from the right, like the
##   crate's `rfold`).
## - `widthOf` / `widthOfRune` (+ `Cjk` variants) — the same, under the
##   names suggested by the porting task.
##
## Deviations from the crate:
## - Operates on `Rune` (code point) values, not Rust `char`.
## - `charWidth` returns -1 instead of `Option<usize>` for control
##   characters (in a string context they are width 1, like the crate).
## - `char_iter_width` (iterator API) is not ported; the
##   normalization-equivalence and emoji-test.txt tests of the crate are
##   not ported (they need a normalizer / data files).

import std/unicode
import unicodewidth/unicodewidth_tables

type
  WidthInfo* = distinct uint16
    ## The crate's `WidthInfo(u16)`: bit flags steering the width state
    ## machine through sequences (variation selectors, ligatures, ...).

const
  wiDefault* = WidthInfo(0x0000)
  wiLineFeed* = WidthInfo(0x0001)
  wiEmojiModifier* = WidthInfo(0x0002)
  wiRegionalIndicator* = WidthInfo(0x0003)
  wiSeveralRegionalIndicator* = WidthInfo(0x0004)
  wiEmojiPresentation* = WidthInfo(0x0005)
  wiZwjEmojiPresentation* = WidthInfo(0x1006)
  wiVs16ZwjEmojiPresentation* = WidthInfo(0x9006)
  wiKeycapZwjEmojiPresentation* = WidthInfo(0x1007)
  wiVs16KeycapZwjEmojiPresentation* = WidthInfo(0x9007)
  wiRegionalIndicatorZwjPresentation* = WidthInfo(0x0009)
  wiEvenRegionalIndicatorZwjPresentation* = WidthInfo(0x000A)
  wiOddRegionalIndicatorZwjPresentation* = WidthInfo(0x000B)
  wiTagEndZwjEmojiPresentation* = WidthInfo(0x0010)
  wiTagD1EndZwjEmojiPresentation* = WidthInfo(0x0011)
  wiTagD2EndZwjEmojiPresentation* = WidthInfo(0x0012)
  wiTagD3EndZwjEmojiPresentation* = WidthInfo(0x0013)
  wiTagA1EndZwjEmojiPresentation* = WidthInfo(0x0019)
  wiTagA2EndZwjEmojiPresentation* = WidthInfo(0x001A)
  wiTagA3EndZwjEmojiPresentation* = WidthInfo(0x001B)
  wiTagA4EndZwjEmojiPresentation* = WidthInfo(0x001C)
  wiTagA5EndZwjEmojiPresentation* = WidthInfo(0x001D)
  wiTagA6EndZwjEmojiPresentation* = WidthInfo(0x001E)
  wiKiratRaiVowelSignE* = WidthInfo(0x0020)
  wiKiratRaiVowelSignAi* = WidthInfo(0x0021)
  wiVariationSelector1_2_3* = WidthInfo(0x0200)
  wiVariationSelector15* = WidthInfo(0x4000)
  wiVariationSelector16* = WidthInfo(0x8000)
  wiJoiningGroupAlef* = WidthInfo(0x30FF)
  wiCombiningLongSolidusOverlay* = WidthInfo(0x3CFF)
  wiSolidusOverlayAlef* = WidthInfo(0x38FF)
  wiHebrewLetterLamed* = WidthInfo(0x3800)
  wiZwjHebrewLetterLamed* = WidthInfo(0x3C00)
  wiBugineseLetterYa* = WidthInfo(0x3801)
  wiZwjBugineseLetterYa* = WidthInfo(0x3C01)
  wiBugineseVowelSignIZwjLetterYa* = WidthInfo(0x3C02)
  wiTifinaghConsonant* = WidthInfo(0x3803)
  wiZwjTifinaghConsonant* = WidthInfo(0x3C03)
  wiTifinaghJoinerConsonant* = WidthInfo(0x3C04)
  wiLisuToneLetterMyaNaJeu* = WidthInfo(0x3C05)
  wiOldTurkicLetterOrkhonI* = WidthInfo(0x3806)
  wiZwjOldTurkicLetterOrkhonI* = WidthInfo(0x3C06)
  wiKhmerCoengEligibleLetter* = WidthInfo(0x3C07)

const ligatureTransparentMask = 0x2000'u16

func `and`*(a, b: WidthInfo): WidthInfo =
  WidthInfo(uint16(a) and uint16(b))

func `or`*(a, b: WidthInfo): WidthInfo =
  WidthInfo(uint16(a) or uint16(b))

func `not`*(a: WidthInfo): WidthInfo =
  WidthInfo(not uint16(a))

func `==`*(a, b: WidthInfo): bool =
  uint16(a) == uint16(b)

func isLigatureTransparent(w: WidthInfo): bool =
  (uint16(w) and 0x0800'u16) == 0x0800'u16

func setZwjBit(w: WidthInfo): WidthInfo =
  WidthInfo(uint16(w) or 0x0400'u16)

func isEmojiPresentation(w: WidthInfo): bool =
  (uint16(w) and 0x8000'u16) == 0x8000'u16

func setEmojiPresentation(w: WidthInfo): WidthInfo =
  if (uint16(w) and ligatureTransparentMask) == ligatureTransparentMask or
      (uint16(w) and 0x9000'u16) == 0x1000'u16:
    WidthInfo((uint16(w) and (not 0x4000'u16) and (not 0x0200'u16)) or
        0x8000'u16)
  else:
    wiVariationSelector16

func unsetEmojiPresentation(w: WidthInfo): WidthInfo =
  if (uint16(w) and ligatureTransparentMask) == ligatureTransparentMask:
    WidthInfo(uint16(w) and (not 0x8000'u16))
  else:
    wiDefault

func isTextPresentation(w: WidthInfo): bool =
  (uint16(w) and 0x4000'u16) == 0x4000'u16

func setTextPresentation(w: WidthInfo): WidthInfo =
  if (uint16(w) and ligatureTransparentMask) == ligatureTransparentMask:
    WidthInfo((uint16(w) and (not 0x8000'u16) and (not 0x0200'u16)) or
        0x4000'u16)
  else:
    wiVariationSelector15

func unsetTextPresentation(w: WidthInfo): WidthInfo =
  WidthInfo(uint16(w) and (not 0x4000'u16))

func isVs1_2_3(w: WidthInfo): bool =
  (uint16(w) and 0x0200'u16) == 0x0200'u16

func setVs1_2_3(w: WidthInfo): WidthInfo =
  if (uint16(w) and ligatureTransparentMask) == ligatureTransparentMask:
    WidthInfo((uint16(w) and (not 0x8000'u16) and (not 0x4000'u16)) or
        0x0200'u16)
  else:
    wiVariationSelector1_2_3

func unsetVs1_2_3(w: WidthInfo): WidthInfo =
  WidthInfo(uint16(w) and (not 0x0200'u16))

# ---------------------------------------------------------------------------
# Table lookups (crate src/gen/lookup.rs)
# ---------------------------------------------------------------------------

func lookupWidth*(c: Rune): (int, WidthInfo) =
  ## The non-CJK multi-level table lookup with the crate's width-3
  ## special cases.
  let cp = int32(c)
  let t1 = int(widthRoot[int(cp shr 13)])
  let t2 = int(widthMiddle[t1][int(cp shr 7) and 0x3F])
  let packedByte = widthLeaves[t2][int(cp shr 2) and 0x1F]
  let w = int((packedByte shr (2 * int(cp and 3))) and 3)
  if w < 3:
    result = (w, wiDefault)
  elif cp == 0x0A:
    result = (1, wiLineFeed)
  elif cp == 0x5DC:
    result = (1, wiHebrewLetterLamed)
  elif cp >= 0x622 and cp <= 0x882:
    result = (1, wiJoiningGroupAlef)
  elif cp >= 0x1780 and cp <= 0x17AF:
    result = (1, wiKhmerCoengEligibleLetter)
  elif cp == 0x17D8:
    result = (3, wiDefault)
  elif cp == 0x1A10:
    result = (1, wiBugineseLetterYa)
  elif cp >= 0x2D31 and cp <= 0x2D6F:
    result = (1, wiTifinaghConsonant)
  elif cp >= 0xA4FC and cp <= 0xA4FD:
    result = (1, wiLisuToneLetterMyaNaJeu)
  elif cp == 0xFE01:
    result = (0, wiVariationSelector1_2_3)
  elif cp == 0xFE0E:
    result = (0, wiVariationSelector15)
  elif cp == 0xFE0F:
    result = (0, wiVariationSelector16)
  elif cp == 0x10C03:
    result = (1, wiOldTurkicLetterOrkhonI)
  elif cp == 0x16D67:
    result = (1, wiKiratRaiVowelSignE)
  elif cp == 0x16D68:
    result = (1, wiKiratRaiVowelSignAi)
  elif cp >= 0x1F1E6 and cp <= 0x1F1FF:
    result = (1, wiRegionalIndicator)
  elif cp >= 0x1F3FB and cp <= 0x1F3FF:
    result = (2, wiEmojiModifier)
  else:
    result = (2, wiEmojiPresentation)

func lookupWidthCjk*(c: Rune): (int, WidthInfo) =
  ## The CJK multi-level table lookup with the crate's special cases.
  let cp = int32(c)
  let t1 = int(widthRootCjk[int(cp shr 13)])
  let t2 = int(widthMiddle[t1][int(cp shr 7) and 0x3F])
  let packedByte = widthLeaves[t2][int(cp shr 2) and 0x1F]
  let w = int((packedByte shr (2 * int(cp and 3))) and 3)
  if w < 3:
    result = (w, wiDefault)
  elif cp == 0x0A:
    result = (1, wiLineFeed)
  elif cp == 0x338:
    result = (0, wiCombiningLongSolidusOverlay)
  elif cp == 0x5DC:
    result = (1, wiHebrewLetterLamed)
  elif cp >= 0x622 and cp <= 0x882:
    result = (1, wiJoiningGroupAlef)
  elif cp >= 0x1780 and cp <= 0x17AF:
    result = (1, wiKhmerCoengEligibleLetter)
  elif cp == 0x17D8:
    result = (3, wiDefault)
  elif cp == 0x1A10:
    result = (1, wiBugineseLetterYa)
  elif cp >= 0x2D31 and cp <= 0x2D6F:
    result = (1, wiTifinaghConsonant)
  elif cp >= 0xA4FC and cp <= 0xA4FD:
    result = (1, wiLisuToneLetterMyaNaJeu)
  elif cp >= 0xFE00 and cp <= 0xFE02:
    result = (0, wiVariationSelector1_2_3)
  elif cp == 0xFE0F:
    result = (0, wiVariationSelector16)
  elif cp == 0x10C03:
    result = (1, wiOldTurkicLetterOrkhonI)
  elif cp == 0x16D67:
    result = (1, wiKiratRaiVowelSignE)
  elif cp == 0x16D68:
    result = (1, wiKiratRaiVowelSignAi)
  elif cp >= 0x1F1E6 and cp <= 0x1F1FF:
    result = (1, wiRegionalIndicator)
  elif cp >= 0x1F3FB and cp <= 0x1F3FF:
    result = (2, wiEmojiModifier)
  else:
    result = (2, wiEmojiPresentation)

func lookupWidthGeneric*(c: Rune; isCjk: bool): (int, WidthInfo) =
  if isCjk:
    result = lookupWidthCjk(c)
  else:
    result = lookupWidth(c)

# ---------------------------------------------------------------------------
# Character properties (crate src/props.rs, src/gen/props.rs)
# ---------------------------------------------------------------------------

func isJoiningGroupLam*(c: Rune): bool =
  let cp = int32(c)
  result = cp == 0x644 or (cp >= 0x6B5 and cp <= 0x6B8) or cp == 0x76A or
      cp == 0x8A6 or cp == 0x8C7

func isLigatureTransparent*(c: Rune): bool =
  let cp = int32(c)
  result = cp == 0x34F or (cp >= 0x17B4 and cp <= 0x17B5) or
      (cp >= 0x180B and cp <= 0x180D) or cp == 0x180F or cp == 0x200D or
      (cp >= 0xFE00 and cp <= 0xFE0F) or (cp >= 0xE0100 and cp <= 0xE01EF)

func startsEmojiPresentationSeq*(c: Rune): bool =
  let cp = int32(c)
  var idx = -1
  let top = int(cp shr 10)
  if top == 0x0:
    idx = 0
  elif top == 0x8:
    idx = 1
  elif top == 0x9:
    idx = 2
  elif top == 0xA:
    idx = 3
  elif top == 0xC:
    idx = 4
  elif top == 0x7C:
    idx = 5
  elif top == 0x7D:
    idx = 6
  else:
    return false
  let leafByte = emojiPresentationLeaves[idx][int(cp shr 3) and 0x7F]
  result = ((leafByte shr int(cp and 7)) and 1) == 1

func inTriRanges(ranges: openArray[tuple[top: uint16, lo, hi: uint8]];
    top, bottom: int32): bool =
  result = false
  for i in 0 ..< len(ranges):
    if int(ranges[i].top) == int(top) and int(bottom) >= int(ranges[i].lo) and
        int(bottom) <= int(ranges[i].hi):
      return true

func startsNonIdeographicTextPresentationSeq*(c: Rune): bool =
  let cp = int32(c)
  result = inTriRanges(textPresentationRanges, cp shr 8, cp and 0xFF)

func isEmojiModifierBase*(c: Rune): bool =
  let cp = int32(c)
  result = inTriRanges(emojiModifierRanges, cp shr 8, cp and 0xFF)

func isTransparentZeroWidth*(c: Rune): bool =
  if lookupWidth(c)[0] != 0:
    return false
  let cp = int32(c)
  for i in 0 ..< len(nonTransparentZeroWidths):
    if cp >= int32(nonTransparentZeroWidths[i].lo) and
        cp <= int32(nonTransparentZeroWidths[i].hi):
      return false
  result = true

func isSolidusTransparent*(c: Rune): bool =
  if isLigatureTransparent(c):
    return true
  let cp = int32(c)
  for i in 0 ..< len(solidusTransparent):
    if cp >= int32(solidusTransparent[i].lo) and
        cp <= int32(solidusTransparent[i].hi):
      return true
  result = false

# ---------------------------------------------------------------------------
# The width state machine (crate src/lookup.rs, width_in_generic)
# ---------------------------------------------------------------------------

func widthInGeneric*(c: Rune; isCjk: bool; nextIn: WidthInfo): (int, WidthInfo) =
  ## Port of the crate's `width_in_generic`: the width contribution of
  ## `c` given the info carried over from the characters to its right
  ## (`nextIn`), and the info to carry to the character to its left.
  var nextInfo = nextIn
  let cp = int32(c)

  if isEmojiPresentation(nextInfo):
    if startsEmojiPresentationSeq(c):
      var w = 2
      if nextInfo == wiVs16ZwjEmojiPresentation or
          (nextInfo == wiVs16KeycapZwjEmojiPresentation and
              ((cp >= 0x30 and cp <= 0x39) or cp == 0x23 or cp == 0x2A)):
        w = 0
      return (w, wiEmojiPresentation)
    else:
      nextInfo = unsetEmojiPresentation(nextInfo)

  if isCjk and (nextInfo == wiCombiningLongSolidusOverlay or
      nextInfo == wiSolidusOverlayAlef) and
      (cp == 0x3C or cp == 0x3D or cp == 0x3E):
    return (2, wiDefault)

  if cp <= 0xA0:
    if cp == 0x0A:
      return (1, wiLineFeed)
    elif cp == 0x0D and nextInfo == wiLineFeed:
      return (0, wiDefault)
    else:
      return (1, wiDefault)

  if nextInfo != wiDefault:
    if cp == 0xFE0F:
      return (0, setEmojiPresentation(nextInfo))

    if isCjk:
      if cp == 0xFE00 or cp == 0xFE02:
        return (0, setVs1_2_3(nextInfo))
    else:
      if cp == 0xFE01:
        return (0, setVs1_2_3(nextInfo))
      if cp == 0xFE0E:
        return (0, setTextPresentation(nextInfo))
      if isTextPresentation(nextInfo):
        if startsNonIdeographicTextPresentationSeq(c):
          return (1, wiDefault)
        else:
          nextInfo = unsetTextPresentation(nextInfo)

    if isVs1_2_3(nextInfo):
      if cp == 0x2018 or cp == 0x2019 or cp == 0x201C or cp == 0x201D:
        if isCjk:
          return (1, wiDefault)
        else:
          return (2, wiDefault)
      else:
        nextInfo = unsetVs1_2_3(nextInfo)

    if isLigatureTransparent(nextInfo):
      if cp == 0x200D:
        return (0, setZwjBit(nextInfo))
      elif isLigatureTransparent(c):
        return (0, nextInfo)

    # the crate's match on (next_info, c), in source order:
    if isCjk and nextInfo == wiCombiningLongSolidusOverlay and
        isSolidusTransparent(c):
      return (lookupWidthGeneric(c, isCjk)[0], wiCombiningLongSolidusOverlay)

    if nextInfo == wiJoiningGroupAlef and cp == 0x338 and isCjk:
      return (0, wiSolidusOverlayAlef)
    if nextInfo == wiJoiningGroupAlef and isJoiningGroupLam(c):
      return (0, wiDefault)
    if isCjk and nextInfo == wiSolidusOverlayAlef and isJoiningGroupLam(c):
      return (0, wiDefault)
    if nextInfo == wiJoiningGroupAlef and isTransparentZeroWidth(c):
      return (0, wiJoiningGroupAlef)

    # Hebrew Alef-ZWJ-Lamed ligature
    if nextInfo == wiZwjHebrewLetterLamed and cp == 0x5D0:
      return (0, wiDefault)

    # Khmer coeng signs
    if nextInfo == wiKhmerCoengEligibleLetter and cp == 0x17D2:
      return (-1, wiDefault)

    # Buginese <a, -i> ZWJ ya ligature
    if nextInfo == wiZwjBugineseLetterYa and cp == 0x1A17:
      return (0, wiBugineseVowelSignIZwjLetterYa)
    if nextInfo == wiBugineseVowelSignIZwjLetterYa and cp == 0x1A15:
      return (0, wiDefault)

    # Tifinagh bi-consonants
    if (nextInfo == wiTifinaghConsonant or nextInfo == wiZwjTifinaghConsonant) and
        cp == 0x2D7F:
      return (1, wiTifinaghJoinerConsonant)
    if nextInfo == wiZwjTifinaghConsonant and
        ((cp >= 0x2D31 and cp <= 0x2D65) or cp == 0x2D6F):
      return (0, wiDefault)
    if nextInfo == wiTifinaghJoinerConsonant and
        ((cp >= 0x2D31 and cp <= 0x2D65) or cp == 0x2D6F):
      return (-1, wiDefault)

    # Lisu tone letter combinations
    if nextInfo == wiLisuToneLetterMyaNaJeu and cp >= 0xA4F8 and cp <= 0xA4FB:
      return (0, wiDefault)

    # Old Turkic ligature
    if nextInfo == wiZwjOldTurkicLetterOrkhonI and cp == 0x10C32:
      return (0, wiDefault)

    # Emoji modifier
    if nextInfo == wiEmojiModifier and isEmojiModifierBase(c):
      return (0, wiEmojiPresentation)

    # Regional indicator
    if (nextInfo == wiRegionalIndicator or
        nextInfo == wiSeveralRegionalIndicator) and
        cp >= 0x1F1E6 and cp <= 0x1F1FF:
      return (1, wiSeveralRegionalIndicator)

    # ZWJ emoji
    if (nextInfo == wiEmojiPresentation or nextInfo == wiSeveralRegionalIndicator or
        nextInfo == wiEvenRegionalIndicatorZwjPresentation or
        nextInfo == wiOddRegionalIndicatorZwjPresentation or
        nextInfo == wiEmojiModifier) and cp == 0x200D:
      return (0, wiZwjEmojiPresentation)
    if nextInfo == wiZwjEmojiPresentation and cp == 0x20E3:
      return (0, wiKeycapZwjEmojiPresentation)
    if nextInfo == wiZwjEmojiPresentation and cp >= 0x1F1E6 and cp <= 0x1F1FF:
      return (1, wiRegionalIndicatorZwjPresentation)
    if (nextInfo == wiRegionalIndicatorZwjPresentation or
        nextInfo == wiOddRegionalIndicatorZwjPresentation) and
        cp >= 0x1F1E6 and cp <= 0x1F1FF:
      return (-1, wiEvenRegionalIndicatorZwjPresentation)
    if nextInfo == wiEvenRegionalIndicatorZwjPresentation and
        cp >= 0x1F1E6 and cp <= 0x1F1FF:
      return (3, wiOddRegionalIndicatorZwjPresentation)
    if nextInfo == wiZwjEmojiPresentation and cp >= 0x1F3FB and cp <= 0x1F3FF:
      return (0, wiEmojiModifier)

    # Tag sequences
    if nextInfo == wiZwjEmojiPresentation and cp == 0xE007F:
      return (0, wiTagEndZwjEmojiPresentation)
    if nextInfo == wiTagEndZwjEmojiPresentation and
        cp >= 0xE0061 and cp <= 0xE007A:
      return (0, wiTagA1EndZwjEmojiPresentation)
    if nextInfo == wiTagA1EndZwjEmojiPresentation and
        cp >= 0xE0061 and cp <= 0xE007A:
      return (0, wiTagA2EndZwjEmojiPresentation)
    if nextInfo == wiTagA2EndZwjEmojiPresentation and
        cp >= 0xE0061 and cp <= 0xE007A:
      return (0, wiTagA3EndZwjEmojiPresentation)
    if nextInfo == wiTagA3EndZwjEmojiPresentation and
        cp >= 0xE0061 and cp <= 0xE007A:
      return (0, wiTagA4EndZwjEmojiPresentation)
    if nextInfo == wiTagA4EndZwjEmojiPresentation and
        cp >= 0xE0061 and cp <= 0xE007A:
      return (0, wiTagA5EndZwjEmojiPresentation)
    if nextInfo == wiTagA5EndZwjEmojiPresentation and
        cp >= 0xE0061 and cp <= 0xE007A:
      return (0, wiTagA6EndZwjEmojiPresentation)
    if (nextInfo == wiTagEndZwjEmojiPresentation or
        nextInfo == wiTagA1EndZwjEmojiPresentation or
        nextInfo == wiTagA2EndZwjEmojiPresentation or
        nextInfo == wiTagA3EndZwjEmojiPresentation or
        nextInfo == wiTagA4EndZwjEmojiPresentation) and
        cp >= 0xE0030 and cp <= 0xE0039:
      return (0, wiTagD1EndZwjEmojiPresentation)
    if nextInfo == wiTagD1EndZwjEmojiPresentation and
        cp >= 0xE0030 and cp <= 0xE0039:
      return (0, wiTagD2EndZwjEmojiPresentation)
    if nextInfo == wiTagD2EndZwjEmojiPresentation and
        cp >= 0xE0030 and cp <= 0xE0039:
      return (0, wiTagD3EndZwjEmojiPresentation)
    if (nextInfo == wiTagA3EndZwjEmojiPresentation or
        nextInfo == wiTagA4EndZwjEmojiPresentation or
        nextInfo == wiTagA5EndZwjEmojiPresentation or
        nextInfo == wiTagA6EndZwjEmojiPresentation or
        nextInfo == wiTagD3EndZwjEmojiPresentation) and cp == 0x1F3F4:
      return (0, wiEmojiPresentation)

    if nextInfo == wiZwjEmojiPresentation and
        lookupWidthGeneric(c, isCjk)[1] == wiEmojiPresentation:
      return (0, wiEmojiPresentation)

    # Kirat Rai
    if nextInfo == wiKiratRaiVowelSignE and cp == 0x16D63:
      return (0, wiDefault)
    if nextInfo == wiKiratRaiVowelSignE and cp == 0x16D67:
      return (0, wiKiratRaiVowelSignAi)
    if nextInfo == wiKiratRaiVowelSignE and cp == 0x16D68:
      return (1, wiKiratRaiVowelSignE)
    if nextInfo == wiKiratRaiVowelSignE and cp == 0x16D69:
      return (0, wiDefault)
    if nextInfo == wiKiratRaiVowelSignAi and cp == 0x16D63:
      return (0, wiDefault)

  let ret = lookupWidthGeneric(c, isCjk)
  result = (ret[0], ret[1])

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func charWidth*(c: Rune): int =
  ## Port of `UnicodeWidthChar::width` (non-CJK): the column width of a
  ## single code point, or -1 for control characters (the crate returns
  ## `None`; in a string context they are width 1 instead).
  let cp = int32(c)
  if cp < 0x7F:
    if cp >= 0x20:
      result = 1
    else:
      result = -1
  elif cp >= 0xA0:
    result = lookupWidth(c)[0]
  else:
    result = -1

func charWidthCjk*(c: Rune): int =
  ## Port of `UnicodeWidthChar::width_cjk`: like `charWidth`, with the
  ## Ambiguous category treated as wide.
  let cp = int32(c)
  if cp < 0x7F:
    if cp >= 0x20:
      result = 1
    else:
      result = -1
  elif cp >= 0xA0:
    result = lookupWidthCjk(c)[0]
  else:
    result = -1

func strWidth*(s: string): int =
  ## Port of `UnicodeWidthStr::width` (non-CJK): the displayed width of
  ## `s`, sequences included (computed by folding from the right, like
  ## the crate's `rfold`).
  let rs = toRunes(s)
  var sum = 0
  var nextInfo = wiDefault
  var i = rs.len - 1
  while i >= 0:
    let r = widthInGeneric(rs[i], false, nextInfo)
    sum += r[0]
    nextInfo = r[1]
    dec i
  result = sum

func strWidthCjk*(s: string): int =
  ## Port of `UnicodeWidthStr::width_cjk`.
  let rs = toRunes(s)
  var sum = 0
  var nextInfo = wiDefault
  var i = rs.len - 1
  while i >= 0:
    let r = widthInGeneric(rs[i], true, nextInfo)
    sum += r[0]
    nextInfo = r[1]
    dec i
  result = sum

func widthOf*(s: string): int =
  ## Alias of `strWidth`.
  result = strWidth(s)

func widthOfCjk*(s: string): int =
  ## Alias of `strWidthCjk`.
  result = strWidthCjk(s)

func widthOfRune*(c: Rune): int =
  ## Alias of `charWidth`.
  result = charWidth(c)

func widthOfRuneCjk*(c: Rune): int =
  ## Alias of `charWidthCjk`.
  result = charWidthCjk(c)
