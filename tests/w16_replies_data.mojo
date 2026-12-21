"""GENERATED FILE — do not edit by hand.

Goldens for the W1.6 tests (task W1.6, 00 §4.9), converted from the
ultraviolet golden JSON checked in under tests/goldens/ultraviolet/
(decode/replies.json cases 18..95, decode/win32_input.json, the colour
rows of events/event_methods.json, scan/split_reads.json cases 4, 6, 7
and 23; see tests/goldens/README.md for provenance). Regenerate with
`python3 tools/goldens/gen_w16_data.py`.

Events are compared as canonical strings rendered by describe_event in
tests/test_w16_replies.mojo; the generator renders the same shape from
the golden JSON. Upstream panics (the >32-param CSI scanner crash, nil
colour String()/IsDark()) are recorded as scan_panic/scan_expired_panic
flags and fixed colour expectations, never as expected behaviour.
"""

from std.collections import List


struct W16Step(Copyable, Movable):
    var n: Int
    var events: List[String]

    def __init__(out self, n: Int, var events: List[String]):
        self.n = n
        self.events = events^


struct W16Case(Copyable, Movable):
    var idx: Int
    var input_hex: String
    var steps: List[W16Step]
    var scan_deferred: Bool
    var scan_n: Int
    var scan_events: List[String]
    var scan_panic: Bool
    var scan_has_expired: Bool
    var scan_expired_n: Int
    var scan_expired_events: List[String]
    var scan_expired_panic: Bool

    def __init__(
        out self,
        idx: Int,
        var input_hex: String,
        var steps: List[W16Step],
        scan_deferred: Bool = False,
        scan_n: Int = 0,
        var scan_events: List[String] = List[String](),
        scan_panic: Bool = False,
        scan_has_expired: Bool = False,
        scan_expired_n: Int = 0,
        var scan_expired_events: List[String] = List[String](),
        scan_expired_panic: Bool = False,
    ):
        self.idx = idx
        self.input_hex = input_hex
        self.steps = steps^
        self.scan_deferred = scan_deferred
        self.scan_n = scan_n
        self.scan_events = scan_events^
        self.scan_panic = scan_panic
        self.scan_has_expired = scan_has_expired
        self.scan_expired_n = scan_expired_n
        self.scan_expired_events = scan_expired_events^
        self.scan_expired_panic = scan_expired_panic


struct W16ColorCase(Copyable, ImplicitlyCopyable, Movable):
    var name: String
    var typ: Int
    var has_color: Bool
    var r: Int
    var g: Int
    var b: Int
    var a: Int
    var is_dark: Bool
    var str: String

    def __init__(
        out self,
        var name: String,
        typ: Int,
        has_color: Bool,
        r: Int,
        g: Int,
        b: Int,
        a: Int,
        is_dark: Bool,
        var str: String,
    ):
        self.name = name
        self.typ = typ
        self.has_color = has_color
        self.r = r
        self.g = g
        self.b = b
        self.a = a
        self.is_dark = is_dark
        self.str = str


struct W16ScanStep(Copyable, Movable):
    var op: Int
    var bytes_hex: String
    var n: Int
    var events: List[String]
    var buffered_hex: String
    var n_exceeded: Bool

    def __init__(
        out self,
        op: Int,
        bytes_hex: String,
        n: Int,
        var events: List[String],
        buffered_hex: String,
        n_exceeded: Bool = False,
    ):
        self.op = op
        self.bytes_hex = bytes_hex
        self.n = n
        self.events = events^
        self.buffered_hex = buffered_hex
        self.n_exceeded = n_exceeded


def hex_to_bytes(s: String) raises -> List[UInt8]:
    """Decode a hex string (odd/trailing garbage ignored)."""
    var buf = List[UInt8]()
    var prev = -1
    for b in s.bytes():
        var c = Int(b)
        var v = -1
        if c >= 48 and c <= 57:
            v = c - 48
        elif c >= 97 and c <= 102:
            v = c - 97 + 10
        elif c >= 65 and c <= 70:
            v = c - 65 + 10
        if v < 0:
            continue
        if prev < 0:
            prev = v
        else:
            buf.append(UInt8(prev * 16 + v))
            prev = -1
    return buf^


comptime W16_OP_FEED = 0
comptime W16_OP_TIMEOUT = 1
comptime W16_OP_EOF = 2


def w16_reply_cases() -> List[W16Case]:
    var cases = List[W16Case]()
    _ = cases.append(
        W16Case(
            idx=18,
            input_hex="1b5b3f36323b313b3463",
            steps=List[W16Step](
                [
                    W16Step(n=10, events=List[String](["DA1 params=[62,1,4]"])),
                ]
            ),
            scan_n=10,
            scan_events=List[String](["DA1 params=[62,1,4]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=19,
            input_hex="1b5b3f313b3263",
            steps=List[W16Step](
                [
                    W16Step(n=7, events=List[String](["DA1 params=[1,2]"])),
                ]
            ),
            scan_n=7,
            scan_events=List[String](["DA1 params=[1,2]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=20,
            input_hex="1b5b3f63",
            steps=List[W16Step](
                [
                    W16Step(n=4, events=List[String](["DA1 params=[0]"])),
                ]
            ),
            scan_n=4,
            scan_events=List[String](["DA1 params=[0]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=21,
            input_hex="1b5b3e313b343030303b3063",
            steps=List[W16Step](
                [
                    W16Step(n=12, events=List[String](["DA2 params=[1,4000,0]"])),
                ]
            ),
            scan_n=12,
            scan_events=List[String](["DA2 params=[1,4000,0]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=22,
            input_hex="1b5b3e303b3237363b3063",
            steps=List[W16Step](
                [
                    W16Step(n=11, events=List[String](["DA2 params=[0,276,0]"])),
                ]
            ),
            scan_n=11,
            scan_events=List[String](["DA2 params=[0,276,0]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=23,
            input_hex="1b5b3e63",
            steps=List[W16Step](
                [
                    W16Step(n=4, events=List[String](["DA2 params=[0]"])),
                ]
            ),
            scan_n=4,
            scan_events=List[String](["DA2 params=[0]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=24,
            input_hex="1b5b3f36343a313b3263",
            steps=List[W16Step](
                [
                    W16Step(n=10, events=List[String](["DA1 params=[0,1,2]"])),
                ]
            ),
            scan_n=10,
            scan_events=List[String](["DA1 params=[0,1,2]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=25,
            input_hex="1b50217c34333638373236641b5c",
            steps=List[W16Step](
                [
                    W16Step(n=14, events=List[String](['DA3 unit="Chrm"'])),
                ]
            ),
            scan_n=14,
            scan_events=List[String](['DA3 unit="Chrm"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=26,
            input_hex="1b50217c30303030303030301b5c",
            steps=List[W16Step](
                [
                    W16Step(n=14, events=List[String](["DA3 unit=hex:00000000"])),
                ]
            ),
            scan_n=14,
            scan_events=List[String](["DA3 unit=hex:00000000"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=27,
            input_hex="1b50217c7a7a1b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=8,
                        events=List[String](
                            ["Unknown kind=dcs bytes=hex:1b50217c7a7a1b5c"]
                        ),
                    ),
                ]
            ),
            scan_n=8,
            scan_events=List[String](["Unknown kind=dcs bytes=hex:1b50217c7a7a1b5c"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=28,
            input_hex="1b50217c1b5c",
            steps=List[W16Step](
                [
                    W16Step(n=6, events=List[String](['DA3 unit=""'])),
                ]
            ),
            scan_n=6,
            scan_events=List[String](['DA3 unit=""']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=29,
            input_hex="1b503e7c6b6974747928302e33362e31291b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=19,
                        events=List[String](['TerminalVersion name="kitty(0.36.1)"']),
                    ),
                ]
            ),
            scan_n=19,
            scan_events=List[String](['TerminalVersion name="kitty(0.36.1)"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=30,
            input_hex="1b503e7c585465726d28333930291b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16, events=List[String](['TerminalVersion name="XTerm(390)"'])
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](['TerminalVersion name="XTerm(390)"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=31,
            input_hex="1b503e7c1b5c",
            steps=List[W16Step](
                [
                    W16Step(n=6, events=List[String](['TerminalVersion name=""'])),
                ]
            ),
            scan_n=6,
            scan_events=List[String](['TerminalVersion name=""']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=32,
            input_hex="1b50312b723532343734321b5c",
            steps=List[W16Step](
                [
                    W16Step(n=13, events=List[String](['Capability content="RGB"'])),
                ]
            ),
            scan_n=13,
            scan_events=List[String](['Capability content="RGB"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=33,
            input_hex="1b50312b723532343734323d33311b5c",
            steps=List[W16Step](
                [
                    W16Step(n=16, events=List[String](['Capability content="RGB=1"'])),
                ]
            ),
            scan_n=16,
            scan_events=List[String](['Capability content="RGB=1"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=34,
            input_hex=(
                "1b50312b72353434653d373837343635373236643264366236393734373437391b5c"
            ),
            steps=List[W16Step](
                [
                    W16Step(
                        n=34,
                        events=List[String](['Capability content="TN=xterm-kitty"']),
                    ),
                ]
            ),
            scan_n=34,
            scan_events=List[String](['Capability content="TN=xterm-kitty"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=35,
            input_hex="1b50312b723532343734323d33313b353434653d36621b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=24, events=List[String](['Capability content="RGB=1;TN=k"'])
                    ),
                ]
            ),
            scan_n=24,
            scan_events=List[String](['Capability content="RGB=1;TN=k"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=36,
            input_hex="1b50302b723532343734321b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=13,
                        events=List[String](
                            ["Unknown kind=dcs bytes=hex:1b50302b723532343734321b5c"]
                        ),
                    ),
                ]
            ),
            scan_n=13,
            scan_events=List[String](
                ["Unknown kind=dcs bytes=hex:1b50302b723532343734321b5c"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=37,
            input_hex="1b50312b727a7a1b5c",
            steps=List[W16Step](
                [
                    W16Step(n=9, events=List[String](['Capability content=""'])),
                ]
            ),
            scan_n=9,
            scan_events=List[String](['Capability content=""']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=38,
            input_hex="1b5b3f323032363b312479",
            steps=List[W16Step](
                [
                    W16Step(
                        n=11,
                        events=List[String](
                            ["ModeReport mode=2026 value=1 private=true"]
                        ),
                    ),
                ]
            ),
            scan_n=11,
            scan_events=List[String](["ModeReport mode=2026 value=1 private=true"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=39,
            input_hex="1b5b3f323032363b322479",
            steps=List[W16Step](
                [
                    W16Step(
                        n=11,
                        events=List[String](
                            ["ModeReport mode=2026 value=2 private=true"]
                        ),
                    ),
                ]
            ),
            scan_n=11,
            scan_events=List[String](["ModeReport mode=2026 value=2 private=true"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=40,
            input_hex="1b5b3f323032373b302479",
            steps=List[W16Step](
                [
                    W16Step(
                        n=11,
                        events=List[String](
                            ["ModeReport mode=2027 value=0 private=true"]
                        ),
                    ),
                ]
            ),
            scan_n=11,
            scan_events=List[String](["ModeReport mode=2027 value=0 private=true"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=41,
            input_hex="1b5b3f323032373b332479",
            steps=List[W16Step](
                [
                    W16Step(
                        n=11,
                        events=List[String](
                            ["ModeReport mode=2027 value=3 private=true"]
                        ),
                    ),
                ]
            ),
            scan_n=11,
            scan_events=List[String](["ModeReport mode=2027 value=3 private=true"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=42,
            input_hex="1b5b3f323032373b342479",
            steps=List[W16Step](
                [
                    W16Step(
                        n=11,
                        events=List[String](
                            ["ModeReport mode=2027 value=4 private=true"]
                        ),
                    ),
                ]
            ),
            scan_n=11,
            scan_events=List[String](["ModeReport mode=2027 value=4 private=true"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=43,
            input_hex="1b5b343b312479",
            steps=List[W16Step](
                [
                    W16Step(
                        n=7,
                        events=List[String](
                            ["ModeReport mode=4 value=1 private=false"]
                        ),
                    ),
                ]
            ),
            scan_n=7,
            scan_events=List[String](["ModeReport mode=4 value=1 private=false"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=44,
            input_hex="1b5b3f313034392479",
            steps=List[W16Step](
                [
                    W16Step(
                        n=9,
                        events=List[String](
                            ["Unknown kind=csi bytes=hex:1b5b3f313034392479"]
                        ),
                    ),
                ]
            ),
            scan_n=9,
            scan_events=List[String](["Unknown kind=csi bytes=hex:1b5b3f313034392479"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=45,
            input_hex="1b5b323b322479",
            steps=List[W16Step](
                [
                    W16Step(
                        n=7,
                        events=List[String](
                            ["ModeReport mode=2 value=2 private=false"]
                        ),
                    ),
                ]
            ),
            scan_n=7,
            scan_events=List[String](["ModeReport mode=2 value=2 private=false"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=46,
            input_hex="1b5b343b3630303b38303074",
            steps=List[W16Step](
                [
                    W16Step(n=12, events=List[String](["PixelSize w=800 h=600"])),
                ]
            ),
            scan_n=12,
            scan_events=List[String](["PixelSize w=800 h=600"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=47,
            input_hex="1b5b363b31363b3874",
            steps=List[W16Step](
                [
                    W16Step(n=9, events=List[String](["CellSize w=8 h=16"])),
                ]
            ),
            scan_n=9,
            scan_events=List[String](["CellSize w=8 h=16"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=48,
            input_hex="1b5b383b32343b383074",
            steps=List[W16Step](
                [
                    W16Step(n=10, events=List[String](["WindowSize w=80 h=24"])),
                ]
            ),
            scan_n=10,
            scan_events=List[String](["WindowSize w=80 h=24"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=49,
            input_hex="1b5b34383b32343b38303b3630303b38303074",
            steps=List[W16Step](
                [
                    W16Step(
                        n=19,
                        events=List[String](
                            ["Multi[WindowSize w=80 h=24;PixelSize w=800 h=600]"]
                        ),
                    ),
                ]
            ),
            scan_n=19,
            scan_events=List[String](["WindowSize w=80 h=24", "PixelSize w=800 h=600"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=50,
            input_hex="1b5b34383b32343b383074",
            steps=List[W16Step](
                [
                    W16Step(n=11, events=List[String](["WindowOp op=48 args=[24,80]"])),
                ]
            ),
            scan_n=11,
            scan_events=List[String](["WindowOp op=48 args=[24,80]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=51,
            input_hex="1b5b3174",
            steps=List[W16Step](
                [
                    W16Step(n=4, events=List[String](["WindowOp op=1 args=[]"])),
                ]
            ),
            scan_n=4,
            scan_events=List[String](["WindowOp op=1 args=[]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=52,
            input_hex="1b5b32323b303b3074",
            steps=List[W16Step](
                [
                    W16Step(n=9, events=List[String](["WindowOp op=22 args=[0,0]"])),
                ]
            ),
            scan_n=9,
            scan_events=List[String](["WindowOp op=22 args=[0,0]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=53,
            input_hex="1b5b333b31303b323074",
            steps=List[W16Step](
                [
                    W16Step(n=10, events=List[String](["WindowOp op=3 args=[10,20]"])),
                ]
            ),
            scan_n=10,
            scan_events=List[String](["WindowOp op=3 args=[10,20]"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=54,
            input_hex="1b5b74",
            steps=List[W16Step](
                [
                    W16Step(
                        n=3, events=List[String](["Unknown kind=csi bytes=hex:1b5b74"])
                    ),
                ]
            ),
            scan_n=3,
            scan_events=List[String](["Unknown kind=csi bytes=hex:1b5b74"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=55,
            input_hex="1b5d31303b7267623a666666662f303030302f6666666607",
            steps=List[W16Step](
                [
                    W16Step(
                        n=24,
                        events=List[String](
                            ['ForegroundColor color=#ff00ffff dark=false str="#ff00ff"']
                        ),
                    ),
                ]
            ),
            scan_n=24,
            scan_events=List[String](
                ['ForegroundColor color=#ff00ffff dark=false str="#ff00ff"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=56,
            input_hex="1b5d31313b7267623a303030302f303030302f303030301b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=25,
                        events=List[String](
                            ['BackgroundColor color=#000000ff dark=true str="#000000"']
                        ),
                    ),
                ]
            ),
            scan_n=25,
            scan_events=List[String](
                ['BackgroundColor color=#000000ff dark=true str="#000000"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=57,
            input_hex="1b5d31313b7267623a66662f66662f666607",
            steps=List[W16Step](
                [
                    W16Step(
                        n=18,
                        events=List[String](
                            ['BackgroundColor color=#ffffffff dark=false str="#ffffff"']
                        ),
                    ),
                ]
            ),
            scan_n=18,
            scan_events=List[String](
                ['BackgroundColor color=#ffffffff dark=false str="#ffffff"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=58,
            input_hex="1b5d31323b2366663838303007",
            steps=List[W16Step](
                [
                    W16Step(
                        n=13,
                        events=List[String](
                            ['CursorColor color=#ff8800ff dark=false str="#ff8800"']
                        ),
                    ),
                ]
            ),
            scan_n=13,
            scan_events=List[String](
                ['CursorColor color=#ff8800ff dark=false str="#ff8800"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=59,
            input_hex="1b5d31313b2366383007",
            steps=List[W16Step](
                [
                    W16Step(
                        n=10,
                        events=List[String](
                            ['BackgroundColor color=#ff8800ff dark=false str="#ff8800"']
                        ),
                    ),
                ]
            ),
            scan_n=10,
            scan_events=List[String](
                ['BackgroundColor color=#ff8800ff dark=false str="#ff8800"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=60,
            input_hex="1b5d31313b726762613a666666662f303030302f303030302f3830303007",
            steps=List[W16Step](
                [
                    W16Step(
                        n=30,
                        events=List[String](
                            ['BackgroundColor color=#ff000080 dark=false str="#ff0000"']
                        ),
                    ),
                ]
            ),
            scan_n=30,
            scan_events=List[String](
                ['BackgroundColor color=#ff000080 dark=false str="#ff0000"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=61,
            input_hex="1b5d31313b7267623a312f322f3307",
            steps=List[W16Step](
                [
                    W16Step(
                        n=15,
                        events=List[String](
                            ['BackgroundColor color=#010203ff dark=true str="#010203"']
                        ),
                    ),
                ]
            ),
            scan_n=15,
            scan_events=List[String](
                ['BackgroundColor color=#010203ff dark=true str="#010203"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=62,
            input_hex="1b5d31313b6e6f7461636f6c6f7207",
            steps=List[W16Step](
                [
                    W16Step(
                        n=15,
                        events=List[String](
                            ['BackgroundColor color=none dark=true str=""']
                        ),
                    ),
                ]
            ),
            scan_n=15,
            scan_events=List[String](['BackgroundColor color=none dark=true str=""']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=63,
            input_hex="1b5d31313b07",
            steps=List[W16Step](
                [
                    W16Step(
                        n=6,
                        events=List[String](
                            ["Unknown kind=raw bytes=hex:1b5d31313b07"]
                        ),
                    ),
                ]
            ),
            scan_n=0,
            scan_events=List[String](),
            scan_panic=False,
            scan_has_expired=True,
            scan_expired_n=6,
            scan_expired_events=List[String](
                ["Unknown kind=raw bytes=hex:1b5d31313b07"]
            ),
            scan_expired_panic=False,
        )
    )
    _ = cases.append(
        W16Case(
            idx=64,
            input_hex="1b5d31313b7267623a383038302f383038302f3830383007",
            steps=List[W16Step](
                [
                    W16Step(
                        n=24,
                        events=List[String](
                            ['BackgroundColor color=#808080ff dark=false str="#808080"']
                        ),
                    ),
                ]
            ),
            scan_n=24,
            scan_events=List[String](
                ['BackgroundColor color=#808080ff dark=false str="#808080"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=65,
            input_hex="1b5d31313b7267623a376637662f376637662f3766376607",
            steps=List[W16Step](
                [
                    W16Step(
                        n=24,
                        events=List[String](
                            ['BackgroundColor color=#7f7f7fff dark=true str="#7f7f7f"']
                        ),
                    ),
                ]
            ),
            scan_n=24,
            scan_events=List[String](
                ['BackgroundColor color=#7f7f7fff dark=true str="#7f7f7f"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=66,
            input_hex="1b5d35323b633b61476b3d07",
            steps=List[W16Step](
                [
                    W16Step(
                        n=12, events=List[String](['Clipboard sel="c" content="hi"'])
                    ),
                ]
            ),
            scan_n=12,
            scan_events=List[String](['Clipboard sel="c" content="hi"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=67,
            input_hex="1b5d35323b703b614756736247383d1b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17, events=List[String](['Clipboard sel="p" content="hello"'])
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](['Clipboard sel="p" content="hello"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=68,
            input_hex="1b5d35321b5c",
            steps=List[W16Step](
                [
                    W16Step(n=6, events=List[String](['Clipboard sel="" content=""'])),
                ]
            ),
            scan_n=6,
            scan_events=List[String](['Clipboard sel="" content=""']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=69,
            input_hex="1b5d35323b633b211b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=10, events=List[String](['Clipboard sel="" content="!"'])
                    ),
                ]
            ),
            scan_n=10,
            scan_events=List[String](['Clipboard sel="" content="!"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=70,
            input_hex="1b5d35323b3b61476b3d07",
            steps=List[W16Step](
                [
                    W16Step(n=11, events=List[String](['Clipboard sel="" content=""'])),
                ]
            ),
            scan_n=11,
            scan_events=List[String](['Clipboard sel="" content=""']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=71,
            input_hex="1b5d35323b633b07",
            steps=List[W16Step](
                [
                    W16Step(n=8, events=List[String](['Clipboard sel="c" content=""'])),
                ]
            ),
            scan_n=8,
            scan_events=List[String](['Clipboard sel="c" content=""']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=72,
            input_hex="1b5d35323b73303b61476b3d07",
            steps=List[W16Step](
                [
                    W16Step(
                        n=13, events=List[String](['Clipboard sel="s" content="hi"'])
                    ),
                ]
            ),
            scan_n=13,
            scan_events=List[String](['Clipboard sel="s" content="hi"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=73,
            input_hex="1b5d373530313b3f07",
            steps=List[W16Step](
                [
                    W16Step(n=9, events=List[String](["ProgramStatusSupport"])),
                ]
            ),
            scan_n=9,
            scan_events=List[String](["ProgramStatusSupport"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=74,
            input_hex="1b5d373530313b3f666f6f3d3107",
            steps=List[W16Step](
                [
                    W16Step(n=14, events=List[String](["ProgramStatusSupport"])),
                ]
            ),
            scan_n=14,
            scan_events=List[String](["ProgramStatusSupport"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=75,
            input_hex="1b5d373530313b73746174653d69646c6507",
            steps=List[W16Step](
                [
                    W16Step(
                        n=18,
                        events=List[String](
                            [
                                "Unknown kind=osc"
                                " bytes=hex:1b5d373530313b73746174653d69646c6507"
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=18,
            scan_events=List[String](
                ["Unknown kind=osc bytes=hex:1b5d373530313b73746174653d69646c6507"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=76,
            input_hex="1b5d303b7469746c6507",
            steps=List[W16Step](
                [
                    W16Step(
                        n=10,
                        events=List[String](
                            ["Unknown kind=osc bytes=hex:1b5d303b7469746c6507"]
                        ),
                    ),
                ]
            ),
            scan_n=10,
            scan_events=List[String](
                ["Unknown kind=osc bytes=hex:1b5d303b7469746c6507"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=77,
            input_hex="1b5d313333373b666f6f1b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=12,
                        events=List[String](
                            ["Unknown kind=osc bytes=hex:1b5d313333373b666f6f1b5c"]
                        ),
                    ),
                ]
            ),
            scan_n=12,
            scan_events=List[String](
                ["Unknown kind=osc bytes=hex:1b5d313333373b666f6f1b5c"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=78,
            input_hex="1b5d31313b7267623a666666662f666666662f666666669c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=24,
                        events=List[String](
                            ['BackgroundColor color=#ffffffff dark=false str="#ffffff"']
                        ),
                    ),
                ]
            ),
            scan_n=24,
            scan_events=List[String](
                ['BackgroundColor color=#ffffffff dark=false str="#ffffff"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=79,
            input_hex="9d31313b7267623a302f302f3007",
            steps=List[W16Step](
                [
                    W16Step(
                        n=14,
                        events=List[String](
                            ['BackgroundColor color=#000000ff dark=true str="#000000"']
                        ),
                    ),
                ]
            ),
            scan_n=14,
            scan_events=List[String](
                ['BackgroundColor color=#000000ff dark=true str="#000000"']
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=80,
            input_hex="1b5d31313b72676218",
            steps=List[W16Step](
                [
                    W16Step(
                        n=9,
                        events=List[String](["Ignored bytes=hex:1b5d31313b72676218"]),
                    ),
                ]
            ),
            scan_n=9,
            scan_events=List[String](),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=81,
            input_hex="1b5d31313b7267621a",
            steps=List[W16Step](
                [
                    W16Step(
                        n=9,
                        events=List[String](["Ignored bytes=hex:1b5d31313b7267621a"]),
                    ),
                ]
            ),
            scan_n=9,
            scan_events=List[String](),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=82,
            input_hex="1b5d31313b7267621b78",
            steps=List[W16Step](
                [
                    W16Step(
                        n=9,
                        events=List[String](["Ignored bytes=hex:1b5d31313b7267621b"]),
                    ),
                    W16Step(
                        n=1,
                        events=List[String](
                            [
                                'KeyPress code=120 base=0 shifted=0 text="x" mod=0'
                                ' name="x" str="x" ks="x"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=10,
            scan_events=List[String](
                [
                    'KeyPress code=120 base=0 shifted=0 text="x" mod=0 name="x" str="x"'
                    ' ks="x"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=83,
            input_hex="1b5f47693d313b4f4b1b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=11,
                        events=List[String](
                            ['KittyGraphics options=[ID=1] payload="OK"']
                        ),
                    ),
                ]
            ),
            scan_n=11,
            scan_events=List[String](['KittyGraphics options=[ID=1] payload="OK"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=84,
            input_hex=(
                "1b5f47693d33312c703d373b454e4f454e543a66696c65206e6f7420666f756e641b5c"
            ),
            steps=List[W16Step](
                [
                    W16Step(
                        n=35,
                        events=List[String](
                            [
                                "KittyGraphics options=[ID=31,PlacementID=7]"
                                ' payload="ENOENT:file not found"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=35,
            scan_events=List[String](
                [
                    'KittyGraphics options=[ID=31,PlacementID=7] payload="ENOENT:file'
                    ' not found"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=85,
            input_hex="1b5f47613d713b1b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=9,
                        events=List[String](
                            ['KittyGraphics options=[Action=113] payload=""']
                        ),
                    ),
                ]
            ),
            scan_n=9,
            scan_events=List[String](['KittyGraphics options=[Action=113] payload=""']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=86,
            input_hex="1b5f5868656c6c6f1b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=10,
                        events=List[String](
                            ["Unknown kind=apc bytes=hex:1b5f5868656c6c6f1b5c"]
                        ),
                    ),
                ]
            ),
            scan_n=10,
            scan_events=List[String](
                ["Unknown kind=apc bytes=hex:1b5f5868656c6c6f1b5c"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=87,
            input_hex="9f47693d313b4f4b1b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=10,
                        events=List[String](
                            ['KittyGraphics options=[ID=1] payload="OK"']
                        ),
                    ),
                ]
            ),
            scan_n=10,
            scan_events=List[String](['KittyGraphics options=[ID=1] payload="OK"']),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=88,
            input_hex="1b5e707269766163791b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=11,
                        events=List[String](
                            ["Unknown kind=pm bytes=hex:1b5e707269766163791b5c"]
                        ),
                    ),
                ]
            ),
            scan_n=11,
            scan_events=List[String](
                ["Unknown kind=pm bytes=hex:1b5e707269766163791b5c"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=89,
            input_hex="1b58737472696e671b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=10,
                        events=List[String](
                            ["Unknown kind=sos bytes=hex:1b58737472696e671b5c"]
                        ),
                    ),
                ]
            ),
            scan_n=10,
            scan_events=List[String](
                ["Unknown kind=sos bytes=hex:1b58737472696e671b5c"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=90,
            input_hex="1b503f313b323a332b7a4142431b5c",
            steps=List[W16Step](
                [
                    W16Step(
                        n=15,
                        events=List[String](
                            [
                                "Unknown kind=dcs"
                                " bytes=hex:1b503f313b323a332b7a4142431b5c"
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=15,
            scan_events=List[String](
                ["Unknown kind=dcs bytes=hex:1b503f313b323a332b7a4142431b5c"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=91,
            input_hex="1b5b7a",
            steps=List[W16Step](
                [
                    W16Step(
                        n=3, events=List[String](["Unknown kind=csi bytes=hex:1b5b7a"])
                    ),
                ]
            ),
            scan_n=3,
            scan_events=List[String](["Unknown kind=csi bytes=hex:1b5b7a"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=92,
            input_hex="1b4f7a",
            steps=List[W16Step](
                [
                    W16Step(
                        n=3, events=List[String](["Unknown kind=ss3 bytes=hex:1b4f7a"])
                    ),
                ]
            ),
            scan_n=3,
            scan_events=List[String](["Unknown kind=ss3 bytes=hex:1b4f7a"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=93,
            input_hex="1b5b2d2d2d2d58",
            steps=List[W16Step](
                [
                    W16Step(
                        n=7,
                        events=List[String](
                            ["Unknown kind=csi bytes=hex:1b5b2d2d2d2d58"]
                        ),
                    ),
                ]
            ),
            scan_n=7,
            scan_events=List[String](["Unknown kind=csi bytes=hex:1b5b2d2d2d2d58"]),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=94,
            input_hex="1b5b3f313b323b333b343b353b363b373b383b393b31303b31313b31323b31333b31343b31353b31363b31373b31383b31393b32303b32313b32323b32333b32343b32353b32363b32373b32383b32393b33303b33313b33323b33333b333463",
            steps=List[W16Step](
                [
                    W16Step(
                        n=90,
                        events=List[String](
                            [
                                "Unknown kind=raw"
                                " bytes=hex:1b5b3f313b323b333b343b353b363b373b383b393b31303b31313b31323b31333b31343b31353b31363b31373b31383b31393b32303b32313b32323b32333b32343b32353b32363b32373b32383b32393b33303b33313b33323b"
                            ]
                        ),
                    ),
                    W16Step(
                        n=1,
                        events=List[String](
                            [
                                'KeyPress code=51 base=0 shifted=0 text="3" mod=0'
                                ' name="3" str="3" ks="3"'
                            ]
                        ),
                    ),
                    W16Step(
                        n=1,
                        events=List[String](
                            [
                                'KeyPress code=51 base=0 shifted=0 text="3" mod=0'
                                ' name="3" str="3" ks="3"'
                            ]
                        ),
                    ),
                    W16Step(
                        n=1,
                        events=List[String](
                            [
                                'KeyPress code=59 base=0 shifted=0 text=";" mod=0'
                                ' name=";" str=";" ks=";"'
                            ]
                        ),
                    ),
                    W16Step(
                        n=1,
                        events=List[String](
                            [
                                'KeyPress code=51 base=0 shifted=0 text="3" mod=0'
                                ' name="3" str="3" ks="3"'
                            ]
                        ),
                    ),
                    W16Step(
                        n=1,
                        events=List[String](
                            [
                                'KeyPress code=52 base=0 shifted=0 text="4" mod=0'
                                ' name="4" str="4" ks="4"'
                            ]
                        ),
                    ),
                    W16Step(
                        n=1,
                        events=List[String](
                            [
                                'KeyPress code=99 base=0 shifted=0 text="c" mod=0'
                                ' name="c" str="c" ks="c"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=0,
            scan_events=List[String](),
            scan_panic=True,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    return cases^


def w16_win32_cases() -> List[W16Case]:
    var cases = List[W16Case]()
    _ = cases.append(
        W16Case(
            idx=0,
            input_hex="1b5b36353b33303b39373b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'KeyPress code=97 base=97 shifted=0 text="a" mod=0'
                                ' name="a" str="a" ks="a"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    'KeyPress code=97 base=97 shifted=0 text="a" mod=0 name="a" str="a"'
                    ' ks="a"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=1,
            input_hex="1b5b36353b33303b39373b303b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'KeyRelease code=97 base=97 shifted=0 text="a" mod=0'
                                ' name="a" str="a" ks="a"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    'KeyRelease code=97 base=97 shifted=0 text="a" mod=0 name="a"'
                    ' str="a" ks="a"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=2,
            input_hex="1b5b36353b33303b36353b313b31363b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=18,
                        events=List[String](
                            [
                                'KeyPress code=65 base=97 shifted=0 text="A"'
                                ' mod=1(shift) name="A" str="A" ks="shift+a"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=18,
            scan_events=List[String](
                [
                    'KeyPress code=65 base=97 shifted=0 text="A" mod=1(shift) name="A"'
                    ' str="A" ks="shift+a"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=3,
            input_hex="1b5b36353b33303b313b313b383b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=97 base=97 shifted=0 text="" mod=4(ctrl)'
                                ' name="a" str="ctrl+a" ks="ctrl+a"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](
                [
                    'KeyPress code=97 base=97 shifted=0 text="" mod=4(ctrl) name="a"'
                    ' str="ctrl+a" ks="ctrl+a"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=4,
            input_hex="1b5b36353b33303b39373b313b323b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'KeyPress code=97 base=97 shifted=0 text="" mod=2(alt)'
                                ' name="a" str="alt+a" ks="alt+a"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    'KeyPress code=97 base=97 shifted=0 text="" mod=2(alt) name="a"'
                    ' str="alt+a" ks="alt+a"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=5,
            input_hex="1b5b31333b32383b31333b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'KeyPress code=13 base=13 shifted=0 text="" mod=0'
                                ' name="enter" str="enter" ks="enter"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    'KeyPress code=13 base=13 shifted=0 text="" mod=0 name="enter"'
                    ' str="enter" ks="enter"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=6,
            input_hex="1b5b383b31343b383b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=15,
                        events=List[String](
                            [
                                'KeyPress code=127 base=127 shifted=0 text="" mod=0'
                                ' name="backspace" str="backspace" ks="backspace"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=15,
            scan_events=List[String](
                [
                    'KeyPress code=127 base=127 shifted=0 text="" mod=0'
                    ' name="backspace" str="backspace" ks="backspace"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=7,
            input_hex="1b5b393b31353b393b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=15,
                        events=List[String](
                            [
                                'KeyPress code=9 base=9 shifted=0 text="" mod=0'
                                ' name="tab" str="tab" ks="tab"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=15,
            scan_events=List[String](
                [
                    'KeyPress code=9 base=9 shifted=0 text="" mod=0 name="tab"'
                    ' str="tab" ks="tab"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=8,
            input_hex="1b5b32373b313b32373b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=27 base=27 shifted=0 text="" mod=0'
                                ' name="esc" str="esc" ks="esc"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](
                [
                    'KeyPress code=27 base=27 shifted=0 text="" mod=0 name="esc"'
                    ' str="esc" ks="esc"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=9,
            input_hex="1b5b33323b35373b33323b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'KeyPress code=32 base=32 shifted=0 text=" " mod=0'
                                ' name="space" str="space" ks="space"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    'KeyPress code=32 base=32 shifted=0 text=" " mod=0 name="space"'
                    ' str="space" ks="space"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=10,
            input_hex="1b5b33383b37323b303b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=1114113 base=1114113 shifted=0 text=""'
                                ' mod=0 name="up" str="up" ks="up"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](
                [
                    'KeyPress code=1114113 base=1114113 shifted=0 text="" mod=0'
                    ' name="up" str="up" ks="up"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=11,
            input_hex="1b5b34303b38303b303b313b3235363b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=18,
                        events=List[String](
                            [
                                'KeyPress code=1114114 base=1114114 shifted=0 text=""'
                                ' mod=0 name="down" str="down" ks="down"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=18,
            scan_events=List[String](
                [
                    'KeyPress code=1114114 base=1114114 shifted=0 text="" mod=0'
                    ' name="down" str="down" ks="down"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=12,
            input_hex="1b5b33373b37353b303b313b383b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=1114116 base=1114116 shifted=0 text=""'
                                ' mod=4(ctrl) name="left" str="ctrl+left"'
                                ' ks="ctrl+left"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](
                [
                    'KeyPress code=1114116 base=1114116 shifted=0 text="" mod=4(ctrl)'
                    ' name="left" str="ctrl+left" ks="ctrl+left"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=13,
            input_hex="1b5b3131323b35393b303b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'KeyPress code=1114156 base=1114156 shifted=0 text=""'
                                ' mod=0 name="f1" str="f1" ks="f1"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    'KeyPress code=1114156 base=1114156 shifted=0 text="" mod=0'
                    ' name="f1" str="f1" ks="f1"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=14,
            input_hex="1b5b3132333b38383b303b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'KeyPress code=1114167 base=1114167 shifted=0 text=""'
                                ' mod=0 name="f12" str="f12" ks="f12"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    'KeyPress code=1114167 base=1114167 shifted=0 text="" mod=0'
                    ' name="f12" str="f12" ks="f12"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=15,
            input_hex="1b5b34363b38333b303b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=1114120 base=1114120 shifted=0 text=""'
                                ' mod=0 name="delete" str="delete" ks="delete"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](
                [
                    'KeyPress code=1114120 base=1114120 shifted=0 text="" mod=0'
                    ' name="delete" str="delete" ks="delete"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=16,
            input_hex="1b5b33333b37333b303b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=1114122 base=1114122 shifted=0 text=""'
                                ' mod=0 name="pgup" str="pgup" ks="pgup"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](
                [
                    'KeyPress code=1114122 base=1114122 shifted=0 text="" mod=0'
                    ' name="pgup" str="pgup" ks="pgup"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=17,
            input_hex="1b5b31363b34323b303b313b31363b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'KeyPress code=1114238 base=1114238 shifted=0 text=""'
                                ' mod=1(shift) name="leftshift" str="leftshift"'
                                ' ks="leftshift"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    'KeyPress code=1114238 base=1114238 shifted=0 text="" mod=1(shift)'
                    ' name="leftshift" str="leftshift" ks="leftshift"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=18,
            input_hex="1b5b31373b32393b303b313b383b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=1114240 base=1114240 shifted=0 text=""'
                                ' mod=4(ctrl) name="leftctrl" str="leftctrl"'
                                ' ks="leftctrl"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](
                [
                    'KeyPress code=1114240 base=1114240 shifted=0 text="" mod=4(ctrl)'
                    ' name="leftctrl" str="leftctrl" ks="leftctrl"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=19,
            input_hex="1b5b31383b35363b303b313b323b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=1114239 base=1114239 shifted=0 text=""'
                                ' mod=2(alt) name="leftalt" str="leftalt" ks="leftalt"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=16,
            scan_events=List[String](
                [
                    'KeyPress code=1114239 base=1114239 shifted=0 text="" mod=2(alt)'
                    ' name="leftalt" str="leftalt" ks="leftalt"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=20,
            input_hex="1b5b303b303b3233333b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=16,
                        events=List[String](
                            [
                                'KeyPress code=0 base=233 shifted=0 text="" mod=0'
                                ' name="" str=hex:c3a9 ks=hex:c3a9'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=18,
            scan_events=List[String](
                [
                    "KeyPress code=233 base=0 shifted=0 text=hex:c3a9 mod=0"
                    " name=hex:c3a9 str=hex:c3a9 ks=hex:c3a9"
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=21,
            input_hex="1b5b36353b33303b39373b313b303b335f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=17,
                        events=List[String](
                            [
                                'Multi[KeyPress code=97 base=97 shifted=0 text="a"'
                                ' mod=0 name="a" str="a" ks="a";KeyPress code=97'
                                ' base=97 shifted=0 text="a" mod=0 name="a" str="a"'
                                ' ks="a";KeyPress code=97 base=97 shifted=0 text="a"'
                                ' mod=0 name="a" str="a" ks="a"]'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=17,
            scan_events=List[String](
                [
                    (
                        'KeyPress code=97 base=97 shifted=0 text="a" mod=0 name="a"'
                        ' str="a" ks="a"'
                    ),
                    (
                        'KeyPress code=97 base=97 shifted=0 text="a" mod=0 name="a"'
                        ' str="a" ks="a"'
                    ),
                    (
                        'KeyPress code=97 base=97 shifted=0 text="a" mod=0 name="a"'
                        ' str="a" ks="a"'
                    ),
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=22,
            input_hex="1b5b39363b38323b34383b313b33323b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=18,
                        events=List[String](
                            [
                                'KeyPress code=48 base=1114134 shifted=0 text="0" mod=0'
                                ' name="0" str="0" ks=hex:efbfbd'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=18,
            scan_events=List[String](
                [
                    'KeyPress code=48 base=1114134 shifted=0 text="0" mod=0 name="0"'
                    ' str="0" ks=hex:efbfbd'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=23,
            input_hex="1b5b32303b35383b303b313b3132383b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=18,
                        events=List[String](
                            [
                                'KeyPress code=1114219 base=1114219 shifted=0 text=""'
                                ' mod=64(capslock) name="capslock" str="capslock"'
                                ' ks="capslock"'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=18,
            scan_events=List[String](
                [
                    'KeyPress code=1114219 base=1114219 shifted=0 text=""'
                    ' mod=64(capslock) name="capslock" str="capslock" ks="capslock"'
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=24,
            input_hex="1b5b36353b33303b39373b313b305f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=15,
                        events=List[String](
                            [
                                "Unknown kind=csi"
                                " bytes=hex:1b5b36353b33303b39373b313b305f"
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=15,
            scan_events=List[String](
                ["Unknown kind=csi bytes=hex:1b5b36353b33303b39373b313b305f"]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    _ = cases.append(
        W16Case(
            idx=25,
            input_hex="1b5b5f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=3, events=List[String](["Unknown kind=csi bytes=hex:1b5b5f"])
                    ),
                ]
            ),
            scan_deferred=True,
        )
    )
    _ = cases.append(
        W16Case(
            idx=26,
            input_hex="1b5b303b303b35353335373b313b303b315f1b5b303b303b35363833323b313b303b315f",
            steps=List[W16Step](
                [
                    W16Step(
                        n=18,
                        events=List[String](
                            [
                                'KeyPress code=0 base=55357 shifted=0 text="" mod=0'
                                ' name="" str=hex:efbfbd ks=hex:efbfbd'
                            ]
                        ),
                    ),
                    W16Step(
                        n=18,
                        events=List[String](
                            [
                                'KeyPress code=0 base=56832 shifted=0 text="" mod=0'
                                ' name="" str=hex:efbfbd ks=hex:efbfbd'
                            ]
                        ),
                    ),
                ]
            ),
            scan_n=40,
            scan_events=List[String](
                [
                    "KeyPress code=128512 base=0 shifted=0 text=hex:f09f9880 mod=0"
                    " name=hex:f09f9880 str=hex:f09f9880 ks=hex:f09f9880"
                ]
            ),
            scan_panic=False,
            scan_has_expired=False,
            scan_expired_n=0,
            scan_expired_events=List[String](),
        )
    )
    return cases^


def w16_color_cases() -> List[W16ColorCase]:
    var cases = List[W16ColorCase]()
    _ = cases.append(
        W16ColorCase(
            name="fg black",
            typ=0,
            has_color=True,
            r=0,
            g=0,
            b=0,
            a=255,
            is_dark=True,
            str="#000000",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg black",
            typ=1,
            has_color=True,
            r=0,
            g=0,
            b=0,
            a=255,
            is_dark=True,
            str="#000000",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor black",
            typ=2,
            has_color=True,
            r=0,
            g=0,
            b=0,
            a=255,
            is_dark=True,
            str="#000000",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg white",
            typ=0,
            has_color=True,
            r=255,
            g=255,
            b=255,
            a=255,
            is_dark=False,
            str="#ffffff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg white",
            typ=1,
            has_color=True,
            r=255,
            g=255,
            b=255,
            a=255,
            is_dark=False,
            str="#ffffff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor white",
            typ=2,
            has_color=True,
            r=255,
            g=255,
            b=255,
            a=255,
            is_dark=False,
            str="#ffffff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg mid gray 0x80",
            typ=0,
            has_color=True,
            r=128,
            g=128,
            b=128,
            a=255,
            is_dark=False,
            str="#808080",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg mid gray 0x80",
            typ=1,
            has_color=True,
            r=128,
            g=128,
            b=128,
            a=255,
            is_dark=False,
            str="#808080",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor mid gray 0x80",
            typ=2,
            has_color=True,
            r=128,
            g=128,
            b=128,
            a=255,
            is_dark=False,
            str="#808080",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg gray 0x7f",
            typ=0,
            has_color=True,
            r=127,
            g=127,
            b=127,
            a=255,
            is_dark=True,
            str="#7f7f7f",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg gray 0x7f",
            typ=1,
            has_color=True,
            r=127,
            g=127,
            b=127,
            a=255,
            is_dark=True,
            str="#7f7f7f",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor gray 0x7f",
            typ=2,
            has_color=True,
            r=127,
            g=127,
            b=127,
            a=255,
            is_dark=True,
            str="#7f7f7f",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg pure blue",
            typ=0,
            has_color=True,
            r=0,
            g=0,
            b=255,
            a=255,
            is_dark=False,
            str="#0000ff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg pure blue",
            typ=1,
            has_color=True,
            r=0,
            g=0,
            b=255,
            a=255,
            is_dark=False,
            str="#0000ff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor pure blue",
            typ=2,
            has_color=True,
            r=0,
            g=0,
            b=255,
            a=255,
            is_dark=False,
            str="#0000ff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg yellow",
            typ=0,
            has_color=True,
            r=255,
            g=255,
            b=0,
            a=255,
            is_dark=False,
            str="#ffff00",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg yellow",
            typ=1,
            has_color=True,
            r=255,
            g=255,
            b=0,
            a=255,
            is_dark=False,
            str="#ffff00",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor yellow",
            typ=2,
            has_color=True,
            r=255,
            g=255,
            b=0,
            a=255,
            is_dark=False,
            str="#ffff00",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg monokai bg #222222",
            typ=0,
            has_color=True,
            r=34,
            g=34,
            b=34,
            a=255,
            is_dark=True,
            str="#222222",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg monokai bg #222222",
            typ=1,
            has_color=True,
            r=34,
            g=34,
            b=34,
            a=255,
            is_dark=True,
            str="#222222",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor monokai bg #222222",
            typ=2,
            has_color=True,
            r=34,
            g=34,
            b=34,
            a=255,
            is_dark=True,
            str="#222222",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg monokai fg #f7f1ff",
            typ=0,
            has_color=True,
            r=247,
            g=241,
            b=255,
            a=255,
            is_dark=False,
            str="#f7f1ff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg monokai fg #f7f1ff",
            typ=1,
            has_color=True,
            r=247,
            g=241,
            b=255,
            a=255,
            is_dark=False,
            str="#f7f1ff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor monokai fg #f7f1ff",
            typ=2,
            has_color=True,
            r=247,
            g=241,
            b=255,
            a=255,
            is_dark=False,
            str="#f7f1ff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg ansi red",
            typ=0,
            has_color=True,
            r=128,
            g=0,
            b=0,
            a=255,
            is_dark=True,
            str="#800000",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg ansi red",
            typ=1,
            has_color=True,
            r=128,
            g=0,
            b=0,
            a=255,
            is_dark=True,
            str="#800000",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor ansi red",
            typ=2,
            has_color=True,
            r=128,
            g=0,
            b=0,
            a=255,
            is_dark=True,
            str="#800000",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg indexed 231",
            typ=0,
            has_color=True,
            r=255,
            g=255,
            b=255,
            a=255,
            is_dark=False,
            str="#ffffff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg indexed 231",
            typ=1,
            has_color=True,
            r=255,
            g=255,
            b=255,
            a=255,
            is_dark=False,
            str="#ffffff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor indexed 231",
            typ=2,
            has_color=True,
            r=255,
            g=255,
            b=255,
            a=255,
            is_dark=False,
            str="#ffffff",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="fg nil",
            typ=0,
            has_color=False,
            r=0,
            g=0,
            b=0,
            a=0,
            is_dark=True,
            str="",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="bg nil",
            typ=1,
            has_color=False,
            r=0,
            g=0,
            b=0,
            a=0,
            is_dark=True,
            str="",
        )
    )
    _ = cases.append(
        W16ColorCase(
            name="cursor nil",
            typ=2,
            has_color=False,
            r=0,
            g=0,
            b=0,
            a=0,
            is_dark=True,
            str="",
        )
    )
    return cases^


def w16_scan_cases() -> List[List[W16ScanStep]]:
    var cases = List[List[W16ScanStep]]()
    var steps0 = List[W16ScanStep]()
    steps0.append(
        W16ScanStep(
            op=0,
            bytes_hex="1b5b313b35",
            n=0,
            events=List[String](),
            buffered_hex="1b5b313b35",
            n_exceeded=False,
        )
    )
    steps0.append(
        W16ScanStep(
            op=1,
            bytes_hex="",
            n=5,
            events=List[String](["Unknown kind=raw bytes=hex:1b5b313b35"]),
            buffered_hex="",
            n_exceeded=False,
        )
    )
    steps0.append(
        W16ScanStep(
            op=2,
            bytes_hex="",
            n=0,
            events=List[String](),
            buffered_hex="",
            n_exceeded=False,
        )
    )
    cases.append(steps0^)
    var steps1 = List[W16ScanStep]()
    steps1.append(
        W16ScanStep(
            op=0,
            bytes_hex="1b5d31313b7267623a303030302f",
            n=0,
            events=List[String](),
            buffered_hex="1b5d31313b7267623a303030302f",
            n_exceeded=False,
        )
    )
    steps1.append(
        W16ScanStep(
            op=0,
            bytes_hex="303030302f3030303007",
            n=24,
            events=List[String](
                ['BackgroundColor color=#000000ff dark=true str="#000000"']
            ),
            buffered_hex="",
            n_exceeded=False,
        )
    )
    steps1.append(
        W16ScanStep(
            op=2,
            bytes_hex="",
            n=0,
            events=List[String](),
            buffered_hex="",
            n_exceeded=False,
        )
    )
    cases.append(steps1^)
    var steps2 = List[W16ScanStep]()
    steps2.append(
        W16ScanStep(
            op=0,
            bytes_hex="1b5d31313b7267623a303030302f30303030",
            n=0,
            events=List[String](),
            buffered_hex="1b5d31313b7267623a303030302f30303030",
            n_exceeded=False,
        )
    )
    steps2.append(
        W16ScanStep(
            op=1,
            bytes_hex="",
            n=18,
            events=List[String](
                ["Unknown kind=raw bytes=hex:1b5d31313b7267623a303030302f30303030"]
            ),
            buffered_hex="",
            n_exceeded=False,
        )
    )
    steps2.append(
        W16ScanStep(
            op=2,
            bytes_hex="",
            n=0,
            events=List[String](),
            buffered_hex="",
            n_exceeded=False,
        )
    )
    cases.append(steps2^)
    var steps3 = List[W16ScanStep]()
    steps3.append(
        W16ScanStep(
            op=0,
            bytes_hex="1b5b303b303b35353335373b313b303b315f",
            n=18,
            events=List[String](),
            buffered_hex="",
            n_exceeded=False,
        )
    )
    steps3.append(
        W16ScanStep(
            op=0,
            bytes_hex="1b5b303b303b35363833323b313b303b315f",
            n=18,
            events=List[String](
                [
                    "KeyPress code=128512 base=0 shifted=0 text=hex:f09f9880 mod=0"
                    " name=hex:f09f9880 str=hex:f09f9880 ks=hex:f09f9880"
                ]
            ),
            buffered_hex="",
            n_exceeded=True,
        )
    )
    steps3.append(
        W16ScanStep(
            op=2,
            bytes_hex="",
            n=0,
            events=List[String](),
            buffered_hex="",
            n_exceeded=False,
        )
    )
    cases.append(steps3^)
    return cases^
