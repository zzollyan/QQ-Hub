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
