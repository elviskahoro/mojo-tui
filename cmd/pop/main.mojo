"""Pop: send email from your terminal (port of charmbracelet/pop).

Non-interactive with flags/env (POP_SMTP_*, RESEND_API_KEY, POP_FROM);
interactive huh compose form on a tty when no recipient/body is given.
`--preview` prints the MIME message (SMTP) or Resend JSON instead of
sending. Transport shells out to curl (D18).
"""

from std.ffi import c_int, external_call
from std.memory import ArcPointer, stack_allocation
from std.os import getenv
from std.sys import argv

from tui.cobra import ArgsRule, Command, CommandTree, Invocation, NoState, SLOT_RUN
from tui.fang.execute import Settings as FangSettings
from tui.fang.execute import execute_with
from tui.huh.form import Form, FormField
from tui.huh.run import run_form
from tui.pflag.flagset import FlagSet
from tui.pop import (
    METHOD_RESEND,
    METHOD_SMTP,
    METHOD_UNKNOWN,
    Attachment,
    Message,
    Settings,
    build_mime,
    resend_curl_args,
    resend_payload,
    smtp_curl_args,
)
from tui.term.tty import is_terminal, now_ms, read_fd, write_fd

comptime VERSION = "0.1.0"


def exit(code: Int):
    var _ = external_call["exit", Int](code)


def _args() -> List[String]:
    var raw = argv()
    var out = List[String]()
    for i in range(1, len(raw)):
        out.append(String(raw[i]))
    return out^


def _c_open(path: String, flags: Int) raises -> Int:
    comptime U8L = Scalar[DType.uint8]
    from tui.term.ffi import string_to_c_bytes

    var src = string_to_c_bytes(path)
    var buf = stack_allocation[4096, U8L]()
    if len(src) > 4096:
        raise Error("path too long: " + path)
    var i = 0
    while i < len(src):
        buf[unsafe_offset=i] = src[i]
        i += 1
    var fd = external_call["open", Int, num_fixed_args=2](
        buf.unsafe_bitcast[Scalar[DType.int64]](), c_int(flags), c_int(420)
    )
    if fd < 0:
        raise Error("cannot open file: " + path)
    return Int(fd)


def _read_bytes(path: String) raises -> List[UInt8]:
    var fd = _c_open(path, 0)
    var acc = List[UInt8]()
    try:
        while True:
            var chunk = List[UInt8]()
            var n = read_fd(fd, chunk)
            if n == 0:
                break
            for b in chunk:
                acc.append(b)
    except:
        _ = external_call["close", c_int](c_int(fd))
        raise Error("cannot read file: " + path)
    _ = external_call["close", c_int](c_int(fd))
    return acc^


def _read_stdin() -> String:
    var out = String()
    try:
        while True:
            out += input() + "\n"
    except:
        pass
    return out^


def _write_file(path: String, content: String) raises:
    var fd = _c_open(path, 577)
    _ = write_fd(fd, content)
    _ = external_call["close", c_int](c_int(fd))


def _system(cmd: String) -> Int:
    var buf = List[UInt8]()
    for b in cmd.as_bytes():
        buf.append(b)
    buf.append(0)
    return Int(external_call["system", c_int](buf.unsafe_ptr()))


def _quote(s: String) -> String:
    return "'" + s.replace("'", "'\\''") + "'"


def _date_rfc2822() -> String:
    """Current UTC time as an RFC 2822 date (libc gmtime via time(2))."""
    var t = external_call["time", Scalar[DType.int64]](0)
    var secs = Int(t)
    var days = secs // 86400
    var rem = secs % 86400
    var hour = rem // 3600
    var minute = (rem % 3600) // 60
    var sec = rem % 60
    # Civil-from-days (Howard Hinnant's algorithm).
    var z = days + 719468
    var era = (z if z >= 0 else z - 146096) // 146097
    var doe = z - era * 146097
    var yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
    var y = yoe + era * 400
    var doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
    var mp = (5 * doy + 2) // 153
    var d = doy - (153 * mp + 2) // 5 + 1
    var m = mp + 3 if mp < 10 else mp - 9
    var year = y + (1 if m <= 2 else 0)
    var months = List[String]()
    months.append("Jan")
    months.append("Feb")
    months.append("Mar")
    months.append("Apr")
    months.append("May")
    months.append("Jun")
    months.append("Jul")
    months.append("Aug")
    months.append("Sep")
    months.append("Oct")
    months.append("Nov")
    months.append("Dec")
    var wdays = List[String]()
    wdays.append("Thu")
    wdays.append("Fri")
    wdays.append("Sat")
    wdays.append("Sun")
    wdays.append("Mon")
    wdays.append("Tue")
    wdays.append("Wed")
    var wday = wdays[((days % 7) + 7) % 7]
    return (
        wday
        + ", "
        + _pad2(d)
        + " "
        + months[m - 1]
        + " "
        + String(year)
        + " "
        + _pad2(hour)
        + ":"
        + _pad2(minute)
        + ":"
        + _pad2(sec)
        + " +0000"
    )


def _pad2(n: Int) -> String:
    if n < 10:
        return "0" + String(n)
    return String(n)


def _message_id() -> String:
    var host = getenv("HOSTNAME")
    var h = host if host.byte_length() > 0 else String("localhost")
    return "<pop-" + String(now_ms() % 1_000_000_000) + "@" + h + ">"


def _split_addrs(raw: String) -> List[String]:
    var out = List[String]()
    for part in raw.split(","):
        var t = String(String(part).strip())
        if t.byte_length() > 0:
            out.append(t)
    return out^


def _compose_form(
    mut st: Settings, mut msg: Message
) raises:
    """Interactive compose (tty): From/To/Cc/Subject inputs + body
    textarea on stderr; answers overlay the flag/env values."""
    var f_from = FormField.input("from")
    f_from.title = "From"
    if msg.from_addr.byte_length() > 0:
        f_from.text.value = msg.from_addr
    var f_to = FormField.input("to")
    f_to.title = "To"
    if len(msg.to) > 0:
        f_to.text.value = ", ".join(msg.to)
    var f_cc = FormField.input("cc")
    f_cc.title = "Cc"
    if len(msg.cc) > 0:
        f_cc.text.value = ", ".join(msg.cc)
    var f_subj = FormField.input("subject")
    f_subj.title = "Subject"
    if msg.subject.byte_length() > 0:
        f_subj.text.value = msg.subject
    var f_body = FormField.textarea("body")
    f_body.title = "Body"
    if msg.text.byte_length() > 0:
        f_body.text.value = msg.text
    var fields = List[FormField]()
    fields.append(f_from^)
    fields.append(f_to^)
    fields.append(f_cc^)
    fields.append(f_subj^)
    fields.append(f_body^)
    var groups = List[List[FormField]]()
    groups.append(fields^)
    var form = Form(groups^)
    form.set_show_help(True)
    var res = run_form(form, 0, 2, 0)
    if res == "timeout":
        exit(124)
    if res != "":
        exit(130)
    var vals = List[String]()
    for f in form.groups[0]:
        vals.append(f.value())
    if vals[0].byte_length() > 0:
        msg.from_addr = vals[0]
    if vals[1].byte_length() > 0:
        msg.to = _split_addrs(vals[1])
    if vals[2].byte_length() > 0:
        msg.cc = _split_addrs(vals[2])
    if vals[3].byte_length() > 0:
        msg.subject = vals[3]
    if vals[4].byte_length() > 0:
        msg.text = vals[4]


def run(fs: ArcPointer[FlagSet]) raises:
    var st = Settings()
    var msg = Message()
    msg.from_addr = st.from_addr
    # Flag overlays (env already seeded the settings/defaults).
    if fs[].changed("from"):
        msg.from_addr = fs[].get_string("from")
        st.from_addr = msg.from_addr
    if fs[].changed("to"):
        msg.to = fs[].get_string_slice("to")
    if fs[].changed("cc"):
        msg.cc = fs[].get_string_slice("cc")
    if fs[].changed("bcc"):
        msg.bcc = fs[].get_string_slice("bcc")
    if fs[].changed("subject"):
        msg.subject = fs[].get_string("subject")
    if fs[].changed("body"):
        msg.text = fs[].get_string("body")
    msg.plaintext = st.plaintext or fs[].get_bool("plaintext")
    if fs[].changed("smtp.host"):
        st.smtp_host = fs[].get_string("smtp.host")
    if fs[].changed("smtp.port"):
        st.smtp_port = fs[].get_int("smtp.port")
    if fs[].changed("smtp.username"):
        st.smtp_username = fs[].get_string("smtp.username")
    if fs[].changed("smtp.password"):
        st.smtp_password = fs[].get_string("smtp.password")
    if fs[].changed("smtp.encryption"):
        st.smtp_encryption = fs[].get_string("smtp.encryption")
    if fs[].changed("smtp.insecure"):
        st.smtp_insecure = fs[].get_bool("smtp.insecure")
    if fs[].changed("resend.key"):
        st.resend_key = fs[].get_string("resend.key")
    if fs[].changed("oauth"):
        st.oauth_resend = fs[].get_bool("oauth")
    var signature = st.signature
    if fs[].changed("signature"):
        signature = fs[].get_string("signature")
    if st.smtp_password.byte_length() > 0 and st.smtp_username.byte_length() == 0:
        raise Error("SMTP password provided without an SMTP username")
    var method = st.method()
    if method == METHOD_UNKNOWN:
        if st.oauth_resend:
            raise Error(
                "no OAuth token found: Resend OAuth is not supported by "
                "this port; set RESEND_API_KEY or POP_SMTP_*"
            )
        raise Error(
            "no delivery method configured: set RESEND_API_KEY or "
            "POP_SMTP_HOST/POP_SMTP_USERNAME (or both = ambiguous)"
        )
    if msg.from_addr.byte_length() == 0:
        msg.from_addr = st.from_addr
    # Body: flag, then piped stdin, then the interactive form.
    var stdin_piped = not is_terminal(0)
    if msg.text.byte_length() == 0 and stdin_piped:
        msg.text = _read_stdin()
    if len(msg.to) == 0 and msg.text.byte_length() == 0 and is_terminal(0):
        _compose_form(st, msg)
    if signature.byte_length() > 0 and msg.text.byte_length() > 0:
        var with_sig = msg.text.copy()
        if not with_sig.endswith("\n"):
            with_sig += "\n"
        with_sig += "\n" + signature
        msg.text = with_sig^
    if len(msg.to) == 0:
        raise Error("no recipients: pass --to or compose interactively")
    var attach_paths = fs[].get_string_slice("attach")
    for path in attach_paths:
        var pth = String(path)
        var name = pth.copy()
        var slash = name.rfind("/").or_else(-1)
        if slash >= 0:
            var tail = String(name[byte = slash + 1 :])
            name = tail^
        msg.attachments.append(Attachment(name, _read_bytes(pth)))
    if fs[].get_bool("preview"):
        if method == METHOD_RESEND:
            print(resend_payload(msg))
        else:
            print(build_mime(msg, _date_rfc2822(), _message_id()))
        return
    var tmpbase = "/tmp/pop-" + String(now_ms())
    var rc: Int
    if method == METHOD_RESEND:
        var payload = resend_payload(msg)
        _write_file(tmpbase + ".json", payload)
        var argv2 = resend_curl_args(st, tmpbase + ".json")
        rc = _system(_join_quoted(argv2))
        _ = _system("rm -f " + tmpbase + ".json")
    else:
        var mime = build_mime(msg, _date_rfc2822(), _message_id())
        _write_file(tmpbase + ".eml", mime)
        var argv3 = smtp_curl_args(st, msg.recipients(), tmpbase + ".eml")
        rc = _system(_join_quoted(argv3))
        _ = _system("rm -f " + tmpbase + ".eml")
    if ((rc >> 8) & 255) != 0:
        raise Error("sending email failed (curl exit " + String((rc >> 8) & 255) + ")")
    print("sent to " + ", ".join(msg.recipients()))


def _join_quoted(args: List[String]) -> String:
    var out = String()
    for a in args:
        out += _quote(a) + " "
    return out^


def _build() raises -> CommandTree[NoState]:
    var root = Command[NoState]("pop")
    root.short = "Send emails from your terminal"
    root.hooks.run = "pop"
    root.args = Optional[ArgsRule](ArgsRule.arbitrary())
    var tree = CommandTree[NoState](root^, NoState())
    var fs = tree.flags(tree.root())
    _ = fs[].string_slice("bcc", List[String](), "BCC recipients")
    _ = fs[].string_slice("cc", List[String](), "CC recipients")
    _ = fs[].string_slice("attach", List[String](), "Email's attachments", "a")
    _ = fs[].string_slice("to", List[String](), "Recipients", "t")
    _ = fs[].string("body", "", "Email's contents", "b")
    _ = fs[].bool("plaintext", False, "Whether to send email in plaintext")
    _ = fs[].string("from", "", "Email's sender", "f")
    _ = fs[].string("subject", "", "Email's subject", "s")
    _ = fs[].bool("preview", False, "Whether to preview the email before sending")
    _ = fs[].bool("unsafe", False, "Whether to allow unsafe HTML in the email body (Experimental)", "u")
    _ = fs[].string("signature", "", "Signature to display at the end of the email.", "x")
    _ = fs[].string("smtp.host", "", "Host of the SMTP server", "H")
    _ = fs[].int("smtp.port", 587, "Port of the SMTP server", "P")
    _ = fs[].string("smtp.username", "", "Username of the SMTP server", "U")
    _ = fs[].string("smtp.password", "", "Password of the SMTP server", "p")
    _ = fs[].string("smtp.encryption", "", "Encryption type of the SMTP server (starttls, ssl, or none)", "e")
    _ = fs[].bool("smtp.insecure", False, "Skip TLS verification with SMTP server", "i")
    _ = fs[].string("resend.key", "", "API key for the Resend.com", "r")
    _ = fs[].bool("oauth", False, "Use OAuth for Resend authentication")
    return tree^


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    if slot != SLOT_RUN:
        return
    run(inv.flags())


def main() raises:
    var tree = _build()
    var st = FangSettings()
    st.version = VERSION
    st.without_completions = True
    var res = execute_with[NoState](tree, _args(), st, _hook)
    if res:
        exit(1)
