-- Hyprland's example config, with a few changes. To see them, compare it with
-- /run/current-system/sw/share/hypr/hyprland.lua.

-- This is an example Hyprland Lua config file.
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/configuring/

-- Please note not all available settings / options are set here.
-- For a full list, see the wiki

-- You can (and should!!) split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})
-- The built-in display. Hyprland only takes scales that divide the resolution
-- evenly. This one looks like 1536 x 960.
hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = 1.666667,
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "footclient"
local fileManager = "dolphin"
local menu        = "vicinae toggle"


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function () 
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)
hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")
    -- Lock before any sleep, including closing the lid
    hl.exec_cmd("lock-on-sleep")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/configuring/core/environment-variables/

-- Same as in the core.cursor aspect
hl.env("XCURSOR_THEME", "macOS")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- Electron apps started from systemd (e.g., by Vicinae) need this. Otherwise,
-- they use X11, which is blurry with fractional scaling.
hl.env("XDG_SESSION_TYPE", "wayland", true)


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 20,

        border_size = 2,

        col = {
            active_border   = { colors = {"rgba(33ccffee)", "rgba(00ff99ee)"}, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Disable shadow and blur to cut GPU work and heat on the fanless M1
        shadow = {
            enabled      = false,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = false,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Snappy curves and animations, see https://wiki.hypr.land/configuring/core/animations/
hl.curve("easeOutExpo",  { type = "bezier", points = { {0.16, 1},   {0.3, 1}   } })
hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1},   {0.32, 1}  } })
hl.curve("linear",       { type = "bezier", points = { {0, 0},      {1, 1}     } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5},  {0.75, 1}  } })

hl.animation({ leaf = "global",        enabled = true,  speed = 4,   bezier = "easeOutExpo" })
hl.animation({ leaf = "border",        enabled = true,  speed = 2.5, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 2,   bezier = "easeOutExpo" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 1.8, bezier = "easeOutExpo", style = "popin 90%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.2, bezier = "linear",      style = "popin 90%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.2, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1,   bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 1.5, bezier = "easeOutExpo" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 1.5, bezier = "easeOutExpo" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 1.5, bezier = "easeOutExpo", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1,   bezier = "linear",      style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.2, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1,   bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.5, bezier = "easeOutExpo", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.2, bezier = "easeOutExpo", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.5, bezier = "easeOutExpo", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 3,   bezier = "easeOutExpo" })

-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/configuring/layouts/dwindle-layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/configuring/layouts/master-layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/configuring/layouts/scrolling-layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },
})


----------------
---- LAYERS ----
----------------

hl.config({
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true, -- Set to false to make newly mapped top layers render below existing covering fullscreen window
    },
})


----------------
---- RENDER ----
----------------

hl.config({
    render = {
        -- 1 enables direct scanout for all fullscreen windows (0 = off, 2 = auto)
        direct_scanout = 1,
        -- Skip the extra colour-management shader pass on SDR content
        cm_enabled = false,
    },
})


------------------
---- XWAYLAND ----
------------------

hl.config({
    xwayland = {
        -- Every Linux desktop app in this flake runs natively on Wayland
        enabled = false,
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        repeat_delay = 225,
        repeat_rate  = 35,

        follow_mouse = 1,

        -- Pointer speed for mice, from -1 to 1. With the core.mac-trackpad aspect,
        -- 0 is the same as macOS. The trackpad has its own below.
        sensitivity = 0,

        -- For mice. The scroll wheel's default speed is 1.
        natural_scroll = true,
        scroll_factor  = 1.5,

        touchpad = {
            natural_scroll = true,
            -- Two-finger scrolling speed (the default is 1). The core.mac-trackpad
            -- aspect adds the acceleration. GTK 4 apps multiply it by 2.5, so
            -- this makes them as fast as on macOS.
            scroll_factor  = 0.4,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- The trackpad's pointer speed, separate from the mouse's
hl.device({
    name        = "apple-spi-trackpad",
    sensitivity = 0,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/configuring/core/binds/ for more
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
local closeWindowBind = hl.bind(mainMod .. " + C", hl.dsp.window.close())
-- closeWindowBind:set_enabled(false)
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))    -- dwindle only

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
-- wob shows the new level on screen
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("volume-hud output 5%+"),         held)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("volume-hud output 5%-"),         held)
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("volume-hud output mute-toggle"), { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("volume-hud input mute-toggle"),  { locked = true })

-- Going down from the lowest level turns the built-in display off, and going up
-- turns it back on. See ../sway/brightness-hud.bash.
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightness-hud display 5%+"), held)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightness-hud display 5%-"), held)
-- Keyboard backlight, with Option
hl.bind("ALT + XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightness-hud keyboard 5%+"), held)
hl.bind("ALT + XF86MonBrightnessDown", hl.dsp.exec_cmd("brightness-hud keyboard 5%-"), held)

-- Lock the screen, then sleep if there's no activity. It waits for the button's
-- release, since the button is also the Touch ID sensor, which would unlock it.
hl.bind("XF86PowerOff", hl.dsp.exec_cmd("lock-screen"), { release = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

hl.window_rule({
    -- Chromium multiplies trackpad scrolling by 12, so slow it down to match
    -- other apps. This replaces the touchpad's `scroll_factor`.
    name  = "chromium-scroll-speed",
    match = { class = "^(com\\.t3tools\\.T3Code|md\\.obsidian\\.Obsidian|obsidian)$" },

    scroll_touchpad = 0.083,
})

-- Show the launcher and volume/brightness bar immediately without a fade-in
hl.layer_rule({
    name  = "vicinae-no-anim",
    match = { namespace = "^vicinae$" },
    no_anim = true,
})

hl.layer_rule({
    name  = "wob-no-anim",
    match = { namespace = "^wob$" },
    no_anim = true,
})

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})
