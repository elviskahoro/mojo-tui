"""tui.huh.input: drive a form from raw terminal input bytes.

`feed_bytes` decodes the bytes with the terminal decoder (`tui.term`) and
passes each key press to `Form.key` by its keystroke name (`enter`, `up`,
`shift+tab`, `ctrl+c`, ...). Other events (mouse, focus, paste markers) are
ignored: the form model only reacts to keys. The program loop that reads a
tty and renders `Form.view()` builds on this.
"""

from tui.huh.form import Form
from tui.term.decoder import EVENT_KEY_PRESS, ScanDecoder


def feed_bytes(mut form: Form, data: String):
    """Decode `data` and send every key press to `form`."""
    var buf = List[UInt8](data.as_bytes())
    var decoder = ScanDecoder()
    var i = 0
    while i < len(buf):
        var r = decoder.decode(buf, i)
        var consumed = r[0]
        if consumed <= 0:
            break
        i += consumed
        if r[1].kind == EVENT_KEY_PRESS:
            form.key(r[1].key.string())
