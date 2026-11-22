"""GENERATED FILE — do not edit by hand.

Golden cases for tests/test_w3_2_commands.mojo (task W3.2,
02-runtime §4.3, decisions D2/D16). Source of truth:
tests/goldens/bubbletea/unit/batch_sequence_compaction.json
(RT-034, RT-036, RT-037 per MANIFEST.tsv).
Regenerate with: python3 tools/goldens/gen_w3_2_data.py
"""

from std.collections import List


def _ints(*xs: Int) -> List[Int]:
    var out = List[Int](capacity=len(xs))
    for v in xs:
        out.append(v)
    return out^


@fieldwise_init
struct CompactionCase(Copyable, Movable):
    """One compaction case: input cmd codes, the expected
    Cmd.shape() of batch(input)/sequence(input), and the
    markers of the messages delivered once the compacted
    command runs. Input codes: 0 none, 1 emit "a", 2 emit
    "b", 3 quit, 4 batch(a, b), 5 sequence(a, b). Delivered
    markers: 1 = app msg a, 2 = app msg b, -1 = QuitMsg.
    """

    var name: String
    var input: List[Int]
    var batch_shape: String
    var sequence_shape: String
    var batch_delivered: List[Int]
    var sequence_delivered: List[Int]


def compaction_cases() -> List[CompactionCase]:
    var out = List[CompactionCase]()
    out.append(
        CompactionCase(
            name=String("no cmds"),
            input=_ints(),
            batch_shape=String("none"),
            sequence_shape=String("none"),
            batch_delivered=_ints(),
            sequence_delivered=_ints(),
        )
    )
    out.append(
        CompactionCase(
            name=String("single nil"),
            input=_ints(0),
            batch_shape=String("none"),
            sequence_shape=String("none"),
            batch_delivered=_ints(),
            sequence_delivered=_ints(),
        )
    )
    out.append(
        CompactionCase(
            name=String("all nil"),
            input=_ints(0, 0),
            batch_shape=String("none"),
            sequence_shape=String("none"),
            batch_delivered=_ints(),
            sequence_delivered=_ints(),
        )
    )
    out.append(
        CompactionCase(
            name=String("single cmd"),
            input=_ints(1),
            batch_shape=String("emit"),
            sequence_shape=String("emit"),
            batch_delivered=_ints(1),
            sequence_delivered=_ints(1),
        )
    )
    out.append(
        CompactionCase(
            name=String("single cmd among nils"),
            input=_ints(0, 1, 0),
            batch_shape=String("emit"),
            sequence_shape=String("emit"),
            batch_delivered=_ints(1),
            sequence_delivered=_ints(1),
        )
    )
    out.append(
        CompactionCase(
            name=String("two cmds"),
            input=_ints(1, 2),
            batch_shape=String("batch[emit,emit]"),
            sequence_shape=String("seq[emit,emit]"),
            batch_delivered=_ints(1, 2),
            sequence_delivered=_ints(1, 2),
        )
    )
    out.append(
        CompactionCase(
            name=String("mixed nil cmds"),
            input=_ints(0, 3, 0, 3, 0, 0),
            batch_shape=String("batch[quit,quit]"),
            sequence_shape=String("seq[quit,quit]"),
            batch_delivered=_ints(-1, -1),
            sequence_delivered=_ints(-1, -1),
        )
    )
    out.append(
        CompactionCase(
            name=String("nested batch"),
            input=_ints(1, 4),
            batch_shape=String("batch[emit,batch[emit,emit]]"),
            sequence_shape=String("seq[emit,batch[emit,emit]]"),
            batch_delivered=_ints(1, 1, 2),
            sequence_delivered=_ints(1, 1, 2),
        )
    )
    out.append(
        CompactionCase(
            name=String("nested sequence"),
            input=_ints(1, 5),
            batch_shape=String("batch[emit,seq[emit,emit]]"),
            sequence_shape=String("seq[emit,seq[emit,emit]]"),
            batch_delivered=_ints(1, 1, 2),
            sequence_delivered=_ints(1, 1, 2),
        )
    )
    return out^
