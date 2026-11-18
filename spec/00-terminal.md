# 00 - Terminal layer (Ultraviolet port)

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: `charmbracelet/ultraviolet` @ `a45b7c86333f9dfedb95f81064e80259b02937f0`.
Citations use `U/` = `https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/`.
Requirement prefix: `TERM-`. Consumed by `02-runtime.md` (Bubble Tea v2 drives Ultraviolet's renderer and input decoder).

> **Vendored snapshot (task W0.5, 2026-11-18).** Vendored into the port repo
> (`elviskahoro/tui`, `spec/`) from
> `SanhedrinTech/bristol-ventures@309e712a129401063d1f7bf742498f2386f1c5d6` with the
> W0.5 dependency pins and source confirmations applied (dependency corrections in §1,
> TERM-002 confirmed from `x/term` v0.2.2). bristol-ventures remains the source of
> truth (D14). Pinned dependency clones live under `upstream/` (see README.md,
> Dependency pins).

## 1. Scope & upstream summary

Ultraviolet (UV) is the low-level terminal layer that Bubble Tea v2 sits on. It provides:

- **Console** (`console.go`, `terminal_unix.go`, `tty_unix.go`): input/output file pair + environment; raw mode via termios (`x/term`), restore, size via `TIOCGWINSZ`, opening `/dev/tty`.
- **Terminal** (`terminal.go`): owns a Console, a `TerminalScreen`, a cancelable poll reader, and goroutines for input reading, event decoding with an escape timeout, and SIGWINCH handling. Events are delivered on an unbuffered channel.
- **Input decoding** (`decoder.go`, `terminal_reader.go`, `key.go`, `key_table.go`, `mouse.go`, `event.go`): byte stream -> typed events: keys (legacy, xterm modifyOtherKeys, Kitty keyboard protocol, Win32 input mode), mouse (X10, SGR, SGR-pixel), bracketed paste, focus/blur, and terminal replies (DA1/DA2/DA3, DECRPM, CPR, OSC 10/11/12 colors, OSC 52 clipboard, XTVERSION, XTGETTCAP, Kitty keyboard flags, window ops, color-scheme reports, Kitty graphics APC).
- **Cell model** (`cell.go`, `buffer.go`, `window.go`, `styled.go`, `uv.go`): `Cell{Content grapheme, Style, Link, Width}`, `Line`, `Buffer`, `RenderBuffer` (touched-line tracking), `Window` (sub-views), `Screen`/`Drawable` interfaces, `StyledString` (ANSI string -> cells).
- **Renderer** (`terminal_renderer*.go`): ncurses-style diffing renderer. Keeps a model (`curbuf`) of what is on screen and emits the cheapest byte sequence to transform it into the new frame. Optimizations: cursor-movement cost search (CUP/VPA/HPA/CHA/CUU/CUD/CUF/CUB/CR/HT/BS/overwrite), ECH, REP, ICH/IRM, DCH, EL0/EL1/ED, hash-based scroll detection (hardscroll via DECSTBM+SU/SD or IL/DL), phantom-cell (pending wrap) tracking, lower-right corner autowrap handling, drift-row handling for width-model disagreement, inline vs fullscreen modes.
- **TerminalScreen** (`terminal_screen.go`): stateful facade: alt screen, cursor (shape/color/visibility/position), bracketed paste, mouse mode/encoding, kitty keyboard, window title, bg/fg colors, progress bar (OSC 9;4), program status (OSC 7501), synchronized output (mode 2026), Unicode core width negotiation (mode 2027), `Reset`/`Restore` for suspend/stop, `InsertAbove`.
- Ancillary: `tabstop.go` (tab stop bitset), `border.go`, `screen/` (drawing context helpers), `layout/` (Cassowary-style constraint layout; ratatui-like), `internal/conformance` (libghostty-driven renderer fuzzing).

Dependencies on other Charm packages: `x/ansi` (sequence constants, parser, width functions, `Style` SGR builder), `x/term` + `x/termios` (raw mode), `colorprofile` (profile detection and color downsampling), `muesli/cancelreader` (confirmed W0.5: ultraviolet's `uv.NewCancelReader` wraps `github.com/muesli/cancelreader` v0.2.2 for cancelable terminal-query reads, and ultraviolet's input thread reads through its own `pollReader` abstraction — epoll on Linux, kqueue with select fallback on macOS/BSD, select elsewhere — so there is no `x/cancelreader` dependency), `rivo/uniseg` (grapheme segmentation). The Mojo port must reimplement the needed slices of `x/ansi`, `colorprofile` and grapheme segmentation itself (or share them with the Lip Gloss spec, `01-*`). `x` and `colorprofile` are pinned under `upstream/` (README.md, Dependency pins); `muesli/cancelreader` is a query-only dependency and is not pinned.

## 2. Concepts & key types (Go -> Mojo)

| Go | Purpose | Mojo shape |
|---|---|---|
| `Console` interface; `console` struct (`console.go#L35`, `#L82`) | in/out fds, env, raw/restore, size | `struct Console` holding `in_fd: Int32`, `out_fd: Int32`, `env: Environ`, saved `Termios` optionals; a `trait ConsoleLike` for test fakes (pipe/pty) |
| `Environ []string` (`environ.go#L9`) | env lookup, last-wins | `struct Environ(List[String])` with `getenv`, `lookup_env` |
| `Winsize`, `Size` | cells + pixels | `@value struct Winsize { row, col, xpixel, ypixel: UInt16 }` |
| `Event interface{}` (`event.go#L15`) | open set of events | `alias Event = Variant[KeyPress, KeyRelease, MouseClick, ..., Unknown]` (closed sum; see §3) |
| `Key` (`key.go#L267`), `KeyMod` | key payload | `@value struct Key { text: String, mod: KeyMod, code: UInt32, shifted_code: UInt32, base_code: UInt32, is_repeat: Bool }` |
| `Mouse`, `MouseButton`, `MouseMode`, `MouseEncoding` | mouse | `@value struct Mouse { x, y: Int, button: UInt8, mod: KeyMod }` |
| `EventDecoder` (`decoder.go#L199`) | stateless sequence -> event | `struct EventDecoder { legacy: LegacyKeyEncoding }` with `fn decode(self, buf: Span[UInt8]) -> (Int, Optional[Event])` |
| `eventScanner` / `TerminalReader` (`terminal_reader.go#L32`, `#L240`) | buffering, timeout, paste accumulation, lookup table | `struct EventScanner` (pure, no threads) + driver loop |
| `Cell`, `Style`, `Link` (`cell.go#L15`, `#L170`, `#L97`) | screen cell | `@value struct Cell { content: String, style: Style, link: Link, width: Int }`; `Color = Variant[NoColor, Ansi16, Ansi256, RGB]` |
| `Line []Cell`, `Buffer`, `RenderBuffer` | grid | `struct Line(List[Cell])`; `struct Buffer { lines: List[Line] }`; `struct RenderBuffer { buf: Buffer, touched: List[LineData] }` |
| `Screen`, `Drawable` interfaces (`uv.go#L20`, `#L41`) | drawing target | `trait Screen { fn bounds; fn cell_at; fn set_cell; fn width_method }`, `trait Drawable { fn draw[S: Screen](self, mut scr: S, area: Rect) }` |
| `WidthMethod` (`uv.go#L36`) | wcwidth vs grapheme width | `enum`-like `struct WidthMethod(UInt8)` with `WCWIDTH`, `GRAPHEME` and `fn string_width` |
| `TerminalRenderer` (`terminal_renderer.go#L132`) | diff renderer | `struct TerminalRenderer` writing to an internal `List[UInt8]`/`String` buffer |
| `TerminalScreen` (`terminal_screen.go#L19`) | mode state + renderer | `struct TerminalScreen` |
| `Terminal` (`terminal.go#L70`) | wiring | `struct Terminal` with `start()`, `stop()`, `poll_event(timeout) -> Optional[Event]` |
| `pollReader` (`poll.go#L17`) | cancelable read | `struct PollReader` over `poll(2)`/`epoll` + self-pipe for cancel |
| `capabilities` bitset (`terminal_renderer.go#L20`) | per-TERM sequences | `struct Caps(UInt32)` |

## 3. Mojo API sketch

Go idioms needing redesign:
- **`Event` as `interface{}` / type switches**: use a closed `Variant`. Unknown / passthrough sequences become `UnknownEvent(kind, bytes)` with a `kind` tag (CSI/SS3/OSC/DCS/APC/PM/SOS/raw) instead of six string types. `MultiEvent` is not an event; the decoder returns `List[Event]`.
- **Goroutines + channels** (input loop, event loop, winch loop, `errgroup`): replace with a single-threaded poll reactor: `poll()` on `[tty_fd, sigwinch_self_pipe, cancel_pipe]` with timeout = remaining escape timeout. A SIGWINCH handler (installed via libc `sigaction`) writes a byte to the self-pipe. This removes the read-buffer reuse race upstream had to fix (`terminal.go#L206`). *Superseded by README D4: use threads (input, signals, renderer ticker) posting to a thread-safe queue; keep the poll-based cancelable reader so the input thread can be stopped.*
- **`io.Writer`**: renderer writes into an owned byte buffer; `flush()` does one `write(2)` loop to the fd (or to a test sink trait).
- **Functional options / `*Options` with zero defaults**: plain struct with defaults in `__init__`.
- **`color.Color` interface**: `Variant` of concrete color kinds; equality must be total (upstream had recursive-color hangs: `cell_iszero_test.go`).
- **Mutex in `TerminalScreen`** (`terminal_screen.go#L44`): unnecessary in single-threaded reactor; document that `TerminalScreen` is not thread-safe. *Superseded by README D4: keep the mutex.*

```mojo
from collections import List, Optional, Dict
from utils import Variant

@value
struct KeyMod:
    var bits: UInt16
    alias SHIFT = KeyMod(1); alias ALT = KeyMod(2); alias CTRL = KeyMod(4); alias META = KeyMod(8)
    alias HYPER = KeyMod(16); alias SUPER = KeyMod(32)
    alias CAPS_LOCK = KeyMod(64); alias NUM_LOCK = KeyMod(128); alias SCROLL_LOCK = KeyMod(256)
    fn contains(self, other: KeyMod) -> Bool: return (self.bits & other.bits) == other.bits

alias KEY_EXTENDED: UInt32 = 0x110000   # unicode.MaxRune + 1
# KEY_UP = KEY_EXTENDED + 1, ... same order as key.go so Keystroke tables port 1:1

@value
struct Key:
    var text: String
    var mod: KeyMod
    var code: UInt32
    var shifted_code: UInt32
    var base_code: UInt32
    var is_repeat: Bool
    fn string(self) -> String: ...      # text if non-empty and != " ", else keystroke()
    fn keystroke(self) -> String: ...   # "ctrl+alt+shift+meta+hyper+super+<name>"
    fn match_string(self, *specs: String) -> Bool: ...

@value struct KeyPress: var key: Key
@value struct KeyRelease: var key: Key
@value struct Mouse: var x: Int; var y: Int; var button: UInt8; var mod: KeyMod
@value struct MouseClick: var m: Mouse
@value struct MouseRelease: var m: Mouse
@value struct MouseWheel: var m: Mouse
@value struct MouseMotion: var m: Mouse
@value struct Paste: var content: String
@value struct WindowSize: var width: Int; var height: Int
@value struct PixelSize: var width: Int; var height: Int
@value struct CellSize: var width: Int; var height: Int
@value struct CursorPosition: var x: Int; var y: Int
@value struct ColorReport: var which: UInt8; var color: Color   # 10 fg, 11 bg, 12 cursor
@value struct ModeReport: var mode: Int; var private: Bool; var value: Int
@value struct DeviceAttributes: var level: UInt8; var params: List[Int]  # DA1/DA2; DA3 -> hex string
@value struct Unknown: var kind: UInt8; var bytes: List[UInt8]
# ... Focus, Blur, PasteStart, PasteEnd, DarkScheme, LightScheme, KeyboardEnhancements(flags),
#     ModifyOtherKeys(value), TerminalVersion(name), Capability(content), Clipboard(sel, content),
#     WindowOp(op, args), KittyGraphics(opts, payload), ProgramStatusSupport

alias Event = Variant[KeyPress, KeyRelease, MouseClick, MouseRelease, MouseWheel, MouseMotion,
    Paste, PasteStart, PasteEnd, Focus, Blur, WindowSize, PixelSize, CellSize, CursorPosition,
    ColorReport, ModeReport, DeviceAttributes, KeyboardEnhancements, ModifyOtherKeys,
    TerminalVersion, Capability, Clipboard, WindowOp, DarkScheme, LightScheme,
    KittyGraphics, ProgramStatusSupport, Unknown]

struct EventDecoder:
    var legacy: LegacyKeyEncoding
    fn decode(self, buf: Span[UInt8]) -> Tuple[Int, List[Event]]: ...   # n consumed; empty list = ignored

struct EventScanner:
    var decoder: EventDecoder
    var table: Dict[String, Key]
    var lookup: Bool
    var paste: Optional[List[UInt8]]
    fn scan(mut self, buf: Span[UInt8], expired: Bool) -> Tuple[Int, List[Event]]: ...

@value
struct Style:
    var fg: Color; var bg: Color; var underline_color: Color
    var underline: UInt8      # none/single/double/curly/dotted/dashed
    var attrs: UInt8          # bold faint italic blink rapid reverse conceal strike
    fn diff(self, from_: Style) -> String: ...   # minimal SGR
@value struct Link: var url: String; var params: String
@value
struct Cell:
    var content: String; var style: Style; var link: Link; var width: Int
    fn is_zero(self) -> Bool: ...           # wide-cell continuation placeholder == Cell()
alias EMPTY_CELL = Cell(" ", Style(), Link(), 1)

trait Screen:
    fn bounds(self) -> Rect: ...
    fn cell_at(self, x: Int, y: Int) -> Optional[Cell]: ...
    fn set_cell(mut self, x: Int, y: Int, c: Optional[Cell]): ...
    fn width_method(self) -> WidthMethod: ...

struct TerminalRenderer:
    fn __init__(out self, term: String, profile: ColorProfile): ...
    fn render(mut self, mut newbuf: RenderBuffer): ...
    fn redraw(mut self, mut newbuf: RenderBuffer): ...
    fn erase(mut self): ...
    fn resize(mut self, w: Int, h: Int): ...
    fn move_to(mut self, x: Int, y: Int): ...
    fn prepend_string(mut self, newbuf: RenderBuffer, s: String): ...
    fn set_fullscreen(mut self, v: Bool); fn set_relative_cursor(mut self, v: Bool)
    fn set_scroll_optim(mut self, v: Bool); fn set_tab_stops(mut self, w: Int); fn set_backspace(mut self, v: Bool)
    fn take_output(mut self) -> List[UInt8]: ...

struct Terminal:
    fn __init__(out self, owned con: Console, opts: TerminalOptions): ...
    fn start(mut self) raises: ...
    fn poll_event(mut self, timeout_ms: Int) raises -> List[Event]: ...  # reactor step
    fn stop(mut self) raises: ...           # idempotent; safe without start
    fn screen(mut self) -> ref [self] TerminalScreen: ...
```

## 4. Requirements

### 4.1 Console, raw mode, TTY

- TERM-001 MUST: `MakeRaw` tries the input fd first, then output, keeping the first that succeeds; returns `ErrNotTerminal` if both are absent. [terminal_unix.go#L11](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_unix.go#L11)
- TERM-002 MUST: Raw mode is the cfmakeraw-equivalent (no ICANON/ECHO/ISIG/IEXTEN, no ICRNL/IXON, no OPOST, CS8, VMIN=1, VTIME=0) (confirmed W0.5 against `x/term` v0.2.2 `term_unix.go` `makeRaw`, which documents itself as replicating cfmakeraw: Iflag clears IGNBRK, BRKINT, PARMRK, ISTRIP, INLCR, IGNCR, ICRNL, IXON; Oflag clears OPOST; Lflag clears ECHO, ECHONL, ICANON, ISIG, IEXTEN; Cflag clears CSIZE, PARENB and sets CS8; VMIN=1, VTIME=0). [console.go#L169](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/console.go#L169)
- TERM-003 MUST: `Restore` restores input then output saved states and clears them, so a second `Restore` is a no-op. [console.go#L183](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/console.go#L183)
- TERM-004 MUST: `NewConsole` defaults nil input/output/env to stdin/stdout/process env. [console.go#L119](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/console.go#L119)
- TERM-005 MUST: `ControllingConsole` opens `/dev/tty` for read and write (`OpenTTY`) on Unix. [tty_unix.go#L15](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/tty_unix.go#L15)
- TERM-006 MUST: `GetWinsize` returns cols, rows and pixel sizes via `TIOCGWINSZ`. [console.go#L213](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/console.go#L213)
- TERM-007 MUST: `Environ.Getenv` returns the LAST matching `KEY=` entry (later entries override). [environ.go#L14](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/environ.go#L14)
- TERM-008 SHOULD: Suspend sends SIGTSTP to the process group and blocks until SIGCONT. [tty_unix.go#L23](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/tty_unix.go#L23)
- TERM-009 MUST: Hard-tab cursor optimization is enabled only if termios `oflag & TABDLY == TAB0`. [terminal_tabdly.go#L8](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_tabdly.go#L8)
- TERM-010 MUST: Backspace cursor optimization is enabled only if `lflag & BSDLY == BS0` (platforms without BSDLY: disabled). [terminal_bsdly.go#L8](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_bsdly.go#L8)
- TERM-011 MUST: When hard tabs are usable, `Restore` emits DECST8C (`CSI ? 5 W`) to reset tab stops every 8 columns. [terminal_screen.go#L723](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L723)
- TERM-012 MAY: `UV_DEBUG=<path>` enables renderer trace logging to that file. [terminal_screen.go#L69](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L69)

### 4.2 Terminal lifecycle and event loop

- TERM-013 MUST: Defaults: input buffer 4096 bytes, event (escape) timeout 100 ms, lookup table on, terminfo keys off; zero/negative values fall back to defaults. [terminal.go#L15](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L15)
- TERM-014 MUST: `Start` enters raw mode first and fails with a wrapped error if that fails. [terminal.go#L172](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L172)
- TERM-015 MUST: `Start` emits an initial `WindowSizeEvent` (only if cols>0 and rows>0) and `PixelSizeEvent` (only if pixel dims>0). [terminal.go#L264](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L264)
- TERM-016 MUST: On SIGWINCH, re-query the window size and emit the same events as TERM-015. [terminal.go#L285](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L285)
- TERM-017 MUST: `Start` writes the screen's `Restore` sequence and a DECRQM query for mode 2027 (`CSI ? 2027 $ p`), then flushes. [terminal.go#L309](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L309)
- TERM-018 MUST: A `ModeReportEvent` for mode 2027 with value set(1), reset(2) or permanently set(3) enables grapheme width (writes `CSI ? 2027 h`); values 0 and 4 do not. The event is still forwarded. [terminal.go#L331](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L331)
- TERM-019 MUST: An explicit `SetWidthMethod` by the application suppresses the mode-2027 negotiation. [terminal_screen.go#L181](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L181)
- TERM-020 MUST: Each read hands the decoder a private copy of the bytes; the read buffer is never aliased across reads. [terminal.go#L206](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L206)
- TERM-021 MUST: Bytes that do not yet form a complete event are kept; if no new bytes arrive before the timeout, the buffer is decoded with `expired=true` (lone ESC -> Escape key, partial CSI -> Unknown). [terminal.go#L242](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L242)
- TERM-022 MUST: `Stop` is idempotent and safe before `Start`; it cancels and closes the reader, stops SIGWINCH delivery, writes `Reset`, flushes, and restores the console (restoring even if flush fails). [terminal.go#L352](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L352)
- TERM-023 MUST: `Start` after `Stop` resumes (new reader, re-raw, `Restore` re-applies modes). [terminal.go#L349](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L349)
- TERM-024 MUST: `Stop` with input in flight must not crash (no use of freed reader). [terminal_stop_test.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_stop_test.go)
- TERM-025 MUST: `SendEvent` lets callers inject events into the same stream; it must not block after stop. [terminal.go#L384](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal.go#L384)
- TERM-026 SHOULD: `TerminalReader.StreamEvents` (standalone reader) uses 50 ms escape timeout and returns nil on EOF or cancel, flushing buffered bytes as expired. [terminal_reader.go#L27](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_reader.go#L27)

### 4.3 Cancelable reader / poll

- TERM-027 MUST: Poll reader supports `Read`, `Poll(timeout)` (negative = forever), `Cancel() -> Bool`, `Close`; a canceled read returns `ErrCanceled`. [poll.go#L17](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/poll.go#L17)
- TERM-028 MUST: Linux implementation uses epoll on the input fd plus a cancel pipe. [poll_linux.go#L18](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/poll_linux.go#L18)
- TERM-029 MUST: Non-file readers (e.g. pipes/buffers in tests) use a fallback reader that is safe under concurrent `Cancel`. [poll_fallback.go#L11](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/poll_fallback.go#L11)
- TERM-030 SHOULD: BSD/macOS use kqueue, other Unix use select (the Mojo port MAY use `poll(2)` everywhere). [poll_bsd.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/poll_bsd.go)

### 4.4 Input decoding: dispatch and controls

- TERM-031 MUST: Empty buffer decodes to (0, nothing). [decoder.go#L234](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L234)
- TERM-032 MUST: Lone `ESC` -> `KeyPress{Code: Escape}`. [decoder.go#L241](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L241)
- TERM-033 MUST: `ESC O`, `ESC P`, `ESC [`, `ESC ]`, `ESC _`, `ESC ^`, `ESC X` dispatch to SS3, DCS, CSI, OSC, APC, PM, SOS parsers; 8-bit C1 introducers (0x8F, 0x90, 0x9B, 0x9D, 0x9F, 0x9E, 0x98) dispatch the same. [decoder.go#L246](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L246)
- TERM-034 MUST: `ESC` + any other decodable key yields that key with `ModAlt` added and `Text` cleared; otherwise a lone Escape (1 byte consumed). [decoder.go#L262](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L262)
- TERM-035 MUST: Two-byte `ESC [`, `ESC O`, `ESC ]`, `ESC P`, `ESC _` with nothing after decode as alt+`[`, alt+shift+`o`, alt+`]`, alt+shift+`p`, alt+`_` respectively (once the timeout expires). [decoder.go#L700](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L700)
- TERM-036 MUST: Bytes 0x80-0x9F not otherwise handled decode as `ctrl+alt+<b-0x40>`. [decoder.go#L289](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L289)
- TERM-037 MUST: NUL -> ctrl+space (or ctrl+@ with legacy CtrlAt flag). [decoder.go#L1132](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1132)
- TERM-038 MUST: HT -> Tab (ctrl+i with CtrlI flag); CR -> Enter (ctrl+m with CtrlM); ESC -> Escape (ctrl+[ with CtrlOpenBracket). [decoder.go#L1139](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1139)
- TERM-039 MUST: DEL (0x7F) -> Backspace; with Backspace flag -> Delete. BS (0x08) -> ctrl+h. [decoder.go#L1137](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1137)
- TERM-040 MUST: SP -> `KeyPress{Code: Space, Text: " "}`. [decoder.go#L1159](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1159)
- TERM-041 MUST: Other C0 bytes 0x01-0x1A -> ctrl+(byte+0x60); 0x1C-0x1F -> ctrl+(byte+0x40) (`\`, `]`, `^`, `_`). [decoder.go#L1162](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1162)
- TERM-042 MUST: `LegacyKeyEncoding` builder methods set/clear exactly one flag each: CtrlAt, CtrlI, CtrlM, CtrlOpenBracket, Backspace, Find, Select, FKeys. [decoder.go#L105](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L105)
- TERM-043 MUST: Printable ASCII byte -> `KeyPress{Code, Text}`; uppercase letters become lowercase `Code`, `ShiftedCode` = uppercase, `ModShift`, `Text` = uppercase. [decoder.go#L1095](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1095)
- TERM-044 MUST: UTF-8 input is decoded one grapheme cluster per event; multi-rune clusters use `Code = KeyExtended` and `Text` = cluster. [decoder.go#L1112](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1112)
- TERM-045 MUST: Invalid UTF-8 lead byte -> `UnknownEvent` of 1 byte. [decoder.go#L1108](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1108)

### 4.5 CSI / SS3 keys, legacy and xterm

- TERM-046 MUST: CSI parameters: up to 32 params, `:` marks sub-parameters (HasMore), missing params default per use; prefix `<=>?` and intermediates `$ + !` etc. form the command key. [decoder.go#L301](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L301)
- TERM-047 MUST: An incomplete CSI (no final byte) returns `UnknownEvent` covering what was read, so the scanner waits for more bytes unless expired. [decoder.go#L361](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L361)
- TERM-048 MUST: `CSI A/B/C/D` -> Up/Down/Right/Left; `E` Begin; `F` End; `H` Home; `P/Q/R/S` F1-F4; `Z` -> shift+Tab; lowercase `a-d` -> shift+arrows (rxvt). [decoder.go#L469](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L469)
- TERM-049 MUST: `CSI 1 ; <m> X` adds modifiers `m-1` (xterm mod encoding: 1 shift, 2 alt, 4 ctrl, 8 meta). [decoder.go#L489](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L489)
- TERM-050 MUST: `CSI <n> ~` maps VT220 keys: 1 Home (Find with flag), 2 Insert, 3 Delete, 4 End (Select with flag), 5 PgUp, 6 PgDn, 7 Home, 8 End, 11-15 F1-F5, 17-21 F6-F10, 23-24 F11-F12, 25-34 F13-F20; `^` and `@` finals add ctrl / ctrl+shift (rxvt). [decoder.go#L575](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L575)
- TERM-051 MUST: `CSI @`, `CSI ^`, `CSI ~` with no params -> `UnknownCsiEvent`. [decoder.go#L544](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L544)
- TERM-052 MUST: SS3 `A-D/E/F/H/P-S` as CSI; `SS3 M` keypad Enter; `SS3 X` keypad =; `SS3 j..y` keypad `* + , - . / 0-9`; numeric prefix is a modifier. [decoder.go#L733](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L733)
- TERM-053 MUST: `CSI R` with exactly 2 params is a cursor position report; if row==1 and col-1 <= 15 it is ambiguous and yields BOTH `KeyPress{F3, Mod: col-1}` and `CursorPosition`. [decoder.go#L444](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L444)
- TERM-054 MUST: DECXCPR `CSI ? row ; col [; page] R` -> unambiguous `CursorPosition{X: col-1, Y: row-1}`. [decoder.go#L403](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L403)
- TERM-055 MUST: xterm modifyOtherKeys `CSI 27 ; <mod> ; <code> ~` (exactly 3 params) -> key with `Mod = mod-1`; BS/DEL->Backspace, HT->Tab, CR->Enter, ESC->Escape; `Text` set only when mod <= shift. [decoder.go#L1174](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1174)
- TERM-056 MUST: `CSI > 4 ; <v> m` -> `ModifyOtherKeysEvent{v}` (report of XTQMODKEYS). [decoder.go#L417](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L417)
- TERM-057 MUST: A lookup table keyed by full sequence (built from xterm defaults + legacy flags, optionally terminfo) is consulted first for buffers starting with ESC longer than 2 bytes, and again for unknown sequences after expiry. [terminal_reader.go#L275](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_reader.go#L275)
- TERM-058 SHOULD: Terminfo-derived keys are opt-in (`UseTerminfoKeys`); without them F13-F63 are mapped to modified F1-F12 unless the FKeys flag is set. [key_table.go#L396](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/key_table.go#L396)

### 4.6 Kitty keyboard protocol

- TERM-059 MUST: `CSI code[:shifted[:base]] ; mods[:event] ; text u` parses into Key: code via `kittyKeyMap` (functional keys 57344+...) or the code point; invalid runes -> U+FFFD. [decoder.go#L1393](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1393)
- TERM-060 MUST: Kitty modifiers are `mods-1` bitfield shift=1 alt=2 ctrl=4 super=8 hyper=16 meta=32 caps=64 num=128, mapped to UV `ModShift/ModAlt/ModCtrl/ModSuper/ModHyper/ModMeta/ModCapsLock/ModNumLock`. [decoder.go#L1340](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1340)
- TERM-061 MUST: event type 2 sets `IsRepeat`; 3 yields `KeyReleaseEvent`. [decoder.go#L1456](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1456)
- TERM-062 MUST: Text is cleared when any modifier other than shift is present; the third field appends text code points. [decoder.go#L1452](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1452)
- TERM-063 MUST: When no text: keypad keys produce their character, and printable codes produce text (shifted code if present, else upper-case under shift/caps, else lower-case), ignoring NumLock. [decoder.go#L1485](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1485)
- TERM-064 MUST: `CSI <n> ~` / `CSI 1 ; m:e X` with kitty event-type sub-parameter also produce repeat/release events. [decoder.go#L1534](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1534)
- TERM-065 MUST: `CSI ? <flags> u` -> `KeyboardEnhancementsEvent{flags}` (missing -> -1). [decoder.go#L399](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L399)
- TERM-066 MUST: `KeyboardEnhancements.Flags()` maps disambiguate=1, event types=2, alternate keys=4, all-as-escapes=8, associated text=16; `NewKeyboardEnhancements(flags<=0)` is empty and only reads bits 1 and 2. [uv.go#L182](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/uv.go#L182)
- TERM-067 MUST: Enabling enhancements writes `CSI = <flags> ; 1 u`; Reset writes `CSI = 0 ; 1 u` (and also before leaving alt screen). [terminal_screen.go#L652](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L652)
- TERM-068 MUST: Keystroke/String: `String()` returns Text unless empty or `" "`, else `Keystroke()`; modifier order ctrl, alt, shift, meta, hyper, super; modifier names omitted when the key itself is that modifier; space -> "space"; BaseCode preferred over Code. [key.go#L391](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/key.go#L391)
- TERM-069 MUST: `MatchString("ctrl+a", ...)` parses `+`-separated modifiers and key names; a printable spec with only shift/caps also matches by Text (e.g. "shift+a" matches Text "A"). [key.go#L324](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/key.go#L324)

### 4.7 Mouse

- TERM-070 MUST: SGR mouse `CSI < b ; x ; y M|m` (exactly 3 params); coordinates are 1-based on wire, 0-based in events. [decoder.go#L1593](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1593)
- TERM-071 MUST: Button byte bits: 0-1 button, 4 shift, 8 alt, 16 ctrl, 32 motion, 64 wheel (up/down/left/right), 128 extra buttons (backward/forward/10/11). [decoder.go#L1661](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1661)
- TERM-072 MUST: Wheel -> `MouseWheelEvent` (never release); motion bit -> `MouseMotionEvent` even with `m` final (Windows Terminal); else `m` -> release, `M` -> click. [decoder.go#L1613](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1613)
- TERM-073 MUST: X10 mouse `CSI M Cb Cx Cy` consumes 3 raw bytes after `M`, subtracts 32 (+1) from each; button 3 means release with `MouseNone`; if fewer than 3 bytes follow, -> UnknownCsi. [decoder.go#L1635](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1635)
- TERM-074 MUST: Mouse modes: None resets 9/1000/1002/1003; Press=9, Click=1000, Drag=1002, Motion=1003. [uv.go#L305](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/uv.go#L305)
- TERM-075 MUST: Encodings: Legacy resets 1006/1015/1016; SGR=1006; SGRPixel=1016. [uv.go#L333](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/uv.go#L333)
- TERM-076 MUST: `MousePixelToCell` scales by `col/xpixel`, `row/ypixel`, yielding 0 when pixel size is 0. [mouse.go#L135](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/mouse.go#L135)
- TERM-077 SHOULD: `Mouse.String()` renders e.g. `ctrl+alt+shift+left`, `wheelup`. [mouse.go#L101](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/mouse.go#L101)

### 4.8 Paste, focus, scheme

- TERM-078 MUST: `CSI 200 ~` starts paste accumulation, `CSI 201 ~` ends it and emits one `PasteEvent` with the accumulated text; invalid UTF-8 runes are dropped. [terminal_reader.go#L340](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_reader.go#L340)
- TERM-079 MUST: Inside a paste, key events contribute their Text; non-text escape sequences contribute their raw bytes; other events are discarded. [terminal_reader.go#L285](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_reader.go#L285)
- TERM-080 MUST: Inside a paste, a possibly-incomplete escape/unknown sequence waits for more input unless expired. [terminal_reader.go#L311](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_reader.go#L311)
- TERM-081 MUST: `PasteStartEvent`/`PasteEndEvent` are also delivered (Bubble Tea consumes them). [decoder.go#L560](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L560)
- TERM-082 MUST: Bracketed paste enable/disable: `CSI ? 2004 h/l`. [uv.go#L288](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/uv.go#L288)
- TERM-083 MUST: `CSI I` -> Focus, `CSI O` -> Blur. [decoder.go#L440](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L440)
- TERM-084 MUST: `CSI ? 997 ; 1 n` -> DarkColorScheme; `; 2 n` -> LightColorScheme. [decoder.go#L428](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L428)

### 4.9 Terminal replies (OSC/DCS/CSI/APC)

- TERM-085 MUST: OSC terminates at BEL, `ESC \`, or C1 ST; CAN/SUB cancel (ignored, consumed); ESC not followed by `\` cancels the sequence. [decoder.go#L801](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L801)
- TERM-086 MUST: Unterminated OSC/DCS/APC returns Unknown so the scanner waits; after expiry it is emitted as Unknown. [decoder.go#L806](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L806)
- TERM-087 MUST: OSC 10/11/12 replies parse XParseColor (`rgb:RRRR/GGGG/BBBB`, `#rrggbb`, etc.) into Foreground/Background/CursorColor events. [decoder.go#L837](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L837)
- TERM-088 MUST: Color events expose `IsDark()`: HSL lightness < 0.5; a nil color counts as dark. [decoder.go#L1785](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1785)
- TERM-089 MUST: OSC 52 `<sel>;<base64>` -> `ClipboardEvent{Selection, Content}`; malformed -> empty event; bad base64 -> raw content. [decoder.go#L843](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L843)
- TERM-090 MUST: OSC 7501 with data starting `?` -> `ProgramStatusSupportEvent`. [decoder.go#L857](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L857)
- TERM-091 MUST: Unrecognized OSC -> `UnknownOscEvent` with raw bytes. [decoder.go#L863](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L863)
- TERM-092 MUST: DA1 `CSI ? ... c` and DA2 `CSI > ... c` -> int lists (sub-params zeroed). [decoder.go#L1548](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1548)
- TERM-093 MUST: DA3 `DCS ! | <hex> ST` -> hex-decoded string; invalid hex -> UnknownDcs. [decoder.go#L1570](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1570)
- TERM-094 MUST: XTVERSION `DCS > | <text> ST` -> `TerminalVersionEvent`. [decoder.go#L1051](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1051)
- TERM-095 MUST: XTGETTCAP `DCS 1 + r <hexname>=<hexvalue>;... ST` -> `CapabilityEvent` with decoded `name=value`; `DCS 0 + r` (invalid) is not reported as a capability. [decoder.go#L1035](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1035)
- TERM-096 MUST: DECRPM `CSI ? mode ; value $ y` -> ModeReport (DEC); `CSI mode ; value $ y` -> ModeReport (ANSI). [decoder.go#L382](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L382)
- TERM-097 MUST: Window ops `CSI 4;h;w t` PixelSize, `CSI 6;h;w t` CellSize, `CSI 8;h;w t` WindowSize, `CSI 48;ch;cw;ph;pw t` -> WindowSize+PixelSize (in-band resize, mode 2048); other -> `WindowOpEvent{op,args}`. [decoder.go#L631](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L631)
- TERM-098 SHOULD: APC `G...` -> `KittyGraphicsEvent{options, payload}`; other APC, PM, SOS -> unknown/ignored. [decoder.go#L1062](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L1062)
- TERM-099 MUST: Win32 input mode `CSI Vk;Sc;Uc;Kd;Cs;Rc _` (exactly 6 params) decodes into key press/release via the Windows key mapping (all platforms, since ConPTY can send it). [decoder.go#L521](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L521)
- TERM-100 MUST: Unknown CSI -> `UnknownCsiEvent` with raw bytes; ignored (cancelled) sequences produce no event. [decoder.go#L696](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/decoder.go#L696)

### 4.10 Encoders for terminal modes

- TERM-101 MUST: `CursorShape.Encode(blink)`: block/underline/bar -> DECSCUSR 1/3/5 blinking, 2/4/6 steady. [cursor.go#L14](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/cursor.go#L14)
- TERM-102 MUST: Background/foreground/cursor colors set via OSC 11/10/12 with hex; reset via OSC 111/110/112. [uv.go#L218](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/uv.go#L218)
- TERM-103 MUST: Window title via OSC 2 (cleared with empty title on Reset). [uv.go#L446](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/uv.go#L446)
- TERM-104 SHOULD: Progress bar via OSC 9;4;state;value (states none/default/error/indeterminate/warning), reset on Reset. [uv.go#L355](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/uv.go#L355)
- TERM-105 MAY: Program status (OSC 7501) is restored on Start and deliberately NOT reset on Stop. [terminal_screen.go#L695](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L695)

### 4.11 Cell, style, link, width

- TERM-106 MUST: `EmptyCell` is `{" ", width 1}`; the zero Cell (`Content=""`, width 0) marks a wide-cell continuation placeholder. [cell.go#L12](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/cell.go#L12)
- TERM-107 MUST: `NewCell(method, s)` keeps only the first grapheme; `""` -> zero cell; `" "` -> EmptyCell; width from method. [cell.go#L35](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/cell.go#L35)
- TERM-108 MUST: Cell equality compares width, content, style (colors compared by RGBA) and link. [cell.go#L55](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/cell.go#L55)
- TERM-109 MUST: `IsZero` must terminate for any color value (no recursion/hang on self-referential colors). [cell_iszero_test.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/cell_iszero_test.go)
- TERM-110 MUST: Attributes: bold, faint, italic, blink, rapid blink, reverse, conceal, strikethrough; underline styles none/single/double/curly/dotted/dashed; underline color. [cell.go#L119](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/cell.go#L119)
- TERM-111 MUST: `Style.Diff(from)` emits the minimal SGR to go from `from` to `self`; a zero target emits `CSI m`. [cell.go#L264](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/cell.go#L264)
- TERM-112 MUST: `ConvertStyle`: TrueColor unchanged; ANSI/ANSI256 downsample colors; Ascii drops colors keeping attrs; NoTTY drops all style. `ConvertLink` drops links under NoTTY. [cell.go#L434](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/cell.go#L434)
- TERM-113 MUST: Hyperlinks are OSC 8 `ESC ] 8 ; params ; url ST`; closed with empty URL. [buffer.go#L176](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L176)
- TERM-114 MUST: Two width methods: wcwidth-style (per rune) and grapheme-cluster width (mode 2027); `StyledString` exposes both (`WcWidth`, `UnicodeWidth`). [styled.go#L72](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/styled.go#L72)
- TERM-115 MUST: Width results for emoji, ZWJ sequences, VS16, CJK and combining marks match `x/ansi` for each method (port the tables in `width_test.go`). [width_test.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/width_test.go)

### 4.12 Line / Buffer / RenderBuffer / Window

- TERM-116 MUST: `Line.Set` out of range is a no-op. [buffer.go#L41](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L41)
- TERM-117 MUST: Overwriting any column of an existing wide cell blanks all of that wide cell's columns (keeping its style). [buffer.go#L49](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L49)
- TERM-118 MUST: Setting nil writes EmptyCell. [buffer.go#L73](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L73)
- TERM-119 MUST: A wide cell that doesn't fit before the right edge is replaced by styled blanks up to the edge. [buffer.go#L80](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L80)
- TERM-120 MUST: A wide cell of width w writes w-1 zero placeholders after it. [buffer.go#L89](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L89)
- TERM-121 MUST: `Line.String()` skips placeholders and trims trailing spaces; `Line.Render()` emits SGR/OSC8 with resets and preserves trailing (including styled) spaces as written. [buffer.go#L111](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L111)
- TERM-122 MUST: `Buffer.Resize` preserves overlapping content; new cells are EmptyCell. [buffer.go#L325](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L325)
- TERM-123 MUST: `InsertLine/DeleteLine[Area]` and `InsertCell/DeleteCell[Area]` shift within the area and fill with the given cell (nil = EmptyCell), clamping n. [buffer.go#L456](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L456)
- TERM-124 MUST: `Fill/FillArea/Clear/ClearArea/Clone/CloneArea` behave on the intersection with bounds; zero-size areas are no-ops. [buffer.go#L360](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L360)
- TERM-125 MUST: `RenderBuffer` records per-line touched `[FirstCell, LastCell]` ranges on every mutation; `TouchedLines()` counts touched lines; touch list grows to cover every row. [buffer.go#L649](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L649)
- TERM-126 MUST: `Window` sub-windows share the parent buffer (views) or own one (windows) and translate coordinates by their origin; `MoveTo/MoveBy/Resize` supported. [window.go#L95](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/window.go#L95)
- TERM-127 MUST: `TrimSpace` trims trailing spaces per line of a rendered string. [buffer.go#L629](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/buffer.go#L629)

### 4.13 StyledString (ANSI string -> cells)

- TERM-128 MUST: `StyledString.Draw` parses SGR (including 38/48/58 with `;` and `:` forms) and OSC 8 into cell style/link while splitting graphemes. [styled.go#L336](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/styled.go#L336)
- TERM-129 MUST: OSC 8 URL may contain `;` (params are only before the first `;`). [styled.go#L442](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/styled.go#L442)
- TERM-130 MUST: Terminated APC/DCS/SOS/PM strings (ending `ESC \`) pass through attached to a cell with zero width impact; unterminated ones are dropped; 0x9C must not count as ST. [styled.go#L121](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/styled.go#L121)
- TERM-131 MUST: Combining marks attach to the previous cell; empty lines are preserved; content beyond area is clipped; `\n` advances row, `\r` resets column (inferred). [styled.go#L148](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/styled.go#L148)

### 4.14 Renderer: core diff

- TERM-132 MUST: `Render` is a no-op when nothing is touched, no pending clear, and no latched resize. [terminal_renderer.go#L1431](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1431)
- TERM-133 MUST: The cursor model starts at (-1,-1) forcing an absolute move (inline: first move emits `\r`). [terminal_renderer.go#L177](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L177)
- TERM-134 MUST: Only touched or damaged rows are painted; painted rows copy into the model; touch records reset after render. [terminal_renderer.go#L1518](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1518)
- TERM-135 MUST: `transformLine` finds first/last differing cells, optionally using EL1 (`CSI 1 K`) for leading blanks and EL0 (`CSI K`) for trailing blanks when cheaper. [terminal_renderer.go#L953](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L953)
- TERM-136 MUST: Clearing sequences (EL/ED/ECH) are used only with "clearable" blanks: single space, width 1, no underline, no reverse/conceal/strike, no link (assumes BCE). [terminal_renderer.go#L626](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L626)
- TERM-137 MUST: Runs of equal clearable cells longer than `len(ECH)+len(CUP)` use ECH (`CSI n X`) when the cap is present. [terminal_renderer.go#L672](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L672)
- TERM-138 MUST: Runs of equal printable-ASCII cells longer than `len(REP)` use REP (`CSI n b`) when the cap is present; avoid wrap by writing the final cell explicitly at the margin. [terminal_renderer.go#L683](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L683)
- TERM-139 MUST: Inserted content shifts with ICH (`CSI n @`) if available, else IRM (`CSI 4 h ... CSI 4 l`). [terminal_renderer.go#L804](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L804)
- TERM-140 MUST: Removed content uses DCH (`CSI n P`) when cheaper than repainting + EL0. [terminal_renderer.go#L1135](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1135)
- TERM-141 MUST: Trailing all-blank rows that changed are cleared with ED0 (`CSI J`) from the first such row (never a row earlier). [terminal_renderer.go#L1211](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1211)
- TERM-142 MUST: Pen updates use `Style.Diff` on profile-converted styles; if target is zero and diff is longer than `CSI m`, emit `CSI m`; link changes emit OSC 8. [terminal_renderer.go#L597](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L597)
- TERM-143 MUST: Hyperlinks are re-opened on each row they span (no reliance on OSC 8 state across cursor moves). [terminal_renderer_test.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer_test.go) (TestRendererHyperlinkReopensOnEachRow)
- TERM-144 MUST: After the frame, the pen is reset (`updatePen(nil)`). [terminal_renderer.go#L1532](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1532)
- TERM-145 MUST: Zero-width placeholder cells are never written. [terminal_renderer.go#L551](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L551)
- TERM-146 MUST: Writing at the last column sets a phantom (pending-wrap) state; the next cell write wraps the model cursor to (0, y+1). [terminal_renderer.go#L540](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L540)
- TERM-147 MUST: Fullscreen lower-right cell is written with autowrap off (`CSI ? 7 l ... CSI ? 7 h`) and cursor X unchanged; multi-codepoint clusters keep autowrap on and emit `\r` to cancel the pending wrap. [terminal_renderer.go#L512](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L512)
- TERM-148 MUST: The renderer never terminates in an infinite loop on zero cells (`TestTransformLine_IsZeroInfiniteLoop`). [transformline_bug_test.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/transformline_bug_test.go)

### 4.15 Renderer: cursor movement

- TERM-149 MUST: Absolute CUP is used when the position is unknown or the move is "not local": `tx > 7 && tx < cols-8 && |dy|+|dx| > 7`. [terminal_renderer.go#L1611](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1611)
- TERM-150 MUST: Otherwise choose the shortest of: relative from current, `\r` + relative, and (non-relative mode) `CSI H` + relative, over allowed combinations of hard-tab and backspace use. [terminal_renderer.go#L1781](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1781)
- TERM-151 MUST: Vertical: VPA when available and not in relative mode; CUD/CUU if shorter; in inline mode or when cheaper, `\n` repeated for down moves; single-row up uses RI (`ESC M`). [terminal_renderer.go#L1628](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1628)
- TERM-152 MUST: Horizontal: HPA/CHA when available, CUF/CUB, HT/CBT with tab stops, BS when enabled, or overwrite by re-emitting identical cells from the new buffer when cheaper (pen must match). [terminal_renderer.go#L1677](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1677)
- TERM-153 MUST: Relative-cursor (inline) mode never uses absolute positioning (CUP/VPA/`CSI H`). [terminal_renderer.go#L1785](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1785)
- TERM-154 MUST: Capabilities by `TERM` prefix: contour/foot/ghostty/kitty/rio/st/tmux/wezterm and xterm-ghostty/xterm-kitty/xterm-rio -> all; xterm* -> all minus HPA, CHT, REP; alacritty -> all minus CHT; screen -> all minus REP; linux -> VPA, CHA, HPA, ECH, ICH; others -> none. [terminal_renderer.go#L1855](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1855)
- TERM-155 MUST: `MoveTo(x,y)` emits the optimal movement without a buffer (no overwrite). [terminal_renderer.go#L1603](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1603)
- TERM-156 MUST: `SetMapNewline(true)` makes `\n` imply column 0 in the model (ONLCR). [terminal_renderer.go#L207](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L207)

### 4.16 Renderer: scroll optimization (fullscreen only)

- TERM-157 MUST: Scroll optimization runs only when enabled AND fullscreen. [terminal_renderer.go#L1505](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1505)
- TERM-158 MUST: Lines are hashed; `updateHashmap` matches unique old/new hashes, grows hunks around them, and discards moves that are not cost-effective (Heckel-style, ncurses `hashmap.c`). [terminal_renderer_hashmap.go#L27](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer_hashmap.go#L27)
- TERM-159 MUST: Cost model: count of differing cells; a move is taken iff cost-before >= cost-after. [terminal_renderer_hashmap.go#L235](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer_hashmap.go#L235)
- TERM-160 MUST: Two passes: top-down for up-shifts, bottom-up for down-shifts, grouping contiguous lines with equal shift. [terminal_renderer_hardscroll.go#L11](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer_hardscroll.go#L11)
- TERM-161 MUST: Scrolling uses DECSTBM + SU/SD (or LF/RI at margins) when available, else DL/IL pair (`scrollIdl`); the model buffer is scrolled identically and moved rows are marked damaged. [terminal_renderer_hardscroll.go#L71](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer_hardscroll.go#L71)
- TERM-162 MUST: Scroll region is reset after use (`CSI r`) (inferred). [terminal_renderer_hardscroll.go#L155](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer_hardscroll.go#L155)

### 4.17 Renderer: size, inline vs fullscreen, drift

- TERM-163 MUST: `Resize(w,h)` latches `termResized` only if a previous non-zero size differs; non-relative mode invalidates the cursor to (-1,-1). [terminal_renderer.go#L1556](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1556)
- TERM-164 MUST: On latched resize: fullscreen -> full clear (CSI H + CSI 2J) and repaint; inline -> repaint all rows of the frame. [terminal_renderer.go#L1356](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1356)
- TERM-165 MUST: A resize with no touched lines still repaints. [terminal_renderer_test.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer_test.go) (TestRendererRepaintsAResizeWithNoTouches)
- TERM-166 MUST: Frame size change discards line hashes and damages all rows; fullscreen clears. [terminal_renderer.go#L1365](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1365)
- TERM-167 MUST: Inline frame shrinking in height erases from the first given-up row to the bottom (ED0), leaving its own rows alone, also across a width change. [terminal_renderer.go#L1475](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1475)
- TERM-168 MUST: Inline frame that collapses to 0 rows does not erase above its origin. [terminal_renderer_test.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer_test.go) (TestRendererInlineCollapseStaysBelowItsOrigin)
- TERM-169 MUST: Inline frame resize leaves the cursor at the frame's last row (`move(0, h-1)`). [terminal_renderer.go#L1526](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1526)
- TERM-170 MUST: A row is "drift-prone" if it holds a wide cell or a cell whose width under the active method differs from wcwidth; ASCII cells short-circuit. [terminal_renderer.go#L841](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L841)
- TERM-171 MUST: Drift rows are repainted (EL0 then cells), not diffed; without grapheme-width negotiation they are painted with autowrap off and the cursor re-anchored absolutely afterward. [terminal_renderer.go#L866](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L866)
- TERM-172 MUST: Repaint clips a wide cell that would cross the right margin, and records the clipped tail as zero in the model. [terminal_renderer.go#L888](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L888)
- TERM-173 MUST: Inline width change repaints rows previously marked drift-prone. [terminal_renderer.go#L1382](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1382)
- TERM-174 MUST: Render allocations do not scale with screen height on steady frames (damage slice reused). [terminal_renderer.go#L1410](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1410)
- TERM-175 MUST: `Redraw` = erase + render; `Erase` marks a full clear for next render (fullscreen: CSI H CSI 2J; inline: ED0 from row 0). [terminal_renderer.go#L1279](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1279)
- TERM-176 MUST: `PrependString` (inline) moves to the last row, emits enough `\n` to scroll (accounting for wrapped long lines), moves to top, IL(n) and writes lines with `\r\n`; prepended lines are unmanaged. [terminal_renderer.go#L350](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L350)
- TERM-177 MUST: `TerminalScreen.InsertAbove` writes directly (unbuffered) with `\r`, CUD, newlines, CUU, IL, lines + EL0 + `\r\n`, and sets model cursor (0,0); empty content is a no-op. [terminal_screen.go#L817](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L817)

### 4.18 TerminalScreen: alt screen, cursor, sync, flush

- TERM-178 MUST: Default mode is inline: not fullscreen, relative cursor, cursor hidden initially. [terminal_screen.go#L63](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L63)
- TERM-179 MUST: `EnterAltScreen` writes `CSI ? 1049 h`, re-asserts cursor visibility and kitty flags, and (once) saves the cursor model, erases, sets fullscreen, absolute cursor. [terminal_screen.go#L316](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L316)
- TERM-180 MUST: `ExitAltScreen` writes `CSI ? 1049 l`, re-asserts cursor visibility and kitty flags, restores saved cursor model, erases, inline + relative cursor. [terminal_screen.go#L343](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L343)
- TERM-181 MUST: `Flush`: if cursor visible with non-negative position, move there; else in inline mode, if cursor X >= width-1 move to column 0 of the same row. [terminal_screen.go#L253](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L253)
- TERM-182 MUST: With synchronized updates (mode 2026) enabled and non-empty output, wrap the output in `CSI ? 2026 h` ... `CSI ? 2026 l`; otherwise, if cursor visible, wrap in `CSI ? 25 l` ... `CSI ? 25 h`. Empty output writes nothing extra. [terminal_screen.go#L270](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L270)
- TERM-183 MUST: `Render` copies non-zero window cells into the render buffer stepping by cell width (min 1), then renders. [terminal_screen.go#L230](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L230)
- TERM-184 MUST: `Display(d)` clears the window, draws `d` over full bounds, renders and flushes; nil drawable re-renders only. [terminal_screen.go#L216](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L216)
- TERM-185 MUST: `Reset` (for stop/suspend) writes in order: kitty pop (if alt), `CSI ? 1049 l` (if alt), kitty `CSI = 0;1 u`, mouse off, mouse encoding legacy, show cursor (unless hidden explicitly), DECSCUSR 0 if non-default shape, OSC 112/111/110 if set, `CSI ? 2004 l` if paste, empty title if set, progress reset; then moves the cursor to the last row. [terminal_screen.go#L648](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L648)
- TERM-186 MUST: `Restore` re-applies all of the above from stored state then renders. [terminal_screen.go#L720](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L720)
- TERM-187 MUST: Setters (`SetMouseMode`, `SetCursorStyle`, colors, title, paste, kitty, progress) store state and queue the sequence only when changed (inferred; port `TestTerminalScreen*`). [terminal_screen.go#L510](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L510)
- TERM-188 MUST: `TerminalScreen.Resize` resizes window, render buffer and renderer (tab stops). [terminal_screen.go#L204](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L204)
- TERM-189 MUST: Color profile is detected from output + env (`NO_COLOR`, `CLICOLOR_FORCE`, `COLORTERM`, `TERM`, non-tty -> NoTTY) and overridable. [terminal_screen.go#L62](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_screen.go#L62)

### 4.19 Tab stops

- TERM-190 MUST: Default interval 8; `IsStop`, `Next`, `Prev`, `Find(col, delta)` clamp to [0, width-1]; `Set/Reset/Clear`; `Resize` extends with default stops. [tabstop.go#L4](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/tabstop.go#L4)

### 4.20 Windows (aside)

- TERM-191 SHOULD: On Windows, raw mode also enables `ENABLE_VIRTUAL_TERMINAL_INPUT` on input and VT processing on output. [terminal_windows.go#L13](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_windows.go#L13)
- TERM-192 SHOULD: Windows reader reads console input records and serializes them to win32-input-mode CSI sequences decoded by TERM-099; resize events come from the input record stream. [terminal_reader_windows.go](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_reader_windows.go)
- TERM-193 SHOULD: Scroll optimization is disabled on Windows (DECSTBM bug in Windows Terminal). [terminal_renderer.go#L1500](https://github.com/charmbracelet/ultraviolet/blob/a45b7c86333f9dfedb95f81064e80259b02937f0/terminal_renderer.go#L1500)

## 5. Test plan

**Unit (pure, no tty):** decoder, scanner, key strings, cell/line/buffer, style diff, width, tab stops, renderer (renderer writes into a byte buffer; assertions compare exact bytes).

**Golden process** (Go cannot run here; done once on a dev box): add a tiny Go program under the Mojo repo's `tools/golden/` that imports UV @ pinned SHA, iterates over a JSON case file (input bytes -> events; frame sequences -> renderer output bytes for given TERM/size/mode), and writes `testdata/*.golden` (hex-escaped). Commit goldens; Mojo tests load them. Regenerate only when bumping the upstream pin.

**Upstream tests to port (by file):**
- `key_test.go`: TestParseSequence (the big table: the primary decoder spec), TestSplitReads, TestReadLongInput, TestReadInput, TestEmptyBufferDecode, TestFocus, TestBlur, TestParseX10MouseDownEvent, TestParseSGRMouseEvent, TestMousePixelToCell, TestMatchStrings, TestKeyMatchString, TestSplitSequences, TestKeystroke, TestKeystrokeCoverage, TestKeyString, TestKeyStringMore, TestMouseEvent_String; FuzzParseSequence (port as random-bytes property test: never crashes, always consumes >=1 byte).
- `decoder_test.go`: TestLegacyKeyEncodingMethods, TestDeviceAttributesParsing, TestParseTermcap, TestParseUtf8, TestParseControl, TestHelperFunctions (HSL/isDark), TestWin32Functions.
- `event_test.go`: all (event String/Bounds/Contains/IsDark).
- `cell_test.go`, `cell_iszero_test.go`: TestConvertStyle, TestConvertLink, TestStyleDiff, IsZero non-hang.
- `buffer_test.go`: all 11 incl. TestRenderLinePreservesStyledTrailingSpaces, TestRenderLineWideCellTail.
- `width_test.go`, `grapheme_width_test.go`, `widecell_placeholder_test.go`, `styled_test.go` (all 7), `tabstop_test.go` (all 5), `cursor_test.go`, `programstatus_test.go`, `border_test.go`.
- `terminal_renderer_test.go` (all ~70; highest value): TestRendererCursorMovementOptimizations, TestRendererRepeatCharacterOptimization, TestRendererEraseCharacterOptimization, TestRendererLineClearingOptimizations, TestRendererScrollOptimization, TestRendererPhantomCursor, TestRendererCornerClusterLeavesNoPendingWrap, TestRendererInline* (6), TestRendererFullscreenShrinkRepaints, TestRendererNoWrapOnDriftLine, TestRendererHyperlinkReopensOnEachRow, TestRendererEnterExitAltScreen, TestRendererRepaintsAResizeWithNoTouches, TestRendererClearsRowsAFrameGotBack, TestRenderAllocationsDoNotFollowScreenHeight (as an allocation-count check if feasible).
- `terminal_renderer_output_test.go`: TestRendererOutput, TestRendererWideCellReanchor.
- `transformline_bug_test.go`, `terminal_test.go` (TestStopBeforeStart, TestStopIdempotent, TestSupportsBackspace, TestSupportsHardTabs), `terminal_stop_test.go`, `terminal_input_test.go`, `poll_*_test.go`, `cancelreader_test.go`.
- `screen/screen_test.go`, `layout/layout_test.go` if `screen`/`layout` are ported (see §6).

**Model-checking (strongly recommended):** port the idea of `internal/conformance`: feed renderer output into a VT emulator and compare the resulting screen to the intended frame, over random frame sequences (resize, wide chars, styles). In Mojo, use a small built-in VT model (sufficient subset: CUP/CUx/VPA/HPA/CHA/EL/ED/ECH/REP/ICH/DCH/IL/DL/DECSTBM/SU/SD/RI/autowrap/pending-wrap) as oracle; optionally cross-check against libghostty-vt via FFI later.

**PTY tests:** spawn the binary under a pty (Python `pty` driver as in mojotui `scripts/test-pty.py`): verify raw mode on start and termios restored after normal exit, after SIGINT-equivalent stop, and after a panic/raise; verify SIGWINCH (`TIOCSWINSZ` on master) yields WindowSize; verify `Reset` bytes on exit (`CSI ? 1049 l`, `CSI ? 25 h`, mouse off, paste off).

## 6. Non-goals / deferred, open questions

**Non-goals (v0):** Windows console backend (TERM-191..193 kept as reference only); terminfo database parsing (`UseTerminfoKeys`); Kitty graphics; `layout/` constraint solver (Cassowary in `internal/casso`) - defer to the components spec; `screen/` Context helpers (thin convenience API); X10 UTF-8/urxvt mouse encodings (not supported upstream either); BSD kqueue specifics.

**Open questions:**
1. Grapheme segmentation + width tables: implement UAX #29 + East Asian Width in Mojo ourselves, or FFI to a C library (utf8proc)? Width parity with `x/ansi` is load-bearing for the renderer (drift logic, TERM-170).
2. Event type: closed `Variant` (proposed) vs. trait objects. A closed Variant means Bubble Tea app messages must be a separate type (see 02-runtime).
3. Threading: single-threaded poll reactor (proposed) vs. threads; affects how Bubble Tea commands run concurrently. **Decided: threads (README D4).**
4. Is the full ncurses-style optimizer (hashmap + hardscroll + overwrite moves) needed in v0, or ship a simpler line-diff renderer behind the same API first and add optimizations behind golden tests? (Recommend: line diff + EL/ECH first; scroll optim later.)
5. Color/profile detection and `x/ansi` SGR builder: shared module with Lip Gloss spec (01) - who owns it?
