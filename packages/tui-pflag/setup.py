from setuptools import setup, find_packages

setup(
    name="tui-pflag",
    version="0.1.0.dev0",
    description="POSIX-style command-line flag parser",
    author="Elvis Kahoro",
    license="MIT, BSD",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
)
