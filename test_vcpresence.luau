-- Run with the production Luau file inserted at the marker.
local stars, readable = 0, true
local tick, last, calls = nil, nil, 0
local hash, speed, active, count = 0x072B3FF4, 45, false, 1
local x, y, z = -488, 1252, 4
local paused, dead, loading, car = false, false, false, "car"
local function require(_)
    return {
        get_wanted_level = function(ped) assert(ped == "ped") return readable, stars end,
        player_ped = function() return "ped" end,
        current_vehicle = function() return car end,
        get_speed_mph = function() return true, speed end,
        entity_coords = function() return true,x,y,z end,
    }
end
local vise = {
    on_tick = function(fn) tick = fn end,
    events = {emit = function(event,data)
        assert(event == "vcpresence.state")
        last, calls = data, calls+1
    end},
    native = {
        available = function() return true end,
        call = function(name)
            if name == "PLAYER::_GET_PLAYER_CHARACTER_HASH" then return hash end
            if name == "VEHICLE::GET_PED_IN_VEHICLE_SEAT" then return "ped" end
            if name == "ENTITY::IS_ENTITY_DEAD" then return dead end
            if name == "MISC::_GET_PAUSE_STATE_FLAGS" then return paused end
            if name == "DLC::GET_IS_LOADING_SCREEN_ACTIVE" then return loading end
            return false
        end
    },
    story = {
        is_mission_active = function() return active end,
        list_missions = function() return {{node=1,title="Sample",chapter=2}, {node=2,title="Other"}, {node=99,title="Background",chapter=1}} end,
        flow_active_count = function() return active and count+1 or 1 end,
        flow_active_node = function(i) return i == 0 and 99 or i end
    }
}
-- INSERT SCRIPT
local function expect(value)
    local old = calls
    tick(1)
    assert(calls == old+1 and last == value, tostring(last))
end
expect("Jason|Driving - Vice City")
tick(0.1)
assert(calls == 1)
car = nil
for n=1,6 do
    stars = n
    expect("Jason|Wanted: " .. n .. (n == 1 and " star" or " stars") .. " - On foot - Vice City")
end
readable = false
expect("Jason|On foot - Vice City")
readable,stars,car = true,0,"car"
expect("Jason|Driving - Vice City")
hash,active = 0xD058819F,true
expect("Lucia|Chapter 2 - Sample - Vice City")
stars = 3
expect("Lucia|Wanted: 3 stars - Chapter 2 - Sample - Vice City")
stars = 0
count = 2
expect("Lucia|On a mission - Vice City")
active,paused = false,true
expect("Lucia|Paused")
dead = true
expect("Lucia|Wasted")
loading = true
expect("-|Loading")
dead,paused,loading = false,false,false
x,y,z = -1612,390,7
expect("Lucia|Driving - Vice City")
speed = 0
expect("Lucia|In a vehicle - Near Vice Auto Customs")
x,y,z,car = -2320,1241,15,nil
expect("Lucia|On foot - Near Griffin Shooting Range")
hash,x,y = 0,10000,10000
expect("-|On foot")
return calls
