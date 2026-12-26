-- VCPRESENCE: offline single-player, build 1.0.2.1.
local game = require("vise_helpers")
local vehicle = require("vehicle_helpers")
local cast = vise.native.call
local characters = { [0x072B3FF4] = "Jason", [0xD058819F] = "Lucia" }

-- Rounded tour anchors. Never send raw coordinates to the publisher.
local areas = {
    {-1102,790,"Vice City"}, {-488,1252,"Vice City"}, {-17,-905,"Downtown"},
    {123,-1632,"Vice Beach"}, {-2276,-5709,"Vice Keys"}, {-998,-5725,"Vice Keys"},
    {-3067,-3686,"South Coast"}, {-4495,-3739,"Grassrivers"},
    {-6374,3844,"Port Gellhorn"}, {-2868,6081,"Northern Mountains"},
}
-- A venue is evidence of proximity only, even when the player has stopped.
local sites = {
    {-2320,1241,15,"Griffin Shooting Range"}, {-5968,4545,11,"Rodgers Ranch Shooting Range"},
    {-1612,390,7,"Vice Auto Customs"}, {-1621,412,4,"Vice Auto Customs"},
    {-7664,4673,6,"Leonida Customs"}, {-2100,-5687,5,"New Wave Customs"},
}

local function location(ped, slow)
    local ok, x, y, z = game.entity_coords(ped, true)
    if not ok then return "" end
    if slow then
        for _, site in ipairs(sites) do
            if math.abs(z-site[3]) <= 4 and (x-site[1])^2 + (y-site[2])^2 <= 18^2 then
                return "Near " .. site[4]
            end
        end
    end
    local best, name = 1800^2, ""
    for _, area in ipairs(areas) do
        local d = (x-area[1])^2 + (y-area[2])^2
        if d < best then
            best, name = d, area[3]
        end
    end
    return name
end

local function query(fn, ...)
    if not fn then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return value end
    return nil
end

local titles = nil
local baseline, idleSamples = {}, 0
local function activeNodes(story)
    if story.flow_refresh and not query(story.flow_refresh) then return nil end
    local count = query(story.flow_active_count)
    if not count or count < 0 or count > 2048 then return nil end
    local nodes = {}
    local ok = pcall(function()
        for i = 0, count-1 do
            local node = story.flow_active_node(i)
            if not node then error("Missing flow node") end
            nodes[node] = true
        end
    end)
    if ok then return nodes end
    return nil
end

local function mission()
    local story = vise.story
    if not story then return nil end
    local active = query(story.is_mission_active)
    if active == false then
        if idleSamples % 5 == 0 then baseline = activeNodes(story) or {} end
        idleSamples += 1
        return nil
    end
    if active ~= true then return nil end
    idleSamples = 0
    local fallback = "On a mission"
    if not titles then
        local entries = query(story.list_missions)
        if not entries or #entries == 0 then return fallback end
        titles = {}
        for _, row in ipairs(entries) do
            if row.node and row.node ~= 0 and type(row.title) == "string" then
                local t = row.title
                local lower = string.lower(t)
                local hidden = lower:find("bank") or lower:find("money") or lower:find("wallet")
                    or lower:find("stash") or lower:find("http")
                if not hidden and #t >= 2 and #t <= 64 and t:match("^[%a%d %-'&:,.!?()]+$") then
                    local chapter = row.chapter
                    local known = type(chapter) == "number" and chapter >= 1 and chapter <= 99 and chapter % 1 == 0
                    titles[row.node] = known and ("Chapter " .. chapter .. " - " .. t) or ("Mission: " .. t)
                end
            end
        end
    end
    local nodes = activeNodes(story)
    if not nodes then return fallback end
    local current = nil
    for node in pairs(nodes) do
        local title = titles[node]
        if title and not baseline[node] then
            if current and title ~= current then return fallback end
            current = title
        end
    end
    return current or fallback
end

local function sample()
    if not vise.native.available() or query(cast,"DLC::GET_IS_INITIAL_LOADING_SCREEN_ACTIVE","->b")
        or query(cast,"DLC::GET_IS_LOADING_SCREEN_ACTIVE","->b") or query(game.is_player_switch_in_progress) then
        return "-|Loading"
    end
    local ped = game.player_ped()
    if not ped then return "-|In menus" end
    local hash = query(cast,"PLAYER::_GET_PLAYER_CHARACTER_HASH","i32->u32",0)
    local prefix = (characters[hash] or "-") .. "|"
    if query(cast,"ENTITY::IS_ENTITY_DEAD","h->b",ped) then return prefix .. "Wasted" end
    if query(cast,"MISC::_GET_PAUSE_STATE_FLAGS","->b") then return prefix .. "Paused" end
    local car = game.current_vehicle(ped)
    local slow, action = true, "On foot"
    if car then
        local ok, speed = vehicle.get_speed_mph(car)
        slow = ok and speed <= 2
        local driver = query(cast,"VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",car,-1)
        action = "In a vehicle"
        if ok and not slow then
            if driver == ped then action = "Driving"
            elseif driver and game.entity_exists(driver) then action = "Riding as passenger" end
        end
    elseif query(cast,"PED::IS_PED_SWIMMING","h->b",ped) then
        action = "Swimming"
    end
    local place = location(ped, slow)
    action = mission() or action
    local called, valid, level = false, false, 0
    if game.get_wanted_level then
        called, valid, level = pcall(game.get_wanted_level, ped)
    end
    if called and valid and type(level) == "number" and level >= 1 and level <= 6 and level % 1 == 0 then
        local wanted = "Wanted: " .. tostring(level) .. (level == 1 and " star" or " stars")
        action = wanted .. " - " .. action
    end
    local state = action .. (place ~= "" and (" - " .. place) or "")
    return prefix .. (#state <= 128 and state or action)
end

local elapsed = 1
vise.on_tick(function(dt)
    elapsed += dt
    if elapsed < 1 then return end
    elapsed = 0
    local ok, status = pcall(sample)
    if ok then vise.events.emit("vcpresence.state", status) end
end)
