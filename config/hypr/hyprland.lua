-- This file sources other files in `hyprland` and `custom` folders
-- You wanna add your stuff in files in `custom`

-- Internal stuff --
require("hyprland.lib")
require("hyprland.services")

-- Environment variables --
require("hyprland.env")
if is_file_exists(HOME .. "/.config/hypr/custom/env.lua") then
    require("custom.env")
end

-- Hyprbars: Windows-style title bar with Close (✕), Maximize (□), and Minimize (─) buttons.
hl.plugin.load(HOME .. "/.local/lib/hyprland/libhyprbars.so")
hl.plugin.load(HOME .. "/.local/lib/hyprland/libaerosnap.so")
hl.config({
    plugin = {
        hyprbars = {
            bar_height = 28,
            bar_color = "rgba(1e1e24b8)",
            bar_blur = false,
            col = {
                text = "rgb(f2f2f2)",
            },
            bar_text_size = 11,
            bar_text_font = "Sans",
            bar_text_align = "left",
            bar_padding = 10,
            bar_button_padding = 6,
            bar_buttons_alignment = "right",
            bar_part_of_window = true,
            bar_precedence_over_border = true,
            inactive_button_color = "rgba(3a3a4466)",
            on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
        },
    },
})

if hl.plugin.hyprbars then
    -- Buttons are added right-to-left when bar_buttons_alignment = "right",
    -- resulting in Windows order left-to-right: ─  □  ✕
    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(e81123dd)",
        fg_color = "rgb(ffffff)",
        size = 18,
        icon = "✕",
        action = [[hyprctl dispatch 'hl.dsp.window.close()']],
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(ffffff22)",
        fg_color = "rgb(ffffff)",
        size = 18,
        icon = "□",
        action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(ffffff22)",
        fg_color = "rgb(ffffff)",
        size = 18,
        icon = "─",
        action = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:special", follow = false })']],
    })
end
-- Default configurations --
require("hyprland.execs")
require("hyprland.general")
require("hyprland.rules")
require("hyprland.colors")
require("hyprland.keybinds")

-- Custom configurations --
if is_file_exists(HOME .. "/.config/hypr/custom/execs.lua") then
    require("custom.execs")
end
if is_file_exists(HOME .. "/.config/hypr/custom/general.lua") then
    require("custom.general")
end
if is_file_exists(HOME .. "/.config/hypr/custom/rules.lua") then
    require("custom.rules")
end
if is_file_exists(HOME .. "/.config/hypr/custom/keybinds.lua") then
    require("custom.keybinds")
end

-- nwg-displays support --
if is_file_exists(HOME .. "/.config/hypr/workspaces.lua") then
    require("workspaces")
end
if is_file_exists(HOME .. "/.config/hypr/monitors.lua") then
    require("monitors")
end

-- Shell overrides --
require("hyprland.shellOverrides.main")
