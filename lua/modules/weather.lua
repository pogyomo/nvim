--- Convert weather code into symbol.
--- @param code integer
local function convert_weather_code(code)
    local hour = os.date("*t").hour
    local is_day = hour >= 6 and hour < 18
    local icons = {
        -- Clear / Sunny
        [113] = is_day and "󰖙" or "󰖔",

        -- Partly cloudy
        [116] = is_day and "󰖕" or "󰼱",

        -- Cloudy
        [119] = "󰖐",
        [122] = "󰖐",

        -- Mist / Fog
        [143] = "󰖑",
        [248] = "󰖑",
        [260] = "󰖑",

        -- Rain
        [176] = "󰖗",
        [263] = "󰖗",
        [266] = "󰖖",
        [293] = "󰖖",
        [296] = "󰖖",
        [299] = "󰖖",
        [302] = "󰖖",
        [305] = "󰖖",
        [308] = "󰖖",
        [311] = "󰖖",
        [314] = "󰖖",
        [353] = "󰖖",
        [356] = "󰖖",
        [359] = "󰖖",

        -- Snow
        [179] = "󰼶",
        [227] = "󰼶",
        [230] = "󰼶",
        [323] = "󰼶",
        [326] = "󰼶",
        [329] = "󰼶",
        [332] = "󰼶",
        [335] = "󰼶",
        [338] = "󰼶",
        [368] = "󰼶",
        [371] = "󰼶",
        [392] = "󰼶",
        [395] = "󰼶",

        -- Thunderstorm
        [200] = "󰖓",
        [386] = "󰖓",
        [389] = "󰖓",

        -- Sleet
        [182] = "󰙿",
        [185] = "󰙿",
        [281] = "󰙿",
        [284] = "󰙿",
        [317] = "󰙿",
        [320] = "󰙿",
        [350] = "󰙿",
        [362] = "󰙿",
        [365] = "󰙿",
        [374] = "󰙿",
        [377] = "󰙿",
    }
    return icons[code] or "󰖐"
end

--- Convert wind degree code into symbol.
--- @param degree integer
--- @return string
local function convert_wind_degree(degree)
    local directions = {
        "󰁅",
        "󰁂",
        "󰁍",
        "󰁛",
        "󰁝",
        "󰁜",
        "󰁔",
        "󰁃",
    }
    local index = math.floor(degree / 45) % 8 + 1
    return directions[index] --[[@as string]]
end

--- @class WeatherInfo
--- @field weather_code integer
--- @field temp {actual: integer, feels: integer}
--- @field wind {speed: integer, degree: integer}
local Info = {}
Info.__index = Info

--- Construct initial, empty weather info.
--- @return WeatherInfo
function Info.new_empty()
    return setmetatable({
        weather_code = 0,
        temp = {
            actual = 0,
            feels = 0,
        },
        wind = {
            speed = 0,
            degree = 0,
        },
    }, Info)
end

--- Construct weather info from wttr.in response.
--- @param response vim.net.request.Response
--- @return WeatherInfo
function Info.from_response(response)
    local body = vim.json.decode(response.body)
    local info = body["current_condition"][1]
    return setmetatable({
        weather_code = tonumber(info.weatherCode),
        temp = {
            actual = tonumber(info.temp_C),
            feels = tonumber(info.FeelsLikeC),
        },
        wind = {
            speed = tonumber(info.windspeedKmph),
            degree = tonumber(info.winddirDegree),
        },
    }, Info)
end

--- Construct weather info from cached data.
--- @param cache table
--- @return WeatherInfo
function Info.from_cache(cache)
    vim.validate("weather_code", cache.weather_code, "number")
    vim.validate("temp.actual", cache.temp.actual, "number")
    vim.validate("temp.feels", cache.temp.feels, "number")
    vim.validate("wind.degree", cache.wind.degree, "number")
    vim.validate("wind.speed", cache.wind.speed, "number")
    return setmetatable(cache, Info)
end

--- Convert into human-readable string representation.
--- @return string
function Info:inline_pretty_print()
    return string.format(
        "%s  +%s(%s)° %s%skm/h",
        convert_weather_code(self.weather_code),
        self.temp.actual,
        self.temp.feels,
        convert_wind_degree(self.wind.degree),
        self.wind.speed
    )
end

--- Path to cache file.
--- @return string
local function cache_path()
    return vim.fs.joinpath(vim.fn.stdpath("cache"), "weather-cache")
end

--- Read cache from disk.
--- @return WeatherInfo?, integer?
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

--- @class WeatherCache
--- @field info WeatherInfo
--- @field private at integer
--- @field private is_fetching boolean
local Cache = {}
Cache.__index = Cache

--- @return WeatherCache
function Cache.new()
    local info, at = read_cache()
    if info and at then
        local self = setmetatable({
            info = info,
            at = at,
            fetching = false,
        }, Cache)
        self:refresh()
        return self
    end

    local self = setmetatable({
        info = Info.new_empty(),
        at = 0,
        fetching = false,
    }, Cache)
    self:refresh()
    return self
end

--- Refresh cache.
function Cache:refresh()
    if self:should_update() then
        self:update()
    end
end

--- Check if cache should be and can be updated.
--- @private
--- @return boolean
function Cache:should_update()
    local expire_duration = 60 * 30
    local now = os.time()
    return self.at + expire_duration < now and not self.is_fetching
end

--- Update cache by request data.
--- @private
function Cache:update()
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
function Cache:write()
    local path = cache_path()
    local file = assert(io.open(path, "w"))
    file:write(vim.json.encode {
        info = self.info,
        at = self.at,
    })
    file:close()
end

--- @class Weather
--- @field private cache WeatherCache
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
