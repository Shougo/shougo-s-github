-- luakit user configuration (~/.config/luakit/userconf.lua)
-- Loaded by the default rc.lua; keeps the default config untouched.

local settings = require "settings"

local downloads = require "downloads"
downloads.default_dir = os.getenv("HOME") .. "/Downloads"

-- Font sizes for page content.
settings.webview.default_font_size = 20
settings.webview.default_monospace_font_size = 16
settings.webview.minimum_font_size = 12
settings.webview.monospace_font_family = "monospace"

-- WebGL is not needed for light browsing.
settings.webview.enable_webgl = false

-- Enable site-specific compatibility quirks.
settings.webview.enable_site_specific_quirks = true

-- Disable JavaScript by default; allow it per domain with noscript's keybindings.
local noscript = require "noscript"
noscript.enable_scripts = false

-- Use the JavaScript-free HTML version of DuckDuckGo as the default search.
settings.window.search_engines.ddg = "https://html.duckduckgo.com/html/?q=%s"
settings.window.default_search_engine = "ddg"

-- Remove follow (hint) bindings; they are unreliable with the current WebKitGTK.
local modes = require "modes"
modes.remove_binds("normal", { "f", "F" })

modes.remap_binds("normal", {
    {"<C-n>", "gt", true},
    {"<C-p>", "gT", true},
})

