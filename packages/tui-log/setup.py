from setuptools import setup, find_packages

setup(
    name="tui-log",
    version="0.1.0.dev0",
    description="Structured logging library with style support",
    author="Elvis Kahoro",
    license="MIT",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
    dependencies=["tui-style"],
)
