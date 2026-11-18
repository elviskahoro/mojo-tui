"""tui.binding: the shared mutable cell (README D15).

One `Binding[T]` type used by both `tui.huh` forms (04 §4.5, the D15
default) and `tui.pflag` (10 §3.1): Go's `*T` out-parameters
(`IntVar(&x, ...)`, huh's `Value(&x)`) become a reference-counted cell that
the library and the caller both hold. Copies share storage; the cell is
destroyed when the last handle drops.

Toolchain notes (Mojo 1.2.0, see docs/decisions/w5-8-pflag-flagset.md):

- The cell is an `ArcPointer[T]`: one pointer word, no inline heap data.
  This is deliberate — the W0.2 spike proved that values whose fields own
  heap data (e.g. `String`) are silently corrupted when moved across a
  generic-function instantiation boundary, while pointer-only payloads
  survive. Everything that crosses a generic boundary in this package is
  therefore pointer-shaped.
- `Binding` is `Copyable` (copies share the cell) but not
  `ImplicitlyCopyable`, so ownership stays explicit at call sites.
"""

from std.memory import ArcPointer


struct Binding[T: Copyable & Deinitable](Copyable, Movable):
    """A shared mutable cell holding one `T` (README D15)."""

    var _cell: ArcPointer[Self.T]

    def __init__(out self, var initial: Self.T):
        self._cell = ArcPointer[Self.T](initial^)

    def __getitem__(self) -> ref[self._cell] Self.T:
        """Read/write the current value (`binding[]`).

        Takes a borrowed `self` on purpose: `ArcPointer.__getitem__` gives a
        mutable reference from a borrowed holder (interior mutability), so a
        value struct whose only field is a `Binding` can implement `set()`
        on a borrowed `self` — no `Variant` mutation needed.
        """
        return self._cell[]

    def __setitem__(self, var value: Self.T):
        """Overwrite the shared cell (`binding[] = x`). Borrowed `self`:
        the write goes through `ArcPointer.__setitem__`'s interior
        mutability, so any holder (borrowed or owned) can write."""
        self._cell[] = value^

    def get(self) raises -> Self.T:
        """Copy the current value out of the cell."""
        return self._cell[].copy()
