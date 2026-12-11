local Hako = loadstring(game:HttpGet("https://raw.githubusercontent.com/socoolkka/Hako/main/Library.lua"))()

local win = Hako:Window({ Title = "my script", Footer = "hako", Folder = "myscript", Cursor = true })

local main = win:Tab("Main", "house")
local aim = main:Group("Aim", "left", { Icon = "crosshair" })
local vis = main:Group("Visual", "right", { Icon = "eye" })
local custom = main:Group("Custom", "right", { Icon = "wrench" })

local aimToggle = aim:Toggle("Enabled", { Flag = "aim" })
aimToggle:AddColorPicker("AimColor", { Flag = "aimcol", Default = Color3.fromRGB(205, 62, 44), Transparency = 0 })
aimToggle:AddKeyPicker("AimKey", { Flag = "aimkey", Default = "E", Mode = "Hold" })
aim:Slider("Smooth", { Flag = "smooth", Min = 1, Max = 30, Default = 8, Step = 1 })
aim:Dropdown("Part", { Flag = "part", Values = { "Head", "Torso", "Random" }, Default = "Head", Searchable = true })
aim:Dropdown("Target", { Flag = "target", SpecialType = "Player", ExcludeLocalPlayer = true })

local dep = aim:Depbox()
dep:Slider("FOV", { Flag = "fov", Min = 10, Max = 360, Default = 90 })
dep:Toggle("Visible check", { Flag = "vischeck" })
dep:SetupDependency({ { aimToggle, true } })

local fps = aim:Graph("FPS", { Min = 0, Max = 120 })
local frames = 0
game:GetService("RunService").RenderStepped:Connect(function() frames += 1 end)
task.spawn(function()
	while not Hako.Unloaded do
		task.wait(0.5)
		fps:Push(frames * 2)
		frames = 0
	end
end)

local box = vis:Toggle("Box ESP", { Flag = "box" })
box:AddColorPicker("BoxColor", { Flag = "boxcol", Default = Color3.fromRGB(255, 255, 255), Transparency = 0.2 })
vis:Color("Chams", { Flag = "chams", Default = Color3.fromRGB(120, 80, 255), Transparency = 0, Side = "Left" })
local theme = vis:Color("Theme", { Flag = "theme", Default = Color3.fromRGB(205, 62, 44) })
Hako:BindAccent(theme)
vis:Paragraph("Note", "Color pickers have a gradient editor at the top. Tap the gradient bar to add a stop, drag a flag to move it.")
vis:Divider()
vis:Input("Team name", { Flag = "team", Placeholder = "...", MaxLength = 16 })
vis:Keybind("Menu key", { Flag = "menukey", Default = "RightShift" })

local tb = main:TabBox("left")
tb:Tab("A"):Toggle("In tabbox", { Flag = "tb1" })
tb:Tab("B"):Slider("Tabbox slider", { Flag = "tb2", Min = 0, Max = 10, Default = 5 })

local previewTab = win:Tab("Preview", "box")
local avatarGroup = previewTab:Group("Avatar", "left", { Icon = "user" })
local avatarPreview = avatarGroup:AvatarPreview("Character", { Height = 190 })
local boxColor = Color3.fromRGB(255, 0, 0)
avatarGroup:Toggle("Box ESP", { Flag = "pvbox", Callback = function(v)
	avatarPreview:SetBoxESP(v, boxColor)
	avatarPreview:SetNameESP(v)
end })
avatarGroup:Color("Box color", { Flag = "pvboxcol", Default = boxColor, Callback = function(c)
	boxColor = c
	avatarPreview:SetBoxESP(Hako.Flags.pvbox, c)
end })
avatarGroup:Toggle("Highlight ESP", { Flag = "pvhl", Callback = function(v)
	avatarPreview:SetHighlight(v, Color3.fromRGB(255, 0, 0), Color3.fromRGB(255, 255, 255), 0.5)
end })
avatarGroup:Dropdown("Material", {
	Flag = "pvmat",
	Values = { "Plastic", "Neon", "ForceField", "Glass", "Metal", "Wood" },
	Default = "Plastic",
	Callback = function(v) avatarPreview:SetMaterial(Enum.Material[v]) end,
})
avatarGroup:Slider("Transparency", { Flag = "pvtrans", Min = 0, Max = 1, Step = 0.05, Default = 0, Callback = function(v)
	avatarPreview:SetMaterial(nil, nil, v)
end })
avatarGroup:Button("Refresh avatar", function() avatarPreview:Refresh() end)

local partGroup = previewTab:Group("Part", "right", { Icon = "box" })
local demoPart = Instance.new("Part")
demoPart.Size = Vector3.new(3, 3, 3)
demoPart.Color = Color3.fromRGB(205, 62, 44)
demoPart.Material = Enum.Material.Neon
local partPreview = partGroup:AvatarPreview("Part", { Height = 190, Model = demoPart })
partGroup:Toggle("Box ESP", { Flag = "ppbox", Callback = function(v)
	partPreview:SetBoxESP(v, Color3.fromRGB(0, 255, 255))
end })
partGroup:Toggle("Highlight ESP", { Flag = "pphl", Callback = function(v)
	partPreview:SetHighlight(v, Color3.fromRGB(0, 255, 255), Color3.fromRGB(255, 255, 255), 0.5)
end })
partGroup:Dropdown("Material", {
	Flag = "ppmat",
	Values = { "Plastic", "Neon", "ForceField", "Glass", "Metal", "Wood" },
	Default = "Neon",
	Callback = function(v) partPreview:SetMaterial(Enum.Material[v]) end,
})
partGroup:Color("Color", { Flag = "ppcol", Default = Color3.fromRGB(205, 62, 44), Callback = function(c)
	partPreview:SetMaterial(nil, c)
end })

local jump = Hako:CustomButton("Jump", {
	Label = "Jump", Toggle = true, X = 16, Y = 200,
	Callback = function(on) print("jump", on) end,
})
local panel = Hako:FloatingPanel("My Panel", { Width = 230, Height = 260, X = 90, Y = 160 })
panel:Toggle("Fly", { Flag = "fly" })
panel:Slider("Speed", { Flag = "speed", Min = 16, Max = 100, Default = 16 })

custom:Toggle("Show Jump button", { Flag = "showjump", Default = true, Callback = function(v) jump:SetVisible(v) end })
custom:Toggle("Show My Panel", { Flag = "showpanel", Default = true, Callback = function(v) if v then panel:Show() else panel:Hide() end end })
custom:Toggle("Watermark", { Flag = "watermark", Callback = function(v) Hako:SetWatermarkVisible(v) end })
custom:Button("Test notification", function() Hako:Notify({ Title = "hako", Text = "hello", Time = 3 }) end)
custom:Button("Test dialog", function()
	Hako:Dialog({ Title = "Dialog", Text = "Are you sure?", Buttons = { { Text = "Yes" }, { Text = "No" } } })
end)
custom:Button("Search elements", function() Hako:Search() end)
custom:Button("Unload", { Double = true, Callback = function() Hako:Unload() end })

aimToggle:OnChanged(function() print("aim:", aimToggle.Value, "key state:", Hako.Flags.aimkey) end)

win:UITab("UI")

Hako:Load("default")
Hako:Changelog({
	Title = "Update v1",
	Version = "1",
	Text = "[+] AvatarPreview\n[+] Changelog\n[*] DPI scale",
})
Hako:Notify({ Title = "hako", Text = "loaded", Time = 3 })
