local ThemeManager = { Folder = "ObsidianLibSettings", Library = nil }

function ThemeManager:SetLibrary(lib) self.Library = lib end
function ThemeManager:SetFolder(folder) self.Folder = folder end

local function withFolder(self, fn)
	local lib = self.Library
	local old = lib.Folder
	lib.Folder = self.Folder
	local ok, res = pcall(fn, lib)
	lib.Folder = old
	if ok then return res end
	return nil
end

function ThemeManager:ApplyToGroupbox(group)
	local lib = self.Library
	local tab = group._hako and group or nil
	local g = group
	local names = { "Hako", "Midnight", "Sakura", "Forest", "Mono" }
	local current = "Hako"
	local dd
	if g.AddDropdown then
		dd = g:AddDropdown("HakoThemeList", {
			Text = "Theme", Values = names, Default = "Hako",
			Callback = function(v) current = v end,
		})
	end
	local raw = group._hako or group
	for _, item in ipairs({
		{ "Accent", "AccentColor" }, { "Background", "BackgroundColor" },
		{ "Main", "MainColor" }, { "Outline", "OutlineColor" }, { "Font", "FontColor" },
	}) do
		local key = item[2]
		raw:Color(item[1], {
			Flag = "__scheme_" .. key,
			Default = lib.Scheme[key],
			Callback = function(col) lib.Scheme[key] = col end,
		})
	end
	raw:Slider("DPI scale", {
		Flag = "__dpi", Min = 50, Max = 150, Step = 5, Default = lib.DPIScale or 100, Suffix = "%",
		Callback = function(v) lib:SetDPIScale(v) end,
	})
	if g.AddButton then
		g:AddButton({ Text = "Apply theme", Func = function()
			withFolder(self, function(l) l:LoadTheme(current) end)
		end })
		g:AddInput("HakoThemeName", { Text = "Custom theme name", Placeholder = "name" })
		g:AddButton({ Text = "Save theme", Func = function()
			local name = lib.Options.HakoThemeName and lib.Options.HakoThemeName.Value
			if name and name ~= "" then
				withFolder(self, function(l) l:SaveTheme(name) end)
			end
		end })
	end
	return tab
end

function ThemeManager:ApplyToTab(tab, _icon)
	local lib = self.Library
	local hakoTab = tab._hako or tab
	local g = hakoTab:Group("Themes", "left", { Icon = "palette" })
	local names = { "Hako", "Midnight", "Sakura", "Forest", "Mono" }
	local current = "Hako"
	g:Dropdown("Theme", {
		Flag = "__theme_list", Values = names, Default = "Hako",
		Callback = function(v) current = v end,
	})
	g:Button("Apply theme", function()
		withFolder(self, function(l) l:LoadTheme(current) end)
	end)
	local nameBox = g:Input("Custom theme name", { Flag = "__theme_name", Placeholder = "name" })
	g:Button("Save theme", function()
		if nameBox.Value and nameBox.Value ~= "" then
			withFolder(self, function(l) l:SaveTheme(nameBox.Value) end)
		end
	end)
	local c = hakoTab:Group("Colors", "right", { Icon = "palette" })
	for _, item in ipairs({
		{ "Accent", "AccentColor" }, { "Background", "BackgroundColor" },
		{ "Main", "MainColor" }, { "Outline", "OutlineColor" }, { "Font", "FontColor" },
	}) do
		local key = item[2]
		c:Color(item[1], {
			Flag = "__scheme_" .. key,
			Default = lib.Scheme[key],
			Callback = function(col) lib.Scheme[key] = col end,
		})
	end
	local m = hakoTab:Group("Menu", "right", { Icon = "settings" })
	m:Slider("DPI scale", {
		Flag = "__dpi", Min = 50, Max = 150, Step = 5, Default = lib.DPIScale or 100, Suffix = "%",
		Callback = function(v) lib:SetDPIScale(v) end,
	})
end

return ThemeManager
