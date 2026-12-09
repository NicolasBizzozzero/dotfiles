"""Run by the Python prompt (the REPL) when it starts.

PYTHONSTARTUP, in ~/.config/zsh/.variables.sh, points here. Python runs
this file for an interactive prompt only: not for a script, not for
`python -c`. It runs in the prompt's own namespace, so what it imports
can be used directly.

What it does:

- a few modules used often at the prompt are imported already;
- in a virtualenv, the prompt shows its name, e.g. "(TwitterMonitor) >>> ";
- results are shown by rich: in colour, and a long one over several lines;
- better_exceptions, which shows the values in each line of a traceback,
  also works for what is typed at the prompt, not only for files.

Each piece checks what it needs first. When something is missing, a
module in a virtualenv or a private part of Python in a later version,
that piece does nothing and the prompt works as usual.
"""

# Ready to use at the prompt. All are light, and most are loaded by Python
# already; the 3.14 prompt also completes module names after `import`.
import collections
import itertools
import json
import math
import os
import re
from pathlib import Path


def _setup():
    import sys

    # IPython and Jupyter kernels run this file too (their exec_PYTHONSTARTUP
    # setting), and have their own prompt, display and tracebacks.
    if "IPython" in sys.modules:
        return
    _name_the_virtualenv()
    _show_results_with_rich()
    _better_exceptions_at_the_prompt()


def _name_the_virtualenv():
    """Start the prompt with the virtualenv's name, when in one.

    The system Python and a project's virtualenv do not have the same
    packages (rich and better_exceptions are only in the system one), so it
    helps to see which one this is.
    """
    import sys

    if sys.prefix == sys.base_prefix:
        return
    folder = Path(sys.prefix)
    # A project's virtualenv is usually its .venv folder: name the project
    name = (
        folder.parent.name if folder.name in (".venv", "venv", "env") else folder.name
    )
    sys.ps1 = f"({name}) >>> "
    # Continuation lines, aligned under the first one
    sys.ps2 = " " * (len(name) + 3) + "... "


def _show_results_with_rich():
    """Show each result with rich.pretty: in colour, a long one over several lines.

    rich takes about a tenth of a second to import, so it is imported when
    the first result is shown, not when the prompt starts. Without rich,
    results are shown as usual.
    """
    import sys
    from importlib.util import find_spec

    if find_spec("rich") is None:
        return

    def show_with_rich(value):
        try:
            from rich import pretty

            pretty.install()  # makes rich's own function sys.displayhook
        except Exception:
            sys.displayhook = sys.__displayhook__
        sys.displayhook(value)

    sys.displayhook = show_with_rich


def _better_exceptions_at_the_prompt():
    """Let better_exceptions read the lines typed at the prompt.

    better_exceptions (python-better-exceptions, on when BETTER_EXCEPTIONS
    is set; in virtualenvs through ~/.config/python/site/sitecustomize.py)
    shows the value of each name in the line that failed. It reads that line
    from linecache, by file name. Since Python 3.13 the prompt keeps what
    was typed elsewhere in linecache, by code object, so better_exceptions
    finds nothing for "<python-input-3>" and shows a traceback without any
    line at all. Before it formats one, this copies the lines typed under
    the name it asks for.

    Python's own traceback reads them by itself, and does not go through
    sys.excepthook: this only wraps one that something replaced.
    """
    import linecache
    import sys

    better_exceptions = sys.excepthook
    if better_exceptions is sys.__excepthook__:
        return
    # Private, added in 3.13: may change in a later version
    lines_of = getattr(linecache, "_getlines_from_code", None)
    if lines_of is None:
        return

    def tracebacks(error):
        seen = set()
        while error is not None and id(error) not in seen:
            seen.add(id(error))
            yield error.__traceback__
            error = error.__cause__ or error.__context__

    def excepthook(kind, error, traceback):
        try:
            for step in (traceback, *tracebacks(error)):
                while step is not None:
                    code = step.tb_frame.f_code
                    name = code.co_filename
                    if name.startswith("<") and name not in linecache.cache:
                        lines = lines_of(code)
                        if lines:
                            # No modification time: linecache.checkcache keeps it
                            linecache.cache[name] = (
                                sum(map(len, lines)),
                                None,
                                lines,
                                name,
                            )
                    step = step.tb_next
        except Exception:
            pass
        better_exceptions(kind, error, traceback)

    sys.excepthook = excepthook


_setup()
del (
    _setup,
    _name_the_virtualenv,
    _show_results_with_rich,
    _better_exceptions_at_the_prompt,
)
