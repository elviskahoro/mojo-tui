"""tui.gocompat: the shared Go standard-library compatibility module
(10-pflag §3.8; owned by task W5.10, reused by 05-log LOG-159 and
03-components CMP-TMR-008).

Everything here reproduces Go 1.21 stdlib byte for byte and is pinned by
the tables under tests/goldens/pflag/gocompat/ (quote, strconv_parse,
format_float, duration, csv, net, time_parse, hex_base64). W5.8's
minimal quoting in tui.pflag.values was replaced by this module.
"""

from tui.gocompat.csv import (
    CSVReader,
    csv_read,
    csv_write_record,
)
from tui.gocompat.duration import (
    GoDuration,
    duration_string,
    parse_duration,
)
from tui.gocompat.floats import (
    f32_bits,
    f32_from_bits,
    f64_bits,
    f64_from_bits,
    format_float_f6,
    format_float_g_shortest,
)
from tui.gocompat.gotime import (
    GoTime,
    days_from_civil,
    go_time_format_rfc3339nano,
    go_time_is_zero,
    go_time_parse,
)
from tui.gocompat.hexb64 import (
    base64_std_decode,
    base64_std_encode,
    hex_decode,
    hex_encode_upper,
)
from tui.gocompat.net import (
    IP,
    IPMask,
    IPNet,
    ip_is_v4,
    ip_string,
    mask_string,
    net_string,
    parse_cidr,
    parse_ip,
    parse_ipv4_mask,
)
from tui.gocompat.quote import (
    go_quote,
    go_quote_rune,
    go_time_quote,
    is_go_printable,
    utf8_decode,
    utf8_encode,
    utf8_seq_len,
)
from tui.gocompat.strconv import (
    go_atoi,
    go_parse_bool,
    go_parse_float,
    go_parse_int,
    go_parse_uint,
)
