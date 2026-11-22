"""tui.cobra.doc: the doc/ generators (spf13 cobra doc package, 09 §4.19
COB-390..COB-395).

`md_docs` (markdown), `rest_docs` (reStructuredText), `man_docs` (man pages
through the shared roff writer, README D13) and `yaml_docs` (yaml.v3-shaped
reference files), all over the self-contained `model` projection of a cobra
command tree. Everything is byte-pinned by `tests/goldens/cobra/docs/` and
exercised in `tests/test_w5_17_doc_generators.mojo`.

Upstream (read for behaviour only): spf13 cobra `doc/` at adbc881, plus
cpuguy83/go-md2man v2.0.6 + russross/blackfriday v2.1.0 (through
`tui.roff`) and go.yaml.in/yaml/v3 v3.0.4 (emitter rules ported inside
`yaml_docs`).
"""

from tui.cobra.doc.gotime import GoTime, from_epoch
from tui.cobra.doc.gotime import format as go_format
from tui.cobra.doc.man_docs import GenManHeader, gen_man, gen_man_tree
from tui.cobra.doc.man_docs import gen_man_tree_from_opts
from tui.cobra.doc.md_docs import gen_markdown, gen_markdown_custom
from tui.cobra.doc.md_docs import gen_markdown_tree, gen_markdown_tree_custom
from tui.cobra.doc.model import DocFlag, DocTree, doc_bool_flag
from tui.cobra.doc.rest_docs import gen_rest, gen_rest_custom
from tui.cobra.doc.rest_docs import gen_rest_tree, gen_rest_tree_custom
from tui.cobra.doc.util import DocEnv, DocFile, force_multi_line
from tui.cobra.doc.yaml_docs import gen_yaml, gen_yaml_custom
from tui.cobra.doc.yaml_docs import gen_yaml_tree, gen_yaml_tree_custom
