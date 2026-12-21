import shutil
from pathlib import Path

from setuptools import Distribution, find_packages, setup
from wheel.bdist_wheel import bdist_wheel


class BinaryDistribution(Distribution):
    """The wheel embeds a compiled binary, so it is not a pure wheel."""

    def has_ext_modules(self) -> bool:
        return True


class PlatformWheel(bdist_wheel):
    """Tag `py3-none-<platform>`: any Python 3, this OS and CPU only."""

    def finalize_options(self) -> None:
        super().finalize_options()
        self.root_is_pure = False

    def get_tag(self):
        _, _, plat = super().get_tag()
        return "py3", "none", plat


# Copy the charmtone binary to the package
build_dir = Path("../../build")
charmtone_binary = build_dir / "charmtone"
pkg_bin_dir = Path("src/tui_charmtone/bin")

if not charmtone_binary.exists():
    raise SystemExit(
        f"charmtone binary not found at {charmtone_binary}; "
        "build it first: mojo build -I build cmd/charmtone/main.mojo "
        "-o build/charmtone (refusing to ship a binary-less platform wheel)"
    )
pkg_bin_dir.mkdir(parents=True, exist_ok=True)
shutil.copy(charmtone_binary, pkg_bin_dir / "charmtone")
# Make it executable
(pkg_bin_dir / "charmtone").chmod(0o755)

setup(
    distclass=BinaryDistribution,
    cmdclass={"bdist_wheel": PlatformWheel},
    name="tui-charmtone",
    version="0.1.0.dev0",
    description="CharmTone CLI - Charm tone palette generator",
    author="Elvis Kahoro",
    license="MIT",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.14",
    package_data={
        "tui_charmtone": ["bin/charmtone"],
    },
    entry_points={
        "console_scripts": [
            "charmtone=tui_charmtone:main",
        ],
    },
)
