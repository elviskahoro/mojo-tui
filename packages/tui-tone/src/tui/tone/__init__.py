"""tui.tone: Charm tone color palettes.

Pure Python implementation of CharmTone (79 color palettes) with lookup by name, hex, and RGB.
Palettes are loaded from the golden JSON data generated from the Mojo source.
"""

import json
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Optional

__all__ = ["palette", "palettes", "Palette", "palette_data"]


@dataclass(frozen=True)
class Palette:
    """A single tone palette entry."""

    value: int
    name: str
    hex: str
    rgba16: tuple[int, int, int, int]  # (R, G, B, A) with 16-bit components

    @property
    def r(self) -> int:
        """Red channel (16-bit)."""
        return self.rgba16[0]

    @property
    def g(self) -> int:
        """Green channel (16-bit)."""
        return self.rgba16[1]

    @property
    def b(self) -> int:
        """Blue channel (16-bit)."""
        return self.rgba16[2]

    @property
    def a(self) -> int:
        """Alpha channel (16-bit)."""
        return self.rgba16[3]

    @property
    def rgb8(self) -> tuple[int, int, int]:
        """8-bit RGB channels (downsampled from 16-bit)."""
        return (
            self.r >> 8,
            self.g >> 8,
            self.b >> 8,
        )


# Load palette data from golden JSON
_DATA_DIR = Path(__file__).parent
_PALETTE_FILE = _DATA_DIR / "palette.json"

if _PALETTE_FILE.exists():
    with open(_PALETTE_FILE) as f:
        _raw_palette_data = json.load(f)
else:
    # Fallback if palette file is not installed
    _raw_palette_data = []

# Build lookup tables
_palettes_by_name: Dict[str, Palette] = {}
_palettes_by_hex: Dict[str, Palette] = {}
_palettes_by_value: Dict[int, Palette] = {}
palette_data: List[Palette] = []

for entry in _raw_palette_data:
    p = Palette(
        value=entry["value"],
        name=entry["name"],
        hex=entry["hex"],
        rgba16=tuple(entry["rgba16"]),
    )
    palette_data.append(p)
    _palettes_by_name[p.name.lower()] = p
    _palettes_by_hex[p.hex.lower()] = p
    _palettes_by_value[p.value] = p


def palette(name: str) -> Optional[Palette]:
    """Get a palette by name (case-insensitive).

    Args:
        name: Palette name (e.g., "Cumin", "monokai_spectrum")

    Returns:
        Palette object or None if not found.
    """
    return _palettes_by_name.get(name.lower())


def palette_by_hex(hex_color: str) -> Optional[Palette]:
    """Get a palette by hex color code (case-insensitive).

    Args:
        hex_color: Hex color code (e.g., "#FF0000")

    Returns:
        Palette object or None if not found.
    """
    return _palettes_by_hex.get(hex_color.lower())


def palette_by_value(value: int) -> Optional[Palette]:
    """Get a palette by numeric value (0-78).

    Args:
        value: Numeric palette index

    Returns:
        Palette object or None if not found.
    """
    return _palettes_by_value.get(value)


def palettes() -> List[str]:
    """List all available palette names."""
    return sorted([p.name for p in palette_data])


def monokai_spectrum() -> Dict[str, str]:
    """Return the Monokai Pro Filter Spectrum palette (D8) as a dict.

    Returns:
        Dict mapping roles (background, foreground, red, etc.) to hex colors.
    """
    # D8 default palette from spec
    return {
        "background": "#222222",
        "foreground": "#f7f1ff",
        "red": "#fc618d",
        "orange": "#fd9353",
        "yellow": "#fce566",
        "green": "#7bd88f",
        "blue": "#5ad4e6",
        "purple": "#948ae3",
        "dimmed": "#8b888f",
        "gray": "#69676c",
    }
