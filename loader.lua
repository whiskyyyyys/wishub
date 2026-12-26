--!nocheck
--[[
    WISHUB  //  loader multi-map
    Paste this whole file into the executor, or run:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/loader.lua"))()

    Loader reads game.PlaceId, picks the matching payload in payloads/, fetches
    it from this repo (cache-busting query per try), decrypts it in memory,
    compiles and runs it. No manual map selection.

    Supported maps:
      THE BUNKER         133943904733338  -> payloads/bunker.enc
      HUTAN [Voice Chat] 17577256698      -> payloads/hutan.enc
      KAMPUNG NELAYAN    99290418339234   -> payloads/kampung.enc
      CIDRO JANJI        112171352246014  -> payloads/cidro.enc

    Unknown PlaceId: warns with the supported list, downloads nothing, returns false.
    Fallback: readfile("wishub_<key>.enc") when HTTP fails (Hutan also tries
    legacy "wishub.enc").
]]

local RAW_BASE = "https://raw.githubusercontent.com/whiskyyyyys/wishub/main/"
local PAYLOAD_DIR = RAW_BASE .. "payloads/"
local KEY = { 26,106,40,143,253,230,80,147,138,175,33,201,79,23,25,212,113,200,25,36,155,99,191,199 }
local KEY_LEN = #KEY

local MAPS = {
    [133943904733338] = { key = "bunker",  file = "bunker.enc",  name = "THE BUNKER" },
    [17577256698]     = { key = "hutan",   file = "hutan.enc",   name = "HUTAN [Voice Chat]" },
    [99290418339234]  = { key = "kampung", file = "kampung.enc", name = "KAMPUNG NELAYAN" },
    [112171352246014] = { key = "cidro",   file = "cidro.enc",   name = "CIDRO JANJI" },
}

local function supportedList()
    local ids = {}
    for id, entry in pairs(MAPS) do
        ids[#ids + 1] = entry.name .. " [" .. tostring(id) .. "]"
    end
    table.sort(ids)
    return table.concat(ids, ", ")
end

local placeId = tonumber(game.PlaceId) or game.PlaceId
local entry = MAPS[placeId]
if not entry then
    warn("WISHUB loader: map belum didukung (PlaceId " .. tostring(game.PlaceId) .. "). Didukung: " .. supportedList())
    return false, "unsupported"
end

local bxor = (bit32 and bit32.bxor) or function(a, b)
    local r, m = 0, 1
    while a > 0 or b > 0 do
        local x, y = a % 2, b % 2
        if x ~= y then r = r + m end
        a = (a - x) / 2
        b = (b - y) / 2
        m = m * 2
    end
    return r
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local MAP = {}
for i = 1, #B64 do
    MAP[string.byte(B64, i)] = i - 1
end

local function b64decode(s)
    s = string.gsub(s, "[^%w%+/=]", "")
    local out, i, n = {}, 1, #s
    while i <= n do
        local c1 = string.sub(s, i, i)
        local c2 = string.sub(s, i + 1, i + 1)
        local c3 = string.sub(s, i + 2, i + 2)
        local c4 = string.sub(s, i + 3, i + 3)
        if c1 == "" or c2 == "" then break end
        local a = MAP[string.byte(c1)] or 0
        local b = MAP[string.byte(c2)] or 0
        local c = MAP[string.byte(c3)] or 0
        local d = MAP[string.byte(c4)] or 0
        local v = a * 262144 + b * 4096 + c * 64 + d
        out[#out + 1] = string.char(math.floor(v / 65536) % 256)
        if c3 ~= "=" and c3 ~= "" then
            out[#out + 1] = string.char(math.floor(v / 256) % 256)
        end
        if c4 ~= "=" and c4 ~= "" then
            out[#out + 1] = string.char(v % 256)
        end
        i = i + 4
    end
    return table.concat(out)
end

local function decrypt(raw)
    local out = table.create and table.create(#raw) or {}
    for i = 1, #raw do
        local k = bxor(KEY[(i - 1) % KEY_LEN + 1], ((i - 1) * 73 + 41) % 256)
        out[i] = string.char(bxor(string.byte(raw, i), k))
    end
    return table.concat(out)
end

local function fetchRemote()
    local url = PAYLOAD_DIR .. entry.file
    local urls = {
        url .. "?t=" .. tostring(os.time()),
        url,
    }
    for _, u in ipairs(urls) do
        local ok, body = pcall(function()
            return game:HttpGet(u, true)
        end)
        if ok and type(body) == "string" and #body > 1024 then
            return body, "http"
        end
    end
    return nil, nil
end

local function fetchLocal()
    if type(readfile) ~= "function" then
        return nil, nil
    end
    local names = { "wishub_" .. entry.key .. ".enc" }
    if entry.key == "hutan" then
        names[#names + 1] = "wishub.enc"
    end
    for _, name in ipairs(names) do
        local ok, body = pcall(readfile, name)
        if ok and type(body) == "string" and #body > 1024 then
            return body, "file:" .. name
        end
    end
    return nil, nil
end

local body, via = fetchRemote()
if not body then
    body, via = fetchLocal()
end
if not body then
    warn("WISHUB loader: payload " .. entry.file .. " tidak bisa diambil (HTTP + readfile gagal)")
    return false, "fetch"
end

local src = decrypt(b64decode(body))
if #src <= 1024 then
    warn("WISHUB loader: payload " .. entry.file .. " kosong atau rusak (" .. tostring(#src) .. " byte)")
    return false, "payload"
end

local chunk, err = loadstring(src, "WISHUB_" .. entry.key)
if not chunk then
    warn("WISHUB loader: compile error (" .. entry.name .. "): " .. tostring(err))
    return false, "compile"
end

local ok, runErr = pcall(chunk)
if not ok then
    warn("WISHUB loader: runtime error (" .. entry.name .. "): " .. tostring(runErr))
    return false, "runtime"
end

print(string.format("WISHUB loader: %s dimuat via %s (%d byte sumber)", entry.name, tostring(via), #src))
return true, entry.key
