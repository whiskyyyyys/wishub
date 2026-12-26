--!nocheck
--[[
    WISHUB  //  loader multi-map v2 (anti-dex + loading screen kartun)
    Jalankan di executor:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/loader.lua?t=" .. os.time()))()

    Alur:
      1. Loader baca game.PlaceId. Map tak dikenal: warning, tanpa HTTP, tanpa eksekusi.
      2. Shield anti-dex: cek hook Dex pada loadstring/getgenv/HttpGet, sweep GUI Dex
         di CoreGui/PlayerGui, lalu watchdog 1 detik selama sesi (stop: getgenv().__WishubShield.stop()).
      3. Loading screen kartun tampil minimal 2 detik (progress + status).
      4. Payload diambil dari payloads/<key>.enc (format WISHUB2: XTEA-CTR + tag FNV-1a,
         kunci diturunkan dari master key + salt + key map + PlaceId), didekripsi di memori,
         dicek panjang + tag, baru di-loadstring dan dijalankan.

    Map:
      THE BUNKER         133943904733338  -> payloads/bunker.enc
      HUTAN [Voice Chat] 17577256698      -> payloads/hutan.enc
      KAMPUNG NELAYAN    99290418339234   -> payloads/kampung.enc
      CIDRO JANJI        112171352246014  -> payloads/cidro.enc

    Catatan: XTEA-CTR + tag FNV-1a adalah obfuscation berlapis, bukan enkripsi
    standar industri. Kunci ada di loader; siapa pun yang membaca loader dan
    dump memori tetap bisa membongkarnya dengan usaha lebih.
]]

local RAW_BASE = "https://raw.githubusercontent.com/whiskyyyyys/wishub/main/"
local PAYLOAD_DIR = RAW_BASE .. "payloads/"
local MIN_SHOW = 2.0

local MASTER = { 26,106,40,143,253,230,80,147,138,175,33,201,79,23,25,212,113,200,25,36,155,99,191,199 }

local MAPS = {
    [133943904733338] = { key = "bunker",  file = "bunker.enc",  name = "THE BUNKER",        gui = "BunkerVisualConsoleUI" },
    [17577256698]     = { key = "hutan",   file = "hutan.enc",   name = "HUTAN [Voice Chat]", gui = "HutanCheatUI" },
    [99290418339234]  = { key = "kampung", file = "kampung.enc", name = "KAMPUNG NELAYAN",   gui = "KampungNelayanPanelUI" },
    [112171352246014] = { key = "cidro",   file = "cidro.enc",   name = "CIDRO JANJI",       gui = "CidroTrollPanelUI" },
}

local THEME = {
    bunker  = { accent = {255, 200, 61},  ink = {37, 42, 68} },
    hutan   = { accent = {61, 220, 151},  ink = {28, 52, 44} },
    kampung = { accent = {92, 190, 255},  ink = {30, 44, 74} },
    cidro   = { accent = {255, 159, 67},  ink = {60, 34, 16} },
}

local ENV = (type(getgenv) == "function" and getgenv()) or _G
local TOKEN = tostring(tick and tick() or os.time()) .. "_" .. tostring(math.random(100000, 999999))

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

local bit = bit32
local band, bxor, lshift, rshift = bit.band, bit.bxor, bit.lshift, bit.rshift
local MASK = 0xFFFFFFFF
local DELTA = 0x9E3779B9
local ROUNDS = 32

local function add32(a, b)
    return band(a + b, MASK)
end

local function sub32(a, b)
    return band(a - b, MASK)
end

-- FNV-1a 32-bit tanpa presisi >2^53: kalikan per 16 bit.
local function mul32(a, b)
    local lo = band(a, 0xFFFF) * b
    local hi = band(a / 65536, 0xFFFF) * b
    return band(lo + band(hi, 0xFFFF) * 65536, MASK)
end

local function fnvByte(h, byte)
    return mul32(bxor(h, byte), 16777619)
end

local function fnvString(h, s)
    for i = 1, #s do
        h = fnvByte(h, string.byte(s, i))
    end
    return h
end

-- ============================================================
-- ANTI-DEX SHIELD
-- ============================================================

local Shield = {}

local DEX_PATTERNS = {
    "darkdex", "dark dex", "dexexplorer", "dex explorer", "dex hub", "dexhub", "dexui", "dex ui",
}

function Shield.isDexName(name)
    if type(name) ~= "string" or #name == 0 or #name > 80 then
        return false
    end
    local l = string.lower(name)
    if l == "dex" then
        return true
    end
    for _, p in ipairs(DEX_PATTERNS) do
        if string.find(l, p, 1, true) then
            return true
        end
    end
    if string.find(l, "^dex%f[%W]") or string.find(l, "%f[%w]dex$") then
        return true
    end
    return false
end

function Shield.findHooks()
    local found = {}
    if type(debug) ~= "table" or type(debug.getinfo) ~= "function" then
        return found
    end
    local checks = {
        loadstring = loadstring,
        getgenv = getgenv,
    }
    pcall(function()
        checks.HttpGet = game.HttpGet
    end)
    for label, fn in pairs(checks) do
        if type(fn) == "function" then
            local ok, info = pcall(debug.getinfo, fn, "S")
            if ok and type(info) == "table" and info.what == "Lua" then
                local src = tostring(info.short_src or info.source or "")
                if Shield.isDexName(src) then
                    found[#found + 1] = label .. " <- " .. src
                end
            end
        end
    end
    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        if ok and type(env) == "table" then
            for k, v in pairs(env) do
                if type(k) == "string" and Shield.isDexName(k) and (type(v) == "table" or type(v) == "function") then
                    found[#found + 1] = "getgenv()." .. k
                end
            end
        end
    end
    return found
end

local function sweepContainer(container)
    local removed = 0
    if not container then
        return 0
    end
    local ok, kids = pcall(function()
        return container:GetChildren()
    end)
    if not ok or type(kids) ~= "table" then
        return 0
    end
    for _, child in ipairs(kids) do
        local okName, name = pcall(function()
            return child.Name
        end)
        if okName and Shield.isDexName(name) then
            local cls = ""
            pcall(function()
                cls = child.ClassName
            end)
            if cls == "ScreenGui" or cls == "Folder" or cls == "Frame" then
                if pcall(function()
                    child:Destroy()
                end) then
                    removed = removed + 1
                end
            end
        end
    end
    return removed
end

function Shield.sweep()
    local removed = 0
    local coreOk, core = pcall(function()
        return game:GetService("CoreGui")
    end)
    if coreOk and core then
        removed = removed + sweepContainer(core)
    end
    local plrOk, players = pcall(function()
        return game:GetService("Players")
    end)
    if plrOk and players and players.LocalPlayer then
        local guiOk, pg = pcall(function()
            return players.LocalPlayer:FindFirstChild("PlayerGui")
        end)
        if guiOk and pg then
            removed = removed + sweepContainer(pg)
        end
    end
    return removed
end

local hooks = Shield.findHooks()
if #hooks > 0 then
    warn("WISHUB anti-dex: hook Dex terdeteksi (" .. table.concat(hooks, "; ") .. ") - payload tidak dijalankan")
    return false, "antidex"
end
local swept = Shield.sweep()
if swept > 0 then
    warn("WISHUB anti-dex: " .. tostring(swept) .. " GUI Dex dihapus lokal sebelum load")
end

-- ============================================================
-- LOADING SCREEN KARTUN
-- ============================================================

local Loading = {
    gui = nil, fill = nil, status = nil, sub = nil, dots = nil, closing = false,
    set = function() end,
    close = function() end,
    waitFor = function() end,
}

local function buildLoading()
    local parent
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            parent = hui
        end
    end
    if not parent then
        local okPlayers, players = pcall(function()
            return game:GetService("Players")
        end)
        local lp = okPlayers and players and players.LocalPlayer
        if not lp then
            return nil
        end
        local okGui, pg = pcall(function()
            return lp:WaitForChild("PlayerGui", 5)
        end)
        if not okGui or not pg then
            return nil
        end
        parent = pg
    end

    local T = THEME[entry.key] or THEME.bunker
    local accent = Color3.fromRGB(T.accent[1], T.accent[2], T.accent[3])
    local ink = Color3.fromRGB(T.ink[1], T.ink[2], T.ink[3])
    local cream = Color3.fromRGB(255, 247, 230)
    local rowC = Color3.fromRGB(244, 236, 214)
    local dimC = Color3.fromRGB(98, 104, 130)

    local old = parent:FindFirstChild("WishubLoader")
    if old then
        pcall(function()
            old:Destroy()
        end)
    end

    local sg = Instance.new("ScreenGui")
    sg.Name = "WishubLoader"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 9999994
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = parent

    local W, H = 410, 196
    local root = Instance.new("Frame")
    root.Name = "CardRoot"
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Position = UDim2.new(0.5, 0, 0.42, 0)
    root.Size = UDim2.fromOffset(W, H)
    root.BackgroundTransparency = 1
    root.Parent = sg

    local shadow = Instance.new("Frame")
    shadow.Name = "Shadow"
    shadow.Position = UDim2.fromOffset(6, 7)
    shadow.Size = UDim2.fromOffset(W, H)
    shadow.BackgroundColor3 = ink
    shadow.BackgroundTransparency = 0.25
    shadow.BorderSizePixel = 0
    shadow.ZIndex = 1
    shadow.Parent = root
    local sc = Instance.new("UICorner")
    sc.CornerRadius = UDim.new(0, 26)
    sc.Parent = shadow

    local card = Instance.new("Frame")
    card.Name = "Card"
    card.Size = UDim2.fromOffset(W, H)
    card.BackgroundColor3 = cream
    card.BorderSizePixel = 0
    card.ZIndex = 2
    card.ClipsDescendants = true
    card.Parent = root
    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(0, 26)
    cc.Parent = card
    local cs = Instance.new("UIStroke")
    cs.Color = ink
    cs.Thickness = 3
    cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    cs.Parent = card

    local band = Instance.new("Frame")
    band.Name = "Band"
    band.Size = UDim2.new(1, 0, 0, 60)
    band.BackgroundColor3 = accent
    band.BorderSizePixel = 0
    band.ZIndex = 3
    band.Parent = card
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 23)
    bc.Parent = band

    local bandFill = Instance.new("Frame")
    bandFill.Size = UDim2.new(1, 0, 0, 22)
    bandFill.Position = UDim2.new(0, 0, 1, -22)
    bandFill.BackgroundColor3 = accent
    bandFill.BorderSizePixel = 0
    bandFill.ZIndex = 4
    bandFill.Parent = band

    local bandRule = Instance.new("Frame")
    bandRule.Position = UDim2.new(0, 0, 1, -2)
    bandRule.Size = UDim2.new(1, 0, 0, 2)
    bandRule.BackgroundColor3 = ink
    bandRule.BorderSizePixel = 0
    bandRule.ZIndex = 5
    bandRule.Parent = band

    local badge = Instance.new("Frame")
    badge.Name = "Badge"
    badge.Position = UDim2.fromOffset(16, 10)
    badge.Size = UDim2.fromOffset(38, 38)
    badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    badge.BorderSizePixel = 0
    badge.ZIndex = 6
    badge.Parent = band
    local bgc = Instance.new("UICorner")
    bgc.CornerRadius = UDim.new(0, 13)
    bgc.Parent = badge
    local bgs = Instance.new("UIStroke")
    bgs.Color = ink
    bgs.Thickness = 2.5
    bgs.Parent = badge

    local badgeText = Instance.new("TextLabel")
    badgeText.Size = UDim2.fromScale(1, 1)
    badgeText.BackgroundTransparency = 1
    badgeText.Text = "W"
    badgeText.Font = Enum.Font.FredokaOne
    badgeText.TextSize = 23
    badgeText.TextColor3 = ink
    badgeText.ZIndex = 7
    badgeText.Parent = badge

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Position = UDim2.fromOffset(64, 7)
    title.Size = UDim2.new(1, -80, 0, 26)
    title.BackgroundTransparency = 1
    title.Text = "WISHUB"
    title.Font = Enum.Font.FredokaOne
    title.TextSize = 24
    title.TextColor3 = ink
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 6
    title.Parent = band

    local sub = Instance.new("TextLabel")
    sub.Name = "Sub"
    sub.Position = UDim2.fromOffset(65, 33)
    sub.Size = UDim2.new(1, -80, 0, 16)
    sub.BackgroundTransparency = 1
    sub.Text = "MEMUAT " .. entry.name
    sub.Font = Enum.Font.GothamBold
    sub.TextSize = 11
    sub.TextColor3 = ink
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.ZIndex = 6
    sub.Parent = band

    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.Position = UDim2.fromOffset(18, 70)
    status.Size = UDim2.new(1, -36, 0, 24)
    status.BackgroundTransparency = 1
    status.Text = "Menyiapkan loader..."
    status.Font = Enum.Font.FredokaOne
    status.TextSize = 17
    status.TextColor3 = ink
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.ZIndex = 6
    status.Parent = card

    local pct = Instance.new("TextLabel")
    pct.Name = "Percent"
    pct.Position = UDim2.new(1, -78, 0, 72)
    pct.Size = UDim2.fromOffset(60, 20)
    pct.BackgroundTransparency = 1
    pct.Text = "0%"
    pct.Font = Enum.Font.FredokaOne
    pct.TextSize = 16
    pct.TextColor3 = ink
    pct.TextXAlignment = Enum.TextXAlignment.Right
    pct.ZIndex = 6
    pct.Parent = card

    local track = Instance.new("Frame")
    track.Name = "Track"
    track.Position = UDim2.fromOffset(18, 102)
    track.Size = UDim2.new(1, -36, 0, 18)
    track.BackgroundColor3 = rowC
    track.BorderSizePixel = 0
    track.ZIndex = 6
    track.Parent = card
    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(1, 0)
    tc.Parent = track
    local ts = Instance.new("UIStroke")
    ts.Color = ink
    ts.Thickness = 2
    ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    ts.Parent = track

    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Position = UDim2.fromOffset(2, 2)
    fill.Size = UDim2.new(0.06, -4, 1, -4)
    fill.BackgroundColor3 = accent
    fill.BorderSizePixel = 0
    fill.ZIndex = 7
    fill.Parent = track
    local fc = Instance.new("UICorner")
    fc.CornerRadius = UDim.new(1, 0)
    fc.Parent = fill

    local stepLabel = Instance.new("TextLabel")
    stepLabel.Name = "Step"
    stepLabel.Position = UDim2.fromOffset(18, 128)
    stepLabel.Size = UDim2.new(1, -36, 0, 18)
    stepLabel.BackgroundTransparency = 1
    stepLabel.Text = "1/4  Ambil payload"
    stepLabel.Font = Enum.Font.GothamBold
    stepLabel.TextSize = 11
    stepLabel.TextColor3 = dimC
    stepLabel.TextXAlignment = Enum.TextXAlignment.Left
    stepLabel.ZIndex = 6
    stepLabel.Parent = card

    local hint = Instance.new("TextLabel")
    hint.Name = "Hint"
    hint.Position = UDim2.fromOffset(18, 156)
    hint.Size = UDim2.new(1, -36, 0, 18)
    hint.BackgroundTransparency = 1
    hint.Text = "F5 buka/tutup panel kartun  -  panel bisa digeser"
    hint.Font = Enum.Font.GothamBold
    hint.TextSize = 11
    hint.TextColor3 = dimC
    hint.TextXAlignment = Enum.TextXAlignment.Left
    hint.ZIndex = 6
    hint.Parent = card

    local ttOk, TweenService = pcall(function()
        return game:GetService("TweenService")
    end)

    Loading.gui = sg
    Loading.fill = fill
    Loading.status = status
    Loading.sub = sub
    Loading.dots = stepLabel
    Loading.pct = pct
    Loading.dotsBase = status.Text

    function Loading.set(frac, text, stepText)
        if Loading.closing or not Loading.gui or not Loading.gui.Parent then
            return
        end
        frac = math.clamp(tonumber(frac) or 0, 0, 1)
        if text then
            Loading.dotsBase = tostring(text)
            Loading.status.Text = Loading.dotsBase
        end
        if stepText then
            stepLabel.Text = stepText
        end
        if pct and pct.Parent then
            pct.Text = tostring(math.floor(frac * 100 + 0.5)) .. "%"
        end
        if Loading.fill and Loading.fill.Parent then
            local goal = UDim2.new(frac, -4, 1, -4)
            if ttOk and TweenService and frac > 0.02 then
                local ok = pcall(function()
                    TweenService:Create(Loading.fill, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                        Size = goal,
                    }):Play()
                end)
                if not ok then
                    Loading.fill.Size = goal
                end
            else
                Loading.fill.Size = goal
            end
        end
    end

    function Loading.close()
        Loading.closing = true
        if Loading.gui then
            pcall(function()
                Loading.gui:Destroy()
            end)
            Loading.gui = nil
        end
    end

    -- titik-titik berjalan di status label
    task.spawn(function()
        local n = 0
        while not Loading.closing and Loading.gui and Loading.gui.Parent do
            task.wait(0.32)
            if Loading.closing or not Loading.gui or not Loading.gui.Parent then
                break
            end
            n = (n % 3) + 1
            if Loading.status and Loading.status.Parent then
                Loading.status.Text = Loading.dotsBase .. string.rep(".", n)
            end
        end
    end)

    return true
end

local guiOk, guiRes = pcall(buildLoading)
if not guiOk or not guiRes then
    if not guiOk then
        warn("WISHUB loader: loading screen dilewati (" .. tostring(guiRes) .. ")")
    end
    Loading.set = function() end
    Loading.close = function() end
end

local waited = 0
local function sleep(seconds)
    local dt = tonumber(seconds) or 0.05
    if type(task) == "table" and type(task.wait) == "function" then
        local ok, elapsed = pcall(task.wait, dt)
        if ok and type(elapsed) == "number" and elapsed > 0 then
            dt = elapsed
        end
    end
    waited = waited + dt
    return dt
end

local function closeLoader()
    Loading.close()
end

Loading.set(0.08, "Mengambil payload dari GitHub", "1/4  Ambil payload")

-- ============================================================
-- FETCH + DECODE + DECRYPT
-- ============================================================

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
    Loading.set(0.08, "Gagal mengambil payload", "1/4  Ambil payload")
    warn("WISHUB loader: payload " .. entry.file .. " tidak bisa diambil (HTTP + readfile gagal)")
    closeLoader()
    return false, "fetch"
end

-- Header format: WISHUB2|<key>|<salt8hex>|<nonce16hex>|<len>|<tag8hex>\n<base64>
local header, b64 = string.match(body, "^%s*([^\r\n]+)\r?\n(.*)$")
if not header then
    warn("WISHUB loader: format payload " .. entry.file .. " tidak dikenal")
    closeLoader()
    return false, "format"
end
local hp = {}
for part in string.gmatch(header, "([^|]+)") do
    hp[#hp + 1] = part
end
local hKey, saltHex, nonceHex, lenHex, tagHex = hp[1], hp[2], hp[3], hp[4], hp[5]
if #hp ~= 6 or hKey ~= "WISHUB2" or hp[2] ~= entry.key then
    warn("WISHUB loader: header payload " .. entry.file .. " tidak cocok untuk map ini")
    closeLoader()
    return false, "header"
end
hKey, saltHex, nonceHex, lenHex, tagHex = hp[2], hp[3], hp[4], hp[5], hp[6]
if not saltHex or not nonceHex or not lenHex or not tagHex
    or not string.match(saltHex, "^%x+$") or #saltHex ~= 8
    or not string.match(nonceHex, "^%x+$") or #nonceHex ~= 16
    or not string.match(lenHex, "^%d+$")
    or not string.match(tagHex, "^%x+$") or #tagHex ~= 8 then
    warn("WISHUB loader: header payload " .. entry.file .. " tidak cocok untuk map ini")
    closeLoader()
    return false, "header"
end

Loading.set(0.42, "Mendekripsi payload (XTEA-CTR)", "2/4  Dekripsi XTEA-CTR")

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64MAP = {}
for i = 1, #B64 do
    B64MAP[string.byte(B64, i)] = i - 1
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
        local a = B64MAP[string.byte(c1)] or 0
        local b = B64MAP[string.byte(c2)] or 0
        local c = B64MAP[string.byte(c3)] or 0
        local d = B64MAP[string.byte(c4)] or 0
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

local function deriveKey(mapKey, place, salt)
    local h = 2166136261
    for _, b in ipairs(MASTER) do
        h = fnvByte(h, b)
    end
    h = fnvString(h, mapKey .. "|" .. tostring(place) .. "|" .. salt)
    local kw = {}
    for i = 1, 4 do
        h = mul32(bxor(h, band(DELTA * i, MASK)), 16777619)
        h = bxor(h, rshift(h, 15))
        kw[i] = band(h, MASK)
    end
    return kw
end

local function mx(x)
    return add32(bxor(lshift(x, 4), rshift(x, 5)), x)
end

local function xteaEncryptBlock(v0, v1, k)
    local sum = 0
    for _ = 1, ROUNDS do
        v0 = bxor(add32(v0, mx(v1)), add32(sum, k[band(sum, 3) + 1]))
        sum = add32(sum, DELTA)
        v1 = bxor(add32(v1, mx(v0)), add32(sum, k[band(rshift(sum, 11), 3) + 1]))
    end
    return v0, v1
end

local function xteaDecryptBlock(v0, v1, k)
    local sum = band(DELTA * ROUNDS, MASK)
    for _ = 1, ROUNDS do
        v1 = sub32(v1, bxor(mx(v0), add32(sum, k[band(rshift(sum, 11), 3) + 1])))
        sum = sub32(sum, DELTA)
        v0 = sub32(v0, bxor(mx(v1), add32(sum, k[band(sum, 3) + 1])))
    end
    return v0, v1
end

local function hexToU32(hex)
    return tonumber(hex, 16) % 4294967296
end

local function xteaCtr(raw, key, nlo, nhi)
    local out = {}
    local total = #raw
    local blocks = math.ceil(total / 8)
    local pos = 1
    for i = 0, blocks - 1 do
        local s = nlo + i
        local lo = band(s, MASK)
        local hi = band(nhi + math.floor(s / 4294967296), MASK)
        local c0, c1 = xteaEncryptBlock(lo, hi, key)
        local ks = {
            band(c0, 0xFF), band(rshift(c0, 8), 0xFF), band(rshift(c0, 16), 0xFF), band(rshift(c0, 24), 0xFF),
            band(c1, 0xFF), band(rshift(c1, 8), 0xFF), band(rshift(c1, 16), 0xFF), band(rshift(c1, 24), 0xFF),
        }
        for j = 0, 7 do
            if pos > total then
                break
            end
            out[pos] = string.char(bxor(string.byte(raw, pos), ks[j + 1]))
            pos = pos + 1
        end
    end
    return table.concat(out)
end

local function plainTag(mapKey, place, salt, plain)
    local h = 2166136261
    h = fnvString(h, mapKey .. "|" .. tostring(place) .. "|" .. salt .. "|")
    for i = 1, #plain do
        h = fnvByte(h, string.byte(plain, i))
    end
    return h
end

local cipher = b64decode(b64)
local expectedLen = tonumber(lenHex) or -1
if #cipher ~= expectedLen or expectedLen <= 1024 then
    warn("WISHUB loader: payload " .. entry.file .. " rusak (panjang " .. tostring(#cipher) .. " != " .. tostring(expectedLen) .. ")")
    closeLoader()
    return false, "payload"
end

local key = deriveKey(entry.key, placeId, saltHex)
local src = xteaCtr(cipher, key, hexToU32(string.sub(nonceHex, 1, 8)), hexToU32(string.sub(nonceHex, 9, 16)))

Loading.set(0.68, "Memverifikasi integritas data", "3/4  Verifikasi tag")

local tag = plainTag(entry.key, placeId, saltHex, src)
if string.format("%08x", tag) ~= string.lower(tagHex) or #src ~= expectedLen then
    warn("WISHUB loader: tag payload " .. entry.file .. " tidak cocok - data diubah atau kunci salah")
    closeLoader()
    return false, "integrity"
end

-- ============================================================
-- COMPILE + RUN
-- ============================================================

if type(loadstring) ~= "function" then
    warn("WISHUB loader: loadstring tidak tersedia di executor ini")
    closeLoader()
    return false, "noloadstring"
end

Loading.set(0.86, "Menyiapkan panel " .. entry.name, "4/4  Siap dijalankan")

-- Tampilkan loading minimal MIN_SHOW detik supaya tidak sekelip.
while waited < MIN_SHOW - 0.18 do
    sleep(0.05)
end
Loading.set(1.0, "Siap! Membuka panel", "4/4  Siap dijalankan")
sleep(0.12)

local swept2 = Shield.sweep()
if swept2 > 0 then
    warn("WISHUB anti-dex: " .. tostring(swept2) .. " GUI Dex dihapus sebelum panel jalan")
end

closeLoader()

local srcLen = #src
local chunk, err = loadstring(src, "WISHUB:" .. entry.key)
src = nil
cipher = nil
if not chunk then
    warn("WISHUB loader: compile error (" .. entry.name .. "): " .. tostring(err))
    return false, "compile"
end

ENV.__WishubLoaderActive = true
ENV.__WishubLoaderToken = TOKEN
local ok, runErr = pcall(chunk)
ENV.__WishubLoaderActive = nil
if not ok then
    warn("WISHUB loader: runtime error (" .. entry.name .. "): " .. tostring(runErr))
    return false, "runtime"
end

-- ============================================================
-- WATCHDOG ANTI-DEX (latar, 1 dtk)
-- ============================================================

ENV.__WishubShieldStop = false
if type(task) == "table" and type(task.spawn) == "function" then
    task.spawn(function()
        local removedTotal = 0
        while ENV.__WishubShieldStop ~= true and ENV.__WishubLoaderToken == TOKEN do
            task.wait(1)
            if ENV.__WishubShieldStop == true or ENV.__WishubLoaderToken ~= TOKEN then
                break
            end
            local okSweep, n = pcall(Shield.sweep)
            if okSweep and type(n) == "number" and n > 0 then
                removedTotal = removedTotal + n
                warn("WISHUB anti-dex: " .. tostring(n) .. " GUI Dex dihapus (total " .. tostring(removedTotal) .. ")")
            end
        end
    end)
end

ENV.__WishubShield = {
    stop = function()
        ENV.__WishubShieldStop = true
    end,
    sweep = function()
        return Shield.sweep()
    end,
}

print(string.format("WISHUB loader: %s dimuat via %s (%d byte sumber, tag %s)", entry.name, tostring(via), srcLen, string.lower(tagHex)))
return true, entry.key
