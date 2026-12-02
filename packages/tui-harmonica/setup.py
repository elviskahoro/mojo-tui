from setuptools import setup, find_packages

setup(
    name="tui-harmonica",
    version="0.1.0.dev0",
    description="Physics-based animation library (springs and projectiles)",
    author="Elvis Kahoro",
    license="MIT",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
)
