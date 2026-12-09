"""IPython's settings: the terminal `ipython`, and Jupyter kernels too.

Only what differs from IPython's defaults. `ipython profile create
--profile=reference` writes a copy of every setting, with its default and
what it does.

IPython also runs PYTHONSTARTUP (~/.config/python/startup.py): the common
modules it imports are ready here too.
"""

c = get_config()  # noqa: F821, given by IPython when it reads this file

# Tracebacks show the value of each name in the lines shown, and of each
# function's arguments, as better_exceptions does in plain Python (which
# IPython does not use)
c.InteractiveShell.xmode = "Verbose"

# A module edited while IPython runs is reloaded before each command, so a
# change is used without restarting it
c.InteractiveShellApp.extensions = ["autoreload"]
c.InteractiveShellApp.exec_lines = ["%autoreload 2"]

# Terminal only
c.TerminalInteractiveShell.editing_mode = "vi"
# Ctrl+D quits without asking first
c.TerminalInteractiveShell.confirm_exit = False
# kitty shows 24-bit colours: the highlighting gets its exact ones
c.TerminalInteractiveShell.true_color = True
# Typing ( [ { or a quote adds the closing one after the cursor
c.TerminalInteractiveShell.auto_match = True
# What is typed is formatted by black when Enter runs it. Without black (an
# IPython installed in a virtualenv), it is run as typed: IPython ignores
# formatting errors
c.TerminalInteractiveShell.autoformatter = "black"
# An assignment shows the value it gave, `x = 5` as Out: 5. Terminal only:
# in a notebook, `df = pd.read_csv(...)` would print the whole table
c.TerminalInteractiveShell.ast_node_interactivity = "last_expr_or_assign"
