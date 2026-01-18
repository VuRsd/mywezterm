-- SSH 选择器模块
local wezterm = require('wezterm')
local act = wezterm.action

local M = {}

-- 解析 SSH config 文件，提取所有 Host
local function parse_ssh_config()
    local hosts = {}
    local ssh_config_path = os.getenv('HOME') .. '/.ssh/config'

    local file = io.open(ssh_config_path, 'r')
    if not file then
        return hosts
    end

    local current_host = nil
    local current_info = {}

    for line in file:lines() do
        -- 跳过注释和空行
        if not line:match('^%s*#') and line:match('%S') then
            -- 匹配 Host 行（排除通配符 *）
            local host = line:match('^%s*Host%s+([^%s*]+)%s*$')
            if host then
                -- 保存上一个 host 的信息
                if current_host then
                    table.insert(hosts, {
                        name = current_host,
                        hostname = current_info.hostname or current_host,
                        user = current_info.user,
                        port = current_info.port,
                    })
                end
                current_host = host
                current_info = {}
            else
                -- 解析 Host 块内的属性
                local key, value = line:match('^%s*(%S+)%s+(.+)%s*$')
                if key and value then
                    key = key:lower()
                    if key == 'hostname' then
                        current_info.hostname = value
                    elseif key == 'user' then
                        current_info.user = value
                    elseif key == 'port' then
                        current_info.port = value
                    end
                end
            end
        end
    end

    -- 保存最后一个 host
    if current_host then
        table.insert(hosts, {
            name = current_host,
            hostname = current_info.hostname or current_host,
            user = current_info.user,
            port = current_info.port,
        })
    end

    file:close()
    return hosts
end

-- 生成显示标签
local function make_label(host)
    local label = host.name
    local details = {}

    if host.user then
        table.insert(details, host.user .. '@')
    end
    table.insert(details, host.hostname)
    if host.port and host.port ~= '22' then
        table.insert(details, ':' .. host.port)
    end

    return label .. '  (' .. table.concat(details, '') .. ')'
end

-- 创建 SSH 选择器 Action
function M.selector()
    local hosts = parse_ssh_config()
    local choices = {}

    for _, host in ipairs(hosts) do
        table.insert(choices, {
            label = make_label(host),
            id = host.name,
        })
    end

    return act.InputSelector({
        title = '  SSH 连接',
        choices = choices,
        fuzzy = true,
        action = wezterm.action_callback(function(window, pane, id, label)
            if id then
                -- 在新标签页中打开 SSH 连接
                window:perform_action(
                    act.SpawnCommandInNewTab({
                        args = { 'ssh', id },
                    }),
                    pane
                )
            end
        end),
    })
end

-- 在当前 pane 中连接（可选）
function M.selector_current_pane()
    local hosts = parse_ssh_config()
    local choices = {}

    for _, host in ipairs(hosts) do
        table.insert(choices, {
            label = make_label(host),
            id = host.name,
        })
    end

    return act.InputSelector({
        title = '  SSH 连接（当前窗格）',
        choices = choices,
        fuzzy = true,
        action = wezterm.action_callback(function(window, pane, id, label)
            if id then
                pane:send_text('ssh ' .. id .. '\n')
            end
        end),
    })
end

return M
