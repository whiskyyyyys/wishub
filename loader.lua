--!nocheck
--[[
    WISHUB  //  loader
    Paste this whole file into the executor, or run:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/loader.lua"))()

    Fetches wishub.enc from the same folder, decrypts it in memory,
    compiles and runs the panel. Cache-busting query added per run.
    Fallback: readfile("wishub.enc") beside a local copy of this loader.
]]

local BASE = "https://raw.githubusercontent.com/whiskyyyyys/wishub/main/"
local PAYLOAD_URL = BASE .. "wishub.enc"
local LOCAL_FILE = "wishub.enc"
local KEY = { 199,161,101,168,101,181,129,154,2,38,125,221,19,23,218,242,221,244,104,222,199,69,196,148 }
local KEY_LEN = #KEY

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
        local c1, c2, c3, c4 = string.sub(s, i, i), string.sub(s, i + 1, i + 1), string.sub(s, i + 2, i + 2), string.sub(s, i + 3, i + 3)
        if c1 == "" then break end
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
    local sep = string.find(PAYLOAD_URL, "?") and "&" or "?"
    local urls = {
        PAYLOAD_URL .. sep .. "t=" .. tostring(os.time()),
        PAYLOAD_URL,
    }
    for _, url in ipairs(urls) do
        local ok, body = pcall(function()
            return game:HttpGet(url, true)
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
    local ok, body = pcall(readfile, LOCAL_FILE)
    if ok and type(body) == "string" and #body > 1024 then
        return body, "file"
    end
    return nil, nil
end

local body, via = fetchRemote()
if not body then
    body, via = fetchLocal()
end
if not body then
    error("WISHUB loader: payload unreachable (http + readfile failed)")
end

local src = decrypt(b64decode(body))
local chunk, err = loadstring(src, "WISHUB")
if not chunk then
    error("WISHUB loader: compile error: " .. tostring(err))
end

local ok, runErr = pcall(chunk)
if not ok then
    warn("WISHUB loader: runtime error: " .. tostring(runErr))
else
    print("WISHUB loader: loaded via " .. tostring(via) .. " (" .. tostring(#src) .. " bytes)")
end
