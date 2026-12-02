from setuptools import setup, find_packages

setup(
    name="tui-cobra",
    version="0.1.0.dev0",
    description="Command-line framework with subcommands and help",
    author="Elvis Kahoro",
    license="MIT, Apache-2.0",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
)
