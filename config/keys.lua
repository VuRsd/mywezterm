-- path:.config/wezterm/config/keys.lua
local wezterm = require("wezterm")
local platform = require("utils.platform")()
local act = wezterm.action

local mod = {}

if platform.is_mac then
	mod.SUPER = "SUPER"
	mod.SUPER_REV = "SUPER|CTRL"
elseif platform.is_win or platform.is_linux then
	mod.SUPER = "ALT" -- to not conflict with Windows key shortcuts
	mod.SUPER_REV = "ALT|CTRL"
end

local keys = {
	-- Shift+Enter 发送换行符（支持 Claude Code 多行输入）
	{
		key = "Enter",
		mods = "SHIFT",
		action = act.SendString("\n"),
	},
	-- Cmd+Enter 切换全屏
	{
		key = "Enter",
		mods = "CMD",
		action = act.ToggleFullScreen,
	},
	-- Cmd+D 垂直拆分（左右）
	{
		key = "d",
		mods = "CMD",
		action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }),
	},
	-- Cmd+Shift+D 水平拆分（上下）
	{
		key = "d",
		mods = "CMD|SHIFT",
		action = act.SplitVertical({ domain = "CurrentPaneDomain" }),
	},
	-- Cmd+[ 切换到上一个窗格
	{
		key = "[",
		mods = "CMD",
		action = act.ActivatePaneDirection("Prev"),
	},
	-- Cmd+] 切换到下一个窗格
	{
		key = "]",
		mods = "CMD",
		action = act.ActivatePaneDirection("Next"),
	},
	-- Cmd+W 关闭当前窗格
	{
		key = "w",
		mods = "CMD",
		action = act.CloseCurrentPane({ confirm = true }),
	},
	-- Cmd+方向键 切换窗格
	{
		key = "LeftArrow",
		mods = "CMD",
		action = act.ActivatePaneDirection("Left"),
	},
	{
		key = "RightArrow",
		mods = "CMD",
		action = act.ActivatePaneDirection("Right"),
	},
	{
		key = "UpArrow",
		mods = "CMD",
		action = act.ActivatePaneDirection("Up"),
	},
	{
		key = "DownArrow",
		mods = "CMD",
		action = act.ActivatePaneDirection("Down"),
	},
}

return {
	disable_default_key_bindings = false,
	leader = { key = "Space", mods = mod.SUPER_REV },
	keys = keys,
}