if shared.QQHub then return end
shared.QQHub = true
if not game:IsLoaded() then game.Loaded:Wait() end

app.VERSION = "v2.0.0"
app.BASE_URL = "https://raw.githubusercontent.com/zzollyan/QQ-Hub/main/"
app.Players = game:GetService("Players")
app.UIS = game:GetService("UserInputService")
app.Http = game:GetService("HttpService")
app.Tween = game:GetService("TweenService")
app.RunService = game:GetService("RunService")
app.Lighting = game:GetService("Lighting")
app.GuiService = game:GetService("GuiService")
app.Teleport = game:GetService("TeleportService")
app.player = app.Players.LocalPlayer

function app.load(file)
	local ok, data = pcall(function()
		if isfile(file) then return app.Http:JSONDecode(readfile(file)) end
	end)
	return ok and data or nil
end
function app.store(file, data)
	return (pcall(function() writefile(file, app.Http:JSONEncode(data)) end))
end

local AUTOMATION = { "replay", "nextStage", "lobby", "start", "skip", "claim", "clicker", "repeatClick", "virtual", "smart", "buff", "ability", "autoSell", "place", "upgrade", "play", "kaitun", "hideRewards", "adaptive", "autoQuest", "paused", "skipSummon" }
app.defaults = {
	lang = "en", boost = false, noEffects = false, black = false, cap = true, afk = true, rejoin = true, auto = true, esp = false,
	notify = true, sound = false, anim = true, uiScale = 100,
	loop = false, speed = 1, repeats = 1, gap = 15, delay = 8, retryFor = 60, waveSync = false,
	focus = false, maxUnits = 4, spacing = 4, sellWave = 0, abilityEvery = 8, buffEvery = 10, placeOrder = 1,
	theme = "dark", gfx = 0, lowTexture = false, adaptive = false, lateWave = 10, abilityMode = 1, abilityWave = 0, autoQuest = false, questEvery = 5,
	paused = false, autoMode = 1, actionLimit = 90, stallMinutes = 10, moneyReserve = 0,
	every = 5, kaitunJoin = 1, kaitunMode = 1, summonCount = 10, summonDelay = 2,
}
for _, key in ipairs(AUTOMATION) do app.defaults[key] = false end
app.defaults.place, app.defaults.upgrade, app.defaults.ability = true, true, true

app.FILE = "qqhub_config.json"
app.cfg = {}
for k, v in pairs(app.defaults) do app.cfg[k] = v end
local saved = app.load(app.FILE) or {}
for k, v in pairs(saved) do app.cfg[k] = v end
if saved.schema ~= 10 then
	for _, key in ipairs(AUTOMATION) do app.cfg[key] = app.defaults[key] end
	app.cfg.schema = 10
end
if saved.langSchema ~= 1 then
	app.cfg.lang, app.cfg.langSchema = "en", 1
end
function app.save() return app.store(app.FILE, app.cfg) end
app.save()

function app.L(vi, en)
	return app.cfg.lang == "en" and en or vi
end
function app.set(key, value)
	app.cfg[key] = value
	app.save()
	if app.onSet then app.onSet(key, value) end
end
app.notify = function() end
app.builders, app.pages = {}, {}

local queueTp = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
local queued = false
app.player.OnTeleport:Connect(function(state)
	if state == Enum.TeleportState.Failed then queued = false return end
	if queued or not app.cfg.auto or not queueTp then return end
	queued = true
	queueTp('loadstring(game:HttpGet("' .. app.BASE_URL .. 'QQHub.lua"))()')
end)

app.player.Idled:Connect(function()
	if not app.cfg.afk then return end
	local vu = game:GetService("VirtualUser")
	vu:CaptureController()
	vu:ClickButton2(Vector2.new())
end)

local rejoining = false
app.GuiService.ErrorMessageChanged:Connect(function(message)
	if message == "" or rejoining or not app.cfg.rejoin then return end
	rejoining = true
	for _ = 1, 5 do
		task.wait(10)
		if not app.cfg.rejoin then break end
		pcall(function() app.Teleport:Teleport(game.PlaceId, app.player) end)
	end
	rejoining = false
end)
