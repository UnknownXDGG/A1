if _G.CelestialSyndicateUnload then
	pcall(_G.CelestialSyndicateUnload)
	task.wait(0.2)
end

local OasisUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Mold53/OasisUI/v1.9.1/dist/OasisUI.lua"))()

local Window = OasisUI:CreateWindow({ Title = "Celestial Syndicate", Subtitle = "Universal", Folder = "Zero Mercy Hub" })

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local Stats            = game:GetService("Stats")
local TeleportService  = game:GetService("TeleportService")
local HttpService      = game:GetService("HttpService")
local StarterGui       = game:GetService("StarterGui")
local Lighting         = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local library = Window.Library or OasisUI

local Running   = true
local StartTime = os.time()
local FPS, Ping = 0, 0

local Connections = {}
local function Track(conn)
	if conn then table.insert(Connections, conn) end
	return conn
end

local function trackConn(window, conn)
	if not conn then return end
	if type(Track) == "function" then
		pcall(Track, conn)
	elseif window and window.Maid and type(window.Maid.Give) == "function" then
		pcall(function() window.Maid:Give(conn) end)
	end
end

----------------------------------------------------------------------
-- Ranks & Credit tab (safe even if optional globals like Read/BASE/STAFF are nil)
----------------------------------------------------------------------
local function BuildRanksCredit(window)
	local Players = game:GetService("Players")
	local LocalPlayer = Players.LocalPlayer
	local library = window.Library or OasisUI

	local ranksTab = window:Tab({ Title = "Ranks", Icon = "trophy", Id = "Ranks" })
	local creditTab = window:Tab({ Title = "Credit", Icon = "award", Id = "Credit" })

	local function notify(title, content, kind)
		pcall(function()
			library:Notify({ Title = title, Content = content, Type = kind or "Info", Duration = 3 })
		end)
	end

	local function copyWithToast(text, label)
		if type(setclipboard) == "function" and pcall(setclipboard, text) then
			notify(label or "Copied", "Copied to clipboard.", "Success")
		else
			notify("Copy failed", "Clipboard is not supported.", "Error")
		end
	end

	local function getLevel(minutes)
		return math.min(100, 1 + math.floor((tonumber(minutes) or 0) / 30))
	end

	-- RANKS TAB
	local searchSec = ranksTab:Section({ Title = "Search", Icon = "search", Side = "Left", Id = "ranks/search" })
	local boardSec = ranksTab:Section({ Title = "Leaderboard", Icon = "users", Side = "Left", Id = "ranks/board" })
	local profileSec = ranksTab:Section({ Title = "Profile", Icon = "user-round", Side = "Right", Id = "ranks/profile" })

	local Members, staffIds, savedMinutes = {}, {}, nil
	local selectedMember = nil

	local searchInput = searchSec:Input({
		Title = "Find player",
		Placeholder = "Nickname or @username...",
		Finished = false,
	})

	local profileInfo = profileSec:Label({ Text = "Select a player", Value = "—" })
	local profileRole = profileSec:Label({ Text = "Role", Value = "—" })
	local profileLevel = profileSec:Label({ Text = "Level", Value = "—" })

	local function openProfile(m)
		if not m then return end
		selectedMember = m
		local role = (type(RoleOf) == "function" and RoleOf(m.name)) or "Member"
		profileInfo:SetValue(m.display .. " (@" .. m.name .. ")")
		profileRole:SetValue(role)
		profileLevel:SetValue(m.minutes and ("Lv " .. getLevel(m.minutes) .. " (" .. m.minutes .. "m)") or "—")
	end

	profileSec:Button({
		Title = "Copy profile link",
		Icon = "copy",
		Style = "Primary",
		Callback = function()
			if not selectedMember then
				notify("Profile", "Select a player first.", "Warning")
				return
			end
			copyWithToast("https://www.roblox.com/users/" .. selectedMember.id .. "/profile", "Profile link")
		end,
	})

	local boardDropdown = boardSec:Dropdown({
		Title = "Members",
		Values = {},
		AllowNone = true,
		Placeholder = "Loading members...",
		Search = true,
		Callback = function(value)
			if not value then return end
			local pick = type(value) == "table" and (value.Value or value.Title or value[1]) or value
			for _, m in ipairs(Members) do
				if m.name == pick then
					openProfile(m)
					return
				end
			end
		end,
	})

	local function refreshBoardUI()
		local query = (searchInput and searchInput.Get and (searchInput:Get() or "") or ""):lower():gsub("^@", "")
		local values = {}
		local known = {}

		if type(STAFF) == "table" and type(ROLES) == "table" then
			for _, section in ipairs({ { "Creator", "👑 " }, { "Owner", "⭐ " } }) do
				for _, name in ipairs(STAFF) do
					if ROLES[name] == section[1] then
						local found
						for _, m in ipairs(Members) do
							if m.name == name then found = m break end
						end
						if not found and staffIds[name] then
							found = { id = staffIds[name], name = name, display = name }
						end
						if found then
							known[name] = true
							if query == "" or found.name:lower():find(query, 1, true) or found.display:lower():find(query, 1, true) then
								table.insert(values, {
									Title = section[2] .. found.display,
									Value = found.name,
									Description = "@" .. found.name .. (found.minutes and (" • Lv " .. getLevel(found.minutes)) or ""),
								})
							end
						end
					end
				end
			end
		end

		local rank = 0
		for _, m in ipairs(Members) do
			if not known[m.name] and rank < 100 then
				rank = rank + 1
				if query == "" or m.name:lower():find(query, 1, true) or m.display:lower():find(query, 1, true) then
					table.insert(values, {
						Title = "#" .. rank .. " " .. m.display,
						Value = m.name,
						Description = "@" .. m.name .. " • Lv " .. getLevel(m.minutes),
					})
				end
			end
		end

		pcall(function() boardDropdown:Refresh(values) end)
	end

	local function loadBoard()
		if type(Read) ~= "function" or type(BASE) ~= "string" then return end
		local ok, data = pcall(Read, BASE .. "/members.json")
		if not ok or type(data) ~= "table" then return end
		local list = {}
		for id, m in pairs(data) do
			local uid = tonumber(id)
			if uid and type(m) == "table" and type(m.name) == "string" and m.name:match("^[%w_]+$") then
				local plr = Players:GetPlayerByUserId(uid)
				table.insert(list, {
					id = uid,
					name = m.name,
					display = (plr and plr.DisplayName) or m.name,
					minutes = tonumber(m.minutes) or 0,
				})
			end
		end
		table.sort(list, function(a, b) return a.minutes > b.minutes end)
		Members = list
		refreshBoardUI()
	end

	local function saveMe()
		if type(Read) ~= "function" or type(Request) ~= "function" or type(BASE) ~= "string" or type(StartTime) ~= "number" then return end
		local url = BASE .. "/members/" .. LocalPlayer.UserId .. ".json"
		if not savedMinutes then
			local ok, data = pcall(Read, url)
			if not ok then return end
			savedMinutes = (type(data) == "table" and tonumber(data.minutes)) or 0
		end
		pcall(Request, "PUT", url, {
			name = LocalPlayer.Name,
			display = LocalPlayer.DisplayName,
			minutes = savedMinutes + math.floor((os.time() - StartTime) / 60),
		})
	end

	boardSec:Button({
		Title = "Refresh board",
		Icon = "refresh-cw",
		Callback = loadBoard,
	})

	searchSec:Button({
		Title = "Open profile",
		Icon = "external-link",
		Callback = function()
			local query = ((searchInput and searchInput.Get and searchInput:Get()) or ""):match("^%s*@?(.-)%s*$")
			if query == "" then return end
			local q = query:lower()
			for _, m in ipairs(Members) do
				if m.name:lower() == q or m.display:lower() == q then
					openProfile(m)
					return
				end
			end
			for _, p in ipairs(Players:GetPlayers()) do
				if p.Name:lower() == q or p.DisplayName:lower() == q then
					openProfile({ id = p.UserId, name = p.Name, display = p.DisplayName })
					return
				end
			end
			local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(query) end)
			if ok and id then
				openProfile({ id = id, name = query, display = query })
			else
				notify("Profile", "No user found.", "Warning")
			end
		end,
	})

	if searchInput and searchInput.Changed then
		trackConn(window, searchInput.Changed:Connect(refreshBoardUI))
	end

	-- CREDIT TAB
	local discordLink = (type(DISCORD) == "string" and DISCORD) or "https://discord.gg/gW65gk7tg"

	local function creditSection(title, icon, side, id, rows)
		local sec = creditTab:Section({ Title = title, Icon = icon, Side = side, Id = id })
		for _, r in ipairs(rows) do
			sec:Label({ Text = r[1], Value = r[2] })
		end
		return sec
	end

	local hubSec = creditTab:Section({ Title = "Z E R O  M E R C Y ⚡", Icon = "heart", Side = "Left", Id = "credit/main" })
	hubSec:Label({ Text = "Hub", Value = "Zero Mercy — ZM New Update" })
	hubSec:Label({ Text = "UI Library", Value = "OasisUI v" .. tostring(library.Version) })
	hubSec:Button({
		Title = "Copy Discord invite",
		Icon = "copy",
		Style = "Primary",
		Callback = function() copyWithToast(discordLink, "Discord invite") end,
	})

	creditSection("Leadership 👑", "crown", "Left", "credit/leadership", {
		{ "C R E A T O R",    "Universe_DaddyXD 👑" },
		{ "O W N E R",        "Z M O W N E R_S H A F I ⭐" },
		{ "O W N E R",        "Z M_Z E N E X 🔥" },
	})

	creditSection("Brother 👤", "user", "Left", "credit/brother", {
		{ "B R O T H E R", "C S X_L U F F Y" },
	})

	creditSection("Administrative 😈", "shield", "Right", "credit/admin", {
		{ "Admin",                 "Z M_S A I F" },
		{ "Admin",                 "Z M_KUMAIL" },
		{ "Admin",                 "Z M_L U F F Y" },
		{ "P R E S I D E N T",     "Z M_K A I S E R 💀" },
	})

	creditSection("Leaders 💫", "star", "Right", "credit/leaders", {
		{ "Leader",                "Z M_U M A I R" },
		{ "Leader",                "Z M_A L P H A" },
		{ "Leader",                "Z M_B R A N D" },
		{ "Leader",                "Z M_S H I V" },
		{ "Leader",                "Z M_B U N N Y" },
		{ "Leader",                "Z M_T A L H A" },
		{ "L A D Y  L E A D E R",  "Z M_J A N N A 😝" },
	})

	task.spawn(loadBoard)
	task.spawn(saveMe)

	return ranksTab, creditTab
end

local RanksTab, CreditTab = BuildRanksCredit(Window)

local Tabs = {
	Ranks       = RanksTab,
	Credit      = CreditTab,
	Main        = Window:Tab({ Title = "Main",        Icon = "gauge" }),
	Player      = Window:Tab({ Title = "Player",      Icon = "user" }),
	Teleport    = Window:Tab({ Title = "Teleport",    Icon = "map-pin" }),
	ESP         = Window:Tab({ Title = "ESP",         Icon = "scan-eye" }),
	Visual      = Window:Tab({ Title = "Visual",      Icon = "eye" }),
	Performance = Window:Tab({ Title = "Performance", Icon = "cpu" }),
	Players     = Window:Tab({ Title = "Players",     Icon = "users" }),
	Interface   = Window:Tab({ Title = "Interface",   Icon = "layout-dashboard" }),
	Other       = Window:Tab({ Title = "Other",       Icon = "sparkles" }),
	Shield      = Window:Tab({ Title = "Shield",      Icon = "shield" }),
	Troll       = Window:Tab({ Title = "Troll",       Icon = "skull" }),
	ZmSpammer   = Window:Tab({ Title = "Zm Spammer",  Icon = "message-square" }),
}

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function Notify(title, content, kind, duration)
	pcall(function()
		library:Notify({ Title = title, Content = content, Type = kind or "Info", Duration = duration or 3 })
	end)
end

local function Clipboard(text)
	local write = setclipboard or toclipboard or (syn and syn.write_clipboard)
	if write then
		pcall(write, text)
		return true
	end
	return false
end

local function CopyWithToast(text, label)
	if Clipboard(text) then
		Notify(label or "Copied", "Copied to clipboard.", "Success", 2)
	else
		Notify("Copy failed", "Clipboard is not supported.", "Error")
	end
end

local function HttpFetch(url)
	local req = (syn and syn.request) or request or http_request
	if req then
		local ok, res = pcall(req, { Url = url, Method = "GET" })
		if ok and res and (res.StatusCode == 200 or res.Success) then
			return res.Body
		end
	end
	local ok, body = pcall(function() return game:HttpGet(url) end)
	return ok and body or nil
end

local function FetchJson(url)
	local body = HttpFetch(url)
	if not body then return nil end
	local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
	return ok and data or nil
end

local function GetChar() return LocalPlayer.Character end
local function GetHum()
	local c = GetChar()
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function GetHRP()
	local c = GetChar()
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function GetPing()
	local ok, item = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"] end)
	if not ok or not item then return 0 end
	local okV, value = pcall(function() return item:GetValue() end)
	if okV and tonumber(value) then return math.floor(value + 0.5) end
	okV, value = pcall(function()
		return tonumber(item:GetValueString():gsub(",", "."):match("[%d%.]+"))
	end)
	return (okV and tonumber(value)) and math.floor(value + 0.5) or 0
end

local function GetSpeed()
	local root = GetHRP()
	if not root then return 0 end
	local v = root.AssemblyLinearVelocity
	return math.floor(Vector3.new(v.X, 0, v.Z).Magnitude + 0.5)
end

local function FormatTime(sec)
	sec = math.floor(sec)
	return string.format("%02d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end

-- Section / element wrappers (pass extra field names so the UI picks the ones it knows)
local function Sec(tab, title, icon, side)
	return tab:Section({ Title = title, Icon = icon, Side = side or "Left", Id = title:lower():gsub("%s+", "-") .. "/" .. tostring(math.random(1000, 9999)) })
end

local function unwrap(v)
	if type(v) == "table" then
		return v.Value or v.Title or v.Name or v[1]
	end
	return v
end

local function Toggle(sec, o)
	local cb = o.Callback
	local def = o.Value and true or false
	return sec:Toggle({
		Title = o.Title, Desc = o.Desc, Description = o.Desc, Icon = o.Icon,
		Value = def, Default = def,
		Callback = function(v)
			v = unwrap(v)
			if cb then cb(v and true or false) end
		end,
	})
end

local function Slider(sec, o)
	local cb = o.Callback
	return sec:Slider({
		Title = o.Title, Desc = o.Desc, Description = o.Desc,
		Step = o.Step or 1, Increment = o.Step or 1,
		Min = o.Min, Max = o.Max, Default = o.Default, Value = { Min = o.Min, Max = o.Max, Default = o.Default },
		Callback = function(v)
			v = tonumber(unwrap(v))
			if v and cb then cb(v) end
		end,
	})
end

local function Dropdown(sec, o)
	local cb = o.Callback
	return sec:Dropdown({
		Title = o.Title, Values = o.Values or {}, Value = o.Value, Default = o.Value,
		AllowNone = o.AllowNone, Placeholder = o.Placeholder, Search = o.Search,
		Callback = function(v)
			v = unwrap(v)
			if cb then cb(v) end
		end,
	})
end

local function Button(sec, o)
	return sec:Button({ Title = o.Title, Desc = o.Desc, Description = o.Desc, Icon = o.Icon, Style = o.Style, Callback = o.Callback })
end

local function SetLabel(lbl, v)
	if lbl then pcall(function() lbl:SetValue(v) end) end
end

----------------------------------------------------------------------
-- State
----------------------------------------------------------------------
local NotifyJoins    = true
local OverlayEnabled = true
local CleanScreen    = false
local AutoRejoin     = false
local ShowSpeed      = false
local AfkConnection  = nil
local AfkCount       = 0
local Camera         = workspace.CurrentCamera
local DefaultFOV     = Camera and Camera.FieldOfView or 70
local JoinLog        = {}
local NamesHidden    = false

local Move = {
	WalkSpeedOn = false, WalkSpeed = 16,
	JumpOn      = false, JumpValue = 50,
	InfJump     = false,
	Fly         = false, FlySpeed  = 60,
	Noclip      = false,
	AutoJump    = false,
	Spin        = false, SpinSpeed = 5,
	Freeze      = false,
	ClickTP     = false,
	AntiVoid    = false,
	LastSafePos = nil,
}
local Esp = { Names = false, Highlight = false }
local DefaultGravity = workspace.Gravity
local OriginalLighting = {
	Brightness    = Lighting.Brightness,
	ClockTime     = Lighting.ClockTime,
	FogEnd        = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient       = Lighting.Ambient,
}
local Waypoints = {}

-- FPS counter
do
	local frames, elapsed = 0, 0
	Track(RunService.RenderStepped:Connect(function(dt)
		frames  += 1
		elapsed += dt
		if elapsed >= 0.5 then
			FPS = math.floor(frames / elapsed + 0.5)
			frames, elapsed = 0, 0
		end
	end))
end

-- Server history (for "Return to previous server")
local HISTORY_FILE = "CelestialSyndicate/history.json"
local History = {}
local function LoadHistory()
	pcall(function()
		if isfile and isfile(HISTORY_FILE) then
			local data = HttpService:JSONDecode(readfile(HISTORY_FILE))
			if type(data) == "table" then History = data end
		end
	end)
end
local function SaveHistory()
	pcall(function()
		if writefile then
			if makefolder and not (isfolder and isfolder("CelestialSyndicate")) then
				makefolder("CelestialSyndicate")
			end
			writefile(HISTORY_FILE, HttpService:JSONEncode(History))
		end
	end)
end
local function PushHistory()
	if game.JobId == "" then return end
	table.insert(History, 1, { jobId = game.JobId, placeId = game.PlaceId, time = os.time() })
	while #History > 10 do table.remove(History) end
	SaveHistory()
end
LoadHistory()

----------------------------------------------------------------------
-- On-screen overlay + crosshair
----------------------------------------------------------------------
local function GuiParent()
	return (gethui and gethui()) or game:GetService("CoreGui")
end

pcall(function()
	local old = GuiParent():FindFirstChild("CS_Overlay")
	if old then old:Destroy() end
	local old2 = GuiParent():FindFirstChild("CS_Crosshair")
	if old2 then old2:Destroy() end
end)

local Overlay = Instance.new("ScreenGui")
Overlay.Name = "CS_Overlay"
Overlay.ResetOnSpawn = false
Overlay.IgnoreGuiInset = true
Overlay.DisplayOrder = 999

local Box = Instance.new("Frame")
Box.AnchorPoint = Vector2.new(0.5, 0)
Box.Position = UDim2.new(0.5, 0, 0, 6)
Box.Size = UDim2.fromOffset(230, 28)
Box.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
Box.BackgroundTransparency = 0.2
Box.BorderSizePixel = 0
Box.Parent = Overlay
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = Box
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(90, 90, 105)
	s.Transparency = 0.5
	s.Parent = Box
end
local OverlayLabel = Instance.new("TextLabel")
OverlayLabel.BackgroundTransparency = 1
OverlayLabel.Size = UDim2.fromScale(1, 1)
OverlayLabel.Font = Enum.Font.GothamBold
OverlayLabel.TextSize = 14
OverlayLabel.TextColor3 = Color3.fromRGB(240, 240, 245)
OverlayLabel.Text = "FPS --  ·  PING --"
OverlayLabel.Parent = Box
if not pcall(function() Overlay.Parent = GuiParent() end) then
	Overlay.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local function SyncOverlay()
	Box.Visible = OverlayEnabled and not CleanScreen
end

local Cross = Instance.new("ScreenGui")
Cross.Name = "CS_Crosshair"
Cross.ResetOnSpawn = false
Cross.IgnoreGuiInset = true
Cross.DisplayOrder = 998
Cross.Enabled = false
pcall(function() Cross.Parent = GuiParent() end)
if not Cross.Parent then Cross.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local CrossColor = Color3.fromRGB(255, 255, 255)
local CrossSize  = 8
local CrossStyle = "Cross"
local CrossParts = {}
local function RebuildCrosshair()
	for _, p in ipairs(CrossParts) do p:Destroy() end
	table.clear(CrossParts)
	local function part(w, h, dx, dy)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.new(0.5, dx, 0.5, dy)
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = CrossColor
		f.BorderSizePixel = 0
		f.Parent = Cross
		table.insert(CrossParts, f)
		return f
	end
	if CrossStyle == "Dot" then
		local d = part(CrossSize, CrossSize, 0, 0)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = d
	else
		local gap, len, thick = 4, CrossSize, 2
		part(len, thick, -(gap + len // 2), 0)
		part(len, thick,  (gap + len // 2), 0)
		part(thick, len, 0, -(gap + len // 2))
		part(thick, len, 0,  (gap + len // 2))
	end
end
RebuildCrosshair()

----------------------------------------------------------------------
-- Movement logic
----------------------------------------------------------------------
local function ApplyMovement()
	local hum = GetHum()
	if not hum then return end
	if Move.WalkSpeedOn then hum.WalkSpeed = Move.WalkSpeed end
	if Move.JumpOn then
		if hum.UseJumpPower then hum.JumpPower = Move.JumpValue
		else hum.JumpHeight = Move.JumpValue end
	end
end

local function ResetMovement()
	local hum = GetHum()
	if hum then
		hum.WalkSpeed = 16
		if hum.UseJumpPower then hum.JumpPower = 50 else hum.JumpHeight = 7.2 end
	end
end

Track(LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	if Running then ApplyMovement() end
end))

Track(UserInputService.JumpRequest:Connect(function()
	if Running and Move.InfJump then
		local hum = GetHum()
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end))

local flyBV, flyGyro
local function StopFly()
	if flyBV then flyBV:Destroy() flyBV = nil end
	if flyGyro then flyGyro:Destroy() flyGyro = nil end
	local hum = GetHum()
	if hum then hum.PlatformStand = false end
end

Track(RunService.RenderStepped:Connect(function()
	if not Running or not Move.Fly then return end
	local hrp, hum = GetHRP(), GetHum()
	if not hrp or not hum then return end
	if not flyBV or flyBV.Parent ~= hrp then
		StopFly()
		flyBV = Instance.new("BodyVelocity")
		flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
		flyBV.Velocity = Vector3.zero
		flyBV.Parent = hrp
		flyGyro = Instance.new("BodyGyro")
		flyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
		flyGyro.P = 9e4
		flyGyro.Parent = hrp
		hum.PlatformStand = true
	end
	local cam = workspace.CurrentCamera
	local dir = Vector3.zero
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
	flyBV.Velocity = (dir.Magnitude > 0 and dir.Unit or Vector3.zero) * Move.FlySpeed
	flyGyro.CFrame = cam.CFrame
end))

local NoclipParts = {}
local noclipDescConn
local function HookNoclipCache(char)
	table.clear(NoclipParts)
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then table.insert(NoclipParts, part) end
	end
	if noclipDescConn then noclipDescConn:Disconnect() end
	noclipDescConn = Track(char.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then table.insert(NoclipParts, d) end
	end))
end
if GetChar() then HookNoclipCache(GetChar()) end
Track(LocalPlayer.CharacterAdded:Connect(function(char)
	task.wait(0.3)
	if Running then HookNoclipCache(char) end
end))
Track(RunService.Stepped:Connect(function()
	if not Running or not Move.Noclip then return end
	for _, part in ipairs(NoclipParts) do
		if part.Parent and part.CanCollide then part.CanCollide = false end
	end
end))

local spinBAV
local function SetSpin(state)
	Move.Spin = state
	if spinBAV then spinBAV:Destroy() spinBAV = nil end
	if state then
		local hrp = GetHRP()
		if hrp then
			spinBAV = Instance.new("BodyAngularVelocity")
			spinBAV.MaxTorque = Vector3.new(0, 9e9, 0)
			spinBAV.AngularVelocity = Vector3.new(0, Move.SpinSpeed, 0)
			spinBAV.Parent = hrp
		end
	end
end

task.spawn(function()
	while Running do
		task.wait(1)
		local hrp, hum = GetHRP(), GetHum()
		if hrp and hum and hum.FloorMaterial ~= Enum.Material.Air then
			Move.LastSafePos = hrp.CFrame
		end
	end
end)

Track(RunService.Heartbeat:Connect(function()
	if not Running or not Move.AntiVoid then return end
	local hrp = GetHRP()
	if hrp and hrp.Position.Y < (workspace.FallenPartsDestroyHeight or -500) + 50 then
		if Move.LastSafePos then
			hrp.CFrame = Move.LastSafePos + Vector3.new(0, 5, 0)
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	end
end))

-- single auto-jump loop
task.spawn(function()
	while Running do
		task.wait(0.5)
		if Move.AutoJump then
			local hum = GetHum()
			if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		end
	end
end)

----------------------------------------------------------------------
-- ESP logic
----------------------------------------------------------------------
local EspObjects = {}
local function RemoveEsp(player)
	local obj = EspObjects[player]
	if obj then
		if obj.highlight then pcall(function() obj.highlight:Destroy() end) end
		if obj.billboard then pcall(function() obj.billboard:Destroy() end) end
		EspObjects[player] = nil
	end
end

local function CreateEsp(player)
	if player == LocalPlayer then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	RemoveEsp(player)
	local obj = {}
	if Esp.Highlight then
		local hl = Instance.new("Highlight")
		hl.FillColor = Color3.fromRGB(255, 80, 80)
		hl.OutlineColor = Color3.fromRGB(255, 255, 255)
		hl.FillTransparency = 0.6
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Adornee = char
		hl.Parent = char
		obj.highlight = hl
	end
	if Esp.Names then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(0, 200, 0, 40)
		bb.StudsOffset = Vector3.new(0, 3, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = hrp
		bb.Parent = hrp
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
		label.TextStrokeTransparency = 0.3
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Name = "ESPLabel"
		label.Parent = bb
		obj.billboard = bb
	end
	EspObjects[player] = obj
end

local function RefreshAllEsp()
	for _, p in ipairs(Players:GetPlayers()) do
		if Esp.Names or Esp.Highlight then CreateEsp(p) else RemoveEsp(p) end
	end
end

local function ClearAllEsp()
	for player in pairs(EspObjects) do RemoveEsp(player) end
end

Track(RunService.Heartbeat:Connect(function()
	if not Running or not Esp.Names then return end
	local myHRP = GetHRP()
	if not myHRP then return end
	for player, obj in pairs(EspObjects) do
		if obj.billboard and obj.billboard.Parent then
			local label = obj.billboard:FindFirstChild("ESPLabel")
			local tHRP = obj.billboard.Adornee
			if label and tHRP then
				local dist = math.floor((tHRP.Position - myHRP.Position).Magnitude)
				label.Text = player.DisplayName .. " [" .. dist .. "m]"
			end
		end
	end
end))

local function HookEspRespawn(p)
	Track(p.CharacterAdded:Connect(function()
		task.wait(1)
		if Running and (Esp.Names or Esp.Highlight) then CreateEsp(p) end
	end))
end
for _, p in ipairs(Players:GetPlayers()) do
	if p ~= LocalPlayer then HookEspRespawn(p) end
end

----------------------------------------------------------------------
-- Server helpers
----------------------------------------------------------------------
local function Rejoin()
	local ok, err = pcall(function()
		if #Players:GetPlayers() <= 1 then
			TeleportService:Teleport(game.PlaceId, LocalPlayer)
		else
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
		end
	end)
	if not ok then Notify("Error", tostring(err), "Error", 5) end
end

local HopMinPlayers = 0
local function ServerHop()
	local url = "https://games.roblox.com/v1/games/" .. game.PlaceId
		.. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
	local data = FetchJson(url)
	if not data or not data.data then
		Notify("Error", "Could not fetch the server list", "Error", 4)
		return
	end
	local candidates = {}
	for _, server in ipairs(data.data) do
		if server.id ~= game.JobId and server.playing and server.maxPlayers
			and server.playing < server.maxPlayers
			and server.playing >= HopMinPlayers then
			table.insert(candidates, server.id)
		end
	end
	if #candidates == 0 then
		Notify("Empty", "No servers matching the filter", "Warning", 4)
		return
	end
	PushHistory()
	Notify("Server Hop", "Jumping to another server...", "Info", 3)
	TeleportService:TeleportToPlaceInstance(game.PlaceId, candidates[math.random(1, #candidates)], LocalPlayer)
end

local function ReturnToPrevious()
	local prev = History[1]
	if not prev then
		Notify("History", "No previous server recorded", "Warning", 3)
		return
	end
	if prev.jobId == game.JobId then
		table.remove(History, 1)
		prev = History[1]
		if not prev then
			Notify("History", "No previous server recorded", "Warning", 3)
			return
		end
	end
	Notify("History", "Returning to previous server...", "Info", 3)
	local ok = pcall(function()
		TeleportService:TeleportToPlaceInstance(prev.placeId, prev.jobId, LocalPlayer)
	end)
	if not ok then Notify("Error", "That server is probably gone", "Error", 4) end
end

local function Respawn()
	local char = GetChar()
	if not char then
		Notify("No character", "Wait for the respawn", "Warning", 3)
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.Health = 0 else pcall(function() char:BreakJoints() end) end
end

local function SetNamesHidden(state)
	NamesHidden = state
	for _, plr in ipairs(Players:GetPlayers()) do
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum.DisplayDistanceType = state
					and Enum.HumanoidDisplayDistanceType.None
					or Enum.HumanoidDisplayDistanceType.Viewer
			end)
		end
	end
end

----------------------------------------------------------------------
-- MAIN
----------------------------------------------------------------------
local statsSec = Sec(Tabs.Main, "Stats", "activity", "Left")
local fpsLabel    = statsSec:Label({ Text = "FPS / Ping", Value = "--" })
local serverLabel = statsSec:Label({ Text = "Server", Value = "--" })
Toggle(statsSec, {
	Title = "On-screen overlay", Desc = "FPS and ping counter on top of the game", Icon = "monitor", Value = true,
	Callback = function(state) OverlayEnabled = state SyncOverlay() end,
})
Toggle(statsSec, {
	Title = "Show speed in overlay", Desc = "Horizontal speed of your character (studs/s)", Icon = "gauge", Value = false,
	Callback = function(state)
		ShowSpeed = state
		Box.Size = UDim2.fromOffset(state and 300 or 230, 28)
	end,
})

local gameSec = Sec(Tabs.Main, "This game", "info", "Right")
local gName    = gameSec:Label({ Text = "Name", Value = "—" })
local gCreator = gameSec:Label({ Text = "Creator", Value = "—" })
local gPlaying = gameSec:Label({ Text = "Playing now", Value = "—" })
local gVisits  = gameSec:Label({ Text = "Visits", Value = "—" })
local gCreated = gameSec:Label({ Text = "Created", Value = "—" })
Button(gameSec, {
	Title = "Load game info", Icon = "download",
	Callback = function()
		task.spawn(function()
			local data = FetchJson("https://games.roblox.com/v1/games?universeIds=" .. game.GameId)
			local g = data and data.data and data.data[1]
			if not g then
				Notify("Error", "Could not load game info", "Error", 3)
				return
			end
			SetLabel(gName, tostring(g.name))
			SetLabel(gCreator, tostring(g.creator and g.creator.name or "?"))
			SetLabel(gPlaying, tostring(g.playing or "?"))
			SetLabel(gVisits, tostring(g.visits or "?"))
			SetLabel(gCreated, tostring(g.created and g.created:sub(1, 10) or "?"))
		end)
	end,
})

local serverSec = Sec(Tabs.Main, "Server", "server", "Left")
Button(serverSec, {
	Title = "Rejoin", Desc = "Reconnect to this same server", Icon = "refresh-cw",
	Callback = function()
		Notify("Rejoin", "Reconnecting...", "Info", 2)
		PushHistory()
		task.wait(0.3)
		Rejoin()
	end,
})
Button(serverSec, { Title = "Server Hop", Desc = "Teleport to a random different server", Icon = "shuffle", Callback = ServerHop })
Slider(serverSec, {
	Title = "Hop filter: minimum players", Desc = "0 = any server, higher = livelier servers",
	Min = 0, Max = 30, Default = 0, Step = 1,
	Callback = function(v) HopMinPlayers = v end,
})
Button(serverSec, {
	Title = "Return to previous server", Desc = "Go back to where you were before the last hop",
	Icon = "undo-2", Callback = ReturnToPrevious,
})

----------------------------------------------------------------------
-- PLAYER
----------------------------------------------------------------------
local moveSec = Sec(Tabs.Player, "Movement", "footprints", "Left")
Toggle(moveSec, {
	Title = "WalkSpeed", Desc = "Custom walking speed", Icon = "footprints", Value = false,
	Callback = function(state)
		Move.WalkSpeedOn = state
		if state then ApplyMovement() else ResetMovement() if Move.JumpOn then ApplyMovement() end end
	end,
})
Slider(moveSec, {
	Title = "Speed", Min = 16, Max = 300, Default = 16, Step = 1,
	Callback = function(v) Move.WalkSpeed = v if Move.WalkSpeedOn then ApplyMovement() end end,
})
Toggle(moveSec, {
	Title = "Jump (Power/Height)", Desc = "Custom jump strength", Icon = "arrow-up", Value = false,
	Callback = function(state)
		Move.JumpOn = state
		if state then ApplyMovement() else ResetMovement() if Move.WalkSpeedOn then ApplyMovement() end end
	end,
})
Slider(moveSec, {
	Title = "Jump strength", Min = 50, Max = 500, Default = 50, Step = 1,
	Callback = function(v) Move.JumpValue = v if Move.JumpOn then ApplyMovement() end end,
})
Toggle(moveSec, {
	Title = "Infinite Jump", Desc = "Jump again while in the air", Icon = "chevrons-up", Value = false,
	Callback = function(state) Move.InfJump = state end,
})

local flightSec = Sec(Tabs.Player, "Flight", "feather", "Right")
Toggle(flightSec, {
	Title = "Fly (WASD + Space/Ctrl)", Desc = "Camera-relative flight", Icon = "feather", Value = false,
	Callback = function(state)
		Move.Fly = state
		if not state then StopFly() end
	end,
})
Slider(flightSec, {
	Title = "Fly speed", Min = 10, Max = 300, Default = 60, Step = 5,
	Callback = function(v) Move.FlySpeed = v end,
})
Toggle(flightSec, {
	Title = "Noclip", Desc = "Walk through walls", Icon = "ghost", Value = false,
	Callback = function(state) Move.Noclip = state end,
})

local miscSec = Sec(Tabs.Player, "Misc", "sparkles", "Right")
Toggle(miscSec, {
	Title = "Auto Jump", Desc = "Jumps automatically every half a second", Icon = "repeat", Value = false,
	Callback = function(state) Move.AutoJump = state end,
})
Toggle(miscSec, {
	Title = "Spin", Desc = "Character keeps rotating", Icon = "rotate-cw", Value = false,
	Callback = SetSpin,
})
Slider(miscSec, {
	Title = "Spin speed", Min = 1, Max = 50, Default = 5, Step = 1,
	Callback = function(v)
		Move.SpinSpeed = v
		if spinBAV then spinBAV.AngularVelocity = Vector3.new(0, v, 0) end
	end,
})
Toggle(miscSec, {
	Title = "Freeze", Desc = "Anchor the character in place", Icon = "snowflake", Value = false,
	Callback = function(state)
		Move.Freeze = state
		local hrp = GetHRP()
		if hrp then hrp.Anchored = state end
	end,
})
Button(miscSec, {
	Title = "Sit / stand up", Icon = "armchair",
	Callback = function()
		local hum = GetHum()
		if hum then hum.Sit = not hum.Sit end
	end,
})
Button(miscSec, {
	Title = "Reset movement", Desc = "Restore default speed and jump", Icon = "rotate-ccw",
	Callback = function()
		Move.WalkSpeedOn, Move.JumpOn = false, false
		ResetMovement()
		Notify("Celestial Syndicate", "Movement reset", "Success", 2)
	end,
})

----------------------------------------------------------------------
-- TELEPORT
----------------------------------------------------------------------
local tpPlayersSec = Sec(Tabs.Teleport, "To players", "locate", "Left")
local selectedPlayer = nil
local function PlayerNames()
	local names = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then table.insert(names, p.Name) end
	end
	return names
end
local playerDropdown = Dropdown(tpPlayersSec, {
	Title = "Select player", Values = PlayerNames(), Search = true, AllowNone = true,
	Callback = function(option) selectedPlayer = option end,
})
Button(tpPlayersSec, {
	Title = "Refresh player list", Icon = "refresh-cw",
	Callback = function()
		pcall(function() playerDropdown:Refresh(PlayerNames()) end)
		Notify("Celestial Syndicate", "List refreshed", "Success", 2)
	end,
})
local function TpToPlayer(name)
	local target = Players:FindFirstChild(name)
	local myHRP = GetHRP()
	if target and target.Character and myHRP then
		local tHRP = target.Character:FindFirstChild("HumanoidRootPart")
		if tHRP then
			myHRP.CFrame = tHRP.CFrame * CFrame.new(0, 0, 3)
			return true
		end
	end
	return false
end
Button(tpPlayersSec, {
	Title = "TP to selected player", Icon = "locate",
	Callback = function()
		if selectedPlayer and TpToPlayer(selectedPlayer) then
			Notify("Celestial Syndicate", "Teleported to " .. selectedPlayer, "Success", 2)
		else
			Notify("Celestial Syndicate", "Player not found", "Warning", 3)
		end
	end,
})
Button(tpPlayersSec, {
	Title = "TP to random player", Icon = "dices",
	Callback = function()
		local list = PlayerNames()
		if #list > 0 then TpToPlayer(list[math.random(1, #list)]) end
	end,
})

local posSec = Sec(Tabs.Teleport, "Positioning", "mouse-pointer-click", "Right")
Toggle(posSec, {
	Title = "Click TP", Desc = "Ctrl + LMB = teleport to the clicked spot", Icon = "mouse-pointer-click", Value = false,
	Callback = function(state) Move.ClickTP = state end,
})
local Mouse = LocalPlayer:GetMouse()
Track(Mouse.Button1Down:Connect(function()
	if Running and Move.ClickTP and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
		local hrp = GetHRP()
		if hrp and Mouse.Hit then
			hrp.CFrame = CFrame.new(Mouse.Hit.Position + Vector3.new(0, 4, 0))
		end
	end
end))
Button(posSec, {
	Title = "TP forward 10 studs", Icon = "arrow-right",
	Callback = function()
		local hrp = GetHRP()
		if hrp then hrp.CFrame = hrp.CFrame * CFrame.new(0, 0, -10) end
	end,
})

local wpSec = Sec(Tabs.Teleport, "Waypoints", "bookmark", "Right")
local waypointName = "spot1"
local selectedWaypoint = nil
local waypointDropdown
wpSec:Input({
	Title = "Waypoint name", Value = "spot1", Placeholder = "Enter a name...",
	Callback = function(text)
		text = unwrap(text)
		if type(text) == "string" and text ~= "" then waypointName = text end
	end,
})
Button(wpSec, {
	Title = "Save waypoint", Desc = "Remember the current position", Icon = "bookmark",
	Callback = function()
		local hrp = GetHRP()
		if hrp then
			Waypoints[waypointName] = hrp.CFrame
			local names = {}
			for n in pairs(Waypoints) do table.insert(names, n) end
			table.sort(names)
			pcall(function() waypointDropdown:Refresh(names) end)
			Notify("Celestial Syndicate", "Saved: " .. waypointName, "Success", 2)
		end
	end,
})
waypointDropdown = Dropdown(wpSec, {
	Title = "Select waypoint", Values = {}, AllowNone = true,
	Callback = function(option) selectedWaypoint = option end,
})
Button(wpSec, {
	Title = "TP to waypoint", Icon = "map-pin",
	Callback = function()
		local hrp = GetHRP()
		if hrp and selectedWaypoint and Waypoints[selectedWaypoint] then
			hrp.CFrame = Waypoints[selectedWaypoint]
		end
	end,
})
Button(wpSec, {
	Title = "Delete all waypoints", Icon = "trash-2",
	Callback = function()
		table.clear(Waypoints)
		selectedWaypoint = nil
		pcall(function() waypointDropdown:Refresh({}) end)
	end,
})

----------------------------------------------------------------------
-- ESP
----------------------------------------------------------------------
local espSec = Sec(Tabs.ESP, "Players", "scan-eye", "Left")
Toggle(espSec, {
	Title = "Names + distance", Desc = "Nickname and distance above heads", Icon = "tag", Value = false,
	Callback = function(state) Esp.Names = state RefreshAllEsp() end,
})
Toggle(espSec, {
	Title = "Highlight", Desc = "Players visible through walls", Icon = "lightbulb", Value = false,
	Callback = function(state) Esp.Highlight = state RefreshAllEsp() end,
})
Button(espSec, {
	Title = "Refresh ESP", Icon = "refresh-cw",
	Callback = function()
		RefreshAllEsp()
		Notify("Celestial Syndicate", "ESP refreshed", "Success", 2)
	end,
})

----------------------------------------------------------------------
-- VISUAL
----------------------------------------------------------------------
local crossSec = Sec(Tabs.Visual, "Crosshair", "crosshair", "Left")
Toggle(crossSec, {
	Title = "Custom crosshair", Desc = "Cosmetic overlay in the middle of the screen", Icon = "crosshair", Value = false,
	Callback = function(state) Cross.Enabled = state end,
})
Dropdown(crossSec, {
	Title = "Style", Values = { "Cross", "Dot" }, Value = "Cross",
	Callback = function(style)
		if style then CrossStyle = style RebuildCrosshair() end
	end,
})
Slider(crossSec, {
	Title = "Size", Min = 4, Max = 20, Default = 8, Step = 1,
	Callback = function(v) CrossSize = v RebuildCrosshair() end,
})
Dropdown(crossSec, {
	Title = "Color", Values = { "White", "Red", "Green", "Cyan", "Yellow", "Magenta" }, Value = "White",
	Callback = function(name)
		CrossColor = ({
			White   = Color3.fromRGB(255, 255, 255),
			Red     = Color3.fromRGB(255, 70, 70),
			Green   = Color3.fromRGB(80, 255, 120),
			Cyan    = Color3.fromRGB(80, 220, 255),
			Yellow  = Color3.fromRGB(255, 230, 80),
			Magenta = Color3.fromRGB(255, 90, 220),
		})[name] or Color3.new(1, 1, 1)
		RebuildCrosshair()
	end,
})

local camSec = Sec(Tabs.Visual, "Camera", "camera", "Left")
Slider(camSec, {
	Title = "Field of view", Desc = "Default is 70", Min = 40, Max = 120, Default = math.floor(DefaultFOV), Step = 1,
	Callback = function(v) pcall(function() workspace.CurrentCamera.FieldOfView = v end) end,
})
Button(camSec, {
	Title = "Reset FOV", Icon = "rotate-ccw",
	Callback = function() pcall(function() workspace.CurrentCamera.FieldOfView = DefaultFOV end) end,
})
Button(camSec, {
	Title = "Unlock zoom", Desc = "Remove the camera zoom-out limit", Icon = "zoom-out",
	Callback = function()
		LocalPlayer.CameraMaxZoomDistance = math.huge
		Notify("Celestial Syndicate", "Zoom unlocked", "Success", 2)
	end,
})

local worldSec = Sec(Tabs.Visual, "Lighting & world", "sun", "Right")
Toggle(worldSec, {
	Title = "Fullbright", Desc = "Maximum brightness, no darkness", Icon = "sun", Value = false,
	Callback = function(state)
		if state then
			Lighting.Brightness    = 2
			Lighting.ClockTime     = 14
			Lighting.GlobalShadows = false
			Lighting.Ambient       = Color3.fromRGB(178, 178, 178)
		else
			Lighting.Brightness    = OriginalLighting.Brightness
			Lighting.ClockTime     = OriginalLighting.ClockTime
			Lighting.GlobalShadows = OriginalLighting.GlobalShadows
			Lighting.Ambient       = OriginalLighting.Ambient
		end
	end,
})
Toggle(worldSec, {
	Title = "No Fog", Desc = "Remove fog", Icon = "cloud-off", Value = false,
	Callback = function(state) Lighting.FogEnd = state and 1e9 or OriginalLighting.FogEnd end,
})
Slider(worldSec, {
	Title = "Time of day", Min = 0, Max = 24, Default = math.floor(OriginalLighting.ClockTime), Step = 1,
	Callback = function(v) Lighting.ClockTime = v end,
})
Slider(worldSec, {
	Title = "Gravity", Desc = "Default is 196", Min = 0, Max = 350, Default = math.floor(DefaultGravity), Step = 5,
	Callback = function(v) workspace.Gravity = v end,
})

local shotSec = Sec(Tabs.Visual, "Screenshot mode", "camera", "Right")
Toggle(shotSec, {
	Title = "Hide player names", Desc = "Hides nametags above characters (client-side)", Icon = "venetian-mask", Value = false,
	Callback = SetNamesHidden,
})
Button(shotSec, {
	Title = "Screenshot mode: everything off",
	Desc = "Hides Roblox UI, this hub, overlay and nametags for 5 seconds", Icon = "camera",
	Callback = function()
		local namesWere = NamesHidden
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
		pcall(function() StarterGui:SetCore("TopbarEnabled", false) end)
		SetNamesHidden(true)
		Box.Visible = false
		Cross.Enabled = false
		pcall(function() Window:ToggleUI() end)
		task.delay(5, function()
			if not Running then return end
			pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, not CleanScreen) end)
			pcall(function() StarterGui:SetCore("TopbarEnabled", not CleanScreen) end)
			SetNamesHidden(namesWere)
			SyncOverlay()
			pcall(function() Window:ToggleUI() end)
			Notify("Screenshot mode", "Back to normal", "Info", 2)
		end)
	end,
})

----------------------------------------------------------------------
-- PERFORMANCE
----------------------------------------------------------------------
local Saved = {}
local SavedCaptured = false
local function CaptureDefaults()
	if SavedCaptured then return end
	SavedCaptured = true
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	pcall(function()
		Saved.Quality       = settings().Rendering.QualityLevel
		Saved.GlobalShadows = Lighting.GlobalShadows
		Saved.FogEnd        = Lighting.FogEnd
		if terrain then
			Saved.WaveSize     = terrain.WaterWaveSize
			Saved.WaveSpeed    = terrain.WaterWaveSpeed
			Saved.Reflectance  = terrain.WaterReflectance
			Saved.Transparency = terrain.WaterTransparency
			Saved.Decoration   = terrain.Decoration
		end
	end)
end

local function ApplyPreset(name)
	if not name then return end
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	CaptureDefaults()
	if name == "Default" then
		pcall(function() settings().Rendering.QualityLevel = Saved.Quality or Enum.QualityLevel.Automatic end)
		pcall(function()
			if Saved.GlobalShadows ~= nil then Lighting.GlobalShadows = Saved.GlobalShadows end
			if Saved.FogEnd then Lighting.FogEnd = Saved.FogEnd end
		end)
		if terrain then
			pcall(function()
				terrain.WaterWaveSize     = Saved.WaveSize or 0.15
				terrain.WaterWaveSpeed    = Saved.WaveSpeed or 10
				terrain.WaterReflectance  = Saved.Reflectance or 1
				terrain.WaterTransparency = Saved.Transparency or 0.3
				if Saved.Decoration ~= nil then terrain.Decoration = Saved.Decoration end
			end)
		end
		Notify("Graphics", "Restored defaults", "Success", 2)
		return
	end
	local level = (name == "Ultra Low") and Enum.QualityLevel.Level01
		or (name == "Low") and Enum.QualityLevel.Level03
		or Enum.QualityLevel.Level07
	pcall(function() settings().Rendering.QualityLevel = level end)
	if name == "Ultra Low" or name == "Low" then
		pcall(function()
			Lighting.GlobalShadows = false
			if name == "Ultra Low" then Lighting.FogEnd = 9e9 end
		end)
		if terrain and name == "Ultra Low" then
			pcall(function()
				terrain.WaterWaveSize     = 0
				terrain.WaterWaveSpeed    = 0
				terrain.WaterReflectance  = 0
				terrain.WaterTransparency = 0
				terrain.Decoration        = false
			end)
		end
	end
	Notify("Graphics", name .. " applied", "Success", 2)
end

local gfxSec = Sec(Tabs.Performance, "Graphics", "cpu", "Left")
Dropdown(gfxSec, {
	Title = "Quality preset", Values = { "Default", "Medium", "Low", "Ultra Low" }, Value = "Default",
	Callback = ApplyPreset,
})
Toggle(gfxSec, {
	Title = "Disable particles", Desc = "Turns off emitters, trails, smoke, fire (new ones too)", Icon = "sparkles", Value = false,
	Callback = function(state)
		local classes = { "ParticleEmitter", "Trail", "Smoke", "Fire", "Sparkles" }
		local function isEffect(v)
			for _, c in ipairs(classes) do
				if v:IsA(c) then return true end
			end
			return false
		end
		if state then
			task.spawn(function()
				local n = 0
				for _, v in ipairs(workspace:GetDescendants()) do
					n += 1
					if n % 800 == 0 then task.wait() end
					if isEffect(v) then pcall(function() v.Enabled = false end) end
				end
			end)
			if Saved.ParticleConn then Saved.ParticleConn:Disconnect() end
			Saved.ParticleConn = Track(workspace.DescendantAdded:Connect(function(v)
				if isEffect(v) then pcall(function() v.Enabled = false end) end
			end))
		else
			if Saved.ParticleConn then
				Saved.ParticleConn:Disconnect()
				Saved.ParticleConn = nil
			end
			Notify("Particles", "New effects allowed again. Existing ones stay off until rejoin.", "Info", 4)
		end
	end,
})

local stripArmed = false
local function StripTextures()
	task.spawn(function()
		local char = GetChar()
		local count = 0
		for _, v in ipairs(workspace:GetDescendants()) do
			count += 1
			if count % 700 == 0 then task.wait() end
			if char and v:IsDescendantOf(char) then continue end
			pcall(function()
				if v:IsA("BasePart") then
					v.Material    = Enum.Material.SmoothPlastic
					v.Reflectance = 0
					v.CastShadow  = false
				elseif v:IsA("Decal") or v:IsA("Texture") then
					v.Transparency = 1
				elseif v:IsA("ParticleEmitter") or v:IsA("Trail")
					or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
					v.Enabled = false
				end
			end)
		end
		Notify("Done", "Objects processed: " .. count, "Success", 4)
	end)
end
Button(gfxSec, {
	Title = "Strip textures and effects", Desc = "Big boost, but only revertible by rejoining (press twice)", Icon = "eraser",
	Callback = function()
		if not stripArmed then
			stripArmed = true
			Notify("Are you sure?", "Press again within 5 seconds. Textures, decals and particles are removed until you rejoin.", "Warning", 5)
			task.delay(5, function() stripArmed = false end)
			return
		end
		stripArmed = false
		StripTextures()
	end,
})

local capSec = Sec(Tabs.Performance, "Frame cap & sound", "volume-2", "Right")
Slider(capSec, {
	Title = "FPS cap", Desc = "Works if your executor supports setfpscap", Min = 30, Max = 360, Default = 240, Step = 10,
	Callback = function(v)
		local cap = setfpscap or set_fps_cap or (syn and syn.set_fps_cap)
		if cap then pcall(cap, v) end
	end,
})
Slider(capSec, {
	Title = "Master volume", Min = 0, Max = 100, Default = 100, Step = 5,
	Callback = function(v)
		pcall(function()
			game:GetService("UserSettings"):GetService("UserGameSettings").MasterVolume = v / 100
		end)
	end,
})

----------------------------------------------------------------------
-- PLAYERS
----------------------------------------------------------------------
local plrSec = Sec(Tabs.Players, "In server", "users", "Left")
local plrActSec = Sec(Tabs.Players, "Selected player", "user", "Right")
local selPlayerName = nil
local plrDropdown
local plrInfoName = plrActSec:Label({ Text = "Player", Value = "—" })
local plrInfoUser = plrActSec:Label({ Text = "Username", Value = "—" })
local plrInfoId   = plrActSec:Label({ Text = "UserId", Value = "—" })
local plrInfoAge  = plrActSec:Label({ Text = "Account age", Value = "—" })

local function PlayerEntries()
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		if a == b then return false end
		if a == LocalPlayer then return true end
		if b == LocalPlayer then return false end
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	local values = {}
	for _, plr in ipairs(list) do
		table.insert(values, {
			Title = plr.DisplayName .. (plr == LocalPlayer and "  (you)" or ""),
			Value = plr.Name,
			Description = "@" .. plr.Name,
		})
	end
	return values
end

local function ShowPlayer(name)
	selPlayerName = name
	local plr = name and Players:FindFirstChild(name)
	if not plr then
		SetLabel(plrInfoName, "—") SetLabel(plrInfoUser, "—") SetLabel(plrInfoId, "—") SetLabel(plrInfoAge, "—")
		return
	end
	SetLabel(plrInfoName, plr.DisplayName)
	SetLabel(plrInfoUser, "@" .. plr.Name)
	SetLabel(plrInfoId, tostring(plr.UserId))
	SetLabel(plrInfoAge, plr.AccountAge .. " days")
end

plrDropdown = Dropdown(plrSec, {
	Title = "Players", Values = PlayerEntries(), Search = true, AllowNone = true, Placeholder = "Select a player",
	Callback = function(value) ShowPlayer(value) end,
})

local RefreshPending = false
local function RefreshPlayers()
	pcall(function() plrDropdown:Refresh(PlayerEntries()) end)
	pcall(function() playerDropdown:Refresh(PlayerNames()) end)
	if selPlayerName and not Players:FindFirstChild(selPlayerName) then ShowPlayer(nil) end
end
local function QueueRefresh()
	if RefreshPending then return end
	RefreshPending = true
	task.delay(1, function()
		RefreshPending = false
		if Running then RefreshPlayers() end
	end)
end

Button(plrSec, { Title = "Refresh list", Icon = "refresh-cw", Callback = RefreshPlayers })
Button(plrActSec, {
	Title = "Copy username", Icon = "copy",
	Callback = function()
		if selPlayerName then CopyWithToast(selPlayerName, "@" .. selPlayerName)
		else Notify("Players", "Select a player first.", "Warning") end
	end,
})
Button(plrActSec, {
	Title = "Copy profile link", Icon = "link",
	Callback = function()
		local plr = selPlayerName and Players:FindFirstChild(selPlayerName)
		if plr then CopyWithToast("https://www.roblox.com/users/" .. plr.UserId .. "/profile", "Profile link")
		else Notify("Players", "Select a player first.", "Warning") end
	end,
})

local logSec = Sec(Tabs.Players, "Join / leave", "bell", "Left")
Toggle(logSec, {
	Title = "Join / leave notifications", Icon = "bell", Value = true,
	Callback = function(state) NotifyJoins = state end,
})
Button(logSec, {
	Title = "Copy join/leave log", Desc = "Everything that happened this session, with timestamps", Icon = "clipboard-list",
	Callback = function()
		if #JoinLog == 0 then
			Notify("Log", "Nothing happened yet", "Info", 2)
			return
		end
		CopyWithToast(table.concat(JoinLog, "\n"), "Log (" .. #JoinLog .. " events)")
	end,
})

local function LogEvent(text)
	table.insert(JoinLog, os.date("[%H:%M:%S] ") .. text)
	while #JoinLog > 200 do table.remove(JoinLog, 1) end
end

Track(Players.PlayerAdded:Connect(function(plr)
	LogEvent("+ " .. plr.DisplayName .. " (@" .. plr.Name .. ")")
	if NotifyJoins then
		Notify("Joined", plr.DisplayName .. " (@" .. plr.Name .. ")", "Info", 3)
	end
	if NamesHidden then
		task.delay(1, function() if NamesHidden then SetNamesHidden(true) end end)
	end
	HookEspRespawn(plr)
	task.delay(1.5, function()
		if Running and (Esp.Names or Esp.Highlight) then CreateEsp(plr) end
	end)
	QueueRefresh()
end))
Track(Players.PlayerRemoving:Connect(function(plr)
	LogEvent("- " .. plr.DisplayName .. " (@" .. plr.Name .. ")")
	if NotifyJoins then
		Notify("Left", plr.DisplayName .. " (@" .. plr.Name .. ")", "Info", 3)
	end
	RemoveEsp(plr)
	QueueRefresh()
end))

----------------------------------------------------------------------
-- INTERFACE (theme, menu scale, toggle key and Save settings left out)
----------------------------------------------------------------------
local robloxUiSec = Sec(Tabs.Interface, "Roblox UI", "layout-dashboard", "Left")
Toggle(robloxUiSec, {
	Title = "Clean screen", Desc = "Hides the whole Roblox interface, handy for screenshots", Icon = "camera", Value = false,
	Callback = function(state)
		CleanScreen = state
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, not state) end)
		pcall(function() StarterGui:SetCore("TopbarEnabled", not state) end)
		SyncOverlay()
	end,
})
Toggle(robloxUiSec, {
	Title = "Hide chat", Icon = "message-square-off", Value = false,
	Callback = function(state)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not state) end)
	end,
})
Toggle(robloxUiSec, {
	Title = "Hide player list", Icon = "list-x", Value = false,
	Callback = function(state)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not state) end)
	end,
})

local scriptSec = Sec(Tabs.Interface, "Script", "log-out", "Right")

----------------------------------------------------------------------
-- OTHER
----------------------------------------------------------------------
-- Sky Destroyer v2 / Stand By / Headstand / Celestial Emote Mirror (left)
do
	local targets = {}
	local function getP(name) return name and Players:FindFirstChild(name) end
	local function root(plr)
		local c = plr and plr.Character
		return c and c:FindFirstChild("HumanoidRootPart")
	end
	local function myAnimator()
		local h = GetHum()
		return h and h:FindFirstChildOfClass("Animator")
	end
	local function targetDrop(sec, key)
		local function names()
			local list = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LocalPlayer then table.insert(list, p.Name) end
			end
			return list
		end
		local drop = Dropdown(sec, {
			Title = "Player", Values = names(), Search = true, AllowNone = true,
			Callback = function(o) targets[key] = o end,
		})
		local function refresh() task.defer(function() pcall(function() drop:Refresh(names()) end) end) end
		Track(Players.PlayerAdded:Connect(refresh))
		Track(Players.PlayerRemoving:Connect(refresh))
	end

	-- Sky Destroyer v2
	do
		local sec = Sec(Tabs.Other, "Sky Destroyer v2", "hammer", "Left")
		local SK = { on = false, speed = 1, track = nil }
		local function stopTrack()
			if SK.track then pcall(function() SK.track:Stop() end) SK.track = nil end
		end
		local function play()
			local an = myAnimator()
			if not an then return end
			local ok, obj = pcall(function() return game:GetObjects("rbxassetid://93224413172183") end)
			local a = ok and obj and obj[1]
			if not (a and a:IsA("Animation")) then
				Notify("Sky Destroyer", "Emote failed to load", "Error", 3)
				return
			end
			stopTrack()
			local t = an:LoadAnimation(a)
			t.Looped = true
			t.Priority = Enum.AnimationPriority.Action
			t:Play()
			t:AdjustSpeed(SK.speed)
			SK.track = t
		end
		Toggle(sec, {
			Title = "Sky Destroyer v2", Desc = "Plays the emote (replays after respawn).", Icon = "hammer", Value = false,
			Callback = function(state)
				SK.on = state
				if state then play() else stopTrack() end
			end,
		})
		Slider(sec, {
			Title = "Speed", Min = 1, Max = 100, Default = 1, Step = 1,
			Callback = function(v)
				SK.speed = math.floor(v)
				if SK.track then pcall(function() SK.track:AdjustSpeed(SK.speed) end) end
			end,
		})
		Track({ Disconnect = function() SK.on = false stopTrack() end })
		task.spawn(function()
			while Running do
				task.wait(0.6)
				if SK.on and not (SK.track and SK.track.IsPlaying) then pcall(play) end
			end
		end)
	end

	-- Stand By + Headstand share a BodyPosition follower
	local function follower(key, offsetFn)
		local F = { conn = nil, bp = nil }
		local function stop()
			if F.conn then F.conn:Disconnect() F.conn = nil end
			if F.bp then F.bp:Destroy() F.bp = nil end
		end
		local function start()
			stop()
			F.conn = RunService.RenderStepped:Connect(function()
				local mr, tr = root(LocalPlayer), root(getP(targets[key]))
				if not (mr and tr) then
					if F.bp then F.bp:Destroy() F.bp = nil end
					return
				end
				if not F.bp or F.bp.Parent ~= mr then
					if F.bp then F.bp:Destroy() end
					F.bp = Instance.new("BodyPosition")
					F.bp.MaxForce = Vector3.new(1e7, 1e7, 1e7)
					F.bp.P = 50000
					F.bp.D = 200
					F.bp.Parent = mr
				end
				F.bp.Position = tr.Position + offsetFn(tr)
				mr.CFrame = CFrame.new(mr.Position) * CFrame.Angles(0, math.rad(tr.Orientation.Y), 0)
				mr.AssemblyLinearVelocity = Vector3.zero
			end)
		end
		Track({ Disconnect = stop })
		return start, stop
	end

	do
		local sec = Sec(Tabs.Other, "Stand By", "user", "Left")
		local mode = "BACK"
		targetDrop(sec, "stand")
		Dropdown(sec, {
			Title = "Side", Values = { "BACK", "FRONT", "LEFT", "RIGHT" }, Value = "BACK",
			Callback = function(o) if o then mode = o end end,
		})
		local start, stop = follower("stand", function(tr)
			if mode == "FRONT" then return tr.CFrame.LookVector * 5
			elseif mode == "LEFT" then return -tr.CFrame.RightVector * 5
			elseif mode == "RIGHT" then return tr.CFrame.RightVector * 5 end
			return -tr.CFrame.LookVector * 5
		end)
		Toggle(sec, {
			Title = "Stand By", Desc = "Follow and stand next to the selected player.", Icon = "user", Value = false,
			Callback = function(state) if state then start() else stop() end end,
		})
	end

	do
		local sec = Sec(Tabs.Other, "Headstand", "arrow-down", "Left")
		local height = 13
		targetDrop(sec, "head")
		Slider(sec, {
			Title = "Height", Min = 3, Max = 40, Default = 13, Step = 1,
			Callback = function(v) height = v end,
		})
		local start, stop = follower("head", function() return Vector3.new(0, height, 0) end)
		Toggle(sec, {
			Title = "Headstand", Desc = "Hover above the selected player.", Icon = "arrow-down", Value = false,
			Callback = function(state) if state then start() else stop() end end,
		})
	end

	-- Celestial Emote Mirror
	do
		local sec = Sec(Tabs.Other, "Celestial Emote Mirror", "copy", "Left")
		local MR = { conn = nil, anim = nil, id = nil }
		local function stop()
			if MR.conn then MR.conn:Disconnect() MR.conn = nil end
			if MR.anim then pcall(function() MR.anim:Stop() end) MR.anim = nil end
			MR.id = nil
		end
		local function start()
			stop()
			MR.conn = RunService.Heartbeat:Connect(function()
				local tp = getP(targets.mirror)
				local tc = tp and tp.Character
				local th = tc and tc:FindFirstChildOfClass("Humanoid")
				local ta = th and th:FindFirstChildOfClass("Animator")
				local ma = myAnimator()
				if not (ta and ma) then return end
				local tr = ta:GetPlayingAnimationTracks()[1]
				if not (tr and tr.Animation) then
					if MR.anim then pcall(function() MR.anim:Stop() end) MR.anim = nil MR.id = nil end
					return
				end
				local id = tr.Animation.AnimationId
				if id ~= MR.id then
					if MR.anim then pcall(function() MR.anim:Stop() end) end
					local a = Instance.new("Animation")
					a.AnimationId = id
					MR.anim = ma:LoadAnimation(a)
					MR.anim.Priority = Enum.AnimationPriority.Action2
					MR.anim.Looped = tr.Looped
					MR.anim:Play()
					MR.id = id
				end
				if MR.anim and tr.IsPlaying then
					MR.anim.TimePosition = tr.TimePosition
					MR.anim:AdjustSpeed(tr.Speed)
				end
			end)
		end
		targetDrop(sec, "mirror")
		Toggle(sec, {
			Title = "Mirror Emotes", Desc = "Copy the emote the selected player is playing.", Icon = "copy", Value = false,
			Callback = function(state)
				if state and not targets.mirror then Notify("Emote Mirror", "Select a player first", "Info", 3) end
				if state then start() else stop() end
			end,
		})
		Track({ Disconnect = stop })
	end
end

local charSec = Sec(Tabs.Other, "Character", "skull", "Right")
Button(charSec, { Title = "Respawn", Desc = "Kill the character (same as the Reset button)", Icon = "skull", Callback = Respawn })

local copySec = Sec(Tabs.Other, "Copy", "copy", "Right")
Button(copySec, { Title = "Copy JobId", Icon = "copy", Callback = function() CopyWithToast(game.JobId, "Server JobId") end })
Button(copySec, { Title = "Copy PlaceId", Icon = "copy", Callback = function() CopyWithToast(tostring(game.PlaceId), "PlaceId") end })
Button(copySec, {
	Title = "Copy game link", Icon = "link",
	Callback = function() CopyWithToast("https://www.roblox.com/games/" .. game.PlaceId, "Game link") end,
})
Button(copySec, {
	Title = "Copy invite link", Desc = "Web link that joins this exact server", Icon = "link",
	Callback = function()
		CopyWithToast("https://www.roblox.com/games/start?placeId=" .. game.PlaceId .. "&gameInstanceId=" .. game.JobId, "Invite link")
	end,
})

----------------------------------------------------------------------
-- SHIELD
----------------------------------------------------------------------
-- Shadow Shield+ (left): Alpha Shield features as toggles
do
	local TweenService = game:GetService("TweenService")
	local FLING_LINEAR_VELOCITY, FLING_ANGULAR_VELOCITY = 120, 100
	local TELEPORT_DISTANCE, FORCE_MOVE_DISTANCE = 35, 35
	local VOID_Y, RECOVERY_HEIGHT, FLING_COOLDOWN = -25, 3, 0.35
	local BANG_DISTANCE, BANG_LINEAR_VELOCITY, BANG_ANGULAR_VELOCITY = 35, 80, 80

	local ShieldNames = {
		"SHIELD CORE", "ANTI-SIT", "ANTI-TOUCH", "ANTI-PROXIMITY", "ANTI-FORCEMOVE",
		"ANTI-ANIMATION", "AUTO-RECOVERY+", "ANTI-VOID", "ANTI-BANG", "ANTI-ATTACH PRO+",
		"ANTI-FLING", "ANTI-TELEPORT", "ANTI-FREEZE", "SAFE-ZONE", "THREAT DETECTOR",
	}
	local S = {}
	for _, n in ipairs(ShieldNames) do S[n] = false end

	local Character, Humanoid, Root
	local LastPosition, LastSafeCFrame, SafeZoneCFrame
	local FlingBusy, BangBusy, BangOriginalC0 = false, false, {}
	local VoidBusy, VoidSerial, ThreatCooldown = false, 0, false

	local function ResetState()
		Character, Humanoid, Root = GetChar(), GetHum(), GetHRP()
		if Root then
			LastPosition, LastSafeCFrame = Root.Position, Root.CFrame
		end
		SafeZoneCFrame = nil
		FlingBusy, BangBusy, BangOriginalC0 = false, false, {}
		VoidBusy = false
		VoidSerial += 1
	end

	local function SafeRecovery(reason, kind)
		if not Root or not Root.Parent then return end
		Root.CFrame = (LastSafeCFrame or Root.CFrame) + Vector3.new(0, RECOVERY_HEIGHT, 0)
		Root.AssemblyLinearVelocity = Vector3.zero
		Root.AssemblyAngularVelocity = Vector3.zero
		if Humanoid then
			Humanoid.Sit = false
			pcall(function() Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end
		LastPosition = Root.Position
		if reason then Notify("Shadow Shield+", reason, kind or "Success", 2) end
	end

	local function RestoreBangBody()
		for motor, original in pairs(BangOriginalC0) do
			if motor and motor.Parent and original then
				pcall(function() TweenService:Create(motor, TweenInfo.new(.20, Enum.EasingStyle.Quad), { C0 = original }):Play() end)
			end
		end
		BangOriginalC0 = {}
		BangBusy = false
	end

	local function BangDistortion()
		if not S["ANTI-BANG"] or BangBusy or not Character then return end
		BangBusy = true
		BangOriginalC0 = {}
		for _, obj in ipairs(Character:GetDescendants()) do
			if obj:IsA("Motor6D") then BangOriginalC0[obj] = obj.C0 end
		end
		for motor, original in pairs(BangOriginalC0) do
			if motor and motor.Parent then
				local name = string.lower(motor.Name)
				local strength = .11
				if string.find(name, "neck") then strength = .20
				elseif string.find(name, "shoulder") then strength = .16
				elseif string.find(name, "hip") then strength = .15
				elseif string.find(name, "wrist") or string.find(name, "ankle") then strength = .18 end
				local offset = CFrame.new(
					math.random(-100, 100) / 100 * strength,
					math.random(-100, 100) / 100 * strength,
					math.random(-100, 100) / 100 * strength
				) * CFrame.Angles(math.rad(math.random(-20, 20)), math.rad(math.random(-20, 20)), math.rad(math.random(-20, 20)))
				pcall(function() TweenService:Create(motor, TweenInfo.new(.08, Enum.EasingStyle.Quad), { C0 = original * offset }):Play() end)
			end
		end
		Notify("Shadow Shield+", "ANTI-BANG: body distortion", "Warning", 2)
		task.delay(.45, RestoreBangBody)
	end

	local function Step()
		Character, Humanoid, Root = GetChar(), GetHum(), GetHRP()
		if not (Character and Character.Parent and Root and Root.Parent) then return end
		local displacement = LastPosition and (Root.Position - LastPosition).Magnitude or 0
		local linVel = Root.AssemblyLinearVelocity.Magnitude

		-- ANTI-BANG
		if S["ANTI-BANG"] and LastPosition then
			if displacement >= BANG_DISTANCE or linVel >= BANG_LINEAR_VELOCITY or Root.AssemblyAngularVelocity.Magnitude >= BANG_ANGULAR_VELOCITY then
				BangDistortion()
			end
		elseif next(BangOriginalC0) then
			RestoreBangBody()
		end

		-- ANTI-FLING
		if S["ANTI-FLING"] and not FlingBusy then
			local lin, ang = 0, 0
			for _, obj in ipairs(Character:GetDescendants()) do
				if obj:IsA("BasePart") then
					lin = math.max(lin, obj.AssemblyLinearVelocity.Magnitude)
					ang = math.max(ang, obj.AssemblyAngularVelocity.Magnitude)
				end
			end
			if lin >= FLING_LINEAR_VELOCITY or ang >= FLING_ANGULAR_VELOCITY then
				FlingBusy = true
				SafeRecovery("ANTI-FLING: blocked", "Error")
				task.delay(FLING_COOLDOWN, function() FlingBusy = false end)
			end
		end

		-- ANTI-SIT
		if S["ANTI-SIT"] and Humanoid and Humanoid.Sit then
			Humanoid.Sit = false
			pcall(function() Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end

		-- ANTI-TOUCH / ANTI-PROXIMITY / ANTI-ATTACH
		if S["ANTI-TOUCH"] or S["ANTI-PROXIMITY"] or S["ANTI-ATTACH PRO+"] then
			for _, obj in ipairs(Character:GetDescendants()) do
				if S["ANTI-TOUCH"] and obj:IsA("TouchTransmitter") then
					obj:Destroy()
				elseif S["ANTI-PROXIMITY"] and obj:IsA("ProximityPrompt") then
					obj.Enabled = false
				elseif S["ANTI-ATTACH PRO+"] and (obj:IsA("WeldConstraint") or obj:IsA("RopeConstraint") or obj:IsA("RodConstraint")
					or obj:IsA("SpringConstraint") or obj:IsA("BallSocketConstraint") or obj:IsA("HingeConstraint")) then
					obj:Destroy()
				end
			end
		end

		-- ANTI-FORCEMOVE / ANTI-TELEPORT
		if S["ANTI-FORCEMOVE"] and LastPosition and displacement >= FORCE_MOVE_DISTANCE then
			SafeRecovery("ANTI-FORCEMOVE", "Error")
		elseif S["ANTI-TELEPORT"] and LastPosition and displacement >= TELEPORT_DISTANCE then
			SafeRecovery("ANTI-TELEPORT", "Info")
		end

		-- AUTO-RECOVERY+
		if S["AUTO-RECOVERY+"] and Root.AssemblyLinearVelocity.Magnitude >= FLING_LINEAR_VELOCITY then
			SafeRecovery("AUTO-RECOVERY+", "Success")
		end

		-- ANTI-VOID
		if S["ANTI-VOID"] and not VoidBusy and Root.Position.Y <= VOID_Y then
			VoidBusy = true
			VoidSerial += 1
			local serial = VoidSerial
			local target = LastSafeCFrame or SafeZoneCFrame or Root.CFrame
			Notify("Shadow Shield+", "ANTI-VOID: returning in 1.4s", "Warning", 2)
			task.delay(1.4, function()
				local r = GetHRP()
				if S["ANTI-VOID"] and VoidBusy and serial == VoidSerial and r and r.Parent then
					r.CFrame = target + Vector3.new(0, RECOVERY_HEIGHT, 0)
					r.AssemblyLinearVelocity = Vector3.zero
					r.AssemblyAngularVelocity = Vector3.zero
					local h = GetHum()
					if h then
						h.Sit = false
						h.PlatformStand = false
						pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end)
					end
					LastPosition, LastSafeCFrame = r.Position, r.CFrame
					Notify("Shadow Shield+", "Void teleport: returned", "Success", 2)
				end
				VoidBusy = false
			end)
		end

		-- ANTI-FREEZE
		if S["ANTI-FREEZE"] and Humanoid then
			if Root.Anchored then Root.Anchored = false end
			if Humanoid.WalkSpeed <= 0 then Humanoid.WalkSpeed = 16 end
			if Humanoid.JumpPower <= 0 then Humanoid.JumpPower = 50 end
		end

		-- ANTI-ANIMATION
		if S["ANTI-ANIMATION"] and Humanoid then
			local animator = Humanoid:FindFirstChildOfClass("Animator")
			if animator then
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do track:Stop(0) end
			end
			Humanoid.AutoRotate = true
			if Humanoid.Sit then Humanoid.Sit = false end
			pcall(function() Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
			local _, yaw, _ = Root.CFrame:ToOrientation()
			Root.CFrame = CFrame.new(Root.Position) * CFrame.Angles(0, yaw, 0)
			Root.AssemblyAngularVelocity = Vector3.zero
		end

		-- SAFE-ZONE
		if S["SAFE-ZONE"] then
			if not SafeZoneCFrame then
				SafeZoneCFrame = Root.CFrame
			elseif (Root.Position - SafeZoneCFrame.Position).Magnitude >= FORCE_MOVE_DISTANCE then
				Root.CFrame = SafeZoneCFrame
				Root.AssemblyLinearVelocity = Vector3.zero
				Root.AssemblyAngularVelocity = Vector3.zero
			end
		end

		-- THREAT DETECTOR
		if S["THREAT DETECTOR"] and linVel >= FLING_LINEAR_VELOCITY and not ThreatCooldown then
			ThreatCooldown = true
			Notify("Shadow Shield+", "Threat detected", "Error", 2)
			task.delay(1, function() ThreatCooldown = false end)
		end

		if displacement < FORCE_MOVE_DISTANCE then LastSafeCFrame = Root.CFrame end
		LastPosition = Root.Position
	end

	ResetState()
	Track(RunService.Heartbeat:Connect(function()
		if Running then Step() end
	end))
	Track(LocalPlayer.CharacterAdded:Connect(function()
		task.wait(.2)
		ResetState()
		Notify("Shadow Shield+", "Shield reconnected", "Success", 2)
	end))
	Track({ Disconnect = function() S["ANTI-BANG"] = false pcall(RestoreBangBody) end })

	local shadowSec = Sec(Tabs.Shield, "Shadow Shield+", "shield", "Left")
	for _, name in ipairs(ShieldNames) do
		Toggle(shadowSec, {
			Title = name, Value = false,
			Callback = function(state)
				S[name] = state
				if name == "ANTI-BANG" and not state then RestoreBangBody() end
				if name == "ANTI-VOID" and not state then VoidSerial += 1 VoidBusy = false end
				if name == "SAFE-ZONE" and not state then SafeZoneCFrame = nil end
				Notify("Shadow Shield+", name .. " • " .. (state and "ON" or "OFF"), state and "Success" or "Info", 2)
			end,
		})
	end

	-- separate, softer Anti Bang (velocity clamp + sudden-move recovery)
	local AB = { on = false, lastPos = nil, lastSafe = nil, lastRecovery = 0 }
	Toggle(shadowSec, {
		Title = "ANTI BANG (separate)", Desc = "Clamps velocity and recovers from sudden moves", Value = false,
		Callback = function(state)
			AB.on = state
			AB.lastPos, AB.lastSafe = nil, nil
			Notify("Shadow Shield+", "ANTI BANG (separate) • " .. (state and "ON" or "OFF"), state and "Success" or "Info", 2)
		end,
	})
	Track(RunService.Heartbeat:Connect(function()
		if not Running or not AB.on then return end
		local root, hum = GetHRP(), GetHum()
		if not root or not root.Parent or not hum or hum.Health <= 0 then return end
		local lin, ang = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
		if lin.Magnitude > 95 then root.AssemblyLinearVelocity = lin.Unit * 95 end
		if ang.Magnitude > 70 then root.AssemblyAngularVelocity = ang.Unit * 70 end
		if AB.lastPos and (root.Position - AB.lastPos).Magnitude > 42 then
			if tick() - AB.lastRecovery >= 0.35 then
				AB.lastRecovery = tick()
				if AB.lastSafe then root.CFrame = AB.lastSafe + Vector3.new(0, 1.5, 0) end
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				hum.Sit = false
				hum.PlatformStand = false
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
				Notify("Shadow Shield+", "Separate Anti-Bang: recovery", "Error", 2)
			end
			AB.lastPos = root.Position
			return
		end
		if AB.lastPos and (root.Position - AB.lastPos).Magnitude < 42 * 0.55 then AB.lastSafe = root.CFrame end
		AB.lastPos = root.Position
		if hum.PlatformStand then hum.PlatformStand = false end
	end))
end

local shieldSec = Sec(Tabs.Shield, "Protection", "shield", "Right")
local afkLabel = shieldSec:Label({ Text = "Idle kicks prevented", Value = "0" })
Toggle(shieldSec, {
	Title = "Anti-AFK", Desc = "Prevents the 20 minute idle kick", Icon = "coffee", Value = false,
	Callback = function(state)
		if AfkConnection then
			AfkConnection:Disconnect()
			AfkConnection = nil
		end
		if state then
			local ok = pcall(function()
				local VirtualUser = game:GetService("VirtualUser")
				AfkConnection = Track(LocalPlayer.Idled:Connect(function()
					VirtualUser:CaptureController()
					VirtualUser:ClickButton2(Vector2.new())
					AfkCount += 1
					SetLabel(afkLabel, tostring(AfkCount))
				end))
			end)
			if not ok then Notify("Failed", "VirtualUser is not available in this environment", "Error", 4) end
		end
	end,
})
Toggle(shieldSec, {
	Title = "Anti-Void", Desc = "Teleports you back to safety when falling into the void", Icon = "shield", Value = false,
	Callback = function(state) Move.AntiVoid = state end,
})
Toggle(shieldSec, {
	Title = "Auto-rejoin on disconnect", Desc = "Catches the 'Disconnected' prompt and joins back", Icon = "plug-zap", Value = false,
	Callback = function(state) AutoRejoin = state end,
})

task.spawn(function()
	pcall(function()
		local prompt = game:GetService("CoreGui"):WaitForChild("RobloxPromptGui", 10)
		local overlay = prompt and prompt:WaitForChild("promptOverlay", 10)
		if overlay then
			Track(overlay.ChildAdded:Connect(function(child)
				if AutoRejoin and child.Name == "ErrorPrompt" then
					task.wait(1)
					Rejoin()
				end
			end))
		end
	end)
end)

----------------------------------------------------------------------
-- Unload
----------------------------------------------------------------------
local function Unload()
	if not Running then return end
	Running = false
	for _, conn in ipairs(Connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(Connections)
	StopFly()
	SetSpin(false)
	pcall(function()
		local hrp = GetHRP()
		if hrp then hrp.Anchored = false end
	end)
	pcall(ResetMovement)
	pcall(function() workspace.Gravity = DefaultGravity end)
	ClearAllEsp()
	pcall(function()
		Lighting.Brightness    = OriginalLighting.Brightness
		Lighting.ClockTime     = OriginalLighting.ClockTime
		Lighting.GlobalShadows = OriginalLighting.GlobalShadows
		Lighting.Ambient       = OriginalLighting.Ambient
		Lighting.FogEnd        = OriginalLighting.FogEnd
	end)
	pcall(function() Overlay:Destroy() end)
	pcall(function() Cross:Destroy() end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
	pcall(function() StarterGui:SetCore("TopbarEnabled", true) end)
	pcall(function() workspace.CurrentCamera.FieldOfView = DefaultFOV end)
	SetNamesHidden(false)
	pcall(function() ApplyPreset("Default") end)
	pcall(function() Window:Destroy() end)
	_G.CelestialSyndicateUnload = nil
end
_G.CelestialSyndicateUnload = Unload

Button(scriptSec, {
	Title = "Unload script", Desc = "Disconnects everything, restores UI, FOV, graphics and physics",
	Icon = "log-out", Style = "Primary", Callback = Unload,
})

-- live stats loop
task.spawn(function()
	while Running and task.wait(0.5) do
		Ping = GetPing()
		SetLabel(fpsLabel, string.format("FPS %d  ·  Ping %d ms", FPS, Ping))
		SetLabel(serverLabel, string.format("%d/%d players  ·  %s", #Players:GetPlayers(), Players.MaxPlayers, FormatTime(os.time() - StartTime)))
		if ShowSpeed then
			OverlayLabel.Text = string.format("FPS %d  ·  PING %d ms  ·  SPD %d", FPS, Ping, GetSpeed())
		else
			OverlayLabel.Text = string.format("FPS %d  ·  PING %d ms", FPS, Ping)
		end
	end
end)

SyncOverlay()
Notify("Celestial Syndicate", "Loaded ✓", "Success", 4)
