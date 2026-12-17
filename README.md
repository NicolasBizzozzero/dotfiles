# dotfiles
My own local configuration files.  
Files are organized by software following a _GNU Stow_ hierarchy.

## Installation
To install the configuration files of a software, invoke the _GNU Stow_ command with the respecting software's directory.  
For example, if you want to install my *zsh* configuration files, simply run: 
```bash
$ stow zsh
```

Running `install.sh` stows everything at once and enables the services the machine relies on.

## Outside the home directory
`system/` holds what _GNU Stow_ can't place, as reference copies for a new machine:
- `system/etc/`: files added or edited in `/etc`, to copy back by hand with `sudo cp`. `system/usr/local/sbin/` likewise, for `/usr/local/sbin`. Do `pacman.conf` first: some packages come from multilib.
- `system/packages.txt` and `system/packages-aur.txt`: explicitly installed packages (`pacman -Qqen` and `pacman -Qqem`). A pacman hook, `system/etc/pacman.d/hooks/dotfiles-package-lists.hook`, rewrites them after each install or removal, yay's included, by running `system/usr/local/sbin/dotfiles-package-lists` as the owner of the dotfiles. Committing them stays manual.
- `system/crontab`: installed by `install.sh` when there is no crontab yet.

```bash
$ sudo pacman -S --needed - < system/packages.txt
$ yay -S --needed - < system/packages-aur.txt
```

## System overview
The machine this runs on, roughly the way `fastfetch`/`neofetch` would summarize it:

| Role | Software | Package here |
|---|---|---|
| Distribution | Arch Linux | - |
| Window manager / compositor | Hyprland (Wayland) | `hypr` |
| Status bar | Waybar | `waybar` |
| Application launcher | Rofi | `rofi` |
| Notification daemon | Mako | `mako` |
| Login / display manager | ly | - |
| Screen locker | Hyprlock | - |
| Cursor theme | Catppuccin Mocha (Mauve by default, the wallpaper's accent with BlueHour) | `hypr`, `gtk`, `bluehour` (themes in `~/.config/bluehour/cursors`) |
| Colors from the wallpaper | BlueHour (`~/work/projects/BlueHour`) | `bluehour` |
| Password manager / keyring | KeePassXC | `keepassxc` |
| Alarm clock | alarm_clock | `alarm_clock` |
| Power / fan profiles | TUXEDO Control Center | `tuxedo` (profiles applied with `sudo ~/.config/tuxedo/apply.sh`, no GUI needed) |
| Terminal emulator | kitty | `kitty` |
| Shell | zsh | `zsh` |
| Prompt | Starship | `starship` |
| Primary editor | Neovim | `neovim` |
| Secondary editor | nano | `nano` |
| Version control | git | `git` |
| Remote access | OpenSSH | `ssh` |
| AUR helper | yay | - |
| Web browser | Firefox (+ Violentmonkey) | `userscripts` (installed in Violentmonkey, not stowed) |
| Music browser | Firefox profile "Bar musical", on workspace 9 | `firefox` (its preferences and launcher), `hypr` (its window rule and start at login) |
| Music daemon | MPD | `mpd` |
| Video / media playback | VLC | `vlc` |
| Offline documentation | Zeal | `zeal` |
| Email client | Thunderbird | `thunderbird` |
| Proton Mail IMAP/SMTP bridge | Proton Mail Bridge | `systemd` |
| Nightly sync of my monitoring projects | systemd user timers | `systemd` (`monitor-sync@InstaMonitor`, `monitor-sync@TwitterMonitor`) |
| Terminal file manager | Yazi | `yazi` |
| Process monitor | htop | `htop` |
| System summary | fastfetch | `fastfetch` |
| Printing | CUPS, Brother HL-L1240W | - (queue created by `install.sh`; mDNS left to avahi by `system/etc`, Docker's bridges included) |
| Python tooling | Python, IPython/Jupyter | `python`, `jupyter` |
| AI coding assistant | Claude Code | `claude` (settings, and the subagents every session can call: `reviewer`, `tester`, `sysadmin`) |
| Voice assistant | vocal-assistant | `vocal-assistant` (its config and the scripts its commands run: time, date, weather, timers, AlarmClock alarms, music, volume, Bluetooth and headset, cat mode, CPU temperature, Wikipedia...; asked for something already done, such as muting a muted sound, they say so; the wake word model is trained locally and not tracked), and a `waybar` module: its state and LLM, a right click to turn it on/off |

Entries with no package are either system-level (not something a home directory dotfile controls) or run fine on their defaults without any tracked configuration.

## Temporary workarounds
Fixes for bugs that are not mine, to remove once the bug is fixed upstream. Each says how to tell.

- **NVIDIA GPU never powering off on Linux 7.3** (since 2026-11-27): the open NVIDIA driver reports runtime D3 "Not supported" because it probes the GPU from a kernel thread that can no longer open its sysfs config file. NVIDIA bug 7039712, [open-gpu-kernel-modules#1507](https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1507) (a fix is proposed in [#1512](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1512)); still there in 620.73.04. Workaround: `system/usr/local/sbin/nvidia-rtd3-rebind`, run at boot by `system/etc/systemd/system/nvidia-rtd3-rebind.service`, probes the GPU again from a process.
  - **How to tell it's fixed:** the script checks at every boot. When the driver's own probe works, it does nothing, says so in `journalctl -b -u nvidia-rtd3-rebind`, and leaves `/run/nvidia-rtd3-rebind.unneeded`, which Hyprland's autostart turns into a notification that stays until clicked.
  - **To remove it:** `sudo systemctl disable nvidia-rtd3-rebind.service && sudo rm /etc/systemd/system/nvidia-rtd3-rebind.service /usr/local/sbin/nvidia-rtd3-rebind`, then delete both files here, the `nvidia-rtd3-rebind.unneeded` line in `hyprland.lua`, its mention in "Desktop" below and this entry. Keep `modprobe.d/nvidia.conf` and `80-nvidia-pm.rules`: runtime D3 needs them anyway.

## What's in here
A quick tour of the software behind each package, grouped by what it's used for.

### Desktop
The system runs Hyprland (`hypr`) as the window manager, with `waybar` as the status bar, `mako` for notifications (compact, opaque dark grey with light beige text; gone after 5 s, 10 s for a failed nightly job, and back with `makoctl restore`), and `rofi` as the application launcher. `gtk` holds the GTK toolkit theming, and `xdg` carries desktop-wide defaults such as default applications and user directories.

`bluehour` is the config of BlueHour (`~/work/projects/BlueHour`, the `blue_hour` command), which recolors the window borders, Waybar, mako and the cursor to match the wallpaper, every hour after the wallpaper changes: it picks the nearest of the 14 Catppuccin Mocha accents. Only the window borders, the cursor, the notifications' border, Waybar's active workspace, its hover and the tooltip border follow the accent; every other color (backgrounds, text, Waybar's module colors, alerts) is fixed, and set in one place, the roles of `~/.config/bluehour/config.toml`. The programs never call BlueHour: `hyprland.lua`, Waybar's `style.css` and mako's `config` read plain color files in `~/.local/state/bluehour/theme/`, so they keep working if BlueHour is removed. Its log goes to the journal (`journalctl --user -t bluehour`).

Waybar and mako refuse to start when one of those files is missing. `bluehour/.config/bluehour/defaults/` keeps the default theme's, and `restore-missing.sh` copies back any missing one, never replacing a file. It runs from `install.sh`, from Hyprland's autostart before Waybar and mako, and before the mako service starts (`systemd/.config/systemd/user/mako.service.d/bluehour.conf`), as D-Bus does when mako crashed. A running Waybar or mako keeps its colors when the folder is deleted.

`~/.config/bluehour` must be a real folder, not a stow link: its `cursors/` holds every cursor theme (Mauve from `install.sh`, the others downloaded by hand, see BlueHour's README), out of this repository, each linked into `~/.local/share/icons`.

Waybar's Bluetooth module (right click: on/off, also used by the voice assistant) keeps its state across reboots. Off is an rfkill block, which systemd-rfkill restores at boot. On is restored at login by `bluetooth.sh restore`, from Hyprland's autostart: BlueZ is meant to power the adapter on at boot, but on this laptop that fails every time.

The screen runs on the Intel GPU, which every output is wired to; the NVIDIA one powers off when idle. `system/etc/modprobe.d/nvidia.conf` and `udev/rules.d/80-nvidia-pm.rules` turn its runtime D3 on; on Linux 7.3 the NVIDIA driver wrongly reports it "Not supported" (NVIDIA bug 7039712), which `system/usr/local/sbin/nvidia-rtd3-rebind`, run at boot by `system/etc/systemd/system/nvidia-rtd3-rebind.service`, works around by probing the GPU again; and `__EGL_VENDOR_LIBRARY_FILENAMES` in `~/.zshenv` keeps OpenGL apps (Hyprland, hyprpaper, Firefox...) from opening it: without it, libglvnd loads NVIDIA's EGL library in each of them, which kept the GPU awake. Vulkan and CUDA (games, Ollama) still reach it. Hyprland's config sets video decoding to the Intel GPU (`LIBVA_DRIVER_NAME=iHD`) for the whole session.

Waybar's weather module (also used by the voice assistant) finds the city from the Wi-Fi name, through a table of known networks, else from the IP address. It gets the weather from Open-Meteo (free, no key): the city name goes once to its geocoder, then only the coordinates, kept in `~/.cache/waybar-weather-places`. That table is kept out of this public repository, in `~/.config/waybar/weather_cities.sh`, as `CITIES=(["Wi-Fi name"]="City")`. So is the Bluetooth address of the headset the voice assistant connects ("connecte mon casque"): one line in `~/.config/vocal-assistant/casque`, as printed by `bluetoothctl devices`.

### Shell
`zsh` is the shell, with `starship` for the prompt. Its aliases include the one-line commands that used to be scripts in `~/scripts` (`git_version_number`, `docker_build`, `screenshot`, `random_file`...). Caches are emptied by `~/scripts/system/clean_caches.sh`, which replaces the old `yay_clean` alias.

### Terminal and editors
`kitty` is the terminal emulator. `neovim` is the main text editor, with `nano` kept around for quick edits.

### Development
`git` and `ssh` cover version control and remote access. `python` holds the file the Python prompt runs when it starts (`PYTHONSTARTUP`): common imports ready, the virtualenv's name in the prompt, results shown by rich, and better_exceptions' tracebacks with values for what is typed at the prompt too. It also holds a `sitecustomize.py` that every Python started from a terminal imports, through `PYTHONPATH`, virtualenvs included: there, it borrows the system's better_exceptions at the first uncaught exception, so every virtualenv, existing or new, gets it without installing anything. `jupyter` configures IPython, in a terminal and in Jupyter kernels: tracebacks with values (`xmode Verbose`), modules reloaded when edited (`autoreload`), vi editing. `claude` holds the settings for Claude Code, and three subagents shared by every project (`.config/claude/agents/`). Each has one task, returns a short report in a fixed format, and never fixes anything itself:
- `reviewer` reads a change before a commit and gives a verdict with its findings. Read-only, on Opus.
- `tester` runs a project's tests, linter and formatter check, or tries a script in a throwaway folder. On Sonnet.
- `sysadmin` diagnoses the computer from its logs and gives the commands to paste. Read-only, on Sonnet.

Call one by name in any session, e.g. `@agent-reviewer`, or let Claude pick it from its description.

Its hooks run `black` on the Python files Claude edits, and play a sound through `~/scripts/media/play_sound.sh` (private repo): `dialog-warning` when a session finishes its turn or asks for permission. Not when it has been waiting a minute for a prompt (`idle_prompt`): the first sound already said so.

`claude` also places `~/work/projects/CLAUDE.md`: the engineering rules all my projects follow (plan, verify, small commits, the `Assisted-by` trailer...). Claude Code reads the `CLAUDE.md` of every parent folder, so each project under `~/work/projects` inherits it and no repository carries a copy. Sessions in `~/.dotfiles` or `~/scripts` are outside that folder and don't load it.

### Media
`mpd` runs as a background music daemon, and `vlc` handles video and other media playback.

### Browser
`firefox` holds a second Firefox profile, "Bar musical", for music and ambient sounds (Qobuz, YouTube). It starts at login with `--name bar-musical`, which gives its windows their own class, and a Hyprland window rule sends them to workspace 9 without taking the focus; rofi lists it as "Bar musical". Its `user.js` reopens the last tabs at start and names it "Bar musical" in the Firefox account's devices. It began as a copy of the main profile (extensions, theme, logins), without the account: it is signed in to Sync on its own, as its own device. The profile itself lives in `~/.mozilla/firefox/bar-musical` and is not tracked.

`userscripts` holds Firefox userscripts. They are not stowed: they need the **Violentmonkey** extension, and each is installed by opening its raw GitHub URL in Firefox (Violentmonkey then keeps it up to date from this repository).
- `youtube-media-keys.user.js`: YouTube next/previous over MPRIS (waybar `custom/media` right/middle click, media keys), in a playlist or not. Install: <https://raw.githubusercontent.com/NicolasBizzozzero/dotfiles/master/userscripts/youtube-media-keys.user.js>
- `x-deleted-post-archive.user.js`: on a post that X says no longer exists or that its author hid (protected account), a panel with its archived text and captures from the Wayback Machine (searched under twitter.com and x.com), plus archive.today and Ghostarchive links. Also on any post from the Violentmonkey menu ("Chercher une archive de ce post"). The post's address only goes to archive.org in those two cases. Install: <https://raw.githubusercontent.com/NicolasBizzozzero/dotfiles/master/userscripts/x-deleted-post-archive.user.js>

### Documentation and mail
`zeal` is an offline documentation browser. Mail is read in Thunderbird (`thunderbird`), which stores it as Maildir under `~/.local/share/mail` instead of inside its profile. `systemd` runs Proton Mail Bridge in the background so Thunderbird can reach the Proton account over IMAP/SMTP; Bridge already keeps a local copy of that account, so Thunderbird does not download one.

### System
`fastfetch` prints a quick system summary, `htop` is the process monitor, and `wget` is used for downloads from the command line.

### Scheduled jobs
`systemd` also holds `monitor-sync@.service` and `monitor-sync@.timer`, a template that runs `main.py sync` of a project in `~/work/projects/<name>` every night between 3:00 and 3:30. It's enabled for `InstaMonitor` and `TwitterMonitor`. A night missed while the laptop was off or asleep is made up as soon as it's back. Only a failed sync sends a notification.
```bash
$ systemctl --user list-timers 'monitor-sync@*'        # last and next run
$ journalctl --user -u monitor-sync@InstaMonitor       # what a run printed
$ systemctl --user start monitor-sync@TwitterMonitor   # sync now (never twice at once)
```
After a successful TwitterMonitor sync, two services run in turn. `twittermonitor-profile-pictures.service` fetches the new authors' profile pictures into the project's `data/profile-pictures/` (`main.py profile-pictures`). Then `twittermonitor-categorize.service` sorts the new posts into categories with a local model (Ollama) and draws them into `data/by-category/` (`main.py categorize`). The drop-in `monitor-sync@TwitterMonitor.service.d/after-sync.conf` starts both with `OnSuccess=`, so InstaMonitor is not affected. The sorting is ordered after the pictures, but still runs if fetching them failed. Each service has its own failure notification.
```bash
$ journalctl --user -u twittermonitor-profile-pictures  # what the last picture fetch printed
$ journalctl --user -u twittermonitor-categorize       # what the last sort printed
$ systemctl --user start twittermonitor-categorize     # sort now (never twice at once)
```
Other scripts live in a separate private repository, `~/scripts`; the hourly wallpaper change, then the matching colors (`change_theme.sh`, which runs BlueHour), come from its `ricing/` folder through `system/crontab`.
