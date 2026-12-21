"""tui.bubbles.fuzzy: port of sahilm/fuzzy v0.1.3 `Find`/`FindNoSort`
(spec 03 CMP-LST-017).

Matching is case-insensitive; bonuses: first character 10, camelCase 20,
after a separator 20, adjacent matches 5 doubling per consecutive run;
penalties: -5 per unmatched leading character capped at -15 and -1 per other
unmatched byte. Matched indexes are byte offsets of the best-scoring
candidates; only strings matching the whole pattern are returned.
"""

from std.collections import List

from tui.gocompat import utf8_decode, utf8_seq_len

comptime FIRST_CHAR_MATCH_BONUS = 10
comptime MATCH_FOLLOWING_SEPARATOR_BONUS = 20
comptime CAMEL_CASE_MATCH_BONUS = 20
comptime ADJACENT_MATCH_BONUS = 5
comptime UNMATCHED_LEADING_CHAR_PENALTY = -5
comptime MAX_UNMATCHED_LEADING_CHAR_PENALTY = -15


struct Match(Copyable, Movable):
    var str: String
    var index: Int
    var matched_indexes: List[Int]
    var score: Int

    def __init__(out self, str: String, index: Int):
        self.str = str
        self.index = index
        self.matched_indexes = List[Int]()
        self.score = 0


def _runes(s: String) -> List[Int]:
    """Code points as ints (invalid bytes become U+FFFD, width 1)."""
    var out = List[Int]()
    var i = 0
    var n = s.byte_length()
    while i < n:
        var w = utf8_seq_len(s, i)
        if w == 0:
            out.append(0xFFFD)
            i += 1
        else:
            out.append(utf8_decode(s, i))
            i += w
    return out^


def _is_lower(r: Int) -> Bool:
    return (r >= 0x61 and r <= 0x7A) or (r >= 0xDF and r <= 0xFF and r != 0xF7)


def _is_upper(r: Int) -> Bool:
    return (r >= 0x41 and r <= 0x5A) or (r >= 0xC0 and r <= 0xDE and r != 0xD7)


def _fold(r: Int) -> Int:
    if r >= 0x41 and r <= 0x5A:
        return r + 32
    if r >= 0xC0 and r <= 0xDE and r != 0xD7:
        return r + 32
    return r


def _equal_fold(a: Int, b: Int) -> Bool:
    if a == b:
        return True
    return _fold(a) == _fold(b)


def _is_separator(r: Int) -> Bool:
    return (
        r == 0x2F  # /
        or r == 0x2D  # -
        or r == 0x5F  # _
        or r == 0x20  # space
        or r == 0x2E  # .
        or r == 0x5C  # \\
    )


def _adjacent_bonus(i: Int, last_match: Int, current: Int) -> Int:
    if last_match == i:
        return current * 2 + ADJACENT_MATCH_BONUS
    return 0


def find_no_sort(pattern: String, data: List[String]) -> List[Match]:
    var out = List[Match]()
    if pattern.byte_length() == 0:
        return out^
    var prunes = _runes(pattern)
    for i in range(len(data)):
        var s = data[i]
        var m = Match(s, i)
        var pattern_index = 0
        var best_score = -1
        var matched_index = -1
        var curr_adj = 0
        var last = 0
        var last_index = 0
        var j = 0
        var n = s.byte_length()
        var cand_size: Int
        while j < n and pattern_index < len(prunes):
            var w = utf8_seq_len(s, j)
            var candidate = 0xFFFD
            cand_size = 1
            if w > 0:
                candidate = utf8_decode(s, j)
                cand_size = w
            if candidate == 0:
                break
            if _equal_fold(candidate, prunes[pattern_index]):
                var score = 0
                if j == 0:
                    score += FIRST_CHAR_MATCH_BONUS
                if _is_lower(last) and _is_upper(candidate):
                    score += CAMEL_CASE_MATCH_BONUS
                if j != 0 and _is_separator(last):
                    score += MATCH_FOLLOWING_SEPARATOR_BONUS
                if len(m.matched_indexes) > 0:
                    var last_match = m.matched_indexes[len(m.matched_indexes) - 1]
                    var bonus = _adjacent_bonus(last_index, last_match, curr_adj)
                    score += bonus
                    curr_adj += bonus
                if score > best_score:
                    best_score = score
                    matched_index = j
            var nextp = 0
            if pattern_index < len(prunes) - 1:
                nextp = prunes[pattern_index + 1]
            var nextc = 0
            if j + cand_size < n:
                var nw = utf8_seq_len(s, j + cand_size)
                nextc = 0xFFFD
                if nw > 0:
                    nextc = utf8_decode(s, j + cand_size)
            if _equal_fold(nextp, nextc) or nextc == 0:
                if matched_index > -1:
                    if len(m.matched_indexes) == 0:
                        var penalty = matched_index * UNMATCHED_LEADING_CHAR_PENALTY
                        if penalty < MAX_UNMATCHED_LEADING_CHAR_PENALTY:
                            penalty = MAX_UNMATCHED_LEADING_CHAR_PENALTY
                        best_score += penalty
                    m.score += best_score
                    m.matched_indexes.append(matched_index)
                    best_score = -1
                    pattern_index += 1
            last_index = j
            last = candidate
            j += cand_size
        m.score += len(m.matched_indexes) - n
        if len(m.matched_indexes) == len(prunes):
            out.append(m^)
    return out^


def find(pattern: String, data: List[String]) -> List[Match]:
    """Stable sort by descending score."""
    var ms = find_no_sort(pattern, data)
    for i in range(1, len(ms)):
        var j = i
        while j > 0 and ms[j].score > ms[j - 1].score:
            var tmp = ms[j].copy()
            ms[j] = ms[j - 1].copy()
            ms[j - 1] = tmp^
            j -= 1
    return ms^
