local SaveManager = { Folder = "ObsidianLibSettings", Library = nil, Ignore = {} }

function SaveManager:SetLibrary(lib) self.Library = lib end
function SaveManager:SetFolder(folder) self.Folder = folder end
function SaveManager:SetSubFolder(sub) self.Folder = self.Folder .. "/" .. sub end
function SaveManager:IgnoreThemeSettings() end
function SaveManager:SetIgnoreIndexes(list)
	for _, id in ipairs(list or {}) do self.Ignore[id] = true end
end

local function withFolder(self, fn)
	local lib = self.Library
	local old = lib.Folder
	lib.Folder = self.Folder
	local ok, res = pcall(fn, lib)
	lib.Folder = old
	if ok then return res end
	return nil
end

function SaveManager:BuildConfigSection(tab, _icon)
	local lib = self.Library
	local hakoTab = tab._hako or tab
	local g = hakoTab:Group("Configuration", "right", { Icon = "save" })
	local nameBox = g:Input("Config name", { Flag = "__cfg_name", Placeholder = "name" })
	local list
	local function refresh()
		local names = withFolder(self, function(l) return l:ListConfigs() end) or {}
		if list then list:SetValues(names) end
		return names
	end
	g:Button("Create config", function()
		local name = nameBox.Value
		if not name or name == "" then
			lib:Notify("enter a config name")
			return
		end
		if table.find(refresh(), name) then
			lib:Notify("config already exists: " .. name)
			return
		end
		withFolder(self, function(l) l:Save(name) end)
		refresh()
		list:Set(name)
		lib:Notify("created " .. name)
	end)
	list = g:Dropdown("Config list", { Flag = "__cfg_list", Values = {}, AllowNull = true })
	refresh()
	g:Button("Load config", function()
		local name = list.Value
		if name and name ~= "" then
			withFolder(self, function(l) l:Load(name, true) end)
			lib:Notify("loaded " .. name)
		end
	end)
	g:Button("Save config", function()
		local name = list.Value
		if name and name ~= "" then
			withFolder(self, function(l) l:Save(name) end)
			lib:Notify("saved " .. name)
		end
	end)
	g:Button("Delete config", { Double = true, Callback = function()
		local name = list.Value
		if name and name ~= "" then
			withFolder(self, function(l) l:DeleteConfig(name) end)
			refresh()
			lib:Notify("deleted " .. name)
		end
	end })
	g:Button("Set as autoload", function()
		local name = list.Value
		if name and name ~= "" and writefile then
			pcall(function()
				if makefolder and not isfolder(self.Folder) then makefolder(self.Folder) end
				writefile(self.Folder .. "/autoload.txt", name)
			end)
			lib:Notify("autoload: " .. name)
		end
	end)
	g:Button("Refresh list", function() refresh() end)
end

function SaveManager:LoadAutoloadConfig()
	if not readfile or not isfile then return false end
	local path = self.Folder .. "/autoload.txt"
	if not isfile(path) then path = self.Folder .. "/settings/autoload.txt" end
	local ok, name = pcall(function()
		if isfile(path) then return readfile(path) end
		return nil
	end)
	if ok and type(name) == "string" then
		name = name:gsub("^%s+", ""):gsub("%s+$", "")
		if name ~= "" then
			return withFolder(self, function(l) return l:Load(name, true) end) == true
		end
	end
	return false
end

return SaveManager
