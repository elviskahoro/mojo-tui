"""GENERATED FILE — do not edit by hand.

Golden expectations for the bubbles tests, embedded as Mojo source because
the Mojo test runner has no JSON reader. Regenerate with
`python3 tools/bubbles/gen_golden_data.py`. Sources: tests/goldens/bubbles/
(D16, generated from charmbracelet/bubbles@1deada9)."""

from std.collections import List


@fieldwise_init
struct DurCase(Copyable, Movable):
    var ns: Int
    var view: String


@fieldwise_init
struct Step(Copyable, Movable):
    var step: String
    var view: String
    var running: Bool
    var timedout: Bool
    var returned_cmd: Bool


def duration_cases() -> List[DurCase]:
    var out = List[DurCase]()
    out.append(DurCase(0, "0s"))
    out.append(DurCase(1, "1ns"))
    out.append(DurCase(999, "999ns"))
    out.append(DurCase(1500, "1.5µs"))
    out.append(DurCase(1000, "1µs"))
    out.append(DurCase(1500000, "1.5ms"))
    out.append(DurCase(999000000, "999ms"))
    out.append(DurCase(500000000, "500ms"))
    out.append(DurCase(1000000000, "1s"))
    out.append(DurCase(1500000000, "1.5s"))
    out.append(DurCase(10000000000, "10s"))
    out.append(DurCase(60000000000, "1m0s"))
    out.append(DurCase(90000000000, "1m30s"))
    out.append(DurCase(3723000000000, "1h2m3s"))
    out.append(DurCase(360000000000000, "100h0m0s"))
    out.append(DurCase(-500000000, "-500ms"))
    out.append(DurCase(-1000000000, "-1s"))
    out.append(DurCase(-1, "-1ns"))
    out.append(DurCase(83333333, "83.333333ms"))
    out.append(DurCase(2050000000, "2.05s"))
    out.append(DurCase(9223372036854775807, "2562047h47m16.854775807s"))
    return out^


def timer_3s_by_1s() -> List[Step]:
    var out = List[Step]()
    out.append(Step("New", "3s", True, False, False))
    out.append(Step("tick 1", "2s", True, False, True))
    out.append(Step("tick 2", "1s", True, False, True))
    out.append(Step("tick 3", "0s", False, True, True))
    out.append(Step("tick 4", "0s", False, True, False))
    out.append(Step("tick 5", "0s", False, True, False))
    return out^


def timer_1s_by_100ms() -> List[Step]:
    var out = List[Step]()
    out.append(Step("New", "1s", True, False, False))
    out.append(Step("tick 1", "900ms", True, False, True))
    out.append(Step("tick 2", "800ms", True, False, True))
    out.append(Step("tick 3", "700ms", True, False, True))
    out.append(Step("tick 4", "600ms", True, False, True))
    out.append(Step("tick 5", "500ms", True, False, True))
    out.append(Step("tick 6", "400ms", True, False, True))
    out.append(Step("tick 7", "300ms", True, False, True))
    out.append(Step("tick 8", "200ms", True, False, True))
    out.append(Step("tick 9", "100ms", True, False, True))
    out.append(Step("tick 10", "0s", False, True, True))
    out.append(Step("tick 11", "0s", False, True, False))
    out.append(Step("tick 12", "0s", False, True, False))
    return out^


def timer_2500ms_by_1s() -> List[Step]:
    var out = List[Step]()
    out.append(Step("New", "2.5s", True, False, False))
    out.append(Step("tick 1", "1.5s", True, False, True))
    out.append(Step("tick 2", "500ms", True, False, True))
    out.append(Step("tick 3", "-500ms", False, True, True))
    out.append(Step("tick 4", "-500ms", False, True, False))
    return out^


def timer_routing() -> List[Step]:
    var out = List[Step]()
    out.append(Step("New", "5s", True, False, False))
    out.append(Step("foreign id tick", "5s", True, False, False))
    out.append(Step("ID 0 tick", "4s", True, False, False))
    out.append(Step("Stop() message", "4s", False, False, False))
    out.append(Step("tick while stopped", "4s", False, False, False))
    out.append(Step("Start() message", "4s", True, False, False))
    out.append(Step("tick", "3s", True, False, False))
    return out^


def stopwatch_1s() -> List[Step]:
    var out = List[Step]()
    out.append(Step("New(WithInterval(1s))", "0s", False, False, False))
    out.append(Step("tick before start (ignored)", "0s", False, False, False))
    out.append(Step("StartStopMsg from Start()", "0s", True, False, False))
    out.append(Step("tick 1", "1s", True, False, False))
    out.append(Step("tick 2", "2s", True, False, False))
    out.append(Step("tick 3", "3s", True, False, False))
    out.append(Step("ID 0 tick (no wildcard, ignored)", "3s", True, False, False))
    out.append(Step("Stop()", "3s", False, False, False))
    out.append(Step("tick while stopped", "3s", False, False, False))
    out.append(Step("Reset()", "0s", False, False, False))
    return out^


@fieldwise_init
struct SpinnerCase(Copyable, Movable):
    var name: String
    var fps_ns: Int
    var frames: List[String]


def spinner_cases() -> List[SpinnerCase]:
    var out = List[SpinnerCase]()
    var f0 = List[String]()
    f0.append("|")
    f0.append("/")
    f0.append("-")
    f0.append("\\")
    out.append(SpinnerCase("Line", 100000000, f0.copy()))
    var f1 = List[String]()
    f1.append("⣾ ")
    f1.append("⣽ ")
    f1.append("⣻ ")
    f1.append("⢿ ")
    f1.append("⡿ ")
    f1.append("⣟ ")
    f1.append("⣯ ")
    f1.append("⣷ ")
    out.append(SpinnerCase("Dot", 100000000, f1.copy()))
    var f2 = List[String]()
    f2.append("⠋")
    f2.append("⠙")
    f2.append("⠹")
    f2.append("⠸")
    f2.append("⠼")
    f2.append("⠴")
    f2.append("⠦")
    f2.append("⠧")
    f2.append("⠇")
    f2.append("⠏")
    out.append(SpinnerCase("MiniDot", 83333333, f2.copy()))
    var f3 = List[String]()
    f3.append("⢄")
    f3.append("⢂")
    f3.append("⢁")
    f3.append("⡁")
    f3.append("⡈")
    f3.append("⡐")
    f3.append("⡠")
    out.append(SpinnerCase("Jump", 100000000, f3.copy()))
    var f4 = List[String]()
    f4.append("█")
    f4.append("▓")
    f4.append("▒")
    f4.append("░")
    out.append(SpinnerCase("Pulse", 125000000, f4.copy()))
    var f5 = List[String]()
    f5.append("∙∙∙")
    f5.append("●∙∙")
    f5.append("∙●∙")
    f5.append("∙∙●")
    out.append(SpinnerCase("Points", 142857142, f5.copy()))
    var f6 = List[String]()
    f6.append("🌍")
    f6.append("🌎")
    f6.append("🌏")
    out.append(SpinnerCase("Globe", 250000000, f6.copy()))
    var f7 = List[String]()
    f7.append("🌑")
    f7.append("🌒")
    f7.append("🌓")
    f7.append("🌔")
    f7.append("🌕")
    f7.append("🌖")
    f7.append("🌗")
    f7.append("🌘")
    out.append(SpinnerCase("Moon", 125000000, f7.copy()))
    var f8 = List[String]()
    f8.append("🙈")
    f8.append("🙉")
    f8.append("🙊")
    out.append(SpinnerCase("Monkey", 333333333, f8.copy()))
    var f9 = List[String]()
    f9.append("▱▱▱")
    f9.append("▰▱▱")
    f9.append("▰▰▱")
    f9.append("▰▰▰")
    f9.append("▰▰▱")
    f9.append("▰▱▱")
    f9.append("▱▱▱")
    out.append(SpinnerCase("Meter", 142857142, f9.copy()))
    var f10 = List[String]()
    f10.append("☱")
    f10.append("☲")
    f10.append("☴")
    f10.append("☲")
    out.append(SpinnerCase("Hamburger", 333333333, f10.copy()))
    var f11 = List[String]()
    f11.append("")
    f11.append(".")
    f11.append("..")
    f11.append("...")
    out.append(SpinnerCase("Ellipsis", 333333333, f11.copy()))
    return out^


@fieldwise_init
struct SpinnerRoute(Copyable, Movable):
    var step: String
    var a_view: String
    var b_view: String
    var a_cmd: Bool
    var b_cmd: Bool


def spinner_routing() -> List[SpinnerRoute]:
    var out = List[SpinnerRoute]()
    out.append(SpinnerRoute("initial", "|", "|", False, False))
    out.append(SpinnerRoute("a.Tick() (a's id, tag 0)", "/", "|", True, False))
    out.append(SpinnerRoute("a.Tick() (a's id, tag 1)", "-", "|", True, False))
    out.append(
        SpinnerRoute(
            "replay stale a tick (tag 1, a now at tag 2)", "-", "|", False, False
        )
    )
    out.append(SpinnerRoute("TickMsg{ID: 0} global tick", "\\", "/", True, True))
    out.append(SpinnerRoute("b.Tick()", "\\", "-", False, True))
    out.append(SpinnerRoute("TickMsg{ID: 9999} foreign id", "\\", "-", False, False))
    return out^


@fieldwise_init
struct PagTotal(Copyable, Movable):
    var per_page: Int
    var items: Int
    var returns: Int
    var total_pages: Int


def pag_set_total_pages() -> List[PagTotal]:
    var out = List[PagTotal]()
    out.append(PagTotal(1, 0, 4, 4))
    out.append(PagTotal(1, -3, 4, 4))
    out.append(PagTotal(1, 1, 1, 1))
    out.append(PagTotal(1, 7, 7, 7))
    out.append(PagTotal(3, 7, 3, 3))
    out.append(PagTotal(3, 9, 3, 3))
    out.append(PagTotal(10, 1, 1, 1))
    out.append(PagTotal(10, 100, 10, 10))
    out.append(PagTotal(10, 101, 11, 11))
    return out^


@fieldwise_init
struct PagBounds(Copyable, Movable):
    var page: Int
    var per_page: Int
    var length: Int
    var start: Int
    var end: Int
    var items_on_page: Int
    var on_first: Bool
    var on_last: Bool


def pag_slice_bounds() -> List[PagBounds]:
    var out = List[PagBounds]()
    out.append(PagBounds(0, 3, 10, 0, 3, 3, True, False))
    out.append(PagBounds(1, 3, 10, 3, 6, 3, False, False))
    out.append(PagBounds(3, 3, 10, 9, 10, 1, False, True))
    out.append(PagBounds(0, 5, 0, 0, 0, 0, True, True))
    out.append(PagBounds(0, 5, 3, 0, 3, 3, True, True))
    out.append(PagBounds(2, 5, 15, 10, 15, 5, False, True))
    return out^


@fieldwise_init
struct PagKey(Copyable, Movable):
    var key: String
    var page: Int
    var arabic: String
    var dots: String


def pag_keys_and_views() -> List[PagKey]:
    var out = List[PagKey]()
    out.append(PagKey("(initial)", 0, "1/5", "•○○○○"))
    out.append(PagKey("left", 0, "1/5", "•○○○○"))
    out.append(PagKey("right", 1, "2/5", "○•○○○"))
    out.append(PagKey("l", 2, "3/5", "○○•○○"))
    out.append(PagKey("pgdown", 3, "4/5", "○○○•○"))
    out.append(PagKey("right", 4, "5/5", "○○○○•"))
    out.append(PagKey("right", 4, "5/5", "○○○○•"))
    out.append(PagKey("right", 4, "5/5", "○○○○•"))
    out.append(PagKey("h", 3, "4/5", "○○○•○"))
    out.append(PagKey("pgup", 2, "3/5", "○○•○○"))
    out.append(PagKey("left", 1, "2/5", "○•○○○"))
    out.append(PagKey("left", 0, "1/5", "•○○○○"))
    out.append(PagKey("a", 0, "1/5", "•○○○○"))
    return out^
