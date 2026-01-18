-- 左侧状态栏：workspace（药丸样式）
local wezterm = require('wezterm')
local M = {}

M.colors = {
    workspace_fg = '#1e1e2e',
    workspace_bg = '#A6E3A1',  -- Catppuccin green，与蓝色 tab 区分
}

M.setup = function()
    wezterm.on('update-status', function(window, pane)
        local nf = wezterm.nerdfonts
        local SOLID_LEFT_PILL = nf.ple_left_half_circle_thick
        local SOLID_RIGHT_PILL = nf.ple_right_half_circle_thick

        local workspace = window:active_workspace()
        local bg = '#1e1e2e'

        local elements = {
            -- 左侧圆角
            { Background = { Color = bg } },
            { Foreground = { Color = M.colors.workspace_bg } },
            { Text = SOLID_LEFT_PILL },
            -- 内容区域
            { Background = { Color = M.colors.workspace_bg } },
            { Foreground = { Color = M.colors.workspace_fg } },
            { Attribute = { Intensity = 'Bold' } },
            { Text = ' ' .. nf.cod_window .. ' ' .. workspace .. ' ' },
            -- 右侧圆角
            { Background = { Color = bg } },
            { Foreground = { Color = M.colors.workspace_bg } },
            { Text = SOLID_RIGHT_PILL },
            'ResetAttributes',
            -- 间隔
            { Background = { Color = bg } },
            { Text = ' ' },
        }

        window:set_left_status(wezterm.format(elements))
    end)
end

return M
