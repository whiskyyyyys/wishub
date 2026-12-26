--!nocheck
--[[
    WISHUB  //  loader multi-map v2 (anti-dex + loading screen fullscreen Map Detect)
    Jalankan di executor:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/loader.lua?t=" .. os.time()))()

    Alur:
      1. Loader baca game.PlaceId. Map tak dikenal: warning, tanpa HTTP, tanpa eksekusi.
      2. Shield anti-dex: cek hook Dex pada loadstring/getgenv/HttpGet, sweep GUI Dex
         di CoreGui/PlayerGui, lalu watchdog 1 detik selama sesi (stop: getgenv().__WishubShield.stop()).
      3. Loading screen fullscreen gaya WISHUB Map Detect: langsung menyebut map yang
         terdeteksi, emblem/icon map, progress + persen; tampil minimal 3.6 detik.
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
local MIN_SHOW = 3.6

local MASTER = { 26,106,40,143,253,230,80,147,138,175,33,201,79,23,25,212,113,200,25,36,155,99,191,199 }

local MAPS = {
    [133943904733338] = { key = "bunker",  file = "bunker.enc",  name = "THE BUNKER",        gui = "BunkerVisualConsoleUI" },
    [17577256698]     = { key = "hutan",   file = "hutan.enc",   name = "HUTAN [Voice Chat]", gui = "HutanCheatUI" },
    [99290418339234]  = { key = "kampung", file = "kampung.enc", name = "KAMPUNG NELAYAN",   gui = "KampungNelayanPanelUI" },
    [112171352246014] = { key = "cidro",   file = "cidro.enc",   name = "CIDRO JANJI",       gui = "CidroTrollPanelUI" },
}

local THEME = {
    bunker  = { accent = {255, 200, 61},  index = "01", glyph = "B", tag = "FIELD CONSOLE" },
    hutan   = { accent = {61, 220, 151},  index = "02", glyph = "H", tag = "VOICE CHAT" },
    kampung = { accent = {92, 190, 255},  index = "03", glyph = "K", tag = "SURVIVAL & REMOTE" },
    cidro   = { accent = {255, 159, 67},  index = "04", glyph = "C", tag = "DONASI & TROLL" },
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
-- LOADING SCREEN  //  WISHUB MAP DETECT (fullscreen, gaya sendiri)
-- ============================================================

local Loading = {
    gui = nil, fill = nil, status = nil, stepLabel = nil, pct = nil, halo = nil, closing = false,
    set = function() end,
    close = function() end,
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
    local accentSoft = Color3.fromRGB(
        math.floor(T.accent[1] + (255 - T.accent[1]) * 0.4),
        math.floor(T.accent[2] + (255 - T.accent[2]) * 0.4),
        math.floor(T.accent[3] + (255 - T.accent[3]) * 0.4)
    )
    local bgTop = Color3.fromRGB(18, 23, 42)
    local bgBottom = Color3.fromRGB(6, 8, 15)
    local textMain = Color3.fromRGB(244, 246, 252)
    local textDim = Color3.fromRGB(139, 148, 179)
    local tile = Color3.fromRGB(15, 20, 38)
    local red = Color3.fromRGB(255, 98, 112)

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

    local function new(class, props, par)
        local o = Instance.new(class)
        for k, v in pairs(props or {}) do
            o[k] = v
        end
        if par then
            o.Parent = par
        end
        return o
    end

    local function round(obj, radius)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, radius)
        c.Parent = obj
        return c
    end

    local backdrop = new("Frame", {
        Name = "Backdrop",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = bgTop,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, sg)
    new("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new(bgTop, bgBottom),
    }, backdrop)

    local glowA = new("Frame", {
        Name = "GlowA",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.16, 0, 0.04, 0),
        Size = UDim2.fromOffset(640, 640),
        BackgroundColor3 = accent,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, backdrop)
    local gac = Instance.new("UICorner")
    gac.CornerRadius = UDim.new(1, 0)
    gac.Parent = glowA
    local glowB = new("Frame", {
        Name = "GlowB",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.9, 0, 1.04, 0),
        Size = UDim2.fromOffset(540, 540),
        BackgroundColor3 = accent,
        BackgroundTransparency = 0.94,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, backdrop)
    local gbc = Instance.new("UICorner")
    gbc.CornerRadius = UDim.new(1, 0)
    gbc.Parent = glowB
    local vignette = new("Frame", {
        Name = "Vignette",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.58,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, backdrop)
    new("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.55),
            NumberSequenceKeypoint.new(0.45, 1),
            NumberSequenceKeypoint.new(1, 0.35),
        }),
    }, vignette)

    -- brand kiri atas
    local brandWrap = new("Frame", {
        Name = "Brand",
        Position = UDim2.fromOffset(28, 22),
        Size = UDim2.fromOffset(340, 30),
        BackgroundTransparency = 1,
        ZIndex = 6,
    }, sg)
    local brandDot = new("Frame", {
        Position = UDim2.fromOffset(0, 9),
        Size = UDim2.fromOffset(10, 10),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, brandWrap)
    round(brandDot, 3)
    local brandName = new("TextLabel", {
        Position = UDim2.fromOffset(18, 0),
        Size = UDim2.fromOffset(96, 30),
        BackgroundTransparency = 1,
        Text = "WISHUB",
        Font = Enum.Font.FredokaOne,
        TextSize = 18,
        TextColor3 = textMain,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 6,
    }, brandWrap)
    brandName.TextYAlignment = Enum.TextYAlignment.Center
    local brandSub = new("TextLabel", {
        Position = UDim2.fromOffset(104, 1),
        Size = UDim2.fromOffset(220, 28),
        BackgroundTransparency = 1,
        Text = "AUTO-DETECT LOADER",
        Font = Enum.Font.GothamBold,
        TextSize = 9,
        TextColor3 = textDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 6,
    }, brandWrap)
    brandSub.TextYAlignment = Enum.TextYAlignment.Center

    -- stack tengah
    local root = new("Frame", {
        Name = "Center",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 4),
        Size = UDim2.fromOffset(560, 430),
        BackgroundTransparency = 1,
        ZIndex = 4,
    }, sg)

    local halo = new("Frame", {
        Name = "Halo",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 80),
        Size = UDim2.fromOffset(156, 156),
        BackgroundColor3 = accent,
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, root)
    local hc = Instance.new("UICorner")
    hc.CornerRadius = UDim.new(1, 0)
    hc.Parent = halo

    local ring = new("Frame", {
        Name = "MapEmblem",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 80),
        Size = UDim2.fromOffset(124, 124),
        BackgroundColor3 = tile,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, root)
    round(ring, 34)
    local ringStroke = new("UIStroke", {
        Color = accent,
        Thickness = 2.2,
        Transparency = 0.1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, ring)
    new("UIGradient", {
        Rotation = 55,
        Color = ColorSequence.new(Color3.fromRGB(27, 35, 64), tile),
    }, ring)

    local glyph = new("TextLabel", {
        Name = "Glyph",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = T.glyph,
        Font = Enum.Font.FredokaOne,
        TextSize = 64,
        TextColor3 = accent,
        ZIndex = 6,
    }, ring)
    glyph.TextYAlignment = Enum.TextYAlignment.Center

    local cornerDot = new("Frame", {
        Name = "LiveDot",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1, -6, 0, 6),
        Size = UDim2.fromOffset(18, 18),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        ZIndex = 7,
    }, ring)
    round(cornerDot, 9)
    new("UIStroke", {
        Color = bgBottom,
        Thickness = 3,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, cornerDot)

    local chip = new("Frame", {
        Name = "DetectedChip",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 158),
        Size = UDim2.fromOffset(184, 26),
        BackgroundColor3 = accent,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, root)
    round(chip, 13)
    new("UIStroke", {
        Color = accent,
        Thickness = 1,
        Transparency = 0.45,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, chip)
    local chipText = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "MAP TERDETEKSI  ·  " .. tostring(T.index or "MAP"),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = accent,
        ZIndex = 6,
    }, chip)
    chipText.TextYAlignment = Enum.TextYAlignment.Center

    new("TextLabel", {
        Name = "MapName",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 194),
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundTransparency = 1,
        Text = entry.name,
        Font = Enum.Font.FredokaOne,
        TextSize = 40,
        TextColor3 = textMain,
        ZIndex = 5,
    }, root)

    new("TextLabel", {
        Name = "MapMeta",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 248),
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = tostring(T.tag or "MAP") .. "   ·   PlaceId " .. tostring(placeId),
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = textDim,
        ZIndex = 5,
    }, root)

    local status = new("TextLabel", {
        Name = "Status",
        Position = UDim2.fromOffset(0, 298),
        Size = UDim2.new(1, -84, 0, 22),
        BackgroundTransparency = 1,
        Text = "Map terdeteksi: " .. entry.name,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextColor3 = textMain,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
    }, root)
    status.TextTruncate = Enum.TextTruncate.AtEnd

    local pct = new("TextLabel", {
        Name = "Percent",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 296),
        Size = UDim2.fromOffset(76, 24),
        BackgroundTransparency = 1,
        Text = "0%",
        Font = Enum.Font.FredokaOne,
        TextSize = 17,
        TextColor3 = accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 5,
    }, root)
    pct.TextYAlignment = Enum.TextYAlignment.Center

    local track = new("Frame", {
        Name = "Track",
        Position = UDim2.fromOffset(0, 332),
        Size = UDim2.new(1, 0, 0, 8),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, root)
    round(track, 4)

    local fill = new("Frame", {
        Name = "Fill",
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(0.006, 0, 1, 0),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, track)
    round(fill, 4)
    new("UIGradient", {
        Rotation = 0,
        Color = ColorSequence.new(accentSoft, accent),
    }, fill)

    local stepLabel = new("TextLabel", {
        Name = "Step",
        Position = UDim2.fromOffset(0, 350),
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = "0 / 4  ·  Map dikenali",
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = textDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
    }, root)

    local hint = new("TextLabel", {
        Name = "Hint",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 394),
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = "Tunggu sebentar — panel muncul otomatis setelah loading selesai",
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = textDim,
        ZIndex = 5,
    }, root)

    local ttOk, TweenService = pcall(function()
        return game:GetService("TweenService")
    end)
    if not ttOk then
        TweenService = nil
    end

    Loading.gui = sg
    Loading.fill = fill
    Loading.status = status
    Loading.stepLabel = stepLabel
    Loading.pct = pct
    Loading.halo = halo
    Loading.cornerDot = cornerDot
    Loading.dotsBase = status.Text
    Loading.dotsOn = true

    function Loading.set(frac, text, stepText, isError)
        if Loading.closing or not Loading.gui or not Loading.gui.Parent then
            return
        end
        local goal = frac
        if goal ~= nil then
            goal = math.clamp(tonumber(goal) or 0, 0, 1)
        end
        if text ~= nil then
            Loading.dotsBase = tostring(text)
            Loading.status.Text = Loading.dotsBase
        end
        if stepText ~= nil then
            stepLabel.Text = tostring(stepText)
        end
        if isError then
            Loading.dotsOn = false
            status.TextColor3 = red
            pct.TextColor3 = red
            fill.BackgroundColor3 = red
            ringStroke.Color = red
            cornerDot.BackgroundColor3 = red
        elseif isError == false then
            Loading.dotsOn = true
            status.TextColor3 = textMain
            pct.TextColor3 = accent
            fill.BackgroundColor3 = accent
            ringStroke.Color = accent
            cornerDot.BackgroundColor3 = accent
        end
        if goal == nil then
            return
        end
        if pct and pct.Parent then
            if isError then
                pct.Text = "X"
            else
                pct.Text = tostring(math.floor(goal * 100 + 0.5)) .. "%"
            end
        end
        if fill and fill.Parent then
            local goalSize = UDim2.new(math.max(goal, 0.006), 0, 1, 0)
            local tweened = false
            if ttOk and TweenService and not isError then
                tweened = pcall(function()
                    TweenService:Create(fill, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                        Size = goalSize,
                    }):Play()
                end)
            end
            if not tweened then
                fill.Size = goalSize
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

    -- animasi latar: titik status, halo bernapas, lampu indikator berkedip
    task.spawn(function()
        local n = 0
        local t = 0
        while not Loading.closing and Loading.gui and Loading.gui.Parent do
            task.wait(0.35)
            if Loading.closing or not Loading.gui or not Loading.gui.Parent then
                break
            end
            t = t + 1
            n = (n % 3) + 1
            if Loading.dotsOn and Loading.status and Loading.status.Parent then
                Loading.status.Text = Loading.dotsBase .. string.rep(".", n)
            end
            if ttOk and TweenService then
                if halo and halo.Parent then
                    local big = (t % 2) == 0
                    pcall(function()
                        TweenService:Create(halo, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                            Size = big and UDim2.fromOffset(180, 180) or UDim2.fromOffset(150, 150),
                            BackgroundTransparency = big and 0.82 or 0.9,
                        }):Play()
                    end)
                end
                if cornerDot and cornerDot.Parent then
                    pcall(function()
                        TweenService:Create(cornerDot, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                            BackgroundTransparency = ((t % 2) == 0) and 0 or 0.55,
                        }):Play()
                    end)
                end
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

local function failLoading(text, stepText)
    pcall(Loading.set, 0, text, stepText or "Dibatalkan", true)
    sleep(0.7)
    closeLoader()
end

-- Pembukaan: map langsung disebut supaya pemain tahu map apa yang terdeteksi.
Loading.set(0.06, "Map terdeteksi: " .. entry.name, "0 / 4  ·  Map dikenali")
sleep(0.75)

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

Loading.set(0.2, "Mengambil payload " .. entry.file, "1 / 4  ?  Ambil payload")
sleep(0.25)

local body, via = fetchRemote()
if not body then
    body, via = fetchLocal()
end
if not body then
    warn("WISHUB loader: payload " .. entry.file .. " tidak bisa diambil (HTTP + readfile gagal)")
    failLoading("Gagal mengambil payload " .. entry.file, "1 / 4  ?  Ambil payload gagal")
    return false, "fetch"
end

-- Header format: WISHUB2|<key>|<salt8hex>|<nonce16hex>|<len>|<tag8hex>\n<base64>
local header, b64 = string.match(body, "^%s*([^\r\n]+)\r?\n(.*)$")
if not header then
    warn("WISHUB loader: format payload " .. entry.file .. " tidak dikenal")
    failLoading("Format payload tidak dikenal", "1 / 4  ?  Format salah")
    return false, "format"
end
local hp = {}
for part in string.gmatch(header, "([^|]+)") do
    hp[#hp + 1] = part
end
local hKey, saltHex, nonceHex, lenHex, tagHex = hp[1], hp[2], hp[3], hp[4], hp[5]
if #hp ~= 6 or hKey ~= "WISHUB2" or hp[2] ~= entry.key then
    warn("WISHUB loader: header payload " .. entry.file .. " tidak cocok untuk map ini")
    failLoading("Payload bukan untuk map ini", "1 / 4  ?  Header tidak cocok")
    return false, "header"
end
hKey, saltHex, nonceHex, lenHex, tagHex = hp[2], hp[3], hp[4], hp[5], hp[6]
if not saltHex or not nonceHex or not lenHex or not tagHex
    or not string.match(saltHex, "^%x+$") or #saltHex ~= 8
    or not string.match(nonceHex, "^%x+$") or #nonceHex ~= 16
    or not string.match(lenHex, "^%d+$")
    or not string.match(tagHex, "^%x+$") or #tagHex ~= 8 then
    warn("WISHUB loader: header payload " .. entry.file .. " tidak cocok untuk map ini")
    failLoading("Header payload tidak valid", "1 / 4  ?  Header tidak cocok")
    return false, "header"
end

Loading.set(0.44, "Payload diterima (" .. tostring(#body) .. " byte) ? dekripsi XTEA-CTR", "2 / 4  ?  Dekripsi XTEA-CTR")
sleep(0.3)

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
    failLoading("Panjang payload tidak cocok", "2 / 4  ?  Data rusak")
    return false, "payload"
end

local key = deriveKey(entry.key, placeId, saltHex)
local src = xteaCtr(cipher, key, hexToU32(string.sub(nonceHex, 1, 8)), hexToU32(string.sub(nonceHex, 9, 16)))

Loading.set(0.68, "Dekripsi selesai ? cek tag integritas", "3 / 4  ?  Verifikasi tag")
sleep(0.35)

local tag = plainTag(entry.key, placeId, saltHex, src)
if string.format("%08x", tag) ~= string.lower(tagHex) or #src ~= expectedLen then
    warn("WISHUB loader: tag payload " .. entry.file .. " tidak cocok - data diubah atau kunci salah")
    failLoading("Tag tidak cocok ? payload ditolak", "3 / 4  ?  Verifikasi gagal")
    return false, "integrity"
end

Loading.set(0.86, "Tag cocok (" .. string.lower(tagHex) .. ") ? menyiapkan panel", "4 / 4  ?  Menyiapkan panel")
sleep(0.3)

-- ============================================================
-- COMPILE + RUN
-- ============================================================

if type(loadstring) ~= "function" then
    warn("WISHUB loader: loadstring tidak tersedia di executor ini")
    failLoading("loadstring tidak tersedia di executor ini", "4 / 4  ?  Gagal")
    return false, "noloadstring"
end

-- Tampilkan loading minimal MIN_SHOW detik; progress merayap 86% -> 99%.
local crawlStart = waited
while waited < MIN_SHOW do
    local span = math.max(0.1, MIN_SHOW - crawlStart)
    local a = math.clamp((waited - crawlStart) / span, 0, 1)
    Loading.set(0.86 + 0.13 * a, nil, nil)
    sleep(0.04)
end
Loading.set(1.0, "Siap ? membuka panel " .. entry.name, "4 / 4  ?  Selesai")
sleep(0.38)

local swept2 = Shield.sweep()
if swept2 > 0 then
    warn("WISHUB anti-dex: " .. tostring(swept2) .. " GUI Dex dihapus sebelum panel jalan")
end

local srcLen = #src
local chunk, err = loadstring(src, "WISHUB:" .. entry.key)
src = nil
cipher = nil
if not chunk then
    warn("WISHUB loader: compile error (" .. entry.name .. "): " .. tostring(err))
    failLoading("Compile error ? panel gagal dimuat", "4 / 4  ?  Compile gagal")
    return false, "compile"
end

closeLoader()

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
