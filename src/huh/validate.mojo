"""tui.huh.validate: built-in validators (FORM-173..176).

Each returns the error message, or "" when the input is valid. Lengths count
runes (code points).
"""


def validate_min_length(s: String, v: Int) -> String:
    if s.count_codepoints() < v:
        return "input must be at least " + String(v) + " characters long"
    return String()


def validate_max_length(s: String, v: Int) -> String:
    if s.count_codepoints() > v:
        return "input must be at most " + String(v) + " characters long"
    return String()


def validate_not_empty(s: String) -> String:
    if validate_min_length(s, 1).byte_length() > 0:
        return "input cannot be empty"
    return String()


def validate_length(s: String, minl: Int, maxl: Int) -> String:
    var e = validate_min_length(s, minl)
    if e.byte_length() > 0:
        return e
    return validate_max_length(s, maxl)


def validate_one_of(s: String, options: List[String]) -> String:
    for o in options:
        if o == s:
            return String()
    return "invalid option: " + s
