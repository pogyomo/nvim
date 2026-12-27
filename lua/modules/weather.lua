local Cache = require("modules.weather.cache")

local M = {
    cache = Cache.new(),
}

--- Get weather info usable for statusline.
--- @return string
function M.get_status()
    M.cache:refresh()
    return M.cache.info:inline_pretty_print()
end

return M
