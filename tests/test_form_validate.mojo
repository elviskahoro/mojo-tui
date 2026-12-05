"""FORM-173..176: validator messages against
tests/goldens/huh/validation/helpers.json; lengths count runes."""

from std.testing import TestSuite, assert_equal

from tui.huh.validate import (
    validate_length,
    validate_max_length,
    validate_min_length,
    validate_not_empty,
    validate_one_of,
)

from tests.huh_validation_data import validation_cases


def apply(spec: String, input: String) raises -> String:
    var name = String(spec.split("(")[0])
    var args = String()
    if "(" in spec:
        var rest = String(spec.split("(")[1])
        args = String(rest.split(")")[0])
    if name == "ValidateNotEmpty":
        return validate_not_empty(input)
    if name == "ValidateMinLength":
        return validate_min_length(input, atol(args))
    if name == "ValidateMaxLength":
        return validate_max_length(input, atol(args))
    if name == "ValidateLength":
        var p = args.split(",")
        return validate_length(input, atol(String(p[0])), atol(String(p[1])))
    var opts = List[String]()
    for o in args.split(","):
        opts.append(String(o))
    return validate_one_of(input, opts)


def test_form_173_to_176_validators() raises:
    """FORM-173, FORM-174, FORM-175, FORM-176: every golden row."""
    var c = validation_cases()
    for i in range(0, len(c), 3):
        assert_equal(apply(c[i], c[i + 1]), c[i + 2], c[i] + " on " + c[i + 1])


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
