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
