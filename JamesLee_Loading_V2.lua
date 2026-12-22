local TweenService = game:GetService("TweenService")
local lp = game:GetService("Players").LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

local LOAD_TIME = 6
local RED = Color3.fromRGB(230, 30, 55)
local WHITE = Color3.new(1, 1, 1)

local old = pg:FindFirstChild("JamesLeeLoading")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "JamesLeeLoading"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
gui.Parent = pg

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, gui)
new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(8, 0, 2), Color3.fromRGB(70, 6, 14)) }, bg)

local B64 = table.concat({
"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",
})

local function decode(data)
	local alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local map = {}
	for i = 1, 64 do map[alpha:byte(i)] = i - 1 end
	local out, acc, bits = {}, 0, 0
	for i = 1, #data do
		local v = map[data:byte(i)]
		if v then
			acc = acc * 64 + v
			bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				out[#out + 1] = string.char(math.floor(acc / 2 ^ bits))
				acc = acc % 2 ^ bits
			end
		end
	end
	return table.concat(out)
end

local photo = new("ImageLabel", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.94, 0.5),
	Size = UDim2.fromScale(0.3, 0.75), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
}, bg)
pcall(function()
	writefile("JamesLee_photo.jpg", decode(B64))
	photo.Image = (getcustomasset or getsynasset)("JamesLee_photo.jpg")
end)

local function text(str, y, height, color, font, x)
	return new("TextLabel", {
		BackgroundTransparency = 1, Text = str, TextColor3 = color, Font = font,
		TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(x or 0.08, y), Size = UDim2.fromScale(0.52, height),
	}, bg)
end

local top = text("Y A D S A N", 0.2, 0.07, RED, Enum.Font.GothamBold, -0.8)
local name = text("JAMES LEE", 0.29, 0.22, WHITE, Enum.Font.GothamBlack, -0.8)
text("Welcome, " .. lp.DisplayName, 0.55, 0.045, Color3.fromRGB(190, 160, 160), Enum.Font.Gotham)

local bar = new("Frame", { Position = UDim2.fromScale(0.08, 0.72), Size = UDim2.fromScale(0.6, 0.018), BackgroundColor3 = Color3.fromRGB(40, 8, 12), BorderSizePixel = 0 }, bg)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = RED, BorderSizePixel = 0 }, bar)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
local percent = text("0%", 0.75, 0.045, WHITE, Enum.Font.GothamBold)

local slide = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
TweenService:Create(top, slide, { Position = UDim2.fromScale(0.08, 0.2) }):Play()
task.wait(0.15)
TweenService:Create(name, slide, { Position = UDim2.fromScale(0.08, 0.29) }):Play()

TweenService:Create(fill, TweenInfo.new(LOAD_TIME, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
local start = os.clock()
while os.clock() - start < LOAD_TIME do
	percent.Text = math.floor((os.clock() - start) / LOAD_TIME * 100) .. "%"
	task.wait()
end
percent.Text = "100%"
task.wait(0.4)
gui:Destroy()
