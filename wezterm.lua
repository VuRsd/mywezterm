local wezterm = require('wezterm')
local Config = require('config')

-- 加载插件
local tabline = wezterm.plugin.require('https://github.com/michaelbrusegard/tabline.wez')
local agent_deck = wezterm.plugin.require('https://github.com/Eric162/wezterm-agent-deck')

local config = Config:init()
    :append(require('config.ui'))
    :append(require('config.keys')).options

-- 状态中文映射
local status_text = {
    working = '工作中',
    waiting = '等待输入',
    idle = '空闲',
    inactive = '',
}

-- 自定义组件：获取当前 tab 的 agent 状态图标和文本
local function agent_status_component(tab)
    if not tab or not tab.panes then
        return ''
    end
    local parts = {}
    for _, pane_info in ipairs(tab.panes or {}) do
        local state = agent_deck.get_agent_state(pane_info.pane_id)
        if state and state.status ~= 'inactive' then
            table.insert(parts, agent_deck.get_status_icon(state.status) .. ' ' .. status_text[state.status])
        end
    end
    return table.concat(parts, ' ')
end

-- 自定义组件：agent 活动时显示 pane 标题（任务），否则显示 cwd
local function smart_tab_title(tab)
    if not tab then
        return ''
    end

    -- 检查是否有活动的 agent
    local has_active_agent = false
    for _, pane_info in ipairs(tab.panes or {}) do
        local state = agent_deck.get_agent_state(pane_info.pane_id)
        if state and state.status ~= 'inactive' then
            has_active_agent = true
            break
        end
    end

    if has_active_agent then
        -- 显示 pane 标题（包含任务信息）
        local title = tab.active_pane and tab.active_pane.title or ''
        if title == '' then
            title = 'Terminal'
        end
        return title
    else
        -- 显示 cwd
        local cwd = ''
        if tab.active_pane and tab.active_pane.current_working_dir then
            local path = tab.active_pane.current_working_dir.file_path or ''
            cwd = path:match('[/\\]([^/\\]+)$') or path
        end
        return cwd ~= '' and cwd or 'Terminal'
    end
end

-- 自定义组件：获取 agent 状态汇总（显示 working/waiting/idle，用图标区分）
local function agent_stats_component()
    local counts = agent_deck.count_agents_by_status()
    if not counts then
        return ''
    end

    local parts = {}

    -- 工作中（● 实心圆）
    if counts.working and counts.working > 0 then
        table.insert(parts, '● ' .. counts.working .. ' 工作中')
    end

    -- 等待中（◔ 半圆）
    if counts.waiting and counts.waiting > 0 then
        table.insert(parts, '◔ ' .. counts.waiting .. ' 等待中')
    end

    -- 空闲（○ 空心圆）
    if counts.idle and counts.idle > 0 then
        table.insert(parts, '○ ' .. counts.idle .. ' 空闲')
    end

    if #parts > 0 then
        return table.concat(parts, '  ')
    end
    return ''
end

-- 解析 ~/.ssh/config 获取 Host 别名映射
local function parse_ssh_config()
    local home = os.getenv('HOME') or ''
    local ssh_config_path = home .. '/.ssh/config'
    local file = io.open(ssh_config_path, 'r')
    if not file then
        return {}
    end

    local alias_map = {}
    local current_host = nil

    for line in file:lines() do
        -- 去除前后空格
        line = line:match('^%s*(.-)%s*$')
        -- 跳过注释和空行
        if line ~= '' and not line:match('^#') then
            local key, value = line:match('^(%S+)%s+(.+)$')
            if key and value then
                key = key:lower()
                if key == 'host' and not value:match('[%*%?]') then
                    -- 新的 Host 块（忽略通配符）
                    current_host = value
                elseif key == 'hostname' and current_host then
                    -- 记录 Host 别名 -> HostName 的映射
                    alias_map[current_host] = value
                end
            end
        end
    end
    file:close()
    return alias_map
end

-- SSH config 别名映射
local ssh_config_alias = parse_ssh_config()

-- 自定义显示名称（可选，优先级高于 ssh_config）
local hostname_display = {
    -- ['225'] = '生产服务器',
    -- ['m01'] = '主节点',
}

-- 自定义组件：智能主机名（自动识别 SSH 远程主机）
local function smart_hostname(window)
    -- 尝试多种方式获取当前 pane
    local pane

    -- 方式1：通过 window 参数
    if window and window.active_pane then
        pane = window:active_pane()
    end

    -- 方式2：通过 mux 获取活动窗口
    if not pane then
        local mux_window = wezterm.mux.get_active_window()
        if mux_window then
            pane = mux_window:active_pane()
        end
    end

    if not pane then
        return wezterm.hostname()
    end

    -- 优先从进程参数获取 SSH 别名，然后映射到 HostName
    local success2, process = pcall(function() return pane:get_foreground_process_name() end)
    if success2 and process and process:match('ssh') then
        local success3, proc_info = pcall(function() return pane:get_foreground_process_info() end)
        if success3 and proc_info and proc_info.argv then
            for i, arg in ipairs(proc_info.argv) do
                if i > 1 and not arg:match('^%-') then
                    local h = arg:match('@([%w%-%.]+)') or arg
                    if h and h ~= '' then
                        -- 如果是 SSH 别名，返回对应的 HostName
                        if ssh_config_alias[h] then
                            return ssh_config_alias[h]
                        end
                        return h
                    end
                end
            end
        end
    end

    -- 从 pane 标题解析 SSH 主机
    local title = pane:get_title() or ''

    -- 匹配 root@hostname 或 user@hostname 格式
    local host = title:match('%[?%w+@([%w%-]+)')
    if host then
        return host
    end

    -- 匹配 user@host 格式
    host = title:match('@([%w%-%.]+)')
    if host then
        return host
    end

    -- 从 shell integration 获取
    local success, cwd_uri = pcall(function() return pane:get_current_working_dir() end)
    if success and cwd_uri and cwd_uri.host and cwd_uri.host ~= 'localhost' then
        return cwd_uri.host
    end

    -- 默认返回本地主机名
    return wezterm.hostname()
end

-- 应用 tabline.wez 插件（美化 tab bar，支持电池显示）
tabline.setup({
    options = {
        theme = 'Catppuccin Mocha',
        section_separators = { left = '', right = '' },
        component_separators = { left = '', right = '' },
        tab_separators = { left = '', right = '' },
    },
    sections = {
        tabline_a = { 'mode' },
        tabline_b = { 'workspace' },
        tabline_c = { agent_stats_component },
        tab_active = { agent_status_component, 'index', smart_tab_title, { 'zoomed', padding = 0 } },
        tab_inactive = { agent_status_component, 'index', smart_tab_title },
        tabline_x = { 'cpu', 'ram' },
        tabline_y = { 'datetime', 'battery' },
        tabline_z = { smart_hostname }, -- 智能主机名（支持 SSH）
    },
})
tabline.apply_to_config(config)

-- 应用 agent-deck（禁用内置渲染，使用自定义集成）
agent_deck.apply_to_config(config, {
    update_interval = 500,
    tab_title = { enabled = false },   -- tabline 控制 tab 标题
    right_status = { enabled = false }, -- tabline 控制状态栏
    colors = {
        working = '#A6E22E',
        waiting = '#E6DB74',
        idle = '#66D9EF',
        inactive = '#888888',
    },
    icons = { style = 'nerd' },
    notifications = { enabled = true, on_waiting = true },
})

-- 启动时自动全屏
wezterm.on('gui-startup', function(cmd)
    local tab, pane, window = wezterm.mux.spawn_window(cmd or {})
    window:gui_window():toggle_fullscreen()
end)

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

        -- 获取 gui_window 发送通知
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