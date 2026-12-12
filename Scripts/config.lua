-- SPDX-License-Identifier: MIT OR WTFPL

local Config = {}

Config.defaults = {
    trigger_below_hull = 80,
    start_delay_seconds = 1.0,
    tick_interval_seconds = 1.0,
    hull_per_tick = 1.0,
    repair_ceiling_hull = 80,
    budget_enabled = false,
    budget_hull_per_sortie = 30,
}

local schema = {
    ["regeneration.trigger_below_hull"] = {
        field = "trigger_below_hull", kind = "number", minimum = 1, maximum = 100,
    },
    ["regeneration.start_delay_seconds"] = {
        field = "start_delay_seconds", kind = "number", minimum = 0, maximum = 300,
    },
    ["regeneration.tick_interval_seconds"] = {
        field = "tick_interval_seconds", kind = "number", minimum = 0.1, maximum = 60,
    },
    ["regeneration.hull_per_tick"] = {
        field = "hull_per_tick", kind = "number", minimum = 0.1, maximum = 100,
    },
    ["regeneration.repair_ceiling_hull"] = {
        field = "repair_ceiling_hull", kind = "number", minimum = 1, maximum = 100,
    },
    ["budget.enabled"] = {
        field = "budget_enabled", kind = "boolean",
    },
    ["budget.hull_per_sortie"] = {
        field = "budget_hull_per_sortie", kind = "number", minimum = 0.1, maximum = 10000,
    },
}

local function copy_defaults()
    local result = {}
    for key, value in pairs(Config.defaults) do
        result[key] = value
    end
    return result
end

local function trim(value)
    return value:match("^%s*(.-)%s*$")
end

local function warn(logger, message)
    if logger then
        logger("config warning: " .. message)
    end
end

local function parse_value(rule, raw)
    if rule.kind == "boolean" then
        local lowered = raw:lower()
        if lowered == "true" then
            return true
        elseif lowered == "false" then
            return false
        end
        return nil, "expected true or false"
    end

    local number = tonumber(raw)
    if type(number) ~= "number" or number ~= number or math.abs(number) == math.huge then
        return nil, "expected a finite number"
    end
    if number < rule.minimum or number > rule.maximum then
        return nil, string.format("expected %.3f to %.3f", rule.minimum, rule.maximum)
    end
    return number
end

function Config.parse(text, logger, path)
    local config = copy_defaults()
    local section = ""
    local seen = {}
    local warnings = 0
    local line_number = 0

    for line in (text .. "\n"):gmatch("(.-)\r?\n") do
        line_number = line_number + 1
        if line_number == 1 then
            line = line:gsub("^\239\187\191", "")
        end
        local content = trim(line)
        if content ~= "" and content:sub(1, 1) ~= ";" and content:sub(1, 1) ~= "#" then
            local section_name = content:match("^%[([^%]]+)%]$")
            if section_name then
                section = trim(section_name):lower()
            else
                local key, raw = content:match("^([%w_]+)%s*=%s*(.-)%s*$")
                if not key then
                    warnings = warnings + 1
                    warn(logger, string.format("line %d is not a section, comment, or key=value pair", line_number))
                else
                    raw = trim((raw:gsub("%s+[;#].*$", "")))
                    local full_key = section .. "." .. key:lower()
                    local rule = schema[full_key]
                    if not rule then
                        warnings = warnings + 1
                        warn(logger, string.format("line %d contains unknown setting %s", line_number, full_key))
                    else
                        if seen[full_key] then
                            warnings = warnings + 1
                            warn(logger, string.format("line %d repeats %s; the last valid value wins",
                                line_number, full_key))
                        end
                        seen[full_key] = true
                        local value, value_error = parse_value(rule, raw)
                        if value == nil then
                            warnings = warnings + 1
                            warn(logger, string.format("line %d rejected %s=%s (%s); previous/default value retained",
                                line_number, full_key, raw, value_error))
                        else
                            config[rule.field] = value
                        end
                    end
                end
            end
        end
    end

    if config.trigger_below_hull > config.repair_ceiling_hull then
        warnings = warnings + 1
        warn(logger, string.format(
            "trigger_below_hull %.3f exceeds repair_ceiling_hull %.3f; both reverted to defaults",
            config.trigger_below_hull, config.repair_ceiling_hull))
        config.trigger_below_hull = Config.defaults.trigger_below_hull
        config.repair_ceiling_hull = Config.defaults.repair_ceiling_hull
    end

    return config, { path = path, loaded = true, warnings = warnings }
end

function Config.load(path, logger)
    local file, open_error = io.open(path, "r")
    if not file then
        warn(logger, "could not read " .. tostring(path) .. "; using built-in defaults (" ..
            tostring(open_error) .. ")")
        return copy_defaults(), { path = path, loaded = false, warnings = 1 }
    end

    local text = file:read("*a")
    file:close()
    return Config.parse(text, logger, path)
end

return Config
