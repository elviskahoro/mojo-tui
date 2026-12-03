"""GENERATED FILE - do not edit by hand.

Textinput goldens (tests/goldens/bubbles/filepicker, bubbles@1deada9, D16).
Regenerate with `python3 -I tools/bubbles/gen_filepicker_data.py`."""

from std.collections import List


def plain_views() -> List[String]:
    var o = List[String]()
    o.append("empty_directory")
    o.append(
        "  Bummer. No Files Found.\n                         \n                    "
        "     "
    )
    o.append("files_sizes_permissions")
    o.append(
        "> -rw-r--r--     0B a-empty\n  -rw-r--r--   999B b-999\n  -rw-r--r--  1.0kB"
        " c-1000\n  -rw-r-----   12kB d-12000\n  -rw-------  1.2MB e-1200000\n "
        " -rwxr-xr-x  2.5MB f-exec\n  Lrwxrwxrwx     5B g-link → files/b-999\n\n\n\n"
    )
    o.append("tree_allowed_types")
    o.append(
        "> alpha\n  beta\n  README.md\n  Zeta.txt\n  image.png\n  link-to-dir →"
        " tree/alpha\n  link-to-file → tree/main.go\n  main.go\n  script.sh\n\n\n\n"
    )
    o.append("tree_allowed_types_last_selected")
    o.append(
        "  alpha\n  beta\n  README.md\n  Zeta.txt\n  image.png\n  link-to-dir →"
        " tree/alpha\n  link-to-file → tree/main.go\n  main.go\n> script.sh\n\n\n\n"
    )
    o.append("tree_no_size")
    o.append(
        "> drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n  -rw-r--r-- image.png\n  Lrwxrwxrwx link-to-dir → tree/alpha\n "
        " Lrwxrwxrwx link-to-file → tree/main.go\n  -rw-r--r-- main.go\n  -rwxr-xr-x"
        " script.sh\n\n\n\n"
    )
    o.append("tree_show_hidden")
    o.append(
        "> drwxr-xr-x .hiddendir\n  drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-------"
        " .env\n  -rw-r--r-- README.md\n  -r--r--r-- Zeta.txt\n  -rw-r--r-- image.png\n"
        "  Lrwxrwxrwx link-to-dir → tree/alpha\n  Lrwxrwxrwx link-to-file →"
        " tree/main.go\n  -rw-r--r-- main.go\n  -rwxr-xr-x script.sh\n\n"
    )
    return o^


def navigation_steps() -> List[String]:
    var o = List[String]()
    o.append("WindowSize 60x9 (height 4)")
    o.append("tree")
    o.append("tree/alpha")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "> drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("j")
    o.append("tree")
    o.append("tree/beta")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  drwxr-xr-x alpha\n> drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("j")
    o.append("tree")
    o.append("tree/README.md")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  drwxr-xr-x alpha\n  drwxr-xr-x beta\n> -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("j")
    o.append("tree")
    o.append("tree/Zeta.txt")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-r--r-- README.md\n> -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("j")
    o.append("tree")
    o.append("tree/image.png")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r-- Zeta.txt\n> -rw-r--r--"
        " image.png\n"
    )
    o.append("j")
    o.append("tree")
    o.append("tree/link-to-dir")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  -rw-r--r-- README.md\n  -r--r--r-- Zeta.txt\n  -rw-r--r-- image.png\n>"
        " Lrwxrwxrwx link-to-dir → tree/alpha\n"
    )
    o.append("k")
    o.append("tree")
    o.append("tree/image.png")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  -rw-r--r-- README.md\n  -r--r--r-- Zeta.txt\n> -rw-r--r-- image.png\n "
        " Lrwxrwxrwx link-to-dir → tree/alpha\n"
    )
    o.append("G")
    o.append("tree")
    o.append("tree/script.sh")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  Lrwxrwxrwx link-to-dir → tree/alpha\n  Lrwxrwxrwx link-to-file →"
        " tree/main.go\n  -rw-r--r-- main.go\n> -rwxr-xr-x script.sh\n"
    )
    o.append("g")
    o.append("tree")
    o.append("tree/alpha")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "> drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("J")
    o.append("tree")
    o.append("tree/image.png")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "> -rw-r--r-- image.png\n  Lrwxrwxrwx link-to-dir → tree/alpha\n  Lrwxrwxrwx"
        " link-to-file → tree/main.go\n  -rw-r--r-- main.go\n"
    )
    o.append("K")
    o.append("tree")
    o.append("tree/alpha")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "> drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("down")
    o.append("tree")
    o.append("tree/beta")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  drwxr-xr-x alpha\n> drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("ctrl+n")
    o.append("tree")
    o.append("tree/README.md")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  drwxr-xr-x alpha\n  drwxr-xr-x beta\n> -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("up")
    o.append("tree")
    o.append("tree/beta")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  drwxr-xr-x alpha\n> drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("ctrl+p")
    o.append("tree")
    o.append("tree/alpha")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "> drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("pgdown")
    o.append("tree")
    o.append("tree/image.png")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "> -rw-r--r-- image.png\n  Lrwxrwxrwx link-to-dir → tree/alpha\n  Lrwxrwxrwx"
        " link-to-file → tree/main.go\n  -rw-r--r-- main.go\n"
    )
    o.append("pgup")
    o.append("tree")
    o.append("tree/alpha")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "> drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("l (open alpha)")
    o.append("tree/alpha")
    o.append("tree/alpha/inner.go")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append("> -rw-r--r-- inner.go\n  -rw------- notes.md\n\n\n")
    o.append("j")
    o.append("tree/alpha")
    o.append("tree/alpha/notes.md")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append("  -rw-r--r-- inner.go\n> -rw------- notes.md\n\n\n")
    o.append("enter (select notes.md)")
    o.append("tree/alpha")
    o.append("tree/alpha/notes.md")
    o.append("tree/alpha/notes.md")
    o.append("1")
    o.append("tree/alpha/notes.md")
    o.append("0")
    o.append("4")
    o.append("  -rw-r--r-- inner.go\n> -rw------- notes.md\n\n\n")
    o.append("h (back, restores selection)")
    o.append("tree")
    o.append("tree/alpha")
    o.append("tree/alpha/notes.md")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "> drwxr-xr-x alpha\n  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r--"
        " Zeta.txt\n"
    )
    o.append("j×4")
    o.append("tree")
    o.append("tree/image.png")
    o.append("tree/alpha/notes.md")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append(
        "  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r-- Zeta.txt\n> -rw-r--r--"
        " image.png\n"
    )
    o.append("enter on a disabled file")
    o.append("tree")
    o.append("tree/image.png")
    o.append("tree/image.png")
    o.append("0")
    o.append("")
    o.append("1")
    o.append("4")
    o.append(
        "  drwxr-xr-x beta\n  -rw-r--r-- README.md\n  -r--r--r-- Zeta.txt\n> -rw-r--r--"
        " image.png\n"
    )
    o.append('backspace at "tree" goes to "."')
    o.append(".")
    o.append("empty")
    o.append("tree/image.png")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append("> drwxr-xr-x empty\n  drwxr-xr-x files\n  drwxr-xr-x tree\n\n")
    o.append('esc at "." stays "."')
    o.append(".")
    o.append("empty")
    o.append("tree/image.png")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("4")
    o.append("> drwxr-xr-x empty\n  drwxr-xr-x files\n  drwxr-xr-x tree\n\n")
    return o^


def no_window_size_steps() -> List[String]:
    var o = List[String]()
    o.append("no WindowSizeMsg")
    o.append("tree")
    o.append("tree/alpha")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("> drwxr-xr-x alpha\n")
    o.append("l into alpha")
    o.append("tree/alpha")
    o.append("tree/alpha/inner.go")
    o.append("")
    o.append("0")
    o.append("")
    o.append("0")
    o.append("0")
    o.append("> -rw-r--r-- inner.go\n")
    o.append("h, enter on alpha with DirAllowed (selects and descends)")
    o.append("tree/alpha")
    o.append("tree/alpha/inner.go")
    o.append("tree/alpha")
    o.append("1")
    o.append("tree/alpha")
    o.append("0")
    o.append("0")
    o.append("> -rw-r--r-- inner.go\n")
    return o^
