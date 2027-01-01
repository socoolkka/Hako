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
	local ok, res, res2 = pcall(fn, lib)
	lib.Folder = old
	if ok then return res, res2 end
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
		local name = type(nameBox.Value) == "string" and nameBox.Value:gsub("^%s+", ""):gsub("%s+$", "") or nil
		if not name or name == "" then
			lib:Notify("enter a config name")
			return
		end
		if name:find("[/\\]") then
			lib:Notify("invalid config name: " .. name)
			return
		end
		if table.find(refresh(), name) then
			lib:Notify("config already exists: " .. name)
			return
		end
		if withFolder(self, function(l) return l:Save(name) end) then
			refresh()
			list:Set(name)
			lib:Notify("created " .. name)
		else
			lib:Notify("create failed: " .. name)
		end
	end)
	list = g:Dropdown("Config list", { Flag = "__cfg_list", Values = {}, AllowNull = true })
	if lib._registerConfigUI then lib:_registerConfigUI(list, nameBox, self.Folder, refresh) end
	refresh()
	g:Button("Load config", function()
		local name = list.Value
		if name and name ~= "" then
			local ok, reason = withFolder(self, function(l) return l:Load(name, true) end)
			lib:Notify(ok and ("loaded " .. name) or ("load failed: " .. name .. (reason and (" (" .. reason .. ")") or "")))
		end
	end)
	g:Button("Save config", function()
		local name = list.Value
		if name and name ~= "" then
			local ok = withFolder(self, function(l) return l:Save(name) end)
			lib:Notify(ok and ("saved " .. name) or ("save failed: " .. name))
		end
	end)
	g:Button("Delete config", { Double = true, Callback = function()
		local name = list.Value
		if name and name ~= "" then
			local ok = withFolder(self, function(l) return l:DeleteConfig(name) end)
			refresh()
			lib:Notify(ok and ("deleted " .. name) or ("delete failed: " .. name))
		end
	end })
	g:Button("Set as autoload", function()
		local name = list.Value
		if name and name ~= "" then
			local ok = false
			if writefile then
				ok = pcall(function()
					if makefolder and not isfolder(self.Folder) then makefolder(self.Folder) end
					writefile(self.Folder .. "/autoload.txt", name)
				end)
			end
			lib:Notify(ok and ("autoload: " .. name) or ("autoload failed: " .. name))
		end
	end)
	g:Button("Refresh list", function() refresh() end)
end

function SaveManager:LoadAutoloadConfig()
	if not readfile or not isfile then return false end
	local path = self.Folder .. "/autoload.txt"
	local ok, name = pcall(function()
		if isfile(path) then return readfile(path) end
		return nil
	end)
	if ok and type(name) == "string" then
		name = name:gsub("^%s+", ""):gsub("%s+$", "")
		if name ~= "" then
			if name:find("[/\\]") then
				if self.Library then self.Library:Notify("autoload failed: " .. name .. " (invalid name)") end
				return false
			end
			if not isfile(self.Folder .. "/" .. name .. ".json") then return false end
			local loaded, reason = withFolder(self, function(l) return l:Load(name, true) end)
			if not loaded and self.Library then
				self.Library:Notify("autoload failed: " .. name .. (reason and (" (" .. reason .. ")") or ""))
			end
			return loaded == true
		end
	end
	return false
end

return SaveManager
