"""tui-style: Terminal styling and layout (Lipgloss port).

Provides rich terminal styling with support for colors, gradients, borders,
padding, margins, alignment, and advanced layout features.

This is a documentation stub for the Mojo implementation in src/style.
The actual styling engine is implemented in Mojo and compiled separately.

Key types (Mojo implementation):
- Style: immutable value type for composable styling
- Color: RGB/ANSI color representation
- Border: border styles (normal, rounded, double, ascii, etc.)
- Position: alignment position (0.0 .. 1.0)

Key functions (Mojo implementation):
- join_horizontal / join_vertical: combine styled strings
- place: position text in a container
- render: apply style to text, emit ANSI codes

Example (pseudo-code, actual API in Mojo):

    from tui import style

    # Create a styled string
    s = style.Style()
    s = s.foreground(style.Color.from_hex("#FF0000"))
    s = s.bold()
    s = s.border(style.normal_border())
    s = s.padding(1, 2)  # top/bottom, left/right

    styled_text = s.render("Hello, World!")
    print(styled_text)

Status:
- Mojo implementation: src/style/ (10k LOC, complete)
- Python wrapper: stub (documentation)
- Full Python API: not planned; use the Mojo module directly or via CLI tools

For the actual API, refer to the Mojo source or consult the spec:
  spec/01-style.md
"""

__doc__ = __doc__  # Suppress warning about unused doc constant
