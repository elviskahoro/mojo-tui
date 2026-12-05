"""COB-184, COB-185: the template engine subset."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal

from tui.cobra.template import render


def _vars() -> Dict[String, String]:
    var v = Dict[String, String]()
    v["UseLine"] = "root [flags]"
    v["Version"] = "1.0.0"
    v["Long"] = "text  \n\n"
    v["Flag"] = "true"
    v["Empty"] = ""
    return v^


def test_cob_184_fields() raises:
    """COB-184: WORKS {{.UseLine}} and the version template."""
    assert_equal(render("WORKS {{.UseLine}}\n", _vars()), "WORKS root [flags]\n")
    assert_equal(
        render("customized version: {{.Version}}", _vars()),
        "customized version: 1.0.0",
    )


def test_cob_184_if_else() raises:
    """COB-184: if/else/end with truthiness."""
    assert_equal(render("{{if .Flag}}a{{else}}b{{end}}", _vars()), "a")
    assert_equal(render("{{if .Empty}}a{{else}}b{{end}}", _vars()), "b")
    assert_equal(
        render("{{if .Flag}}{{if .Empty}}x{{else}}y{{end}}{{end}}z", _vars()), "yz"
    )


def test_cob_185_functions_and_pipes() raises:
    """COB-185: trimRightSpace, trim, appendIfNotPresent, rpad, gt, eq."""
    assert_equal(render("[{{.Long | trimRightSpace}}]", _vars()), "[text]")
    assert_equal(render("[{{trim .Long}}]", _vars()), "[text]")
    assert_equal(render('{{appendIfNotPresent "ab" "c"}}', _vars()), "ab c")
    assert_equal(render('{{appendIfNotPresent "abc" "c"}}', _vars()), "abc")
    assert_equal(render('{{rpad "ab" 4}}|', _vars()), "ab  |")
    assert_equal(render('{{if gt 3 2}}y{{end}}{{if eq "a" "b"}}n{{end}}', _vars()), "y")


def test_trim_markers() raises:
    """`{{-` / `-}}` trim neighbouring whitespace."""
    assert_equal(render("a  {{- .Version -}}  b", _vars()), "a1.0.0b")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
