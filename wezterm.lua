local wezterm = require('wezterm')
local Config = require('config')

-- 加载插件
local agent_deck = wezterm.plugin.require('https://github.com/Eric162/wezterm-agent-deck')
local quick_domains = wezterm.plugin.require('https://github.com/DavidRR-F/quick_domains.wezterm')

-- 加载自定义事件处理
local right_status = require('events.right-status')
local left_status = require('events.left-status')
local tab_title = require('events.tab-title')

local config = Config:init()
    :append(require('config.ui'))
    :append(require('config.keys')).options

-- 确保 GUI 环境能找到 docker/kubectl
config.set_environment_variables = {
    PATH = '/usr/local/bin:/opt/homebrew/bin:' .. (os.getenv('PATH') or ''),
}

-- 设置事件处理（传入 agent_deck 以支持状态显示）
right_status.setup(agent_deck)
left_status.setup()
tab_title.setup(agent_deck)

-- 应用 agent-deck
agent_deck.apply_to_config(config, {
    update_interval = 500,
    tab_title = { enabled = false },    -- 使用自定义 tab 标题
    right_status = { enabled = false }, -- 使用自定义状态栏
    colors = {
        working = '#A6E22E',
        waiting = '#E6DB74',
        idle = '#66D9EF',
        inactive = '#888888',
    },
    icons = { style = 'nerd' },
    notifications = { enabled = true, on_waiting = true },
})

-- 应用 quick_domains（SSH + Docker + K8s 选择器）
quick_domains.apply_to_config(config, {
    keys = {
        attach = {
            key = 's',
            mods = 'CMD|SHIFT',
            tbl = '',
        },
    },
    auto = {
        ssh_ignore = false,      -- 启用 SSH 扫描
        exec_ignore = {
            ssh = true,          -- 禁用 SSH exec（用 ssh_domains 即可）
            docker = false,      -- 启用 Docker 扫描
            kubernetes = false,  -- 启用 K8s 扫描
        },
    },
})

-- 任务完成通知（working → idle）
wezterm.on('agent_deck.status_changed', function(window, pane, old_status, new_status, agent_type)
    if old_status == 'working' and new_status == 'idle' then
        local agent_names = {
            claude = 'Claude',
            opencode = 'OpenCode',
            aider = 'Aider',
            gemini = 'Gemini',
            codex = 'Codex',
        }
        local title = (agent_names[agent_type] or agent_type) .. ' - 任务完成'
        local message = '已完成工作，等待新指令'

        if pane then
            local tab = pane:tab()
            if tab then
                local mux_window = tab:window()
                if mux_window then
                    local gui_window = mux_window:gui_window()
                    if gui_window then
                        gui_window:toast_notification(title, message, nil, 4000)
                    end
                end
            end
        end
    end
end)

return config
