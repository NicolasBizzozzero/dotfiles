#!/usr/bin/sh

# Stow config files in home directory
stow alarm_clock
# A real folder, not a link into this repo: the downloaded cursors go in
# its cursors/ and must stay out of it
mkdir -p ~/.config/bluehour/cursors
stow bluehour
stow claude
stow environment
stow fastfetch
stow firefox
stow git
stow gtk
stow htop
stow hypr
stow jupyter
stow keepassxc
stow kitty
stow mako
stow mpd
stow nano
stow neovim
stow python
stow rofi
stow ssh
stow starship
stow systemd
stow thunderbird
stow tuxedo
stow vlc
stow vocal-assistant
stow waybar
stow wget
stow xdg
stow yazi
stow zeal
stow zsh

# KeePassXC rewrites its config (and keeps its KeeShare private key in it), so
# only a reference copy is tracked: use it on a fresh install
[ -e ~/.config/keepassxc/keepassxc.ini ] ||
    cp ~/.config/keepassxc/keepassxc.base.ini ~/.config/keepassxc/keepassxc.ini

# MPD creates neither its playlist nor its music directory, and git can't track
# an empty one
mkdir -p ~/.config/mpd/playlists ~/musics

# Cursor theme (Catppuccin Mocha Mauve, xcursor + hyprcursor), not packaged in
# the official repos: install the upstream release for the user. Every cursor
# theme lives in ~/.config/bluehour/cursors (out of this repo), linked into
# ~/.local/share/icons where programs look; BlueHour's README downloads the
# other accents' cursors the same way
CURSOR=catppuccin-mocha-mauve-cursors
CURSORS=~/.config/bluehour/cursors
if [ ! -d $CURSORS/$CURSOR ]; then
    curl -sL -o /tmp/$CURSOR.zip \
        https://github.com/catppuccin/cursors/releases/download/v2.0.0/$CURSOR.zip &&
        python3 -c "import zipfile, os; zipfile.ZipFile('/tmp/$CURSOR.zip').extractall(os.path.expanduser('$CURSORS'))"
    rm -f /tmp/$CURSOR.zip
fi
mkdir -p ~/.local/share/icons
[ -e ~/.local/share/icons/$CURSOR ] || ln -s $CURSORS/$CURSOR ~/.local/share/icons/$CURSOR
# The text (I-beam) cursor is drawn too tall: 24px instead of 32px at size 24
# (hyprcursor: pixel size = size / nominal_size, 24 / 1.0 = 24)
python3 - "$CURSORS/$CURSOR/hyprcursors/text.hlc" <<'PY'
import os, re, sys, zipfile
path = sys.argv[1]
with zipfile.ZipFile(path) as z:
    files = {name: z.read(name) for name in z.namelist()}
files["meta.hl"] = re.sub(rb"nominal_size = [0-9.]+", b"nominal_size = 1.0", files["meta.hl"])
with zipfile.ZipFile(path + ".new", "w", zipfile.ZIP_DEFLATED) as z:
    for name, data in files.items():
        z.writestr(name, data)
os.replace(path + ".new", path)
PY

# The color files Hyprland, Waybar and mako take from BlueHour
# (~/work/projects/BlueHour). Waybar and mako refuse to start when one is
# missing: start from the default theme's, which BlueHour replaces once
# installed
mkdir -p ~/.local/state/bluehour/theme
cp -n ~/.config/bluehour/defaults/* ~/.local/state/bluehour/theme/

# Services
systemctl --user daemon-reload
systemctl --user enable --now \
    protonmail-bridge.service \
    waybar-mail.service \
    mpd.service \
    alarm_clock.service \
    murmurs.service \
    vocal-assistant.service \
    monitor-sync@InstaMonitor.timer \
    monitor-sync@TwitterMonitor.timer
sudo systemctl enable --now \
    bluetooth.service \
    cups.socket \
    cronie.service \
    iwd.service \
    avahi-daemon.service \
    docker.service \
    ollama.service \
    lm_sensors.service \
    thermald.service \
    cpupower.service

# Only when there is none, so that a rerun keeps later edits of the real crontab
crontab -l >/dev/null 2>&1 || crontab system/crontab

# Printer: a permanent IPP Everywhere queue, CUPS's on-the-fly queues for the
# printers it discovers fail now and then. Needs the printer on (home network)
# and system/etc/nsswitch.conf, which resolves its .local name through avahi
lpstat -p Brother_HL_L1240W >/dev/null 2>&1 ||
    sudo lpadmin -p Brother_HL_L1240W -E -v ipps://BRW4845E61C861B.local:443/ipp/print -m everywhere ||
    echo "Brother HL-L1240W not reachable: its print queue was not created"

# Power: TUXEDO Control Center is the only power manager (power-profiles-daemon
# would fight over the same CPU settings); install the profiles, power saving by default
sudo systemctl enable --now tccd.service
# Not --now: this unit stops tccd, it is only meant to run while the laptop sleeps
sudo systemctl enable tccd-sleep.service
sudo systemctl mask --now power-profiles-daemon.service
sudo ~/.config/tuxedo/apply.sh

# Boot: kernel errors (Bluetooth firmware, ACPI BIOS bugs) and systemd's status
# lines are printed on the console, which is ly's screen: they landed over the
# login box. Only critical kernel messages and failed units are shown now; all
# of it stays in the journal. find, not a glob: /boot is 700, so the user's shell
# can't expand a path inside it
sudo find /boot/loader/entries -name '*.conf' -exec sed -i '/^options /{/ quiet/!s/$/ quiet loglevel=3/}' {} +
