from setuptools import setup, find_packages

setup(
    name="tui-tea",
    version="0.1.0.dev0",
    description="Elm-inspired program runtime (Bubbletea port)",
    author="Elvis Kahoro",
    license="MIT",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
)
