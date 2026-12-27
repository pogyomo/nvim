local Info = require("modules.weather.info")

--- Path to cache file.
--- @return string
local function cache_path()
    return vim.fs.joinpath(vim.fn.stdpath("cache"), "weather-cache")
end

--- Read cache from disk.
--- @return pogyomo.weather.info?, integer?
local function read_cache()
    local path = cache_path()
    local file = io.open(path, "r")
    if not file then
        return nil, nil
    end

    local ok, cache = pcall(vim.json.decode, file:read("*a"), {})
    file:close()
    if not ok then
        return nil, nil
    end
    return Info.from_cache(cache["info"]), cache["at"]
end

--- @class pogyomo.weather.cache
--- @field info pogyomo.weather.info
--- @field private at integer
--- @field private is_fetching boolean
local M = {}
M.__index = M

--- @return pogyomo.weather.cache
function M.new()
    local info, at = read_cache()
    if info and at then
        local self = setmetatable({
            info = info,
            at = at,
            fetching = false,
        }, M)
        self:refresh()
        return self
    end

    local self = setmetatable({
        info = Info.new_empty(),
        at = 0,
        fetching = false,
    }, M)
    self:refresh()
    return self
end

--- Refresh cache.
function M:refresh()
    if self:should_update() then
        self:update()
    end
end

--- Check if cache should be and can be updated.
--- @private
--- @return boolean
function M:should_update()
    local expire_duration = 60 * 30
    local now = os.time()
    return self.at + expire_duration < now and not self.is_fetching
end

--- Update cache by request data.
--- @private
function M:update()
    self.is_fetching = true
    vim.net.request("https://wttr.in?format=j2", {}, function(err, response)
        assert(not err and response)
        self.info = Info.from_response(response)
        self.at = os.time()
        self.is_fetching = false
        self:write()
    end)
end

--- Write cache data into disk.
--- @private
function M:write()
    local path = cache_path()
    local file = assert(io.open(path, "w"))
    file:write(vim.json.encode {
        info = self.info,
        at = self.at,
    })
    file:close()
end

return M
