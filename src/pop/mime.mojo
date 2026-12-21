"""tui.pop.mime: MIME message construction (POP-001..005).

Builds RFC 5322 messages with text/html alternative bodies and base64
attachments, from the same inputs upstream pop hands to
go-mail/resend-go. Header values with non-ASCII content are encoded
as RFC 2047 encoded-words.
"""

from tui.pop.html import markdown_to_html


def b64_encode(data: List[UInt8]) -> String:
    """Standard base64 with padding (no line wrapping)."""
    var table = String(
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    )
    var tb = table.as_bytes()
    var out = String()
    var i = 0
    while i + 3 <= len(data):
        var n = (Int(data[i]) << 16) | (Int(data[i + 1]) << 8) | Int(data[i + 2])
        out += chr(Int(tb[(n >> 18) & 63]))
        out += chr(Int(tb[(n >> 12) & 63]))
        out += chr(Int(tb[(n >> 6) & 63]))
        out += chr(Int(tb[n & 63]))
        i += 3
    var rem = len(data) - i
    if rem == 1:
        var n1 = Int(data[i]) << 16
        out += chr(Int(tb[(n1 >> 18) & 63]))
        out += chr(Int(tb[(n1 >> 12) & 63]))
        out += "=="
    elif rem == 2:
        var n2 = (Int(data[i]) << 16) | (Int(data[i + 1]) << 8)
        out += chr(Int(tb[(n2 >> 18) & 63]))
        out += chr(Int(tb[(n2 >> 12) & 63]))
        out += chr(Int(tb[(n2 >> 6) & 63]))
        out += "="
    return out^


def b64_wrap76(data: List[UInt8]) -> String:
    """Base64 folded at 76 columns with CRLF (MIME body encoding)."""
    var raw = b64_encode(data)
    var out = String()
    var i = 0
    while i < raw.byte_length():
        var end = min(i + 76, raw.byte_length())
        out += String(raw[byte=i:end]) + "\r\n"
        i = end
    return out^


def _is_ascii(s: String) -> Bool:
    for b in s.as_bytes():
        if b > 127:
            return False
    return True


def encode_header_value(s: String) -> String:
    """POP-001: RFC 2047 encoded-word for non-ASCII header values."""
    if _is_ascii(s):
        return s.copy()
    var bytes = List[UInt8]()
    for b in s.as_bytes():
        bytes.append(b)
    return "=?utf-8?b?" + b64_encode(bytes) + "?="


def _is_printable_body(s: String) -> Bool:
    for b in s.as_bytes():
        if b == 9 or b == 10 or b == 13:
            continue
        if b < 32 or b > 126:
            return False
    return True


def _body_part(text: String) -> Tuple[String, String]:
    """(content-transfer-encoding, body) — 7bit when printable, else
    base64 (POP-002)."""
    if _is_printable_body(text):
        var norm = text.replace("\r\n", "\n").replace("\n", "\r\n")
        return ("7bit", norm)
    var bytes = List[UInt8]()
    for b in text.as_bytes():
        bytes.append(b)
    return ("base64", b64_wrap76(bytes))


struct Attachment(Copyable, Movable):
    var filename: String
    var data: List[UInt8]

    def __init__(out self, filename: String, var data: List[UInt8]):
        self.filename = filename.copy()
        self.data = data^


struct Message(Copyable, Movable):
    var from_addr: String
    var to: List[String]
    var cc: List[String]
    var bcc: List[String]
    var subject: String
    var text: String
    var html: String  # "" = derive from text markdown unless plaintext
    var plaintext: Bool
    var attachments: List[Attachment]

    def __init__(out self):
        self.from_addr = String()
        self.to = List[String]()
        self.cc = List[String]()
        self.bcc = List[String]()
        self.subject = String()
        self.text = String()
        self.html = String()
        self.plaintext = False
        self.attachments = List[Attachment]()

    def recipients(self) -> List[String]:
        var out = List[String]()
        for r in self.to:
            out.append(r)
        for r in self.cc:
            out.append(r)
        for r in self.bcc:
            out.append(r)
        return out^

    def html_body(self) raises -> String:
        """POP-003: explicit HTML wins; plaintext sends none."""
        if self.html.byte_length() > 0:
            return self.html.copy()
        if self.plaintext:
            return String()
        return markdown_to_html(self.text)


def _addr_list(addrs: List[String]) -> String:
    return ", ".join(addrs)


def build_mime(msg: Message, date_rfc2822: String, message_id: String) raises -> String:
    """POP-004: a complete MIME message (CRLF line endings).

    Structure: headers, then either a single text part, a
    multipart/alternative (text+html), or multipart/mixed wrapping an
    alternative/single part plus one part per attachment (POP-005)."""
    var html = msg.html_body()
    var has_html = html.byte_length() > 0 and not msg.plaintext
    var boundary_alt = "pop-alt-boundary"
    var boundary_mix = "pop-mixed-boundary"
    var out = String()
    out += "From: " + msg.from_addr + "\r\n"
    out += "To: " + _addr_list(msg.to) + "\r\n"
    if len(msg.cc) > 0:
        out += "Cc: " + _addr_list(msg.cc) + "\r\n"
    out += "Subject: " + encode_header_value(msg.subject) + "\r\n"
    out += "Date: " + date_rfc2822 + "\r\n"
    out += "Message-ID: " + message_id + "\r\n"
    out += "MIME-Version: 1.0\r\n"
    var text_part = _body_part(msg.text)
    var main_boundary = boundary_alt if len(msg.attachments) > 0 else boundary_alt
    if len(msg.attachments) > 0:
        main_boundary = boundary_mix
    if has_html:
        out += (
            "Content-Type: multipart/"
            + ("mixed" if len(msg.attachments) > 0 else "alternative")
            + '; boundary="'
            + main_boundary
            + '"\r\n\r\n'
        )
        if len(msg.attachments) > 0:
            out += "--" + boundary_mix + "\r\n"
            out += (
                'Content-Type: multipart/alternative; boundary="'
                + boundary_alt
                + '"\r\n\r\n'
            )
        out += "--" + boundary_alt + "\r\n"
        out += 'Content-Type: text/plain; charset="utf-8"\r\n'
        out += "Content-Transfer-Encoding: " + text_part[0] + "\r\n\r\n"
        out += text_part[1]
        if not text_part[1].endswith("\r\n"):
            out += "\r\n"
        var html_part = _body_part(html)
        out += "--" + boundary_alt + "\r\n"
        out += 'Content-Type: text/html; charset="utf-8"\r\n'
        out += "Content-Transfer-Encoding: " + html_part[0] + "\r\n\r\n"
        out += html_part[1]
        if not html_part[1].endswith("\r\n"):
            out += "\r\n"
        out += "--" + boundary_alt + "--\r\n"
        if len(msg.attachments) > 0:
            out += _attachment_parts(msg)
            out += "--" + boundary_mix + "--\r\n"
    else:
        out += "Content-Type: " + (
            "multipart/mixed" if len(msg.attachments) > 0 else "text/plain"
        )
        if len(msg.attachments) > 0:
            # main_boundary already set inside the string above via concat
            pass
        out += ('; boundary="' + boundary_mix + '"\r\n\r\n') if len(
            msg.attachments
        ) > 0 else ('; charset="utf-8"\r\n')
        if len(msg.attachments) == 0:
            out += "Content-Transfer-Encoding: " + text_part[0] + "\r\n\r\n"
            out += text_part[1]
        else:
            out += "--" + boundary_mix + "\r\n"
            out += 'Content-Type: text/plain; charset="utf-8"\r\n'
            out += "Content-Transfer-Encoding: " + text_part[0] + "\r\n\r\n"
            out += text_part[1]
            if not text_part[1].endswith("\r\n"):
                out += "\r\n"
            out += _attachment_parts(msg)
            out += "--" + boundary_mix + "--\r\n"
    return out^


def _attachment_parts(msg: Message) -> String:
    var out = String()
    for att in msg.attachments:
        out += "--pop-mixed-boundary\r\n"
        out += 'Content-Type: application/octet-stream; name="' + att.filename + '"\r\n'
        out += "Content-Transfer-Encoding: base64\r\n"
        out += 'Content-Disposition: attachment; filename="' + att.filename + '"\r\n'
        out += "\r\n"
        out += b64_wrap76(att.data)
    return out^
