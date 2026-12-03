"""GENERATED FILE - do not edit by hand.

Fuzzy goldens (tests/goldens/bubbles/list, sahilm/fuzzy v0.1.3, D16).
Regenerate with `python3 -I tools/bubbles/gen_fuzzy_data.py`."""

from std.collections import List


def fuzzy_targets() -> List[String]:
    var o = List[String]()
    o.append("Apple")
    o.append("Apricot")
    o.append("Avocado")
    o.append("Banana")
    o.append("Blackberry")
    o.append("Blueberry")
    o.append("Cherry")
    o.append("Clementine")
    o.append("Coconut")
    o.append("Cranberry")
    o.append("Date")
    o.append("Dragonfruit")
    o.append("Elderberry")
    o.append("Fig")
    o.append("Grape")
    o.append("Grapefruit")
    o.append("Guava")
    o.append("Kiwi")
    o.append("Lemon")
    o.append("Lime")
    o.append("Lychee")
    o.append("Mango")
    o.append("Melon")
    o.append("Nectarine")
    o.append("Papaya")
    return o^


def fuzzy_cases() -> List[String]:
    var o = List[String]()
    o.append("a")
    o.append("0:0;1:0;2:0;10:1;21:1;3:1;24:1;14:2;16:2;9:2;4:2;15:2;11:2;23:4")
    o.append("0:0;1:0;2:0;3:1;4:2;9:2;10:1;11:2;14:2;15:2;16:2;21:1;23:4;24:1")
    o.append("ap")
    o.append("0:0,1;1:0,1;24:1,2;14:2,3;15:2,3")
    o.append("0:0,1;1:0,1;14:2,3;15:2,3;24:1,2")
    o.append("an")
    o.append("21:1,2;3:1,2;9:2,3;11:2,5;23:4,7")
    o.append("3:1,2;9:2,3;11:2,5;21:1,2;23:4,7")
    o.append("berry")
    o.append("9:4,5,6,7,8;12:5,6,7,8,9;4:0,6,7,8,9;5:0,3,6,7,8")
    o.append("4:0,6,7,8,9;5:0,3,6,7,8;9:4,5,6,7,8;12:5,6,7,8,9")
    o.append("ry")
    o.append("9:1,8;6:3,5;5:6,8;4:7,9;12:4,9")
    o.append("4:7,9;5:6,8;6:3,5;9:1,8;12:4,9")
    o.append("xyz")
    o.append("")
    o.append("")
    o.append("Gr")
    o.append("14:0,1;15:0,1;11:3,7")
    o.append("11:3,7;14:0,1;15:0,1")
    o.append("ee")
    o.append("12:0,3;23:1,8;20:4,5;7:2,4;5:3,5")
    o.append("5:3,5;7:2,4;12:0,3;20:4,5;23:1,8")
    return o^
