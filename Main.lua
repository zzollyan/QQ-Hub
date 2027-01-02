local splash = Instance.new("ScreenGui")
splash.Name = "QQHubLoading"
splash.DisplayOrder = 1000000
if not pcall(function() splash.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
	splash.Parent = app.player:WaitForChild("PlayerGui")
end
local loading = Instance.new("TextLabel")
loading.AnchorPoint = Vector2.new(0.5, 0.5)
loading.Position = UDim2.fromScale(0.5, 0.5)
loading.Size = UDim2.fromOffset(320, 80)
loading.BackgroundColor3 = Color3.fromHex("160D2B")
loading.TextColor3 = Color3.fromHex("E5B5FF")
loading.Font = Enum.Font.GothamBold
loading.TextSize = 22
loading.Text = "👑 QQ Hub  •  Loading..."
loading.Parent = splash
local bar = Instance.new("Frame")
bar.Position = UDim2.new(0, 16, 1, -12)
bar.Size = UDim2.fromOffset(0, 4)
bar.BackgroundColor3 = Color3.fromHex("8B35FF")
bar.BorderSizePixel = 0
bar.Parent = loading
app.Tween:Create(bar, TweenInfo.new(0.6), { Size = UDim2.fromOffset(288, 4) }):Play()
task.wait(0.6)

local ok, err = pcall(app.buildUI, "home")
if ok then
	splash:Destroy()
else
	loading.Size = UDim2.fromOffset(520, 160)
	loading.TextWrapped = true
	loading.Text = "QQ Hub error: " .. tostring(err)
	shared.QQHub = nil
end

app.applyScreen()
if app.cfg.boost then app.enableBoost() end
if app.cfg.gfx > 0 then app.setQuality(app.cfg.gfx) end
if app.cfg.lowTexture then app.setLowTexture(true) end
if app.cfg.noEffects then app.setEffects(true) end
if app.cfg.play then app.restartMacro() end
app.log("INFO", "QQ Hub " .. app.VERSION .. " loaded")
