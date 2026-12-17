#!/bin/sh
# Put back any color file missing from BlueHour's theme folder, copied from
# the default theme's files next to this script. Waybar and mako refuse to
# start when a file they import is missing, so Hyprland runs this before
# starting them, and the mako service before mako starts again.
#
# Works without BlueHour installed. Never replaces a file that exists, and
# never fails: whatever happens, the program it guards still starts.
theme=${XDG_STATE_HOME:-$HOME/.local/state}/bluehour/theme
defaults=$(dirname "$(readlink -f "$0")")/defaults
mkdir -p "$theme" 2>/dev/null
for file in "$defaults"/*; do
    [ -f "$file" ] || continue
    name=${file##*/}
    [ -e "$theme/$name" ] && continue
    # Copied whole, then renamed: Hyprland runs this for Waybar and for mako
    # at the same time, and neither must read a half-copied file.
    cp "$file" "$theme/.$name.$$" 2>/dev/null &&
        mv -f "$theme/.$name.$$" "$theme/$name" 2>/dev/null
    rm -f "$theme/.$name.$$" 2>/dev/null
done
exit 0
