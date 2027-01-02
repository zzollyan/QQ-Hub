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
