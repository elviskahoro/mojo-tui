"""tui.cobra: the command framework (spf13 cobra). Implemented from scratch
in Mojo; upstream is read for behaviour only.

W5.12 lands the command tree core: command fields, tree structure and
naming, execute entry points, the finder (strip_flags / argsMinusFirstX /
find / traverse, fixed for README D12), the run chain, and local /
persistent / inherited flags (09-cobra.md §4.1-§4.6, §4.20). Later waves
build on this module: W5.13 the remaining validators, required-flag and
flag-group machinery and suggestions' formal tests; W5.14 help/usage
rendering formalities and the template engine; W5.15 the completion
engine; W5.17 the doc generators."""

from tui.cobra.args import ArgsRule, valid_arg_value
from tui.cobra.support import (
    COMMAND_DISPLAY_NAME_ANNOTATION,
    FLAG_SET_BY_COBRA_ANNOTATION,
    BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION,
    CobraError,
    CompletionOptions,
    Context,
    ErrorKind,
    Group,
    Sink,
    SinkKind,
    Source,
    CancelToken,
    ascii_lower,
    equal_fold,
    go_quote,
    rpad,
    trim_right_space,
    check_err,
    check_err_message,
    comp_debug,
    comp_debug_message,
    comp_debug_to,
    comp_debugln,
    comp_error,
    comp_error_message,
    comp_errorln,
    completion_with_desc,
)
from tui.cobra.templates import help_template, usage_template, version_template
from tui.cobra.tree import (
    BUILTIN_COMPLETION_RUN,
    BUILTIN_COMPLETE_RUN,
    BUILTIN_HELP_RUN,
    Command,
    CommandId,
    CommandTree,
    ExecResult,
    FindResult,
    Hooks,
    Invocation,
    NoState,
    Node,
    CommandFn,
    CMD_FN_NONE,
    CMD_FN_TEXT,
    CMD_FN_SILENT,
    SLOT_HELP,
    SLOT_PPOST,
    SLOT_PPRE,
    SLOT_PRE,
    SLOT_POST,
    SLOT_RUN,
    SLOT_USAGE,
    SLOT_ARGS,
    TreeConfig,
    AppState,
)
