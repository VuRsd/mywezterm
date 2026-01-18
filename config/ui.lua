-- path:.config/wezterm/config/ui.lua
local wezterm = require("wezterm")

return {
	scrollback_lines = 500000, -- 50 万行历史记录
	animation_fps = 60,
	max_fps = 120,
	front_end = "WebGpu",
	font = wezterm.font_with_fallback({
		{ family = "Hack Nerd Font", weight = "Regular" },
		{ family = "Heiti SC", weight = "Medium" }, -- 中文备用字体
	}),
	font_size = 16,
	webgpu_power_preference = "HighPerformance",
	webgpu_preferred_adapter = wezterm.gui.enumerate_gpus()[1],
	color_scheme = "Catppuccin Mocha", -- 主题配色
	hide_tab_bar_if_only_one_tab = false,
	-- scrollbar
	enable_scroll_bar = false, -- 是否显示滚动条
	-- tab bar
	enable_tab_bar = true, -- 启用标签栏
	use_fancy_tab_bar = false, -- retro tab bar 用于自定义状态栏
	tab_bar_at_bottom = true, -- 放到底部
	tab_max_width = 40,
	show_tab_index_in_tab_bar = false, -- 是否显示tab标签数
	switch_to_last_active_tab_when_closing_tab = true,
	-- tab bar 颜色（Catppuccin Mocha 配色）
	colors = {
		split = '#45475A', -- pane 分割线（Catppuccin surface1）
		tab_bar = {
			background = '#1e1e2e',
			active_tab = {
				bg_color = '#45475A',
				fg_color = '#CDD6F4',
				intensity = 'Bold',
			},
			inactive_tab = {
				bg_color = '#1e1e2e',
				fg_color = '#6C7086',
			},
			inactive_tab_hover = {
				bg_color = '#313244',
				fg_color = '#CDD6F4',
			},
			new_tab = {
				bg_color = '#1e1e2e',
				fg_color = '#6C7086',
			},
			new_tab_hover = {
				bg_color = '#313244',
				fg_color = '#CDD6F4',
			},
		},
	},
	macos_window_background_blur = 50, -- macOS 毛玻璃模糊效果
	background = {
		{
			source = { Color = "#1e1e2e" }, -- Catppuccin Mocha 背景色
			height = "100%",
			width = "100%",
			opacity = 0.8, -- 背景透明度
		},
	},
	-- window
	initial_cols = 140, -- 默认打开宽高
	initial_rows = 40,
	line_height = 1.06, -- 默认上下间距
	window_padding = { -- 四周padding，为0消除边框间距
		left = 10,
		right = 10,
		top = 10,
		bottom = 7,
	},
	window_close_confirmation = "NeverPrompt",
	inactive_pane_hsb = {
		saturation = 0.9,
		brightness = 0.65,
	},
	window_decorations = "RESIZE",  -- 保留调整大小功能，支持全屏
	default_cursor_style = "BlinkingBar", -- 改变光标形状
	native_macos_fullscreen_mode = true, -- 使用 macOS 原生全屏
}
