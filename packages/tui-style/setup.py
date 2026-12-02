from setuptools import setup, find_packages

setup(
    name="tui-style",
    version="0.1.0.dev0",
    description="Lipgloss-style terminal styling and layout (Mojo port)",
    author="Elvis Kahoro",
    license="MIT",
    packages=find_packages("src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
)
