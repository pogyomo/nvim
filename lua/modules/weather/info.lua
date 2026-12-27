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

--- @class pogyomo.weather.info
--- @field weather_code integer
--- @field temp {actual: integer, feels: integer}
--- @field wind {speed: integer, degree: integer}
local M = {}
M.__index = M

--- Construct initial, empty weather info.
--- @return pogyomo.weather.info
function M.new_empty()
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
    }, M)
end

--- Construct weather info from wttr.in response.
--- @param response vim.net.request.Response
--- @return pogyomo.weather.info
function M.from_response(response)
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
    }, M)
end

--- Construct weather info from cached data.
--- @param cache table
--- @return pogyomo.weather.info
function M.from_cache(cache)
    vim.validate("weather_code", cache.weather_code, "number")
    vim.validate("temp.actual", cache.temp.actual, "number")
    vim.validate("temp.feels", cache.temp.feels, "number")
    vim.validate("wind.degree", cache.wind.degree, "number")
    vim.validate("wind.speed", cache.wind.speed, "number")
    return setmetatable(cache, M)
end

--- Convert into human-readable string representation.
--- @return string
function M:inline_pretty_print()
    return string.format(
        "%s  +%s(%s)° %s%skm/h",
        convert_weather_code(self.weather_code),
        self.temp.actual,
        self.temp.feels,
        convert_wind_degree(self.wind.degree),
        self.wind.speed
    )
end

return M
