#!/usr/bin/env python3
"""CLI-025: run tests/test_cli_025_defines.mojo with the build-info defines set."""

import subprocess
import sys

cmd = [
    "mojo",
    "run",
    "-D",
    "CHARM_VERSION=v1.2.3",
    "-D",
    "CHARM_COMMIT=abcdef1234567",
    "-D",
    "CLI025_EXPECT_DEFINES=1",
    "-I",
    "build",
    "-I",
    ".",
    "tests/test_cli_025_defines.mojo",
]
sys.exit(subprocess.call(cmd))
