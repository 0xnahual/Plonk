local Audio = {}

local sounds = {}
local pools = {}
local music_source = nil
local music_name = nil

local master_volume = 1
local sfx_volume = 1
local music_volume = 1
local muted = false
local saved_master = 1

local MAX_POOL = 8

function Audio.load(name, path, source_type)
    source_type = source_type or "static"
    sounds[name] = { path = path, source_type = source_type }
    pools[name] = {}
end

local function get_source(name)
    local info = sounds[name]
    if not info then error("forge.audio: sound '" .. name .. "' not loaded") end
    local pool = pools[name]
    for i, src in ipairs(pool) do
        if not src:isPlaying() then return src end
    end
    if #pool >= MAX_POOL then
        pool[1]:stop()
        return pool[1]
    end
    local src = love.audio.newSource(info.path, info.source_type)
    pool[#pool + 1] = src
    return src
end

local function effective_sfx() return muted and 0 or master_volume * sfx_volume end
local function effective_music() return muted and 0 or master_volume * music_volume end

function Audio.play(name, opts)
    opts = opts or {}
    local src = get_source(name)
    src:setVolume((opts.volume or 1) * effective_sfx())
    src:setPitch(opts.pitch or 1)
    src:seek(0)
    src:play()
end

function Audio.playMusic(name, opts)
    opts = opts or {}
    if music_source then music_source:stop() end
    local info = sounds[name]
    if not info then error("forge.audio: sound '" .. name .. "' not loaded") end
    music_source = love.audio.newSource(info.path, "stream")
    music_source:setLooping(opts.loop ~= false)
    music_source:setVolume((opts.volume or 1) * effective_music())
    music_source:play()
    music_name = name
end

function Audio.stopMusic(fade_time)
    if not music_source then return end
    if fade_time and fade_time > 0 then
        local src = music_source
        local vol = src:getVolume()
        local elapsed = 0
        local orig_update = Audio._fade_update
        Audio._fade_update = function(dt)
            elapsed = elapsed + dt
            local t = math.min(elapsed / fade_time, 1)
            src:setVolume(vol * (1 - t))
            if t >= 1 then src:stop(); Audio._fade_update = nil end
        end
    else
        music_source:stop()
    end
    music_source = nil
    music_name = nil
end

function Audio.crossfade(name, duration, opts)
    Audio.stopMusic(duration)
    Audio.playMusic(name, opts)
end

function Audio.setMasterVolume(v) master_volume = v end
function Audio.setSFXVolume(v) sfx_volume = v end
function Audio.setMusicVolume(v) music_volume = v end

function Audio.mute()
    if not muted then saved_master = master_volume end
    muted = true
    if music_source then music_source:setVolume(0) end
end

function Audio.unmute()
    muted = false
    if music_source then
        music_source:setVolume(effective_music())
    end
end

function Audio.update(dt)
    if Audio._fade_update then Audio._fade_update(dt) end
end

return Audio
