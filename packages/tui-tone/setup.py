from setuptools import setup, find_packages
import json

setup(
    name="tui-tone",
    version="0.1.0.dev0",
    description="Charm tone color palettes for Python",
    author="Elvis Kahoro",
    license="MIT",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
    package_data={
        "tui": ["tone/palette.json"],
    },
)
