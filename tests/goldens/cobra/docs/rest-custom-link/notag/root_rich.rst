.. _root_rich:

root rich
---------

Rich formatting <tags> & *stars* `ticks`

Synopsis
~~~~~~~~


First paragraph with **bold**, _under_, a \backslash and a - dash.

Second paragraph:
  indented line
- bullet one
- bullet two
.dot at line start
'quote at line start

::

  root rich [flags]

Examples
~~~~~~~~

::

    rich --mode=fast file.txt
    rich -l 3 # comment

Options
~~~~~~~

::

      --color string[="always"]   colour mode (default "auto")
  -h, --help[=true|false]         help for rich
  -l, --level count               verbosity level
      --long-usage string         a very long usage string that goes on and on and on to exceed sixty bytes for yaml
  -m, --mode mode                 the mode to use (default "auto")
      --sd[=true|false]           shorthand deprecated
      --tags strings              tags to apply (default [a,b])

Options inherited from parent commands
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

::

  -r, --rootflag string    (default "two")
  -t, --strtwo string     help message for parent flag strtwo (default "two")

SEE ALSO
~~~~~~~~

* :ref:`root <root>` 	 - Root short description

