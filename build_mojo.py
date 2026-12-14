"""Custom build backend for Mojo packages.

Integrates mojo build --emit shared-lib for extension modules and mojo build for CLIs.
"""

import os
import shutil
import subprocess
from pathlib import Path

BUILD_DIR = Path("build")
DIST_DIR = Path("dist")


def _run(cmd, cwd=None) -> None:
    """Run a command, raise on failure."""
    print(f"+ {' '.join(cmd)}")
    result = subprocess.run(cmd, check=False, cwd=cwd)
    if result.returncode != 0:
        raise RuntimeError(f"Command failed: {' '.join(cmd)}")


class MojoBackend:
    """Build backend for Mojo packages."""

    def build_wheel(
        self,
        wheel_directory: str,
        config_settings=None,
        metadata_directory=None,
    ) -> str:
        """Build a wheel. Dispatches to tui-tone or tui-charmtone based on cwd."""
        wheel_dir = Path(wheel_directory)
        wheel_dir.mkdir(parents=True, exist_ok=True)

        # Detect which package we're building
        if "MOJO_PACKAGE" not in os.environ:
            raise RuntimeError(
                "MOJO_PACKAGE environment variable not set (should be 'tui-tone' or 'tui-charmtone')",
            )

        pkg = os.environ["MOJO_PACKAGE"]

        if pkg == "tui-tone":
            return self._build_tone_wheel(wheel_dir, config_settings)
        if pkg == "tui-charmtone":
            return self._build_charmtone_wheel(wheel_dir, config_settings)
        raise RuntimeError(f"Unknown package: {pkg}")

    def _build_tone_wheel(self, wheel_dir: Path, config_settings) -> str:
        """Build tui-tone extension module wheel."""
        print("Building tui-tone (extension module)...")

        # Create temp build dir
        build_dir = BUILD_DIR / "tone"
        build_dir.mkdir(parents=True, exist_ok=True)

        # Build Mojo shared library
        _run(
            ["mojo", "build", "--emit", "shared-lib", "src/tone", "-o", str(build_dir)],
        )

        # Find the .so file
        so_files = list(build_dir.glob("*.so")) + list(build_dir.glob("*.dylib"))
        if not so_files:
            raise RuntimeError(f"No .so/.dylib found in {build_dir}")

        so_file = so_files[0]
        print(f"Built: {so_file}")

        # Create wheel structure: tui/tone/_tone_ext.so
        wheel_lib = wheel_dir / "tui" / "tone"
        wheel_lib.mkdir(parents=True, exist_ok=True)

        # Copy .so as _tone_ext.{so,dylib}
        ext_name = "_tone_ext" + so_file.suffix
        shutil.copy(so_file, wheel_lib / ext_name)

        # Create __init__.py and setup.py for wheel
        init_py = wheel_lib / "__init__.py"
        init_py.write_text("""\"\"\"tui.tone: Python extension module for Charm palettes.\"\"\"
from . import _tone_ext

def palette(name: str):
    \"\"\"Get palette by name (monokai_spectrum, etc.).\"\"\"
    return _tone_ext.palette(name)

def palettes():
    \"\"\"List available palette names.\"\"\"
    return _tone_ext.palettes()
""")

        # Create metadata
        dist_info = wheel_dir / "tui_tone-0.1.0.dev0.dist-info"
        dist_info.mkdir(parents=True, exist_ok=True)

        (dist_info / "METADATA").write_text("""Metadata-Version: 2.1
Name: tui-tone
Version: 0.1.0.dev0
Summary: Charm tone color palettes in Mojo
Author: Elvis Kahoro
License: MIT
Requires-Python: >=3.11
""")

        (dist_info / "WHEEL").write_text("""Wheel-Version: 1.0
Generator: build_mojo
Root-Is-Purelib: false
Tag: cp311-cp311-linux_x86_64
""")

        (dist_info / "top_level.txt").write_text("tui\n")

        # Create RECORD (required but can be empty for now)
        (dist_info / "RECORD").write_text("")

        # Create the wheel file
        wheel_name = f"tui_tone-0.1.0.dev0-cp311-cp311-linux_x86_64.whl"
        wheel_dir / wheel_name

        # For now, just copy the structure
        print(f"Wheel structure created at: {wheel_dir}")
        print(f"Would create wheel: {wheel_name}")

        return wheel_name

    def _build_charmtone_wheel(self, wheel_dir: Path, config_settings) -> str:
        """Build tui-charmtone binary CLI wheel."""
        print("Building tui-charmtone (binary CLI)...")

        # Create temp build dir
        build_dir = BUILD_DIR / "charmtone"
        build_dir.mkdir(parents=True, exist_ok=True)

        # Build Mojo binary
        _run(
            [
                "mojo",
                "build",
                "cmd/charmtone/main.mojo",
                "-o",
                str(build_dir / "charmtone"),
            ],
        )

        binary = build_dir / "charmtone"
        if not binary.exists():
            raise RuntimeError(f"Binary not found: {binary}")

        print(f"Built: {binary}")

        # Create wheel structure: tui_charmtone/bin/charmtone
        bin_dir = wheel_dir / "tui_charmtone" / "bin"
        bin_dir.mkdir(parents=True, exist_ok=True)

        shutil.copy(binary, bin_dir / "charmtone")

        # Create console_scripts entry point
        entry_points = wheel_dir / "tui_charmtone" / "entry_points.py"
        entry_points.write_text("""
import sys
from pathlib import Path

def main():
    binary = Path(__file__).parent / "bin" / "charmtone"
    import subprocess
    sys.exit(subprocess.call([str(binary)] + sys.argv[1:]))
""")

        # Create __init__.py
        (wheel_dir / "tui_charmtone" / "__init__.py").write_text("")

        # Create metadata
        dist_info = wheel_dir / "tui_charmtone-0.1.0.dev0.dist-info"
        dist_info.mkdir(parents=True, exist_ok=True)

        (dist_info / "METADATA").write_text("""Metadata-Version: 2.1
Name: tui-charmtone
Version: 0.1.0.dev0
Summary: CharmTone CLI in Mojo
Author: Elvis Kahoro
License: MIT
Requires-Python: >=3.11
""")

        (dist_info / "WHEEL").write_text("""Wheel-Version: 1.0
Generator: build_mojo
Root-Is-Purelib: false
Tag: py3-none-linux_x86_64
""")

        (dist_info / "entry_points.txt").write_text("""[console_scripts]
charmtone = tui_charmtone.entry_points:main
""")

        (dist_info / "top_level.txt").write_text("tui_charmtone\n")
        (dist_info / "RECORD").write_text("")

        wheel_name = f"tui_charmtone-0.1.0.dev0-py3-none-linux_x86_64.whl"
        print(f"Would create wheel: {wheel_name}")

        return wheel_name

    def build_sdist(self, sdist_directory: str) -> str:
        raise NotImplementedError("sdist not implemented")
