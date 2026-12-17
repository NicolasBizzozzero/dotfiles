---@module 'hl'

-- 1. MONITOR
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1080@144",
    position = "auto",
    scale    = 1.2,
})

-- 2. PROGRAMS
local terminal = "kitty"
local fileManager = "yazi"
local menu = "rofi -show drun -show-icons"
local browser = "firefox"

-- Hybrid laptop: the screen and Hyprland run on the Intel GPU (i915); every
-- output is wired to it. The NVIDIA one powers off when idle (runtime D3:
-- system/etc/modprobe.d/nvidia.conf and udev/rules.d/80-nvidia-pm.rules), as
-- long as OpenGL apps don't open it (__EGL_VENDOR_LIBRARY_FILENAMES, ~/.zshenv).
-- Video decoding on the Intel GPU (intel-media-driver), not on the CPU. Set
-- only here: terminals inherit it, and .variables.sh must not override it.
hl.env("LIBVA_DRIVER_NAME", "iHD")
hl.env("XDG_SESSION_TYPE", "wayland")
-- Electron apps (Discord, TUXEDO Control Center) draw natively on Wayland,
-- not through XWayland, also when started from rofi
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
-- Colors and cursor from BlueHour (~/work/projects/BlueHour), which matches
-- them to the wallpaper and changes them while Hyprland runs. pcall: a
-- missing or broken file falls back to the values written here (the default
-- theme), so Hyprland always starts
local function bluehour(name)
    local ok, values = pcall(dofile, os.getenv("HOME") .. "/.local/state/bluehour/theme/" .. name)
    return (ok and type(values) == "table") and values or {}
end
local theme, cursor = bluehour("hyprland.lua"), bluehour("cursor.lua")
-- Cursor: a Catppuccin Mocha theme, Mauve by default, from
-- ~/.config/bluehour/cursors (linked into ~/.local/share/icons)
local cursor_theme = cursor.theme or "catppuccin-mocha-mauve-cursors"
local cursor_size = tostring(cursor.size or 24)
hl.env("HYPRCURSOR_THEME", cursor_theme)
hl.env("HYPRCURSOR_SIZE", cursor_size)
hl.env("XCURSOR_THEME", cursor_theme)
hl.env("XCURSOR_SIZE", cursor_size)

-- Touchpad ignored while keys are pressed (palm rejection), except in cat mode
local touchpad_disable_while_typing = true

-- 3. CORE CONFIGURATION
hl.config({
    ecosystem = {
        no_donation_nag = true,   -- <— kills the donation popup
    },

    input = {
        kb_layout = "fr",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        numlock_by_default = true,
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = false,
            disable_while_typing = touchpad_disable_while_typing,
            tap_to_click = false,
            clickfinger_behavior = false,
            middle_button_emulation = false,
            scroll_factor = 1.0,
            drag_lock = false,
        }
    },

    cursor = {
        no_hardware_cursors = true,
    },

    general = {
        gaps_in = 2,
        gaps_out = 3,
        border_size = 1,
        layout = "dwindle",
        col = {
            active_border = theme.active_border or { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = theme.inactive_border or "rgba(595959aa)",
        },
    },

    -- A new window always opens to the right of (or below) the active one. The
    -- default (0) follows the mouse, so it opened on the left when the cursor
    -- was on that half of the window.
    dwindle = {
        force_split = 2,
    },

    decoration = {
        rounding = 2,
        blur = {
            enabled = true,
            size = 3,
            passes = 1,
        },
        shadow = {
            enabled = false,
        },
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        middle_click_paste = false,
    },

    xwayland = {
        force_zero_scaling = true,
    }
})

-- Per-device override — this is its OWN call, not nested in hl.config()
hl.device({
    name = "epic-mouse-v1",
    sensitivity = -0.5,
})

-- Enable global animations
hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })

hl.curve("sharp", { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })
hl.curve("snappy", { type = "bezier", points = { {0.1, 1.0}, {0.1, 1.0} } })

hl.animation({ leaf = "windows", enabled = true, speed = 1.5, bezier = "sharp" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "default"})
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "default", style = "popin 80%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "snappy" })
hl.animation({ leaf = "fade", enabled = true, speed = 1.5, bezier = "default" })
hl.animation({ leaf = "fadeIn", enabled = false })

-- 4. WINDOW RULES
-- Ignore maximize requests from apps (kitty asks for it on launch, which made a
-- new terminal cover its tiled neighbour until fullscreen was toggled)
hl.window_rule({
    name  = "suppress-maximize-events",
    match = {
        class = ".*",
    },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "yad_calendar_rule",
    match = {
        class = "^(yad)$",
    },
    float = true,
    move = "40% 35%",   -- added the missing % so it's a percentage on both axes
    pin = true,
})

-- "Bar musical": the Firefox profile for music and ambient sounds. Started
-- with --name bar-musical, so its windows have their own class: they open on
-- workspace 9 without taking the focus, at login as when started from rofi.
-- Profile and launcher: ~/.dotfiles/firefox
hl.window_rule({
    name  = "bar_musical_on_workspace_9",
    match = {
        class = "^(bar-musical)$",
    },
    workspace = "9 silent",
})

-- 5. KEYBINDS (Main Modifier = SUPER)
hl.bind("SUPER + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + D", hl.dsp.exec_cmd(menu))
hl.bind("SUPER + R", hl.dsp.exec_cmd(menu))
hl.bind("SUPER + E", hl.dsp.exec_cmd(fileManager))

hl.bind("SUPER + SHIFT + A", hl.dsp.window.close())
hl.bind("SUPER + F", hl.dsp.window.fullscreen())
hl.bind("SUPER + V", hl.dsp.window.float())
hl.bind("SUPER + P", hl.dsp.window.pseudo())
hl.bind("SUPER + J", hl.dsp.layout("togglesplit"))   -- proper dispatcher instead of shelling out to hyprctl
hl.bind("SUPER + M", hl.dsp.exit())

hl.bind("SUPER + left", hl.dsp.focus({ direction = "l" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "r" }))
hl.bind("SUPER + up", hl.dsp.focus({ direction = "u" }))
hl.bind("SUPER + down", hl.dsp.focus({ direction = "d" }))

hl.bind("SUPER + SHIFT + left", hl.dsp.window.move({ direction = "l" }))
hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ direction = "r" }))
hl.bind("SUPER + SHIFT + up", hl.dsp.window.move({ direction = "u" }))
hl.bind("SUPER + SHIFT + down", hl.dsp.window.move({ direction = "d" }))

hl.bind("SUPER + ampersand", hl.dsp.focus({ workspace = "1" }))
hl.bind("SUPER + eacute", hl.dsp.focus({ workspace = "2" }))
hl.bind("SUPER + quotedbl", hl.dsp.focus({ workspace = "3" }))
hl.bind("SUPER + apostrophe", hl.dsp.focus({ workspace = "4" }))
hl.bind("SUPER + parenleft", hl.dsp.focus({ workspace = "5" }))
hl.bind("SUPER + minus", hl.dsp.focus({ workspace = "6" }))
hl.bind("SUPER + egrave", hl.dsp.focus({ workspace = "7" }))
hl.bind("SUPER + underscore", hl.dsp.focus({ workspace = "8" }))
hl.bind("SUPER + ccedilla", hl.dsp.focus({ workspace = "9" }))
hl.bind("SUPER + agrave", hl.dsp.focus({ workspace = "10" }))

hl.bind("SUPER + SHIFT + ampersand", hl.dsp.window.move({ workspace = "1" }))
hl.bind("SUPER + SHIFT + eacute", hl.dsp.window.move({ workspace = "2" }))
hl.bind("SUPER + SHIFT + quotedbl", hl.dsp.window.move({ workspace = "3" }))
hl.bind("SUPER + SHIFT + apostrophe", hl.dsp.window.move({ workspace = "4" }))
hl.bind("SUPER + SHIFT + parenleft", hl.dsp.window.move({ workspace = "5" }))
hl.bind("SUPER + SHIFT + minus", hl.dsp.window.move({ workspace = "6" }))
hl.bind("SUPER + SHIFT + egrave", hl.dsp.window.move({ workspace = "7" }))
hl.bind("SUPER + SHIFT + underscore", hl.dsp.window.move({ workspace = "8" }))
hl.bind("SUPER + SHIFT + ccedilla", hl.dsp.window.move({ workspace = "9" }))
hl.bind("SUPER + SHIFT + agrave", hl.dsp.window.move({ workspace = "10" }))

hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind("SUPER + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("/home/johnlocke/.config/waybar/scripts/pulseaudio.sh up"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("/home/johnlocke/.config/waybar/scripts/pulseaudio.sh down"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("/home/johnlocke/.config/waybar/scripts/pulseaudio.sh mute"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("/home/johnlocke/.config/waybar/scripts/microphone.sh mute"), { locked = true })

hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("/home/johnlocke/.config/waybar/scripts/backlight.sh up"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("/home/johnlocke/.config/waybar/scripts/backlight.sh down"), { locked = true, repeating = true })

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

hl.bind("SUPER + L", hl.dsp.exec_cmd("hyprlock"))

-- Cat mode, toggled from the waybar cat icon (scripts/cat.py): every key of
-- every keyboard is swallowed, modifiers included; the touchpad still works
hl.define_submap("cat", function()
    -- Since Hyprland 0.57 the catch-all also takes mouse buttons and wheels:
    -- these binds let them through (cat.py's overlay blocks them outside waybar),
    -- whatever modifier the cat holds
    for _, button in ipairs({ "mouse:272", "mouse:273", "mouse:274", "mouse_down", "mouse_up", "mouse_left", "mouse_right" }) do
        hl.bind(button, hl.dsp.no_op(), { ignore_mods = true, non_consuming = true })
    end
    hl.bind("catchall", hl.dsp.no_op(), { ignore_mods = true })
end)

-- Turns cat mode on/off, called by cat.py through `hyprctl eval`. Keys are only
-- swallowed after libinput saw them: with disable_while_typing, a cat lying on
-- the keyboard would also turn the touchpad off, and the cat icon with it
function cat_mode(on)
    hl.config({ input = { touchpad = { disable_while_typing = touchpad_disable_while_typing and not on } } })
    hl.dispatch(hl.dsp.submap(on and "cat" or "reset"))
end

-- 6. AUTOSTART
hl.on("hyprland.start", function()
    -- Waybar and mako do not start without BlueHour's color files: put back
    -- the default ones first if they were deleted. Waybar gets its style's
    -- real path: given stow's relative link, Waybar 0.16 looks for the link's
    -- target from its own working folder, finds nothing, and so never
    -- reloads the style when BlueHour's colors change
    hl.exec_cmd('/home/johnlocke/.config/bluehour/restore-missing.sh; exec waybar -s "$(readlink -f /home/johnlocke/.config/waybar/style.css)"')
    hl.exec_cmd("/home/johnlocke/.config/bluehour/restore-missing.sh; exec mako")
    -- Bluetooth back on if it was on: BlueZ fails to do it at boot
    hl.exec_cmd("/home/johnlocke/.config/waybar/scripts/bluetooth.sh restore")
    hl.exec_cmd("/home/johnlocke/scripts/ricing/change_wallpaper.sh")
    hl.exec_cmd("[workspace 1 silent] " .. terminal)
    hl.exec_cmd("[workspace 2 silent] " .. browser)
    hl.exec_cmd("firefox --profile /home/johnlocke/.mozilla/firefox/bar-musical --name bar-musical")
    hl.exec_cmd("[workspace 8 silent] keepassxc")
    hl.exec_cmd("[workspace 10 silent] thunderbird")
    -- Temporary, with nvidia-rtd3-rebind (README, "Temporary workarounds"): says
    -- when NVIDIA's fix makes it useless. Remove both together.
    hl.exec_cmd("test -e /run/nvidia-rtd3-rebind.unneeded && notify-send -t 0 'NVIDIA workaround no longer needed' 'The driver powers the GPU off by itself now: remove nvidia-rtd3-rebind (Temporary workarounds in ~/.dotfiles/README.md)'")
end)