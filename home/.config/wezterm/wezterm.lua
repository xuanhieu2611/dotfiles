local wezterm = require("wezterm")

local config = wezterm.config_builder()

config.color_scheme = "Catppuccin Mocha"
config.colors = {
	background = "#11111b",
}
config.font = wezterm.font("Hack Nerd Font")
config.font_size = 18.0
config.line_height = 1.05
config.initial_cols = 120
config.initial_rows = 35
config.window_background_opacity = 1.0
config.macos_window_background_blur = 50
config.hide_tab_bar_if_only_one_tab = true
-- Disable the macOS drop shadow to avoid Mission Control lag on opaque windows
-- in stable WezTerm (wezterm#5524, wezterm#2669).
config.window_decorations = "RESIZE|MACOS_FORCE_DISABLE_SHADOW"

-- Dim unfocused windows so the focused one is obvious at a glance.
local UNFOCUSED_FOREGROUND_TEXT_HSB = { hue = 1.0, saturation = 0.25, brightness = 0.45 }
local UNFOCUSED_WINDOW_BACKGROUND_OPACITY = 0.62

-- get_config_overrides() hands back a copy, so the current value is never the
-- same table we last stored; compare the fields instead of the identity.
local function same_text_hsb(actual, expected)
	if actual == nil or expected == nil then
		return actual == expected
	end
	return actual.hue == expected.hue
		and actual.saturation == expected.saturation
		and actual.brightness == expected.brightness
end

wezterm.on("window-focus-changed", function(window)
	local overrides = window:get_config_overrides() or {}
	local text_hsb, opacity
	if not window:is_focused() then
		text_hsb = UNFOCUSED_FOREGROUND_TEXT_HSB
		opacity = UNFOCUSED_WINDOW_BACKGROUND_OPACITY
	end

	-- Only write when one of the two values we own actually changes; a redundant
	-- set_config_overrides() call would trigger another config reload.
	if same_text_hsb(overrides.foreground_text_hsb, text_hsb) and overrides.window_background_opacity == opacity then
		return
	end

	overrides.foreground_text_hsb = text_hsb
	overrides.window_background_opacity = opacity
	window:set_config_overrides(overrides)
end)

-- The stable WezTerm build misencodes Escape in Kitty mode (wezterm#7787).
-- Keep it disabled; encode Command+C explicitly below instead.
config.enable_kitty_keyboard = false

config.keys = {
	-- Match the case-insensitive search behavior used by most macOS apps.
	{
		key = "f",
		mods = "CMD",
		action = wezterm.action.Search({ CaseInSensitiveString = "" }),
	},
	-- Herdr owns selections inside its panes, so forward Command+C to it when
	-- WezTerm has no selection of its own. A WezTerm selection still copies.
	{
		key = "c",
		mods = "CMD",
		action = wezterm.action_callback(function(window, pane)
			local selection = window:get_selection_text_for_pane(pane)
			if selection and selection ~= "" then
				window:perform_action(wezterm.action.CopyTo("Clipboard"), pane)
				return
			end
			-- CSI-u: codepoint 99 (c), modifier 9 (1 + Super/Command).
			-- SendKey loses Command when Kitty mode is not negotiated.
			window:perform_action(wezterm.action.SendString("\x1b[99;9u"), pane)
		end),
	},
}

-- Keep mouse text selection from overwriting the clipboard.
config.mouse_bindings = {
	{
		event = { Up = { streak = 1, button = "Left" } },
		mods = "NONE",
		action = wezterm.action.OpenLinkAtMouseCursor,
	},
	{
		event = { Up = { streak = 1, button = "Left" } },
		mods = "SHIFT",
		action = wezterm.action.Nop,
	},
	{
		event = { Up = { streak = 1, button = "Left" } },
		mods = "ALT",
		action = wezterm.action.Nop,
	},
	{
		event = { Up = { streak = 1, button = "Left" } },
		mods = "ALT|SHIFT",
		action = wezterm.action.Nop,
	},
	{
		event = { Up = { streak = 2, button = "Left" } },
		mods = "NONE",
		action = wezterm.action.Nop,
	},
	{
		event = { Up = { streak = 3, button = "Left" } },
		mods = "NONE",
		action = wezterm.action.Nop,
	},
}

return config
