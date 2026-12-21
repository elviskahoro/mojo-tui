"""Type stub for the tui_ext Mojo extension (#84)."""

from typing import Any

Msg = dict[str, Any]
Model = Any  # structural: update(msg: Msg) -> str, view() -> str


def run_app(model: Model, messages: list[Msg]) -> dict[str, Any]:
    """Run scripted messages through model.update/view.

    Returns {"frames": list[str], "quit": bool}."""
    ...


def render_table(rows: list[list[str]]) -> str: ...
def style_render(text: str, fg: str, bold: bool) -> str: ...
def color_rgba16(spec: str) -> list[int]: ...
def strip_ansi(text: str) -> str: ...
def text_width(text: str) -> int: ...
