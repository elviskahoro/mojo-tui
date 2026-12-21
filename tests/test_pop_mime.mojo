"""POP-001..005, 010, 020..024: MIME building, HTML, transport shapes."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.pop import (
    METHOD_RESEND,
    METHOD_SMTP,
    METHOD_UNKNOWN,
    Attachment,
    Message,
    Settings,
    b64_encode,
    build_mime,
    encode_header_value,
    markdown_to_html,
    resend_curl_args,
    resend_payload,
    smtp_curl_args,
)


def _msg() -> Message:
    var m = Message()
    m.from_addr = "me@example.com"
    var to = List[String]()
    to.append("you@example.com")
    m.to = to^
    m.subject = "Hello"
    m.text = "Hi there\n"
    return m^


def test_b64_and_header_encoding() raises:
    """POP-001."""
    assert_equal(b64_encode(List[UInt8]()), "")
    var hello = List[UInt8]()
    for b in String("hello").as_bytes():
        hello.append(b)
    assert_equal(b64_encode(hello), "aGVsbG8=")
    assert_equal(encode_header_value("plain subject"), "plain subject")
    assert_true(encode_header_value("Grüße").startswith("=?utf-8?b?"))


def test_mime_plain_and_html() raises:
    """POP-002/003/004."""
    var mime = build_mime(_msg(), "Mon, 21 Dec 2026 10:00:00 +0000", "<id@x>")
    assert_true(mime.startswith("From: me@example.com"))
    assert_true("To: you@example.com" in mime)
    assert_true("Subject: Hello" in mime)
    assert_true("multipart/alternative" in mime)
    assert_true("<p>Hi there</p>" in mime)
    assert_true('text/plain; charset="utf-8"' in mime)
    var p = _msg()
    p.plaintext = True
    p.text = "Grüße"
    var mime2 = build_mime(p, "Mon, 21 Dec 2026 10:00:00 +0000", "<id@x>")
    assert_true("Content-Transfer-Encoding: base64" in mime2)
    assert_true("multipart/alternative" not in mime2)


def test_mime_attachments() raises:
    """POP-005."""
    var m = _msg()
    var data = List[UInt8]()
    for b in String("PDF!").as_bytes():
        data.append(b)
    m.attachments.append(Attachment("a.pdf", data^))
    var mime = build_mime(m, "Mon, 21 Dec 2026 10:00:00 +0000", "<id@x>")
    assert_true("multipart/mixed" in mime)
    assert_true('filename="a.pdf"' in mime)
    assert_true("UERGIQ==" in mime)


def test_markdown_html() raises:
    """POP-010."""
    var html = markdown_to_html("# Title\n\n- one\n- **two**\n\n`code`\n")
    assert_true("<h1>Title</h1>" in html)
    assert_true("<li>one</li>" in html)
    assert_true("<strong>two</strong>" in html)
    assert_true("<code>code</code>" in html)
    var esc = markdown_to_html("a < b & c\n")
    assert_true("&lt;" in esc)
    assert_true("&amp;" in esc)


def test_method_resolution() raises:
    """POP-020."""
    var st = Settings()
    st.resend_key = "re_test"
    st.smtp_host = ""
    st.smtp_username = ""
    assert_equal(st.method(), METHOD_RESEND)
    st.smtp_host = "smtp.example.com"
    assert_equal(st.method(), METHOD_UNKNOWN)
    st.resend_key = ""
    assert_equal(st.method(), METHOD_SMTP)
    assert_true(st.smtp_url().startswith("smtp://smtp.example.com:587"))
    st.smtp_encryption = "ssl"
    assert_true(st.smtp_url().startswith("smtps://"))


def test_curl_args_and_payload() raises:
    """POP-022/023/024."""
    var st = Settings()
    st.smtp_host = "smtp.example.com"
    st.smtp_username = "me@example.com"
    st.smtp_password = "secret"
    st.from_addr = "me@example.com"
    var rcpts = List[String]()
    rcpts.append("you@example.com")
    var argv = smtp_curl_args(st, rcpts, "/tmp/m.eml")
    assert_true("--ssl-reqd" in argv)
    assert_true("me@example.com:secret" in argv)
    assert_true("/tmp/m.eml" in argv)
    st.smtp_encryption = "ssl"
    var argv2 = smtp_curl_args(st, rcpts, "/tmp/m.eml")
    assert_false("--ssl-reqd" in argv2)
    assert_true(argv2[2].startswith("smtps://"))

    var m = _msg()
    var payload = resend_payload(m)
    assert_true('"from": "me@example.com"' in payload)
    assert_true('"to": ["you@example.com"]' in payload)
    assert_true('"html":' in payload)
    st.resend_key = "re_test"
    var rargv = resend_curl_args(st, "/tmp/p.json")
    assert_true("Authorization: Bearer re_test" in rargv)
    assert_true("https://api.resend.com/emails" in rargv)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
