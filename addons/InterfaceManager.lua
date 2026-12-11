local InterfaceManager = { Folder = "FluentSettings", Library = nil }

function InterfaceManager:SetLibrary(lib) self.Library = lib end
function InterfaceManager:SetFolder(folder) self.Folder = folder end

function InterfaceManager:BuildInterfaceSection(tab)
	local lib = self.Library
	local hakoTab = tab._hako or tab
	local g = hakoTab:Group("Interface", "left", { Icon = "settings" })
	g:Dropdown("Theme", {
		Flag = "__iface_theme",
		Values = { "Hako", "Midnight", "Sakura", "Forest", "Mono", "Dark", "Light" },
		Default = "Hako",
		Callback = function(v) lib:SetTheme(v) end,
	})
	g:Toggle("Acrylic", { Flag = "__iface_acrylic", Default = false, Callback = function(v)
		if lib.ToggleAcrylic then lib:ToggleAcrylic(v) end
	end })
	g:Toggle("Transparency", { Flag = "__iface_trans", Default = false, Callback = function(v)
		lib.WindowTransparency = v and 0.25 or 0
	end })
	g:Slider("DPI scale", {
		Flag = "__iface_dpi", Min = 50, Max = 150, Step = 5, Default = lib.DPIScale or 100, Suffix = "%",
		Callback = function(v) lib:SetDPIScale(v) end,
	})
	g:Keybind("Menu keybind", { Flag = "__iface_key", Default = "RightShift", Callback = function() end })
	local c = hakoTab:Group("Colors", "right", { Icon = "palette" })
	for _, item in ipairs({
		{ "Accent", "AccentColor" }, { "Background", "BackgroundColor" },
		{ "Main", "MainColor" }, { "Outline", "OutlineColor" }, { "Font", "FontColor" },
	}) do
		local key = item[2]
		c:Color(item[1], {
			Flag = "__scheme_" .. key,
			Default = lib.Scheme and lib.Scheme[key] or nil,
			Callback = function(col) if lib.Scheme then lib.Scheme[key] = col end end,
		})
	end
end

return InterfaceManager
