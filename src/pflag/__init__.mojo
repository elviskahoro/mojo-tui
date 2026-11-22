"""tui.pflag: flag parsing (spf13 pflag). Implemented from scratch in
Mojo; upstream is read for behaviour only.

W5.8 landed the FlagSet core (definition, lookup, normalization,
ordering, merging) and the shared Binding[T] model (README D15). W5.9
lands the parser (long flags, shorthand clusters incl. D12,
unknown-flag policies, errors, parse_all). W5.10 lands the value kinds
and typed getters. W5.11 lands usage formatting (§4.21) and the
process-global set (§4.22, `tui.pflag.process`).
"""

from tui.pflag.flagset import (
    ErrorHandling,
    Flag,
    FlagError,
    FlagErrorKind,
    FlagRef,
    FlagSet,
    NormalizerKind,
    OutputBuffer,
    ParseErrorsAllowlist,
    UnknownFlagsHandling,
    normalize_name,
    write_stderr,
)
from tui.pflag.process import (
    GlobalFlagSet,
    command_line,
    parse,
    parse_command_line,
)
from tui.pflag.values import (
    FlagValue,
    Kind,
    ValueKind,
    go_quote,
    go_quote_rune,
)
