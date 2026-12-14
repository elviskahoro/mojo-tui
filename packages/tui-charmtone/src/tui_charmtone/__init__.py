"""tui-charmtone: CharmTone CLI palette generator.

This package wraps the Mojo-compiled charmtone binary and provides it as a
console script. It can generate CSS, SCSS, and Vim colorscheme files from the
CharmTone palette.

Usage:
    $ charmtone css      # Generate CSS variables
    $ charmtone scss     # Generate SCSS variables
    $ charmtone vim      # Generate Vim colorscheme
"""

import subprocess
import sys
from pathlib import Path

__all__ = ["main"]


def main() -> None:
    """Entry point for the console script."""
    # Find the charmtone binary
    bin_dir = Path(__file__).parent / "bin"
    charmtone_bin = bin_dir / "charmtone"

    if not charmtone_bin.exists():
        print(f"Error: charmtone binary not found at {charmtone_bin}", file=sys.stderr)
        sys.exit(1)

    # Run the binary with all arguments
    try:
        result = subprocess.run([str(charmtone_bin), *sys.argv[1:]], check=False)
        sys.exit(result.returncode)
    except Exception as e:
        print(f"Error running charmtone: {e}", file=sys.stderr)
        sys.exit(1)
