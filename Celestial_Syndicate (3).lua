--[[
	Zero Mercy | New Update
	Owner   : otc3130 and Zenex_20102
	Creator : Yadsan_GodVerse
	Discord : https://discord.gg/gW65gk7tg
]]
--I am not responsible for bans!
if _G.CelestialSyndicateUnload then
	pcall(_G.CelestialSyndicateUnload)
	task.wait(0.2)
end
local okUI, WindUI = pcall(function()
	return loadstring(game:HttpGet("https://raw.githubusercontent.com/Mold53/OasisUI/v1.9.1/dist/OasisUI.lua"))()
end)
if not okUI or not WindUI then
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title    = "Celestial Syndicate",
			Text     = "Failed to load OasisUI. Check your internet or executor.",
			Duration = 6,
		})
	end)
	error("Celestial Syndicate: OasisUI failed to load — " .. tostring(WindUI), 0)
end
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local Stats            = game:GetService("Stats")
local TeleportService  = game:GetService("TeleportService")
local HttpService      = game:GetService("HttpService")
local StarterGui       = game:GetService("StarterGui")
local Lighting         = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera
local Running        = true
local StartTime      = os.time()
local FPS, Ping      = 0, 0
local OverlayEnabled = false
local CleanScreen    = false
local AutoRejoin     = false
local ShowSpeed      = false
local AfkConnection  = nil
local AfkCount       = 0
local DefaultFOV     = Camera and Camera.FieldOfView or 70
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
local DefaultGravity  = workspace.Gravity
local OriginalLighting = {
	Brightness    = Lighting.Brightness,
	ClockTime     = Lighting.ClockTime,
	FogEnd        = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient       = Lighting.Ambient,
}
local Waypoints = {}
local Connections = {}
local function Track(conn)
	table.insert(Connections, conn)
	return conn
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
local function GetChar()
	return LocalPlayer.Character
end
local function GetHum()
	local char = GetChar()
	return char and char:FindFirstChildOfClass("Humanoid")
end
local function GetHRP()
	local char = GetChar()
	return char and char:FindFirstChild("HumanoidRootPart")
end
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
local function GetPing()
	local ok, item = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]
	end)
	if not ok or not item then return 0 end
	local okV, value = pcall(function() return item:GetValue() end)
	if okV and tonumber(value) then
		return math.floor(value + 0.5)
	end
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
local function Clipboard(text)
	local write = setclipboard or toclipboard or (syn and syn.write_clipboard)
	if write then
		pcall(write, text)
		return true
	end
	return false
end
local function Notify(title, content, icon, duration)
	WindUI:Notify({
		Title    = title,
		Content  = content,
		Icon     = icon or "info",
		Duration = duration or 3,
	})
end
local function CopyWithToast(text, label)
	if Clipboard(text) then
		Notify("Copied", label, "copy", 2)
	else
		Notify("Failed", "Clipboard is not available in this executor", "circle-alert", 3)
	end
end
local HISTORY_FILE = "ZeroMercy/history.json"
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
			if makefolder and not (isfolder and isfolder("ZeroMercy")) then
				makefolder("ZeroMercy")
			end
			writefile(HISTORY_FILE, HttpService:JSONEncode(History))
		end
	end)
end
local function PushHistory()
	if game.JobId == "" then return end
	table.insert(History, 1, {
		jobId   = game.JobId,
		placeId = game.PlaceId,
		time    = os.time(),
	})
	while #History > 10 do table.remove(History) end
	SaveHistory()
end
LoadHistory()
local Overlay = Instance.new("ScreenGui")
Overlay.Name           = "ZeroMercy_Overlay"
Overlay.ResetOnSpawn   = false
Overlay.IgnoreGuiInset = true
Overlay.DisplayOrder   = 999
local Box = Instance.new("Frame")
Box.AnchorPoint            = Vector2.new(0.5, 0)
Box.Position               = UDim2.new(0.5, 0, 0, 6)
Box.Size                   = UDim2.fromOffset(230, 28)
Box.BackgroundColor3       = Color3.fromRGB(12, 12, 16)
Box.BackgroundTransparency = 0.2
Box.BorderSizePixel        = 0
Box.Parent                 = Overlay
local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 8)
Corner.Parent       = Box
local Stroke = Instance.new("UIStroke")
Stroke.Color        = Color3.fromRGB(90, 90, 105)
Stroke.Transparency = 0.5
Stroke.Parent       = Box
local Label = Instance.new("TextLabel")
Label.BackgroundTransparency = 1
Label.Size       = UDim2.fromScale(1, 1)
Label.Font       = Enum.Font.GothamBold
Label.TextSize   = 14
Label.TextColor3 = Color3.fromRGB(240, 240, 245)
Label.Text       = "FPS --  ·  PING --"
Label.Parent     = Box
pcall(function()
	local parent = (gethui and gethui()) or game:GetService("CoreGui")
	local old = parent:FindFirstChild("ZeroMercy_Overlay")
	if old then old:Destroy() end
end)
if not pcall(function()
	Overlay.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end) then
	Overlay.Parent = LocalPlayer:WaitForChild("PlayerGui")
end
local function SyncOverlay()
	Box.Visible = OverlayEnabled and not CleanScreen
end
local Cross = Instance.new("ScreenGui")
Cross.Name           = "ZeroMercy_Crosshair"
Cross.ResetOnSpawn   = false
Cross.IgnoreGuiInset = true
Cross.DisplayOrder   = 998
Cross.Enabled        = false
pcall(function()
	Cross.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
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
		f.AnchorPoint      = Vector2.new(0.5, 0.5)
		f.Position         = UDim2.new(0.5, dx, 0.5, dy)
		f.Size             = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = CrossColor
		f.BorderSizePixel  = 0
		f.Parent           = Cross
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
local function HookNoclipCache(char)
	table.clear(NoclipParts)
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			table.insert(NoclipParts, part)
		end
	end
	Track(char.DescendantAdded:Connect(function(d)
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
		if part.Parent and part.CanCollide then
			part.CanCollide = false
		end
	end
end))
local spinBAV
local function SetSpin(state)
	Move.Spin = state
	if state then
		local hrp = GetHRP()
		if hrp then
			spinBAV = Instance.new("BodyAngularVelocity")
			spinBAV.MaxTorque = Vector3.new(0, 9e9, 0)
			spinBAV.AngularVelocity = Vector3.new(0, Move.SpinSpeed, 0)
			spinBAV.Parent = hrp
		end
	elseif spinBAV then
		spinBAV:Destroy()
		spinBAV = nil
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
local function Rejoin()
	local ok, err = pcall(function()
		if #Players:GetPlayers() <= 1 then
			TeleportService:Teleport(game.PlaceId, LocalPlayer)
		else
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
		end
	end)
	if not ok then
		Notify("Error", tostring(err), "circle-alert", 5)
	end
end
local HopMinPlayers = 0
local function ServerHop()
	local url = "https://games.roblox.com/v1/games/" .. game.PlaceId
		.. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
	local data = FetchJson(url)
	if not data or not data.data then
		Notify("Error", "Could not fetch the server list", "circle-alert", 4)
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
		Notify("Empty", "No servers matching the filter", "circle-alert", 4)
		return
	end
	PushHistory()
	Notify("Server Hop", "Jumping to another server...", "shuffle", 3)
	TeleportService:TeleportToPlaceInstance(game.PlaceId, candidates[math.random(1, #candidates)], LocalPlayer)
end
local function ReturnToPrevious()
	local prev = History[1]
	if not prev then
		Notify("History", "No previous server recorded", "circle-alert", 3)
		return
	end
	if prev.jobId == game.JobId then
		table.remove(History, 1)
		prev = History[1]
		if not prev then
			Notify("History", "No previous server recorded", "circle-alert", 3)
			return
		end
	end
	Notify("History", "Returning to previous server...", "undo-2", 3)
	local ok = pcall(function()
		TeleportService:TeleportToPlaceInstance(prev.placeId, prev.jobId, LocalPlayer)
	end)
	if not ok then
		Notify("Error", "That server is probably gone", "circle-alert", 4)
	end
end
local function Respawn()
	local char = GetChar()
	if not char then
		Notify("No character", "Wait for the respawn", "circle-alert", 3)
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Health = 0
	else
		pcall(function() char:BreakJoints() end)
	end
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
local Window = WindUI:CreateWindow({ Title = "Celestial Syndicate", Subtitle = "Universal", Folder = "Zero Mercy Hub" })
pcall(function()
	Window:Tag({ Title = "@" .. LocalPlayer.Name, Icon = "user", Border = true })
end)
local Tabs = {
	Ranks       = Window:Tab({ Title = "Ranks",       Icon = "trophy" }),
	Credit      = Window:Tab({ Title = "Credit",      Icon = "info" }),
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
local RanksTab  = Tabs.Ranks
local CreditTab = Tabs.Credit
local MainTab   = Tabs.Main
local MovTab    = Tabs.Player
local TPTab     = Tabs.Teleport
local ESPTab    = Tabs.ESP
local VisTab    = Tabs.Visual
local PerfTab   = Tabs.Performance
local PlrTab    = Tabs.Players
local UITab     = Tabs.Interface
pcall(function() Window:SelectTab(1) end)
local Config
pcall(function()
	Config = Window.ConfigManager:CreateConfig("celestial_syndicate")
end)
;(function()
	local BASE    = "https://onlinechat-dbe37-default-rtdb.asia-southeast1.firebasedatabase.app"
	local DISCORD = "https://discord.gg/gW65gk7tg"
	local ROLES   = { Yadsan_GodVerse = "Creator", otc3130 = "Owner", Zenex_20102 = "Owner" }
	local STAFF   = { "Yadsan_GodVerse", "otc3130", "Zenex_20102" }
	local AdminList = { "HutaoCute_YTB", "Roblox" }
	local function RoleOf(name)
		local key = name:lower()
		for user, role in pairs(ROLES) do
			if user:lower() == key then return role end
		end
		for _, user in ipairs(AdminList) do
			if user:lower() == key then return "Admin" end
		end
	end
	local ROLE_COLOR = {
		Admin   = Color3.fromRGB(80, 220, 140),
		Creator = Color3.fromRGB(255, 200, 40),
		Owner   = Color3.fromRGB(255, 90, 110),
		Member  = Color3.fromRGB(235, 235, 245),
	}
	local BG     = Color3.fromRGB(30, 30, 32)
	local CARD   = Color3.fromRGB(46, 46, 50)
	local ACCENT = Color3.fromRGB(92, 92, 100)
	local BLUE   = Color3.fromRGB(32, 99, 235)
	local WHITE  = Color3.fromRGB(240, 240, 248)
	local GREY   = Color3.fromRGB(145, 145, 165)

	local function New(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local function Round(o, r) New("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
	local function Text(parent, props)
		local base = {
			BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13,
			TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}
		for k, v in pairs(props) do base[k] = v end
		return New("TextLabel", base, parent)
	end
	local function Button(parent, props, callback)
		local base = {
			BackgroundColor3 = CARD, BorderSizePixel = 0, Font = Enum.Font.GothamBold,
			TextSize = 12, TextColor3 = WHITE, AutoButtonColor = true,
		}
		for k, v in pairs(props) do base[k] = v end
		local b = New("TextButton", base, parent)
		Round(b)
		if callback then Track(b.Activated:Connect(callback)) end
		return b
	end
	local function Scroll(parent, props)
		local base = {
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}
		for k, v in pairs(props) do base[k] = v end
		return New("ScrollingFrame", base, parent)
	end
	local function List(parent, pad)
		New("UIListLayout", { Padding = UDim.new(0, pad or 6), SortOrder = Enum.SortOrder.LayoutOrder }, parent)
	end
	local function Clear(parent)
		for _, c in ipairs(parent:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
	end
	local function Head(id)
		return "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150"
	end
	local function Request(method, url, data)
		local req = (syn and syn.request) or request or http_request
		if not req then return false end
		local ok, res = pcall(req, {
			Url = url, Method = method,
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode(data),
		})
		return ok and res and (res.StatusCode == 200 or res.Success) and true or false
	end
	local function Read(url)
		local body = HttpFetch(url)
		if not body then return false end
		local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
		if not ok or (data ~= nil and (type(data) ~= "table" or data.error)) then return false end
		return true, data
	end

	-- pages live inside the hub tabs; a popup is used only if the tab container is missing
	local function Page(tab, name)
		local container
		pcall(function() container = tab.UIElements.ContainerFrame end)
		if typeof(container) == "Instance" and container:IsA("GuiObject") then
			local page = New("Frame", { Name = name, BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 300), LayoutOrder = 1 }, container)
			local function Fit()
				local scale = page.AbsoluteSize.Y / page.Size.Y.Offset
				if scale <= 0 or container.AbsoluteSize.Y <= 0 then return end
				local height = math.max(260, math.floor(container.AbsoluteSize.Y / scale) - 16)
				if math.abs(height - page.Size.Y.Offset) > 2 then
					page.Size = UDim2.new(1, 0, 0, height)
				end
			end
			Track(container:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit))
			Track(page:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit))
			task.defer(Fit)
			return page
		end
		local parent = LocalPlayer:WaitForChild("PlayerGui")
		pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
		local gui = New("ScreenGui", { Name = "ZeroMercy_" .. name, ResetOnSpawn = false,
			DisplayOrder = 1000, Enabled = false }, parent)
		Track({ Disconnect = function() gui:Destroy() end })
		local popup = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(410, 340), BackgroundColor3 = BG, Active = true }, gui)
		Round(popup, 12)
		Button(popup, { Text = "X", Position = UDim2.new(1, -34, 0, 6), Size = UDim2.fromOffset(28, 24) },
			function() gui.Enabled = false end)
		tab:Button({ Title = "Open " .. name, Callback = function() gui.Enabled = true end })
		return New("Frame", { BackgroundTransparency = 1,
			Position = UDim2.fromOffset(8, 34), Size = UDim2.new(1, -16, 1, -42) }, popup)
	end
	local pages = { Ranks = Page(RanksTab, "Ranks"), Credit = Page(CreditTab, "Credit") }

	-- RANKS
	local Search = New("TextBox", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = CARD, BorderSizePixel = 0,
		Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = WHITE, Text = "", ClearTextOnFocus = false,
		PlaceholderText = "Search by nickname or @username...", PlaceholderColor3 = GREY }, pages.Ranks)
	Round(Search)
	local Board = Scroll(pages.Ranks, { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36) })
	List(Board, 6)
	local Members, staffIds, savedMinutes = {}, {}, nil

	local function Level(minutes)
		return math.min(100, 1 + math.floor(minutes / 30))
	end

	local Profile = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, Visible = false, ZIndex = 5, Active = true }, pages.Ranks)
	local function OpenProfile(m)
		Clear(Profile)
		local holder = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, Profile)
		New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(160, 160),
			Image = "rbxthumb://type=Avatar&id=" .. m.id .. "&w=420&h=420" }, holder)
		local role = RoleOf(m.name) or "Member"
		local lines = {
			{ m.display, ROLE_COLOR[role], 16 },
			{ "@" .. m.name, GREY, 12 },
			{ role .. (m.minutes and ("  |  Level " .. Level(m.minutes)) or ""), WHITE, 13 },
		}
		for i, l in ipairs(lines) do
			Text(holder, { Text = l[1], TextColor3 = l[2], TextSize = l[3], TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(0, 160 + (i - 1) * 20), Size = UDim2.new(1, 0, 0, 20) })
		end
		Button(holder, { Text = "Copy profile link", BackgroundColor3 = ACCENT,
			Position = UDim2.new(0.5, -135, 1, -32), Size = UDim2.fromOffset(130, 28) },
			function() CopyWithToast("https://www.roblox.com/users/" .. m.id .. "/profile", "Profile link") end)
		Button(holder, { Text = "Back", Position = UDim2.new(0.5, 5, 1, -32), Size = UDim2.fromOffset(130, 28) },
			function() Profile.Visible = false end)
		Profile.Visible = true
	end

	local function Draw()
		Clear(Board)
		local query = Search.Text:lower():gsub("^@", "")
		local order, known = 0, {}
		local function Header(text, color)
			order = order + 1
			Text(Board, { LayoutOrder = order, Text = text, TextColor3 = color, TextSize = 12, Size = UDim2.new(1, -6, 0, 18) })
		end
		local function Card(rank, m)
			if query ~= "" and not (m.name:lower():find(query, 1, true) or m.display:lower():find(query, 1, true)) then return end
			order = order + 1
			local role = RoleOf(m.name) or "Member"
			local card = New("Frame", { LayoutOrder = order, BackgroundColor3 = CARD, Size = UDim2.new(1, -6, 0, 52) }, Board)
			Round(card, 10)
			Text(card, { Text = tostring(rank), TextColor3 = GREY, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0, 26, 1, 0) })
			local img = New("ImageLabel", { BackgroundColor3 = BG, Position = UDim2.fromOffset(36, 6),
				Size = UDim2.fromOffset(40, 40), Image = Head(m.id) }, card)
			Round(img, 20)
			Text(card, { Text = (role ~= "Member" and ("[" .. role:upper() .. "] ") or "") .. m.display, TextColor3 = ROLE_COLOR[role],
				Position = UDim2.fromOffset(84, 7), Size = UDim2.new(1, -170, 0, 18) })
			Text(card, { Text = "@" .. m.name .. (m.minutes and ("  •  Lv " .. Level(m.minutes)) or ""), TextColor3 = GREY, TextSize = 11,
				Position = UDim2.fromOffset(84, 27), Size = UDim2.new(1, -170, 0, 16) })
			Button(card, { Text = "View", BackgroundColor3 = ACCENT,
				Position = UDim2.new(1, -76, 0.5, -12), Size = UDim2.fromOffset(68, 24) },
				function() OpenProfile(m) end)
		end

		local rank = 0
		for _, section in ipairs({ { "Creator", "👑 CREATOR" }, { "Owner", "⭐ OWNERS" } }) do
			Header(section[2], ROLE_COLOR[section[1]])
			for _, name in ipairs(STAFF) do
				if ROLES[name] == section[1] then
					local found
					for _, m in ipairs(Members) do
						if m.name == name then found = m end
					end
					if not found and staffIds[name] then found = { id = staffIds[name], name = name, display = name } end
					if found then
						known[name] = true
						rank = rank + 1
						Card(rank, found)
					end
				end
			end
		end
		Header("👤 MEMBERS — ranked by level (" .. #Members .. " total)", GREY)
		for _, m in ipairs(Members) do
			if not known[m.name] and rank < 100 then
				rank = rank + 1
				Card(rank, m)
			end
		end
	end

	local function LoadBoard()
		local ok, data = Read(BASE .. "/members.json")
		if not ok then return end
		local list = {}
		for id, m in pairs(data or {}) do
			if tonumber(id) and type(m) == "table" and type(m.name) == "string" and m.name:match("^[%w_]+$") then
				-- display name comes from the database: only trust it for people in this server
				local plr = Players:GetPlayerByUserId(tonumber(id))
				table.insert(list, {
					id = tonumber(id), name = m.name,
					display = plr and plr.DisplayName or m.name,
					minutes = tonumber(m.minutes) or 0,
				})
			end
		end
		table.sort(list, function(a, b) return a.minutes > b.minutes end)
		Members = list
		Draw()
	end

	local function SaveMe()
		local url = BASE .. "/members/" .. LocalPlayer.UserId .. ".json"
		if not savedMinutes then
			local ok, data = Read(url)
			if not ok then return end
			savedMinutes = data and tonumber(data.minutes) or 0
		end
		Request("PUT", url, {
			name = LocalPlayer.Name, display = LocalPlayer.DisplayName,
			minutes = savedMinutes + math.floor((os.time() - StartTime) / 60),
		})
	end

	Track(Search:GetPropertyChangedSignal("Text"):Connect(Draw))
	Track(Search.FocusLost:Connect(function(enter)
		local query = Search.Text:match("^%s*@?(.-)%s*$")
		if not enter or query == "" then return end
		local q = query:lower()
		for _, m in ipairs(Members) do
			if m.name:lower() == q or m.display:lower() == q then return OpenProfile(m) end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name:lower() == q or p.DisplayName:lower() == q then
				return OpenProfile({ id = p.UserId, name = p.Name, display = p.DisplayName })
			end
		end
		local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(query) end)
		if ok and id then
			OpenProfile({ id = id, name = query, display = query })
		else
			Notify("Profile", "No user found", "circle-alert", 3)
		end
	end))

-- CREDIT
	local Credits = Scroll(pages.Credit, { Size = UDim2.fromScale(1, 1) })
	List(Credits, 2)
	local rows = {
		{ "ZERO MERCY ⚡", ROLE_COLOR.Creator, 20 },
		{ "NEW UPDATE", ACCENT, 13 },
		{ " ", WHITE, 8 },
		{ "CREATOR - Universe_DaddyXD 👑", ROLE_COLOR.Creator, 15 },
		{ "OWNER - ZMOWNER_SHAFI ⭐", ROLE_COLOR.Owner, 15 },
		{ "OWNER - ZM_ZENEX 🔥", Color3.fromRGB(80, 200, 255), 15 },
		{ " ", WHITE, 8 },
		{ "---BROTHER 👤---", WHITE, 15 },
		{ "CsX_Luffy", WHITE, 14 },
		{ " ", WHITE, 8 },
		{ "---LEADERS 💫---", Color3.fromRGB(80, 170, 255), 15 },
		{ "ZM_LUFFY", Color3.fromRGB(80, 170, 255), 14 },
		{ "ZM_UMAIR", Color3.fromRGB(80, 170, 255), 14 },
		{ "ZM_ALPHA", Color3.fromRGB(80, 170, 255), 14 },
		{ "ZM_BRAND", Color3.fromRGB(80, 170, 255), 14 },
		{ "ZM_SHIV", Color3.fromRGB(80, 170, 255), 14 },
		{ "ZM_BUNNY", Color3.fromRGB(80, 170, 255), 14 },
		{ "ZM_TALHA", Color3.fromRGB(80, 170, 255), 14 },
		{ " ", WHITE, 8 },
	}
	for i, r in ipairs(rows) do
		Text(Credits, { LayoutOrder = i, Text = r[1], TextColor3 = r[2], TextSize = r[3],
			TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, r[3] + 8) })
	end
	Button(Credits, { LayoutOrder = #rows + 1, Text = "Copy Discord invite", BackgroundColor3 = ACCENT,
		Size = UDim2.new(1, 0, 0, 32) }, function() CopyWithToast(DISCORD, "Discord invite") end)

	task.spawn(function()
		for _, name in ipairs(STAFF) do
			local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(name) end)
			if ok then staffIds[name] = id end
		end
		Draw()
		while Running do
			SaveMe()
			LoadBoard()
			task.wait(60)
		end
	end)
end)()
do
	
	local MARK = "`~ Zero•Mercy Anti Stealer Is Enabled ~`"
	local enabled, prevBio, warned = false, nil, false

	-- Life Together RP uses the game's Net module, Brookhaven uses a remote
	local function SendBio(text)
		local RS = game:GetService("ReplicatedStorage")
		local folder = RS:FindFirstChild("RE")
		local remote = folder and folder:FindFirstChild("1RPNam1eTex1t")
		if remote then
			return (pcall(function() remote:FireServer("RolePlayBio", text) end))
		end
		return (pcall(function()
			local send = getgenv and getgenv().Send
			if not send then
				local base = RS:FindFirstChild("Modules", true)
				send = require(base).net.send
			end
			send("bio", text)
		end))
	end

	local function SetAntiStealer(v)
		if v == enabled then return end
		enabled = v
		if v then
			local current = LocalPlayer:GetAttribute("bio")
			if type(current) == "string" and current ~= MARK then prevBio = current end
			if SendBio(MARK) then
				Notify("Celestial Syndicate", "~ Zero•Mercy Anti Stealer Is Enabled ~", "shield", 6)
			elseif not warned then
				warned = true
				Notify("Celestial Syndicate", "Bio could not be set in this game", "circle-alert", 4)
			end
		elseif prevBio then
			SendBio(prevBio)
		end
	end

	MainTab:Toggle({
		Title = "Anti Stealer bio",
		Desc  = "Shows the Zero Mercy tag in your bio",
		Icon  = "shield",
		Value = true,
		Callback = SetAntiStealer,
	})
	Track({ Disconnect = function() SetAntiStealer(false) end })
	task.spawn(function()
		SetAntiStealer(true)
		local lastNotice = 0
		while Running do
			task.wait(1)
			local current = LocalPlayer:GetAttribute("bio")
			if enabled and Running and type(current) == "string" and current ~= MARK then
				if SendBio(MARK) and os.clock() - lastNotice > 5 then
					lastNotice = os.clock()
					Notify("Celestial Syndicate", "Bio was changed, reverted back.", "shield", 3)
				end
			end
		end
	end)
end
MainTab:Section({ Title = "Stats" })
local Info = MainTab:Paragraph({
	Title     = "FPS: --   ·   Ping: -- ms",
	Desc      = "Measuring...",
	Image     = "activity",
	ImageSize = 22,
})
MainTab:Toggle({
	Title = "On-screen overlay",
	Desc  = "FPS and ping counter on top of the game",
	Icon  = "monitor",
	Value = false,
	Callback = function(state)
		OverlayEnabled = state
		SyncOverlay()
	end,
})
MainTab:Toggle({
	Flag  = "SpeedInOverlay",
	Title = "Show speed in overlay",
	Desc  = "Horizontal speed of your character (studs/s)",
	Icon  = "gauge",
	Value = false,
	Callback = function(state)
		ShowSpeed = state
		Box.Size = UDim2.fromOffset(state and 300 or 230, 28)
	end,
})
MainTab:Section({ Title = "This game" })
local GameInfo = MainTab:Paragraph({
	Title     = "Game info",
	Desc      = "Press the button to load",
	Image     = "info",
	ImageSize = 22,
	Buttons   = {
		{
			Title = "Load",
			Icon  = "download",
			Callback = function()
				task.spawn(function()
					local data = FetchJson("https://games.roblox.com/v1/games?universeIds=" .. game.GameId)
					local g = data and data.data and data.data[1]
					if not g then
						Notify("Error", "Could not load game info", "circle-alert", 3)
						return
					end
					pcall(function()
						GameInfo:SetTitle(tostring(g.name))
						GameInfo:SetDesc(string.format(
							"by %s  ·  playing now: %s  ·  visits: %s  ·  created: %s",
							tostring(g.creator and g.creator.name or "?"),
							tostring(g.playing or "?"),
							tostring(g.visits or "?"),
							tostring(g.created and g.created:sub(1, 10) or "?")
						))
					end)
				end)
			end,
		},
	},
})
MainTab:Section({ Title = "Server" })
MainTab:Button({
	Title = "Rejoin",
	Desc  = "Reconnect to this same server",
	Icon  = "refresh-cw",
	Callback = function()
		Notify("Rejoin", "Reconnecting...", "refresh-cw", 2)
		PushHistory()
		task.wait(0.3)
		Rejoin()
	end,
})
MainTab:Button({
	Title = "Server Hop",
	Desc  = "Teleport to a random different server",
	Icon  = "shuffle",
	Callback = ServerHop,
})
MainTab:Slider({
	Flag  = "HopMinPlayers",
	Title = "Hop filter: minimum players",
	Desc  = "0 = any server, higher = livelier servers",
	Step  = 1,
	Value = { Min = 0, Max = 30, Default = 0 },
	Callback = function(value) HopMinPlayers = value end,
})
MainTab:Button({
	Title = "Return to previous server",
	Desc  = "Go back to where you were before the last hop",
	Icon  = "undo-2",
	Callback = ReturnToPrevious,
})
MainTab:Toggle({
	Flag  = "AutoRejoin",
	Title = "Auto-rejoin on disconnect",
	Desc  = "Catches the 'Disconnected' prompt and joins back",
	Icon  = "plug-zap",
	Value = false,
	Callback = function(state) AutoRejoin = state end,
})
MainTab:Section({ Title = "Copy" })
MainTab:Button({
	Title = "Copy JobId",
	Icon  = "copy",
	Callback = function() CopyWithToast(game.JobId, "Server JobId") end,
})
MainTab:Button({
	Title = "Copy PlaceId",
	Icon  = "copy",
	Callback = function() CopyWithToast(tostring(game.PlaceId), "PlaceId") end,
})
MainTab:Button({
	Title = "Copy game link",
	Icon  = "link",
	Callback = function()
		CopyWithToast("https://www.roblox.com/games/" .. game.PlaceId, "Game link")
	end,
})
MainTab:Button({
	Title = "Copy invite link",
	Desc  = "Web link that joins this exact server",
	Icon  = "link",
	Callback = function()
		CopyWithToast(
			"https://www.roblox.com/games/start?placeId=" .. game.PlaceId
				.. "&gameInstanceId=" .. game.JobId,
			"Invite link"
		)
	end,
})
MainTab:Section({ Title = "Character" })
MainTab:Button({
	Title = "Respawn",
	Desc  = "Kill the character (same as the Reset button)",
	Icon  = "skull",
	Callback = Respawn,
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
MovTab:Section({ Title = "Movement" })
MovTab:Toggle({
	Flag  = "WalkSpeedOn",
	Title = "WalkSpeed",
	Desc  = "Custom walking speed",
	Icon  = "footprints",
	Value = false,
	Callback = function(state)
		Move.WalkSpeedOn = state
		if state then ApplyMovement() else ResetMovement() ; if Move.JumpOn then ApplyMovement() end end
	end,
})
MovTab:Slider({
	Flag  = "WalkSpeed",
	Title = "Speed",
	Step  = 1,
	Value = { Min = 16, Max = 300, Default = 16 },
	Callback = function(value)
		Move.WalkSpeed = value
		if Move.WalkSpeedOn then ApplyMovement() end
	end,
})
MovTab:Toggle({
	Flag  = "JumpOn",
	Title = "Jump (Power/Height)",
	Desc  = "Custom jump strength",
	Icon  = "arrow-up",
	Value = false,
	Callback = function(state)
		Move.JumpOn = state
		if state then ApplyMovement() else ResetMovement() ; if Move.WalkSpeedOn then ApplyMovement() end end
	end,
})
MovTab:Slider({
	Flag  = "JumpValue",
	Title = "Jump strength",
	Step  = 1,
	Value = { Min = 50, Max = 500, Default = 50 },
	Callback = function(value)
		Move.JumpValue = value
		if Move.JumpOn then ApplyMovement() end
	end,
})
MovTab:Toggle({
	Flag  = "InfJump",
	Title = "Infinite Jump",
	Desc  = "Jump again while in the air",
	Icon  = "chevrons-up",
	Value = false,
	Callback = function(state) Move.InfJump = state end,
})
MovTab:Section({ Title = "Flight" })
MovTab:Toggle({
	Flag  = "Fly",
	Title = "Fly (WASD + Space/Ctrl)",
	Desc  = "Camera-relative flight",
	Icon  = "feather",
	Value = false,
	Callback = function(state)
		Move.Fly = state
		if not state then StopFly() end
	end,
})
MovTab:Slider({
	Flag  = "FlySpeed",
	Title = "Fly speed",
	Step  = 5,
	Value = { Min = 10, Max = 300, Default = 60 },
	Callback = function(v) Move.FlySpeed = v end,
})
MovTab:Toggle({
	Flag  = "Noclip",
	Title = "Noclip",
	Desc  = "Walk through walls",
	Icon  = "ghost",
	Value = false,
	Callback = function(state) Move.Noclip = state end,
})
MovTab:Section({ Title = "Misc" })
MovTab:Toggle({
	Flag  = "AutoJump",
	Title = "Auto Jump",
	Desc  = "Jumps automatically every half a second",
	Icon  = "repeat",
	Value = false,
	Callback = function(state)
		Move.AutoJump = state
		task.spawn(function()
			while Running and Move.AutoJump do
				local hum = GetHum()
				if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
				task.wait(0.5)
			end
		end)
	end,
})
MovTab:Toggle({
	Title = "Spin",
	Desc  = "Character keeps rotating",
	Icon  = "rotate-cw",
	Value = false,
	Callback = SetSpin,
})
MovTab:Slider({
	Flag  = "SpinSpeed",
	Title = "Spin speed",
	Step  = 1,
	Value = { Min = 1, Max = 50, Default = 5 },
	Callback = function(v)
		Move.SpinSpeed = v
		if spinBAV then spinBAV.AngularVelocity = Vector3.new(0, v, 0) end
	end,
})
MovTab:Toggle({
	Title = "Freeze",
	Desc  = "Anchor the character in place",
	Icon  = "snowflake",
	Value = false,
	Callback = function(state)
		Move.Freeze = state
		local hrp = GetHRP()
		if hrp then hrp.Anchored = state end
	end,
})
MovTab:Button({
	Title = "Sit / stand up",
	Icon  = "armchair",
	Callback = function()
		local hum = GetHum()
		if hum then hum.Sit = not hum.Sit end
	end,
})
MovTab:Button({
	Title = "Reset movement",
	Desc  = "Restore default speed and jump",
	Icon  = "rotate-ccw",
	Callback = function()
		Move.WalkSpeedOn, Move.JumpOn = false, false
		ResetMovement()
		Notify("Celestial Syndicate", "Movement reset", "check", 2)
	end,
})
TPTab:Section({ Title = "To players" })
local selectedPlayer = nil
local function PlayerNames()
	local names = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then table.insert(names, p.Name) end
	end
	return names
end
local playerDropdown = TPTab:Dropdown({
	Title  = "Select player",
	Values = PlayerNames(),
	Value  = nil,
	Callback = function(option) selectedPlayer = option end,
})
TPTab:Button({
	Title = "Refresh player list",
	Icon  = "refresh-cw",
	Callback = function()
		pcall(function() playerDropdown:Refresh(PlayerNames()) end)
		Notify("Celestial Syndicate", "List refreshed", "refresh-cw", 2)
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
TPTab:Button({
	Title = "TP to selected player",
	Icon  = "locate",
	Callback = function()
		if selectedPlayer and TpToPlayer(selectedPlayer) then
			Notify("Celestial Syndicate", "Teleported to " .. selectedPlayer, "check", 2)
		else
			Notify("Celestial Syndicate", "Player not found", "circle-alert", 3)
		end
	end,
})
TPTab:Button({
	Title = "TP to random player",
	Icon  = "dices",
	Callback = function()
		local list = PlayerNames()
		if #list > 0 then TpToPlayer(list[math.random(1, #list)]) end
	end,
})
TPTab:Section({ Title = "Positioning" })
TPTab:Toggle({
	Flag  = "ClickTP",
	Title = "Click TP",
	Desc  = "Ctrl + LMB = teleport to the clicked spot",
	Icon  = "mouse-pointer-click",
	Value = false,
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
TPTab:Button({
	Title = "TP forward 10 studs",
	Icon  = "arrow-right",
	Callback = function()
		local hrp = GetHRP()
		if hrp then hrp.CFrame = hrp.CFrame * CFrame.new(0, 0, -10) end
	end,
})
TPTab:Toggle({
	Flag  = "AntiVoid",
	Title = "Anti-Void",
	Desc  = "Teleports you back to safety when falling into the void",
	Icon  = "shield",
	Value = false,
	Callback = function(state) Move.AntiVoid = state end,
})
TPTab:Section({ Title = "Waypoints" })
local waypointName = "spot1"
local selectedWaypoint = nil
local waypointDropdown
TPTab:Input({
	Title = "Waypoint name",
	Value = "spot1",
	Placeholder = "Enter a name...",
	Callback = function(text)
		if text and text ~= "" then waypointName = text end
	end,
})
TPTab:Button({
	Title = "Save waypoint",
	Desc  = "Remember the current position",
	Icon  = "bookmark",
	Callback = function()
		local hrp = GetHRP()
		if hrp then
			Waypoints[waypointName] = hrp.CFrame
			local names = {}
			for n in pairs(Waypoints) do table.insert(names, n) end
			table.sort(names)
			pcall(function() waypointDropdown:Refresh(names) end)
			Notify("Celestial Syndicate", "Saved: " .. waypointName, "bookmark", 2)
		end
	end,
})
waypointDropdown = TPTab:Dropdown({
	Title  = "Select waypoint",
	Values = {},
	Callback = function(option) selectedWaypoint = option end,
})
TPTab:Button({
	Title = "TP to waypoint",
	Icon  = "map-pin",
	Callback = function()
		local hrp = GetHRP()
		if hrp and selectedWaypoint and Waypoints[selectedWaypoint] then
			hrp.CFrame = Waypoints[selectedWaypoint]
		end
	end,
})
TPTab:Button({
	Title = "Delete all waypoints",
	Icon  = "trash-2",
	Callback = function()
		table.clear(Waypoints)
		pcall(function() waypointDropdown:Refresh({}) end)
	end,
})
ESPTab:Section({ Title = "Players" })
ESPTab:Toggle({
	Flag  = "EspNames",
	Title = "Names + distance",
	Desc  = "Nickname and distance above heads",
	Icon  = "tag",
	Value = false,
	Callback = function(state)
		Esp.Names = state
		RefreshAllEsp()
	end,
})
ESPTab:Toggle({
	Flag  = "EspHighlight",
	Title = "Highlight",
	Desc  = "Players visible through walls",
	Icon  = "lightbulb",
	Value = false,
	Callback = function(state)
		Esp.Highlight = state
		RefreshAllEsp()
	end,
})
ESPTab:Button({
	Title = "Refresh ESP",
	Icon  = "refresh-cw",
	Callback = function()
		RefreshAllEsp()
		Notify("Celestial Syndicate", "ESP refreshed", "refresh-cw", 2)
	end,
})
VisTab:Section({ Title = "Crosshair" })
VisTab:Toggle({
	Flag  = "Crosshair",
	Title = "Custom crosshair",
	Desc  = "Cosmetic overlay in the middle of the screen",
	Icon  = "crosshair",
	Value = false,
	Callback = function(state) Cross.Enabled = state end,
})
VisTab:Dropdown({
	Flag   = "CrossStyle",
	Title  = "Style",
	Values = { "Cross", "Dot" },
	Value  = "Cross",
	Callback = function(style)
		CrossStyle = style
		RebuildCrosshair()
	end,
})
VisTab:Slider({
	Flag  = "CrossSize",
	Title = "Size",
	Step  = 1,
	Value = { Min = 4, Max = 20, Default = 8 },
	Callback = function(value)
		CrossSize = value
		RebuildCrosshair()
	end,
})
VisTab:Dropdown({
	Flag   = "CrossColor",
	Title  = "Color",
	Values = { "White", "Red", "Green", "Cyan", "Yellow", "Magenta" },
	Value  = "White",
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
VisTab:Section({ Title = "Camera" })
VisTab:Slider({
	Flag  = "FOV",
	Title = "Field of view",
	Desc  = "Default is 70",
	Step  = 1,
	Value = { Min = 40, Max = 120, Default = math.floor(DefaultFOV) },
	Callback = function(value)
		pcall(function() workspace.CurrentCamera.FieldOfView = value end)
	end,
})
VisTab:Button({
	Title = "Reset FOV",
	Icon  = "rotate-ccw",
	Callback = function()
		pcall(function() workspace.CurrentCamera.FieldOfView = DefaultFOV end)
	end,
})
VisTab:Button({
	Title = "Unlock zoom",
	Desc  = "Remove the camera zoom-out limit",
	Icon  = "zoom-out",
	Callback = function()
		LocalPlayer.CameraMaxZoomDistance = math.huge
		Notify("Celestial Syndicate", "Zoom unlocked", "check", 2)
	end,
})
VisTab:Section({ Title = "Lighting & world" })
VisTab:Toggle({
	Flag  = "Fullbright",
	Title = "Fullbright",
	Desc  = "Maximum brightness, no darkness",
	Icon  = "sun",
	Value = false,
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
VisTab:Toggle({
	Flag  = "NoFog",
	Title = "No Fog",
	Desc  = "Remove fog",
	Icon  = "cloud-off",
	Value = false,
	Callback = function(state)
		Lighting.FogEnd = state and 1e9 or OriginalLighting.FogEnd
	end,
})
VisTab:Slider({
	Flag  = "ClockTime",
	Title = "Time of day",
	Step  = 1,
	Value = { Min = 0, Max = 24, Default = math.floor(OriginalLighting.ClockTime) },
	Callback = function(v) Lighting.ClockTime = v end,
})
VisTab:Slider({
	Flag  = "Gravity",
	Title = "Gravity",
	Desc  = "Default is 196",
	Step  = 5,
	Value = { Min = 0, Max = 350, Default = math.floor(DefaultGravity) },
	Callback = function(v) workspace.Gravity = v end,
})
VisTab:Section({ Title = "Screenshot mode" })
VisTab:Toggle({
	Flag  = "HideNames",
	Title = "Hide player names",
	Desc  = "Hides nametags above characters (client-side)",
	Icon  = "venetian-mask",
	Value = false,
	Callback = SetNamesHidden,
})
VisTab:Button({
	Title = "Screenshot mode: everything off",
	Desc  = "Hides Roblox UI, this hub, overlay and nametags for 5 seconds",
	Icon  = "camera",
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
			Notify("Screenshot mode", "Back to normal", "camera", 2)
		end)
	end,
})
PerfTab:Section({ Title = "Graphics presets" })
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
		Notify("Graphics", "Restored defaults", "check", 2)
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
	Notify("Graphics", name .. " applied", "zap", 2)
end
PerfTab:Dropdown({
	Flag   = "GfxPreset",
	Title  = "Quality preset",
	Values = { "Default", "Medium", "Low", "Ultra Low" },
	Value  = "Default",
	Callback = ApplyPreset,
})
PerfTab:Section({ Title = "Granular" })
PerfTab:Toggle({
	Flag  = "NoParticles",
	Title = "Disable particles",
	Desc  = "Turns off emitters, trails, smoke, fire (new ones too)",
	Icon  = "sparkles",
	Value = false,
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
			Saved.ParticleConn = Track(workspace.DescendantAdded:Connect(function(v)
				if isEffect(v) then pcall(function() v.Enabled = false end) end
			end))
		else
			if Saved.ParticleConn then
				Saved.ParticleConn:Disconnect()
				Saved.ParticleConn = nil
			end
			Notify("Particles", "New effects allowed again. Existing ones stay off until rejoin.", "info", 4)
		end
	end,
})
PerfTab:Button({
	Title = "Strip textures and effects",
	Desc  = "Big boost, but only revertible by rejoining",
	Icon  = "eraser",
	Callback = function()
		Window:Dialog({
			Title   = "Are you sure?",
			Content = "All textures, decals and particles will be removed until you rejoin the server.",
			Buttons = {
				{ Title = "Cancel" },
				{
					Title   = "Strip",
					Variant = "Primary",
					Callback = function()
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
							Notify("Done", "Objects processed: " .. count, "check", 4)
						end)
					end,
				},
			},
		})
	end,
})
PerfTab:Section({ Title = "Frame cap" })
PerfTab:Slider({
	Flag  = "FPSCap",
	Title = "FPS cap",
	Desc  = "Works if your executor supports setfpscap",
	Step  = 10,
	Value = { Min = 30, Max = 360, Default = 240 },
	Callback = function(value)
		local cap = setfpscap or set_fps_cap or (syn and syn.set_fps_cap)
		if cap then pcall(cap, value) end
	end,
})
PerfTab:Section({ Title = "Sound" })
PerfTab:Slider({
	Flag  = "Volume",
	Title = "Master volume",
	Step  = 5,
	Value = { Min = 0, Max = 100, Default = 100 },
	Callback = function(value)
		pcall(function()
			game:GetService("UserSettings"):GetService("UserGameSettings").MasterVolume = value / 100
		end)
	end,
})
PerfTab:Section({ Title = "Other" })
local AfkInfo
PerfTab:Toggle({
	Flag  = "AntiAFK",
	Title = "Anti-AFK",
	Desc  = "Prevents the 20 minute idle kick",
	Icon  = "coffee",
	Value = false,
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
					pcall(function()
						AfkInfo:SetDesc("Idle kicks prevented this session: " .. AfkCount)
					end)
				end))
			end)
			if not ok then
				Notify("Failed", "VirtualUser is not available in this environment", "circle-alert", 4)
			end
		end
	end,
})
AfkInfo = PerfTab:Paragraph({
	Title     = "Anti-AFK stats",
	Desc      = "Idle kicks prevented this session: 0",
	Image     = "shield",
	ImageSize = 22,
})
local Cards = {}
local function ClearCards()
	for _, card in ipairs(Cards) do
		pcall(function() card:Destroy() end)
	end
	table.clear(Cards)
end
local function BuildCard(plr)
	local config = {
		Title     = plr.DisplayName .. (plr == LocalPlayer and "  (you)" or ""),
		Desc      = string.format("@%s  ·  UserId: %d  ·  account age %d days", plr.Name, plr.UserId, plr.AccountAge),
		Image     = "rbxthumb://type=AvatarHeadShot&id=" .. plr.UserId .. "&w=48&h=48",
		ImageSize = 36,
		Buttons   = {
			{
				Title = "Username",
				Icon  = "copy",
				Callback = function() CopyWithToast(plr.Name, "@" .. plr.Name) end,
			},
			{
				Title = "Profile",
				Icon  = "link",
				Callback = function()
					CopyWithToast("https://www.roblox.com/users/" .. plr.UserId .. "/profile", "Profile link")
				end,
			},
		},
	}
	local ok, card = pcall(function() return PlrTab:Paragraph(config) end)
	if not ok or not card then
		config.Image = "user"
		config.ImageSize = 22
		card = PlrTab:Paragraph(config)
	end
	return card
end
local function Refresh()
	ClearCards()
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		if a == b then return false end
		if a == LocalPlayer then return true end
		if b == LocalPlayer then return false end
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	for _, plr in ipairs(list) do
		table.insert(Cards, BuildCard(plr))
	end
end
PlrTab:Section({ Title = "Actions" })
PlrTab:Button({
	Title = "Refresh list",
	Icon  = "refresh-cw",
	Callback = Refresh,
})
PlrTab:Section({ Title = "In server" })
Track(Players.PlayerAdded:Connect(function(plr)
	HookEspRespawn(plr)
	if NamesHidden then
		task.delay(1, function()
			if NamesHidden then SetNamesHidden(true) end
		end)
	end
end))
Track(Players.PlayerRemoving:Connect(RemoveEsp))
UITab:Section({ Title = "Appearance" })
UITab:Dropdown({
	Flag   = "Theme",
	Title  = "Theme",
	Values = { "Dark", "Light", "Rose", "Plant", "Indigo", "Sky", "Violet", "Amber" },
	Value  = "Dark",
	Callback = function(theme)
		pcall(function() WindUI:SetTheme(theme) end)
	end,
})
UITab:Slider({
	Flag  = "UIScale",
	Title = "Menu scale",
	Step  = 5,
	Value = { Min = 60, Max = 130, Default = 100 },
	Callback = function(value)
		pcall(function() Window:SetUIScale(value / 100) end)
	end,
})
UITab:Keybind({
	Flag  = "ToggleKey",
	Title = "Menu toggle key",
	Desc  = "Opens and closes the hub",
	Value = "RightControl",
	Callback = function(key)
		pcall(function() Window:SetToggleKey(Enum.KeyCode[key]) end)
	end,
})
UITab:Section({ Title = "Roblox UI" })
UITab:Toggle({
	Flag  = "CleanScreen",
	Title = "Clean screen",
	Desc  = "Hides the whole Roblox interface, handy for screenshots",
	Icon  = "camera",
	Value = false,
	Callback = function(state)
		CleanScreen = state
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, not state) end)
		pcall(function() StarterGui:SetCore("TopbarEnabled", not state) end)
		SyncOverlay()
	end,
})
UITab:Toggle({
	Flag  = "HideChat",
	Title = "Hide chat",
	Icon  = "message-square-off",
	Value = false,
	Callback = function(state)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not state) end)
	end,
})
UITab:Toggle({
	Flag  = "HideList",
	Title = "Hide player list",
	Icon  = "list-x",
	Value = false,
	Callback = function(state)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not state) end)
	end,
})
UITab:Section({ Title = "Script" })
UITab:Button({
	Title = "Save settings",
	Desc  = "They will be restored on the next launch",
	Icon  = "save",
	Callback = function()
		local ok = pcall(function() Config:Save() end)
		Notify(ok and "Saved" or "Failed",
			ok and "Settings written to disk" or "This executor cannot write files",
			ok and "check" or "circle-alert", 3)
	end,
})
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
UITab:Button({
	Title = "Unload script",
	Desc  = "Disconnects everything, restores UI, FOV, graphics and physics",
	Icon  = "log-out",
	Color = Color3.fromHex("#ff4830"),
	Callback = Unload,
})
pcall(function()
	Window:OnDestroy(Unload)
end)
task.spawn(function()
	while Running and task.wait(0.5) do
		Ping = GetPing()
		pcall(function()
			Info:SetTitle(string.format("FPS: %d   ·   Ping: %d ms", FPS, Ping))
			Info:SetDesc(string.format(
				"Players: %d/%d   ·   in server: %s",
				#Players:GetPlayers(), Players.MaxPlayers, FormatTime(os.time() - StartTime)
			))
			if ShowSpeed then
				Label.Text = string.format("FPS %d  ·  PING %d ms  ·  SPD %d", FPS, Ping, GetSpeed())
			else
				Label.Text = string.format("FPS %d  ·  PING %d ms", FPS, Ping)
			end
		end)
	end
end)
-- OTHER TAB (inside a function so the script stays under Lua's local limit)
;(function()
	local Tab = Tabs.Other
	local targets = {}

	local function getP(name) return name and Players:FindFirstChild(name) end
	local function root(plr)
		local c = plr and plr.Character
		return c and c:FindFirstChild("HumanoidRootPart")
	end
	local function myAnimator()
		local c = LocalPlayer.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		return h and h:FindFirstChildOfClass("Animator")
	end
	local function newSec(title) Tab:Section({ Title = title }) end
	local function targetDrop(key)
		local function names()
			local list = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LocalPlayer then table.insert(list, p.Name) end
			end
			return list
		end
		local drop = Tab:Dropdown({ Title = "Player", Values = names(), Multi = false, AllowNone = true,
			Callback = function(o) targets[key] = type(o) == "table" and (o.Title or o[1]) or o end })
		local function refresh() task.defer(function() pcall(function() drop:Refresh(names()) end) end) end
		Track(Players.PlayerAdded:Connect(refresh))
		Track(Players.PlayerRemoving:Connect(refresh))
	end

	-- Sky Destroyer v2
	do
		newSec("Sky Destroyer v2")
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
				Notify("Sky Destroyer", "Emote failed to load", "circle-alert", 3)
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
		Tab:Toggle({ Title = "Sky Destroyer v2", Desc = "Plays the emote (replays after respawn).", Icon = "hammer", Value = false,
			Callback = function(state)
				SK.on = state
				if state then play() else stopTrack() end
			end })
		Tab:Slider({ Title = "Speed", Step = 1, Value = { Min = 1, Max = 100, Default = 1 },
			Callback = function(v)
				SK.speed = math.floor(v)
				if SK.track then pcall(function() SK.track:AdjustSpeed(SK.speed) end) end
			end })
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
		newSec("Stand By")
		local mode = "BACK"
		targetDrop("stand")
		Tab:Dropdown({ Title = "Side", Values = { "BACK", "FRONT", "LEFT", "RIGHT" }, Value = "BACK", Multi = false,
			Callback = function(o) mode = o end })
		local start, stop = follower("stand", function(tr)
			if mode == "FRONT" then return tr.CFrame.LookVector * 5
			elseif mode == "LEFT" then return -tr.CFrame.RightVector * 5
			elseif mode == "RIGHT" then return tr.CFrame.RightVector * 5 end
			return -tr.CFrame.LookVector * 5
		end)
		Tab:Toggle({ Title = "Stand By", Desc = "Follow and stand next to the selected player.", Icon = "user", Value = false,
			Callback = function(state) if state then start() else stop() end end })
	end

	do
		newSec("Headstand")
		local height = 13
		targetDrop("head")
		Tab:Slider({ Title = "Height", Step = 1, Value = { Min = 3, Max = 40, Default = 13 },
			Callback = function(v) height = v end })
		local start, stop = follower("head", function() return Vector3.new(0, height, 0) end)
		Tab:Toggle({ Title = "Headstand", Desc = "Hover above the selected player.", Icon = "arrow-down", Value = false,
			Callback = function(state) if state then start() else stop() end end })
	end

	-- Celestial Emote Mirror
	do
		newSec("Celestial Emote Mirror")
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
		targetDrop("mirror")
		Tab:Toggle({ Title = "Mirror Emotes", Desc = "Copy the emote the selected player is playing.", Icon = "copy", Value = false,
			Callback = function(state)
				if state and not targets.mirror then Notify("Emote Mirror", "Select a player first", "info", 3) end
				if state then start() else stop() end
			end })
		Track({ Disconnect = stop })
	end
end)()
-- SHIELD TAB
;(function()
	local Tab = Tabs.Shield
	local RS = game:GetService("RunService")
	local lp = LocalPlayer
	local origHeight = workspace.FallenPartsDestroyHeight
	local conns, loops = {}, {}

	local function stop(key)
		if conns[key] then conns[key]:Disconnect() conns[key] = nil end
		loops[key] = nil
	end
	local function loop(key, delay, fn)
		local token = {}
		loops[key] = token
		task.spawn(function()
			while Running and loops[key] == token do
				pcall(fn)
				task.wait(delay)
			end
		end)
	end
	local function rootOf(plr)
		return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	end
	local function zero(root)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
	local function myVehicle()
		local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		local seat = h and h.SeatPart
		local folder = workspace:FindFirstChild("Vehicles")
		if not (seat and folder) then return nil end
		for _, car in ipairs(folder:GetChildren()) do
			if seat:IsDescendantOf(car) then return car end
		end
	end
	local function toggle(title, desc, icon, callback)
		Tab:Toggle({ Title = title, Desc = desc, Icon = icon, Value = false, Callback = callback })
	end

	toggle("Anti Void", "Stops you dying in the void.", "shield", function(v)
		workspace.FallenPartsDestroyHeight = v and 0/0 or origHeight
	end)

	do
		local sitConns, on, token, seatModule, sendNet = {}, false, nil, nil, nil
		local function drop()
			for _, c in ipairs(sitConns) do c:Disconnect() end
			sitConns = {}
		end
		local function humOf()
			return lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		end
		-- Life Together's own modules; does nothing in other games
		local function loadGame()
			local base = game:GetService("ReplicatedStorage"):FindFirstChild("Modules", true)
			if not base then return end
			pcall(function() sendNet = (getgenv and getgenv().Send) or require(base).net.send end)
			pcall(function() seatModule = require(base:FindFirstChild("Seat", true)) end)
		end
		local lastSend = 0
		local function stand()
			local h = humOf()
			if not h then return end
			local seat = h.SeatPart
			local carried = h:GetAttribute("InHumanoidVehicle") ~= nil
			if not (h.Sit or seat or carried) then return end
			if seat then
				-- switch the seat off for a moment so you do not sit straight back down
				pcall(function() seat.Disabled = true seat:SetAttribute("Disabled", true) end)
				task.delay(0.35, function()
					pcall(function() seat.Disabled = false seat:SetAttribute("Disabled", false) end)
				end)
				local weld = seat:FindFirstChild("SeatWeld")
				if weld then weld:Destroy() end
			end
			h.Sit = false
			h:ChangeState(Enum.HumanoidStateType.Jumping)
			if sendNet and os.clock() - lastSend > 0.15 then
				lastSend = os.clock()
				pcall(sendNet, "stop_sitting")
			end
			local root = rootOf(lp)
			if root and (seat or carried) then root.CFrame = root.CFrame * CFrame.new(0, 3, -2) end
		end
		local function hook(char)
			drop()
			local h = char and char:WaitForChild("Humanoid", 5)
			if not (h and on) then return end
			h:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
			local function check() task.defer(function() if on then pcall(stand) end end) end
			table.insert(sitConns, h:GetPropertyChangedSignal("Sit"):Connect(check))
			table.insert(sitConns, h:GetPropertyChangedSignal("SeatPart"):Connect(check))
			table.insert(sitConns, h:GetAttributeChangedSignal("InHumanoidVehicle"):Connect(check))
			check()
		end
		toggle("Anti Sit", "Gets you out of seats and carry vehicles.", "armchair", function(v)
			on = v
			stop("sit")
			drop()
			if v then
				loadGame()
				if seatModule then pcall(function() seatModule.enabled.set(false) end) end
				conns.sit = lp.CharacterAdded:Connect(hook)
				task.spawn(hook, lp.Character)
				token = {}
				local mine = token
				task.spawn(function()
					while Running and on and token == mine do
						pcall(stand)
						task.wait(0.2)
					end
				end)
			else
				if seatModule then pcall(function() seatModule.enabled.set(true) end) end
				local h = humOf()
				if h then h:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end
			end
		end)
		Track({ Disconnect = function() on = false drop() end })
	end

	toggle("Anti AFK", "Stops the idle kick.", "clock", function(v)
		stop("afk")
		if not v then return end
		conns.afk = lp.Idled:Connect(function()
			local vu = game:GetService("VirtualUser")
			vu:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
			task.wait(1)
			vu:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
		end)
	end)

	toggle("Anti Fling (no collide)", "Turns off your collisions.", "shield-check", function(v)
		stop("collide")
		if not v then return end
		conns.collide = RS.Stepped:Connect(function()
			if not lp.Character then return end
			for _, d in ipairs(lp.Character:GetDescendants()) do
				if d:IsA("BasePart") then d.CanCollide = false end
			end
		end)
	end)

	toggle("Anti Fling (speed)", "Stops sudden spinning or flying.", "shield", function(v)
		stop("speed")
		if not v then return end
		loop("speed", 0.1, function()
			local root = rootOf(lp)
			if not root or myVehicle() then return end
			if root.AssemblyLinearVelocity.Magnitude > 220 or root.AssemblyAngularVelocity.Magnitude > 60 then zero(root) end
		end)
	end)

	local touched = {}
	toggle("Anti Car Fling", "Other players' cars cannot push you.", "car", function(v)
		stop("car")
		if not v then
			for p in pairs(touched) do pcall(function() p.CanCollide = true end) end
			touched = {}
			return
		end
		loop("car", 0.3, function()
			local folder = workspace:FindFirstChild("Vehicles")
			if not folder then return end
			local mine = myVehicle()
			for _, car in ipairs(folder:GetChildren()) do
				if car ~= mine then
					for _, d in ipairs(car:GetDescendants()) do
						if d:IsA("BasePart") and d.CanCollide then
							touched[d] = true
							d.CanCollide = false
						end
					end
				end
			end
		end)
	end)

	local function antiBang(key, title, desc, dist, enter, hold, leave)
		local inside, saved, lastRoot = false, nil, nil
		toggle(title, desc, "shield", function(v)
			stop(key)
			if not v then
				local root = rootOf(lp)
				if inside and root then pcall(leave, root, lp.Character, saved) end
				inside = false
				return
			end
			workspace.FallenPartsDestroyHeight = 0/0
			conns[key] = RS.Heartbeat:Connect(function()
				local root = rootOf(lp)
				if not root then return end
				if root ~= lastRoot then lastRoot, inside = root, false end
				local ref = inside and saved.Position or root.Position
				local near = false
				for _, p in ipairs(Players:GetPlayers()) do
					local r = p ~= lp and rootOf(p)
					if r and (ref - r.Position).Magnitude <= dist then near = true break end
				end
				if near then
					if not inside then saved, inside = root.CFrame, true pcall(enter, root, lp.Character, saved)
					else pcall(hold, root, lp.Character, saved) end
				elseif inside then
					inside = false
					pcall(leave, root, lp.Character, saved)
				end
			end)
		end)
	end

	local function hide(root, ch, sv)
		root.CFrame = CFrame.new(sv.X, -2400, sv.Z)
		zero(root)
	end
	local function back(root, ch, sv)
		for _, c in ipairs(ch:GetChildren()) do
			if c:IsA("BasePart") then c.CanTouch, c.CanCollide, c.Anchored = true, true, false end
		end
		root.CFrame = sv
		zero(root)
	end
	local function hideNoTouch(root, ch, sv)
		for _, c in ipairs(ch:GetChildren()) do
			if c:IsA("BasePart") then c.CanTouch, c.CanCollide = false, false end
		end
		root.CFrame = CFrame.new(sv.X, -2500, sv.Z)
		zero(root)
	end
	antiBang("bang1", "Anti Bang v1", "Hides under the map.", 9, hide, hide, back)
	antiBang("bang2", "Anti Bang v2", "Hides and turns touch off.", 7, hideNoTouch, hideNoTouch, back)
	antiBang("bang3", "Anti Bang v3", "Freezes you high in the sky.", 9,
		function(root, ch, sv) root.Anchored = true root.CFrame = sv + Vector3.new(0, 5000, 0) end,
		function(root) root.Anchored = true end,
		function(root, ch, sv) root.Anchored = false root.CFrame = sv zero(root) end)

	Track({ Disconnect = function()
		for key in pairs(conns) do stop(key) end
		loops = {}
		workspace.FallenPartsDestroyHeight = origHeight
	end })
end)()


-- Troll and Zm Spammer tabs are intentionally empty


pcall(function()
	Config:Load()
end)
SyncOverlay()
Notify("Celestial Syndicate", "Loaded ✓", "check", 4)
print("Celestial Syndicate loaded!")
--enjoy!