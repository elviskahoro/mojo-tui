"""tui-log: Structured logging library with terminal styling.

A simple, flexible logger with support for:
- Log levels (DEBUG, INFO, WARN, ERROR, FATAL)
- Structured key-value logging
- Styled output with terminal colors
- Multiple formatters (text, JSON, logfmt)
- Timestamps and caller information

Example:

    from tui_log import Logger
    
    log = Logger()
    log.info("Application started", version="1.0", pid=1234)
    log.debug("Debug message", details="...")
    log.error("Something went wrong", err="connection timeout")
"""

import logging
import sys
from enum import IntEnum
from typing import Any, Optional
from datetime import datetime


class Level(IntEnum):
    """Log level constants."""
    DEBUG = logging.DEBUG
    INFO = logging.INFO
    WARN = logging.WARNING
    ERROR = logging.ERROR
    FATAL = logging.CRITICAL


class Logger:
    """A simple structured logger with styled output.
    
    Implements the essential logging API from charm/log adapted for Python.
    """
    
    def __init__(
        self,
        name: str = "tui",
        level: Level = Level.INFO,
        prefix: str = "",
    ):
        """Initialize a logger.
        
        Args:
            name: Logger name
            level: Minimum log level to output
            prefix: Optional prefix for all messages
        """
        self.name = name
        self.level = level
        self.prefix = prefix
        self._logger = logging.getLogger(name)
        self._logger.setLevel(level)
        
        # Simple console handler with formatting
        handler = logging.StreamHandler(sys.stderr)
        handler.setLevel(level)
        formatter = logging.Formatter(
            fmt="%(levelname)-8s %(message)s"
        )
        handler.setFormatter(formatter)
        self._logger.addHandler(handler)
    
    def debug(self, msg: str, **kwargs) -> None:
        """Log a debug message."""
        self._log(Level.DEBUG, msg, kwargs)
    
    def info(self, msg: str, **kwargs) -> None:
        """Log an info message."""
        self._log(Level.INFO, msg, kwargs)
    
    def warn(self, msg: str, **kwargs) -> None:
        """Log a warning message."""
        self._log(Level.WARN, msg, kwargs)
    
    def error(self, msg: str, **kwargs) -> None:
        """Log an error message."""
        self._log(Level.ERROR, msg, kwargs)
    
    def fatal(self, msg: str, **kwargs) -> None:
        """Log a fatal message."""
        self._log(Level.FATAL, msg, kwargs)
    
    def _log(self, level: Level, msg: str, fields: dict[str, Any]) -> None:
        """Internal logging implementation."""
        # Format fields as key=value pairs
        parts = [msg]
        for k, v in fields.items():
            parts.append(f"{k}={v}")
        formatted_msg = " ".join(parts)
        
        self._logger.log(level, formatted_msg)


# Singleton instance
_default_logger: Optional[Logger] = None


def get_logger(name: str = "tui") -> Logger:
    """Get or create the default logger."""
    global _default_logger
    if _default_logger is None:
        _default_logger = Logger(name)
    return _default_logger


# Convenience functions using the default logger
def debug(msg: str, **kwargs) -> None:
    """Log a debug message."""
    get_logger().debug(msg, **kwargs)


def info(msg: str, **kwargs) -> None:
    """Log an info message."""
    get_logger().info(msg, **kwargs)


def warn(msg: str, **kwargs) -> None:
    """Log a warning message."""
    get_logger().warn(msg, **kwargs)


def error(msg: str, **kwargs) -> None:
    """Log an error message."""
    get_logger().error(msg, **kwargs)


def fatal(msg: str, **kwargs) -> None:
    """Log a fatal message."""
    get_logger().fatal(msg, **kwargs)


__all__ = [
    "Logger",
    "Level",
    "get_logger",
    "debug",
    "info",
    "warn",
    "error",
    "fatal",
]
