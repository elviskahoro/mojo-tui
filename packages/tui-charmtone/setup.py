import shutil
from pathlib import Path

from setuptools import find_packages, setup

# Copy the charmtone binary to the package
build_dir = Path("../../build")
charmtone_binary = build_dir / "charmtone"
pkg_bin_dir = Path("src/tui_charmtone/bin")

if charmtone_binary.exists():
    pkg_bin_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy(charmtone_binary, pkg_bin_dir / "charmtone")
    # Make it executable
    (pkg_bin_dir / "charmtone").chmod(0o755)

setup(
    name="tui-charmtone",
    version="0.1.0.dev0",
    description="CharmTone CLI - Charm tone palette generator",
    author="Elvis Kahoro",
    license="MIT",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
    package_data={
        "tui_charmtone": ["bin/charmtone"],
    },
    entry_points={
        "console_scripts": [
            "charmtone=tui_charmtone:main",
        ],
    },
)
