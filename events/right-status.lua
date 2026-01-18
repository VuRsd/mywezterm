-- 右侧状态栏：agent状态 + 日期时间 + 电池 + 主机名
local wezterm = require('wezterm')
local M = {}

M.separator_char = '  '

M.colors = {
    agent_working_fg = '#A6E22E',
    agent_waiting_fg = '#E6DB74',
    agent_idle_fg = '#66D9EF',
    date_fg = '#89B4FA',
    date_bg = '#1e1e2e',
    battery_fg = '#F5C2E7',
    battery_bg = '#1e1e2e',
    hostname_fg = '#FAB387',
    hostname_bg = '#1e1e2e',
    separator_fg = '#6C7086',
    separator_bg = '#1e1e2e',
}

M.cells = {}

-- 状态中文映射
local status_text = {
    working = '工作中',
    waiting = '等待输入',
    idle = '空闲',
}

---@param text string
---@param icon string
---@param fg string
---@param bg string
---@param separate boolean
M.push = function(text, icon, fg, bg, separate)
    table.insert(M.cells, { Foreground = { Color = fg } })
    table.insert(M.cells, { Background = { Color = bg } })
    table.insert(M.cells, { Attribute = { Intensity = 'Bold' } })
    if icon and icon ~= '' then
        table.insert(M.cells, { Text = icon .. ' ' .. text .. ' ' })
    else
        table.insert(M.cells, { Text = text .. ' ' })
    end

    if separate then
        table.insert(M.cells, { Foreground = { Color = M.colors.separator_fg } })
        table.insert(M.cells, { Background = { Color = M.colors.separator_bg } })
        table.insert(M.cells, { Text = M.separator_char })
    end

    table.insert(M.cells, 'ResetAttributes')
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
        line = line:match('^%s*(.-)%s*$')
        if line ~= '' and not line:match('^#') then
            local key, value = line:match('^(%S+)%s+(.+)$')
            if key and value then
                key = key:lower()
                if key == 'host' and not value:match('[%*%?]') then
                    current_host = value
                elseif key == 'hostname' and current_host then
                    alias_map[current_host] = value
                end
            end
        end
    end
    file:close()
    return alias_map
end

local ssh_config_alias = parse_ssh_config()

-- 智能主机名（支持 SSH 远程主机检测）
M.get_hostname = function(window)
    local pane
    if window and window.active_pane then
        pane = window:active_pane()
    end
    if not pane then
        local mux_window = wezterm.mux.get_active_window()
        if mux_window then
            pane = mux_window:active_pane()
        end
    end

    if not pane then
        return wezterm.hostname()
    end

    -- 从进程参数获取 SSH 别名
    local success2, process = pcall(function() return pane:get_foreground_process_name() end)
    if success2 and process and process:match('ssh') then
        local success3, proc_info = pcall(function() return pane:get_foreground_process_info() end)
        if success3 and proc_info and proc_info.argv then
            for i, arg in ipairs(proc_info.argv) do
                if i > 1 and not arg:match('^%-') then
                    local h = arg:match('@([%w%-%.]+)') or arg
                    if h and h ~= '' then
                        if ssh_config_alias[h] then
                            return ssh_config_alias[h]
                        end
                        return h
                    end
                end
            end
        end
    end

    -- 从 pane 标题解析
    local title = pane:get_title() or ''
    local host = title:match('%[?%w+@([%w%-]+)')
    if host then return host end
    host = title:match('@([%w%-%.]+)')
    if host then return host end

    -- shell integration
    local success, cwd_uri = pcall(function() return pane:get_current_working_dir() end)
    if success and cwd_uri and cwd_uri.host and cwd_uri.host ~= 'localhost' then
        return cwd_uri.host
    end

    return wezterm.hostname()
end

-- agent 状态汇总
M.set_agent_stats = function(agent_deck)
    if not agent_deck then return end

    local counts = agent_deck.count_agents_by_status()
    if not counts then return end

    local parts = {}

    if counts.working and counts.working > 0 then
        table.insert(M.cells, { Foreground = { Color = M.colors.agent_working_fg } })
        table.insert(M.cells, { Background = { Color = M.colors.date_bg } })
        table.insert(M.cells, { Attribute = { Intensity = 'Bold' } })
        table.insert(M.cells, { Text = '● ' .. counts.working .. ' ' .. status_text.working .. ' ' })
        table.insert(M.cells, 'ResetAttributes')
        table.insert(parts, 1)
    end

    if counts.waiting and counts.waiting > 0 then
        table.insert(M.cells, { Foreground = { Color = M.colors.agent_waiting_fg } })
        table.insert(M.cells, { Background = { Color = M.colors.date_bg } })
        table.insert(M.cells, { Attribute = { Intensity = 'Bold' } })
        table.insert(M.cells, { Text = '◔ ' .. counts.waiting .. ' ' .. status_text.waiting .. ' ' })
        table.insert(M.cells, 'ResetAttributes')
        table.insert(parts, 1)
    end

    if counts.idle and counts.idle > 0 then
        table.insert(M.cells, { Foreground = { Color = M.colors.agent_idle_fg } })
        table.insert(M.cells, { Background = { Color = M.colors.date_bg } })
        table.insert(M.cells, { Attribute = { Intensity = 'Bold' } })
        table.insert(M.cells, { Text = '○ ' .. counts.idle .. ' ' .. status_text.idle .. ' ' })
        table.insert(M.cells, 'ResetAttributes')
        table.insert(parts, 1)
    end

    if #parts > 0 then
        table.insert(M.cells, { Foreground = { Color = M.colors.separator_fg } })
        table.insert(M.cells, { Background = { Color = M.colors.separator_bg } })
        table.insert(M.cells, { Text = M.separator_char })
        table.insert(M.cells, 'ResetAttributes')
    end
end

M.set_date = function()
    local nf = wezterm.nerdfonts
    local date = wezterm.strftime('%a %H:%M')
    M.push(date, nf.md_clock_outline, M.colors.date_fg, M.colors.date_bg, true)
end

M.set_battery = function()
    local nf = wezterm.nerdfonts
    -- 放电图标（10级）
    local discharging_icons = {
        nf.md_battery_10, nf.md_battery_20, nf.md_battery_30, nf.md_battery_40,
        nf.md_battery_50, nf.md_battery_60, nf.md_battery_70, nf.md_battery_80,
        nf.md_battery_90, nf.md_battery,
    }
    -- 充电图标（10级）
    local charging_icons = {
        nf.md_battery_charging_10, nf.md_battery_charging_20, nf.md_battery_charging_30,
        nf.md_battery_charging_40, nf.md_battery_charging_50, nf.md_battery_charging_60,
        nf.md_battery_charging_70, nf.md_battery_charging_80, nf.md_battery_charging_90,
        nf.md_battery_charging,
    }

    local charge = ''
    local icon = ''

    for _, b in ipairs(wezterm.battery_info()) do
        local idx = math.max(1, math.min(10, math.floor(b.state_of_charge * 10 + 0.5)))
        if idx == 0 then idx = 1 end
        charge = string.format('%.0f%%', b.state_of_charge * 100)

        if b.state == 'Charging' then
            icon = charging_icons[idx]
        else
            icon = discharging_icons[idx]
        end
    end

    if charge ~= '' then
        M.push(charge, icon, M.colors.battery_fg, M.colors.battery_bg, true)
    end
end

M.set_hostname = function(window)
    local nf = wezterm.nerdfonts
    local hostname = M.get_hostname(window)
    M.push(hostname, nf.md_server, M.colors.hostname_fg, M.colors.hostname_bg, false)
end

M.setup = function(agent_deck)
    wezterm.on('update-right-status', function(window, _pane)
        M.cells = {}
        M.set_agent_stats(agent_deck)
        M.set_date()
        M.set_battery()
        M.set_hostname(window)
        window:set_right_status(wezterm.format(M.cells))
    end)
end

return M
