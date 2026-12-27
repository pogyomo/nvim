local M = {
    global_settings = nil,
    ft_settings = nil,
}

local function lsp_provider_with_default(setting)
    return vim.tbl_deep_extend("force", {
        ensure_installed = true,
        version = "*",
        config = {},
    }, setting)
end

local function formatter_provider_with_default(setting)
    return vim.tbl_deep_extend("force", {
        ensure_installed = true,
        version = "*",
        config = {},
    }, setting)
end

local function linter_provider_with_default(setting)
    return vim.tbl_deep_extend("force", {
        ensure_installed = true,
        version = "*",
        config = {},
    }, setting)
end

local function with_default(settings)
    local default_settings = {
        ["indent"] = {
            style = "space",
            size = 4,
        },
        ["tree-sitter.uses"] = {},
        ["tree-sitter.indent"] = {
            ["enabled"] = true,
            ["exclude"] = {},
        },
        ["formatter.providers"] = {},
        ["formatter.auto_format"] = true,
        ["formatter.lsp_format"] = "never",
        ["formatter.uses"] = {},
        ["lsp.providers"] = {},
        ["lsp.uses"] = {},
        ["linter.providers"] = {},
        ["linter.uses"] = {},
    }
    settings = vim.tbl_deep_extend("force", default_settings, settings)
    settings["formatter.providers"] = vim.iter(settings["formatter.providers"])
        :map(function(name, provider)
            return { name, formatter_provider_with_default(provider) }
        end)
        :fold({}, function(acc, value)
            acc[value[1]] = value[2]
            return acc
        end)
    settings["lsp.providers"] = vim.iter(settings["lsp.providers"])
        :map(function(name, provider)
            return { name, lsp_provider_with_default(provider) }
        end)
        :fold({}, function(acc, value)
            acc[value[1]] = value[2]
            return acc
        end)
    settings["linter.providers"] = vim.iter(settings["linter.providers"])
        :map(function(name, provider)
            return { name, linter_provider_with_default(provider) }
        end)
        :fold({}, function(acc, value)
            acc[value[1]] = value[2]
            return acc
        end)
    return settings
end

--- Get filetypes from "[...]".
--- @param key string
--- @return table | nil # nil if key is not "[...]".
local function extract_fts(key)
    local inner = string.match(key, "^%[(.*)%]$")
    if inner == nil then
        return nil
    end

    local fts = {}
    for ft in string.gmatch(inner, "([^,]+)") do
        table.insert(fts, ft:match("^%s*(.-)%s*$"))
    end
    return fts
end

--- Load settings from settings.json
--- @return table, table
local function load_settings()
    local path = vim.fs.joinpath(vim.fn.stdpath("config"), "settings.json")
    local fp = io.open(path)
    local user_settings = {}
    if fp then
        local success, result = pcall(vim.json.decode, fp:read("*a"), {})
        if not success then
            vim.notify(result, vim.log.levels.ERROR)
        elseif type(result) ~= "table" then
            vim.notify("settings.json is not a table", vim.log.levels.ERROR)
        else
            user_settings = result
        end
    end

    --- @type table<string, table>
    local global_settings = {}
    --- @type table<string, table>
    local ft_settings = {}
    for key, value in pairs(user_settings) do
        local fts = extract_fts(key)
        if fts == nil then
            global_settings[key] = value
        else
            ft_settings[fts] = value
        end
    end

    global_settings = with_default(global_settings)
    ft_settings = vim.iter(ft_settings)
        :map(function(fts, settings)
            return {
                fts,
                vim.tbl_deep_extend("force", global_settings, settings),
            }
        end)
        :fold({}, function(acc, value)
            acc[value[1]] = value[2]
            return acc
        end)
    return global_settings, ft_settings
end

--- Returns global settings
--- @return table
function M.get_global_settings()
    if M.global_settings == nil or M.ft_settings == nil then
        M.global_settings, M.ft_settings = load_settings()
    end
    return M.global_settings
end

--- Returns settings for all filetype from loaded settings.
--- @return table
function M.get_ft_settings()
    if M.global_settings == nil or M.ft_settings == nil then
        M.global_settings, M.ft_settings = load_settings()
    end
    return M.ft_settings
end

return M
