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
