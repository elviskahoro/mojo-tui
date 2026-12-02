"""tui-tea: Elm-inspired terminal UI runtime (Bubbletea port).

Provides a message-driven, model-view-update (MVU) runtime for building
interactive terminal applications. The runtime manages:

- Input handling (keyboard, mouse, signals, timers)
- Message queueing and dispatch
- Rendering and screen updates
- Commands for async operations

This is a documentation stub for the Mojo implementation in src/tea.
The actual runtime is implemented in Mojo with thread-safe concurrency,
signal handling, and high-performance rendering.

Key concepts (Mojo implementation):
- Model: application state
- Msg: variant of all possible message types
- View: renders model to string
- Update: transitions model based on message
- Cmd: async command returning a message
- Tea: main runtime loop

Status:
- Mojo implementation: src/tea/ (6.6k LOC)
- Python wrapper: stub (documentation)
- Full Python API: not planned; Tea is Mojo-only

The Tea runtime is not easily wrapped in pure Python due to its reliance on:
- Threads (input reader, signal handler, renderer, command runner)
- Thread-safe channels (message queue)
- Raw terminal control
- Signal handling (SIGWINCH, SIGTSTP, etc.)

Refer to the Mojo source or spec for details:
  spec/02-runtime.md
"""

__doc__ = __doc__
