"""Rune sanitizer: clean up invalid Unicode."""

def sanitize_rune(r: String) -> String:
    """Sanitize a rune, replacing invalid UTF-8 sequences."""
    # For now, just return the rune as-is; full Unicode validation would be here
    return r
