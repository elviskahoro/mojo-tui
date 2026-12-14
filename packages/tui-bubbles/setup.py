from setuptools import find_packages, setup

setup(
    name="tui-bubbles",
    version="0.1.0.dev0",
    description="Ready-made components for Bubble Tea applications",
    author="Elvis Kahoro",
    license="MIT",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
)
