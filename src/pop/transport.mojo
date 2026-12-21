"""tui.pop.transport: delivery settings and curl transport (POP-020..026).

Per D18: messages are built in Mojo and transported with `curl`
subprocesses — SMTP over `smtps://` (implicit TLS) or STARTTLS
(`smtp://` + `--ssl-reqd`), Resend over HTTPS. Attachment bytes for
Resend travel base64 (resend-go sends raw content strings; the API
accepts base64 `content`).
"""

from std.os import getenv as _std_getenv

from tui.pop.mime import Message, b64_encode

comptime METHOD_SMTP = 0
comptime METHOD_RESEND = 1
comptime METHOD_UNKNOWN = 2


def _env(name: String) -> String:
    var v = _std_getenv(name)
    return v


struct Settings(Copyable, Movable):
    var from_addr: String
    var smtp_host: String
    var smtp_port: Int
    var smtp_username: String
    var smtp_password: String
    var smtp_encryption: String  # "", starttls (default), ssl, none
    var smtp_insecure: Bool
    var resend_key: String
    var oauth_resend: Bool
    var signature: String
    var plaintext: Bool

    def __init__(out self):
        self.from_addr = _env("POP_FROM")
        self.smtp_host = _env("POP_SMTP_HOST")
        var port_s = _env("POP_SMTP_PORT")
        var port = 587
        if port_s.byte_length() > 0:
            try:
                port = Int(port_s)
            except:
                port = 587
        self.smtp_port = port
        self.smtp_username = _env("POP_SMTP_USERNAME")
        self.smtp_password = _env("POP_SMTP_PASSWORD")
        self.smtp_encryption = _env("POP_SMTP_ENCRYPTION")
        self.smtp_insecure = _env("POP_SMTP_INSECURE_SKIP_VERIFY") == "true"
        self.resend_key = _env("RESEND_API_KEY")
        self.oauth_resend = _env("POP_OAUTH_RESEND") == "true"
        self.signature = _env("POP_SIGNATURE")
        self.plaintext = _env("POP_PLAINTEXT") == "true"

    def smtp_enabled(self) -> Bool:
        return self.smtp_host.byte_length() > 0 or self.smtp_username.byte_length() > 0

    def method(mut self) -> Int:
        """POP-020: upstream delivery-method resolution (OAuth token
        exchange is not ported: oauth without a key is unknown)."""
        var key = self.resend_key.byte_length() > 0
        var smtp = self.smtp_enabled()
        if key and smtp:
            return METHOD_UNKNOWN
        if key:
            return METHOD_RESEND
        if smtp:
            # Gmail defaults (upstream): port/host filled at send time.
            if (
                self.from_addr.byte_length() == 0
                and self.smtp_username.byte_length() > 0
            ):
                self.from_addr = self.smtp_username.copy()
            return METHOD_SMTP
        return METHOD_UNKNOWN

    def smtp_url(mut self) raises -> String:
        """POP-021: smtps for ssl, smtp otherwise; gmail host default."""
        var host = self.smtp_host.copy()
        if host.byte_length() == 0 and self.smtp_username.endswith("@gmail.com"):
            host = "smtp.gmail.com"
            if self.smtp_port == 0:
                self.smtp_port = 587
        var scheme = String(
            "smtps" if self.smtp_encryption.lower() == "ssl" else "smtp"
        )
        return scheme + "://" + host + ":" + String(self.smtp_port)


def smtp_curl_args(
    mut st: Settings, recipients: List[String], msg_file: String
) raises -> List[String]:
    """POP-022: curl argv for SMTP submission of a MIME file."""
    var args = List[String]()
    args.append("curl")
    args.append("--url")
    args.append(st.smtp_url())
    if st.smtp_username.byte_length() > 0:
        args.append("--user")
        args.append(st.smtp_username + ":" + st.smtp_password)
    args.append("--mail-from")
    args.append(st.from_addr)
    for r in recipients:
        args.append("--mail-rcpt")
        args.append(r)
    var enc = st.smtp_encryption.lower()
    if enc != "ssl" and enc != "none":
        args.append("--ssl-reqd")  # STARTTLS (upstream default)
    if st.smtp_insecure:
        args.append("-k")
    args.append("--upload-file")
    args.append(msg_file)
    return args^


def _json_escape(s: String) -> String:
    var out = String()
    for cp in s.codepoint_slices():
        var c = String(cp)
        if c == '"':
            out += '\\"'
        elif c == "\\":
            out += "\\\\"
        elif c == "\n":
            out += "\\n"
        elif c == "\r":
            out += "\\r"
        elif c == "\t":
            out += "\\t"
        else:
            out += c
    return out^


def _json_str_list(items: List[String]) -> String:
    var parts = List[String]()
    for it in items:
        parts.append('"' + _json_escape(it) + '"')
    return "[" + ", ".join(parts) + "]"


def resend_payload(msg: Message) raises -> String:
    """POP-023: Resend `POST /emails` JSON body."""
    var html = msg.html_body()
    var out = String("{")
    out += '"from": "' + _json_escape(msg.from_addr) + '", '
    out += '"to": ' + _json_str_list(msg.to) + ", "
    if len(msg.cc) > 0:
        out += '"cc": ' + _json_str_list(msg.cc) + ", "
    if len(msg.bcc) > 0:
        out += '"bcc": ' + _json_str_list(msg.bcc) + ", "
    out += '"subject": "' + _json_escape(msg.subject) + '", '
    out += '"text": "' + _json_escape(msg.text) + '"'
    if html.byte_length() > 0 and not msg.plaintext:
        out += ', "html": "' + _json_escape(html) + '"'
    if len(msg.attachments) > 0:
        out += ', "attachments": ['
        var first = True
        for att in msg.attachments:
            if not first:
                out += ", "
            first = False
            out += (
                '{"filename": "'
                + _json_escape(att.filename)
                + '", "content": "'
                + b64_encode(att.data)
                + '"}'
            )
        out += "]"
    out += "}"
    return out^


def resend_curl_args(st: Settings, payload_file: String) -> List[String]:
    """POP-024: curl argv for the Resend send (API-key auth only)."""
    var args = List[String]()
    args.append("curl")
    args.append("-X")
    args.append("POST")
    args.append("https://api.resend.com/emails")
    args.append("-H")
    args.append("Authorization: Bearer " + st.resend_key)
    args.append("-H")
    args.append("Content-Type: application/json")
    args.append("-d")
    args.append("@" + payload_file)
    return args^
