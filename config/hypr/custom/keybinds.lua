hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Windows-style window controls
-- Close active window (Alt + F4)
hl.unbind("ALT + F4")
hl.bind("ALT + F4", hl.dsp.window.close(), { description = "Window: Close (Windows style)" })

-- Switch windows (Alt + Tab / Alt + Shift + Tab)
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end, { description = "Window: Switch next (Alt+Tab)" })

hl.bind("ALT + SHIFT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next({ prev = true }))
    hl.dispatch(hl.dsp.window.bring_to_top())
end, { description = "Window: Switch previous (Alt+Shift+Tab)" })

-- Snap & Maximize / Restore / Minimize (Super + Arrows)
hl.unbind("SUPER + Up")
hl.unbind("SUPER + Down")
hl.unbind("SUPER + Left")
hl.unbind("SUPER + Right")

hl.bind("SUPER + Up", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { description = "Window: Maximize / Restore" })
hl.bind("SUPER + Down", hl.dsp.exec_cmd("$HOME/.config/hypr/custom/scripts/win-control.sh down"), { description = "Window: Restore / Minimize" })
hl.bind("SUPER + Left", hl.dsp.exec_cmd("$HOME/.config/hypr/custom/scripts/win-control.sh snap-left"), { description = "Window: Snap / Move left" })
hl.bind("SUPER + Right", hl.dsp.exec_cmd("$HOME/.config/hypr/custom/scripts/win-control.sh snap-right"), { description = "Window: Snap / Move right" })
