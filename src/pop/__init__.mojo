"""tui.pop: email sending (Charm pop), per D18.

Settings come from POP_* environment variables and CLI flags (upstream
pop's configuration surface); messages are built as MIME in Mojo and
sent with curl subprocesses (SMTP smtps/STARTTLS or the Resend HTTPS
API). The interactive TUI compose is a huh form in cmd/pop; OAuth
Resend token exchange and the `pop auth`/`pop skill` subcommands are
not ported.

Requirements (each pinned by a test with the same id):

- POP-001: RFC 2047 header encoding for non-ASCII values.
- POP-002: printable bodies are 7bit, others base64.
- POP-003: HTML body derivation (explicit, markdown, or none).
- POP-004: MIME structure: headers, alternative/mixed boundaries.
- POP-005: attachments ride the mixed boundary as base64 parts.
- POP-010: markdown -> HTML (headings, lists, code, tables, links).
- POP-020: delivery method resolution incl. both-configured error
  and Gmail defaults.
- POP-021: SMTP URL scheme by encryption setting.
- POP-022: SMTP curl argv (user, from, rcpts, STARTTLS, upload file).
- POP-023: Resend JSON payload shape.
- POP-024: Resend curl argv with bearer auth.
"""

from tui.pop.html import markdown_to_html
from tui.pop.mime import (
    Attachment,
    Message,
    b64_encode,
    b64_wrap76,
    build_mime,
    encode_header_value,
)
from tui.pop.transport import (
    METHOD_RESEND,
    METHOD_SMTP,
    METHOD_UNKNOWN,
    Settings,
    resend_curl_args,
    resend_payload,
    smtp_curl_args,
)
