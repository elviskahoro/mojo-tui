"""FORM-154: accessible-mode transcripts against
tests/goldens/huh/accessible/*.stripped.golden (inline copies)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.huh.accessible import (
    LineReader,
    prompt_int,
    prompt_string,
    Check,
    CHECK_LIMIT,
    accessible_confirm,
    accessible_input,
    accessible_multiselect,
    accessible_note,
    accessible_select,
    accessible_filepicker,
    AccessibleField,
    run_accessible_form,
    FIELD_NOTE,
    FIELD_INPUT,
    FIELD_SELECT,
    FIELD_MULTISELECT,
    FIELD_CONFIRM,
)


def test_form_154_confirm_invalid_then_yes() raises:
    """FORM-154: confirm re-prompts on invalid input."""
    var out = String()
    var rd = LineReader("maybe\nYES\n")
    var v = accessible_confirm(out, rd, "Continue?", False)
    assert_true(v)
    assert_equal(
        out,
        "Continue? [y/N] invalid input. please try again\nContinue? [y/N] ",
    )


def test_form_154_select() raises:
    """FORM-154: select by number without trailing newline."""
    var out = String()
    var rd = LineReader("2")
    var keys: List[String] = ["a", "b"]
    var i = accessible_select(out, rd, "", keys, -1, List[String](), "")
    assert_equal(i, 1)
    assert_equal(out, "Select: \n1. a\n2. b\nEnter a number between 1 and 2: ")


def test_form_154_select_single_option() raises:
    """FORM-154: single option wording and Invalid: must be 1."""
    var out = String()
    var rd = LineReader("\n1\n")
    var keys: List[String] = ["a"]
    var i = accessible_select(out, rd, "", keys, -1, List[String](), "")
    assert_equal(i, 0)
    assert_equal(
        out,
        (
            "Select: \n1. a\nThere is only one option available; enter the number"
            " 1:Invalid: must be 1\nThere is only one option available; enter the"
            " number 1:"
        ),
    )


def test_form_154_input_eof_and_limit() raises:
    """FORM-154: EOF prints a newline; limits count runes (D6, FORM-177)."""
    var out = String()
    var rd = LineReader("")
    assert_equal(accessible_input(out, rd, "Never answered", ""), "")
    assert_equal(out, "Never answered \n")
    var o2 = String()
    var r2 = LineReader("héllo\nhello\n")
    assert_equal(accessible_input(o2, r2, "Word", "", 5), "héllo")
    assert_equal(o2, "Word ")
    var o3 = String()
    var r3 = LineReader("toolong\nok\n")
    assert_equal(accessible_input(o3, r3, "Word", "", 5), "ok")
    assert_equal(o3, "Word Input cannot exceed 5 characters\nWord ")


def test_form_154_note_and_multiselect() raises:
    """FORM-154: note output and multiselect limit message."""
    var o = String()
    accessible_note(o, "Heads up", "")
    assert_equal(o, "Heads up\n")
    var out = String()
    var rd = LineReader("1\n2\n1\n2\n0\n")
    var keys: List[String] = ["Cheese", "Olives", "Peppers"]
    var sel: List[Bool] = [False, False, False]
    accessible_multiselect(out, rd, "Toppings", keys, sel, 1)
    assert_true(sel[1] and not sel[0])
    assert_true("You can't select more than 1 options.\n\n1. ✓ Cheese" in out)


def test_form_202_multi_group() raises:
    """FORM-202, FORM-204: every field in order, blank line after each."""
    var fs = List[AccessibleField]()
    var n = AccessibleField(FIELD_NOTE, "Welcome")
    n.description = "Accessible mode asks every field."
    fs.append(n^)
    fs.append(AccessibleField(FIELD_INPUT, "Name"))
    var c = AccessibleField(FIELD_SELECT, "Color")
    c.keys = ["Red", "Blue"]
    fs.append(c^)
    var t = AccessibleField(FIELD_MULTISELECT, "Toppings")
    t.keys = ["Cheese", "Olives"]
    t.limit = 2
    fs.append(t^)
    fs.append(AccessibleField(FIELD_CONFIRM, "Done?"))
    var out = String()
    var err = run_accessible_form(out, fs, "Ada\n2\n1\n0\ny\n")
    assert_equal(err, "")
    assert_equal(fs[1].str_value, "Ada")
    assert_equal(fs[2].index_value, 1)
    assert_true(fs[3].selected[0] and not fs[3].selected[1])
    assert_true(fs[4].bool_value)
    assert_true(
        out.startswith(
            "Welcome\nAccessible mode asks every field.\n\nName \nColor \n1. Red\n"
        )
    )
    assert_true(out.endswith("Done? [y/N] \n"))


def test_form_022_timeout_unsupported() raises:
    """FORM-022: a timeout errors before any prompt."""
    var out = String()
    var fs = List[AccessibleField]()
    fs.append(AccessibleField(FIELD_INPUT, "x"))
    var err = run_accessible_form(out, fs, "", True)
    assert_equal(err, "timeout is not supported in accessible mode")
    assert_equal(out, "")


def test_form_172_filepicker() raises:
    """FORM-172: open check, allowed types, then user validator; EOF keeps
    the default."""
    var none = List[String]()
    var o1 = String()
    var r1 = LineReader("nope.txt\npixi.toml\n")
    assert_equal(
        accessible_filepicker(o1, r1, "File:", "", none, none, ""), "pixi.toml"
    )
    assert_equal(o1, "File: not a file\nFile: ")
    var o2 = String()
    var r2 = LineReader("pixi.toml\nsrc/huh/accessible.mojo\n")
    var types: List[String] = [".mojo"]
    assert_equal(
        accessible_filepicker(o2, r2, "", "", types, none, ""),
        "src/huh/accessible.mojo",
    )
    assert_equal(o2, "Choose a file: cannot select: pixi.toml\nChoose a file: ")
    var o3 = String()
    var r3 = LineReader("\n")
    assert_equal(
        accessible_filepicker(o3, r3, "", "pixi.toml", none, none, ""),
        "pixi.toml",
    )
    assert_equal(o3, "Choose a file: not a file\nChoose a file: \n")
    var o4 = String()
    var r4 = LineReader("pixi.toml\nsrc/huh/accessible.mojo\n")
    var bad: List[String] = ["pixi.toml"]
    assert_equal(
        accessible_filepicker(o4, r4, "", "", none, bad, "only mojo"),
        "src/huh/accessible.mojo",
    )
    assert_equal(o4, "Choose a file: only mojo\nChoose a file: ")


def test_form_205_209_validators_in_prompts() raises:
    """FORM-173, FORM-174, FORM-177, FORM-205, FORM-209: not-empty retry, raw-line validation, and
    the Input vs Text order of validator and limit."""
    var o = String()
    var r = LineReader("\n  Ada  \n")
    assert_equal(accessible_input(o, r, "Name", "", 0, 1), "Ada")
    assert_equal(o, "Name input cannot be empty\nName ")
    var o2 = String()
    var r2 = LineReader("toolongvalue\nabcdef\nabc\n")
    var v = accessible_input(o2, r2, "T", "", 3, 5, 0, True)
    assert_equal(v, "abc")
    assert_equal(
        o2,
        (
            "T Input cannot exceed 3 characters\nT Input cannot exceed 3"
            " characters\nT input must be at least 5 characters long\nT \n"
        ),
    )
    var o3 = String()
    var r3 = LineReader("ab\nab\n")
    assert_equal(accessible_input(o3, r3, "Word", "", 0, 0, 3), "ab")


def test_form_206_207_prompt_eof_and_int_range() raises:
    """FORM-206: EOF prints a newline and returns the default unvalidated;
    FORM-207: an int in range passes, an empty line passes with a default,
    and the error names the range (or the single value)."""
    var out = String()
    var rd = LineReader("")
    var c = Check(CHECK_LIMIT)
    c.min_len = 5
    assert_equal(prompt_string(out, rd, "Name: ", "dflt", c), "dflt")
    assert_equal(out, "Name: \n")
    var o2 = String()
    var r2 = LineReader("abc\n7\n")
    assert_equal(prompt_int(o2, r2, "N: ", 1, 10, -1), 7)
    assert_equal(o2, "N: Invalid: must be a number between 1 and 10\nN: ")
    var o3 = String()
    var r3 = LineReader("\n")
    assert_equal(prompt_int(o3, r3, "N: ", 1, 10, 4), 4)
    var o4 = String()
    var r4 = LineReader("2\n1\n")
    assert_equal(prompt_int(o4, r4, "N: ", 1, 1, -1), 1)
    assert_equal(o4, "N: Invalid: must be 1\nN: ")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
