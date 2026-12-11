-- luakit user configuration (~/.config/luakit/userconf.lua)
-- Loaded by the default rc.lua; keeps the default config untouched.

local settings = require "settings"

-- Font sizes for page content.
settings.webview.default_font_size = 20
settings.webview.default_monospace_font_size = 16
settings.webview.minimum_font_size = 12
settings.webview.monospace_font_family = "monospace"

-- WebGL is not needed for light browsing.
settings.webview.enable_webgl = false

-- Enable site-specific compatibility quirks.
settings.webview.enable_site_specific_quirks = true
