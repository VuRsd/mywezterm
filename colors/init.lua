-- Flexoki 配色方案
-- https://stephango.com/flexoki

local flexoki = {
	background = "#100F0F",
	foreground = "#CECDC3",
	cursor_bg = "#CECDC3",
	cursor_fg = "#100F0F",
	cursor_border = "#CECDC3",
	selection_bg = "#403E3C",
	selection_fg = "#CECDC3",
	scrollbar_thumb = "#403E3C",
	split = "#282726",

	ansi = {
		"#100F0F", -- black
		"#AF3029", -- red
		"#66800B", -- green
		"#AD8301", -- yellow
		"#205EA6", -- blue
		"#A02F6F", -- magenta
		"#24837B", -- cyan
		"#CECDC3", -- white
	},
	brights = {
		"#575653", -- bright black
		"#D14D41", -- bright red
		"#879A39", -- bright green
		"#D0A215", -- bright yellow
		"#4385BE", -- bright blue
		"#CE5D97", -- bright magenta
		"#3AA99F", -- bright cyan
		"#FFFCF0", -- bright white
	},

	tab_bar = {
		background = "#1C1B1A",
		active_tab = {
			bg_color = "#282726",
			fg_color = "#CECDC3",
		},
		inactive_tab = {
			bg_color = "#1C1B1A",
			fg_color = "#878580",
		},
		inactive_tab_hover = {
			bg_color = "#282726",
			fg_color = "#CECDC3",
		},
		new_tab = {
			bg_color = "#1C1B1A",
			fg_color = "#878580",
		},
		new_tab_hover = {
			bg_color = "#282726",
			fg_color = "#CECDC3",
		},
	},
}

return {
	flexoki = flexoki,
}
