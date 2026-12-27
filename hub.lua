--!nocheck
--[[
    WISHUB HUB v1.1.0
    Sidebar hub gelap untuk WISHUB: Home, Cheats, Commands, Music, Settings,
    plus panel mengambang VC BYPASSER (Bypass V1 / Bypass V2).

    Pakai di executor:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/hub.lua?t=" .. os.time()))()

    Alur:
      - Hub membaca game.PlaceId lalu menandai map yang sedang aktif di antara 4 map WISHUB.
      - Tombol "Muat cheat" memanggil loader.lua resmi dari repo yang sama; loader tetap
        auto-detect lewat PlaceId (map tak dikenal tidak memuat apa pun).
      - Cheat yang terikat ke map lain ditampilkan terkunci; PlaceId-nya bisa disalin.
      - Hotkey buka/tutup (default K), pill kecil saat diminimize, semua bisa diatur di Settings.
      - Konfigurasi (tema, animasi, hotkey, volume) disimpan ke wishub_hub.cfg bila executor
        menyediakan writefile/readfile.

    Semua kode dan teks di file ini asli WISHUB.
]]

local RAW_BASE = "https://raw.githubusercontent.com/whiskyyyyys/wishub/main/"
local HUB_VERSION = "1.1.0"
local CONFIG_FILE = "wishub_hub.cfg"
local ENV = (type(getgenv) == "function" and getgenv()) or _G
local TOKEN = tostring(tick and tick() or os.time()) .. "_" .. tostring(math.random(100000, 999999))

if type(ENV.__WishubHubCleanup) == "function" then
	pcall(ENV.__WishubHubCleanup)
end

-- ============================================================
-- DATA: MAP, TEMA, DEFAULT
-- ============================================================

local MAPS = {
	{
		key = "bunker",
		place = 133943904733338,
		name = "THE BUNKER",
		file = "bunker.enc",
		gui = "BunkerVisualConsoleUI",
		cleanup = "__BunkerVisualCleanup",
		accent = { 255, 200, 61 },
		glyph = "B",
		index = "01",
		tag = "FIELD CONSOLE",
		desc = "Dance, warna tool, bola salju, sosial, billiard, kartu/UNO, dan info.",
	},
	{
		key = "hutan",
		place = 17577256698,
		name = "HUTAN [Voice Chat]",
		file = "hutan.enc",
		gui = "HutanCheatUI",
		cleanup = "__HutanCheatCleanup",
		accent = { 61, 220, 151 },
		glyph = "H",
		index = "02",
		tag = "VOICE CHAT",
		desc = "ESP, speed, fly, noclip, teleport, troll, mic, dan VC bypass.",
	},
	{
		key = "kampung",
		place = 99290418339234,
		name = "KAMPUNG NELAYAN",
		file = "kampung.enc",
		gui = "KampungNelayanPanelUI",
		cleanup = "__KampungNelayanCleanup",
		accent = { 92, 190, 255 },
		glyph = "K",
		index = "03",
		tag = "SURVIVAL & REMOTE",
		desc = "Survival, farm, gerak, remote, dan info untuk Kampung Nelayan.",
	},
	{
		key = "cidro",
		place = 112171352246014,
		name = "CIDRO JANJI",
		file = "cidro.enc",
		gui = "CidroTrollPanelUI",
		cleanup = "__CidroTrollCleanup",
		accent = { 255, 159, 67 },
		glyph = "C",
		index = "04",
		tag = "DONASI & TROLL",
		desc = "Donasi, carry, visual, tools, remote, dan AFK untuk Cidro Janji.",
	},
}

local MAP_BY_KEY = {}
local MAP_BY_PLACE = {}
for _, m in ipairs(MAPS) do
	MAP_BY_KEY[m.key] = m
	MAP_BY_PLACE[m.place] = m
end

local THEMES = {
	biru = { label = "Biru", rgb = { 110, 168, 255 } },
	ungu = { label = "Ungu", rgb = { 167, 139, 250 } },
	hijau = { label = "Hijau", rgb = { 61, 220, 151 } },
	emas = { label = "Emas", rgb = { 255, 200, 61 } },
	merah = { label = "Merah", rgb = { 255, 110, 120 } },
}
local THEME_ORDER = { "biru", "ungu", "hijau", "emas", "merah" }

local HOTKEYS = { "K", "F2", "F4", "RightControl" }
local HOTKEY_SET = {}
for _, k in ipairs(HOTKEYS) do
	HOTKEY_SET[k] = true
end

local DEFAULT_CFG = { theme = "biru", anim = true, hotkey = "K", volume = 0.5 }

local C = {
	bg0 = Color3.fromRGB(8, 10, 18),
	bg1 = Color3.fromRGB(16, 19, 33),
	panel = Color3.fromRGB(19, 22, 38),
	panel2 = Color3.fromRGB(25, 29, 50),
	white = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(244, 246, 252),
	dim = Color3.fromRGB(142, 152, 184),
	mute = Color3.fromRGB(98, 107, 136),
	green = Color3.fromRGB(61, 220, 151),
	red = Color3.fromRGB(255, 98, 112),
	amber = Color3.fromRGB(255, 200, 61),
	ink = Color3.fromRGB(10, 12, 22),
}

local DAYS = { "Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu" }
local MONTHS = { "Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des" }

local NAV = {
	{ id = "home", index = "01", title = "Home", desc = "Ringkasan map, status panel, dan aksi cepat." },
	{ id = "cheats", index = "02", title = "Cheats", desc = "Pilih cheat untuk map yang sedang dimainkan." },
	{ id = "commands", index = "03", title = "Commands", desc = "Jalankan perintah cepat lewat command bar." },
	{ id = "music", index = "04", title = "Music", desc = "Music player sederhana lewat instance Sound." },
	{ id = "settings", index = "05", title = "Settings", desc = "Tema, hotkey, dan konfigurasi hub." },
}
local NAV_BY_ID = {}
for _, n in ipairs(NAV) do
	NAV_BY_ID[n.id] = n
end

-- ============================================================
-- SERVICE + HELPER UMUM
-- ============================================================

local function service(name)
	local ok, s = pcall(function()
		return game:GetService(name)
	end)
	if ok then
		return s
	end
	return nil
end

local Players = service("Players")
local UserInputService = service("UserInputService")
local TweenService = service("TweenService")
local SoundService = service("SoundService")
local Workspace = service("Workspace")
local LocalPlayer = Players and Players.LocalPlayer or nil

local function clamp(v, lo, hi)
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

local function rgb(t, a)
	if a then
		local r = t[1] + (255 - t[1]) * 0.35
		local g = t[2] + (255 - t[2]) * 0.35
		local b = t[3] + (255 - t[3]) * 0.35
		return Color3.fromRGB(math.floor(r), math.floor(g), math.floor(b))
	end
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function mapAccent(m)
	if m and m.accent then
		return Color3.fromRGB(m.accent[1], m.accent[2], m.accent[3])
	end
	return C.dim
end

local cfg =
	{ theme = DEFAULT_CFG.theme, anim = DEFAULT_CFG.anim, hotkey = DEFAULT_CFG.hotkey, volume = DEFAULT_CFG.volume }

local function loadConfig()
	if type(readfile) ~= "function" then
		return
	end
	local ok, data = pcall(readfile, CONFIG_FILE)
	if not ok or type(data) ~= "string" then
		return
	end
	for line in string.gmatch(data, "[^\r\n]+") do
		local k, v = string.match(line, "^%s*([%w_]+)%s*=%s*(.-)%s*$")
		if k and v then
			if k == "theme" and THEMES[v] then
				cfg.theme = v
			elseif k == "anim" then
				if v == "1" or v == "true" then
					cfg.anim = true
				elseif v == "0" or v == "false" then
					cfg.anim = false
				end
			elseif k == "hotkey" and HOTKEY_SET[v] then
				cfg.hotkey = v
			elseif k == "volume" then
				local num = tonumber(v)
				if num then
					cfg.volume = clamp(num, 0, 1)
				end
			end
		end
	end
end

local function saveConfig()
	if type(writefile) ~= "function" then
		return false
	end
	local data = table.concat({
		"theme=" .. tostring(cfg.theme),
		"anim=" .. (cfg.anim and "1" or "0"),
		"hotkey=" .. tostring(cfg.hotkey),
		"volume=" .. string.format("%.2f", cfg.volume),
	}, "\n")
	return pcall(writefile, CONFIG_FILE, data)
end

loadConfig()

local accent = rgb(THEMES[cfg.theme].rgb)
local themeHooks = {}
local function onTheme(fn)
	themeHooks[#themeHooks + 1] = fn
end

local function applyTheme(key)
	if not THEMES[key] then
		return false
	end
	cfg.theme = key
	accent = rgb(THEMES[key].rgb)
	for _, fn in ipairs(themeHooks) do
		pcall(fn, accent, THEMES[key])
	end
	saveConfig()
	return true
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(obj, radius)
	return new(
		"UICorner",
		{ CornerRadius = UDim.new(type(radius) == "number" and 0 or 1, type(radius) == "number" and radius or 0) },
		obj
	)
end

local function stroke(obj, color, thickness, transparency)
	return new("UIStroke", {
		Color = color or C.white,
		Thickness = thickness or 1,
		Transparency = transparency or 0.85,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
end

local function label(parent, props)
	local o = Instance.new("TextLabel")
	o.BackgroundTransparency = 1
	o.BorderSizePixel = 0
	o.Font = Enum.Font.Gotham
	o.TextColor3 = C.text
	o.TextSize = 12
	o.TextXAlignment = Enum.TextXAlignment.Left
	o.TextYAlignment = Enum.TextYAlignment.Center
	o.Text = ""
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function button(parent, props)
	local o = Instance.new("TextButton")
	o.AutoButtonColor = false
	o.BorderSizePixel = 0
	o.BackgroundColor3 = C.white
	o.BackgroundTransparency = 0.93
	o.Font = Enum.Font.GothamBold
	o.TextSize = 11
	o.TextColor3 = C.text
	o.Text = ""
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function stylePrimary(btn)
	btn.BackgroundColor3 = accent
	btn.BackgroundTransparency = 0
	btn.TextColor3 = C.ink
	corner(btn, 10)
	onTheme(function(a)
		btn.BackgroundColor3 = a
	end)
	btn.MouseEnter:Connect(function()
		btn.BackgroundTransparency = 0.1
	end)
	btn.MouseLeave:Connect(function()
		btn.BackgroundTransparency = 0
	end)
	return btn
end

local function styleGhost(btn)
	btn.BackgroundColor3 = C.white
	btn.BackgroundTransparency = 0.93
	btn.TextColor3 = C.text
	corner(btn, 10)
	stroke(btn, C.white, 1, 0.87)
	btn.MouseEnter:Connect(function()
		btn.BackgroundTransparency = 0.87
	end)
	btn.MouseLeave:Connect(function()
		btn.BackgroundTransparency = 0.93
	end)
	return btn
end

local function styleDanger(btn)
	btn.BackgroundColor3 = C.red
	btn.BackgroundTransparency = 0.91
	btn.TextColor3 = C.red
	corner(btn, 10)
	stroke(btn, C.red, 1, 0.65)
	btn.MouseEnter:Connect(function()
		btn.BackgroundTransparency = 0.84
	end)
	btn.MouseLeave:Connect(function()
		btn.BackgroundTransparency = 0.91
	end)
	return btn
end

local function styleDisabled(btn)
	btn.BackgroundColor3 = C.white
	btn.BackgroundTransparency = 0.965
	btn.TextColor3 = C.mute
	corner(btn, 10)
	stroke(btn, C.white, 1, 0.93)
	return btn
end

local function styleChip(btn)
	btn.BackgroundColor3 = C.white
	btn.BackgroundTransparency = 0.93
	btn.TextColor3 = C.dim
	btn.TextSize = 10
	corner(btn, 8)
	stroke(btn, C.white, 1, 0.88)
	btn.MouseEnter:Connect(function()
		btn.BackgroundTransparency = 0.87
	end)
	btn.MouseLeave:Connect(function()
		btn.BackgroundTransparency = 0.93
	end)
	return btn
end

local function setText(obj, text)
	text = tostring(text or "")
	if obj.Text ~= text then
		obj.Text = text
	end
end

local function focus(box)
	if type(box.CaptureFocus) == "function" then
		pcall(box.CaptureFocus, box)
	end
end

-- ============================================================
-- STATE
-- ============================================================

local alive = true
local hubGui = nil
local window = nil
local pill = nil
local toast = nil
local toastBar = nil
local toastLabel = nil
local toastSeq = 0
local currentPage = "home"
local selectedKey = nil
local miniMode = false
local pages = {}
local navBtns = {}
local refresh
local switchPage
local notify
local appendLog
local runCommand
local loadCheat
local unloadCheat
local toggleHub
local buildPill
local restyleNav
local buildVCPanel
local toggleVCPanel
local vcTick
local vcDestroy
local vcExecute
local vcSetMuted
local vcSelectVersion
local uisConns = {}
local function trackConn(conn)
	uisConns[#uisConns + 1] = conn
	return conn
end
local syncTopbar
local syncHome
local syncCheats
local syncSidebar
local syncSettings
local syncMusic

local function mapForPlace(place)
	return MAP_BY_PLACE[tonumber(place) or place]
end

local function currentMap()
	return mapForPlace(game and game.PlaceId)
end

local function panelActive(m)
	if not m then
		return false
	end
	if type(ENV[m.cleanup]) == "function" then
		return true
	end
	if m.key == "hutan" and type(ENV.__HutanCheat) == "table" and type(ENV.__HutanCheat.unload) == "function" then
		return true
	end
	return false
end

local function shortName(m)
	if not m then
		return "Tidak didukung"
	end
	return m.name
end

local function timeNow()
	local ok, t = pcall(os.date, "*t")
	if ok and type(t) == "table" then
		return t
	end
	return nil
end

-- ============================================================
-- ROOT GUI + TOAST
-- ============================================================

local function resolveParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			return hui
		end
	end
	if LocalPlayer then
		local ok, pg = pcall(function()
			return LocalPlayer:WaitForChild("PlayerGui", 5)
		end)
		if ok and pg then
			return pg
		end
	end
	return nil
end

local function buildToast()
	toast = new("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
		Size = UDim2.fromOffset(430, 42),
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 60,
	}, hubGui)
	corner(toast, 14)
	stroke(toast, C.white, 1, 0.84)
	toastBar = new("Frame", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(4, 22),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 61,
	}, toast)
	corner(toastBar, 2)
	toastLabel = label(toast, {
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -36, 0, 42),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		ZIndex = 61,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	onTheme(function(a)
		if toastLabel.TextColor3 ~= C.green and toastLabel.TextColor3 ~= C.red then
			toastBar.BackgroundColor3 = a
		end
	end)
end

notify = function(text, kind)
	if not alive or not toast or not toast.Parent then
		return
	end
	toastSeq = toastSeq + 1
	local seq = toastSeq
	local color = accent
	if kind == "ok" then
		color = C.green
	elseif kind == "err" then
		color = C.red
	elseif kind == "warn" then
		color = C.amber
	end
	toastBar.BackgroundColor3 = color
	toastLabel.TextColor3 = (kind == "ok" and C.green) or (kind == "err" and C.red) or C.text
	toastLabel.Text = tostring(text or "")
	toast.Visible = true
	toast.BackgroundTransparency = 0.03
	if type(task) == "table" and type(task.delay) == "function" then
		task.delay(2.6, function()
			if alive and toastSeq == seq and toast and toast.Parent then
				toast.Visible = false
			end
		end)
	end
end

-- ============================================================
-- WINDOW SHELL: sidebar, topbar, content host
-- ============================================================

local function makeDraggable(frame, handle)
	if not UserInputService then
		return
	end
	local dragging = false
	local dragStart = nil
	local startPos = nil
	local function isPress(input)
		local t = input and input.UserInputType
		return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
	end
	local function isMove(input)
		local t = input and input.UserInputType
		return t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch
	end
	handle.InputBegan:Connect(function(input)
		if isPress(input) and input.Position then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			if type(input.Changed) == "table" or type(input.Changed) == "userdata" then
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end
	end)
	trackConn(UserInputService.InputChanged:Connect(function(input)
		if dragging and isMove(input) and input.Position and dragStart and startPos then
			local dx = input.Position.X - dragStart.X
			local dy = input.Position.Y - dragStart.Y
			frame.Position =
				UDim2.new(startPos.X.Scale, startPos.X.Offset + dx, startPos.Y.Scale, startPos.Y.Offset + dy)
		end
	end))
end

local function buildShell(parentGui)
	hubGui = new("ScreenGui", {
		Name = "WishubHubUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 9999990,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	hubGui.Parent = parentGui

	window = new("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(1000, 600),
		BackgroundColor3 = C.bg1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = true,
		ZIndex = 1,
	}, hubGui)
	corner(window, 22)
	stroke(window, C.white, 1, 0.86)
	new("UIGradient", {
		Rotation = 125,
		Color = ColorSequence.new(Color3.fromRGB(21, 24, 42), Color3.fromRGB(9, 11, 20)),
	}, window)

	local scale = new("UIScale", { Scale = 1 }, window)
	local function updateScale()
		local vp = nil
		local cam = Workspace and Workspace.CurrentCamera
		if cam then
			vp = cam.ViewportSize
		end
		if vp and vp.X and vp.Y and vp.X > 0 and vp.Y > 0 then
			scale.Scale = clamp(math.min(vp.X / 1040, vp.Y / 650), 0.45, 1)
		end
	end
	pcall(updateScale)

	local blobA = new("Frame", {
		Name = "GlowA",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.14, 0, 0.3, 0),
		Size = UDim2.fromOffset(300, 300),
		BackgroundColor3 = accent,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, window)
	corner(blobA, 999)
	local blobB = new("Frame", {
		Name = "GlowB",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.85, 0, 0.76, 0),
		Size = UDim2.fromOffset(260, 260),
		BackgroundColor3 = accent,
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, window)
	corner(blobB, 999)
	onTheme(function(a)
		blobA.BackgroundColor3 = a
		blobB.BackgroundColor3 = a
	end)

	-- Sidebar
	local sidebar = new("Frame", {
		Name = "Sidebar",
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.fromOffset(192, 572),
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, window)
	corner(sidebar, 16)
	stroke(sidebar, C.white, 1, 0.9)

	local brandTile = new("Frame", {
		Name = "BrandTile",
		Position = UDim2.fromOffset(16, 18),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 3,
	}, sidebar)
	corner(brandTile, 11)
	new("UIGradient", {
		Rotation = 45,
		Color = ColorSequence.new(accent, rgb(THEMES[cfg.theme].rgb, true)),
	}, brandTile)
	onTheme(function(a, t)
		brandTile.BackgroundColor3 = a
		local g = brandTile:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = ColorSequence.new(a, rgb(t.rgb, true))
		end
	end)
	label(brandTile, {
		Size = UDim2.fromScale(1, 1),
		Text = "W",
		Font = Enum.Font.FredokaOne,
		TextSize = 20,
		TextColor3 = C.ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	})
	label(sidebar, {
		Position = UDim2.fromOffset(58, 15),
		Size = UDim2.fromOffset(124, 24),
		Text = "WISHUB",
		Font = Enum.Font.FredokaOne,
		TextSize = 21,
		ZIndex = 3,
	})
	label(sidebar, {
		Position = UDim2.fromOffset(58, 38),
		Size = UDim2.fromOffset(124, 14),
		Text = "HUB  v" .. HUB_VERSION,
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	new("Frame", {
		Position = UDim2.fromOffset(14, 68),
		Size = UDim2.fromOffset(164, 1),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, sidebar)
	label(sidebar, {
		Position = UDim2.fromOffset(18, 78),
		Size = UDim2.fromOffset(100, 12),
		Text = "MENU",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = C.mute,
		ZIndex = 3,
	})

	for i, item in ipairs(NAV) do
		local y = 96 + (i - 1) * 48
		local bg = button(sidebar, {
			Position = UDim2.fromOffset(12, y),
			Size = UDim2.fromOffset(168, 42),
			Text = "",
			BackgroundTransparency = 1,
			ZIndex = 3,
		})
		corner(bg, 12)
		local st = stroke(bg, accent, 1, 1)
		local bar = new("Frame", {
			Position = UDim2.fromOffset(0, 12),
			Size = UDim2.fromOffset(3, 18),
			BackgroundColor3 = accent,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 4,
		}, bg)
		corner(bar, 2)
		local idx = label(bg, {
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.fromOffset(22, 42),
			Text = item.index,
			Font = Enum.Font.GothamBold,
			TextSize = 9,
			TextColor3 = C.mute,
			ZIndex = 4,
		})
		local title = label(bg, {
			Position = UDim2.fromOffset(42, 0),
			Size = UDim2.fromOffset(112, 42),
			Text = item.title,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = C.dim,
			ZIndex = 4,
		})
		navBtns[item.id] = { bg = bg, stroke = st, bar = bar, idx = idx, title = title }
		bg.MouseButton1Click:Connect(function()
			switchPage(item.id)
		end)
		-- hover/leave di bawah; klik memanggil switchPage yang memakai restyleNav
		bg.MouseEnter:Connect(function()
			if currentPage ~= item.id then
				bg.BackgroundColor3 = C.white
				bg.BackgroundTransparency = 0.94
			end
		end)
		bg.MouseLeave:Connect(function()
			if currentPage ~= item.id then
				bg.BackgroundTransparency = 1
			end
		end)
	end

	restyleNav = function()
		for nid, item in pairs(navBtns) do
			if nid == currentPage then
				item.bg.BackgroundColor3 = accent
				item.bg.BackgroundTransparency = 0.86
				item.stroke.Color = accent
				item.stroke.Transparency = 0.55
				item.bar.BackgroundColor3 = accent
				item.bar.Visible = true
				item.idx.TextColor3 = accent
				item.title.TextColor3 = C.text
			else
				item.bg.BackgroundTransparency = 1
				item.stroke.Transparency = 1
				item.bar.Visible = false
				item.idx.TextColor3 = C.mute
				item.title.TextColor3 = C.dim
			end
		end
	end
	onTheme(function()
		if restyleNav then
			restyleNav()
		end
	end)

	-- Sidebar mini map card
	local mini = new("Frame", {
		Name = "MiniMap",
		Position = UDim2.fromOffset(10, 446),
		Size = UDim2.fromOffset(172, 70),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, sidebar)
	corner(mini, 12)
	stroke(mini, C.white, 1, 0.9)
	local miniDot = new("Frame", {
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, mini)
	corner(miniDot, 4)
	label(mini, {
		Position = UDim2.fromOffset(26, 8),
		Size = UDim2.fromOffset(136, 14),
		Text = "MAP AKTIF",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = C.dim,
		ZIndex = 4,
	})
	local miniName = label(mini, {
		Position = UDim2.fromOffset(12, 24),
		Size = UDim2.fromOffset(150, 22),
		Text = "—",
		Font = Enum.Font.FredokaOne,
		TextSize = 15,
		ZIndex = 4,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local miniPlace = label(mini, {
		Position = UDim2.fromOffset(12, 46),
		Size = UDim2.fromOffset(150, 14),
		Text = "",
		TextSize = 9,
		TextColor3 = C.dim,
		ZIndex = 4,
	})
	label(sidebar, {
		Position = UDim2.fromOffset(10, 526),
		Size = UDim2.fromOffset(172, 14),
		Text = "Hotkey buka/tutup bisa diubah",
		TextSize = 9,
		TextColor3 = C.mute,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	})
	label(sidebar, {
		Position = UDim2.fromOffset(10, 541),
		Size = UDim2.fromOffset(172, 14),
		Text = "Drag header untuk menggeser",
		TextSize = 9,
		TextColor3 = C.mute,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	})

	-- Topbar
	local topbar = new("Frame", {
		Name = "Topbar",
		Position = UDim2.fromOffset(220, 14),
		Size = UDim2.fromOffset(766, 48),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, window)
	local headerTitle = label(topbar, {
		Position = UDim2.fromOffset(0, -2),
		Size = UDim2.fromOffset(420, 30),
		Text = "Home",
		Font = Enum.Font.FredokaOne,
		TextSize = 24,
		ZIndex = 3,
	})
	local headerSub = label(topbar, {
		Position = UDim2.fromOffset(0, 27),
		Size = UDim2.fromOffset(520, 16),
		Text = "",
		TextSize = 11,
		TextColor3 = C.dim,
		ZIndex = 3,
	})

	local chip = new("Frame", {
		Name = "MapChip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -48, 0, 9),
		Size = UDim2.fromOffset(150, 30),
		BackgroundColor3 = accent,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, topbar)
	corner(chip, 15)
	local chipStroke = stroke(chip, accent, 1, 0.55)
	local chipDot = new("Frame", {
		Position = UDim2.fromOffset(11, 11),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, chip)
	corner(chipDot, 4)
	local chipText = label(chip, {
		Position = UDim2.fromOffset(25, 0),
		Size = UDim2.new(1, -33, 0, 30),
		Text = "MAP",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = accent,
		ZIndex = 4,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	onTheme(function(a)
		chip.BackgroundColor3 = a
		chipStroke.Color = a
		chipDot.BackgroundColor3 = a
		chipText.TextColor3 = a
	end)

	local minBtn = button(topbar, {
		Name = "Minimize",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 9),
		Size = UDim2.fromOffset(38, 30),
		Text = "—",
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		ZIndex = 3,
	})
	styleGhost(minBtn)

	local content = new("Frame", {
		Name = "Content",
		Position = UDim2.fromOffset(220, 72),
		Size = UDim2.fromOffset(766, 514),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, window)

	-- Drag by topbar + sidebar brand area
	local dragZone = new("Frame", {
		Name = "DragZone",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(470, 44),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 2,
	}, topbar)
	makeDraggable(window, dragZone)
	makeDraggable(window, sidebar:FindFirstChild("BrandTile") or sidebar)

	-- Pill (mode minimize)
	local builtPill = buildPill(hubGui)

	syncTopbar = function()
		local cur = currentMap()
		setText(chipText, shortName(cur))
		setText(miniName, shortName(cur))
		setText(miniPlace, "PlaceId " .. tostring(game.PlaceId))
		if cur then
			miniDot.BackgroundColor3 = mapAccent(cur)
			miniDot.Visible = true
		else
			miniDot.BackgroundColor3 = C.red
		end
	end

	return {
		sidebar = sidebar,
		topbar = topbar,
		content = content,
		headerTitle = headerTitle,
		headerSub = headerSub,
		minBtn = minBtn,
		pill = builtPill,
	}
end
-- ============================================================
-- PAGE: HOME
-- ============================================================

local function makeCard(parent, x, y, w, h, opts)
	opts = opts or {}
	local card = new("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = opts.color or C.panel,
		BackgroundTransparency = opts.trans or 0.2,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, parent)
	corner(card, opts.radius or 16)
	stroke(card, opts.strokeColor or C.white, 1, opts.strokeTrans or 0.9)
	return card
end

local function makeStat(parent, x, y, title)
	local card = makeCard(parent, x, y, 231, 72, { radius = 14 })
	label(card, {
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.fromOffset(203, 14),
		Text = title,
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	local value = label(card, {
		Position = UDim2.fromOffset(14, 26),
		Size = UDim2.fromOffset(203, 34),
		Text = "—",
		Font = Enum.Font.FredokaOne,
		TextSize = 19,
		ZIndex = 3,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	return card, value
end

syncHome = function()
	local cur = currentMap()
	local active = panelActive(cur)
	local display = "Player"
	if LocalPlayer then
		if type(LocalPlayer.DisplayName) == "string" and #LocalPlayer.DisplayName > 0 then
			display = LocalPlayer.DisplayName
		elseif type(LocalPlayer.Name) == "string" and #LocalPlayer.Name > 0 then
			display = LocalPlayer.Name
		end
	end
	setText(homeTitle, "Halo, " .. display)
	local t = timeNow()
	if t then
		setText(homeClock, string.format("%02d:%02d", t.hour or 0, t.min or 0))
		setText(homeDate, string.format("%s, %d %s", DAYS[t.wday or 1] or "-", t.day or 1, MONTHS[t.month or 1] or "-"))
	end
	if cur then
		setText(homeSub, "Map aktif: " .. cur.name .. " — cheat siap dimuat dari hub ini.")
	else
		setText(homeSub, "Map ini belum didukung loader WISHUB.")
	end
	setText(statMapVal, shortName(cur))
	setText(statPanelVal, active and "AKTIF" or "OFF")
	statPanelVal.TextColor3 = active and C.green or C.text
	local shieldOn = type(ENV.__WishubShield) == "table" and type(ENV.__WishubShield.stop) == "function"
	setText(statShieldVal, shieldOn and "AKTIF" or "OFF")
	statShieldVal.TextColor3 = shieldOn and C.green or C.dim

	if cur then
		local ma = mapAccent(cur)
		homeEmblem.BackgroundColor3 = ma
		homeEmblem.BackgroundTransparency = 0.86
		homeEmblemStroke.Color = ma
		homeEmblemStroke.Transparency = 0.35
		setText(homeGlyph, cur.glyph)
		homeGlyph.TextColor3 = ma
		setText(homeMapName, cur.name)
		setText(homeMapTag, cur.tag .. "  ·  " .. cur.index)
		homeMapTag.TextColor3 = ma
		setText(homeMapPlace, "PlaceId " .. tostring(cur.place))
		setText(homeMapDesc, cur.desc)
		homeBadge.BackgroundColor3 = ma
		homeBadge.BackgroundTransparency = 0.86
		homeBadgeStroke.Color = ma
		setText(homeBadgeText, "MAP INI")
		homeBadgeText.TextColor3 = ma
	else
		homeEmblem.BackgroundColor3 = C.white
		homeEmblem.BackgroundTransparency = 0.93
		homeEmblemStroke.Color = C.white
		homeEmblemStroke.Transparency = 0.85
		setText(homeGlyph, "?")
		homeGlyph.TextColor3 = C.dim
		setText(homeMapName, "Tidak didukung")
		setText(homeMapTag, "MAP TIDAK DIKENAL")
		homeMapTag.TextColor3 = C.red
		setText(homeMapPlace, "PlaceId " .. tostring(game.PlaceId))
		setText(
			homeMapDesc,
			"Loader WISHUB hanya mengenal map yang PlaceId-nya terdaftar. Pindah ke map yang didukung lalu buka hub ini lagi."
		)
		homeBadge.BackgroundColor3 = C.red
		homeBadge.BackgroundTransparency = 0.86
		homeBadgeStroke.Color = C.red
		setText(homeBadgeText, "TIDAK DIDUKUNG")
		homeBadgeText.TextColor3 = C.red
	end
	setText(homePrimary, active and "Unload panel" or (cur and "Muat cheat" or "Tidak didukung"))
end

local function buildHome()
	local page = new("Frame", { Name = "PageHome", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, content)
	pages.home = page

	local greet = makeCard(page, 0, 0, 474, 92)
	homeTitle = label(greet, {
		Position = UDim2.fromOffset(18, 14),
		Size = UDim2.fromOffset(322, 34),
		Text = "Halo, Player",
		Font = Enum.Font.FredokaOne,
		TextSize = 24,
		ZIndex = 3,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	homeSub = label(greet, {
		Position = UDim2.fromOffset(18, 50),
		Size = UDim2.fromOffset(322, 18),
		Text = "",
		TextSize = 11,
		TextColor3 = C.dim,
		ZIndex = 3,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	homeClock = label(greet, {
		Position = UDim2.fromOffset(344, 12),
		Size = UDim2.fromOffset(112, 36),
		Text = "--:--",
		Font = Enum.Font.FredokaOne,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	})
	homeDate = label(greet, {
		Position = UDim2.fromOffset(334, 50),
		Size = UDim2.fromOffset(122, 18),
		Text = "",
		TextSize = 10,
		TextColor3 = C.dim,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	})
	onTheme(function(a)
		homeClock.TextColor3 = a
	end)

	local _, mapVal = makeStat(page, 0, 102, "MAP TERDETEKSI")
	statMapVal = mapVal
	local _, panelVal = makeStat(page, 243, 102, "PANEL AKTIF")
	statPanelVal = panelVal
	local _, shieldVal = makeStat(page, 0, 184, "SHIELD ANTI-DEX")
	statShieldVal = shieldVal
	local _, accentVal = makeStat(page, 243, 184, "AKSEN HUB")
	statAccentVal = accentVal
	onTheme(function(_, t)
		setText(statAccentVal, t.label)
		statAccentVal.TextColor3 = accent
	end)

	local mapCard = makeCard(page, 0, 266, 474, 248)
	homeEmblem = new("Frame", {
		Position = UDim2.fromOffset(18, 18),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, mapCard)
	corner(homeEmblem, 18)
	homeEmblemStroke = stroke(homeEmblem, C.white, 1.5, 0.6)
	homeGlyph = label(homeEmblem, {
		Size = UDim2.fromScale(1, 1),
		Text = "?",
		Font = Enum.Font.FredokaOne,
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	})
	homeMapName = label(mapCard, {
		Position = UDim2.fromOffset(96, 16),
		Size = UDim2.fromOffset(290, 30),
		Text = "—",
		Font = Enum.Font.FredokaOne,
		TextSize = 22,
		ZIndex = 3,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	homeMapTag = label(mapCard, {
		Position = UDim2.fromOffset(96, 47),
		Size = UDim2.fromOffset(290, 14),
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		ZIndex = 3,
	})
	homeMapPlace = label(mapCard, {
		Position = UDim2.fromOffset(96, 62),
		Size = UDim2.fromOffset(290, 14),
		Text = "",
		TextSize = 9.5,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	homeMapDesc = label(mapCard, {
		Position = UDim2.fromOffset(18, 112),
		Size = UDim2.fromOffset(438, 44),
		Text = "",
		TextSize = 11.5,
		TextColor3 = C.dim,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	})

	homeBadge = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 18),
		Size = UDim2.fromOffset(96, 22),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, mapCard)
	corner(homeBadge, 11)
	homeBadgeStroke = stroke(homeBadge, C.white, 1, 0.6)
	homeBadgeText = label(homeBadge, {
		Size = UDim2.fromScale(1, 1),
		Text = "MAP INI",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	})

	homePrimary = button(
		mapCard,
		{ Position = UDim2.fromOffset(18, 188), Size = UDim2.fromOffset(210, 38), Text = "Muat cheat", ZIndex = 3 }
	)
	stylePrimary(homePrimary)
	homePrimary.MouseButton1Click:Connect(function()
		local cur = currentMap()
		if not cur then
			notify("Map ini belum didukung loader WISHUB.", "err")
			appendLog("err", "Map PlaceId " .. tostring(game.PlaceId) .. " tidak ada di daftar map.")
			return
		end
		if panelActive(cur) then
			unloadCheat(cur.key)
		else
			loadCheat(cur.key)
		end
	end)
	local copyPlace = button(
		mapCard,
		{ Position = UDim2.fromOffset(240, 188), Size = UDim2.fromOffset(216, 38), Text = "Salin PlaceId", ZIndex = 3 }
	)
	styleGhost(copyPlace)
	copyPlace.MouseButton1Click:Connect(function()
		local text = tostring(game.PlaceId)
		if type(setclipboard) == "function" then
			pcall(setclipboard, text)
			notify("PlaceId disalin: " .. text, "ok")
			appendLog("info", "PlaceId " .. text .. " disalin ke clipboard.")
		else
			notify("setclipboard tidak tersedia di executor ini.", "warn")
		end
	end)

	-- Right column: quick actions
	local quick = makeCard(page, 486, 0, 280, 236)
	label(quick, {
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.fromOffset(200, 22),
		Text = "Aksi cepat",
		Font = Enum.Font.FredokaOne,
		TextSize = 16,
		ZIndex = 3,
	})
	label(quick, {
		Position = UDim2.fromOffset(16, 36),
		Size = UDim2.fromOffset(248, 14),
		Text = "Aksi cepat hub dan VC Bypasser",
		TextSize = 9.5,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	local q1 = button(quick, {
		Position = UDim2.fromOffset(16, 54),
		Size = UDim2.fromOffset(248, 32),
		Text = "Muat cheat map ini",
		ZIndex = 3,
	})
	stylePrimary(q1)
	q1.MouseButton1Click:Connect(function()
		local cur = currentMap()
		if cur then
			loadCheat(cur.key)
		else
			notify("Map ini belum didukung loader WISHUB.", "err")
		end
	end)
	local q2 = button(quick, {
		Position = UDim2.fromOffset(16, 90),
		Size = UDim2.fromOffset(248, 32),
		Text = "Unload panel aktif",
		ZIndex = 3,
	})
	styleGhost(q2)
	q2.MouseButton1Click:Connect(function()
		local cur = currentMap()
		if cur then
			unloadCheat(cur.key)
		else
			notify("Tidak ada map WISHUB di game ini.", "warn")
		end
	end)
	local q3 = button(quick, {
		Name = "QuickVC",
		Position = UDim2.fromOffset(16, 126),
		Size = UDim2.fromOffset(248, 32),
		Text = "VC Bypasser",
		ZIndex = 3,
	})
	styleGhost(q3)
	q3.MouseButton1Click:Connect(function()
		if toggleVCPanel then
			toggleVCPanel()
		end
	end)
	local q4 = button(
		quick,
		{ Position = UDim2.fromOffset(16, 162), Size = UDim2.fromOffset(248, 32), Text = "Buka Commands", ZIndex = 3 }
	)
	styleGhost(q4)
	q4.MouseButton1Click:Connect(function()
		switchPage("commands")
	end)
	local q5 = button(
		quick,
		{ Position = UDim2.fromOffset(16, 198), Size = UDim2.fromOffset(248, 30), Text = "Refresh status", ZIndex = 3 }
	)
	local q5s = styleChip(q5)
	q5s.Font = Enum.Font.GothamBold
	q5.MouseButton1Click:Connect(function()
		refresh()
		notify("Status diperbarui.", "info")
	end)

	-- Right column: info hub
	local info = makeCard(page, 486, 248, 280, 266)
	label(info, {
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.fromOffset(200, 22),
		Text = "Info hub",
		Font = Enum.Font.FredokaOne,
		TextSize = 16,
		ZIndex = 3,
	})
	local rows = {
		{ "Versi", "v" .. HUB_VERSION },
		{ "Loader", "loader.lua (auto-detect)" },
		{ "Hotkey", cfg.hotkey },
		{ "Tema", THEMES[cfg.theme].label },
		{ "Payload", "XTEA-CTR + tag FNV-1a" },
	}
	local infoHotkeyVal = nil
	local infoThemeVal = nil
	for i, row in ipairs(rows) do
		local y = 48 + (i - 1) * 30
		label(info, {
			Position = UDim2.fromOffset(16, y),
			Size = UDim2.fromOffset(84, 24),
			Text = row[1],
			TextSize = 10.5,
			TextColor3 = C.dim,
			ZIndex = 3,
		})
		local v = label(info, {
			Position = UDim2.fromOffset(104, y),
			Size = UDim2.fromOffset(160, 24),
			Text = row[2],
			Font = Enum.Font.GothamBold,
			TextSize = 10.5,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if row[1] == "Hotkey" then
			infoHotkeyVal = v
		elseif row[1] == "Tema" then
			infoThemeVal = v
		end
	end
	new("Frame", {
		Position = UDim2.fromOffset(16, 202),
		Size = UDim2.fromOffset(248, 1),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, info)
	label(info, {
		Position = UDim2.fromOffset(16, 212),
		Size = UDim2.fromOffset(248, 40),
		Text = "Status dibaca ulang tiap 1 detik. Panel yang dimuat manual lewat loader juga ikut terdeteksi.",
		TextSize = 10,
		TextColor3 = C.dim,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	})
	onTheme(function(a, t)
		if infoThemeVal then
			setText(infoThemeVal, t.label)
			infoThemeVal.TextColor3 = a
		end
	end)
	homeInfoHotkeyVal = infoHotkeyVal
	homeInfoThemeVal = infoThemeVal
end

-- ============================================================
-- PAGE: CHEATS
-- ============================================================

cheatCards = {}

syncCheats = function()
	local cur = currentMap()
	for _, m in ipairs(MAPS) do
		local card = cheatCards[m.key]
		if card then
			local isCur = cur ~= nil and cur.key == m.key
			local active = isCur and panelActive(m)
			if isCur then
				setText(card.state, active and "DIMUAT" or "MAP INI")
				card.state.TextColor3 = active and C.green or mapAccent(m)
				card.stateBg.BackgroundColor3 = active and C.green or mapAccent(m)
				card.stateStroke.Color = active and C.green or mapAccent(m)
				setText(card.primary, active and "Unload panel" or "Muat cheat")
			else
				setText(card.state, "TERKUNCI")
				card.state.TextColor3 = C.mute
				card.stateBg.BackgroundColor3 = C.white
				card.stateBg.BackgroundTransparency = 0.92
				card.stateStroke.Color = C.white
				setText(card.primary, "Terkunci  ·  PlaceId lain")
			end
		end
	end
	local sel = selectedKey and MAP_BY_KEY[selectedKey] or cur or MAPS[1]
	if sel then
		selectedKey = sel.key
		local ma = mapAccent(sel)
		setText(detailTitle, sel.index .. "  ·  " .. sel.name)
		detailTitle.TextColor3 = ma
		local isCur = cur ~= nil and cur.key == sel.key
		local active = isCur and panelActive(sel)
		local tail = ""
		if isCur then
			tail = active and "Panel sedang aktif. Tekan Unload panel untuk membersihkan GUI dan loop-nya."
				or "Map ini cocok. Tekan Muat cheat pada kartu untuk memanggil loader."
		else
			tail = "Cheat ini hanya untuk map "
				.. sel.name
				.. " (PlaceId "
				.. tostring(sel.place)
				.. "). Loader WISHUB menolak map lain."
		end
		setText(detailText, sel.desc .. "  " .. tail)
	end
	for k, card in pairs(cheatCards) do
		local selHere = (k == selectedKey)
		if selHere then
			card.stroke.Color = mapAccent(card.map)
			card.stroke.Transparency = 0.25
		else
			card.stroke.Color = C.white
			card.stroke.Transparency = 0.9
		end
	end
end

local function selectCheat(key)
	if MAP_BY_KEY[key] then
		selectedKey = key
		pcall(syncCheats)
	end
end

local function buildCheats()
	local page =
		new("Frame", { Name = "PageCheats", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, content)
	pages.cheats = page

	local hint = makeCard(page, 0, 0, 766, 42, { radius = 13, trans = 0.35 })
	local hintDot = new("Frame", {
		Position = UDim2.fromOffset(14, 17),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, hint)
	corner(hintDot, 4)
	onTheme(function(a)
		hintDot.BackgroundColor3 = a
	end)
	local hintText = label(hint, {
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -44, 0, 42),
		Text = "Loader auto-detect lewat game.PlaceId — cheat hanya bisa dimuat untuk map yang sedang aktif.",
		TextSize = 11,
		TextColor3 = C.dim,
		ZIndex = 3,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	cheatHint = hintText

	for i, m in ipairs(MAPS) do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local x = col * 389
		local y = 56 + row * 184
		local ma = mapAccent(m)
		local card = makeCard(page, x, y, 377, 172, { radius = 16 })
		local st = card:FindFirstChildOfClass("UIStroke")
		local click = button(card, {
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.fromOffset(377, 172),
			BackgroundTransparency = 1,
			ZIndex = 3,
		})
		click.MouseButton1Click:Connect(function()
			selectCheat(m.key)
		end)

		local emblem = new("Frame", {
			Position = UDim2.fromOffset(14, 14),
			Size = UDim2.fromOffset(44, 44),
			BackgroundColor3 = ma,
			BackgroundTransparency = 0.86,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, card)
		corner(emblem, 13)
		stroke(emblem, ma, 1.2, 0.4)
		label(emblem, {
			Size = UDim2.fromScale(1, 1),
			Text = m.glyph,
			Font = Enum.Font.FredokaOne,
			TextSize = 22,
			TextColor3 = ma,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 5,
		})
		label(card, {
			Position = UDim2.fromOffset(70, 11),
			Size = UDim2.fromOffset(200, 24),
			Text = m.name,
			Font = Enum.Font.FredokaOne,
			TextSize = 17,
			ZIndex = 4,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		label(card, {
			Position = UDim2.fromOffset(70, 34),
			Size = UDim2.fromOffset(200, 12),
			Text = m.tag .. "  ·  " .. m.index,
			Font = Enum.Font.GothamBold,
			TextSize = 8.5,
			TextColor3 = ma,
			ZIndex = 4,
		})
		label(card, {
			Position = UDim2.fromOffset(70, 47),
			Size = UDim2.fromOffset(200, 12),
			Text = "PlaceId " .. tostring(m.place),
			TextSize = 9,
			TextColor3 = C.dim,
			ZIndex = 4,
		})

		local stateBg = new("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, 14),
			Size = UDim2.fromOffset(92, 22),
			BackgroundColor3 = C.white,
			BackgroundTransparency = 0.92,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, card)
		corner(stateBg, 11)
		local stateStroke = stroke(stateBg, C.white, 1, 0.85)
		local state = label(stateBg, {
			Size = UDim2.fromScale(1, 1),
			Text = "TERKUNCI",
			Font = Enum.Font.GothamBold,
			TextSize = 8.5,
			TextColor3 = C.mute,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 5,
		})

		label(card, {
			Position = UDim2.fromOffset(14, 70),
			Size = UDim2.fromOffset(349, 36),
			Text = m.desc,
			TextSize = 10.5,
			TextColor3 = C.dim,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 4,
		})

		local isCur = currentMap() ~= nil and currentMap().key == m.key
		local primary = button(
			card,
			{ Position = UDim2.fromOffset(14, 124), Size = UDim2.fromOffset(200, 34), Text = "Muat cheat", ZIndex = 5 }
		)
		local secondary = button(card, {
			Position = UDim2.fromOffset(224, 124),
			Size = UDim2.fromOffset(139, 34),
			Text = isCur and "Muat ulang" or "Salin PlaceId",
			ZIndex = 5,
		})
		if isCur then
			stylePrimary(primary)
			styleGhost(secondary)
			primary.MouseButton1Click:Connect(function()
				if panelActive(m) then
					unloadCheat(m.key)
				else
					loadCheat(m.key)
				end
			end)
			secondary.MouseButton1Click:Connect(function()
				loadCheat(m.key, true)
			end)
		else
			styleDisabled(primary)
			styleGhost(secondary)
			primary.MouseButton1Click:Connect(function()
				selectCheat(m.key)
				notify("Cheat " .. m.name .. " terkunci: hanya untuk PlaceId " .. tostring(m.place) .. ".", "warn")
				appendLog("warn", "Cheat " .. m.name .. " terkunci: hanya untuk PlaceId " .. tostring(m.place) .. ".")
			end)
			secondary.MouseButton1Click:Connect(function()
				if type(setclipboard) == "function" then
					pcall(setclipboard, tostring(m.place))
					notify("PlaceId " .. m.name .. " disalin: " .. tostring(m.place), "ok")
					appendLog("info", "PlaceId " .. m.name .. " disalin: " .. tostring(m.place) .. ".")
				else
					notify("setclipboard tidak tersedia di executor ini.", "warn")
				end
			end)
		end

		cheatCards[m.key] = {
			map = m,
			card = card,
			stroke = st,
			stateBg = stateBg,
			stateStroke = stateStroke,
			state = state,
			primary = primary,
			secondary = secondary,
		}
	end

	local detail = makeCard(page, 0, 424, 766, 90, { radius = 16, trans = 0.3 })
	local bar = new("Frame", {
		Position = UDim2.fromOffset(12, 14),
		Size = UDim2.fromOffset(4, 62),
		BorderSizePixel = 0,
		BackgroundColor3 = accent,
		ZIndex = 3,
	}, detail)
	corner(bar, 2)
	onTheme(function(a)
		bar.BackgroundColor3 = a
	end)
	detailTitle = label(detail, {
		Position = UDim2.fromOffset(28, 12),
		Size = UDim2.fromOffset(600, 20),
		Text = "",
		Font = Enum.Font.FredokaOne,
		TextSize = 15,
		ZIndex = 3,
	})
	detailText = label(detail, {
		Position = UDim2.fromOffset(28, 36),
		Size = UDim2.fromOffset(722, 44),
		Text = "",
		TextSize = 10.5,
		TextColor3 = C.dim,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	})
end

-- ============================================================
-- PILL (mode minimize)
-- ============================================================

buildPill = function(parentGui)
	local p = new("Frame", {
		Name = "Pill",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(196, 42),
		BackgroundColor3 = Color3.fromRGB(14, 16, 28),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 10,
	}, parentGui)
	corner(p, 21)
	stroke(p, C.white, 1, 0.84)
	local dot = new("Frame", {
		Position = UDim2.fromOffset(16, 17),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 11,
	}, p)
	corner(dot, 4)
	label(p, {
		Position = UDim2.fromOffset(32, 0),
		Size = UDim2.fromOffset(82, 42),
		Text = "WISHUB",
		Font = Enum.Font.FredokaOne,
		TextSize = 16,
		ZIndex = 11,
	})
	label(p, {
		Position = UDim2.fromOffset(106, 0),
		Size = UDim2.fromOffset(30, 42),
		Text = "HUB",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = C.dim,
		ZIndex = 11,
	})
	local keyCap = new("Frame", {
		Position = UDim2.fromOffset(142, 10),
		Size = UDim2.fromOffset(40, 22),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.9,
		BorderColor3 = C.white,
		BorderSizePixel = 0,
		ZIndex = 11,
	}, p)
	corner(keyCap, 7)
	local keyLbl = label(keyCap, {
		Size = UDim2.fromScale(1, 1),
		Text = cfg.hotkey,
		Font = Enum.Font.GothamBold,
		TextSize = 9.5,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 12,
	})
	local click = button(p, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 12 })
	onTheme(function(a)
		dot.BackgroundColor3 = a
	end)

	local dragging = false
	local moved = false
	local dragStart = nil
	local startPos = nil
	local function press(input)
		local t = input and input.UserInputType
		return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
	end
	click.InputBegan:Connect(function(input)
		if press(input) and input.Position then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = p.Position
		end
	end)
	if UserInputService then
		trackConn(UserInputService.InputChanged:Connect(function(input)
			if dragging and input.Position and dragStart and startPos then
				local t = input.UserInputType
				if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
					local dx = input.Position.X - dragStart.X
					local dy = input.Position.Y - dragStart.Y
					if math.abs(dx) + math.abs(dy) > 6 then
						moved = true
					end
					if moved then
						p.Position = UDim2.new(
							startPos.X.Scale,
							startPos.X.Offset + dx,
							startPos.Y.Scale,
							startPos.Y.Offset + dy
						)
					end
				end
			end
		end))
		trackConn(UserInputService.InputEnded:Connect(function(input)
			if press(input) then
				dragging = false
			end
		end))
	end
	click.MouseButton1Click:Connect(function()
		if moved then
			moved = false
			return
		end
		if toggleHub then
			toggleHub()
		end
	end)

	return { frame = p, keyLabel = keyLbl }
end
-- ============================================================
-- PAGE: COMMANDS
-- ============================================================

cmdLog = nil

local function buildCommands()
	local page =
		new("Frame", { Name = "PageCommands", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, content)
	pages.commands = page

	local bar = makeCard(page, 0, 0, 766, 54, { radius = 14 })
	cmdBox = new("TextBox", {
		Name = "CmdBox",
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(612, 34),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		PlaceholderText = "Ketik perintah... contoh: load, unload, theme ungu, status",
		PlaceholderColor3 = C.mute,
		Text = "",
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 3,
	}, bar)
	corner(cmdBox, 10)
	stroke(cmdBox, C.white, 1, 0.88)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, cmdBox)

	local runBtn = button(
		bar,
		{ Position = UDim2.fromOffset(634, 10), Size = UDim2.fromOffset(120, 34), Text = "Jalankan", ZIndex = 3 }
	)
	stylePrimary(runBtn)

	local function submit()
		local raw = cmdBox.Text
		cmdBox.Text = ""
		runCommand(raw)
	end
	runBtn.MouseButton1Click:Connect(submit)
	cmdBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			submit()
		end
	end)

	local chips = { "help", "load", "unload", "status", "vc", "theme ungu", "theme emas", "refresh", "clear", "hide" }
	local cx = 0
	for _, name in ipairs(chips) do
		local w = math.ceil(26 + #name * 6.2)
		local chip = button(page, {
			Position = UDim2.fromOffset(cx, 64),
			Size = UDim2.fromOffset(w, 28),
			Text = name,
			TextSize = 10,
			ZIndex = 3,
		})
		styleChip(chip)
		chip.MouseButton1Click:Connect(function()
			cmdBox.Text = name
			submit()
		end)
		cx = cx + w + 6
	end

	local logCard = makeCard(page, 0, 102, 766, 412, { radius = 14 })
	label(logCard, {
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.fromOffset(200, 16),
		Text = "LOG PERINTAH",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	label(logCard, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 12),
		Size = UDim2.fromOffset(260, 16),
		Text = "Enter untuk jalan  ·  maks 80 baris",
		TextSize = 9,
		TextColor3 = C.mute,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	})

	cmdLog = new("ScrollingFrame", {
		Name = "Log",
		Position = UDim2.fromOffset(12, 38),
		Size = UDim2.new(1, -24, 1, -50),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ZIndex = 3,
	}, logCard)
	new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		Padding = UDim.new(0, 6),
	}, cmdLog)
	onTheme(function(a)
		cmdLog.ScrollBarImageColor3 = a
	end)
end

local logEntries = {}
local logSeq = 0

local function escapeRich(s)
	s = tostring(s or "")
	s = string.gsub(s, "&", "&amp;")
	s = string.gsub(s, "<", "&lt;")
	s = string.gsub(s, ">", "&gt;")
	return s
end

appendLog = function(kind, text)
	if not cmdLog then
		return
	end
	logSeq = logSeq + 1
	local color = C.text
	if kind == "cmd" then
		color = accent
	elseif kind == "ok" then
		color = C.green
	elseif kind == "err" then
		color = C.red
	elseif kind == "warn" then
		color = C.amber
	end
	local t = timeNow()
	local stamp = "--:--:--"
	if t then
		stamp = string.format("%02d:%02d:%02d", t.hour or 0, t.min or 0, t.sec or 0)
	end
	local row = label(cmdLog, {
		Name = "Log_" .. tostring(logSeq),
		LayoutOrder = logSeq,
		Size = UDim2.new(1, -10, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		RichText = true,
		Text = '<font color="#7F8AAE">' .. stamp .. "</font>  " .. escapeRich(text),
		TextColor3 = color,
		TextSize = 11,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	})
	logEntries[#logEntries + 1] = row
	if #logEntries > 80 then
		local old = table.remove(logEntries, 1)
		if old and type(old.Destroy) == "function" then
			pcall(function()
				old:Destroy()
			end)
		end
	end
end

local function clearLog()
	for _, row in ipairs(logEntries) do
		if type(row.Destroy) == "function" then
			pcall(function()
				row:Destroy()
			end)
		end
	end
	logEntries = {}
	logSeq = 0
end

-- ============================================================
-- PAGE: MUSIC (Sound player sederhana)
-- ============================================================

local sound = nil
local musicBox, musicStatusLabel, musicVolLabel

syncMusic = function()
	if musicVolLabel then
		setText(musicVolLabel, tostring(math.floor(cfg.volume * 100 + 0.5)) .. "%")
	end
end

local function setMusicStatus(text, color)
	if musicStatusLabel then
		musicStatusLabel.Text = tostring(text or "")
		musicStatusLabel.TextColor3 = color or C.dim
	end
end

local function getSound()
	if sound then
		return sound
	end
	if not SoundService then
		return nil
	end
	local ok, snd = pcall(function()
		local s = Instance.new("Sound")
		s.Name = "WishubHubMusic"
		s.Looped = true
		s.Volume = cfg.volume
		s.Parent = SoundService
		return s
	end)
	if ok then
		sound = snd
	end
	return sound
end

local function musicPlay()
	local raw = tostring(musicBox and musicBox.Text or "")
	local id = string.gsub(raw, "%s", "")
	id = string.gsub(id, "^rbxassetid://", "")
	if id == "" then
		setMusicStatus("Masukkan angka ID audio dulu.", C.amber)
		notify("ID audio masih kosong.", "warn")
		return false
	end
	if not string.match(id, "^%d+$") then
		setMusicStatus("ID audio harus berupa angka (boleh diawali rbxassetid://).", C.red)
		notify("ID audio tidak valid.", "err")
		return false
	end
	local snd = getSound()
	if not snd then
		setMusicStatus("SoundService tidak tersedia di executor ini.", C.red)
		notify("SoundService tidak tersedia.", "err")
		return false
	end
	local ok, err = pcall(function()
		snd.SoundId = "rbxassetid://" .. id
		snd.Looped = true
		snd.Volume = cfg.volume
		if type(snd.Play) ~= "function" then
			error("Sound:Play tidak tersedia di executor ini")
		end
		snd:Play()
	end)
	if not ok then
		setMusicStatus("Gagal memutar audio: " .. tostring(err), C.red)
		notify("Gagal memutar audio.", "err")
		return false
	end
	setMusicStatus(
		"Memutar rbxassetid://" .. id .. "  ·  volume " .. tostring(math.floor(cfg.volume * 100 + 0.5)) .. "%",
		C.green
	)
	notify("Music diputar.", "ok")
	return true
end

local function musicStop()
	if not sound then
		setMusicStatus("Belum ada audio diputar.", C.dim)
		return false
	end
	local ok, err = pcall(function()
		if type(sound.Stop) ~= "function" then
			error("Sound:Stop tidak tersedia di executor ini")
		end
		sound:Stop()
	end)
	if ok then
		setMusicStatus("Dihentikan. Tekan Putar untuk mulai lagi.", C.dim)
	else
		setMusicStatus("Gagal menghentikan audio: " .. tostring(err), C.red)
	end
	return ok
end

local function musicVolume(delta)
	cfg.volume = clamp(math.floor((cfg.volume + delta) * 100 + 0.5) / 100, 0, 1)
	if sound then
		pcall(function()
			sound.Volume = cfg.volume
		end)
	end
	saveConfig()
	syncMusic()
end

local function buildMusic()
	local page = new("Frame", { Name = "PageMusic", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, content)
	pages.music = page

	local player = makeCard(page, 0, 0, 766, 300)
	label(player, {
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.fromOffset(300, 24),
		Text = "Music player",
		Font = Enum.Font.FredokaOne,
		TextSize = 17,
		ZIndex = 3,
	})
	label(player, {
		Position = UDim2.fromOffset(16, 38),
		Size = UDim2.fromOffset(730, 18),
		Text = "Putar audio Roblox lewat instance Sound. Butuh ID audio yang boleh diputar di experience ini.",
		TextSize = 10.5,
		TextColor3 = C.dim,
		ZIndex = 3,
	})

	label(player, {
		Position = UDim2.fromOffset(16, 70),
		Size = UDim2.fromOffset(200, 14),
		Text = "ID AUDIO",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	musicBox = new("TextBox", {
		Name = "MusicBox",
		Position = UDim2.fromOffset(16, 88),
		Size = UDim2.fromOffset(470, 38),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		PlaceholderText = "angka ID audio saja (boleh diawali rbxassetid://)",
		PlaceholderColor3 = C.mute,
		Text = "",
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 3,
	}, player)
	corner(musicBox, 10)
	stroke(musicBox, C.white, 1, 0.88)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, musicBox)

	local playBtn = button(
		player,
		{ Position = UDim2.fromOffset(500, 88), Size = UDim2.fromOffset(118, 38), Text = "Putar", ZIndex = 3 }
	)
	stylePrimary(playBtn)
	playBtn.MouseButton1Click:Connect(function()
		musicPlay()
	end)
	local stopBtn = button(
		player,
		{ Position = UDim2.fromOffset(628, 88), Size = UDim2.fromOffset(118, 38), Text = "Stop", ZIndex = 3 }
	)
	styleGhost(stopBtn)
	stopBtn.MouseButton1Click:Connect(function()
		musicStop()
	end)

	label(player, {
		Position = UDim2.fromOffset(16, 147),
		Size = UDim2.fromOffset(100, 24),
		Text = "Volume",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		ZIndex = 3,
	})
	local minus = button(player, {
		Name = "VolumeMinus",
		Position = UDim2.fromOffset(112, 144),
		Size = UDim2.fromOffset(36, 30),
		Text = "-",
		TextSize = 14,
		ZIndex = 3,
	})
	styleGhost(minus)
	minus.MouseButton1Click:Connect(function()
		musicVolume(-0.1)
	end)
	musicVolLabel = label(player, {
		Name = "MusicVolume",
		Position = UDim2.fromOffset(156, 144),
		Size = UDim2.fromOffset(64, 30),
		Text = "50%",
		Font = Enum.Font.FredokaOne,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	})
	local plus = button(player, {
		Name = "VolumePlus",
		Position = UDim2.fromOffset(228, 144),
		Size = UDim2.fromOffset(36, 30),
		Text = "+",
		TextSize = 14,
		ZIndex = 3,
	})
	styleGhost(plus)
	plus.MouseButton1Click:Connect(function()
		musicVolume(0.1)
	end)
	label(player, {
		Position = UDim2.fromOffset(280, 147),
		Size = UDim2.fromOffset(300, 24),
		Text = "10% per klik (0-100%) — ikut tersimpan di konfigurasi.",
		TextSize = 10,
		TextColor3 = C.dim,
		ZIndex = 3,
	})

	new("Frame", {
		Position = UDim2.fromOffset(16, 190),
		Size = UDim2.fromOffset(734, 1),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, player)
	label(player, {
		Position = UDim2.fromOffset(16, 198),
		Size = UDim2.fromOffset(200, 14),
		Text = "STATUS",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	musicStatusLabel = label(player, {
		Name = "MusicStatus",
		Position = UDim2.fromOffset(16, 214),
		Size = UDim2.fromOffset(734, 44),
		Text = "Belum ada audio diputar.",
		TextSize = 12,
		TextColor3 = C.dim,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	})
	label(player, {
		Position = UDim2.fromOffset(16, 264),
		Size = UDim2.fromOffset(734, 22),
		Text = "Audio diputar lokal lewat SoundService; hub tidak mengunduh atau meng-host file musik.",
		TextSize = 10,
		TextColor3 = C.mute,
		ZIndex = 3,
	})

	local help = makeCard(page, 0, 316, 766, 198)
	label(help, {
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.fromOffset(300, 24),
		Text = "Cara pakai",
		Font = Enum.Font.FredokaOne,
		TextSize = 17,
		ZIndex = 3,
	})
	local tips = {
		"1.  Siapkan ID audio yang kamu punya hak pakainya dan memang bisa diputar di experience ini.",
		"2.  Tempel angkanya di kolom ID AUDIO, lalu tekan Putar. Status di atas akan berubah hijau.",
		"3.  Atur volume dengan tombol − / + (10% per klik, batas 0-100%). Stop menghentikan tanpa menghapus Sound.",
		"4.  Volume dan setelan hub lain tersimpan otomatis ke wishub_hub.cfg bila executor punya writefile.",
	}
	for i, line in ipairs(tips) do
		label(help, {
			Position = UDim2.fromOffset(16, 48 + (i - 1) * 34),
			Size = UDim2.fromOffset(734, 30),
			Text = line,
			TextSize = 11,
			TextColor3 = C.dim,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 3,
		})
	end
end

-- ============================================================
-- PAGE: SETTINGS
-- ============================================================

themeSwatches = {}
settingsHotkeyLabel = nil
cfgStatusLabel = nil
animSync = nil

syncSettings = function()
	if settingsHotkeyLabel then
		setText(settingsHotkeyLabel, cfg.hotkey)
	end
	if pillKeyLabel then
		setText(pillKeyLabel, cfg.hotkey)
	end
	if homeInfoHotkeyVal then
		setText(homeInfoHotkeyVal, cfg.hotkey)
	end
	for key, sw in pairs(themeSwatches) do
		if cfg.theme == key then
			sw.stroke.Color = accent
			sw.stroke.Transparency = 0.1
			sw.stroke.Thickness = 2
			setText(sw.state, "Dipakai")
			sw.state.TextColor3 = accent
		else
			sw.stroke.Color = C.white
			sw.stroke.Transparency = 0.88
			sw.stroke.Thickness = 1.5
			setText(sw.state, "Pilih")
			sw.state.TextColor3 = C.mute
		end
	end
	if animSync then
		animSync()
	end
	if cfgStatusLabel then
		if type(writefile) == "function" then
			setText(cfgStatusLabel, "writefile tersedia — setelan tersimpan otomatis ke " .. CONFIG_FILE .. ".")
			cfgStatusLabel.TextColor3 = C.green
		else
			setText(cfgStatusLabel, "writefile tidak tersedia — setelan hanya bertahan selama sesi ini.")
			cfgStatusLabel.TextColor3 = C.amber
		end
	end
end

local function makeToggle(parent, x, y, getter, setter)
	local track = button(parent, {
		Name = "AnimToggle",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(46, 24),
		Text = "",
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.86,
		ZIndex = 3,
	})
	corner(track, 12)
	local knob = new("Frame", {
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = C.text,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, track)
	corner(knob, 9)
	local function sync()
		if getter() then
			track.BackgroundColor3 = accent
			track.BackgroundTransparency = 0
			knob.Position = UDim2.fromOffset(25, 3)
			knob.BackgroundColor3 = C.ink
		else
			track.BackgroundColor3 = C.white
			track.BackgroundTransparency = 0.86
			knob.Position = UDim2.fromOffset(3, 3)
			knob.BackgroundColor3 = C.text
		end
	end
	track.MouseButton1Click:Connect(function()
		setter(not getter())
		sync()
	end)
	onTheme(function()
		sync()
	end)
	sync()
	return sync
end

local function buildSettings()
	local page =
		new("Frame", { Name = "PageSettings", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, content)
	pages.settings = page

	-- Tampilan
	local look = makeCard(page, 0, 0, 766, 124)
	label(look, {
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.fromOffset(300, 24),
		Text = "Tampilan",
		Font = Enum.Font.FredokaOne,
		TextSize = 17,
		ZIndex = 3,
	})
	label(look, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(300, 16),
		Text = "Warna aksen untuk sorotan, tombol utama, dan glow.",
		TextSize = 10,
		TextColor3 = C.dim,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	})
	for i, key in ipairs(THEME_ORDER) do
		local t = THEMES[key]
		local sw = button(look, {
			Position = UDim2.fromOffset(16 + (i - 1) * 142, 52),
			Size = UDim2.fromOffset(134, 54),
			Text = "",
			BackgroundColor3 = C.white,
			BackgroundTransparency = 0.94,
			ZIndex = 3,
		})
		corner(sw, 12)
		local swStroke = stroke(sw, C.white, 1.5, 0.88)
		local swDot = new("Frame", {
			Position = UDim2.fromOffset(12, 11),
			Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = rgb(t.rgb),
			BorderSizePixel = 0,
			ZIndex = 4,
		}, sw)
		corner(swDot, 7)
		label(sw, {
			Position = UDim2.fromOffset(34, 8),
			Size = UDim2.fromOffset(92, 20),
			Text = t.label,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			ZIndex = 4,
		})
		local swState = label(sw, {
			Position = UDim2.fromOffset(12, 30),
			Size = UDim2.fromOffset(112, 14),
			Text = "",
			TextSize = 9,
			TextColor3 = C.dim,
			ZIndex = 4,
		})
		sw.MouseButton1Click:Connect(function()
			if applyTheme(key) then
				refresh()
				notify("Tema diganti ke " .. t.label .. ".", "info")
			end
		end)
		themeSwatches[key] = { btn = sw, stroke = swStroke, state = swState }
	end

	-- Perilaku
	local behavior = makeCard(page, 0, 136, 766, 148)
	label(behavior, {
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.fromOffset(300, 24),
		Text = "Perilaku",
		Font = Enum.Font.FredokaOne,
		TextSize = 17,
		ZIndex = 3,
	})
	label(behavior, {
		Position = UDim2.fromOffset(16, 48),
		Size = UDim2.fromOffset(560, 18),
		Text = "Animasi UI",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		ZIndex = 3,
	})
	label(behavior, {
		Position = UDim2.fromOffset(16, 66),
		Size = UDim2.fromOffset(560, 16),
		Text = "Transisi halaman saat berpindah tab.",
		TextSize = 10,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	animSync = makeToggle(behavior, 704, 50, function()
		return cfg.anim
	end, function(v)
		cfg.anim = v
		saveConfig()
	end)

	new("Frame", {
		Position = UDim2.fromOffset(16, 90),
		Size = UDim2.fromOffset(734, 1),
		BackgroundColor3 = C.white,
		BackgroundTransparency = 0.92,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, behavior)
	label(behavior, {
		Position = UDim2.fromOffset(16, 100),
		Size = UDim2.fromOffset(560, 18),
		Text = "Hotkey buka/tutup hub",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		ZIndex = 3,
	})
	label(behavior, {
		Position = UDim2.fromOffset(16, 118),
		Size = UDim2.fromOffset(560, 16),
		Text = "Klik tombol untuk ganti: K → F2 → F4 → RightControl. Nonaktif saat mengetik di kotak teks.",
		TextSize = 10,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	local hkBtn = button(
		behavior,
		{ Position = UDim2.fromOffset(626, 100), Size = UDim2.fromOffset(124, 30), Text = cfg.hotkey, ZIndex = 3 }
	)
	styleGhost(hkBtn)
	settingsHotkeyLabel = label(hkBtn, {
		Name = "HotkeyValue",
		Size = UDim2.fromScale(1, 1),
		Text = cfg.hotkey,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	})
	hkBtn.MouseButton1Click:Connect(function()
		local idx = 1
		for i, k in ipairs(HOTKEYS) do
			if k == cfg.hotkey then
				idx = i
			end
		end
		cfg.hotkey = HOTKEYS[(idx % #HOTKEYS) + 1]
		saveConfig()
		refresh()
		notify("Hotkey diganti ke " .. cfg.hotkey .. ".", "info")
	end)

	-- Konfigurasi
	local conf = makeCard(page, 0, 296, 766, 130)
	label(conf, {
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.fromOffset(300, 24),
		Text = "Konfigurasi",
		Font = Enum.Font.FredokaOne,
		TextSize = 17,
		ZIndex = 3,
	})
	label(conf, {
		Position = UDim2.fromOffset(16, 40),
		Size = UDim2.fromOffset(734, 18),
		Text = "Isi file: theme, anim, hotkey, volume. Dibaca saat hub mulai dan ditulis tiap setelan berubah.",
		TextSize = 10.5,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	cfgStatusLabel = label(conf, {
		Name = "CfgStatus",
		Position = UDim2.fromOffset(16, 60),
		Size = UDim2.fromOffset(734, 18),
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	local saveBtn = button(
		conf,
		{ Position = UDim2.fromOffset(16, 86), Size = UDim2.fromOffset(170, 30), Text = "Simpan sekarang", ZIndex = 3 }
	)
	styleGhost(saveBtn)
	saveBtn.MouseButton1Click:Connect(function()
		applyTheme(cfg.theme)
		if saveConfig() then
			notify("Konfigurasi disimpan ke " .. CONFIG_FILE .. ".", "ok")
		else
			notify("writefile tidak tersedia di executor ini.", "warn")
		end
		syncSettings()
	end)
	local resetBtn = button(conf, {
		Position = UDim2.fromOffset(198, 86),
		Size = UDim2.fromOffset(170, 30),
		Text = "Reset ke default",
		ZIndex = 3,
	})
	styleGhost(resetBtn)
	resetBtn.MouseButton1Click:Connect(function()
		cfg.anim = DEFAULT_CFG.anim
		cfg.hotkey = DEFAULT_CFG.hotkey
		cfg.volume = DEFAULT_CFG.volume
		applyTheme(DEFAULT_CFG.theme)
		saveConfig()
		refresh()
		notify("Setelan dikembalikan ke default.", "info")
	end)

	-- Pintasan
	local tips = makeCard(page, 0, 438, 766, 76)
	label(tips, {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.fromOffset(300, 22),
		Text = "Pintasan & catatan",
		Font = Enum.Font.FredokaOne,
		TextSize = 15,
		ZIndex = 3,
	})
	label(tips, {
		Position = UDim2.fromOffset(16, 36),
		Size = UDim2.fromOffset(734, 14),
		Text = "Hotkey — buka/tutup hub   ·   Enter di Commands — jalankan perintah   ·   drag header atau pill — geser posisi",
		TextSize = 10,
		TextColor3 = C.dim,
		ZIndex = 3,
	})
	label(tips, {
		Position = UDim2.fromOffset(16, 53),
		Size = UDim2.fromOffset(734, 14),
		Text = "Cheat tetap terikat ke map: loader WISHUB auto-detect lewat PlaceId dan menolak map yang tidak dikenal.",
		TextSize = 10,
		TextColor3 = C.mute,
		ZIndex = 3,
	})
end

-- ============================================================
-- VC BYPASSER (panel mengambang, item mengikuti VC Bypasser)
-- ============================================================
-- Item panel: title bar "VC BYPASSER" + tutup, segmented Bypass V1 /
-- Bypass V2 (catatan: "Not supported on Xeno or Solara" / "Second VCB"),
-- tombol Execute Bypass (BYPASSING... / BYPASSED) + tombol mic bulat.
-- V1: leaveVoice -> tunggu -> matikan koneksi StateChanged index 7+ ->
--     tunggu -> joinVoice -> PublishPause(muted) -> mic HUD 40x40.
-- V2: alur sama dengan jeda 2/2/1 dtk, lalu kontrol mic kustom 35x35 di
--     atas tombol mic bawaan + RedVoiceDot mengikuti state mute.
-- Semua langkah jalan lewat state machine yang di-tick tiap 0.25 dtk.

local VC_MUTED_ICON = "rbxasset://textures/ui/VoiceChat/MicLight/Muted.png"
local VC_TALK_ICON = "rbxasset://textures/ui/VoiceChat/MicLight/Talking0.png"
local VC_STRIP_FROM = 7
local VC_PANEL_W = 260
local VC_PANEL_H = 170

local vc = {
	panel = nil,
	root = nil,
	version = 1,
	phase = "idle",
	mode = nil,
	executed = false,
	muted = false,
	deadline = 0,
	joinedOnce = false,
	liveIcon = VC_TALK_ICON,
	btnKind = "idle",
	stripped = {},
	stateConn = nil,
	nativeHidden = {},
	redDot = nil,
	redDotVisible = nil,
	hud = nil,
	hudIcon = nil,
	controller = nil,
	ctrlIcon = nil,
}

local function vcNow()
	if type(tick) == "function" then
		local ok, v = pcall(tick)
		if ok and type(v) == "number" then
			return v
		end
	end
	return os.clock()
end

local function vcService(name)
	local s = service(name)
	if s and type(cloneref) == "function" then
		local ok, ref = pcall(cloneref, s)
		if ok and ref then
			return ref
		end
	end
	return s
end

local function vcVCS()
	return vcService("VoiceChatService")
end

local function vcVCI()
	return vcService("VoiceChatInternal")
end

local function vcIsGui(obj)
	local ok, isGui = pcall(function()
		return obj:IsA("GuiObject")
	end)
	return ok and isGui
end

local function vcFindNative()
	local core = vcService("CoreGui")
	if not core then
		return nil, nil
	end
	local ok, list = pcall(function()
		return core:GetDescendants()
	end)
	if not ok or type(list) ~= "table" then
		return nil, nil
	end
	local toggle, dot = nil, nil
	for _, d in ipairs(list) do
		local okName, name = pcall(function()
			return d.Name
		end)
		if okName and name == "toggle_mic_mute" and vcIsGui(d) then
			toggle = d
		elseif okName and name == "RedVoiceDot" and vcIsGui(d) then
			dot = d
		end
	end
	return toggle, dot
end

local function vcNativeImage(toggle)
	if not toggle then
		return nil
	end
	local ok, list = pcall(function()
		return toggle:GetDescendants()
	end)
	if not ok or type(list) ~= "table" then
		return nil
	end
	local fallback = nil
	for _, d in ipairs(list) do
		local okImg, isImg = pcall(function()
			return d:IsA("ImageLabel") or d:IsA("ImageButton")
		end)
		if okImg and isImg then
			local img = d.Image
			if type(img) == "string" and img ~= "" then
				if d.Name == "1" then
					return img
				end
				if not fallback then
					fallback = img
				end
			end
		end
	end
	return fallback
end

local function vcMicLive()
	local toggle = vcFindNative()
	if toggle then
		local img = vcNativeImage(toggle)
		if type(img) == "string" and img ~= "" then
			return img ~= VC_MUTED_ICON, img
		end
	end
	local vci = vcVCI()
	if vci then
		local ok, paused = pcall(function()
			return vci:IsPublishPaused()
		end)
		if ok and type(paused) == "boolean" then
			return not paused, nil
		end
	end
	return false, nil
end

local function vcSetExec(kind)
	vc.btnKind = kind
	local b = vc.execBtn
	if not b then
		return
	end
	if kind == "busy" then
		setText(b, "BYPASSING...")
		b.BackgroundColor3 = C.panel2
		b.BackgroundTransparency = 0.05
		b.TextColor3 = C.dim
	elseif kind == "done" then
		setText(b, "BYPASSED")
		b.BackgroundColor3 = C.green
		b.BackgroundTransparency = 0
		b.TextColor3 = C.ink
	else
		setText(b, "Execute Bypass")
		b.BackgroundColor3 = accent
		b.BackgroundTransparency = 0
		b.TextColor3 = C.ink
	end
end

local function vcIcons()
	local muted = vc.muted
	local face = muted and Color3.fromRGB(52, 22, 28) or C.panel2
	local tint = muted and C.red or C.white
	local img = muted and VC_MUTED_ICON or vc.liveIcon
	if vc.micBtn then
		vc.micBtn.BackgroundColor3 = face
		vc.micIcon.Image = img
		vc.micIcon.ImageColor3 = tint
	end
	if vc.hudIcon then
		vc.hudIcon.Image = img
		vc.hudIcon.ImageColor3 = tint
	end
	if vc.ctrlIcon then
		vc.ctrlIcon.Image = img
	end
	local dot = vc.redDot
	if dot then
		pcall(function()
			dot.Visible = not muted
		end)
	end
end

local function vcStripHandlers()
	local vci = vcVCI()
	if not vci then
		return nil, "VoiceChatInternal tidak tersedia"
	end
	local getconns = getconnections or get_signal_cons
	if type(getconns) ~= "function" then
		return nil, "getconnections tidak tersedia di executor ini"
	end
	local ok, list = pcall(getconns, vci.StateChanged)
	if not ok or type(list) ~= "table" then
		return 0
	end
	local count = 0
	for i = VC_STRIP_FROM, #list do
		local c = list[i]
		if c then
			local enabled = false
			pcall(function()
				enabled = c.Enabled
			end)
			if enabled then
				local okDis = pcall(function()
					c:Disable()
				end)
				if okDis then
					vc.stripped[#vc.stripped + 1] = c
					count = count + 1
				end
			end
		end
	end
	return count
end

local function vcRestore()
	for _, c in ipairs(vc.stripped) do
		pcall(function()
			c:Enable()
		end)
	end
	vc.stripped = {}
	if vc.stateConn then
		pcall(function()
			vc.stateConn:Disconnect()
		end)
		vc.stateConn = nil
	end
	for _, item in ipairs(vc.nativeHidden) do
		pcall(function()
			item.obj[item.prop] = item.old
		end)
	end
	vc.nativeHidden = {}
	if vc.redDot then
		local dot, vis = vc.redDot, vc.redDotVisible
		pcall(function()
			dot.Visible = vis
		end)
	end
	vc.redDot = nil
	vc.redDotVisible = nil
	if vc.hud then
		pcall(function()
			vc.hud:Destroy()
		end)
		vc.hud = nil
		vc.hudIcon = nil
	end
	if vc.controller then
		pcall(function()
			vc.controller:Destroy()
		end)
		vc.controller = nil
		vc.ctrlIcon = nil
	end
end

local function vcNativeRect(toggle)
	if not toggle then
		return nil, nil
	end
	local okP, pos = pcall(function()
		return toggle.AbsolutePosition
	end)
	local okS, size = pcall(function()
		return toggle.AbsoluteSize
	end)
	if okP and okS and pos and size then
		local x, y = tonumber(pos.X), tonumber(pos.Y)
		local w, h = tonumber(size.X), tonumber(size.Y)
		if x and y and w and h and w > 0 and h > 0 then
			return x, y, w, h
		end
	end
	return nil, nil
end

local function vcIconPos(toggle)
	if not toggle then
		return nil, nil
	end
	local ok, list = pcall(function()
		return toggle:GetDescendants()
	end)
	if not ok or type(list) ~= "table" then
		return nil, nil
	end
	for _, d in ipairs(list) do
		local name = d.Name
		if name == "IntegrationIcon" or name == "1" then
			local okP, pos = pcall(function()
				return d.AbsolutePosition
			end)
			if okP and pos then
				local x, y = tonumber(pos.X), tonumber(pos.Y)
				if x and y and x > 0 then
					return x, y
				end
			end
		end
	end
	return nil, nil
end

local function vcHideNative(toggle)
	if not toggle or #vc.nativeHidden > 0 then
		return
	end
	local ok, list = pcall(function()
		return toggle:GetDescendants()
	end)
	if not ok or type(list) ~= "table" then
		return
	end
	for _, d in ipairs(list) do
		pcall(function()
			if d:IsA("ImageLabel") or d:IsA("ImageButton") then
				vc.nativeHidden[#vc.nativeHidden + 1] = {
					obj = d,
					prop = "ImageTransparency",
					old = d.ImageTransparency,
				}
				d.ImageTransparency = 1
			elseif d:IsA("TextLabel") or d:IsA("TextButton") then
				vc.nativeHidden[#vc.nativeHidden + 1] = {
					obj = d,
					prop = "TextTransparency",
					old = d.TextTransparency,
				}
				d.TextTransparency = 1
			end
		end)
	end
end

local function vcEnsureHud()
	if vc.hud then
		return true
	end
	local root = vc.root or (hubGui and hubGui.Parent)
	if not root then
		return false
	end
	local okSg, sg = pcall(function()
		local s = Instance.new("ScreenGui")
		s.Name = "WishubVCBMicHud"
		s.ResetOnSpawn = false
		s.IgnoreGuiInset = true
		s.DisplayOrder = 9999992
		s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		s.Parent = root
		return s
	end)
	if not okSg or not sg then
		return false
	end
	local frame = new("Frame", {
		Name = "StatusFrame",
		Position = UDim2.fromOffset(16, 56),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, sg)
	corner(frame, 999)
	stroke(frame, C.white, 1, 0.84)
	local toggle = vcFindNative()
	local nx, ny, nw, nh = vcNativeRect(toggle)
	if nx and ny then
		frame.Position = UDim2.fromOffset(math.floor(nx + nw * 0.5 - 20), math.floor(ny + nh * 0.5 - 20))
	end
	local icon = new("ImageLabel", {
		Name = "MicIcon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = VC_MUTED_ICON,
		ImageColor3 = C.red,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 3,
	}, frame)
	local btn = button(frame, {
		Name = "MicButton",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 4,
	})
	btn.MouseButton1Click:Connect(function()
		if vcSetMuted then
			vcSetMuted(not vc.muted, true)
		end
	end)
	vc.hud = sg
	vc.hudIcon = icon
	vcIcons()
	return true
end

local function vcEnsureController()
	if vc.controller then
		return true
	end
	local root = vc.root or (hubGui and hubGui.Parent)
	if not root then
		return false
	end
	local okSg, sg = pcall(function()
		local s = Instance.new("ScreenGui")
		s.Name = "WishubVCBController"
		s.ResetOnSpawn = false
		s.IgnoreGuiInset = true
		s.DisplayOrder = 9999993
		s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		s.Parent = root
		return s
	end)
	if not okSg or not sg then
		return false
	end
	local toggle, dot = vcFindNative()
	-- Posisi mengikuti tombol mic bawaan: ikon IntegrationIcon + offset (14, 13);
	-- bila ikon belum terbaca, pakai kotak toggle + offset yang sama; fallback 164,17.
	local px, py = 164, 17
	local ix, iy = vcIconPos(toggle)
	if ix and iy then
		px = math.floor(ix + 14)
		py = math.floor(iy + 13)
	else
		local nx, ny = vcNativeRect(toggle)
		if nx and ny then
			px = math.floor(nx + 14)
			py = math.floor(ny + 13)
		end
	end
	local hit = button(sg, {
		Name = "MicHitArea",
		Size = UDim2.fromOffset(35, 35),
		Position = UDim2.fromOffset(px, py),
		BackgroundTransparency = 1,
		Text = "",
		Active = true,
		ZIndex = 10000,
	})
	local icon = new("ImageLabel", {
		Name = "MicIcon",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = VC_MUTED_ICON,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 10001,
	}, hit)
	hit.MouseButton1Click:Connect(function()
		if vcSetMuted then
			vcSetMuted(not vc.muted, true)
		end
	end)
	vc.redDot = dot
	if dot then
		local okV, vis = pcall(function()
			return dot.Visible
		end)
		vc.redDotVisible = okV and vis or nil
	end
	vc.controller = sg
	vc.ctrlIcon = icon
	vcIcons()
	return true
end

local function vcOnState()
	if not vc.executed then
		return
	end
	local vci = vcVCI()
	if not vci then
		return
	end
	local ok, paused = pcall(function()
		return vci:IsPublishPaused()
	end)
	if ok and type(paused) == "boolean" and paused ~= vc.muted then
		vc.muted = paused
		vcIcons()
	end
end

local function vcConnectState()
	if vc.stateConn then
		return
	end
	local vci = vcVCI()
	if not vci then
		return
	end
	local ok, conn = pcall(function()
		return vci.StateChanged:Connect(vcOnState)
	end)
	if ok and conn then
		vc.stateConn = conn
	end
end

local vcFinish
local vcFail

vcFail = function(msg)
	vcRestore()
	vc.phase = "idle"
	vc.mode = nil
	vc.executed = false
	vc.joinedOnce = false
	vcSetExec("idle")
	vcIcons()
	appendLog("err", "VC Bypasser gagal: " .. tostring(msg))
	notify("Bypass failed: " .. tostring(msg), "err")
end

vcFinish = function()
	local vci = vcVCI()
	vc.executed = true
	vc.phase = "done"
	if vc.version == 2 then
		vc.muted = true
		if vci then
			pcall(function()
				vci:PublishPause(true)
			end)
		end
		local toggle = vcFindNative()
		vcHideNative(toggle)
		vcEnsureController()
	else
		vc.muted = false
		if vci then
			pcall(function()
				vci:PublishPause(false)
			end)
		end
		vcEnsureHud()
	end
	vcConnectState()
	vcSetExec("done")
	vcIcons()
	appendLog("ok", "VC Bypasser V" .. tostring(vc.version) .. ": BYPASSED. Tombol mic untuk mute/unmute.")
	notify("Bypass active. Use the mic button to mute and unmute.", "ok")
end

local function vcAlreadyOn(want)
	local msg
	if vc.mode == want then
		msg = vc.executed and "Already bypassed" or "Already running"
	else
		msg = "Bypass " .. string.upper(tostring(vc.mode or "?")) .. " is already on. Rejoin to use the other one"
	end
	notify(msg, "info")
	appendLog("info", "VC Bypasser: " .. msg)
end

local function vcStart(version)
	local VCS = vcVCS()
	local VCI = vcVCI()
	if not VCS or not VCI then
		notify("VC Bypasser: VoiceChat tidak tersedia di game ini.", "err")
		appendLog("err", "VC Bypasser: VoiceChatService/VoiceChatInternal tidak tersedia.")
		return false
	end
	vc.version = version == 2 and 2 or 1
	vc.mode = vc.version == 2 and "v2" or "v1"
	vc.phase = "wait_unmute"
	vc.executed = false
	vc.muted = false
	vc.joinedOnce = false
	vc.liveIcon = VC_TALK_ICON
	if vc.version == 2 and not vcFindNative() then
		vc.joinedOnce = true
		local okJoin, errJoin = pcall(function()
			VCS:joinVoice()
		end)
		if not okJoin then
			vc.phase = "idle"
			vc.mode = nil
			vcSetExec("idle")
			vcIcons()
			appendLog("err", "VC Bypasser gagal: joinVoice: " .. tostring(errJoin))
			notify("Bypass failed: joinVoice: " .. tostring(errJoin), "err")
			return false
		end
		vc.phase = "join_init"
		vc.deadline = vcNow() + 1.5
		appendLog("info", "VC Bypasser V2: joinVoice dipanggil, menunggu 1.5 dtk.")
	else
		appendLog("info", "VC Bypasser V" .. tostring(vc.version) .. ": menunggu mic di-unmute.")
	end
	vcSetExec("busy")
	vcIcons()
	notify("Unmute to continue.", "info")
	return true
end

vcSelectVersion = function(i)
	if i ~= 1 and i ~= 2 then
		return false
	end
	if vc.mode then
		if i == vc.version then
			return true
		end
		notify("A bypass is already on. Rejoin to switch versions", "warn")
		appendLog("warn", "VC Bypasser: bypass sudah aktif, rejoin dulu untuk ganti versi.")
		return false
	end
	vc.version = i
	local thumb = vc.segThumb
	if thumb then
		local target = i == 1 and UDim2.new(0, 3, 0, 3) or UDim2.new(0.5, 1, 0, 3)
		local tweened = false
		if cfg.anim and TweenService then
			tweened = pcall(function()
				local info = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
				local tw = TweenService:Create(thumb, info, { Position = target })
				if tw and type(tw.Play) == "function" then
					tw:Play()
					return true
				end
				return false
			end)
		end
		if not tweened then
			thumb.Position = target
		end
	end
	for k, b in ipairs(vc.segBtns or {}) do
		b.TextColor3 = k == i and C.ink or C.text
	end
	if vc.noteLabel then
		vc.noteLabel.Text = i == 1 and "Not supported on Xeno or Solara" or "Second VCB"
	end
	return true
end

vcExecute = function()
	if not alive or not vc.panel then
		return false
	end
	local want = vc.version == 2 and "v2" or "v1"
	if vc.mode then
		vcAlreadyOn(want)
		return false
	end
	return vcStart(vc.version)
end

vcSetMuted = function(muted, publish)
	vc.muted = muted and true or false
	if publish and vc.executed then
		local vci = vcVCI()
		if vci then
			pcall(function()
				vci:PublishPause(vc.muted)
			end)
		end
	end
	vcIcons()
end

local function vcPanelWidth()
	if UserInputService and UserInputService.TouchEnabled then
		return 280
	end
	return VC_PANEL_W
end

local function vcPlacePanel()
	local pnl = vc.panel
	if not pnl then
		return
	end
	local vpX, vpY = 1280, 720
	local cam = Workspace and Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize
	if vp then
		vpX = tonumber(vp.X) or vpX
		vpY = tonumber(vp.Y) or vpY
	end
	local topInset = 36
	local guiService = service("GuiService")
	if guiService then
		local ok, tl = pcall(function()
			return guiService:GetGuiInset()
		end)
		if ok and tl and tonumber(tl.Y) then
			topInset = math.max(tonumber(tl.Y), 36)
		end
	end
	local baseW = vcPanelWidth()
	local maxW = math.min(300, math.max(180, vpX - 32))
	local fitW = clamp(baseW, 180, maxW)
	pnl.Size = UDim2.fromOffset(fitW, VC_PANEL_H)
	local px = clamp(vpX * 0.5, fitW * 0.5 + 16, math.max(fitW * 0.5 + 16, vpX - fitW * 0.5 - 16))
	local py = clamp(topInset + 10, 10, math.max(10, vpY - VC_PANEL_H - 16))
	pnl.Position = UDim2.new(0, px, 0, py)
end

toggleVCPanel = function(force)
	if not alive or not vc.panel then
		return false
	end
	local want
	if force == true then
		want = true
	elseif force == false then
		want = false
	else
		want = not vc.panel.Visible
	end
	vc.panel.Visible = want
	if want then
		vcPlacePanel()
		vcIcons()
		notify("Unmute your mic, talk into it for 5 seconds, then click execute bypass", "info")
		appendLog("info", "VC Bypasser dibuka. Pilih Bypass V1/V2 lalu Execute Bypass.")
	end
	return want
end

buildVCPanel = function()
	vc.root = hubGui and hubGui.Parent or nil
	local pnl = new("Frame", {
		Name = "VCBypassPanel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 46),
		Size = UDim2.fromOffset(vcPanelWidth(), VC_PANEL_H),
		BackgroundColor3 = C.bg1,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 2000,
	}, hubGui)
	corner(pnl, 16)
	stroke(pnl, C.white, 1, 0.84)
	new("UIGradient", {
		Rotation = 125,
		Color = ColorSequence.new(Color3.fromRGB(21, 24, 42), Color3.fromRGB(9, 11, 20)),
	}, pnl)
	vc.panel = pnl

	local bar = new("Frame", {
		Name = "TitleBar",
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		ZIndex = 2001,
	}, pnl)
	local dragArea = new("Frame", {
		Name = "DragZone",
		Size = UDim2.new(1, -40, 1, 0),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 2001,
	}, bar)
	label(dragArea, {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.fromOffset(190, 34),
		Text = "VC BYPASSER",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		ZIndex = 2002,
	})
	local close = button(bar, {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 5),
		Size = UDim2.fromOffset(24, 24),
		Text = "×",
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = C.dim,
		BackgroundTransparency = 1,
		ZIndex = 2002,
	})
	close.MouseEnter:Connect(function()
		close.TextColor3 = C.text
	end)
	close.MouseLeave:Connect(function()
		close.TextColor3 = C.dim
	end)
	close.MouseButton1Click:Connect(function()
		pnl.Visible = false
	end)
	makeDraggable(pnl, dragArea)

	local content = new("Frame", {
		Name = "Content",
		Position = UDim2.new(0, 0, 0, 34),
		Size = UDim2.new(1, 0, 1, -34),
		BackgroundTransparency = 1,
		ZIndex = 2001,
	}, pnl)

	local seg = new("Frame", {
		Name = "Versions",
		Position = UDim2.fromOffset(18, 14),
		Size = UDim2.new(1, -36, 0, 32),
		BackgroundColor3 = C.panel2,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 2002,
	}, content)
	corner(seg, 10)
	stroke(seg, C.white, 1, 0.9)
	vc.segThumb = new("Frame", {
		Name = "Thumb",
		Position = UDim2.new(0, 3, 0, 3),
		Size = UDim2.new(0.5, -4, 1, -6),
		BackgroundColor3 = C.text,
		BorderSizePixel = 0,
		ZIndex = 2003,
	}, seg)
	corner(vc.segThumb, 8)
	vc.segBtns = {}
	for i, text in ipairs({ "Bypass V1", "Bypass V2" }) do
		local b = button(seg, {
			Name = "V" .. tostring(i),
			Position = UDim2.new((i - 1) * 0.5, 0, 0, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = text,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = i == 1 and C.ink or C.text,
			ZIndex = 2004,
		})
		b.MouseButton1Click:Connect(function()
			vcSelectVersion(i)
		end)
		vc.segBtns[i] = b
	end

	local exec = button(content, {
		Name = "Execute",
		Position = UDim2.fromOffset(18, 56),
		Size = UDim2.new(1, -80, 0, 36),
		Text = "Execute Bypass",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		BackgroundColor3 = accent,
		BackgroundTransparency = 0,
		TextColor3 = C.ink,
		ZIndex = 2002,
	})
	corner(exec, 10)
	exec.MouseEnter:Connect(function()
		if vc.btnKind == "idle" then
			exec.BackgroundTransparency = 0.08
		end
	end)
	exec.MouseLeave:Connect(function()
		if vc.btnKind == "idle" then
			exec.BackgroundTransparency = 0
		end
	end)
	exec.MouseButton1Click:Connect(function()
		vcExecute()
	end)
	vc.execBtn = exec
	onTheme(function(a)
		if vc.btnKind == "idle" and vc.execBtn then
			vc.execBtn.BackgroundColor3 = a
		end
	end)

	vc.noteLabel = label(content, {
		Name = "VersionNote",
		Position = UDim2.fromOffset(18, 104),
		Size = UDim2.new(1, -36, 0, 14),
		Text = "Not supported on Xeno or Solara",
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = C.dim,
		ZIndex = 2002,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local mic = button(content, {
		Name = "MicButton",
		Position = UDim2.new(1, -54, 0, 56),
		Size = UDim2.fromOffset(36, 36),
		Text = "",
		BackgroundColor3 = C.panel2,
		BackgroundTransparency = 0,
		ZIndex = 2002,
	})
	corner(mic, 999)
	stroke(mic, C.white, 1, 0.88)
	local micIcon = new("ImageLabel", {
		Name = "MicIcon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = VC_MUTED_ICON,
		ImageColor3 = C.red,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 2003,
	}, mic)
	mic.MouseButton1Click:Connect(function()
		if not vc.executed then
			notify("Execute bypass first", "warn")
			appendLog("warn", "VC Bypasser: Execute bypass first.")
			return
		end
		vcSetMuted(not vc.muted, true)
	end)
	vc.micBtn = mic
	vc.micIcon = micIcon
	vcIcons()

	local cam = Workspace and Workspace.CurrentCamera
	if cam then
		pcall(function()
			trackConn(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				if vc.panel and vc.panel.Visible then
					vcPlacePanel()
				end
			end))
		end)
	end
end

vcTick = function()
	if not alive or not vc.panel then
		return
	end
	local phase = vc.phase
	if phase == "idle" or phase == "done" then
		return
	end
	local VCS = vcVCS()
	local VCI = vcVCI()
	if not VCS or not VCI then
		vcFail("layanan VoiceChat hilang")
		return
	end
	if phase == "join_init" then
		if vcNow() < vc.deadline then
			return
		end
		vc.phase = "wait_unmute"
		phase = "wait_unmute"
	end
	if phase == "wait_unmute" then
		local live, img = vcMicLive()
		if live then
			if type(img) == "string" and img ~= "" and img ~= VC_MUTED_ICON then
				vc.liveIcon = img
			end
			if vc.version == 2 then
				-- V2: setelah ikon mic terbaca live, tunggu 1 dtk sebelum leaveVoice.
				vc.phase = "live_wait"
				vc.deadline = vcNow() + 1
				appendLog("info", "VC Bypasser V2: mic live, menunggu 1 dtk sebelum leaveVoice.")
			else
				local ok, err = pcall(function()
					VCS:leaveVoice()
				end)
				if not ok then
					vcFail("leaveVoice: " .. tostring(err))
					return
				end
				vc.phase = "leave_wait"
				vc.deadline = vcNow() + 3
				appendLog("info", "VC Bypasser: mic live, leaveVoice dipanggil.")
			end
		end
		return
	end
	if vcNow() < vc.deadline then
		return
	end
	if phase == "live_wait" then
		local ok, err = pcall(function()
			VCS:leaveVoice()
		end)
		if not ok then
			vcFail("leaveVoice: " .. tostring(err))
			return
		end
		vc.phase = "leave_wait"
		vc.deadline = vcNow() + 2
		appendLog("info", "VC Bypasser V2: leaveVoice dipanggil.")
	elseif phase == "leave_wait" then
		local count, err = vcStripHandlers()
		if count == nil then
			vcFail(err)
			return
		end
		vc.phase = "strip_wait"
		vc.deadline = vcNow() + (vc.version == 2 and 2 or 3)
		appendLog(
			"info",
			"VC Bypasser: "
				.. tostring(count)
				.. " handler StateChanged dinonaktifkan (index "
				.. tostring(VC_STRIP_FROM)
				.. "+)."
		)
	elseif phase == "strip_wait" then
		local ok, err = pcall(function()
			VCS:joinVoice()
		end)
		if not ok then
			vcFail("joinVoice: " .. tostring(err))
			return
		end
		if vc.version == 2 then
			vc.phase = "join_wait"
			vc.deadline = vcNow() + 1
		else
			vcFinish()
		end
	elseif phase == "join_wait" then
		vcFinish()
	end
end

vcDestroy = function()
	vcRestore()
	vc.phase = "idle"
	vc.mode = nil
	vc.executed = false
	vc.muted = false
	vc.joinedOnce = false
	vc.liveIcon = VC_TALK_ICON
	vc.btnKind = "idle"
	vc.panel = nil
	vc.execBtn = nil
	vc.micBtn = nil
	vc.micIcon = nil
	vc.segThumb = nil
	vc.noteLabel = nil
	vc.segBtns = {}
end

-- ============================================================
-- CORE LOGIC
-- ============================================================

refresh = function()
	if not alive then
		return
	end
	local fns = { syncTopbar, syncHome, syncCheats, syncSettings, syncMusic }
	for _, fn in ipairs(fns) do
		if fn then
			pcall(fn)
		end
	end
end

switchPage = function(id)
	if not pages[id] then
		return false
	end
	currentPage = id
	for pid, frame in pairs(pages) do
		frame.Visible = (pid == id)
	end
	if restyleNav then
		restyleNav()
	end
	local nav = NAV_BY_ID[id]
	if nav then
		setText(hubHeaderTitle, nav.title)
		setText(hubHeaderSub, nav.desc)
	end
	local frame = pages[id]
	local moved = false
	if cfg.anim and TweenService then
		moved = pcall(function()
			frame.Position = UDim2.fromOffset(14, 0)
			local info = TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			local tw = TweenService:Create(frame, info, { Position = UDim2.fromOffset(0, 0) })
			if tw and type(tw.Play) == "function" then
				tw:Play()
				return true
			end
			return false
		end)
	end
	if not moved then
		frame.Position = UDim2.fromOffset(0, 0)
	end
	return true
end

local function setMini(mini)
	miniMode = mini
	if window then
		window.Visible = not mini
	end
	if pill then
		pill.Visible = mini
	end
end

local function minimizeHub()
	if window and window.Visible then
		setMini(true)
	end
end

local function expandHub()
	if not window or not window.Visible then
		setMini(false)
	end
end

toggleHub = function()
	if not alive then
		return
	end
	if window and window.Visible then
		setMini(true)
	else
		setMini(false)
	end
end

loadCheat = function(key, silent)
	local m = MAP_BY_KEY[key]
	if not m then
		return false
	end
	local cur = currentMap()
	if not cur or cur.key ~= m.key then
		appendLog("err", "Cheat " .. m.name .. " terkunci: hanya untuk PlaceId " .. tostring(m.place) .. ".")
		notify("Cheat " .. m.name .. " hanya untuk map itu.", "warn")
		return false
	end
	if type(loadstring) ~= "function" then
		appendLog("err", "loadstring tidak tersedia di executor ini.")
		notify("loadstring tidak tersedia.", "err")
		return false
	end
	local url = RAW_BASE .. "loader.lua?t=" .. tostring(os.time())
	appendLog("info", "Memanggil loader untuk " .. m.name .. ".")
	if not silent then
		notify("Memuat " .. m.name .. " lewat loader WISHUB…", "info")
	end
	local okFetch, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if not okFetch or type(body) ~= "string" or #body < 64 then
		appendLog("err", "Gagal mengambil loader.lua dari GitHub.")
		notify("Gagal mengambil loader.lua.", "err")
		return false
	end
	local chunk, cerr = loadstring(body, "WISHUB:hub-loader")
	if type(chunk) ~= "function" then
		appendLog("err", "Loader gagal dikompilasi: " .. tostring(cerr))
		notify("Loader gagal dikompilasi.", "err")
		return false
	end
	local okRun, res, why = pcall(chunk)
	if not okRun then
		appendLog("err", "Error saat menjalankan loader: " .. tostring(res))
		notify("Loader error.", "err")
		refresh()
		return false
	end
	if res ~= true then
		appendLog("err", "Loader berhenti (" .. tostring(why or res) .. ") — panel tidak dijalankan.")
		notify("Loader berhenti: " .. tostring(why or res), "err")
		refresh()
		return false
	end
	appendLog("ok", "Panel " .. m.name .. " dimuat lewat loader.")
	notify("Panel " .. m.name .. " siap.", "ok")
	refresh()
	return true
end

unloadCheat = function(key)
	local cur = currentMap()
	local m = nil
	if key then
		m = MAP_BY_KEY[key]
		if m and cur and cur.key ~= m.key then
			appendLog("err", "Panel " .. m.name .. " bukan untuk map ini.")
			notify("Panel " .. m.name .. " bukan untuk map ini.", "warn")
			return false
		end
	else
		m = cur
	end
	if not m then
		notify("Tidak ada panel WISHUB yang bisa di-unload.", "warn")
		return false
	end
	local done = false
	local fn = ENV[m.cleanup]
	if type(fn) == "function" then
		local ok, err = pcall(fn)
		done = ok
		if not ok then
			appendLog("err", "Cleanup error: " .. tostring(err))
		end
	end
	if
		not done
		and m.key == "hutan"
		and type(ENV.__HutanCheat) == "table"
		and type(ENV.__HutanCheat.unload) == "function"
	then
		local ok, err = pcall(ENV.__HutanCheat.unload)
		done = ok
		if not ok then
			appendLog("err", "Cleanup error: " .. tostring(err))
		end
	end
	if done then
		appendLog("ok", "Panel " .. m.name .. " di-unload.")
		notify("Panel " .. m.name .. " di-unload.", "ok")
	else
		appendLog("warn", "Tidak ada panel " .. m.name .. " yang sedang aktif.")
		notify("Panel " .. m.name .. " tidak sedang aktif.", "warn")
	end
	refresh()
	return done
end

destroyHub = function()
	if not alive then
		return
	end
	alive = false
	for _, conn in ipairs(uisConns) do
		pcall(function()
			if conn and type(conn.Disconnect) == "function" then
				conn:Disconnect()
			end
		end)
	end
	uisConns = {}
	if sound then
		pcall(function()
			if type(sound.Destroy) == "function" then
				sound:Destroy()
			end
		end)
		sound = nil
	end
	if vcDestroy then
		pcall(vcDestroy)
	end
	if hubGui then
		pcall(function()
			hubGui:Destroy()
		end)
		hubGui = nil
	end
	if ENV.__WishubHubCleanup == destroyHub then
		ENV.__WishubHubCleanup = nil
	end
	if type(ENV.__WishubHub) == "table" and ENV.__WishubHub.__token == TOKEN then
		ENV.__WishubHub = nil
	end
end

runCommand = function(raw)
	local line = string.gsub(tostring(raw or ""), "^%s+", "")
	line = string.gsub(line, "%s+$", "")
	if line == "" then
		return false
	end
	appendLog("cmd", "> " .. line)
	local cmd, rest = string.match(line, "^(%S+)%s*(.*)$")
	cmd = string.lower(cmd or "")
	rest = rest or ""
	local arg = string.lower(string.match(rest, "^(%S+)") or "")

	if cmd == "help" or cmd == "bantuan" or cmd == "?" then
		appendLog(
			"info",
			"Perintah: load, unload, status, refresh, clear, hide, open, copy <teks>, theme <nama>, home, cheats, commands, music, settings, vc, exit."
		)
		appendLog(
			"info",
			"Tema: biru, ungu, hijau, emas, merah. Alias: muat, lepas, tema, salin, tutup, buka, beranda, setelan. VC Bypasser: vc [1|2|on|off], vcb, vcbypasser."
		)
		return true
	elseif cmd == "load" or cmd == "muat" then
		local cur = currentMap()
		if not cur then
			appendLog("err", "Map ini belum didukung loader WISHUB.")
			notify("Map ini belum didukung.", "err")
			return false
		end
		return loadCheat(cur.key, true)
	elseif cmd == "unload" or cmd == "lepas" then
		local cur = currentMap()
		if not cur then
			appendLog("err", "Map ini belum didukung loader WISHUB.")
			return false
		end
		return unloadCheat(cur.key)
	elseif cmd == "home" or cmd == "beranda" then
		return switchPage("home")
	elseif cmd == "cheats" or cmd == "cheat" then
		return switchPage("cheats")
	elseif cmd == "commands" or cmd == "cmd" then
		return switchPage("commands")
	elseif cmd == "music" or cmd == "musik" then
		return switchPage("music")
	elseif cmd == "settings" or cmd == "setelan" then
		return switchPage("settings")
	elseif cmd == "theme" or cmd == "tema" then
		if arg == "" then
			appendLog("info", "Tema tersedia: " .. table.concat(THEME_ORDER, ", ") .. ". Pakai: theme <nama>.")
			return true
		end
		if applyTheme(arg) then
			refresh()
			appendLog("ok", "Tema diganti ke " .. THEMES[arg].label .. ".")
			notify("Tema diganti ke " .. THEMES[arg].label .. ".", "info")
			return true
		end
		appendLog("err", "Tema tidak dikenal: " .. arg .. ". Pilihan: " .. table.concat(THEME_ORDER, ", ") .. ".")
		return false
	elseif cmd == "status" or cmd == "info" then
		local cur = currentMap()
		if cur then
			appendLog(
				"info",
				"Map: "
					.. cur.name
					.. " (PlaceId "
					.. tostring(cur.place)
					.. ") — panel "
					.. (panelActive(cur) and "AKTIF" or "OFF")
					.. "."
			)
		else
			appendLog("warn", "Map PlaceId " .. tostring(game.PlaceId) .. " belum didukung loader WISHUB.")
		end
		local shieldOn = type(ENV.__WishubShield) == "table" and type(ENV.__WishubShield.stop) == "function"
		appendLog(
			"info",
			"Tema: "
				.. THEMES[cfg.theme].label
				.. " · hotkey: "
				.. cfg.hotkey
				.. " · shield: "
				.. (shieldOn and "aktif" or "off")
				.. " · halaman: "
				.. currentPage
				.. "."
		)
		return true
	elseif cmd == "refresh" or cmd == "scan" then
		refresh()
		appendLog("ok", "Status dibaca ulang.")
		return true
	elseif cmd == "clear" or cmd == "bersih" then
		clearLog()
		return true
	elseif cmd == "hide" or cmd == "tutup" then
		appendLog("info", "Hub diminimize ke pill. Tekan " .. cfg.hotkey .. " atau klik pill untuk membuka.")
		minimizeHub()
		return true
	elseif cmd == "open" or cmd == "buka" then
		expandHub()
		return true
	elseif cmd == "vc" or cmd == "vcb" or cmd == "vcbypasser" or cmd == "vcb1" or cmd == "vcb2" then
		local want = arg
		if cmd == "vcb1" then
			want = "1"
		elseif cmd == "vcb2" then
			want = "2"
		end
		if want == "1" or want == "v1" then
			toggleVCPanel(true)
			return vcSelectVersion(1)
		elseif want == "2" or want == "v2" then
			toggleVCPanel(true)
			return vcSelectVersion(2)
		elseif want == "off" or want == "tutup" or want == "close" then
			toggleVCPanel(false)
			return true
		elseif want == "on" or want == "buka" or want == "open" then
			toggleVCPanel(true)
			return true
		elseif want == "" or want == "toggle" then
			toggleVCPanel()
			return true
		end
		appendLog("info", "Pakai: vc [1|2|on|off]. Alias: vcb, vcbypasser, vcb1, vcb2.")
		return false
	elseif cmd == "copy" or cmd == "salin" then
		if rest == "" then
			appendLog("err", "Pakai: copy <teks>.")
			return false
		end
		if type(setclipboard) == "function" then
			pcall(setclipboard, rest)
			appendLog("ok", "Disalin ke clipboard: " .. rest)
		else
			appendLog("warn", "setclipboard tidak tersedia di executor ini.")
		end
		return true
	elseif cmd == "exit" or cmd == "keluar" then
		appendLog("info", "Hub ditutup. Jalankan ulang script untuk membuka lagi.")
		destroyHub()
		return true
	end
	appendLog("err", "Perintah tidak dikenal: " .. cmd .. ". Ketik help.")
	return false
end

-- ============================================================
-- INIT
-- ============================================================

local parentGui = resolveParent()
if not parentGui then
	warn("WISHUB Hub: GUI parent tidak tersedia (gethui/PlayerGui). Hub tidak dijalankan.")
	return false, "noparent"
end

local shell = buildShell(parentGui)
content = shell.content
hubHeaderTitle = shell.headerTitle
hubHeaderSub = shell.headerSub
pill = shell.pill.frame
pillKeyLabel = shell.pill.keyLabel

buildToast()
buildHome()
buildCheats()
buildCommands()
buildMusic()
buildSettings()
buildVCPanel()

applyTheme(cfg.theme)

local curInit = currentMap()
selectedKey = curInit and curInit.key or MAPS[1].key

appendLog("info", "WISHUB Hub v" .. HUB_VERSION .. " siap. Ketik help untuk daftar perintah.")
if curInit then
	appendLog(
		"ok",
		"Map terdeteksi: " .. curInit.name .. " (PlaceId " .. tostring(curInit.place) .. "). Cheat siap dimuat."
	)
else
	appendLog("warn", "Map PlaceId " .. tostring(game.PlaceId) .. " belum didukung loader WISHUB.")
end

shell.minBtn.MouseButton1Click:Connect(function()
	minimizeHub()
end)

refresh()
switchPage("home")

if UserInputService then
	trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not alive or gameProcessed then
			return
		end
		local key = input and input.KeyCode
		if not key then
			return
		end
		local want = Enum.KeyCode[cfg.hotkey]
		if want == nil or key ~= want then
			return
		end
		local focused = nil
		if type(UserInputService.GetFocusedTextBox) == "function" then
			local ok, f = pcall(UserInputService.GetFocusedTextBox, UserInputService)
			if ok then
				focused = f
			end
		end
		if focused then
			return
		end
		toggleHub()
	end))
end

local function every(seconds, fn)
	local function step()
		if not alive then
			return
		end
		pcall(fn)
		if alive and type(task) == "table" and type(task.delay) == "function" then
			task.delay(seconds, step)
		end
	end
	if type(task) == "table" and type(task.delay) == "function" then
		task.delay(seconds, step)
	end
end
every(1, refresh)
every(0.25, vcTick)

ENV.__WishubHubCleanup = destroyHub
ENV.__WishubHub = {
	__token = TOKEN,
	version = HUB_VERSION,
	toggle = toggleHub,
	open = expandHub,
	minimize = minimizeHub,
	destroy = destroyHub,
	loadCheat = loadCheat,
	unloadCheat = unloadCheat,
	setTheme = applyTheme,
	runCommand = runCommand,
	refresh = refresh,
	toggleVC = toggleVCPanel,
	executeVC = vcExecute,
	setVCMuted = vcSetMuted,
	selectVCVersion = vcSelectVersion,
}

print(
	"WISHUB Hub v"
		.. HUB_VERSION
		.. ": siap. Map "
		.. shortName(curInit)
		.. " | hotkey "
		.. cfg.hotkey
		.. " | tema "
		.. cfg.theme
)
return true, "wishub-hub"
