-- SPDX-License-Identifier: MIT OR WTFPL

local UEHelpers = require("UEHelpers")
local ConfigLoader = require("config")

local TAG = "[RegeneratingHealthUE4SS]"
local MOD_VERSION = "1.2.0"
local TESTED_GAME_BUILD = "16671873"
local TESTED_ENGINE_VERSION = "4.27"
local TESTED_UE4SS_VERSION = "4.0.0"

-- Project owner/design/testing: Sian73 / PARALLAX
-- Lua implementation: OpenAI Codex under the project owner's direction
-- Independent UE4SS implementation inspired by the gameplay concept of
-- fairport's "Regenerating Health - Cheat Engine Table" for Project Wingman.
-- No file, Cheat Engine table, code, or asset from that mod was incorporated.

local FULL_HULL = 100
local PAWN_SCAN_MS = 250
local HEALTH_POLL_MS = 16
local HEALTH_EPSILON = 0.0001

local tracked_address = 0
local tracked_name = nil
local sortie = nil
local clock_error_reported = false

local function log(message)
    print(string.format("%s %s\n", TAG, message))
end

local function config_path_from_script()
    local source = debug.getinfo(1, "S").source
    if type(source) == "string" and source:sub(1, 1) == "@" then
        local script_path = source:sub(2)
        local scripts_directory = script_path:match("^(.*[\\/])[^\\/]+$")
        if scripts_directory then
            local separator = scripts_directory:find("\\", 1, true) and "\\" or "/"
            return scripts_directory .. ".." .. separator .. "config.ini"
        end
    end
    return "config.ini"
end

local CONFIG, CONFIG_STATUS = ConfigLoader.load(config_path_from_script(), log)

local function budget_description()
    if CONFIG.budget_enabled then
        return string.format("%.3f HULL/sortie", CONFIG.budget_hull_per_sortie)
    end
    return "unlimited"
end

log(string.format(
    "config %s: trigger < %.3f, delay %.3fs, +%.3f every %.3fs, ceiling %.3f, budget %s, warnings %d",
    CONFIG_STATUS.loaded and "loaded" or "defaults", CONFIG.trigger_below_hull,
    CONFIG.start_delay_seconds, CONFIG.hull_per_tick, CONFIG.tick_interval_seconds,
    CONFIG.repair_ceiling_hull, budget_description(), CONFIG_STATUS.warnings))

local function is_valid(object)
    return object ~= nil and object:IsValid()
end

local function read_health(pawn)
    local ok, health = pcall(function()
        return pawn.g_Health
    end)
    if not ok then
        return nil, tostring(health)
    end
    if type(health) == "number" and health == health and math.abs(health) < math.huge then
        return health
    end
    return nil
end

local function write_health(pawn, target)
    local ok, err = pcall(function()
        pawn.g_Health = target
    end)
    if not ok then
        return nil, tostring(err)
    end
    return read_health(pawn)
end

local function read_flight_state(pawn)
    local ok, destroyed, mission_complete, mission_failed = pcall(function()
        return pawn.g_IsDestroyed, pawn.MissionCompleteFlag, pawn.FailureFlag
    end)
    if not ok then
        return nil, tostring(destroyed)
    end
    return {
        destroyed = destroyed,
        mission_complete = mission_complete,
        mission_failed = mission_failed,
    }
end

local function is_flying_pawn(pawn)
    if not is_valid(pawn) then
        return false
    end
    local name = pawn:GetFullName()
    return type(name) == "string" and name:match("^FlyingPawn_C ") ~= nil
end

local function controller_flight_pawn()
    for _, controller in ipairs(FindAllOf("WingmanPlayerController_C") or {}) do
        if is_valid(controller) and controller:IsLocalPlayerController() then
            local pawn = controller:K2_GetPawn()
            if is_flying_pawn(pawn) then
                return pawn, "local controller"
            end
        end
    end
end

local function unique_flight_pawn()
    -- Fallback for the short period in which the local controller has not exposed its pawn.
    -- Refuse ambiguous results so an old sortie or non-player object is never modified.
    local candidate = nil
    for _, pawn in ipairs(FindAllOf("FlyingPawn_C") or {}) do
        if is_flying_pawn(pawn) then
            if candidate then
                return nil
            end
            candidate = pawn
        end
    end
    if candidate then
        return candidate, "unique flight pawn"
    end
end

local function player_flight_pawn()
    local ok, pawn, method = pcall(controller_flight_pawn)
    if ok and pawn then
        return pawn, method
    end

    ok, pawn, method = pcall(unique_flight_pawn)
    if ok and pawn then
        return pawn, method
    end
end

local function read_game_time(pawn)
    local statics = UEHelpers.GetGameplayStatics()
    if is_valid(statics) then
        local now = statics:GetTimeSeconds(pawn)
        if type(now) == "number" and now >= 0 and now < math.huge then
            return now
        end
    end
end

local function game_time(pawn)
    local ok, now = pcall(read_game_time, pawn)
    if ok and now ~= nil then
        clock_error_reported = false
        return now
    end
    if not clock_error_reported then
        clock_error_reported = true
        log("game clock unavailable; healing is paused")
    end
end

local function schedule_first_heal(state, now)
    if now == nil then
        state.next_heal = nil
        return
    end
    state.next_heal = now + CONFIG.start_delay_seconds
end

local function is_current_player_pawn(pawn)
    local current = player_flight_pawn()
    return is_valid(current) and current:GetAddress() == pawn:GetAddress()
end

local function compatibility_block(state, reason)
    log("compatibility guard blocked all HULL writes: " .. reason)
    log(string.format(
        "supported baseline: game build %s, UE %s, UE4SS %s; please attach UE4SS.log when reporting an update issue",
        TESTED_GAME_BUILD, TESTED_ENGINE_VERSION, TESTED_UE4SS_VERSION))
    state.compatibility_blocked = true
    state.finished = true
end

local function begin_sortie(pawn, detection)
    local health, health_error = read_health(pawn)
    if health_error then
        sortie = {}
        compatibility_block(sortie, "FlyingPawn_C.g_Health is unavailable: " .. health_error)
        return
    end
    if health == nil or health <= 0 then
        return
    end


    local flight_state, state_error = read_flight_state(pawn)
    if not flight_state then
        sortie = {}
        compatibility_block(sortie,
            "one or more required flight-state fields are unavailable: " .. tostring(state_error))
        return
    end

    local now = game_time(pawn)
    sortie = {
        pawn = pawn,
        last_health = health,
        last_time = now,
        next_heal = nil,
        heal_events_logged = 0,
        repair_armed = health < CONFIG.trigger_below_hull - HEALTH_EPSILON,
        remaining_budget = CONFIG.budget_enabled and CONFIG.budget_hull_per_sortie or nil,
    }
    schedule_first_heal(sortie, now)
    log(string.format(
        "sortie detected via %s: HULL %.3f, armed %s, trigger < %.3f, +%.3f every %.3fs, ceiling %.3f, budget %s",
        detection, health, tostring(sortie.repair_armed), CONFIG.trigger_below_hull,
        CONFIG.hull_per_tick, CONFIG.tick_interval_seconds, CONFIG.repair_ceiling_hull,
        budget_description()))
end

local function scan_player_pawn()
    local pawn, detection = player_flight_pawn()
    if not is_valid(pawn) then
        if sortie and not sortie.finished then
            sortie.suspended = true
        end
        return
    end

    local address = pawn:GetAddress()
    local name = pawn:GetFullName()
    if address ~= tracked_address or name ~= tracked_name then
        tracked_address = address
        tracked_name = name
        sortie = nil
        log("player flight pawn: " .. name)
    end

    if sortie and sortie.finished then
        return
    end
    if not sortie then
        begin_sortie(pawn, detection)
        return
    end

    if sortie.suspended then
        local health = read_health(pawn)
        if health ~= nil and health > 0 then
            local now = game_time(pawn)
            sortie.suspended = nil
            sortie.last_health = health
            sortie.last_time = now
            if health < CONFIG.trigger_below_hull - HEALTH_EPSILON then
                sortie.repair_armed = true
            elseif health >= CONFIG.repair_ceiling_hull - HEALTH_EPSILON then
                sortie.repair_armed = false
            end
            schedule_first_heal(sortie, now)
            log("sortie tracking resumed")
        end
    end
end

local function finish_sortie(state, reason)
    if not state.finished then
        log("sortie ended: " .. reason)
    end
    state.finished = true
end

local function floor_to_float(value)
    -- g_Health is a float. Never let float rounding cross the selected ceiling.
    local bytes = string.pack("<f", value)
    local rounded = string.unpack("<f", bytes)
    if rounded <= value then
        return rounded
    end
    local bits = string.unpack("<I4", bytes)
    return string.unpack("<f", string.pack("<I4", bits - 1))
end

local function heal_once(state, health, now)
    local pawn = state.pawn
    if not is_current_player_pawn(pawn) then
        state.suspended = true
        return
    end

    local amount = math.min(CONFIG.hull_per_tick, CONFIG.repair_ceiling_hull - health)
    if CONFIG.budget_enabled then
        amount = math.min(amount, state.remaining_budget)
    end
    local target = floor_to_float(math.min(FULL_HULL, health + amount))
    state.next_heal = now + CONFIG.tick_interval_seconds
    if target <= health then
        return
    end

    local actual, write_error = write_health(pawn, target)
    if actual == nil then
        compatibility_block(state,
            "g_Health write could not be verified" .. (write_error and (": " .. write_error) or ""))
        return
    end

    state.last_health = actual
    local restored = math.max(0, actual - health)
    if CONFIG.budget_enabled then
        state.remaining_budget = math.max(0, state.remaining_budget - restored)
    end
    if actual >= CONFIG.repair_ceiling_hull - HEALTH_EPSILON then
        state.repair_armed = false
    end
    state.heal_events_logged = state.heal_events_logged + 1
    if state.heal_events_logged <= 5 or not state.repair_armed or
        (CONFIG.budget_enabled and state.remaining_budget <= HEALTH_EPSILON) then
        local remaining = CONFIG.budget_enabled and
            string.format(", budget remaining %.3f", state.remaining_budget) or ""
        log(string.format("heal +%.3f HULL -> %.3f%s", restored, actual, remaining))
    elseif state.heal_events_logged == 6 then
        log("additional heal ticks hidden until the selected ceiling is reached")
    end
end

local function update_health()
    local state = sortie
    if not state or state.finished or state.suspended then
        return
    end

    local pawn = state.pawn
    if not is_valid(pawn) then
        finish_sortie(state, "pawn unloaded")
        return
    end

    local health, health_error = read_health(pawn)
    if health_error then
        compatibility_block(state, "FlyingPawn_C.g_Health became unavailable: " .. health_error)
        return
    end
    local flight_state, state_error = read_flight_state(pawn)
    if not flight_state then
        compatibility_block(state,
            "one or more required flight-state fields became unavailable: " .. tostring(state_error))
        return
    end
    local destroyed = flight_state.destroyed
    local mission_complete = flight_state.mission_complete
    local mission_failed = flight_state.mission_failed
    if destroyed == true or (health ~= nil and health <= 0) then
        finish_sortie(state, "destroyed")
        return
    end
    if mission_complete == true then
        finish_sortie(state, "mission complete")
        return
    end
    if mission_failed == true then
        finish_sortie(state, "mission failed")
        return
    end
    if health == nil then
        state.suspended = true
        return
    end

    local now = game_time(pawn)
    if now == nil then
        return
    end
    if state.last_time ~= nil and now < state.last_time then
        state.last_health = health
        schedule_first_heal(state, now)
    end
    local time_advanced = state.last_time == nil or now > state.last_time
    state.last_time = now

    if health < state.last_health - HEALTH_EPSILON then
        state.last_health = health
        if health < CONFIG.trigger_below_hull - HEALTH_EPSILON then
            state.repair_armed = true
        end
        schedule_first_heal(state, now)
        return
    end
    state.last_health = health

    -- Requiring explicit false values prevents writes during loading and mission transitions.
    if not time_advanced or destroyed ~= false or mission_complete ~= false or mission_failed ~= false then
        return
    end
    if health >= CONFIG.repair_ceiling_hull - HEALTH_EPSILON then
        state.repair_armed = false
        return
    end
    if not state.repair_armed then
        return
    end
    if CONFIG.budget_enabled and state.remaining_budget <= HEALTH_EPSILON then
        return
    end
    if state.next_heal == nil then
        schedule_first_heal(state, now)
        return
    end
    if now >= state.next_heal then
        heal_once(state, health, now)
    end
end

local function run_safely(label, callback)
    local last_error = nil
    return function(...)
        local ok, err = pcall(callback, ...)
        if ok then
            last_error = nil
        elseif tostring(err) ~= last_error then
            last_error = tostring(err)
            log(label .. ": " .. last_error)
        end
    end
end

log(string.format(
    "v%s loaded; baseline game build %s / UE %s / UE4SS %s; waiting for the local player aircraft",
    MOD_VERSION, TESTED_GAME_BUILD, TESTED_ENGINE_VERSION, TESTED_UE4SS_VERSION))
LoopInGameThreadWithDelay(PAWN_SCAN_MS, run_safely("pawn scan error", scan_player_pawn))
LoopInGameThreadWithDelay(HEALTH_POLL_MS, run_safely("health update error", update_health))
