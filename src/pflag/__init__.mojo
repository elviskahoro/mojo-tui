"""tui.pflag: flag parsing (spf13 pflag). Implemented from scratch in
Mojo; upstream is read for behaviour only.

W5.8 landed the FlagSet core (definition, lookup, normalization,
ordering, merging) and the shared Binding[T] model (README D15). W5.9
lands the parser (long flags, shorthand clusters incl. D12,
unknown-flag policies, errors, parse_all). The remaining value kinds
and typed getters (W5.10) and usage formatting/process-global set
(W5.11) build on this module.
"""

from tui.pflag.flagset import (
    ErrorHandling,
    Flag,
    FlagError,
    FlagErrorKind,
    FlagRef,
    FlagSet,
    UsageFn,
    USAGE_DEFAULT,
    USAGE_DEFAULTS_ONLY,
    USAGE_SILENT,
    USAGE_TEXT,
    NormalizerKind,
    OutputBuffer,
    ParseErrorsAllowlist,
    UnknownFlagsHandling,
    normalize_name,
    write_stderr,
)
from tui.pflag.commandline import command_line, parse_command_line
from tui.pflag.values import (
    FlagValue,
    Kind,
    ValueKind,
    go_quote,
    go_quote_rune,
)
