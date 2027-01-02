local app = {}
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

;(function()
local LOG = "qqhub_log.txt"
app.log_ = {}
app.errorCount = 0
app.lastError = nil
local dirty = false
function app.log(level, message)
	local line = os.date("%d/%m %H:%M:%S") .. " [" .. level .. "] " .. tostring(message)
	table.insert(app.log_, 1, line)
	app.log_[121] = nil
	if level == "ERROR" then
		app.errorCount += 1
		app.lastError = tostring(message)
	end
	dirty = true
end
function app.safe(name, fn, ...)
	local result = table.pack(pcall(fn, ...))
	if not result[1] then
		app.log("ERROR", name .. ": " .. tostring(result[2]))
		return false, result[2]
	end
	return table.unpack(result, 1, result.n)
end
task.spawn(function()
	while task.wait(10) do
		if dirty then
			dirty = false
			pcall(writefile, LOG, table.concat(app.log_, "\n"))
		end
	end
end)
end)()

;(function()
local RunService, Lighting, Players, player = app.RunService, app.Lighting, app.Players, app.player
local terrain = workspace.Terrain
local folder = Instance.new("Folder")
folder.Name = "QQDummy"
folder.Parent = workspace
local seen = setmetatable({}, { __mode = "k" })

local function colorOf(o, model)
	if not model then return o.Color end
	local plr = Players:GetPlayerFromCharacter(model)
	if not plr then return Color3.fromRGB(255, 170, 0) end
	return plr.Team and plr.TeamColor.Color or Color3.fromRGB(255, 60, 60)
end

local function dummy(o, model)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color, p.Transparency = o.Size, o.CFrame, colorOf(o, model), o.Transparency
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.Parent = o, p, p
	p.Parent = folder
	o.LocalTransparencyModifier = 1
	local conns = {}
	local function watch(prop, fn)
		table.insert(conns, o:GetPropertyChangedSignal(prop):Connect(fn))
	end
	watch("Transparency", function() p.Transparency = o.Transparency end)
	watch("Size", function() p.Size = o.Size end)
	watch("Color", function() p.Color = colorOf(o, model) end)
	table.insert(conns, o.AncestryChanged:Connect(function()
		if o:IsDescendantOf(workspace) then return end
		for _, c in ipairs(conns) do c:Disconnect() end
		p:Destroy()
		o.LocalTransparencyModifier = 0
		seen[o] = nil
	end))
end

local function characterOf(o)
	local a = o.Parent
	while a and a ~= workspace do
		if a:IsA("Model") and (a:FindFirstChildOfClass("Humanoid") or a:FindFirstChildOfClass("AnimationController")) then
			return a
		end
		a = a.Parent
	end
end

local function interactive(o)
	for _, x in ipairs({ o, o.Parent }) do
		if x:FindFirstChildWhichIsA("TouchTransmitter") or x:FindFirstChildWhichIsA("ClickDetector")
			or x:FindFirstChildWhichIsA("ProximityPrompt") then
			return true
		end
	end
	return false
end

local function isBlock(o)
	if o.ClassName == "Seat" or o.ClassName == "VehicleSeat" then return true end
	return (o.ClassName == "Part" or o.ClassName == "SpawnLocation") and o.Shape == Enum.PartType.Block
end

local function handle(o)
	if not o.Parent or seen[o] or o == folder or o:IsDescendantOf(folder) then return end
	local camera = workspace.CurrentCamera
	if camera and o:IsDescendantOf(camera) then return end
	if player.Character and o:IsDescendantOf(player.Character) then return end
	seen[o] = true
	if o:IsA("BasePart") and not o:IsA("Terrain") then
		o.Material = Enum.Material.SmoothPlastic
		o.Reflectance = 0
		o.CastShadow = false
		local shaped = not isBlock(o) or o:FindFirstChildWhichIsA("DataModelMesh") ~= nil
		if o:IsA("MeshPart") then o.TextureID = "" end
		local model = characterOf(o)
		if model then
			if o:FindFirstAncestorWhichIsA("Accessory") then
				o.LocalTransparencyModifier = 1
			else
				dummy(o, model)
			end
		elseif o.Transparency >= 1 then
			return
		elseif o.Anchored and not o.CanCollide and not interactive(o) then
			o.LocalTransparencyModifier = 1
		elseif shaped then
			dummy(o)
		end
	elseif o:IsA("DataModelMesh") or o:IsA("SurfaceAppearance") or o:IsA("Shirt") or o:IsA("Pants")
		or o:IsA("ShirtGraphic") or o:IsA("Atmosphere") or o:IsA("Clouds") or o:IsA("Sky") then
		o:Destroy()
	elseif o:IsA("Decal") then
		o.Transparency = 1
	elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke")
		or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("PostEffect") or o:IsA("Light") then
		o.Enabled = false
	elseif o:IsA("Explosion") then
		o.Visible = false
	end
end

local queue, head, tail = {}, 1, 0
local function push(o)
	tail += 1
	queue[tail] = o
end

local boosted = false
local function startBoost()
	if boosted then return end
	boosted = true
	Lighting.GlobalShadows = false
	Lighting.FogEnd = 1e9
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(150, 150, 150)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
	pcall(function()
		terrain.WaterWaveSize = 0
		terrain.WaterWaveSpeed = 0
		terrain.WaterReflectance = 0
	end)
	pcall(function() terrain.Decoration = false end)
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	workspace.DescendantAdded:Connect(push)
	Lighting.DescendantAdded:Connect(push)
	for _, o in ipairs(Lighting:GetDescendants()) do push(o) end
	for _, o in ipairs(workspace:GetDescendants()) do push(o) end
end

app.frames = 0
RunService.Heartbeat:Connect(function()
	app.frames += 1
	local t = os.clock()
	while head <= tail and os.clock() - t < 0.003 do
		local o = queue[head]
		queue[head] = nil
		head += 1
		pcall(handle, o)
	end
end)


function app.enableBoost()
	if not app.cfg.boost then app.set("boost", true) end
	startBoost()
end
function app.toggleBoost()
	if app.cfg.boost then
		app.set("boost", false)
		app.notify(app.L("Đã tắt. Vào lại game để khôi phục đồ họa", "Off. Rejoin to restore graphics"))
	else
		app.enableBoost()
		app.notify(app.L("FPS Boost đã bật", "FPS Boost on"))
	end
end

local function isEffect(o)
	return o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles")
end
local muted, muteWatch = setmetatable({}, { __mode = "k" }), nil
function app.setEffects(off)
	if muteWatch then muteWatch:Disconnect() muteWatch = nil end
	local function mute(o)
		if isEffect(o) and o.Enabled then muted[o] = true o.Enabled = false end
	end
	if off then
		for _, o in ipairs(workspace:GetDescendants()) do mute(o) end
		muteWatch = workspace.DescendantAdded:Connect(mute)
	else
		for o in pairs(muted) do o.Enabled = true end
		table.clear(muted)
	end
end

local normalCap = 60
pcall(function() normalCap = getfpscap() end)
function app.applyScreen()
	local cfg = app.cfg
	if app.blackFrame then app.blackFrame.Visible = cfg.black end
	pcall(function() RunService:Set3dRenderingEnabled(not cfg.black) end)
	pcall(function() setfpscap((cfg.black and cfg.cap) and 15 or normalCap) end)
end

function app.setQuality(level)
	pcall(function()
		settings().Rendering.QualityLevel = level == 0 and Enum.QualityLevel.Automatic or Enum.QualityLevel[("Level%02d"):format(level)]
	end)
end
local flat, flatWatch = setmetatable({}, { __mode = "k" }), nil
function app.setLowTexture(on)
	if flatWatch then flatWatch:Disconnect() flatWatch = nil end
	local function lower(o)
		if flat[o] then return end
		if o:IsA("BasePart") and not o:IsA("Terrain") then
			flat[o] = { "Material", o.Material }
			o.Material = Enum.Material.SmoothPlastic
		elseif o:IsA("Decal") then
			flat[o] = { "Transparency", o.Transparency }
			o.Transparency = 1
		end
	end
	if on then
		for _, o in ipairs(workspace:GetDescendants()) do lower(o) end
		flatWatch = workspace.DescendantAdded:Connect(lower)
	else
		for o, old in pairs(flat) do pcall(function() o[old[1]] = old[2] end) end
		table.clear(flat)
	end
end
end)()

;(function()
local player = app.player
local spawned = {}
local function positionOf(i)
	if i:IsA("BasePart") or i:IsA("Model") then
		local p = i:GetPivot().Position
		return { p.X, p.Y, p.Z }
	end
end

local function encode(v, depth)
	local t = typeof(v)
	if t == "number" or t == "boolean" then return v end
	if t == "string" then
		local unit = spawned[v]
		if unit and unit.Parent then
			local path, cur = {}, unit.Parent
			while cur and cur ~= game do
				table.insert(path, 1, cur.Name)
				cur = cur.Parent
			end
			return { t = "u", p = path, x = positionOf(unit) }
		end
		if utf8.len(v) then return v end
		return { t = "s", c = { string.byte(v, 1, -1) } }
	end
	if t == "buffer" then
		return { t = "b", c = { string.byte(buffer.tostring(v), 1, -1) } }
	end
	if t == "Instance" then
		local path, cur = {}, v
		while cur and cur ~= game do
			table.insert(path, 1, cur.Name)
			cur = cur.Parent
		end
		if cur then return { t = "i", p = path, x = positionOf(v) } end
	elseif t == "Vector3" then
		return { t = "v", c = { v.X, v.Y, v.Z } }
	elseif t == "Vector2" then
		return { t = "v2", c = { v.X, v.Y } }
	elseif t == "CFrame" then
		return { t = "cf", c = { v:GetComponents() } }
	elseif t == "Color3" then
		return { t = "c", c = { v.R, v.G, v.B } }
	elseif t == "EnumItem" then
		return { t = "e", e = tostring(v.EnumType), n = v.Name }
	elseif t == "table" and depth < 6 then
		local list = {}
		for k, x in pairs(v) do
			table.insert(list, { encode(k, depth + 1), encode(x, depth + 1) })
		end
		return { t = "t", l = list }
	end
	return { t = "n" }
end

local function find(data)
	local cur = game
	for index, name in ipairs(data.p) do
		local found, best = nil, math.huge
		if index == #data.p and data.x then
			local target = Vector3.new(table.unpack(data.x))
			for _, child in ipairs(cur:GetChildren()) do
				local p = child.Name == name and positionOf(child)
				if p then
					local d = (Vector3.new(table.unpack(p)) - target).Magnitude
					if d < best then found, best = child, d end
				end
			end
		else
			found = cur:FindFirstChild(name)
		end
		if not found then return end
		cur = found
	end
	return cur
end

local function decode(v)
	if type(v) ~= "table" then return v end
	if v.t == "i" then
		local limit = os.clock() + 15
		repeat
			local found = find(v)
			if found then return found end
			task.wait(0.25)
		until os.clock() > limit
		error("missing")
	elseif v.t == "u" then
		local target = Vector3.new(table.unpack(v.x))
		local limit = os.clock() + 15
		repeat
			local parent = find({ p = v.p })
			local found, best = nil, 8
			for _, child in ipairs(parent and parent:GetChildren() or {}) do
				local p = child:IsA("Model") and positionOf(child)
				if p then
					local d = (Vector3.new(table.unpack(p)) - target).Magnitude
					if d < best then found, best = child, d end
				end
			end
			if found then return found.Name end
			task.wait(0.25)
		until os.clock() > limit
		error("missing unit")
	elseif v.t == "s" or v.t == "b" then
		local parts = {}
		for i, byte in ipairs(v.c) do parts[i] = string.char(byte) end
		local joined = table.concat(parts)
		if v.t == "b" then return buffer.fromstring(joined) end
		return joined
	elseif v.t == "v" then
		return Vector3.new(table.unpack(v.c))
	elseif v.t == "v2" then
		return Vector2.new(table.unpack(v.c))
	elseif v.t == "cf" then
		return CFrame.new(table.unpack(v.c))
	elseif v.t == "c" then
		return Color3.new(table.unpack(v.c))
	elseif v.t == "e" then
		return Enum[v.e][v.n]
	elseif v.t == "t" then
		local out = {}
		for _, pair in ipairs(v.l) do
			out[decode(pair[1])] = decode(pair[2])
		end
		return out
	end
	return nil
end


local state = { recording = false, playing = false, paused = false, status = "", learn = nil, hooked = false, token = 0, step = 0, total = 0, failed = 0 }
app.state = state
app.encode, app.decode, app.find, app.positionOf = encode, decode, find, positionOf

local recordStart, pausedAt, buffer_, appeared, watcher = 0, 0, {}, {}, nil
local rate, ignored = {}, {}

local function watchSpawns(on)
	if watcher then watcher:Disconnect() watcher = nil end
	if not on then return end
	table.clear(spawned)
	appeared = {}
	local function known(o)
		if o:IsA("Model") and #o.Name >= 6 and o.Name:find("%d") then spawned[o.Name] = o end
	end
	for _, o in ipairs(workspace:GetDescendants()) do known(o) end
	watcher = workspace.DescendantAdded:Connect(function(o)
		known(o)
		if o:IsA("Model") then table.insert(appeared, { os.clock(), o }) end
	end)
end

local function capture(remote, time, args)
	if state.learn then state.learn(remote, args) return end
	if not state.recording or state.paused or ignored[remote] then return end
	local r = rate[remote]
	if not r or time - r.at > 3 then r = { at = time, n = 0 } rate[remote] = r end
	r.n += 1
	if r.n > 12 then
		ignored[remote] = true
		for i = #buffer_, 1, -1 do
			if buffer_[i].remote == remote then table.remove(buffer_, i) end
		end
		return
	end
	local entry = { d = time - recordStart, r = encode(remote, 0), n = args.n, a = {} }
	for i = 1, args.n do entry.a[i] = encode(args[i], 0) end
	local wave = app.wave and app.wave()
	if wave then
		local first
		for _, item in ipairs(buffer_) do
			if item.entry.w == wave then first = item.entry break end
		end
		entry.w, entry.wd = wave, first and entry.d - first.d or 0
	end
	table.insert(buffer_, { entry = entry, remote = remote, time = time, name = remote.Name })
	state.total = #buffer_
end
local function watched(self)
	return (state.recording or state.learn ~= nil) and not checkcaller() and typeof(self) == "Instance"
end

if checkcaller then
	local wrap = newcclosure or function(f) return f end
	if hookmetamethod and getnamecallmethod then
		pcall(function()
			local old
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()
				if (method == "FireServer" or method == "fireServer" or method == "InvokeServer" or method == "invokeServer") and watched(self) then
					local class = self.ClassName
					if class == "RemoteEvent" or class == "UnreliableRemoteEvent" or class == "RemoteFunction" then
						task.defer(capture, self, os.clock(), table.pack(...))
						if setnamecallmethod then setnamecallmethod(method) end
					end
				end
				return old(self, ...)
			end))
			state.hooked = true
		end)
	end
	if hookfunction then
		local done = {}
		for class, method in pairs({ RemoteEvent = "FireServer", UnreliableRemoteEvent = "FireServer", RemoteFunction = "InvokeServer" }) do
			pcall(function()
				local target = Instance.new(class)[method]
				if done[target] then return end
				done[target] = true
				local old
				old = hookfunction(target, wrap(function(self, ...)
					if watched(self) then
						task.defer(capture, self, os.clock(), table.pack(...))
					end
					return old(self, ...)
				end))
				state.hooked = true
			end)
		end
	end
end


local function positionIn(node)
	if type(node) ~= "table" then return end
	if (node.t == "cf" or node.t == "v") and math.abs(node.c[1]) + math.abs(node.c[2]) + math.abs(node.c[3]) > 5 then
		return { node.c[1], node.c[2], node.c[3] }
	elseif node.t == "t" then
		for _, pair in ipairs(node.l) do
			local p = positionIn(pair[2])
			if p then return p end
		end
	end
end
app.positionIn = positionIn

local function flat(a, b)
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2)
end
local function expectations()
	local used = {}
	for _, item in ipairs(buffer_) do
		local at
		for i = 1, item.entry.n do
			at = at or positionIn(item.entry.a[i])
		end
		if at then
			for _, spawn in ipairs(appeared) do
				local model = spawn[2]
				local delta = spawn[1] - item.time
				if not used[model] and delta > -0.2 and delta < 3 and model.Parent then
					local p = positionOf(model)
					if p and flat(p, at) < 4 then
						used[model] = true
						item.entry.expect = { p = encode(model.Parent, 0).p, at = at }
						break
					end
				end
			end
		end
	end
end

function app.startRecording()
	if not state.hooked then
		app.notify(app.L("Executor không hỗ trợ ghi macro", "Executor cannot record"))
		return false
	end
	app.stopPlayback()
	buffer_, rate, ignored = {}, {}, {}
	watchSpawns(true)
	recordStart = os.clock()
	state.recording, state.paused, state.total = true, false, 0
	return true
end
function app.pauseRecording()
	if not state.recording then return end
	if state.paused then
		recordStart += os.clock() - pausedAt
	else
		pausedAt = os.clock()
	end
	state.paused = not state.paused
end
function app.stopRecording()
	if not state.recording then return end
	state.recording, state.paused = false, false
	task.wait(0.3)
	expectations()
	watchSpawns(false)
	local steps = {}
	for _, item in ipairs(buffer_) do
		item.entry.name = item.name
		table.insert(steps, item.entry)
	end
	return steps
end

function app.learn(accept)
	if not state.hooked then
		app.notify(app.L("Executor không hỗ trợ ghi macro", "Executor cannot record"))
		return
	end
	app.stopPlayback()
	watchSpawns(true)
	app.setShown(false)
	app.notify(app.L("Làm thao tác đó 1 lần trong game (15 giây)", "Do the action once in game (15 s)"))
	local handler
	local function finish(ok)
		if state.learn ~= handler then return end
		state.learn = nil
		watchSpawns(false)
		app.setShown(true)
		app.notify(ok and app.L("Đã học xong", "Learned") or app.L("Chưa học được thao tác nào", "Nothing learned"))
	end
	handler = function(remote, args)
		if accept(remote, args) then finish(true) end
	end
	state.learn = handler
	task.delay(15, finish, false)
end

local function near(expect)
	local parent = find({ p = expect.p })
	if not parent then return 0 end
	local count = 0
	for _, child in ipairs(parent:GetChildren()) do
		local p = child:IsA("Model") and positionOf(child)
		if p and flat(p, expect.at) < 4 then count += 1 end
	end
	return count
end

local function fire(entry, mine)
	local remote = decode(entry.r)
	local args = {}
	for i = 1, entry.n do args[i] = decode(entry.a[i]) end
	if state.token ~= mine then return true end
	if remote.ClassName == "RemoteFunction" then
		local done, result = false, nil
		task.spawn(function()
			local ok, value = pcall(remote.InvokeServer, remote, table.unpack(args, 1, entry.n))
			done, result = true, ok and value
		end)
		local limit = os.clock() + 8
		while not done and os.clock() < limit and state.token == mine do task.wait() end
		return not done or result ~= false
	end
	remote:FireServer(table.unpack(args, 1, entry.n))
	return true
end

local function execute(entry, mine)
	local limit = os.clock() + app.cfg.retryFor
	repeat
		local before = entry.expect and near(entry.expect)
		local ok, accepted = pcall(fire, entry, mine)
		if ok and accepted then
			if not entry.expect then return true end
			local check = os.clock() + 2.5
			repeat
				if near(entry.expect) > before then return true end
				task.wait(0.2)
			until os.clock() > check or state.token ~= mine
		end
		if state.token ~= mine then return true end
		task.wait(1)
	until os.clock() > limit
	return false
end

function app.stopPlayback()
	state.token += 1
	state.playing, state.paused = false, false
end
function app.playSteps(steps, options)
	if state.recording or not steps or #steps == 0 then return false end
	local owner = options.owner or "macro"
	if state.playing and state.owner ~= owner and not options.force then
		app.log("WARN", owner .. " skipped, busy: " .. tostring(state.owner))
		return false
	end
	state.owner = owner
	app.stopPlayback()
	local mine = state.token
	state.playing, state.failed = true, 0
	task.spawn(function()
		local speed = options.speed or 1
		local round = 0
		repeat
			round += 1
			local start = os.clock()
			local waveAt = {}
			for index, entry in ipairs(steps) do
				local function ready()
					if options.waveSync and entry.w and app.wave() then
						if app.wave() < entry.w then return false end
						waveAt[entry.w] = waveAt[entry.w] or os.clock()
						return os.clock() - waveAt[entry.w] >= entry.wd / speed
					end
					return os.clock() - start >= entry.d / speed
				end
				while state.paused or not ready() do
					if state.token ~= mine then return end
					if state.paused then
						start += task.wait()
					else
						task.wait()
					end
				end
				state.step, state.total = index, #steps
				local began = os.clock()
				if not execute(entry, mine) then state.failed += 1 end
				if state.token ~= mine then return end
				local late = os.clock() - began
				if late > 0.5 then start += late end
			end
			local again = options.loop or round < (options.repeats or 1)
			if again then
				local resume = os.clock() + app.cfg.gap
				while os.clock() < resume do
					if state.token ~= mine then return end
					task.wait(0.25)
				end
			end
		until not again
		state.playing = false
		if options.done then options.done(round) end
	end)
	return true
end

local FILE = "qqhub_macros_" .. game.GameId .. ".json"
local library = app.load(FILE)
if not library then
	library = { current = 1, list = {} }
	local files = { "qqhub_macro_" .. game.PlaceId .. ".json" }
	for i = 1, 5 do table.insert(files, "qqhub_macro_" .. game.GameId .. "_" .. i .. ".json") end
	for i, file in ipairs(files) do
		local old = app.load(file)
		if old and #old > 0 then
			table.insert(library.list, { name = "Old macro " .. i, created = "", steps = old })
		end
	end
end
app.library = library
function app.saveLibrary() return app.store(FILE, library) end
function app.current() return library.list[library.current] end
function app.newMacro(name)
	table.insert(library.list, { name = name ~= "" and name or ("Macro " .. (#library.list + 1)), created = os.date("%d/%m/%Y %H:%M"), steps = {} })
	library.current = #library.list
	app.saveLibrary()
end
function app.playCurrent()
	local m = app.current()
	if not m or #m.steps == 0 then
		app.notify(app.L("Macro trống, hãy ghi trước", "Macro is empty, record first"))
		return false
	end
	local cfg = app.cfg
	return app.playSteps(m.steps, { owner = "macro", force = true, speed = cfg.speed, repeats = cfg.repeats, loop = cfg.loop, waveSync = cfg.waveSync })
end
function app.restartMacro()
	if state.recording or not app.cfg.play then return end
	app.stopPlayback()
	local mine = state.token
	task.delay(app.cfg.delay, function()
		if state.token == mine and app.cfg.play then app.playCurrent() end
	end)
end
end)()

;(function()
local player, cfg = app.player, app.cfg
local BUTTONS = "qqhub_buttons_" .. game.GameId .. ".json"
local WAVE = "qqhub_wave_" .. game.GameId .. ".json"
app.savedButtons = app.load(BUTTONS) or {}
local LABELS = "qqhub_labels_" .. game.GameId .. ".json"
local labels = app.load(LABELS) or {}
labels.wave = labels.wave or app.load(WAVE)
local STATS = "qqhub_stats_" .. game.GameId .. ".json"
app.matches = app.load(STATS) or {}
app.stats = { win = 0, lose = 0, clicks = 0, lastClick = "-" }

local function words(list)
	local out = {}
	for _, w in ipairs(list) do out[w] = true end
	return out
end
local KINDS = {
	replay = words({ "replay", "retry", "play again", "try again", "replay stage", "retry stage", "replay act", "retry act" }),
	nextStage = words({ "next", "next stage", "next map", "next level", "next act" }),
	lobby = words({ "lobby", "return to lobby", "back to lobby", "leave" }),
	start = words({ "start", "vote start", "start game", "ready" }),
	skip = words({ "skip wave", "vote skip", "vote to skip", "skip vote", "skip" }),
	claim = words({ "claim", "claim all", "collect all" }),
}
local WIN = words({ "victory", "you win", "you won", "stage completed", "stage complete", "stage cleared" })
local LOSE = words({ "defeat", "you lose", "you lost", "stage failed", "game over" })
local REWARD = { "endgift", "gift", "reward", "obtain", "showitem", "summonresult" }

local function clean(value)
	value = value:lower():gsub("<[^>]->", " "):gsub("%b()", " "):gsub("%b[]", " "):gsub("[%d%p]", " ")
	return (value:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end
local function isText(o)
	return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
end
local function onScreen(o)
	if o:IsA("GuiObject") and o.AbsoluteSize.X <= 0 then return false end
	while o and not o:IsA("LayerCollector") do
		if o:IsA("GuiObject") and not o.Visible then return false end
		o = o.Parent
	end
	return o ~= nil and o.Enabled
end
local function buttonOf(o)
	local current = o
	for _ = 1, 3 do
		if not current or current:IsA("LayerCollector") then break end
		if current:IsA("GuiButton") then return current end
		current = current.Parent
	end
	for _, sibling in ipairs(o.Parent:GetChildren()) do
		if sibling:IsA("GuiButton") then return sibling end
	end
end
local function context(o, word)
	local current = o.Parent
	for _ = 1, 3 do
		if not current or current:IsA("LayerCollector") then break end
		for _, d in ipairs(current:GetDescendants()) do
			if isText(d) and clean(d.Text):find(word, 1, true) then return true end
		end
		current = current.Parent
	end
	return false
end

local function pathOf(o, root)
	local path = {}
	while o and o ~= root do
		table.insert(path, 1, o.Name)
		o = o.Parent
	end
	return path
end
local function follow(path, root)
	for _, name in ipairs(path) do
		root = root and root:FindFirstChild(name)
	end
	return root
end
local function gui() return player:FindFirstChildOfClass("PlayerGui") end

local waveLabel, waveSearch = nil, 0
function app.wave()
	local root = gui()
	if not root then return end
	if labels.wave then
		local o = follow(labels.wave, root)
		return o and tonumber(o.Text:match("%d+"))
	end
	if waveLabel and waveLabel.Parent and onScreen(waveLabel) then
		local n = waveLabel.Text:lower():match("wave%D-(%d+)")
		if n then return tonumber(n) end
	end
	if os.clock() - waveSearch < 2 then return end
	waveSearch = os.clock()
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and o.Text:lower():match("wave%D-%d+") and onScreen(o) and not o.Text:lower():find("skip") then
			waveLabel = o
			return tonumber(o.Text:lower():match("wave%D-(%d+)"))
		end
	end
end

local function press(b)
	if getconnections then
		for _, name in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up" }) do
			local ok, list = pcall(getconnections, b[name])
			if ok and #list > 0 then
				if firesignal then
					pcall(firesignal, b[name])
				else
					for _, c in ipairs(list) do pcall(function() c:Fire() end) end
				end
				return true
			end
		end
	elseif firesignal then
		pcall(firesignal, b.Activated)
		return true
	end
	if not cfg.virtual or app.shown() then return false end
	local at = b.AbsolutePosition + b.AbsoluteSize / 2
	local top = gui():GetGuiObjectsAtPosition(at.X, at.Y)[1]
	if not top or (top ~= b and not top:IsDescendantOf(b)) then return false end
	return (pcall(function()
		local input = game:GetService("VirtualInputManager")
		local screen = b:FindFirstAncestorWhichIsA("ScreenGui")
		local inset = (screen and screen.IgnoreGuiInset) and 0 or app.GuiService:GetGuiInset().Y
		input:SendMouseButtonEvent(at.X, at.Y + inset, 0, true, game, 0)
		task.wait(0.05)
		input:SendMouseButtonEvent(at.X, at.Y + inset, 0, false, game, 0)
	end))
end

local function hideRewards(root)
	local width = workspace.CurrentCamera.ViewportSize.X
	for _, o in ipairs(root:GetDescendants()) do
		if o:IsA("GuiObject") and not o:IsA("GuiButton") and o.Visible and o.AbsoluteSize.X > width * 0.25 and onScreen(o) then
			local name = o.Name:lower():gsub("[^%a]", "")
			for _, pattern in ipairs(REWARD) do
				if name:find(pattern, 1, true) then
					local keep = false
					for _, d in ipairs(o:GetDescendants()) do
						if isText(d) then
							local caption = clean(d.Text)
							if KINDS.replay[caption] or KINDS.nextStage[caption] then keep = true end
						end
					end
					if not keep then
						if app.onReward then app.onReward(app.textsOf(o)) end
						o.Visible = false
					end
					break
				end
			end
		end
	end
end

local SKIP_SCENE = words({ "skip", "skip all", "skip animation", "tap to skip", "click to skip", "press to skip", "bỏ qua" })
function app.skipScene()
	local root = gui()
	if not root then return false end
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and SKIP_SCENE[clean(o.Text)] and onScreen(o) and not context(o, "wave") then
			local b = buttonOf(o)
			if b and press(b) then return true end
		end
	end
	return false
end

local presses = setmetatable({}, { __mode = "k" })
local ended, lastWave = false, nil
local function scan()
	local root = gui()
	if not root then return end
	if cfg.hideRewards then hideRewards(root) end
	local found, result = {}, nil
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and not o:IsDescendantOf(app.gui) then
			local caption = clean(o.Text)
			if caption ~= "" and #caption <= 20 and onScreen(o) then
				if WIN[caption] then result = "win" elseif LOSE[caption] then result = "lose" end
				local kind
				for key, list in pairs(KINDS) do
					if list[caption] then kind = key break end
				end
				if caption == "yes" then
					if context(o, "skip") then kind = "skip" elseif context(o, "start the") then kind = "start" end
				end
				local b = kind and buttonOf(o)
				if b then found[b] = kind end
			end
		end
	end
	if result and not ended then
		app.stats[result] += 1
		if app.onMatch then app.safe("match", app.onMatch, result) end
		table.insert(app.matches, 1, { r = result, s = app.strategy or (cfg.focus and "focus" or "spread"), w = app.wave(), t = os.date("%d/%m %H:%M") })
		app.matches[101] = nil
		app.store(STATS, app.matches)
	end
	ended = result ~= nil

	local hasReplay, hasNext, hasLobby = false, false, false
	for _, kind in pairs(found) do
		if kind == "replay" then hasReplay = true end
		if kind == "nextStage" then hasNext = true end
		if kind == "lobby" then hasLobby = true end
	end
	local atEnd = ended or (hasReplay and (hasNext or hasLobby))
	local targets = {}
	for b, kind in pairs(found) do
		local allow = cfg[kind]
		if kind == "replay" or kind == "nextStage" or kind == "lobby" then allow = allow and atEnd end
		if kind == "replay" and ((hasNext and cfg.nextStage) or (hasLobby and cfg.lobby)) then allow = false end
		if kind == "nextStage" and hasLobby and cfg.lobby then allow = false end
		if allow then targets[b] = kind end
	end
	if cfg.clicker then
		for _, path in ipairs(app.savedButtons) do
			local b = follow(path, root)
			if b and b:IsA("GuiButton") and onScreen(b) then targets[b] = targets[b] or "custom" end
		end
	end
	for b in pairs(presses) do
		if not targets[b] then presses[b] = nil end
	end
	for b, kind in pairs(targets) do
		local p = presses[b] or { n = 0, at = 0 }
		presses[b] = p
		local wait = kind == "custom" and cfg.every or 2.5
		local limit = kind == "custom" and (cfg.repeatClick and math.huge or 1) or 3
		if p.n < limit and os.clock() - p.at >= wait then
			if press(b) then
				app.stats.clicks += 1
				app.stats.lastClick = kind .. " → " .. b.Name
				if p.n == 0 and (kind == "replay" or kind == "nextStage") then
					app.restartMacro()
					app.resetSmart()
				end
			end
			p.n += 1
			p.at = os.clock()
		end
	end
end

task.spawn(function()
	while task.wait(0.6) do
		pcall(scan)
		pcall(function()
			local wave = app.wave()
			if wave and lastWave and wave < lastWave and wave <= 1 then
				app.resetSmart()
				if not app.state.playing then app.restartMacro() end
			end
			lastWave = wave or lastWave
		end)
	end
end)

local function pick(filter, done, message)
	app.setShown(false)
	app.notify(message)
	local connection
	task.delay(0.4, function()
		connection = app.UIS.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			for _, o in ipairs(gui():GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)) do
				local hit = filter(o)
				if hit then
					connection:Disconnect()
					done(hit)
					app.setShown(true)
					return
				end
			end
		end)
	end)
	task.delay(12, function()
		if connection and connection.Connected then
			connection:Disconnect()
			app.setShown(true)
		end
	end)
end
function app.pickButton()
	pick(function(o) return o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton") end, function(b)
		table.insert(app.savedButtons, pathOf(b, gui()))
		app.store(BUTTONS, app.savedButtons)
		app.notify(app.L("Đã thêm nút: ", "Added: ") .. b.Name)
	end, app.L("Chạm vào nút trong game", "Tap a game button"))
end
function app.clearButtons()
	table.clear(app.savedButtons)
	app.store(BUTTONS, app.savedButtons)
end
local function number(value)
	local raw, suffix = value:lower():gsub(",", ""):match("(%d+%.?%d*)%s*([km]?)")
	if not raw then return end
	return tonumber(raw) * (suffix == "k" and 1e3 or suffix == "m" and 1e6 or 1)
end
function app.pickLabel(key)
	pick(function(o) return o:IsA("TextLabel") and o.Text:match("%d") and o end, function(o)
		labels[key] = pathOf(o, gui())
		app.store(LABELS, labels)
		app.notify(app.L("Đã chọn ô số: ", "Label saved: ") .. key)
	end, app.L("Chạm vào con số trong game: ", "Tap the number in game: ") .. key)
end
function app.pickWave() app.pickLabel("wave") end
function app.read(key)
	local root = gui()
	if not root or not labels[key] then return end
	local o = follow(labels[key], root)
	return o and number(o.Text)
end

function app.textsOf(frame)
	local out, images = {}, {}
	for _, d in ipairs(frame:GetDescendants()) do
		if isText(d) and d.Text ~= "" and onScreen(d) then
			table.insert(out, (d.Text:gsub("<[^>]->", "")))
		elseif (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" and onScreen(d) then
			table.insert(images, { id = d.Image, size = d.AbsoluteSize.X * d.AbsoluteSize.Y, name = d.Name })
		end
	end
	table.sort(images, function(a, b) return a.size > b.size end)
	return out, images
end
function app.readRewards()
	local root = gui()
	if not root then return {} end
	for _, o in ipairs(root:GetDescendants()) do
		if o:IsA("GuiObject") and not o:IsA("GuiButton") and onScreen(o) then
			local name = o.Name:lower():gsub("[^%a]", "")
			for _, pattern in ipairs(REWARD) do
				if name:find(pattern, 1, true) then return (app.textsOf(o)) end
			end
		end
	end
	return {}
end
function app.pickWindow(done)
	pick(function(o)
		local current = o
		while current.Parent and not current.Parent:IsA("LayerCollector") do current = current.Parent end
		return current
	end, function(frame)
		local texts, images = app.textsOf(frame)
		done(texts, images, pathOf(frame, gui()))
	end, app.L("Chạm vào cửa sổ trong game", "Tap the game window"))
end
function app.readWindow(path)
	local root = gui()
	local frame = root and follow(path, root)
	if not frame or not onScreen(frame) then return end
	return app.textsOf(frame)
end
function app.scanButtons()
	local root = gui()
	local lines = {}
	for _, o in ipairs(root:GetDescendants()) do
		if not o:IsDescendantOf(app.gui) and (isText(o) or o:IsA("ImageButton")) and onScreen(o) then
			table.insert(lines, o.ClassName .. " | " .. (isText(o) and o.Text or "") .. " | " .. table.concat(pathOf(o, root), "."))
		end
	end
	pcall(function() setclipboard(table.concat(lines, "\n")) end)
	local ok = pcall(writefile, "qqhub_scan_" .. game.GameId .. ".txt", table.concat(lines, "\n"))
	app.notify(ok and (app.L("Đã lưu file quét: ", "Scan saved: ") .. #lines) or app.L("Không ghi được file", "Cannot write file"))
end
end)()

;(function()
app.gameName = "PlaceId " .. game.PlaceId
task.spawn(function()
	local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
	if ok and info then app.gameName = info.Name end
end)

local PATTERNS = {
	map = { "map", "level", "world", "stage", "act" },
	banner = { "banner", "summon", "gacha" },
}
local function field(entry, ...)
	for _, key in ipairs({ ... }) do
		local v = rawget(entry, key)
		if type(v) == "string" or type(v) == "number" then return tostring(v) end
	end
end
local function collect(value, out, seen, depth, source)
	if type(value) ~= "table" or depth > 3 or #out >= 150 then return end
	for key, entry in pairs(value) do
		if type(entry) == "table" then
			local name = field(entry, "DisplayName", "display_name", "Name", "name", "Title", "title")
			if name then
				local id = field(entry, "Id", "id", "ID") or (type(key) == "string" and key) or name
				if not seen[id] then
					seen[id] = true
					table.insert(out, { id = id, name = name, diff = field(entry, "Difficulty", "difficulty"), image = field(entry, "Image", "image", "Icon", "icon"), rate = field(entry, "Chance", "chance", "Rate", "rate"), source = source })
				end
			else
				collect(entry, out, seen, depth + 1, source)
			end
		end
	end
end
function app.discover(kind, done)
	app.notify(app.L("Đang quét dữ liệu game...", "Scanning game data..."))
	task.spawn(function()
		local out, seen, modules = {}, {}, 0
		local storage = game:GetService("ReplicatedStorage")
		for _, o in ipairs(storage:GetDescendants()) do
			if o:IsA("ModuleScript") and modules < 40 then
				local name = o.Name:lower()
				for _, pattern in ipairs(PATTERNS[kind]) do
					if name:find(pattern, 1, true) then
						modules += 1
						local finished, result = false, nil
						task.spawn(function()
							local ok, value = pcall(require, o)
							finished, result = true, ok and value
						end)
						local limit = os.clock() + 1
						while not finished and os.clock() < limit do task.wait() end
						pcall(collect, result, out, seen, 1, o.Name)
						break
					end
				end
			end
		end
		table.sort(out, function(a, b) return a.name < b.name end)
		app.notify(#out > 0 and (app.L("Tìm thấy ", "Found ") .. #out .. app.L(" mục", " entries")) or app.L("Không tìm thấy dữ liệu công khai", "No public data found"))
		done(out)
	end)
end

function app.gamePoints()
	local out, seen = {}, {}
	local function add(label, part)
		if #out < 40 and part and not seen[label] then
			seen[label] = true
			table.insert(out, { name = label, cf = part.CFrame + Vector3.new(0, 4, 0) })
		end
	end
	for _, o in ipairs(workspace:GetDescendants()) do
		if o:IsA("ProximityPrompt") and o.Parent and o.Parent:IsA("BasePart") then
			local label = o.ObjectText ~= "" and o.ObjectText or o.ActionText ~= "" and o.ActionText or o.Parent.Name
			add("💬 " .. label, o.Parent)
		elseif o:IsA("Model") then
			local name = o.Name:lower()
			for _, key in ipairs({ "pod", "summon", "shop", "portal", "quest", "evolve", "trait" }) do
				if name:find(key, 1, true) then
					add("📍 " .. o.Name, o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart"))
					break
				end
			end
		end
	end
	return out
end
end)()

;(function()
local cfg, L, player, UIS = app.cfg, app.L, app.player, app.UIS
local ui = {}
app.ui = ui
app.pages = {}

local function rgb(hex) return Color3.fromHex(hex) end
local DARK = {
	bg = "0B0618", panel = "160D2B", secondary = "C084FC", accent = "E5B5FF", white = "FFFFFF",
	green = "46EB82", red = "FF6E82", gold = "FFC857", dark = "10081F", row = "231343",
}
local LIGHT = {
	bg = "EFE9FC", panel = "FFFFFF", secondary = "6D35C9", accent = "4C1D95", white = "1A0B3B",
	green = "0B7A3E", red = "B81E42", gold = "8F5A00", dark = "DDD0F8", row = "E9DFFC",
}
local C = { primary = rgb("8B35FF"), light = Color3.new(1, 1, 1) }
local function theme()
	local hour = tonumber(os.date("%H")) or 0
	local light = cfg.theme == "light" or cfg.theme == "auto" and hour >= 6 and hour < 18
	for key, hex in pairs(light and LIGHT or DARK) do C[key] = rgb(hex) end
end
theme()
local function on(color)
	return (color.R * 0.3 + color.G * 0.6 + color.B * 0.1) < 0.6 and C.light or C.white
end
ui.C = C
local CENTER, LEFT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left
ui.CENTER = CENTER

function ui.make(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
local make = ui.make
function ui.tween(i, time, goal, style)
	if not cfg.anim then
		for k, v in pairs(goal) do i[k] = v end
		return
	end
	app.Tween:Create(i, TweenInfo.new(time, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal):Play()
end
local tween = ui.tween
function ui.round(i, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 16) }, i)
	return i
end
local round = ui.round
function ui.stroke(i, color, transparency, thickness)
	return make("UIStroke", { Color = color or C.primary, Transparency = transparency or 0, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
end
local stroke = ui.stroke
function ui.gradient(i, top, bottom, rotation)
	i.BackgroundColor3 = C.white
	make("UIGradient", { Rotation = rotation or 90, Color = ColorSequence.new(top, bottom) }, i)
	return i
end
function ui.box(parent, x, y, w, h, color, r, z)
	return round(make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or C.panel, BorderSizePixel = 0, ZIndex = z or 1 }, parent), r)
end
local box = ui.box
function ui.text(parent, value, x, y, w, h, size, color, align, z)
	return make("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = value, TextSize = size or 20, TextColor3 = color or C.white, Font = Enum.Font.GothamBold, TextXAlignment = align or LEFT, TextWrapped = true, ZIndex = z or 3 }, parent)
end
local text = ui.text

local function press(b)
	local zoom = make("UIScale", {}, b)
	b.Activated:Connect(function()
		if cfg.sound then
			pcall(function()
				local s = make("Sound", { SoundId = "rbxasset://sounds/clickfast.wav", Volume = 0.6 }, game:GetService("SoundService"))
				s:Play()
				task.delay(1, function() s:Destroy() end)
			end)
		end
		if cfg.anim then
			zoom.Scale = 0.95
			tween(zoom, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
end
local function glow(b, target)
	local line = target:FindFirstChildOfClass("UIStroke")
	if not line then return end
	local rest = line.Transparency
	b.MouseEnter:Connect(function() tween(line, 0.2, { Transparency = 0, Thickness = 4 }) end)
	b.MouseLeave:Connect(function() tween(line, 0.2, { Transparency = rest, Thickness = 2 }) end)
end

function ui.button(parent, value, x, y, w, h, color, r, z)
	local b = round(make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or C.primary, BorderSizePixel = 0, Text = value, TextSize = 20, TextColor3 = on(color or C.primary), Font = Enum.Font.GothamBold, AutoButtonColor = false, TextWrapped = true, ZIndex = z or 3 }, parent), r or 14)
	stroke(b, C.secondary, 0.55)
	press(b)
	glow(b, b)
	return b
end
local button = ui.button
ui.press = press
function ui.on(b, fn)
	local busy = false
	b.Activated:Connect(function()
		if busy then return end
		busy = true
		local done, caption = false, b.Text
		task.delay(0.25, function()
			if not done then b.Text = "⏳ " .. caption end
		end)
		local ok = app.safe(caption, fn)
		done = true
		if b.Text == "⏳ " .. caption then b.Text = caption end
		if ok == false then app.notify(app.L("Lỗi, xem Nhật ký", "Error, see Logs"), "warn") end
		busy = false
	end)
	return b
end
function ui.action(parent, value, x, y, w, h, fn, color)
	return ui.on(button(parent, value, x, y, w, h, color or C.primary), fn)
end
function ui.border(target, color)
	local line = target:FindFirstChildOfClass("UIStroke") or ui.stroke(target, color)
	line.Color, line.Transparency = C.light, 0
	make("UIGradient", { Rotation = 45, Color = ColorSequence.new(color, rgb("E5B5FF")) }, line)
end
function ui.hoverScale(b)
	local zoom = make("UIScale", {}, b)
	b.MouseEnter:Connect(function() ui.tween(zoom, 0.2, { Scale = 1.03 }) end)
	b.MouseLeave:Connect(function() ui.tween(zoom, 0.2, { Scale = 1 }) end)
end

function ui.tooltip(widget, value)
	if not value then return end
	widget.MouseEnter:Connect(function()
		ui.tip.Text = value
		ui.tip.Visible = true
	end)
	widget.MouseLeave:Connect(function() ui.tip.Visible = false end)
end

function ui.card(parent, x, y, w, h, title, color)
	local f = box(parent, x, y, w, h, C.panel, 20, 2)
	f.BackgroundTransparency = 0.04
	stroke(f, color or C.primary, 0.35)
	if title then
		text(f, title, 20, 12, w - 40, 30, 22, color and color or C.accent)
		local line = box(f, 20, 48, w - 40, 2, color or C.primary, 1, 3)
		line.BackgroundTransparency = 0.6
	end
	return f
end

function ui.toggle(parent, x, y, w, caption, key, tip)
	local b = button(parent, "", x, y, w, 52, C.row, 12)
	text(b, caption, 16, 0, w - 96, 52, 18, C.white, LEFT, 4)
	local track = box(b, w - 74, 12, 58, 28, C.dark, 14, 4)
	local knob = box(track, 3, 3, 22, 22, C.light, 11, 5)
	local function paint()
		tween(track, 0.2, { BackgroundColor3 = cfg[key] and C.primary or C.dark })
		tween(knob, 0.2, { Position = UDim2.fromOffset(cfg[key] and 33 or 3, 3) })
	end
	b.Activated:Connect(function()
		app.set(key, not cfg[key])
	end)
	ui.tooltip(b, tip)
	table.insert(ui.painters, paint)
	paint()
	return b
end
function ui.cycle(parent, x, y, w, caption, key, values, labels)
	local b = button(parent, "", x, y, w, 52, C.row, 12)
	local function paint()
		local value = cfg[key]
		local shown = labels and labels[table.find(values, value) or 1] or tostring(value)
		b.Text = caption .. ":  " .. shown .. "  ›"
	end
	b.Activated:Connect(function()
		app.set(key, values[((table.find(values, cfg[key]) or 0) % #values) + 1])
	end)
	table.insert(ui.painters, paint)
	paint()
	return b
end
function ui.input(parent, placeholder, x, y, w, h)
	local t = round(make("TextBox", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.dark, BorderSizePixel = 0, Text = "", PlaceholderText = placeholder, PlaceholderColor3 = C.secondary, TextColor3 = C.white, TextSize = 18, Font = Enum.Font.GothamMedium, ClearTextOnFocus = false, ClipsDescendants = true, ZIndex = 3 }, parent), 12)
	stroke(t, C.primary, 0.4)
	return t
end
function ui.list(parent, x, y, w, h)
	local s = make("ScrollingFrame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3 }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3) }, s)
	return s
end
function ui.clear(list)
	for _, o in ipairs(list:GetChildren()) do
		if o:IsA("GuiObject") then o:Destroy() end
	end
end

local assets = {}
local function isImage(data)
	return type(data) == "string" and #data > 1000 and data:sub(2, 4) == "PNG"
end
local function fetch(name)
	if assets[name] ~= nil then return assets[name] end
	local getAsset = getcustomasset or getsynasset
	if not getAsset or not writefile or not isfile then return false end
	pcall(function()
		if not isfolder("QQ-Hub") then makefolder("QQ-Hub") end
		if not isfolder("QQ-Hub/assets") then makefolder("QQ-Hub/assets") end
	end)
	local path = "QQ-Hub/assets/u1_" .. name
	local ok, cached = pcall(function() return isfile(path) and isImage(readfile(path)) end)
	if not (ok and cached) then
		local saved = false
		for _, url in ipairs({ app.BASE_URL .. "assets/" .. name, app.BASE_URL .. name }) do
			local got, data = pcall(function() return game:HttpGet(url) end)
			if got and isImage(data) then
				saved = pcall(writefile, path, data)
				break
			end
		end
		if not saved then return false end
	end
	local made, id = pcall(getAsset, path)
	assets[name] = made and id or false
	return assets[name]
end
function ui.art(parent, name, rx, ry, rw, rh, x, y, w, h, r, z)
	local label = round(make("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Stretch, ImageRectOffset = Vector2.new(rx, ry), ImageRectSize = Vector2.new(rw, rh), ZIndex = z or 2 }, parent), r or 0)
	task.spawn(function()
		local id = fetch(name)
		if id then
			label.Image = id
		else
			app.imageError = name
		end
	end)
	return label
end

function app.buildUI(start)
	if app.gui then app.gui:Destroy() end
	for _, connection in ipairs(app.binds or {}) do connection:Disconnect() end
	theme()
	app.binds, ui.painters, ui.refresh, app.pages = {}, {}, {}, {}
	local function bind(signal, fn)
		table.insert(app.binds, signal:Connect(fn))
	end
	ui.bind = bind

	local gui = make("ScreenGui", { Name = "QQHubGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	if not pcall(function() gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
		gui.Parent = player:WaitForChild("PlayerGui")
	end
	app.gui = gui
	app.blackFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Active = true, Visible = cfg.black }, gui)
	local blackInfo = text(app.blackFrame, "", 0, 0, 400, 200, 18, C.secondary, CENTER)
	blackInfo.AnchorPoint = Vector2.new(0.5, 0.5)
	blackInfo.Position = UDim2.fromScale(0.5, 0.5)

	local main = box(gui, 0, 0, 1672, 941, C.bg, 28, 2)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.Position = UDim2.fromScale(0.5, 0.5)
	main.Active = true
	stroke(main, C.primary, 0, 3)
	local scale = make("UIScale", {}, main)
	local shown, maximized = true, true
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		return math.min(v.X / 1672, v.Y / 941) * cfg.uiScale / 100 * (maximized and 0.98 or 0.82)
	end
	scale.Scale = fit()
	function app.shown() return shown end
	function app.setShown(value)
		shown = value
		if value then
			main.Visible = true
			tween(scale, 0.3, { Scale = fit() }, Enum.EasingStyle.Back)
		else
			tween(scale, 0.15, { Scale = 0 })
			task.delay(cfg.anim and 0.16 or 0, function()
				if not shown then main.Visible = false end
			end)
		end
	end
	bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
		if shown then scale.Scale = fit() end
	end)
	app.rescale = function() if shown then scale.Scale = fit() end end

	local side = box(main, 4, 4, 244, 933, C.dark, 26, 2)
	ui.gradient(side, rgb("1C0A45"), rgb("0B0322"))
	stroke(side, C.primary, 0.4)
	ui.tip = text(main, "", 560, 852, 700, 34, 17, C.white, CENTER, 40)
	ui.tip.BackgroundTransparency = 0.05
	ui.tip.BackgroundColor3 = C.row
	ui.tip.Visible = false
	round(ui.tip, 10)

	app.buildNav(side)
	local function page(name, title, subtitle)
		local p = make("Frame", { Size = UDim2.fromOffset(1672, 941), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, main)
		app.pages[name] = p
		if title then
			local back = button(p, "‹", 266, 18, 52, 56, C.row, 14, 4)
			back.TextSize = 34
			ui.on(back, function() app.show("features") end)
			text(p, title, 332, 16, 640, 40, 34)
			text(p, subtitle, 332, 56, 1100, 24, 17, C.secondary)
		end
		return p
	end
	ui.page = page

	function ui.live(name, fn)
		ui.refresh[name] = ui.refresh[name] or {}
		table.insert(ui.refresh[name], fn)
		app.safe("live " .. name, fn)
	end
	local status = box(main, 260, 894, 1400, 40, C.dark, 14, 6)
	stroke(status, C.primary, 0.4)
	local statusText = text(status, "", 16, 0, 600, 40, 17, C.green, LEFT, 7)
	local clockText = text(status, "", 620, 0, 764, 40, 16, C.accent, Enum.TextXAlignment.Right, 7)

	for _, key in ipairs({ "Home", "Features", "Strategy", "Sessions", "Logs", "Join", "Teleport", "Lobby", "Gameplay", "AutoPlay", "Mis", "Macro", "Summon", "Kaitun", "Settings", "About" }) do
		local ok, err = pcall(app.builders[key])
		if not ok then
			app.log("ERROR", "build " .. key .. ": " .. tostring(err))
			local p = app.pages[string.lower(key)] or page(string.lower(key))
			text(p, "Error: " .. tostring(err), 280, 440, 1300, 120, 20, C.red, CENTER, 20)
		end
	end

	for _, item in ipairs({ { "–", 1488, function() app.setShown(false) end }, { "▢", 1546, function() maximized = not maximized app.rescale() end }, { "✕", 1604, function() app.setShown(false) end } }) do
		local b = button(main, item[1], item[2], 12, 52, 38, C.dark, 12, 12)
		b.Activated:Connect(item[3])
	end
	local grip = make("Frame", { Position = UDim2.fromOffset(260, 0), Size = UDim2.fromOffset(1200, 70), BackgroundTransparency = 1, Active = true, ZIndex = 1 }, main)
	local open = button(gui, "👑", 0, 0, 52, 52, C.primary, 26, 30)
	open.AnchorPoint = Vector2.new(0.5, 0.5)
	open.Position = app.openAt or UDim2.new(0, 40, 0.28, 0)
	local function draggable(handle, target, tap)
		local active, begin, origin, moved
		bind(handle.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				active, begin, origin, moved = input, input.Position, target.Position, false
			end
		end)
		bind(UIS.InputChanged, function(input)
			if not active or (input ~= active and input.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
			local d = input.Position - begin
			if d.Magnitude > 8 then moved = true end
			if moved then target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y) end
		end)
		bind(UIS.InputEnded, function(input)
			if active and (input == active or input.UserInputType == Enum.UserInputType.MouseButton1) then
				active = nil
				if not moved and tap then tap() end
				if target == open then app.openAt = open.Position end
			end
		end)
	end
	draggable(grip, main)
	draggable(open, open, function() app.setShown(not shown) end)
	bind(UIS.InputBegan, function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.RightShift then app.setShown(not shown) end
	end)

	ui.exit = make("TextButton", { Size = UDim2.fromOffset(1672, 941), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30 }, main)
	round(ui.exit, 28)
	local dialog = ui.card(ui.exit, 536, 300, 600, 320)
	text(dialog, "🚪", 0, 24, 600, 70, 56, C.white, CENTER)
	text(dialog, L("Thoát QQ Hub?", "Exit QQ Hub?"), 0, 108, 600, 40, 32, C.white, CENTER)
	text(dialog, L("Mọi chức năng tự động sẽ dừng. Muốn mở lại phải vào lại game.", "All automation stops. Rejoin to open again."), 40, 158, 520, 50, 17, C.secondary, CENTER)
	ui.action(dialog, L("Hủy", "Cancel"), 50, 228, 240, 60, function() ui.exit.Visible = false end, C.row)
	ui.action(dialog, L("Xác nhận thoát", "Confirm"), 310, 228, 240, 60, function()
		for _, key in ipairs({ "replay", "nextStage", "lobby", "start", "skip", "claim", "clicker", "smart", "buff", "play", "kaitun", "esp", "black", "afk", "rejoin", "auto", "hideRewards", "autoSell" }) do
			cfg[key] = false
		end
		app.auto.stop()
		app.state.recording = false
		app.applyScreen()
		app.setEffects(false)
		if app.updateEsp then app.updateEsp() end
		gui:Destroy()
	end, rgb("A32050"))

	app.buildNotifications(gui)

	app.onSet = function(key)
		for _, paint in ipairs(ui.painters) do paint() end
		if key == "black" or key == "cap" then app.applyScreen() end
		if key == "boost" and cfg.boost then app.enableBoost() end
		if key == "noEffects" then app.setEffects(cfg.noEffects) end
		if key == "gfx" then app.setQuality(cfg.gfx) end
		if key == "lowTexture" then app.setLowTexture(cfg.lowTexture) end
		if key == "uiScale" then app.rescale() end
	end

	local began = os.clock()
	local tick = (app.tick or 0) + 1
	app.tick = tick
	task.spawn(function()
		while app.tick == tick and gui.Parent do
			local state = app.state
			local line = state.recording and (state.paused and L("Tạm dừng ghi", "Recording paused") or L("Đang ghi: ", "Recording: ") .. state.total)
				or state.playing and L("Đang phát: ", "Playing: ") .. state.step .. "/" .. state.total .. (state.failed > 0 and ("  •  " .. L("lỗi ", "failed ") .. state.failed) or "")
				or L("Sẵn sàng sử dụng!", "Ready!")
			statusText.Text = "⚡ " .. L("Trạng thái: ", "Status: ") .. line
			clockText.Text = "📅 " .. L("Thời Gian: ", "Date: ") .. os.date("%d/%m/%Y") .. "   |   QQ Hub - Best Hub for Tower Defense Games! 💜"
			if app.blackFrame.Visible then
				blackInfo.Text = "AFK\n" .. line .. "\n" .. math.floor((os.clock() - began) / 60) .. " min"
			end
			if app.updateEsp then app.updateEsp() end
			for name, list in pairs(ui.refresh) do
				if name == app.view and shown then
					for _, fn in ipairs(list) do app.safe("live " .. name, fn) end
				end
			end
			task.wait(0.4)
		end
	end)
	app.show("home")
	if start then app.show(start) end
	app.liveReady = true
end
end)()

;(function()
local ICON = { info = "ℹ️", success = "✅", error = "⛔", warn = "⚠️" }
local COLOR = { info = "8B35FF", success = "1F9D5C", error = "B02A55", warn = "A8720F" }
local live = {}

function app.buildNotifications(gui)
	local ui = app.ui
	local width = workspace.CurrentCamera.ViewportSize.X
	local main = ui.make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(410, 272), BackgroundTransparency = 1, ZIndex = 35 }, gui)
	ui.make("UIScale", { Scale = math.clamp(width / 1672, 0.55, 1) }, main)
	live = {}
	local function layout()
		for i, toast in ipairs(live) do
			ui.tween(toast, 0.25, { Position = UDim2.fromOffset(0, 272 - i * 68) })
		end
	end
	app.notify = function(message, kind)
		kind = kind or "info"
		if kind == "error" then app.log("ERROR", message) end
		if not app.cfg.notify then return end
		local toast = ui.box(main, 430, 204, 410, 60, Color3.fromHex(COLOR[kind]), 16, 35)
		ui.stroke(toast, ui.C.light, 0.6)
		ui.text(toast, ICON[kind] .. "  " .. message, 14, 0, 382, 60, 17, ui.C.light, ui.CENTER, 36)
		table.insert(live, 1, toast)
		while #live > 4 do table.remove(live).Visible = false end
		layout()
		task.delay(3.5, function()
			local index = table.find(live, toast)
			if index then
				table.remove(live, index)
				toast.Visible = false
				layout()
			end
		end)
	end
end
end)()

;(function()
local ITEMS = {
	{ "home", "🏠", "Trang Chủ", "Home" },
	{ "features", "🧩", "Tính Năng", "Features" },
	{ "settings", "⚙️", "Cài Đặt", "Settings" },
	{ "about", "ℹ️", "Thông Tin", "About" },
	{ "exit", "🚪", "Thoát", "Exit" },
}

function app.buildNav(side)
	local ui, L = app.ui, app.L
	local C, text, box = ui.C, ui.text, ui.box
	ui.art(side, "main.png", 0, 300, 240, 250, 2, 4, 240, 250, 24, 4)
	local highlight = box(side, 8, 268, 228, 56, C.primary, 14, 3)
	ui.stroke(highlight, Color3.fromHex("E5B5FF"), 0.1)
	local order = {}
	for i, item in ipairs(ITEMS) do
		local y = 268 + (i - 1) * 62
		order[item[1]] = y
		text(side, item[2], 26, y, 40, 56, 28, C.light, ui.CENTER, 4)
		text(side, L(item[3], item[4]), 86, y, 150, 56, 24, C.light, nil, 4)
		local b = ui.make("TextButton", { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(228, 56), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, side)
		ui.press(b)
		ui.on(b, function()
			if item[1] == "exit" then ui.exit.Visible = true else app.show(item[1]) end
		end)
		b.MouseEnter:Connect(function() ui.tween(b, 0.2, { Position = UDim2.fromOffset(14, y) }) end)
		b.MouseLeave:Connect(function() ui.tween(b, 0.2, { Position = UDim2.fromOffset(8, y) }) end)
	end
	ui.art(side, "main.png", 244, 300, 232, 196, 6, 624, 232, 196, 18, 3)
	local plaque = box(side, 12, 820, 220, 100, Color3.fromHex("10081F"), 18, 4)
	ui.stroke(plaque, C.primary, 0.1)
	text(plaque, "QQ Hub ✨", 0, 12, 220, 40, 30, Color3.fromHex("E5B5FF"), ui.CENTER, 5)
	text(plaque, "Play Better • Enjoy More!", 0, 58, 220, 28, 14, C.light, ui.CENTER, 5)

	app.view = "home"
	function app.show(name)
		if not app.pages[name] then return end
		app.view = name
		for key, page in pairs(app.pages) do page.Visible = key == name end
		local target = order[name] or order.features
		ui.tween(highlight, 0.25, { Position = UDim2.fromOffset(8, target) })
		local page = app.pages[name]
		page.Position = UDim2.fromOffset(46, 0)
		ui.tween(page, 0.3, { Position = UDim2.fromOffset(0, 0) })
		ui.tip.Visible = false
	end
end

app.builders.Features = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("features", L("🧩 Tính Năng", "🧩 Features"), L("Tất cả công cụ của QQ Hub", "Every QQ Hub tool"))
	local items = {
		{ "join", "📍", "Join Map", L("Lưu và vào map", "Save and join maps") },
		{ "teleport", "🌀", "Teleport", L("Địa điểm, người chơi", "Places and players") },
		{ "lobby", "📖", "Lobby", L("Hướng dẫn", "Guides") },
		{ "gameplay", "⚔️", "Gameplay", L("Đồ họa, unit, trận", "Graphics, units, match") },
		{ "autoplay", "🤖", "Auto Play", L("Engine tự động", "Automation engine") },
		{ "strategy", "🧠", "Strategy Manager", L("Lưu, sửa, chia sẻ chiến thuật", "Manage strategies") },
		{ "macro", "🎬", "Macro", L("Ghi và phát", "Record and play") },
		{ "kaitun", "👑", "Kaitun TD", L("Tiến trình dài hạn", "Long-term progress") },
		{ "sessions", "🗂️", L("Phiên & Profile", "Sessions"), L("Nhiều cấu hình, nhiều phiên", "Profiles and sessions") },
		{ "summon", "⭐", "Summon", L("Banner và tự quay", "Banners") },
		{ "mis", "🧰", "Mis", L("Config, task, tiện ích", "Config and utilities") },
		{ "logs", "🧾", L("Nhật ký lỗi", "Logs"), L("Lỗi và cảnh báo", "Errors and warnings") },
	}
	for i, item in ipairs(items) do
		local x, y = 266 + (i - 1) % 3 * 469, 90 + (i - 1) // 3 * 200
		local b = ui.button(p, "", x, y, 458, 188, C.panel, 20)
		ui.border(b, item[1] == "kaitun" and C.gold or C.primary)
		text(b, item[2], 16, 40, 120, 100, 64, C.white, ui.CENTER, 4)
		text(b, item[3], 150, 52, 296, 40, 27, C.white, nil, 4)
		text(b, item[4], 150, 98, 296, 40, 17, C.secondary, nil, 4)
		ui.on(b, function() app.show(item[1]) end)
		ui.hoverScale(b)
	end
end

function app.diagnose()
	local checks = {
		{ "Macro recording (hookmetamethod)", app.state.hooked },
		{ "Auto click (getconnections/firesignal)", getconnections ~= nil or firesignal ~= nil },
		{ "Save settings (writefile/readfile/isfile)", writefile ~= nil and readfile ~= nil and isfile ~= nil },
		{ "UI images (getcustomasset)", (getcustomasset or getsynasset) ~= nil },
		{ "Session list (listfiles)", listfiles ~= nil },
		{ "Multi-device sync (request)", app.request() ~= nil },
		{ "Clipboard (setclipboard)", setclipboard ~= nil },
		{ "Run after teleport (queue_on_teleport)", (queue_on_teleport or (syn and syn.queue_on_teleport)) ~= nil },
	}
	local passed = 0
	for _, check in ipairs(checks) do
		if check[2] then passed += 1 end
		app.log(check[2] and "INFO" or "ERROR", (check[2] and "OK       " or "MISSING ") .. check[1])
	end
	app.notify(passed .. "/" .. #checks .. app.L(" chức năng executor có sẵn", " executor features available"), passed == #checks and "success" or "warn")
	return passed, #checks
end

app.builders.Logs = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("logs", L("🧾 Nhật ký", "🧾 Logs"), L("Lỗi và cảnh báo gần nhất (cũng lưu ở qqhub_log.txt)", "Recent errors and warnings"))
	local card = ui.card(p, 266, 90, 1396, 794)
	local list = ui.list(card, 16, 16, 1364, 700)
	local shown
	ui.live("logs", function()
		local head = app.log_[1]
		if head == shown then return end
		shown = head
		ui.clear(list)
		for i = 1, math.min(#app.log_, 60) do
			local line = text(list, app.log_[i], 0, 0, 1350, 30, 16, app.log_[i]:find("ERROR") and C.red or C.white)
			line.TextTruncate = Enum.TextTruncate.AtEnd
		end
	end)
	ui.action(card, L("🩺 Kiểm tra executor", "🩺 Check executor"), 16, 728, 446, 50, function()
		app.diagnose()
		shown = false
	end, C.row)
	ui.action(card, L("📋 Sao chép", "📋 Copy"), 475, 728, 446, 50, function()
		setclipboard(table.concat(app.log_, "\n"))
		app.notify(L("Đã sao chép", "Copied"), "success")
	end)
	ui.action(card, L("🗑 Xóa nhật ký", "🗑 Clear"), 934, 728, 446, 50, function()
		table.clear(app.log_)
		app.errorCount, app.lastError = 0, nil
		shown = false
	end, C.row)
end
end)()

;(function()
app.builders.Home = function()
	local ui, L = app.ui, app.L
	local C, text, box = ui.C, ui.text, ui.box
	local p = ui.page("home")

	local hero = box(p, 260, 4, 1408, 306, C.panel, 24, 1)
	ui.gradient(hero, Color3.fromHex("14062F"), Color3.fromHex("6A2BD0"), 0)
	ui.art(p, "main.png", 0, 0, 1000, 296, 668, 6, 1000, 296, 22, 2)
	local fade = box(p, 668, 6, 190, 296, C.white, 0, 3)
	fade.BackgroundColor3 = Color3.fromHex("2B0F63")
	ui.make("UIGradient", { Transparency = NumberSequence.new(0, 1) }, fade)

	local ring = box(p, 282, 48, 128, 128, C.primary, 64, 4)
	ui.stroke(ring, C.accent, 0, 3)
	ui.make("ImageLabel", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. app.player.UserId .. "&w=150&h=150", ZIndex = 4 }, ring)
	ui.art(ring, "main.png", 480, 300, 136, 136, 0, 0, 128, 128, 64, 5)
	text(p, L("Xin chào, ", "Hello, ") .. app.player.DisplayName .. "! ✅", 436, 66, 480, 36, 29, C.light, nil, 5)
	text(p, L("Cùng QQ Hub chinh phục mọi tựa game Thủ Thành!", "Conquer every tower defense game! ⭐"), 436, 108, 460, 44, 17, C.light, nil, 5)
	local chip = box(p, 436, 166, 340, 42, Color3.fromHex("10081F"), 12, 5)
	ui.stroke(chip, C.primary, 0.2)
	text(chip, "⭐ " .. L("Phiên bản: ", "Version: ") .. app.VERSION .. "   |   👑 QQ Team", 0, 0, 340, 42, 16, C.light, ui.CENTER, 6)

	local head = box(p, 266, 252, 420, 64, C.panel, 18, 6)
	ui.stroke(head, C.primary, 0.3)
	text(head, "⭐", 12, 0, 50, 64, 32, C.white, ui.CENTER, 7)
	text(head, L("Tính Năng Nổi Bật", "Featured"), 70, 8, 340, 28, 24, C.white, nil, 7)
	text(head, L("Những tính năng mạnh mẽ dành cho bạn!", "Powerful tools for you!"), 70, 36, 340, 20, 14, C.secondary, nil, 7)
	local search = ui.input(p, L("🔎 Tìm chức năng...", "🔎 Search..."), 700, 262, 300, 44)
	search.ZIndex = 7

	local data = {
		{ "join", "Join Map", L("Tham gia nhanh các map\nthủ thành đã lưu!", "Quick-join your saved\ntower defense maps!"), L("Join Ngay", "Join Now") },
		{ "teleport", "Teleport", L("Dịch chuyển đến địa điểm\nhoặc người chơi!", "Teleport to places\nor players!"), L("Teleport Ngay", "Teleport") },
		{ "lobby", "Lobby", L("Hướng dẫn, mẹo chơi\nvà thông tin script!", "Guides, tips and\nscript info!"), L("Xem Ngay", "Read") },
		{ "gameplay", "Gameplay", L("Đồ họa, quản lý unit\nvà điều khiển trận!", "Graphics, units and\nmatch control!"), L("Bắt Đầu", "Start") },
		{ "autoplay", "Auto Play", L("Dạy 1 lần, tự đặt,\nnâng và buff!", "Teach once: place,\nupgrade and buff!"), L("Kích Hoạt", "Activate") },
		{ "mis", "Mis", L("Config, Task và nhiều\ncông cụ hữu ích!", "Config, tasks and\nutilities!"), L("Mở Ngay", "Open") },
		{ "macro", "Macro", L("Ghi lại, tạo và phát\nMacro dễ dàng!", "Record, manage and\nplay macros!"), L("Quản Lý", "Manage") },
		{ "summon", "Summon", L("Học thao tác quay,\ntự quay nhiều lượt!", "Teach a summon,\nrepeat it!"), L("Quay Ngay", "Summon") },
		{ "kaitun", "Kaitun", L("Tự vào map, đánh và\nchơi lại liên tục!", "Auto join, fight and\nreplay nonstop!"), L("Kích Hoạt", "Activate") },
	}
	local cards = {}
	for i, d in ipairs(data) do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local x, y = 266 + col * 469, 326 + row * 189
		local gold = d[1] == "kaitun"
		local f = box(p, x, y, 458, 178, Color3.fromHex("160D2B"), 16, 3)
		ui.border(f, gold and C.gold or C.primary)
		ui.hoverScale(f)
		ui.art(f, "cards.png", (i - 1) % 2 * 434, (i - 1) // 2 * 178, 434, 176, 0, 0, 458, 178, 16, 3)
		text(f, d[2] .. "  ➜", 154, 22, 200, 34, 27, gold and Color3.fromHex("FFC857") or C.light, nil, 5)
		text(f, d[3], 154, 62, 196, 50, 15, C.light, nil, 5).TextYAlignment = Enum.TextYAlignment.Top
		local b = ui.button(f, "▶  " .. d[4], 154, 120, 190, 40, gold and Color3.fromHex("7A3BD6") or C.primary, 12, 6)
		b.TextSize = 17
		local side = ui.make("TextButton", { Size = UDim2.fromOffset(150, 178), BackgroundTransparency = 1, Text = "", ZIndex = 6 }, f)
		ui.on(side, function() app.show(d[1]) end)
		ui.on(b, function() app.show(d[1]) end)
		cards[i] = { frame = f, find = (d[2] .. " " .. d[3]):lower(), id = d[1] }
	end
	ui.bind(search:GetPropertyChangedSignal("Text"), function()
		local q = search.Text:lower()
		for _, card in ipairs(cards) do
			card.frame.Visible = q == "" or card.find:find(q, 1, true) ~= nil
		end
	end)
	ui.bind(search.FocusLost, function(enter)
		if not enter then return end
		for _, card in ipairs(cards) do
			if card.frame.Visible then app.show(card.id) return end
		end
	end)
end
end)()

;(function()
local FILE = "qqhub_joins_" .. game.GameId .. ".json"
app.joins = app.load(FILE) or {}
local function keep() app.store(FILE, app.joins) end
app.joinStart = nil
local found = {}

local function swap(node, from, to)
	if node == from then return to end
	if type(node) ~= "table" then return node end
	local out = {}
	for k, v in pairs(node) do
		out[k] = (k == "p" or k == "r") and v or swap(v, from, to)
	end
	return out
end
local function mentions(node, value)
	if node == value then return true end
	if type(node) ~= "table" then return false end
	for _, v in pairs(node) do
		if mentions(v, value) then return true end
	end
	return false
end

local function root()
	local c = app.player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
function app.join(entry, target)
	if not entry then return false end
	if entry.place ~= game.PlaceId then
		app.notify(app.L("Map này được lưu ở sảnh khác", "Saved in a different place"))
		return false
	end
	local part = root()
	if part and entry.pos then
		app.player.Character:PivotTo(CFrame.new(table.unpack(entry.pos)))
	end
	local steps = entry.steps
	if target and entry.mapId then
		steps = {}
		for i, step in ipairs(entry.steps) do
			local copy = table.clone(step)
			copy.a = swap(step.a, entry.mapId, target)
			steps[i] = copy
		end
	end
	app.lastJoin = entry
	if #steps > 0 then
		task.delay(0.8, app.playSteps, steps, { speed = 1, owner = "join" })
	end
	return true
end

app.builders.Join = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("join", "📍 Join Map", L("Hub không đoán tên map: bạn dạy 1 lần cách vào map, sau đó bấm Join.", "No invented maps: teach how to join once, then press Join."))
	local CATS = { "Story", "Infinite", "Challenge", "Event" }
	local DIFF = { "Easy", "Normal", "Hard", "Nightmare" }
	local filter, selected, cat, diff, picked = 0, nil, 1, 2, nil

	local left = ui.card(p, 266, 90, 850, 794, L("Map đã lưu", "Saved maps"))
	local tabs = {}
	text(p, "🎮 " .. app.gameName, 700, 28, 700, 24, 16, C.accent, Enum.TextXAlignment.Right)
	local list = ui.list(left, 16, 114, 818, 664)
	local function render()
		ui.clear(list)
		if filter == 5 then
			for _, map in ipairs(found) do
				ui.button(list, "  " .. map.name .. (map.diff and ("  ·  " .. map.diff) or "") .. "  ·  " .. map.source, 0, 0, 806, 52, picked == map and C.primary or C.row).Activated:Connect(function()
					picked = map
					app.joinName.Text = map.name
					render()
				end)
			end
			if #found == 0 then text(list, L("Bấm 'Quét map' để đọc dữ liệu từ game đang chạy.", "Press Scan maps to read the running game."), 0, 0, 806, 60, 18, C.secondary, ui.CENTER) end
		end
		for i, entry in ipairs(app.joins) do
			if filter == 0 or filter < 5 and entry.cat == CATS[filter] then
				local here = entry.place == game.PlaceId
				local b = ui.button(list, ("  %s\n  %s · Stage %s · %s · %s"):format(entry.name, entry.cat, entry.stage, entry.diff, here and L("sẵn sàng", "ready") or L("khác sảnh", "other place")), 0, 0, 806, 70, selected == i and C.primary or C.row)
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.Activated:Connect(function()
					selected = i
					render()
				end)
			end
		end
		if #app.joins == 0 and filter < 5 then
			text(list, L("Chưa có map nào. Tạo ở bảng bên phải.", "No maps yet. Create one on the right."), 0, 0, 806, 60, 18, C.secondary, ui.CENTER)
		end
		for i, b in ipairs(tabs) do b.BackgroundColor3 = filter == i - 1 and C.primary or C.row end
	end
	for i, name in ipairs({ L("Tất cả", "All"), "Story", "Infinite", "Challenge", "Event", L("🔍 Quét map", "🔍 Scan maps") }) do
		tabs[i] = ui.action(left, name, 16 + (i - 1) * 137, 60, 130, 42, function()
			filter = i - 1
			if filter == 5 and #found == 0 then
				app.discover("map", function(out) found = out render() end)
			end
			render()
		end, C.row)
	end

	local right = ui.card(p, 1130, 90, 532, 794, L("Tạo map / Join", "Create / Join"))
	local name = ui.input(right, L("Tên map", "Map name"), 20, 66, 492, 50)
	app.joinName = name
	local stage = ui.input(right, "Stage / Act", 20, 126, 492, 50)
	local catButton, diffButton
	catButton = ui.action(right, L("Loại: ", "Type: ") .. CATS[cat], 20, 186, 240, 50, function()
		cat = cat % #CATS + 1
		catButton.Text = L("Loại: ", "Type: ") .. CATS[cat]
	end, C.row)
	diffButton = ui.action(right, L("Độ khó: ", "Difficulty: ") .. DIFF[diff], 272, 186, 240, 50, function()
		diff = diff % #DIFF + 1
		diffButton.Text = L("Độ khó: ", "Difficulty: ") .. DIFF[diff]
	end, C.row)
	ui.action(right, L("⏺ Bắt đầu dạy cách vào map", "⏺ Start teaching the join"), 20, 254, 492, 58, function()
		if app.startRecording() then
			app.joinStart = { place = game.PlaceId }
			app.setShown(false)
			app.notify(L("Đi tới pod, chọn map, rồi mở hub bấm Lưu", "Go to the pod, pick the map, then open hub and Save"))
		end
	end)
	ui.action(right, L("💾 Lưu map (khi đang đứng ở pod)", "💾 Save map (while at the pod)"), 20, 322, 492, 58, function()
		local part = root()
		local steps = app.state.recording and app.joinStart and app.stopRecording() or {}
		local pos = part and { part.CFrame:GetComponents() }
		if name.Text == "" or (not pos and #steps == 0) then
			app.notify(L("Hãy nhập tên map", "Enter a map name"))
			return
		end
		local mapId
		if picked and mentions(steps, picked.id) then mapId = picked.id end
		table.insert(app.joins, { mapId = mapId, name = name.Text, stage = stage.Text ~= "" and stage.Text or "1", cat = CATS[cat], diff = DIFF[diff], place = app.joinStart and app.joinStart.place or game.PlaceId, pos = pos, steps = steps })
		app.joinStart = nil
		selected = #app.joins
		keep()
		render()
	end)
	ui.action(right, "🚀 Join Map", 20, 416, 492, 80, function()
		if not selected then app.notify(L("Hãy chọn map", "Select a map")) return end
		local entry = app.joins[selected]
		app.join(entry, entry.mapId and picked and picked.id)
	end)
	ui.action(right, L("🗑 Xóa map đã chọn", "🗑 Delete selected"), 20, 508, 492, 50, function()
		if not selected then return end
		table.remove(app.joins, selected)
		selected = nil
		keep()
		render()
	end, C.row)
	text(right, L("Khi Join: hub dịch chuyển tới vị trí pod đã lưu rồi phát lại các lệnh chọn map. Muốn đổi map: quét map, chọn đúng map trước khi dạy; nếu lệnh game chứa ID map, hub thay được sang map khác đang chọn.", "Join teleports to the saved pod and replays your actions. To switch maps: scan, pick the map before teaching; if the call contains its ID the hub can swap it."), 24, 580, 484, 100, 16, C.secondary)
	render()
end
end)()

;(function()
local FILE = "qqhub_places_" .. game.PlaceId .. ".json"
local places = app.load(FILE) or {}

app.builders.Teleport = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("teleport", "🌀 Teleport", L("Dịch chuyển nhân vật của bạn. Một số game sẽ kéo nhân vật về.", "Moves your character. Some games pull you back."))
	local function move(cf)
		local c = app.player.Character
		if not c then app.notify(L("Chưa tải được nhân vật", "No character")) return end
		c:PivotTo(cf)
		app.notify(L("Đã dịch chuyển", "Teleported"))
	end

	local left = ui.card(p, 266, 90, 690, 794, L("Địa điểm", "Locations"))
	local name = ui.input(left, L("Tên vị trí đang đứng", "Name this spot"), 16, 60, 450, 48)
	local list = ui.list(left, 16, 120, 658, 660)
	local selected
	local function render()
		ui.clear(list)
		local all = {}
		for i, item in ipairs(places) do table.insert(all, { name = "📌 " .. item.name, cf = CFrame.new(table.unpack(item.cf)), index = i }) end
		for _, point in ipairs(app.gamePoints()) do table.insert(all, point) end
		local seen = 0
		for _, o in ipairs(workspace:GetDescendants()) do
			if o:IsA("SpawnLocation") and seen < 12 then
				seen += 1
				table.insert(all, { name = "🏁 " .. o.Name .. " " .. seen, cf = o.CFrame + Vector3.new(0, 5, 0) })
			end
		end
		for _, item in ipairs(all) do
			local b = ui.button(list, item.name, 0, 0, 646, 52, C.row)
			b.Activated:Connect(function()
				selected = item
				for _, other in ipairs(list:GetChildren()) do
					if other:IsA("TextButton") then other.BackgroundColor3 = other == b and C.primary or C.row end
				end
			end)
		end
	end
	ui.action(left, L("➕ Lưu", "➕ Save"), 476, 60, 96, 48, function()
		local c = app.player.Character
		if not c then return end
		table.insert(places, { name = name.Text ~= "" and name.Text or ("#" .. (#places + 1)), cf = { c:GetPivot():GetComponents() } })
		app.store(FILE, places)
		render()
	end, C.row)
	ui.action(left, "🗑", 580, 60, 94, 48, function()
		if selected and selected.index then
			table.remove(places, selected.index)
			selected = nil
			app.store(FILE, places)
			render()
		end
	end, C.row)
	ui.action(left, "🌀 Teleport", 16, 722, 658, 58, function()
		if selected then move(selected.cf) else app.notify(L("Hãy chọn địa điểm", "Select a location")) end
	end)
	list.Size = UDim2.fromOffset(658, 590)

	local right = ui.card(p, 970, 90, 692, 794, L("Người chơi", "Players"))
	local search = ui.input(right, L("🔎 Tìm người chơi", "🔎 Search players"), 16, 60, 660, 48)
	local people = ui.list(right, 16, 120, 660, 590)
	local target
	local function refresh()
		ui.clear(people)
		for _, other in ipairs(app.Players:GetPlayers()) do
			local label = other.DisplayName .. " (@" .. other.Name .. ")"
			if other ~= app.player and label:lower():find(search.Text:lower(), 1, true) then
				local humanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
				local state = not humanoid and L("chưa tải", "not loaded") or humanoid.Health > 0 and L("đang chơi", "alive") or L("đã gục", "down")
				local b = ui.button(people, label .. "  •  " .. state, 0, 0, 646, 52, target == other and C.primary or C.row)
				b.Activated:Connect(function()
					target = other
					refresh()
				end)
			end
		end
	end
	ui.action(right, "🌀 Teleport", 16, 722, 660, 58, function()
		if target and target.Character then
			move(target.Character:GetPivot() * CFrame.new(0, 0, 4))
		else
			app.notify(L("Hãy chọn người chơi", "Select a player"))
		end
	end)
	ui.bind(search:GetPropertyChangedSignal("Text"), refresh)
	ui.bind(app.Players.PlayerAdded, refresh)
	ui.bind(app.Players.PlayerRemoving, function() task.defer(refresh) end)
	render()
	refresh()
end
end)()

;(function()
local DOCS = {
	{ "Giới thiệu", "About", "QQ Hub là hub cho các game thủ thành trên Roblox. Mọi tính năng tự động đều TẮT cho tới khi bạn bật.\nGame hỗ trợ: cơ chế chung cho Anime Adventures, Anime Crusaders, Meme Defense và game thủ thành dùng RemoteEvent/RemoteFunction. Chưa có game nào được xác nhận đã chạy thử đầy đủ.", "QQ Hub targets Roblox tower defense games. Automation is OFF until you enable it.\nGeneric support for games using RemoteEvent/RemoteFunction. No game is confirmed as fully tested." },
	{ "Macro", "Macro", "1. Vào trận, mở Macro, bấm Tạo mới.\n2. Bấm Ghi NGAY đầu trận rồi chơi bình thường.\n3. Hết trận bấm Dừng và lưu.\n4. Trận sau bấm Phát, hoặc bật Tự phát.\nĐồng bộ theo wave: nếu hub đọc được số wave, mỗi lệnh chờ đúng wave đã ghi.\nLệnh đặt unit được kiểm tra: chưa thấy unit (thiếu tiền) thì thử lại.", "1. Open Macro, press New.\n2. Press Record at match start and play.\n3. Press Stop and save.\n4. Press Play next match, or enable autoplay.\nWave sync waits for the recorded wave. Placements are verified and retried." },
	{ "Auto Play", "Auto Play", "Bấm Học: Đặt unit rồi đặt 1 con. Học: Nâng cấp rồi nâng 1 con. Bật Smart Auto Play.\nBuff: bấm Học buff rồi dùng kỹ năng buff của 1 unit; lặp lại cho từng unit buff. Hub dùng luân phiên theo chu kỳ bạn chọn.", "Teach a placement and an upgrade, then enable Smart Auto Play.\nBuff: teach each support unit's ability; the hub rotates them on your interval." },
	{ "Join Map", "Join Map", "Nhập tên, bấm Bắt đầu dạy, đi vào pod và chọn map, mở hub bấm Lưu. Lần sau chỉ cần chọn và Join.", "Enter a name, start teaching, enter the pod and pick the map, then Save." },
	{ "FPS Boost", "FPS Boost", "Gameplay > Graphics. Performance bật FPS Boost và tắt hiệu ứng. Tắt FPS Boost cần vào lại game để khôi phục.", "Gameplay > Graphics. Rejoin after disabling FPS Boost." },
	{ "Mẹo", "Tips", "• Ghi macro bằng đội hình và vị trí cố định.\n• Nút game không được bấm? Mis > Quét nút, gửi file qqhub_scan.\n• Nhấn RightShift hoặc nút 👑 để ẩn/hiện hub.", "• Keep the same team when using a macro.\n• Buttons not pressed? Mis > Scan buttons.\n• RightShift or 👑 toggles the hub." },
	{ "Changelog", "Changelog", "v2.0.0\n• Automation Engine dạng state machine, Strategy Manager, Phiên & Profile, Kaitun có nhiệm vụ, Nhật ký lỗi.\n• Sidebar theo ảnh mẫu.\n\nv1.1.0\n• Quét map, chụp banner, đọc quest từ game.\n• Theme Light/Auto, VIP qua vip.json, chọn unit, chiến thuật thích ứng, preset buff AA.\n\nv1.0.0\n• Giao diện mới theo thiết kế 9 mục.\n• Sửa bấm lung tung: không còn giả lập phím/chạm; chỉ bấm nút kết quả khi trận kết thúc.\n• Thư viện macro, tạm dừng, tốc độ, số lần lặp, đồng bộ wave, kiểm tra đặt unit.\n• Bỏ Anime Pixel Legends.", "v1.1.0\n• Map scan, banner capture, quest reading, themes, VIP, adaptive play.\n\nv1.0.0\n• New 9-section interface.\n• No more simulated keys/taps.\n• Macro library, pause, speed, repeat, wave sync, placement checks." },
}

local notice = { "" }
task.spawn(function()
	local ok, data = pcall(function() return app.Http:JSONDecode(game:HttpGet(app.BASE_URL .. "version.json")) end)
	if ok and type(data) == "table" and data.version then
		notice[1] = (data.version ~= app.VERSION and "🔔 " .. data.version .. " — " or "✅ ") .. tostring(data.notice or "")
	end
end)

app.builders.Lobby = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("lobby", "📖 Lobby", L("Trung tâm hướng dẫn  •  Game: ", "Documentation  •  Game: ") .. app.gameName)
	local news = text(p, "", 760, 28, 690, 24, 16, ui.C.gold, Enum.TextXAlignment.Right)
	ui.live("lobby", function() news.Text = notice[1] end)
	local left = ui.card(p, 266, 90, 340, 794)
	local search = ui.input(left, L("🔎 Tìm hướng dẫn", "🔎 Search docs"), 16, 16, 308, 48)
	local list = ui.list(left, 16, 76, 308, 704)
	local right = ui.card(p, 620, 90, 1042, 794)
	local title = text(right, "", 30, 20, 980, 40, 30, C.accent)
	local body = text(right, "", 30, 80, 980, 690, 21)
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.Font = Enum.Font.GothamMedium
	local function open(d)
		title.Text = L(d[1], d[2])
		body.Text = L(d[3], d[4])
	end
	local function render()
		ui.clear(list)
		local q = search.Text:lower()
		for _, d in ipairs(DOCS) do
			if q == "" or (L(d[1], d[2]) .. " " .. L(d[3], d[4])):lower():find(q, 1, true) then
				ui.button(list, L(d[1], d[2]), 0, 0, 296, 52, C.row).Activated:Connect(function() open(d) end)
			end
		end
	end
	ui.bind(search:GetPropertyChangedSignal("Text"), render)
	render()
	open(DOCS[1])
end
end)()

;(function()
app.builders.Gameplay = function()
	local ui, L, cfg, set = app.ui, app.L, app.cfg, app.set
	local C, text = ui.C, ui.text
	local p = ui.page("gameplay", "⚔️ Gameplay", L("Đồ họa, quản lý unit và điều khiển trận", "Graphics, units and match control"))

	local g = ui.card(p, 266, 90, 456, 590, "GRAPHICS")
	local boost = ui.action(g, "", 16, 62, 424, 52, app.toggleBoost, C.row)
	table.insert(ui.painters, function() boost.Text = "FPS Boost:  " .. (cfg.boost and L("BẬT", "ON") or L("TẮT", "OFF")) end)
	ui.painters[#ui.painters]()
	ui.toggle(g, 16, 124, 424, L("Tắt hiệu ứng hạt", "Remove particles"), "noEffects")
	ui.toggle(g, 16, 186, 424, L("Màn hình đen (treo máy)", "Black screen (AFK)"), "black")
	ui.toggle(g, 16, 248, 424, L("Giới hạn 15 FPS khi đen", "Cap 15 FPS when black"), "cap")
	ui.cycle(g, 16, 310, 424, "Graphics Quality", "gfx", { 0, 1, 3, 5, 8, 10 }, { "Auto", "1", "3", "5", "8", "10" })
	ui.toggle(g, 16, 372, 424, "Low Texture", "lowTexture")
	ui.toggle(g, 16, 434, 424, "Performance Mode (FPS Boost)", "boost")

	local overlay, units
	local function renderUnits()
		ui.clear(units)
		local list = app.smart.data.place
		for i, template in ipairs(list) do
			ui.button(units, (template.off and "⬜ " or "✅ ") .. app.unitLabel(template, i), 0, 0, 560, 50, C.row).Activated:Connect(function()
				template.off = not template.off or nil
				app.saveLearned()
				renderUnits()
			end)
			ui.button(units, "⬆ " .. L("Ưu tiên lên ", "Move up ") .. "#" .. i, 0, 0, 560, 34, C.dark).Activated:Connect(function()
				if i > 1 then
					list[i], list[i - 1] = list[i - 1], list[i]
					app.saveLearned()
					renderUnits()
				end
			end)
		end
		if #list == 0 then text(units, L("Chưa học unit nào (Auto Play > Học: Đặt unit).", "No units taught yet."), 0, 0, 560, 60, 18, C.secondary) end
	end

	local u = ui.card(p, 736, 90, 456, 590, "UNIT MANAGEMENT")
	ui.toggle(u, 16, 62, 424, "Auto Place Unit", "place", L("Dùng khi Smart Auto Play bật", "Used by Smart Auto Play"))
	ui.cycle(u, 16, 124, 424, L("Thứ tự đặt", "Placement order"), "placeOrder", { 1, 2 }, { L("Xen kẽ", "Alternate"), L("Hết loại 1 trước", "Type 1 first") })
	ui.toggle(u, 16, 186, 424, "Auto Upgrade", "upgrade")
	ui.cycle(u, 16, 248, 424, L("Ưu tiên nâng", "Upgrade priority"), "focus", { false, true }, { L("Chia đều", "Spread"), L("Dồn từng con", "Focus") })
	ui.toggle(u, 16, 310, 424, "Auto Sell", "autoSell", L("Cần học thao tác Bán ở Auto Play", "Teach Sell in Auto Play first"))
	ui.cycle(u, 16, 372, 424, L("Bán ở wave", "Sell at wave"), "sellWave", { 0, 10, 15, 20, 25, 30, 40, 50 })
	ui.cycle(u, 16, 434, 424, L("Số unit mỗi loại", "Units per type"), "maxUnits", { 1, 2, 3, 4, 5, 6, 8 })
	ui.cycle(u, 16, 496, 424, L("Khoảng cách đặt", "Spacing"), "spacing", { 3, 4, 5, 7, 10 })
	ui.action(u, "Unit Selection / Priority", 16, 550, 424, 34, function()
		overlay.Visible = true
		renderUnits()
	end)

	local m = ui.card(p, 1206, 90, 456, 590, "MATCH CONTROL")
	ui.toggle(m, 16, 62, 424, "Auto Retry", "replay")
	ui.toggle(m, 16, 124, 424, "Auto Next", "nextStage")
	ui.toggle(m, 16, 186, 424, L("Tự rời về sảnh", "Auto leave to lobby"), "lobby")
	ui.toggle(m, 16, 248, 424, "Auto Start", "start")
	ui.toggle(m, 16, 310, 424, "Auto Skip Wave", "skip")
	ui.toggle(m, 16, 372, 424, L("Tự nhận thưởng", "Auto claim"), "claim")
	ui.toggle(m, 16, 434, 424, L("Ẩn bảng quà", "Hide reward popups"), "hideRewards")
	ui.toggle(m, 16, 496, 424, L("Cho phép chạm giả lập", "Allow virtual tap"), "virtual", L("Chỉ bật khi executor thiếu getconnections", "Only if the executor lacks getconnections"))

	local presets = ui.card(p, 266, 694, 1396, 190, "CONFIGURATION PRESETS")
	for i, item in ipairs({
		{ "⚡ Performance", function() app.enableBoost() set("noEffects", true) end },
		{ "⚖️ Balanced", function() if cfg.boost then app.toggleBoost() end set("noEffects", true) set("black", false) end },
		{ "💎 Quality", function() if cfg.boost then app.toggleBoost() end set("noEffects", false) set("black", false) end },
	}) do
		ui.action(presets, item[1], 16 + (i - 1) * 458, 66, 446, 60, item[2])
	end
	overlay = ui.card(p, 640, 180, 600, 560, "UNIT SELECTION")
	overlay.ZIndex = 20
	overlay.Visible = false
	units = ui.list(overlay, 16, 60, 572, 430)
	ui.action(overlay, L("Đóng", "Close"), 16, 500, 568, 46, function() overlay.Visible = false end)
	text(presets, L("FPS Boost đã bật rồi tắt thì cần vào lại game để khôi phục đồ họa.", "Rejoin to restore graphics after disabling FPS Boost."), 16, 138, 1360, 30, 16, C.secondary)
end
end)()

;(function()
local cfg = app.cfg
local auto = { state = "idle", since = os.clock(), runtime = 0, fails = 0, actions = {}, wave = nil, waveAt = os.clock(), busy = false, holdUntil = 0 }
app.auto = auto

local function enter(state)
	if auto.state == state then return end
	app.log("INFO", "state " .. auto.state .. " -> " .. state)
	auto.state, auto.since = state, os.clock()
end

function auto.allow(cost)
	local now = os.clock()
	for i = #auto.actions, 1, -1 do
		if now - auto.actions[i] > 60 then table.remove(auto.actions, i) end
	end
	if #auto.actions + (cost or 1) > cfg.actionLimit then return false end
	for _ = 1, cost or 1 do table.insert(auto.actions, now) end
	return true
end

function auto.start(mode)
	if cfg.paused then return auto.resume() end
	mode = mode or (cfg.autoMode == 1 and "smart" or "macro")
	if mode == "smart" and #app.smart.data.place == 0 then
		app.notify(app.L("Hãy dạy thao tác đặt unit trước", "Teach unit placement first"), "warn")
		return false
	end
	if mode == "macro" and not (app.current() and #app.current().steps > 0) then
		app.notify(app.L("Chưa có macro đã ghi", "No recorded macro"), "warn")
		return false
	end
	auto.fails, auto.runtime = 0, 0
	app.resetSmart()
	app.set("smart", mode == "smart")
	app.set("play", mode == "macro")
	app.set("replay", true)
	app.set("start", true)
	enter("starting")
	if mode == "macro" then app.playCurrent() end
	return true
end
function auto.pause()
	if auto.state == "idle" then return false end
	app.set("paused", true)
	app.state.paused = true
	enter("paused")
	return true
end
function auto.resume()
	if not cfg.paused then return false end
	app.set("paused", false)
	app.state.paused = false
	enter("starting")
	return true
end
function auto.stop(reason)
	enter("stopping")
	app.set("smart", false)
	app.set("buff", false)
	app.set("play", false)
	app.set("paused", false)
	app.stopPlayback()
	if reason then app.log("WARN", "stop: " .. reason) end
	enter("idle")
	return true
end
function auto.restart()
	local mode = cfg.play and "macro" or "smart"
	auto.stop()
	return auto.start(mode)
end

local function active()
	return cfg.smart or cfg.play or cfg.buff
end

local function tick()
	if cfg.paused then
		enter("paused")
		return
	end
	if not active() then
		if auto.state ~= "idle" and auto.state ~= "error" then enter("idle") end
		return
	end
	if app.state.learn or app.state.recording or os.clock() < auto.holdUntil then return end
	auto.runtime += 0.8
	local wave = app.wave()
	if wave ~= auto.wave then
		auto.wave, auto.waveAt = wave, os.clock()
	end
	enter(wave and "match" or "lobby")
	if wave and os.clock() - auto.waveAt > cfg.stallMinutes * 60 then
		auto.waveAt = os.clock()
		app.log("WARN", app.L("Wave không đổi quá lâu, đặt lại bộ đếm", "Wave stalled, counters reset"))
		app.resetSmart()
	end
	if cfg.smart then app.smartStep() end
	if cfg.buff then app.buffStep() end
end

function auto.cycle()
	if auto.busy then return end
	auto.busy = true
	local ok, err = pcall(tick)
	auto.busy = false
	if ok then
		auto.fails = 0
		return
	end
	auto.fails += 1
	app.log("ERROR", "automation: " .. tostring(err))
	if auto.fails >= 8 then
		auto.stop("too many errors")
		enter("error")
		app.notify(app.L("Đã dừng tự động vì lỗi liên tục, xem Nhật ký", "Automation stopped after repeated errors"), "error")
	elseif auto.fails >= 3 then
		enter("recovering")
		app.resetSmart()
		auto.holdUntil = os.clock() + 5
	end
end

task.spawn(function()
	while task.wait(0.8) do
		auto.cycle()
	end
end)
end)()

;(function()
local cfg = app.cfg
local encode, decode, find = app.encode, app.decode, app.find
local FILE_AUTO = "qqhub_auto_" .. game.GameId .. ".json"
local T = app.load(FILE_AUTO) or {}
T.place = T.place or {}
T.buffs = T.buffs or {}
app.smart = { data = T, placed = 0, upgraded = 0, abilities = 0 }
local function keep() app.store(FILE_AUTO, T) end

local function encodeLearn(v, depth)
	if typeof(v) == "Instance" and v:IsA("Model") and v:IsDescendantOf(workspace) then
		local e = encode(v, 0)
		e.unit = true
		return e
	elseif typeof(v) == "table" and depth < 6 then
		local list = {}
		for k, x in pairs(v) do table.insert(list, { encode(k, 1), encodeLearn(x, depth + 1) }) end
		return { t = "t", l = list }
	end
	return encode(v, depth)
end
local function search(node, match)
	if type(node) ~= "table" then return end
	if match(node) then return node end
	if node.t == "t" then
		for _, pair in ipairs(node.l) do
			local found = search(pair[2], match)
			if found then return found end
		end
	end
end
local function find1(template, match)
	for i = 1, template.n do
		local found = search(template.a[i], match)
		if found then return found end
	end
end
local function isPosition(node)
	return (node.t == "cf" or node.t == "v") and math.abs(node.c[1]) + math.abs(node.c[2]) + math.abs(node.c[3]) > 5
end
local function isUnit(node)
	return node.t == "u" or node.unit == true
end

local function send(template, position, unit)
	local spot = position and find1(template, isPosition)
	local function build(node)
		if type(node) ~= "table" then return node end
		if node == spot then
			if node.t == "v" then return position end
			local original = CFrame.new(table.unpack(node.c))
			return original - original.Position + position
		end
		if unit and node.t == "u" then return unit.Name end
		if unit and node.unit then return unit end
		if node.t == "t" then
			local out = {}
			for _, pair in ipairs(node.l) do out[build(pair[1])] = build(pair[2]) end
			return out
		end
		return decode(node)
	end
	task.spawn(function()
		pcall(function()
			local remote = decode(template.r)
			local args = {}
			for i = 1, template.n do args[i] = build(template.a[i]) end
			if remote.ClassName == "RemoteFunction" then
				remote:InvokeServer(table.unpack(args, 1, template.n))
			else
				remote:FireServer(table.unpack(args, 1, template.n))
			end
		end)
	end)
end

local function units()
	local template = T.upgrade or T.sell or T.ability
	local node = template and find1(template, isUnit)
	if not node then return end
	local path = table.clone(node.p)
	if node.unit then table.remove(path) end
	local parent = find({ p = path })
	if not parent then return {} end
	local list = {}
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("Model") then table.insert(list, child) end
	end
	return list
end


local offsets = { { 0, 0 } }
for ring = 1, 6 do
	for x = -ring, ring do
		for z = -ring, ring do
			if math.max(math.abs(x), math.abs(z)) == ring then table.insert(offsets, { x, z }) end
		end
	end
end

local attempts, turn, upgradeTurn, abilityAt, buffAt, buffIndex = 0, 0, 0, 0, 0, 0
local abilityTurn, lastHp, alarm = 0, nil, 0
function app.resetSmart()
	attempts, turn, upgradeTurn, buffIndex = 0, 0, 0, 0
	app.smart.placed, app.smart.upgraded, app.smart.abilities = 0, 0, 0
end

function app.learnAction(kind, done)
	app.learn(function(remote, args)
		local template = { r = encode(remote, 0), n = args.n, a = {} }
		for i = 1, args.n do template.a[i] = encodeLearn(args[i], 0) end
		if kind == "place" then
			if not find1(template, isPosition) then return false end
			table.insert(T.place, template)
		else
			local unit = find1(template, isUnit)
			if not unit then return false end
			if kind == "buff" then
				table.insert(T.buffs, template)
			else
				T[kind] = template
			end
		end
		keep()
		if done then task.defer(done) end
		return true
	end)
end
local WIZARD = {
	{ "place", "Bước 1/3: đặt 1 unit", "Step 1/3: place one unit" },
	{ "upgrade", "Bước 2/3: nâng cấp unit đó", "Step 2/3: upgrade that unit" },
	{ "ability", "Bước 3/3: dùng 1 kỹ năng (bỏ qua nếu không có)", "Step 3/3: use one ability (optional)" },
}
function app.teachWizard(index)
	index = index or 1
	local step = WIZARD[index]
	if not step then
		app.notify(app.L("Đã dạy xong, bấm Start được rồi", "Teaching done, press Start"), "success")
		return
	end
	app.learnAction(step[1], function()
		task.delay(2, app.teachWizard, index + 1)
	end)
	if app.state.learn then app.notify(app.L(step[2], step[3]), "warn") end
end
function app.clearLearned()
	table.clear(T)
	T.place, T.buffs = {}, {}
	keep()
	app.resetSmart()
end

function app.saveLearned() keep() end
function app.unitLabel(template, i)
	local name
	for k = 1, template.n do
		if type(template.a[k]) == "string" then name = template.a[k] break end
	end
	return "#" .. i .. "  " .. (name or "Unit")
end

local function lostStreak()
	local matches = app.matches or {}
	return matches[1] and matches[2] and matches[1].r == "lose" and matches[2].r == "lose" and matches[1].s == matches[2].s and matches[1].s
end

local function abilities(list)
	if cfg.abilityMode == 2 then
		abilityTurn += 1
		send(T.ability, nil, list[(abilityTurn - 1) % #list + 1])
	elseif cfg.abilityMode == 3 then
		send(T.ability, nil, list[1])
	else
		for _, unit in ipairs(list) do send(T.ability, nil, unit) end
	end
	app.smart.abilities += 1
end

local function step()
	local list = units()
	local wave = app.wave()
	if cfg.autoSell and cfg.sellWave > 0 and T.sell and wave and wave >= cfg.sellWave then
		for _, unit in ipairs(list or {}) do send(T.sell, nil, unit) end
		return
	end
	turn += 1
	local enabled = {}
	for _, template in ipairs(T.place) do
		if not template.off then table.insert(enabled, template) end
	end
	local limit = cfg.maxUnits * #enabled
	local canPlace = cfg.place and #enabled > 0 and (not list or #list < limit)
	local canUpgrade = cfg.upgrade and T.upgrade and list and #list > 0

	local focus, preferPlace = cfg.focus, turn % 2 == 1
	local strategy = focus and "focus" or "spread"
	if cfg.adaptive then
		if lostStreak() == "spread" then focus = true elseif lostStreak() == "focus" then focus = false end
		strategy = focus and "focus" or "spread"
		if wave then preferPlace = wave < cfg.lateWave and turn % 4 ~= 0 or turn % 4 == 0 end
		local hp = app.read("hp")
		if hp and lastHp and hp < lastHp then
			alarm = os.clock() + 8
		end
		lastHp = hp or lastHp
		if os.clock() < alarm then
			preferPlace = true
			abilityAt = math.min(abilityAt, os.clock() - cfg.abilityEvery)
		end
		end
	local money = app.read("money")
	if money and money <= cfg.moneyReserve then canPlace, canUpgrade = false, false end
	app.strategy = strategy
	app.smart.phase = os.clock() < alarm and "defend" or (wave and wave >= cfg.lateWave) and "late" or "early"

	if (canPlace or canUpgrade) and not app.auto.allow(1) then
		app.smart.limited = true
	elseif canPlace and (preferPlace or not canUpgrade) then
		local slot = list and attempts or attempts % limit
		local index = cfg.placeOrder == 1 and slot % #enabled + 1 or (slot // cfg.maxUnits) % #enabled + 1
		local template = enabled[index]
		local origin = find1(template, isPosition).c
		local ring = cfg.placeOrder == 1 and slot // #enabled or slot
		local offset = offsets[ring % #offsets + 1]
		send(template, Vector3.new(origin[1] + offset[1] * cfg.spacing, origin[2], origin[3] + offset[2] * cfg.spacing))
		attempts += 1
		app.smart.placed += 1
	elseif canUpgrade then
		upgradeTurn += 1
		local index = focus and (upgradeTurn - 1) // 6 or upgradeTurn - 1
		send(T.upgrade, nil, list[index % #list + 1])
		app.smart.upgraded += 1
	end
	if cfg.ability and T.ability and list and #list > 0 and (cfg.abilityWave == 0 or (wave or 0) >= cfg.abilityWave) and os.clock() - abilityAt >= cfg.abilityEvery then
		abilityAt = os.clock()
		abilities(list)
	end
end

function app.presetBuff()
	local count = #T.buffs
	if count < 2 then
		app.notify(app.L("Hãy học ít nhất 2 unit buff (nên 4)", "Teach at least 2 buff units (4 is best)"))
		return
	end
	app.set("buffEvery", math.floor(60 / math.min(count, 5)))
	app.set("buff", true)
	app.notify(app.L("Preset AA: buff mỗi ", "AA preset: buff every ") .. app.cfg.buffEvery .. "s")
end
function app.buffLeft()
	return #T.buffs > 0 and math.max(0, math.ceil(app.cfg.buffEvery - (os.clock() - buffAt))) or nil
end

local function buffStep()
	if #T.buffs == 0 or os.clock() - buffAt < cfg.buffEvery then return end
	buffAt = os.clock()
	buffIndex = buffIndex % #T.buffs + 1
	local template = T.buffs[buffIndex]
	local node = find1(template, isUnit)
	local unit
	if node.x then
		local path = table.clone(node.p)
		if node.unit then table.remove(path) end
		local parent = find({ p = path })
		local target = Vector3.new(table.unpack(node.x))
		for _, child in ipairs(parent and parent:GetChildren() or {}) do
			local p = child:IsA("Model") and app.positionOf(child)
			if p and (Vector3.new(table.unpack(p)) - target).Magnitude < 4 then unit = child break end
		end
	end
	if unit then
		send(template, nil, unit)
		app.smart.abilities += 1
	end
end

app.smartStep = step
app.buffStep = buffStep
function app.setLearned(data)
	table.clear(T)
	for k, v in pairs(data) do T[k] = v end
	T.place, T.buffs = T.place or {}, T.buffs or {}
	keep()
	app.resetSmart()
end

local function winRate()
	local win, total = 0, #(app.matches or {})
	for _, match in ipairs(app.matches or {}) do
		if match.r == "win" then win += 1 end
	end
	local L = app.L
	if total == 0 then return L("Tỉ lệ thắng: chưa có dữ liệu", "Win rate: no data") end
	return L("Tỉ lệ thắng: ", "Win rate: ") .. math.floor(win / total * 100 + 0.5) .. "% (" .. win .. "/" .. total .. L(" trận)", " matches)")
end

local STATES = { idle = "Idle", starting = "Starting", lobby = "Lobby", match = "Match", paused = "Paused", stopping = "Stopping", recovering = "Recovering", error = "Error" }

app.builders.AutoPlay = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local auto = app.auto
	local p = ui.page("autoplay", "🤖 Auto Play", L("Automation Engine: một bộ điều khiển duy nhất, có giới hạn và tự phục hồi.", "One controller with limits and recovery."))
	local function block(x, y, w, h, title)
		local card = ui.card(p, x, y, w, h, title)
		local body = text(card, "", 18, 60, w - 36, h - 70, 17)
		body.TextYAlignment = Enum.TextYAlignment.Top
		return card, body
	end
	local _, status = block(266, 90, 456, 390, "AUTOMATION STATUS")
	local perf, monitor = block(266, 492, 456, 392, "PERFORMANCE MONITOR")
	ui.cycle(perf, 16, 270, 424, L("Giới hạn lệnh / phút", "Actions per minute"), "actionLimit", { 30, 60, 90, 150, 300 })
	ui.cycle(perf, 16, 330, 424, L("Cảnh báo kẹt wave (phút)", "Stall timeout (min)"), "stallMinutes", { 3, 5, 10, 20, 30 })
	monitor.Size = UDim2.fromOffset(420, 150)
	ui.action(perf, L("🧭 Dạy nhanh từng bước", "🧭 Guided teaching"), 16, 214, 424, 48, function() app.teachWizard() end)

	local control = ui.card(p, 736, 90, 456, 250, "AUTOMATION CONTROLLER")
	ui.cycle(control, 16, 62, 424, L("Chế độ", "Mode"), "autoMode", { 1, 2 }, { "Smart Auto Play", "Macro" })
	ui.action(control, "▶ Start", 16, 124, 138, 52, function()
		if auto.start() then app.notify(L("Đã bắt đầu", "Started"), "success") end
	end)
	ui.action(control, "⏸ Pause", 159, 124, 138, 52, function() if auto.pause() then app.notify(L("Tạm dừng", "Paused")) end end, C.row)
	ui.action(control, "⏯ Resume", 302, 124, 138, 52, function() if auto.resume() then app.notify(L("Tiếp tục", "Resumed"), "success") end end, C.row)
	ui.action(control, "⏹ Stop", 16, 184, 209, 52, function() auto.stop() app.notify(L("Đã dừng", "Stopped")) end, Color3.fromHex("B02A55"))
	ui.action(control, "↻ Restart", 231, 184, 209, 52, function() if auto.restart() then app.notify(L("Đã khởi động lại", "Restarted"), "success") end end, C.row)

	local unit = ui.card(p, 736, 352, 456, 532, "UNIT MANAGEMENT")
	local function learner(parent, x, y, w, kind, caption)
		return ui.action(parent, caption, x, y, w, 48, function() app.learnAction(kind) end, C.row)
	end
	learner(unit, 16, 60, 424, "place", L("📍 Dạy: Đặt unit", "📍 Teach: place"))
	learner(unit, 16, 116, 424, "upgrade", L("⬆️ Dạy: Nâng cấp", "⬆️ Teach: upgrade"))
	learner(unit, 16, 172, 424, "sell", L("💰 Dạy: Bán", "💰 Teach: sell"))
	ui.action(unit, "🎯 Unit Priority / Selection", 16, 228, 424, 48, function() app.show("gameplay") end, C.row)
	ui.cycle(unit, 16, 284, 424, L("Giữ lại tiền tối thiểu", "Money reserve"), "moneyReserve", { 0, 100, 500, 1000, 5000 })
	ui.action(unit, L("💵 Chọn ô tiền", "💵 Pick money"), 16, 344, 208, 48, function() app.pickLabel("money") end, C.row)
	ui.action(unit, L("❤️ Chọn ô máu", "❤️ Pick HP"), 232, 344, 208, 48, function() app.pickLabel("hp") end, C.row)
	ui.action(unit, L("🔢 Chọn ô wave", "🔢 Pick wave"), 16, 400, 208, 48, app.pickWave, C.row)
	ui.action(unit, L("🗑 Xóa đã dạy", "🗑 Clear taught"), 232, 400, 208, 48, app.clearLearned, C.row)
	ui.action(unit, "🧠 Strategy Manager", 16, 460, 424, 56, function() app.show("strategy") end)

	local a = ui.card(p, 1206, 90, 456, 450, "ABILITY / BUFF")
	ui.toggle(a, 16, 58, 208, "Ability", "ability")
	ui.toggle(a, 232, 58, 208, "Buff", "buff")
	learner(a, 16, 118, 208, "ability", L("✨ Dạy ability", "✨ Teach ability"))
	learner(a, 232, 118, 208, "buff", L("💥 Dạy buff", "💥 Teach buff"))
	ui.cycle(a, 16, 176, 424, L("Ability mỗi (giây)", "Ability every (s)"), "abilityEvery", { 1, 3, 5, 8, 12, 20, 30, 60 })
	ui.cycle(a, 16, 236, 424, L("Ability dùng cho", "Ability targets"), "abilityMode", { 1, 2, 3 }, { L("tất cả", "all"), L("luân phiên", "rotate"), L("unit đầu", "first") })
	ui.cycle(a, 16, 296, 424, L("Buff mỗi (giây)", "Buff every (s)"), "buffEvery", { 3, 5, 8, 10, 12, 15, 20, 30 })
	ui.action(a, L("⚔️ Preset Anime Adventures (hồi 60s)", "⚔️ Anime Adventures preset"), 16, 356, 424, 48, app.presetBuff, C.row)
	ui.toggle(a, 16, 410, 424, L("Chiến thuật thích ứng", "Adaptive strategy"), "adaptive")
	a.Size = UDim2.fromOffset(456, 474)

	local match = ui.card(p, 1206, 576, 456, 308, "MATCH MANAGEMENT")
	ui.toggle(match, 16, 56, 208, "Retry", "replay")
	ui.toggle(match, 232, 56, 208, "Next", "nextStage")
	ui.toggle(match, 16, 114, 208, "Start", "start")
	ui.toggle(match, 232, 114, 208, "Skip", "skip")
	ui.toggle(match, 16, 172, 208, L("Về sảnh", "Lobby"), "lobby")
	ui.toggle(match, 232, 172, 208, L("Nút riêng", "Custom"), "clicker")
	ui.action(match, L("➕ Chọn nút", "➕ Pick button"), 16, 236, 208, 48, app.pickButton, C.row)
	ui.action(match, L("🗂️ Phiên", "🗂️ Sessions"), 232, 236, 208, 48, function() app.show("sessions") end, C.row)

	ui.live("autoplay", function()
		local entry = app.lastJoin
		status.Text = table.concat({
			"Engine: " .. (STATES[auto.state] or auto.state),
			"Game: " .. app.gameName,
			"Map: " .. (entry and entry.name or "—"),
			"Wave: " .. tostring(app.wave() or "?"),
			"Session: " .. ("%02d:%02d"):format(math.floor(auto.runtime) // 60, math.floor(auto.runtime) % 60),
			"Strategy: " .. app.strategyName() .. (cfg.smart and app.smart.phase and (" · " .. app.smart.phase) or ""),
			"Error: " .. (app.lastError and app.lastError:sub(1, 70) or L("không", "none")),
			winRate(),
		}, "\n\n")
		local memory = "?"
		pcall(function() memory = math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb()) .. " MB" end)
		monitor.Text = table.concat({
			"Runtime: " .. math.floor((os.clock() - app.began) / 60) .. L(" phút", " min"),
			"FPS: " .. tostring(app.fps or "?") .. "     Memory: " .. memory,
			"Errors: " .. app.errorCount,
			L("Lệnh trong 60s: ", "Actions in 60s: ") .. #auto.actions .. "/" .. cfg.actionLimit,
			L("Đặt / Nâng / Ability: ", "Place / Upgrade / Ability: ") .. app.smart.placed .. " / " .. app.smart.upgraded .. " / " .. app.smart.abilities,
			L("Đã dạy: ", "Taught: ") .. #app.smart.data.place .. " place · " .. (app.smart.data.upgrade and "✔" or "✖") .. " upgrade · " .. #app.smart.data.buffs .. " buff",
		}, "\n")
	end)
end
end)()

;(function()
local cfg = app.cfg
local FILE = "qqhub_strategies_" .. game.GameId .. ".json"
local book = app.load(FILE) or { current = 0, list = {} }
app.strategies = book
local KEYS = { "place", "upgrade", "ability", "buff", "autoSell", "sellWave", "maxUnits", "spacing", "placeOrder", "focus", "abilityEvery", "buffEvery", "abilityMode", "abilityWave", "adaptive", "lateWave", "moneyReserve" }

local function copy(value)
	return app.Http:JSONDecode(app.Http:JSONEncode(value))
end
local function keep() return app.store(FILE, book) end
local function snapshot(name)
	local settings = {}
	for _, key in ipairs(KEYS) do settings[key] = cfg[key] end
	return { name = name, settings = settings, learned = copy(app.smart.data), saved = os.date("%d/%m/%Y %H:%M") }
end
function app.strategyName()
	local s = book.list[book.current]
	return s and s.name or app.L("chưa lưu", "unsaved")
end
function app.createStrategy(name)
	table.insert(book.list, snapshot(name ~= "" and name or ("Strategy " .. (#book.list + 1))))
	book.current = #book.list
	return keep()
end
function app.updateStrategy(i)
	if not book.list[i] then return false end
	book.list[i] = snapshot(book.list[i].name)
	return keep()
end
function app.applyStrategy(i)
	local s = book.list[i]
	if not s then return false end
	for _, key in ipairs(KEYS) do
		if type(s.settings[key]) == type(app.defaults[key]) then app.set(key, s.settings[key]) end
	end
	app.setLearned(copy(s.learned))
	book.current = i
	return keep()
end
function app.deleteStrategy(i)
	if not book.list[i] then return false end
	table.remove(book.list, i)
	book.current = 0
	return keep()
end
function app.importStrategy(raw)
	local ok, s = pcall(app.Http.JSONDecode, app.Http, raw)
	if not ok or type(s) ~= "table" or type(s.name) ~= "string" or type(s.settings) ~= "table" or type(s.learned) ~= "table" then return false end
	table.insert(book.list, s)
	return keep()
end

app.builders.Strategy = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("strategy", "🧠 Strategy Manager", L("Mỗi game có danh sách chiến thuật riêng: cấu hình + thao tác đã dạy.", "Strategies are per game: settings plus taught actions."))
	local selected = math.max(1, book.current)
	local left = ui.card(p, 266, 90, 760, 794, L("Chiến thuật", "Strategies"))
	local list = ui.list(left, 16, 62, 728, 712)
	local right = ui.card(p, 1040, 90, 622, 794, L("Quản lý", "Manage"))
	local name = ui.input(right, L("Tên chiến thuật", "Strategy name"), 16, 62, 590, 50)
	local json = ui.input(right, L("JSON để Import / kết quả Export", "JSON for import / export"), 16, 520, 590, 190)
	json.MultiLine, json.TextWrapped, json.TextSize = true, true, 13
	local function render()
		ui.clear(list)
		for i, s in ipairs(book.list) do
			local b = ui.button(list, ("  %s%s\n  %d %s · %s"):format(i == book.current and "✔ " or "", s.name, #(s.learned.place or {}), L("vị trí đặt", "placements"), s.saved or "—"), 0, 0, 716, 68, i == selected and C.primary or C.row)
			b.TextXAlignment = Enum.TextXAlignment.Left
			ui.on(b, function()
				selected = i
				render()
			end)
		end
		if #book.list == 0 then text(list, L("Chưa có. Cấu hình ở Auto Play rồi bấm Tạo.", "None yet. Set up Auto Play, then press Create."), 0, 0, 716, 60, 18, C.secondary, ui.CENTER) end
	end
	local function done(ok, message)
		app.notify(ok and message or L("Không thực hiện được", "Failed"), ok and "success" or "warn")
		render()
	end
	ui.action(right, L("➕ Tạo từ cấu hình hiện tại", "➕ Create from current"), 16, 124, 590, 52, function()
		local ok = app.createStrategy(name.Text)
		selected, name.Text = #book.list, ""
		done(ok, L("Đã tạo", "Created"))
	end)
	ui.action(right, L("✔ Áp dụng", "✔ Apply"), 16, 188, 590, 52, function() done(app.applyStrategy(selected), L("Đã áp dụng", "Applied")) end)
	ui.action(right, L("💾 Ghi đè bằng cấu hình hiện tại", "💾 Overwrite with current"), 16, 252, 590, 52, function() done(app.updateStrategy(selected), L("Đã lưu", "Saved")) end, C.row)
	ui.action(right, L("✏️ Đổi tên", "✏️ Rename"), 16, 316, 590, 52, function()
		local s = book.list[selected]
		if not s or name.Text == "" then return done(false) end
		s.name, name.Text = name.Text, ""
		done(keep(), L("Đã đổi tên", "Renamed"))
	end, C.row)
	ui.action(right, L("🗑 Xóa", "🗑 Delete"), 16, 380, 590, 52, function()
		local ok = app.deleteStrategy(selected)
		selected = 1
		done(ok, L("Đã xóa", "Deleted"))
	end, C.row)
	ui.action(right, "📤 Export", 16, 724, 290, 52, function()
		local s = book.list[selected]
		if not s then return done(false) end
		json.Text = app.Http:JSONEncode(s)
		pcall(setclipboard, json.Text)
		done(true, L("Đã xuất", "Exported"))
	end, C.row)
	ui.action(right, "📥 Import", 316, 724, 290, 52, function() done(app.importStrategy(json.Text), L("Đã nhập", "Imported")) end, C.row)
	render()
end
end)()

;(function()
local cfg = app.cfg
local FILE = "qqhub_game_" .. game.GameId .. ".json"
local KEYS = { "replay", "nextStage", "lobby", "skip", "gfx", "noEffects", "lowTexture", "delay", "waveSync", "speed", "retryFor", "stallMinutes", "actionLimit" }
function app.saveGameProfile()
	local data = { name = app.gameName, settings = {} }
	for _, key in ipairs(KEYS) do data.settings[key] = cfg[key] end
	return app.store(FILE, data)
end
function app.loadGameProfile()
	local data = app.load(FILE)
	if not data or type(data.settings) ~= "table" then return false end
	for _, key in ipairs(KEYS) do
		local value = data.settings[key]
		if type(value) == type(app.defaults[key]) then cfg[key] = value end
	end
	app.save()
	return true
end
app.loadGameProfile()
end)()

;(function()
local cfg = app.cfg
local FILE = "qqhub_profiles.json"
local DIR = "QQ-Hub/sessions"
local book = app.load(FILE) or { current = "", list = {} }
app.profiles = book
app.began = os.clock()

local function keep() return app.store(FILE, book) end
local function settings()
	local out = {}
	for key in pairs(app.defaults) do out[key] = cfg[key] end
	return out
end
function app.createProfile(name)
	table.insert(book.list, { name = name ~= "" and name or ("Profile " .. (#book.list + 1)), game = app.gameName, settings = settings(), strategy = app.strategyName(), saved = os.date("%d/%m/%Y %H:%M") })
	book.current = book.list[#book.list].name
	return keep()
end
function app.saveProfile(i)
	local p = book.list[i]
	if not p then return false end
	p.settings, p.strategy, p.saved = settings(), app.strategyName(), os.date("%d/%m/%Y %H:%M")
	book.current = p.name
	return keep()
end
function app.loadProfile(i)
	local p = book.list[i]
	if not p then return false end
	app.auto.stop()
	for key, value in pairs(p.settings) do
		if app.defaults[key] ~= nil and type(value) == type(app.defaults[key]) then cfg[key] = value end
	end
	for _, key in ipairs({ "smart", "buff", "play", "kaitun", "paused" }) do cfg[key] = false end
	app.save()
	for s, strategy in ipairs(app.strategies.list) do
		if strategy.name == p.strategy then app.applyStrategy(s) end
	end
	book.current = p.name
	return keep()
end

local SYNC = "qqhub_sync.json"
local sync = app.load(SYNC) or { url = "" }
local remote, syncing = {}, false
app.syncStatus = ""

function app.request()
	return request or http_request or (syn and syn.request) or (http and http.request)
end
function app.setSync(url)
	url = url:gsub("%s", ""):gsub("%.json$", ""):gsub("/+$", "")
	if url ~= "" and not (url:match("^https://[%w%-%.]+%.firebaseio%.com") or url:match("^https://[%w%-%.]+%.firebasedatabase%.app")) then return false end
	sync.url, remote, app.syncStatus = url, {}, ""
	app.store(SYNC, sync)
	return true
end
function app.syncUrl() return sync.url end
local function call(method, path, body)
	local send = app.request()
	if not send then return nil end
	local ok, response = pcall(send, { Url = sync.url .. path, Method = method, Headers = { ["Content-Type"] = "application/json" }, Body = body })
	if ok and response and response.StatusCode and response.StatusCode >= 200 and response.StatusCode < 300 then return response.Body or "" end
	return nil
end
local function clip(value, limit)
	if type(value) ~= "string" then return nil end
	return value:sub(1, limit)
end
function app.syncNow(own)
	if sync.url == "" or syncing then return end
	syncing = true
	local sent = own and call("PUT", "/sessions/" .. app.player.UserId .. ".json", app.Http:JSONEncode(own))
	local body = call("GET", "/sessions.json")
	local ok, data = pcall(app.Http.JSONDecode, app.Http, body or "")
	if ok and type(data) == "table" then
		local out = {}
		for key, s in pairs(data) do
			if type(s) == "table" and type(s.at) == "number" then
				out[#out + 1] = {
					id = tostring(key), user = clip(s.user, 40), game = clip(s.game, 60), profile = clip(s.profile, 40) or "", status = clip(s.status, 20),
					runtime = tonumber(s.runtime), wave = tonumber(s.wave), win = tonumber(s.win), lose = tonumber(s.lose), errors = tonumber(s.errors), error = clip(s.error, 80),
					at = s.at, online = os.time() - s.at < 40, remote = true,
				}
			end
		end
		remote = out
	end
	app.syncStatus = (sent and body) and "OK" or app.L("lỗi kết nối", "connection failed")
	syncing = false
end

local function heartbeat()
	if not isfolder("QQ-Hub") then makefolder("QQ-Hub") end
	if not isfolder(DIR) then makefolder(DIR) end
	local own = {
		user = app.player.Name, game = app.gameName, profile = book.current, strategy = app.strategyName(),
		status = app.auto.state, runtime = math.floor(os.clock() - app.began), wave = app.wave(),
		win = app.stats.win, lose = app.stats.lose, errors = app.errorCount, error = app.lastError, at = os.time(),
	}
	app.store(DIR .. "/" .. app.player.UserId .. ".json", own)
	return own
end
function app.sessionList()
	local out = {}
	local ok, files = pcall(listfiles, DIR)
	if ok then
		for _, file in ipairs(files) do
			local data = app.load(file)
			if data and data.at then
				data.file, data.online = file, os.time() - data.at < 30
				table.insert(out, data)
			end
		end
	end
	local seen = {}
	for _, item in ipairs(out) do seen[tostring(item.user)] = true end
	for _, item in ipairs(remote) do
		if not seen[tostring(item.user)] then table.insert(out, item) end
	end
	table.sort(out, function(a, b) return tostring(a.user) < tostring(b.user) end)
	return out
end
task.spawn(function()
	while task.wait(5) do
		local ok, own = pcall(heartbeat)
		app.safe("sync", app.syncNow, ok and own or nil)
	end
end)

app.builders.Sessions = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("sessions", L("🗂️ Phiên & Profile", "🗂️ Sessions & Profiles"), L("Hiện các phiên QQ Hub trên máy này; thêm Firebase của bạn để thấy máy khác. Không tự đăng nhập tài khoản.", "Sessions on this device; add your Firebase for other devices. No login automation."))
	local selected = 1
	local left = ui.card(p, 266, 90, 620, 794, "PROFILES")
	local name = ui.input(left, L("Tên profile", "Profile name"), 16, 62, 588, 48)
	local list = ui.list(left, 16, 122, 588, 370)
	local json = ui.input(left, L("JSON Import / Export", "Import / export JSON"), 16, 630, 588, 90)
	json.MultiLine, json.TextWrapped, json.TextSize = true, true, 12
	local function render()
		ui.clear(list)
		for i, item in ipairs(book.list) do
			local b = ui.button(list, ("  %s%s\n  %s · %s · %s"):format(item.name == book.current and "✔ " or "", item.name, item.game or "?", item.strategy or "—", item.saved or ""), 0, 0, 576, 64, i == selected and C.primary or C.row)
			b.TextXAlignment, b.TextSize = Enum.TextXAlignment.Left, 16
			ui.on(b, function()
				selected = i
				render()
			end)
		end
		if #book.list == 0 then text(list, L("Chưa có profile.", "No profiles."), 0, 0, 576, 50, 18, C.secondary, ui.CENTER) end
	end
	local function done(ok, message)
		app.notify(ok and message or L("Không thực hiện được", "Failed"), ok and "success" or "warn")
		render()
	end
	ui.action(left, "➕ Create", 16, 502, 190, 52, function()
		local ok = app.createProfile(name.Text)
		selected, name.Text = #book.list, ""
		done(ok, L("Đã tạo", "Created"))
	end)
	ui.action(left, "💾 Save", 215, 502, 190, 52, function() done(app.saveProfile(selected), L("Đã lưu", "Saved")) end)
	ui.action(left, "📂 Load", 414, 502, 190, 52, function()
		local ok = app.loadProfile(selected)
		if ok then app.buildUI("sessions") end
		done(ok, L("Đã tải", "Loaded"))
	end)
	ui.action(left, "✏️ Rename", 16, 566, 290, 52, function()
		local item = book.list[selected]
		if not item or name.Text == "" then return done(false) end
		if book.current == item.name then book.current = name.Text end
		item.name, name.Text = name.Text, ""
		done(keep(), L("Đã đổi tên", "Renamed"))
	end, C.row)
	ui.action(left, "🗑 Delete", 314, 566, 290, 52, function()
		if not book.list[selected] then return done(false) end
		table.remove(book.list, selected)
		selected = 1
		done(keep(), L("Đã xóa", "Deleted"))
	end, C.row)
	ui.action(left, "📤 Export", 16, 732, 290, 46, function()
		if not book.list[selected] then return done(false) end
		json.Text = app.Http:JSONEncode(book.list[selected])
		pcall(setclipboard, json.Text)
		done(true, L("Đã xuất", "Exported"))
	end, C.row)
	ui.action(left, "📥 Import", 314, 732, 290, 46, function()
		local ok, data = pcall(app.Http.JSONDecode, app.Http, json.Text)
		if not ok or type(data) ~= "table" or type(data.name) ~= "string" or type(data.settings) ~= "table" then return done(false) end
		table.insert(book.list, data)
		done(keep(), L("Đã nhập", "Imported"))
	end, C.row)

	local summary = ui.card(p, 900, 90, 762, 110)
	local total = text(summary, "", 20, 0, 720, 110, 22, C.accent, ui.CENTER)
	local right = ui.card(p, 900, 214, 762, 670, "SESSION LIST")
	local sessions = ui.list(right, 16, 62, 730, 478)
	local url = ui.input(right, L("Link Firebase Realtime Database (để trống = tắt)", "Firebase Realtime Database URL (empty = off)"), 16, 550, 570, 48)
	url.Text, url.TextSize = app.syncUrl(), 14
	ui.action(right, L("🔗 Lưu link", "🔗 Save URL"), 598, 550, 148, 48, function()
		done(app.setSync(url.Text), L("Đã lưu link đồng bộ", "Sync URL saved"))
	end)
	ui.live("sessions", function()
		pcall(heartbeat)
		local all = app.sessionList()
		ui.clear(sessions)
		local online, wins, errors = 0, 0, 0
		for _, s in ipairs(all) do
			if s.online then online += 1 end
			wins += s.win or 0
			errors += s.errors or 0
			local row = ui.box(sessions, 0, 0, 718, 92, C.row, 12, 3)
			text(row, (s.online and "🟢 " or "⚪ ") .. tostring(s.user) .. "  •  " .. tostring(s.profile ~= "" and s.profile or "—"), 14, 6, 690, 26, 18)
			text(row, tostring(s.game) .. "  •  " .. tostring(s.status) .. "  •  wave " .. tostring(s.wave or "?") .. "  •  " .. math.floor((s.runtime or 0) / 60) .. L(" phút", " min"), 14, 34, 690, 24, 15, C.secondary)
			text(row, "W/L " .. (s.win or 0) .. "/" .. (s.lose or 0) .. "  •  " .. L("lỗi: ", "errors: ") .. (s.errors or 0) .. (s.remote and L("  •  máy khác", "  •  other device") or "") .. (s.error and ("  " .. s.error:sub(1, 60)) or ""), 14, 60, 690, 24, 14, (s.errors or 0) > 0 and C.red or C.accent)
		end
		if #all == 0 then text(sessions, L("Executor không đọc được thư mục phiên hoặc chưa có dữ liệu.", "No session data (listfiles unavailable?)."), 0, 0, 718, 60, 17, C.secondary, ui.CENTER) end
		total.Text = L("Phiên online: ", "Online: ") .. online .. "/" .. #all .. "     " .. L("Thắng: ", "Wins: ") .. wins .. "     " .. L("Lỗi: ", "Errors: ") .. errors .. (app.syncStatus ~= "" and ("     Sync: " .. app.syncStatus) or "")
	end)
	ui.action(right, L("🧹 Xóa phiên offline", "🧹 Remove offline"), 16, 610, 360, 46, function()
		for _, s in ipairs(app.sessionList()) do
			if not s.online and s.file then pcall(delfile, s.file) end
		end
		app.notify(L("Đã dọn", "Cleaned"), "success")
	end, C.row)
	ui.action(right, L("💾 Lưu cho game này", "💾 Save for this game"), 386, 610, 360, 46, function()
		done(app.saveGameProfile(), L("Đã lưu cho game này", "Saved for this game"))
	end, C.row)
	render()
end
end)()

;(function()
local TASKS = "qqhub_tasks.json"
local PROFILE = "qqhub_config_profile.json"
local tasks = app.load(TASKS) or {}
local QUEST = "qqhub_quest_" .. game.GameId .. ".json"
local quest = app.load(QUEST) or { steps = {} }
local questAt = 0
task.spawn(function()
	while task.wait(5) do
		local cfg = app.cfg
		if cfg.autoQuest and #quest.steps > 0 and not app.state.playing and not app.state.recording and not app.wave() and os.clock() - questAt >= cfg.questEvery * 60 then
			questAt = os.clock()
			app.playSteps(quest.steps, { speed = 1, owner = "quest" })
		end
	end
end)
function app.runQuest()
	return app.playSteps(quest.steps, { speed = 1, owner = "quest" })
end
function app.questProgress()
	local texts = quest.path and app.readWindow(quest.path)
	if texts then
		local rows = {}
		for i, value in ipairs(texts) do
			local have, need = value:match("(%d+)%s*/%s*(%d+)")
			if need then
				local label = value:match("%a%a%a") and value or (texts[i - 1] or "Quest") .. "  " .. value
				table.insert(rows, (tonumber(have) >= tonumber(need) and "✅ " or "⏳ ") .. label)
			end
		end
		if #rows > 0 then quest.rows = rows end
	end
	return quest.rows or {}
end
local began = os.clock()
local espFolder
local frames, lastAt, fps = 0, os.clock(), 0

local function applyProfile(data)
	if type(data) ~= "table" then return false end
	for key, value in pairs(data) do
		if app.defaults[key] ~= nil and type(value) == type(app.defaults[key]) then app.cfg[key] = value end
	end
	app.save()
	app.buildUI("mis")
	return true
end

function app.updateEsp()
	if espFolder then espFolder:ClearAllChildren() end
	if not app.cfg.esp or not app.gui then return end
	if not espFolder or espFolder.Parent ~= app.gui then espFolder = app.ui.make("Folder", {}, app.gui) end
	for _, p in ipairs(app.Players:GetPlayers()) do
		local root = p ~= app.player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local tag = app.ui.make("BillboardGui", { Adornee = root, Size = UDim2.fromOffset(160, 20), StudsOffset = Vector3.new(0, 4, 0), AlwaysOnTop = true }, espFolder)
			app.ui.make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = p.Team and p.TeamColor.Color or Color3.fromRGB(255, 90, 90), TextStrokeTransparency = 0.3, Text = p.DisplayName }, tag)
		end
	end
end

app.builders.Mis = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("mis", "⚙️ Mis", L("Config, nhiệm vụ và tiện ích", "Config, tasks and utilities"))

	local c = ui.card(p, 266, 90, 456, 794, "CONFIG")
	ui.action(c, L("💾 Lưu cấu hình", "💾 Save config"), 16, 62, 424, 52, function()
		app.notify(app.store(PROFILE, cfg) and L("Đã lưu", "Saved") or L("Không ghi được file", "Cannot write"))
	end)
	ui.action(c, "📂 Load Config", 16, 124, 424, 52, function()
		if not applyProfile(app.load(PROFILE)) then app.notify(L("Chưa có config", "No saved config")) end
	end, C.row)
	ui.action(c, "🗑 Delete Config", 16, 186, 424, 52, function()
		app.notify(pcall(delfile, PROFILE) and L("Đã xóa", "Deleted") or L("Không xóa được", "Cannot delete"))
	end, C.row)
	local box = ui.input(c, L("Dán config vào đây để Import", "Paste config here"), 16, 260, 424, 180)
	box.TextSize = 13
	box.TextWrapped = true
	box.MultiLine = true
	ui.action(c, "📥 Import", 16, 452, 206, 52, function()
		local ok, data = pcall(app.Http.JSONDecode, app.Http, box.Text)
		if not (ok and applyProfile(data)) then app.notify(L("Config không hợp lệ", "Invalid config")) end
	end, C.row)
	ui.action(c, "📤 Export", 234, 452, 206, 52, function()
		box.Text = app.Http:JSONEncode(cfg)
		pcall(setclipboard, box.Text)
		app.notify(L("Đã xuất config", "Exported"))
	end, C.row)

	local t = ui.card(p, 736, 90, 456, 794, "TASK")
	local input = ui.input(t, L("Nhiệm vụ mới", "New task"), 16, 62, 320, 48)
	local stats = text(t, "", 16, 744, 424, 30, 18, C.accent, ui.CENTER)
	local list = ui.list(t, 16, 122, 424, 250)
	local function render()
		ui.clear(list)
		local done = 0
		for _, item in ipairs(tasks) do
			if item.done then done += 1 end
			ui.button(list, (item.done and "✅ " or "⬜ ") .. item.name, 0, 0, 412, 50, C.row).Activated:Connect(function()
				item.done = not item.done
				app.store(TASKS, tasks)
				render()
			end)
		end
		stats.Text = L("Hoàn thành ", "Done ") .. done .. " / " .. #tasks
	end
	ui.action(t, "➕", 346, 62, 94, 48, function()
		if input.Text == "" then return end
		table.insert(tasks, { name = input.Text, done = false })
		input.Text = ""
		app.store(TASKS, tasks)
		render()
	end)
	ui.action(t, L("Xóa mục đã xong", "Clear finished"), 16, 690, 424, 46, function()
		for i = #tasks, 1, -1 do
			if tasks[i].done then table.remove(tasks, i) end
		end
		app.store(TASKS, tasks)
		render()
	end, C.row)
	render()

	ui.action(t, L("📸 Đọc nhiệm vụ game", "📸 Read game quests"), 16, 384, 206, 50, function()
		app.pickWindow(function(_, _, path)
			quest.path, quest.rows = path, nil
			app.store(QUEST, quest)
		end)
	end, C.row)
	ui.action(t, L("⏺ Dạy nhận quest", "⏺ Teach claim"), 234, 384, 206, 50, function()
		if app.state.recording then
			quest.steps = app.stopRecording()
			app.store(QUEST, quest)
			app.notify(L("Đã lưu thao tác quest: ", "Quest actions saved: ") .. #quest.steps)
		elseif app.startRecording() then
			app.setShown(false)
			app.notify(L("Nhận quest xong, mở hub bấm lại nút này", "Claim, then press this button again"))
		end
	end, C.row)
	ui.toggle(t, 16, 442, 206, "Auto Quest", "autoQuest")
	ui.cycle(t, 234, 442, 206, L("Phút", "Min"), "questEvery", { 2, 5, 10, 30 })
	local progress = text(t, "", 20, 504, 420, 176, 16, C.white)
	progress.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("mis", function()
		local rows = app.questProgress()
		progress.Text = #rows > 0 and table.concat(rows, "\n", 1, math.min(#rows, 8)) or L("Chưa đọc được tiến trình quest.", "No quest progress read yet.")
	end)

	local u = ui.card(p, 1206, 90, 456, 794, "UTILITY")
	local info = text(u, "", 20, 62, 420, 330, 18)
	info.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("mis", function()
		local s = math.floor(os.clock() - began)
		info.Text = table.concat({
			"FPS Monitor: " .. fps,
			"Ping: " .. math.floor(app.player:GetNetworkPing() * 1000) .. " ms",
			"Session: " .. ("%02d:%02d:%02d"):format(s // 3600, s % 3600 // 60, s % 60),
			L("Người chơi: ", "Players: ") .. #app.Players:GetPlayers(),
			"PlaceId: " .. game.PlaceId,
			"GameId: " .. game.GameId,
			"QQ Hub " .. app.VERSION,
			L("Ảnh: ", "Images: ") .. (app.imageError and (L("lỗi ", "error ") .. app.imageError) or "OK"),
		}, "\n\n")
	end)
	ui.toggle(u, 16, 412, 424, L("ESP tên người chơi", "Player name ESP"), "esp")
	ui.toggle(u, 16, 474, 424, "Anti AFK", "afk")
	ui.toggle(u, 16, 536, 424, L("Tự vào lại khi bị kick", "Rejoin when kicked"), "rejoin")
	ui.toggle(u, 16, 598, 424, L("Tự chạy khi đổi server", "Run after teleport"), "auto")
	ui.action(u, L("🔍 Quét nút trên màn hình", "🔍 Scan buttons"), 16, 660, 424, 52, function()
		app.setShown(false)
		task.delay(1, function()
			app.scanButtons()
			app.setShown(true)
		end)
	end, C.row)
end

app.RunService.Heartbeat:Connect(function()
	frames += 1
	local now = os.clock()
	if now - lastAt >= 1 then
		fps, frames, lastAt = math.floor(frames / (now - lastAt) + 0.5), 0, now
		app.fps = fps
	end
end)
end)()

;(function()
app.builders.Macro = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local lib, state = app.library, app.state
	local p = ui.page("macro", "🎬 Macro Manager", L("Bấm Ghi ngay đầu trận. Lệnh chạy đúng thứ tự, đặt unit được kiểm tra và thử lại.", "Record from match start. Steps run in order; placements are verified."))

	local left = ui.card(p, 266, 90, 560, 794, "MACRO LIBRARY")
	local search = ui.input(left, L("🔎 Tìm macro", "🔎 Search"), 16, 62, 528, 46)
	local list = ui.list(left, 16, 120, 528, 532)
	local name = ui.input(left, L("Tên macro", "Macro name"), 16, 666, 528, 46)
	local confirm = false
	local function busy()
		if state.recording then app.notify(L("Đang ghi, hãy dừng trước", "Stop recording first")) return true end
		return false
	end
	local function render()
		ui.clear(list)
		for i, m in ipairs(lib.list) do
			if m.name:lower():find(search.Text:lower(), 1, true) then
				local last = m.steps[#m.steps]
				local seconds = last and math.floor(last.d) or 0
				local b = ui.button(list, ("  %s\n  %d %s · %d:%02d · %s"):format(m.name, #m.steps, L("thao tác", "steps"), seconds // 60, seconds % 60, m.created ~= "" and m.created or "—"), 0, 0, 516, 68, i == lib.current and C.primary or C.row)
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.TextSize = 17
				b.Activated:Connect(function()
					if busy() then return end
					app.stopPlayback()
					lib.current = i
					app.saveLibrary()
					render()
				end)
			end
		end
	end
	ui.action(left, L("➕ Tạo mới", "➕ New"), 16, 726, 170, 50, function()
		if busy() then return end
		app.newMacro(name.Text)
		name.Text = ""
		render()
	end)
	ui.action(left, L("✏️ Đổi tên", "✏️ Rename"), 195, 726, 170, 50, function()
		local m = app.current()
		if m and name.Text ~= "" then
			m.name = name.Text
			name.Text = ""
			app.saveLibrary()
			render()
		end
	end, C.row)
	local remove
	remove = ui.action(left, L("🗑 Xóa", "🗑 Delete"), 374, 726, 170, 50, function()
		if busy() or not app.current() then return end
		if not confirm then
			confirm = true
			remove.Text = L("Bấm lần nữa", "Tap again")
			task.delay(3, function()
				confirm = false
				remove.Text = L("🗑 Xóa", "🗑 Delete")
			end)
			return
		end
		confirm = false
		remove.Text = L("🗑 Xóa", "🗑 Delete")
		app.stopPlayback()
		table.remove(lib.list, lib.current)
		lib.current = math.max(1, lib.current - 1)
		app.saveLibrary()
		render()
	end, C.row)

	local rec = ui.card(p, 840, 90, 822, 250, "RECORD")
	ui.action(rec, L("⏺ Ghi", "⏺ Record"), 16, 64, 190, 70, function()
		if state.recording then return end
		if not app.current() then app.newMacro(name.Text) end
		local m = app.current()
		if #m.steps > 0 then app.newMacro(m.name .. " (2)") end
		if app.startRecording() then
			render()
			app.setShown(false)
			app.notify(L("Đang ghi. Bấm 👑 để mở lại hub", "Recording. Tap 👑 to reopen"))
		end
	end, Color3.fromHex("B02A55"))
	ui.action(rec, L("⏸ Tạm dừng / Tiếp", "⏸ Pause / Resume"), 215, 64, 290, 70, app.pauseRecording, C.row)
	ui.action(rec, L("⏹ Dừng và lưu", "⏹ Stop and save"), 514, 64, 292, 70, function()
		if not state.recording then return end
		local steps = app.stopRecording()
		local m = app.current()
		m.steps = steps
		app.notify(app.saveLibrary() and (L("Đã lưu ", "Saved ") .. #steps .. L(" thao tác", " steps")) or L("Không lưu được file", "Save failed"))
		render()
	end)
	local live = text(rec, "", 20, 146, 786, 92, 18, C.accent)
	live.TextYAlignment = Enum.TextYAlignment.Top

	local play = ui.card(p, 840, 354, 822, 370, "PLAYBACK")
	ui.action(play, L("⏸ Tạm dừng", "⏸ Pause"), 544, 64, 262, 70, function()
		if state.playing then state.paused = not state.paused end
	end, C.row)
	ui.action(play, L("▶ Phát Macro", "▶ Play"), 16, 64, 256, 70, function()
		if app.playCurrent() then app.setShown(false) end
	end)
	ui.action(play, L("⏹ Dừng phát", "⏹ Stop"), 280, 64, 256, 70, function()
		app.set("play", false)
		app.stopPlayback()
	end, C.row)
	ui.toggle(play, 16, 146, 390, "Loop Macro", "loop")
	ui.toggle(play, 416, 146, 390, L("Tự phát mỗi trận", "Auto play each match"), "play")
	ui.cycle(play, 16, 208, 390, L("Tốc độ", "Speed"), "speed", { 0.5, 0.75, 1, 1.25, 1.5, 2 })
	ui.cycle(play, 416, 208, 390, L("Số lần lặp", "Repeat count"), "repeats", { 1, 2, 3, 5, 10, 25 })
	ui.toggle(play, 16, 270, 390, L("Đồng bộ theo wave", "Sync to wave"), "waveSync")
	ui.cycle(play, 416, 270, 390, L("Thử lại tối đa (giây)", "Retry up to (s)"), "retryFor", { 0, 20, 60, 180, 600 })

	local more = ui.card(p, 840, 738, 822, 146)
	ui.cycle(more, 16, 16, 390, L("Trễ trước tự phát", "Start delay"), "delay", { 3, 5, 8, 15, 30 })
	ui.cycle(more, 416, 16, 390, L("Nghỉ giữa vòng", "Gap between loops"), "gap", { 5, 10, 15, 30, 60, 120 })
	ui.action(more, L("↩ Xóa thao tác cuối", "↩ Remove last step"), 16, 80, 390, 50, function()
		local m = app.current()
		if m and not state.recording and #m.steps > 0 then
			table.remove(m.steps)
			app.saveLibrary()
			render()
		end
	end, C.row)
	ui.action(more, L("🔢 Chọn ô số wave", "🔢 Pick wave label"), 416, 80, 390, 50, app.pickWave, C.row)

	ui.bind(search:GetPropertyChangedSignal("Text"), render)
	ui.live("macro", function()
		local m = app.current()
		live.Text = (state.hooked and L("Hook: sẵn sàng", "Hook: ready") or L("Hook: executor không hỗ trợ ghi", "Hook: unsupported executor"))
			.. "  •  " .. L("Đang chọn: ", "Selected: ") .. (m and m.name or "—")
			.. "\n" .. (state.recording and (L("Đã ghi: ", "Captured: ") .. state.total) or state.playing and (L("Bước ", "Step ") .. state.step .. "/" .. state.total .. L("  •  lỗi: ", "  •  failed: ") .. state.failed) or L("Trạng thái: chờ", "Idle"))
			.. "  •  Wave: " .. tostring(app.wave() or "?")
	end)
	ui.live("macro", (function()
		local seen = 0
		return function()
			local m = app.current()
			local n = m and #m.steps or 0
			if n ~= seen then
				seen = n
				render()
			end
		end
	end)())
	render()
end
end)()

;(function()
local FILE = "qqhub_summon_" .. game.GameId .. ".json"
local data = app.load(FILE) or { list = {}, history = {} }
local run = 0
data.tally = data.tally or {}
app.onReward = function(texts)
	for _, value in ipairs(texts) do
		local name = value:match("^%s*(.-)%s*$")
		if #name >= 3 and #name <= 32 and not name:match("^[%d%p%s]+$") then
			data.tally[name] = (data.tally[name] or 0) + 1
		end
	end
end

local running = false
function app.runSummon(total, step, index, progress)
	local banner = data.list[index or 1]
	if not banner or #banner.steps == 0 then return false end
	if running then return true end
	running = true
	run += 1
	local mine, done, cfg = run, 0, app.cfg
	task.spawn(function()
		while mine == run and done < total do
			if not app.playSteps(banner.steps, { speed = 1, owner = "summon" }) then break end
			repeat
				task.wait(0.2)
				if cfg.skipSummon then app.skipScene() end
			until not app.state.playing or mine ~= run
			if mine ~= run then break end
			done += 1
			for _ = 1, 5 do
				task.wait(0.2)
				if cfg.skipSummon then app.skipScene() end
			end
			if not cfg.hideRewards then app.onReward(app.readRewards()) end
			if progress then pcall(progress, done, total) end
			if step then pcall(step) end
			task.wait(cfg.summonDelay)
		end
		table.insert(data.history, 1, os.date("%d/%m %H:%M") .. "  " .. banner.name .. "  × " .. done)
		data.history[31] = nil
		app.store(FILE, data)
		running = false
	end)
	return true
end

app.builders.Summon = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("summon", "⭐ Summon Manager", L("Dạy 1 lượt quay, rồi chụp cửa sổ banner để xem ảnh, unit và tỉ lệ.", "Teach one summon, then capture the banner window for art, units and rates."))
	local selected = 1
	local left = ui.card(p, 266, 90, 620, 794, L("Banner đã học", "Taught banners"))
	local list = ui.list(left, 16, 60, 588, 190)
	local name = ui.input(left, L("Tên banner", "Banner name"), 16, 722, 0, 0)
	local art = ui.make("ImageLabel", { Position = UDim2.fromOffset(16, 262), Size = UDim2.fromOffset(588, 190), BackgroundColor3 = C.dark, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit, Image = "", ZIndex = 3 }, left)
	local thumbs = ui.make("Frame", { Position = UDim2.fromOffset(16, 460), Size = UDim2.fromOffset(588, 68), BackgroundTransparency = 1, ZIndex = 3 }, left)
	local detail = ui.list(left, 16, 536, 588, 126)
	local function render()
		ui.clear(list)
		ui.clear(thumbs)
		ui.clear(detail)
		local info = data.list[selected] and data.list[selected].info
		art.Image = info and info.images[1] or ""
		if info then
			for i = 2, math.min(#info.images, 9) do
				ui.make("ImageLabel", { Position = UDim2.fromOffset((i - 2) * 73, 0), Size = UDim2.fromOffset(68, 68), BackgroundColor3 = C.row, BorderSizePixel = 0, Image = info.images[i], ZIndex = 4 }, thumbs)
			end
			text(detail, table.concat(info.texts, "  •  "), 0, 0, 576, math.max(100, #info.texts * 12), 15, C.white).TextYAlignment = Enum.TextYAlignment.Top
		else
			text(detail, L("Chụp cửa sổ banner để xem ảnh, unit, tỉ lệ, số lượt.", "Capture the banner window to see art, units, rates and pity."), 0, 0, 576, 60, 15, C.secondary)
		end
		for i, banner in ipairs(data.list) do
			ui.button(list, banner.name .. "  •  " .. #banner.steps .. L(" lệnh", " calls"), 0, 0, 576, 56, i == selected and C.primary or C.row).Activated:Connect(function()
				selected = i
				render()
			end)
		end
	end
	name.Position, name.Size = UDim2.fromOffset(16, 728), UDim2.fromOffset(180, 50)
	ui.action(left, L("⏺ Dạy quay", "⏺ Teach"), 204, 728, 160, 50, function()
		if app.startRecording() then
			app.setShown(false)
			app.notify(L("Quay 1 lần, rồi mở hub bấm Lưu", "Summon once, then open hub and Save"))
		end
	end)
	ui.action(left, L("💾 Lưu", "💾 Save"), 372, 728, 108, 50, function()
		if not app.state.recording then return end
		local steps = app.stopRecording()
		if #steps == 0 then app.notify(L("Chưa bắt được lệnh nào", "Nothing captured")) return end
		local current = data.list[selected]
		if current and #current.steps == 0 then
			current.steps = steps
		else
			table.insert(data.list, { name = name.Text ~= "" and name.Text or ("Banner " .. (#data.list + 1)), steps = steps })
			selected = #data.list
		end
		app.store(FILE, data)
		render()
	end)
	ui.action(left, L("🗑 Xóa", "🗑 Delete"), 488, 728, 116, 50, function()
		table.remove(data.list, selected)
		selected = 1
		app.store(FILE, data)
		render()
	end, C.row)

	local right = ui.card(p, 900, 90, 762, 330, "AUTO SUMMON")
	ui.action(left, L("📸 Chụp banner đang mở (cho mục đang chọn)", "📸 Capture open banner (selected)"), 16, 672, 588, 46, function()
		if not data.list[selected] then
			table.insert(data.list, { name = name.Text ~= "" and name.Text or ("Banner " .. (#data.list + 1)), steps = {} })
			selected = #data.list
		end
		app.pickWindow(function(texts, images)
			local ids = {}
			for i, image in ipairs(images) do
				if i <= 9 then table.insert(ids, image.id) end
			end
			local lines = {}
			for i = 1, math.min(#texts, 40) do lines[i] = texts[i] end
			data.list[selected].info = { images = ids, texts = lines }
			app.store(FILE, data)
			render()
		end)
	end, C.row)
	ui.cycle(right, 16, 62, 360, L("Số lượt", "Count"), "summonCount", { 1, 5, 10, 25, 50, 100 })
	ui.cycle(right, 386, 62, 360, L("Giãn cách (giây)", "Delay (s)"), "summonDelay", { 1, 2, 3, 5, 8 })
	ui.toggle(right, 16, 124, 730, L("Ẩn bảng kết quả để quay nhanh", "Hide result popups"), "hideRewards")
	local progress = text(right, "", 16, 186, 360, 36, 20, C.accent, ui.CENTER)
	ui.toggle(right, 386, 180, 360, L("Tự bấm Skip hoạt ảnh", "Press Skip on animations"), "skipSummon")
	ui.action(right, "▶ Auto Summon", 16, 234, 360, 70, function()
		local ok = app.runSummon(cfg.summonCount, nil, selected, function(done, total) progress.Text = done .. " / " .. total end)
		if ok == false then app.notify(L("Hãy dạy 1 banner", "Teach a banner first"), "warn") end
	end)
	ui.action(right, "⏹ Stop Summon", 386, 234, 360, 70, function()
		run += 1
		app.stopPlayback()
	end, C.row)
	local hist = ui.card(p, 900, 434, 762, 450, L("Lịch sử (số lượt đã gửi)", "History (calls sent)"))
	local log = text(hist, "", 20, 62, 722, 370, 18)
	log.TextYAlignment = Enum.TextYAlignment.Top
	local stats = text(hist, "", 380, 62, 362, 370, 17, C.accent)
	stats.TextYAlignment = Enum.TextYAlignment.Top
	log.Size = UDim2.fromOffset(344, 370)
	ui.action(hist, L("Xóa thống kê", "Reset stats"), 600, 8, 146, 34, function()
		table.clear(data.tally)
		table.clear(data.history)
		app.store(FILE, data)
	end, C.row)
	ui.live("summon", function()
		log.Text = table.concat(data.history, "\n", 1, math.min(#data.history, 14))
		local rows = {}
		for key, count in pairs(data.tally) do table.insert(rows, { key, count }) end
		table.sort(rows, function(a, b) return a[2] > b[2] end)
		local out = { L("Kết quả đọc được:", "Results read:") }
		for i = 1, math.min(#rows, 13) do out[#out + 1] = rows[i][2] .. " × " .. rows[i][1] end
		stats.Text = table.concat(out, "\n")
	end)
	render()
end
end)()

;(function()
local cfg = app.cfg
local FILE = "qqhub_kaitun_" .. game.GameId .. ".json"
local data = app.load(FILE) or {}
data.tasks = data.tasks or {}
data.history = data.history or {}
data.sessions = data.sessions or {}
data.session = data.session or { active = false, runtime = 0, stages = 0 }
local joinedAt, fighting, began, saved = 0, false, os.clock(), 0
local TYPES = { farm = "Farm", quest = "Quest", summon = "Summon", manual = "Manual" }
local PRIORITY = { app.L("Cao", "High"), app.L("Vừa", "Medium"), app.L("Thấp", "Low") }

local vip = { mode = "checking" }
task.spawn(function()
	local ok, list = pcall(function()
		return app.Http:JSONDecode(game:HttpGet(app.BASE_URL .. "vip.json"))
	end)
	if not ok or type(list) ~= "table" or not (list.users or list.gamepass) then
		vip.mode = "open"
		return
	end
	local allowed = table.find(list.users or {}, app.player.UserId) ~= nil
	if not allowed and list.gamepass then
		local checked, owns = pcall(function()
			return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(app.player.UserId, list.gamepass)
		end)
		allowed = checked and owns
	end
	vip.mode = allowed and "vip" or "locked"
end)
local function vipText()
	local L = app.L
	if vip.mode == "vip" then return L("Trạng thái VIP: ✅ đã kích hoạt", "VIP: ✅ active") end
	if vip.mode == "locked" then return L("Trạng thái VIP: 🔒 chưa có VIP. UserId: ", "VIP: 🔒 locked. UserId: ") .. app.player.UserId end
	if vip.mode == "checking" then return L("Trạng thái VIP: đang kiểm tra...", "VIP: checking...") end
	return L("Trạng thái VIP: chưa có vip.json, mở cho tất cả", "VIP: no vip.json, open to all")
end

local function keep() return app.store(FILE, data) end
function app.kaitunCurrent()
	local best
	for _, item in ipairs(data.tasks) do
		if item.status ~= "done" and (not best or item.priority < best.priority) then best = item end
	end
	return best
end
local function finish(item)
	item.status = "done"
	table.insert(data.history, 1, os.date("%d/%m %H:%M") .. "  ✅ " .. item.name)
	data.history[51] = nil
	app.log("INFO", "task done: " .. item.name)
	app.notify(app.L("Hoàn thành: ", "Completed: ") .. item.name, "success")
	keep()
end
function app.addKaitunTask(kind, name, target, priority, map)
	if not TYPES[kind] or name == "" then return false end
	table.insert(data.tasks, { kind = kind, name = name, target = math.max(1, target), done = 0, priority = priority, map = map, status = "pending" })
	return keep()
end
function app.onMatch(result)
	if not data.session.active then return end
	if result == "win" then
		data.session.stages += 1
		local item = app.kaitunCurrent()
		if item and item.kind == "farm" then
			item.done += 1
			if item.done >= item.target then finish(item) end
		end
	end
	keep()
end

function app.kaitunStart()
	if vip.mode == "locked" or vip.mode == "checking" then
		app.notify(vipText(), "warn")
		return false
	end
	if not app.kaitunCurrent() then
		app.notify(app.L("Hãy thêm nhiệm vụ trước", "Add a task first"), "warn")
		return false
	end
	data.session = { active = true, paused = false, runtime = 0, stages = 0, began = os.date("%d/%m %H:%M") }
	for _, key in ipairs({ "start", "auto", "kaitun" }) do app.set(key, true) end
	if not cfg.nextStage and not cfg.lobby then app.set("replay", true) end
	fighting = false
	return keep()
end
function app.kaitunPause()
	if not data.session.active then return false end
	data.session.paused = not data.session.paused
	if data.session.paused then app.auto.pause() else app.auto.resume() end
	return keep()
end
function app.kaitunStop(reason)
	if data.session.active then
		table.insert(data.sessions, 1, ("%s · %d min · %d %s · %s"):format(data.session.began or "?", data.session.runtime // 60, data.session.stages, "win", reason or "stop"))
		data.sessions[31] = nil
	end
	data.session.active, data.session.paused = false, false
	app.set("kaitun", false)
	app.auto.stop()
	return keep()
end

local function step()
	local session = data.session
	if not session.active or session.paused or not cfg.kaitun or vip.mode == "locked" or vip.mode == "checking" then return end
	session.runtime += 3
	if os.clock() - saved > 10 then
		saved = os.clock()
		keep()
	end
	local item = app.kaitunCurrent()
	if not item then
		app.kaitunStop(app.L("xong hết nhiệm vụ", "all tasks done"))
		return
	end
	item.status = "active"
	local wave = app.wave()
	if item.kind == "farm" then
		if wave then
			if not fighting then
				fighting = app.auto.start(cfg.kaitunMode == 1 and "macro" or "smart")
				if not fighting then app.kaitunStop(app.L("chưa có macro / chưa dạy unit", "nothing to fight with")) end
			end
		else
			fighting = false
			local entry
			for _, map in ipairs(app.joins) do
				if map.name == item.map then entry = map end
			end
			if entry and entry.place == game.PlaceId and os.clock() - joinedAt > 45 and os.clock() - began > 10 and not app.state.playing then
				joinedAt = os.clock()
				app.join(entry)
			end
		end
	elseif not wave and item.kind == "quest" then
		if app.runQuest() then finish(item) end
	elseif not wave and item.kind == "summon" then
		if app.runSummon and not app.state.playing then
			if app.runSummon(item.target - item.done, function() item.done += 1 if item.done >= item.target then finish(item) end end) == false then
				app.kaitunStop(app.L("chưa dạy banner", "no banner taught"))
			end
		end
	end
end
task.spawn(function()
	while task.wait(3) do
		app.safe("kaitun", step)
	end
end)

app.builders.Kaitun = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("kaitun", "👑 Kaitun TD VIP", L("Quản lý tiến trình dài hạn: nhiệm vụ, phiên, phục hồi.", "Long-term progress: tasks, sessions, recovery."))
	local badge = ui.card(p, 266, 90, 1396, 82, nil, C.gold)
	local status = text(badge, "", 24, 0, 1350, 82, 24, C.gold)

	local tasks = ui.card(p, 266, 184, 520, 700, "TASK MANAGER", C.gold)
	local kinds, kind, priority, target, map = { "farm", "quest", "summon", "manual" }, 1, 2, 5, 1
	local name = ui.input(tasks, L("Tên nhiệm vụ", "Task name"), 16, 62, 488, 46)
	local list = ui.list(tasks, 16, 300, 488, 320)
	local selected
	local function render()
		ui.clear(list)
		for i, item in ipairs(data.tasks) do
			local b = ui.button(list, ("  %s %s\n  %s · %d/%d · %s%s"):format(item.status == "done" and "✅" or item.status == "active" and "▶" or "⬜", item.name, TYPES[item.kind] or "?", item.done, item.target, PRIORITY[item.priority], item.map and (" · " .. item.map) or ""), 0, 0, 476, 60, selected == i and C.primary or C.row)
			b.TextXAlignment, b.TextSize = Enum.TextXAlignment.Left, 16
			ui.on(b, function()
				selected = i
				render()
			end)
		end
	end
	local function cycler(x, y, w, get, advance)
		local b
		b = ui.action(tasks, get(), x, y, w, 46, function()
			advance()
			b.Text = get()
		end, C.row)
		return b
	end
	cycler(16, 118, 240, function() return L("Loại: ", "Type: ") .. TYPES[kinds[kind]] end, function() kind = kind % #kinds + 1 end)
	cycler(264, 118, 240, function() return L("Ưu tiên: ", "Priority: ") .. PRIORITY[priority] end, function() priority = priority % 3 + 1 end)
	cycler(16, 174, 240, function() return L("Mục tiêu: ", "Target: ") .. target end, function()
		local steps = { 1, 5, 10, 25, 50, 100 }
		target = steps[(table.find(steps, target) or 0) % #steps + 1]
	end)
	cycler(264, 174, 240, function() return "Map: " .. (app.joins[map] and app.joins[map].name or "—") end, function() map = map % math.max(1, #app.joins) + 1 end)
	ui.action(tasks, L("➕ Thêm nhiệm vụ", "➕ Add task"), 16, 232, 488, 54, function()
		local pick = app.joins[map]
		if kinds[kind] == "farm" and not pick then
			app.notify(L("Tạo map ở Join Map trước", "Create a map in Join Map first"), "warn")
			return
		end
		local title = name.Text ~= "" and name.Text or TYPES[kinds[kind]]
		app.addKaitunTask(kinds[kind], title, target, priority, kinds[kind] == "farm" and pick.name or nil)
		name.Text = ""
		render()
	end)
	ui.action(tasks, L("✔ Đánh dấu xong", "✔ Mark done"), 16, 632, 240, 52, function()
		if data.tasks[selected] then finish(data.tasks[selected]) render() end
	end, C.row)
	ui.action(tasks, L("🗑 Xóa", "🗑 Delete"), 264, 632, 240, 52, function()
		if data.tasks[selected] then
			table.remove(data.tasks, selected)
			selected = nil
			keep()
			render()
		end
	end, C.row)

	local control = ui.card(p, 800, 184, 420, 700, "LONG SESSION", C.gold)
	ui.action(control, "▶ Start", 16, 62, 190, 60, function()
		if app.kaitunStart() then app.setShown(false) end
	end, Color3.fromHex("B07A12"))
	ui.action(control, "⏸ Pause / Resume", 214, 62, 190, 60, app.kaitunPause, C.row)
	ui.action(control, "⏹ Stop", 16, 132, 388, 56, function() app.kaitunStop() end, C.row)
	ui.cycle(control, 16, 206, 388, L("Cách đánh", "Fight with"), "kaitunMode", { 1, 2 }, { "Macro", "Smart Auto Play" })
	ui.toggle(control, 16, 268, 388, "Auto Next (Auto Progress)", "nextStage")
	ui.toggle(control, 16, 330, 388, "Auto Retry (Farm)", "replay")
	ui.toggle(control, 16, 392, 388, L("Về sảnh sau trận", "Lobby after match"), "lobby")
	ui.toggle(control, 16, 454, 388, "Auto Upgrade", "upgrade")
	ui.action(control, L("💎 Chọn ô gem", "💎 Pick gems"), 16, 530, 190, 52, function() app.pickLabel("gems") end, C.row)
	ui.action(control, L("💵 Chọn ô tiền", "💵 Pick money"), 214, 530, 190, 52, function() app.pickLabel("money") end, C.row)
	ui.action(control, L("💾 Save Profile", "💾 Save Profile"), 16, 592, 190, 52, function()
		app.createProfile("Kaitun " .. os.date("%d/%m %H:%M"))
		app.notify(L("Đã lưu profile", "Profile saved"), "success")
	end, C.row)
	ui.action(control, "📂 Load Profile", 214, 592, 190, 52, function() app.show("sessions") end, C.row)

	local track = ui.card(p, 1234, 184, 428, 420, "PROGRESS TRACKER", C.gold)
	local info = text(track, "", 20, 62, 390, 344, 18)
	info.TextYAlignment = Enum.TextYAlignment.Top
	local recovery = ui.card(p, 1234, 616, 428, 268, "RECOVERY / HISTORY", C.gold)
	local log = text(recovery, "", 16, 60, 396, 196, 14)
	log.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("kaitun", function()
		status.Text = "👑  " .. vipText()
		local s, item = data.session, app.kaitunCurrent()
		local complete = 0
		for _, t in ipairs(data.tasks) do
			if t.status == "done" then complete += 1 end
		end
		info.Text = table.concat({
			L("Phiên: ", "Session: ") .. (s.active and (s.paused and L("tạm dừng", "paused") or L("đang chạy", "running")) or L("tắt", "off")),
			L("Thời lượng: ", "Duration: ") .. ("%02d:%02d:%02d"):format(s.runtime // 3600, s.runtime % 3600 // 60, s.runtime % 60),
			L("Mục tiêu: ", "Objective: ") .. (item and (item.name .. " " .. item.done .. "/" .. item.target) or "—"),
			L("Stage đã thắng: ", "Stages won: ") .. s.stages,
			"Wave: " .. tostring(app.wave() or "?"),
			L("Tiền / Gem: ", "Money / Gems: ") .. tostring(app.read("money") or "?") .. " / " .. tostring(app.read("gems") or "?"),
			L("Hoàn thành: ", "Completion: ") .. complete .. "/" .. #data.tasks,
		}, "\n\n")
		local rows = {}
		if app.lastError then table.insert(rows, "⚠ " .. app.lastError:sub(1, 80)) end
		for i = 1, math.min(3, #data.sessions) do table.insert(rows, data.sessions[i]) end
		for i = 1, math.min(3, #data.history) do table.insert(rows, data.history[i]) end
		log.Text = table.concat(rows, "\n")
	end)
	ui.live("kaitun", (function()
		local seen
		return function()
			local key = ""
			for _, t in ipairs(data.tasks) do key ..= t.status .. t.done end
			if key ~= seen then
				seen = key
				render()
			end
		end
	end)())
	render()
end
end)()

;(function()
app.builders.Settings = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("settings", L("🔧 Cài đặt", "🔧 Settings"), L("Tùy chỉnh trải nghiệm", "Customize your experience"))
	local f = ui.card(p, 266, 90, 1396, 560)
	text(f, "Theme", 30, 24, 300, 46, 22)
	for i, item in ipairs({ { "dark", "🌙 Dark" }, { "light", "☀️ Light" }, { "auto", "🕒 Auto (6h–18h)" } }) do
		ui.action(f, item[2], 340 + (i - 1) * 232, 24, 220, 46, function()
			app.set("theme", item[1])
			app.buildUI("settings")
		end, cfg.theme == item[1] and C.primary or C.row)
	end
	ui.cycle(f, 30, 96, 660, L("Cỡ giao diện (%)", "UI scale (%)"), "uiScale", { 70, 80, 90, 100, 110 })
	ui.toggle(f, 706, 96, 660, "Animation", "anim")
	ui.toggle(f, 30, 160, 660, L("Âm thanh nút bấm", "Click sound"), "sound")
	ui.toggle(f, 706, 160, 660, L("Thông báo", "Notifications"), "notify")
	ui.action(f, "🌐 " .. (cfg.lang == "vi" and "Tiếng Việt → English" or "English → Tiếng Việt"), 30, 224, 1336, 52, function()
		cfg.lang = cfg.lang == "vi" and "en" or "vi"
		app.save()
		app.buildUI("settings")
	end, C.row)
	ui.action(f, L("💾 Lưu cài đặt", "💾 Save settings"), 30, 320, 660, 70, function()
		app.notify(app.save() and L("Đã lưu", "Saved") or L("Không ghi được file", "Cannot write"))
	end)
	ui.action(f, L("🔄 Khôi phục mặc định", "🔄 Reset settings"), 706, 320, 660, 70, function()
		app.stopPlayback()
		for k, v in pairs(app.defaults) do cfg[k] = v end
		app.save()
		app.applyScreen()
		app.setEffects(false)
		app.buildUI("settings")
	end, C.row)
end
end)()

;(function()
app.builders.About = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("about", L("ℹ️ Thông tin", "ℹ️ About"), "QQ Hub")
	local f = ui.card(p, 266, 90, 1396, 794)
	ui.art(f, "main.png", 0, 300, 240, 250, 60, 40, 240, 250, 24, 3)
	for i, row in ipairs({
		{ "Version", app.VERSION },
		{ "Developer", "QQ Team" },
		{ L("Game hỗ trợ", "Supported games"), L("Game thủ thành dùng Remote (chưa xác nhận từng game)", "Remote-based tower defense (not verified per game)") },
		{ "Changelog", L("Xem ở mục Lobby", "See the Lobby page") },
		{ "Community", "github.com/zzollyan/QQ-Hub" },
		{ "Feedback", "github.com/zzollyan/QQ-Hub/issues" },
	}) do
		text(f, row[1], 340, 40 + (i - 1) * 56, 260, 46, 22, C.secondary)
		text(f, row[2], 610, 40 + (i - 1) * 56, 760, 46, 20)
	end
	local function copy(value)
		app.notify(pcall(setclipboard, value) and L("Đã sao chép", "Copied") or L("Không sao chép được", "Cannot copy"))
	end
	ui.action(f, L("📋 Sao chép script", "📋 Copy script"), 40, 420, 640, 70, function()
		copy('loadstring(game:HttpGet("' .. app.BASE_URL .. 'QQHub.lua"))()')
	end)
	ui.action(f, L("✈️ Sao chép link phản hồi", "✈️ Copy feedback link"), 700, 420, 640, 70, function()
		copy("https://github.com/zzollyan/QQ-Hub/issues")
	end, C.row)
end
end)()

;(function()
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
end)()
