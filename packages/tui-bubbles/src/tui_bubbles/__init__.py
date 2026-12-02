"""tui-bubbles: Ready-made components for Tea applications.

A collection of reusable, composable components:

Utilities (non-visual):
  - key: Key bindings with help text
  - runeutil: Unicode rune sanitizer
  - memoization: LRU cache for expensive computations

Leaf components (18 components, 3.5k LOC):
  - cursor: Virtual text cursor
  - spinner: Animated loading spinner
  - timer: Countdown timer
  - stopwatch: Elapsed time tracker
  - progress: Progress bar with spring animation
  - paginator: Pagination control
  - help: Keyboard help view
  - viewport: Scrollable content view
  - filepicker: Directory/file browser

Composite components (3 components, 5k LOC):
  - textinput: Single-line text input (uses cursor)
  - textarea: Multi-line text editor (uses cursor, viewport, memoization)
  - table: Data table with scrolling (uses viewport, help)
  - tree: Hierarchical tree view (uses viewport, help)
  - list: Filtered, paginated list (uses spinner, paginator, textinput, help)

This is a documentation stub for the Mojo implementation in src/bubbles.
The actual components are implemented in Mojo (10.8k LOC).

Mojo status: In progress (utilities + leaf components)
Python wrapper: Documentation only

Dependencies:
  - tui.style (styling)
  - tui.tea (runtime)
  - tui.harmonica (progress spring animation)
  - upstream/fuzzy (list filtering)

Refer to the spec for details:
  spec/03-components.md (354 requirements)
"""

__doc__ = __doc__
