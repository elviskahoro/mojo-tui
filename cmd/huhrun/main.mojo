"""A tiny form run on the controlling terminal, for the pty check.

Asks for a name and a confirmation, then prints `name=<v> confirm=<b>` and
exits 0 when the form completed, or prints `aborted` and exits 1.
scripts/run_huh_pty_checks.py drives it under a real pty.
"""

from std.sys import exit

from tui.huh.form import Form, FormField
from tui.huh.run import run_tty


def main() raises:
    var g = List[FormField]()
    var name = FormField.input("name")
    name.title = "Name"
    g.append(name^)
    var ok = FormField.confirm_field("ok")
    ok.title = "Proceed?"
    g.append(ok^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var form = Form(gs^)
    if run_tty(form, 0, 1):
        print(
            "name="
            + form.groups[0][0].value()
            + " confirm="
            + form.groups[0][1].value()
        )
    else:
        print("aborted")
        exit(1)
