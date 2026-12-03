"""tui.bubbles.ids: process-wide component ids (spec 03 CMP-CORE).

Go uses a package-level atomic counter per component; Mojo 1.2 has no global
variables, so the counter lives in one anonymous page mapped at a fixed hint
address with MAP_FIXED_NOREPLACE: the first caller creates it (zero-filled),
every later caller (including the loser of a race) finds it already mapped.
Components are constructed on the message-loop thread (D4), so the
read-modify-write is not atomic across threads; ids only need to be unique
among live components.
"""

from std.ffi import c_int, external_call

comptime _ADDR = 0x5A7A00000000
comptime _PROT_RW = 3
comptime _MAP_PRIVATE_ANON_NOREPLACE = 0x2 | 0x20 | 0x100000


def next_component_id() -> Int:
    var want = Pointer[mut=True, Int64, MutUntrackedOrigin](unsafe_from_address=_ADDR)
    var got = external_call["mmap", Int](
        _ADDR,
        4096,
        c_int(_PROT_RW),
        c_int(_MAP_PRIVATE_ANON_NOREPLACE),
        c_int(-1),
        Int(0),
    )
    # Success returns _ADDR; EEXIST/other returns MAP_FAILED (-1) and the
    # page is already ours to use.
    _ = got
    var v = want[] + 1
    want[] = v
    return Int(v)
