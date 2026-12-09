"""Imported by every Python started from a terminal, virtualenvs included.

Each time it starts, Python imports a module named sitecustomize if one is
on its import path. PYTHONPATH, in ~/.config/zsh/.variables.sh, puts this
folder there. It is the one way to reach every virtualenv, the existing ones
and those made later, without changing any of them: a virtualenv sees
neither the system's packages nor ~/.local's, but it does read PYTHONPATH.

What it does: better_exceptions in virtualenvs. In the system Python, the
python-better-exceptions package turns it on by itself when
BETTER_EXCEPTIONS is set (through a .pth file). A virtualenv does not see
that package, so here it borrows it from the Python it was made from,
without seeing that Python's other packages. It is loaded at the first
uncaught exception, not before, so Python starts no slower. Only uncaught
exceptions are formatted: unlike the system hook, this one leaves logging
alone, so a project's log output and tests see no difference.

Python imports only the first sitecustomize it finds: a virtualenv with
its own would have it hidden by this one. None had one on 2026-12-09.
"""

import os
import sys


def _better_exceptions_on_first_error():
    """Make better_exceptions format uncaught exceptions, loaded when the first one comes."""
    if "BETTER_EXCEPTIONS" not in os.environ:
        return
    if sys.excepthook is not sys.__excepthook__:
        return  # done already: by the system's .pth file, or by the program

    def excepthook(kind, error, traceback):
        try:
            better_exceptions = _better_exceptions()
        except Exception:
            better_exceptions = None
        if better_exceptions is None:
            sys.__excepthook__(kind, error, traceback)
        else:
            better_exceptions.excepthook(kind, error, traceback)

    sys.excepthook = excepthook


def _better_exceptions():
    """The better_exceptions module, or None when neither Python has it.

    The virtualenv's own if it has one, otherwise the one installed for the
    Python it was made from, loaded from there without adding that Python's
    site-packages to the import path.
    """
    try:
        import better_exceptions

        return better_exceptions
    except ImportError:
        pass
    import importlib.machinery
    import importlib.util
    import sysconfig

    base = sys.base_prefix
    folder = sysconfig.get_paths(
        vars={
            "base": base,
            "platbase": base,
            "installed_base": base,
            "installed_platbase": base,
        }
    )["purelib"]
    spec = importlib.machinery.PathFinder.find_spec("better_exceptions", [folder])
    if spec is None:
        return None
    module = importlib.util.module_from_spec(spec)
    sys.modules["better_exceptions"] = module
    try:
        spec.loader.exec_module(module)
    except BaseException:
        del sys.modules["better_exceptions"]
        raise
    return module


_better_exceptions_on_first_error()
