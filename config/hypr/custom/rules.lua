-- Custom window rules
-- Windows-style free floating windows by default (freely draggable & resizable)
hl.window_rule({ match = { class = ".*" }, float = true })

-- Disable blur for Kitty terminal
hl.window_rule({ match = { class = "^(kitty)$" }, no_blur = true })

-- Taskbar & Dock blur and transparency
hl.layer_rule({ match = { namespace = "quickshell:bar" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:bar" }, ignore_alpha = 0.2 })
hl.layer_rule({ match = { namespace = "quickshell:dock" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:dock" }, ignore_alpha = 0.2 })
hl.layer_rule({ match = { namespace = "quickshell:verticalBar" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:verticalBar" }, ignore_alpha = 0.2 })

-- Wuwa Tappo Desktop Pet rules
hl.window_rule({ match = { class = ".*chrome-localhost.*" }, float = true })
hl.window_rule({ match = { class = ".*chrome-localhost.*" }, pin = true })
hl.window_rule({ match = { class = ".*chrome-localhost.*" }, move = { "(monitor_w*0.75)", "(monitor_h*0.55)" } })
hl.window_rule({ match = { class = ".*chrome-localhost.*" }, size = { "350", "350" } })
hl.window_rule({ match = { title = ".*Wuwa Tappo.*" }, float = true })
hl.window_rule({ match = { title = ".*Wuwa Tappo.*" }, pin = true })
hl.window_rule({ match = { title = ".*Wuwa Tappo.*" }, size = { "350", "350" } })

-- Hide hyprbars titlebar on Picture-in-Picture, desktop pet, and Steam games
hl.window_rule({ match = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" }, ["hyprbars:no_bar"] = true })
hl.window_rule({ match = { class = ".*chrome-localhost.*" }, ["hyprbars:no_bar"] = true })
hl.window_rule({ match = { title = ".*Wuwa Tappo.*" }, ["hyprbars:no_bar"] = true })
hl.window_rule({ match = { class = "^(steam_app).*" }, ["hyprbars:no_bar"] = true })




