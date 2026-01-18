-- Tab 标题：药丸形状 + agent 状态 + 智能标题
local wezterm = require('wezterm')
local M = {}

-- 颜色配置（Catppuccin Mocha 风格）
M.colors = {
    default = {
        bg = '#585B70',  -- surface2
        fg = '#CDD6F4',  -- text
    },
    active = {
        bg = '#89B4FA',  -- blue
        fg = '#1e1e2e',  -- base
    },
    hover = {
        bg = '#74C7EC',  -- sapphire
        fg = '#1e1e2e',  -- base
    },
}

-- agent 状态颜色
local agent_colors = {
    working = '#A6E22E',
    waiting = '#E6DB74',
    idle = '#66D9EF',
}

-- 获取进程图标
local function get_process_icon(process_name)
    local nf = wezterm.nerdfonts
    local icons = {
        ['bash'] = nf.dev_terminal,
        ['zsh'] = nf.dev_terminal,
        ['fish'] = nf.md_fish,
        ['sh'] = nf.dev_terminal,
        ['nu'] = nf.dev_terminal,
        ['pwsh'] = nf.md_powershell,
        ['powershell'] = nf.md_powershell,
        ['cmd'] = nf.md_console,
        ['ssh'] = nf.md_ssh,
        ['git'] = nf.dev_git,
        ['node'] = nf.dev_nodejs_small,
        ['python'] = nf.dev_python,
        ['python3'] = nf.dev_python,
        ['nvim'] = nf.custom_neovim,
        ['vim'] = nf.dev_vim,
        ['claude'] = nf.md_robot,
        ['opencode'] = nf.md_robot,
        ['aider'] = nf.md_robot,
    }
    return icons[process_name] or nf.dev_terminal
end

-- 检测是否是 SSH 连接
local function is_ssh_connection(pane)
    -- 方法1：检查进程名
    local process_name = pane.foreground_process_name or ''
    if process_name:match('ssh') then
        return true
    end
    -- 方法2：检查 pane 标题（user@host 格式）
    local title = pane.title or ''
    if title:match('^%w+@[%w%-]+') or title:match('%[%w+@[%w%-]+') then
        return true
    end
    -- 方法3：检查 cwd 是否是远程
    if pane.current_working_dir then
        local host = pane.current_working_dir.host
        if host and host ~= 'localhost' and host ~= '' then
            return true
        end
    end
    return false
end

-- 获取进程名
local function get_process_name(pane)
    local process_name = pane.foreground_process_name or ''
    -- 提取文件名（去除路径）
    process_name = process_name:gsub('.*[/\\]', '')
    -- 去除 .exe 后缀
    process_name = process_name:gsub('%.exe$', '')
    return process_name
end

-- 获取工作目录名
local function get_cwd_name(pane)
    if pane.current_working_dir then
        local path = pane.current_working_dir.file_path or ''
        local dir = path:match('[/\\]([^/\\]+)$') or path
        -- 如果是 home 目录，显示 ~
        local home = os.getenv('HOME') or ''
        if path == home or path == home .. '/' then
            return '~'
        end
        return dir ~= '' and dir or '~'
    end
    return '~'
end

M.setup = function(agent_deck)
    wezterm.on('format-tab-title', function(tab, tabs, panes, config, hover, max_width)
        local nf = wezterm.nerdfonts
        local SOLID_LEFT_PILL = nf.ple_left_half_circle_thick
        local SOLID_RIGHT_PILL = nf.ple_right_half_circle_thick

        local pane = tab.active_pane
        local process_name = get_process_name(pane)
        local process_icon = get_process_icon(process_name)
        local cwd = get_cwd_name(pane)
        local pane_title = pane.title or ''

        -- 检测 SSH：标题匹配 user@host 格式，且 host 不是本地主机名
        local is_ssh = false
        local title_host = pane_title:match('^%w+@([%w%-%.]+)')
        if title_host then
            local local_hostname = wezterm.hostname():gsub('%.local$', ''):lower()
            local title_host_lower = title_host:gsub('%.local$', ''):lower()
            -- 如果标题中的主机名与本地主机名不同，则认为是 SSH
            if title_host_lower ~= local_hostname and not title_host_lower:match('^' .. local_hostname) then
                is_ssh = true
            end
        end

        -- 检查活动 pane 的 agent 状态（只检查活动 pane，不检查整个 tab）
        local agent_icon = ''
        local agent_status = nil
        if agent_deck then
            local state = agent_deck.get_agent_state(pane.pane_id)
            if state and state.status ~= 'inactive' then
                agent_icon = agent_deck.get_status_icon(state.status) .. ' '
                agent_status = state.status
            end
        end

        -- 构建标题文本
        local title
        if agent_status then
            -- 有 agent 时显示 pane 标题
            title = pane_title ~= '' and pane_title or 'Terminal'
        elseif is_ssh then
            -- SSH 连接时显示 pane 标题（user@host:path）
            title = pane_title
        else
            -- 本地时显示 cwd
            title = cwd
        end

        -- 截断过长标题（保留最小宽度）
        local max_title_len = math.max(max_width - 6, 10)
        if #title > max_title_len then
            title = wezterm.truncate_right(title, max_title_len - 1) .. '…'
        end

        -- 选择颜色
        local colors
        if tab.is_active then
            colors = M.colors.active
        elseif hover then
            colors = M.colors.hover
        else
            colors = M.colors.default
        end

        local bg = '#1e1e2e'  -- tab bar 背景色

        -- 构建药丸形状的 tab
        local elements = {
            -- 左侧圆角
            { Background = { Color = bg } },
            { Foreground = { Color = colors.bg } },
            { Text = SOLID_LEFT_PILL },
            -- 内容区域
            { Background = { Color = colors.bg } },
            { Foreground = { Color = colors.fg } },
            { Attribute = { Intensity = 'Bold' } },
        }

        -- 添加 agent 图标（如果有）
        if agent_icon ~= '' and agent_status then
            table.insert(elements, { Foreground = { Color = agent_colors[agent_status] or colors.fg } })
            table.insert(elements, { Text = agent_icon })
            table.insert(elements, { Foreground = { Color = colors.fg } })
        elseif is_ssh then
            -- SSH 连接显示 SSH 图标
            table.insert(elements, { Text = nf.md_ssh .. ' ' })
        else
            -- 无 agent 时显示进程图标
            table.insert(elements, { Text = process_icon .. ' ' })
        end

        -- 添加标题
        table.insert(elements, { Text = title .. ' ' })

        -- 右侧圆角
        table.insert(elements, { Background = { Color = bg } })
        table.insert(elements, { Foreground = { Color = colors.bg } })
        table.insert(elements, { Text = SOLID_RIGHT_PILL })

        -- tab 之间的间隔
        table.insert(elements, { Background = { Color = bg } })
        table.insert(elements, { Text = ' ' })

        return elements
    end)
end

return M
