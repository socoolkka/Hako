local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Http = game:GetService("HttpService")
local plr = game:GetService("Players").LocalPlayer

local Hako = { Flags = {}, Unloaded = false, _set = {}, _wins = {}, _refresh = {}, _grad = {}, _elements = {}, _configExclude = {} }
Hako.Folder = "Hako"
Hako.ThemesFolder = nil
Hako.NotifyAnchor = Vector2.new(1, 0)
Hako.NotifyOffset = Vector2.new(-10, 10)
Hako.NotifyFrom = "Right"
Hako.Font = Enum.Font.Code
Hako.TextScale = 1
Hako.CornerScale = 1.3
Hako.StrokeScale = 1
Hako.AccentSpeed = 0.12
Hako.WindowTransparency = 0
Hako.DragSmooth = true
Hako.DragGhost = true
Hako.Glow = 0.35

local attach = {}
local gui

local function themeRefresh(fn) table.insert(Hako._refresh, fn) end

local ink = {
	bg = Color3.fromRGB(18, 18, 18),
	box = Color3.fromRGB(26, 26, 26),
	row = Color3.fromRGB(32, 32, 32),
	line = Color3.fromRGB(52, 52, 52),
	text = Color3.fromRGB(225, 222, 216),
	dim = Color3.fromRGB(140, 137, 130),
	accent = Color3.fromRGB(205, 62, 44),
}

local function tw(o, props, t)
	local tween = TS:Create(o, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local function hover(btn, normal, lit)
	btn.MouseEnter:Connect(function() btn.BackgroundColor3 = lit end)
	btn.MouseLeave:Connect(function() btn.BackgroundColor3 = normal end)
end

local function new(class, props, kids)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	for _, c in ipairs(kids or {}) do c.Parent = o end
	return o
end

local colorBinds = {}
local textBinds, cornerBinds, strokeBinds = {}, {}, {}
local function bindColor(o, prop, v)
	if typeof(v) ~= "Color3" then return end
	for key, c in pairs(ink) do
		if v == c then
			table.insert(colorBinds, { o = o, prop = prop, key = key })
			return
		end
	end
end

local function mk(class, props)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k == "Corner" then
			local corner = new("UICorner", { CornerRadius = UDim.new(0, v * Hako.CornerScale) })
			corner.Parent = o
			table.insert(cornerBinds, { o = corner, base = v })
		elseif k == "Stroke" then
			local stroke = new("UIStroke", { Color = v, Thickness = Hako.StrokeScale, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			stroke.Parent = o
			bindColor(stroke, "Color", v)
			table.insert(strokeBinds, { o = stroke, base = 1 })
		else
			o[k] = v
			bindColor(o, k, v)
		end
	end
	if props and props.BackgroundColor3 and (props.BackgroundTransparency or 0) < 0.5
		and (class == "Frame" or class == "TextButton" or class == "CanvasGroup" or class == "ScrollingFrame") then
		for _, c in pairs(ink) do
			if props.BackgroundColor3 == c then
				local depth = new("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(198, 198, 198)),
					}),
					Rotation = 90,
				})
				depth.Parent = o
				break
			end
		end
	end
	if props and props.Font then
		if Hako.FontFace then o.FontFace = Hako.FontFace else o.Font = Hako.Font end
		if props.TextSize then o.TextSize = props.TextSize * Hako.TextScale end
		table.insert(textBinds, { o = o, size = props.TextSize })
	end
	if class == "ScrollingFrame" then
		local function clampScroll()
			local view, canvas = o.AbsoluteSize, o.AbsoluteCanvasSize
			if view.X <= 0 or view.Y <= 0 or canvas.X <= 0 or canvas.Y <= 0 then return end
			local scale, node = 1, o.Parent
			while node do
				local sc = node:FindFirstChildOfClass("UIScale")
				if sc then scale = sc.Scale break end
				node = node.Parent
			end
			if scale <= 0 then scale = 1 end
			local maxX = math.max(0, canvas.X / scale - view.X / scale)
			local maxY = math.max(0, canvas.Y / scale - view.Y / scale)
			local pos = o.CanvasPosition
			if pos.X > maxX + 1 or pos.Y > maxY + 1 then
				o.CanvasPosition = Vector2.new(math.min(pos.X, maxX), math.min(pos.Y, maxY))
			end
		end
		o:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(clampScroll)
		o:GetPropertyChangedSignal("AbsoluteSize"):Connect(clampScroll)
	end
	return o
end

local glowFrames = {}
function Hako:SetGlow(v)
	Hako.Glow = math.clamp(v, 0, 1)
	for i = #glowFrames, 1, -1 do
		local g = glowFrames[i]
		if g.frame.Parent then
			g.stroke.Transparency = 1 - Hako.Glow
			g.stroke.Thickness = 1 + Hako.Glow * 2
			if g.shadow then
				pcall(function()
					g.shadow.BlurRadius = UDim.new(0, 6 + Hako.Glow * 34)
					g.shadow.Transparency = 1 - Hako.Glow * 0.8
					g.shadow.Spread = UDim.new(0, Hako.Glow * 3)
				end)
			end
		else
			table.remove(glowFrames, i)
		end
	end
end

function Hako:SetFont(font)
	local face
	if type(font) == "number" then
		face = Font.new("rbxassetid://" .. font)
	elseif type(font) == "string" and (font:match("^rbxasset") or font:match("^%d+$")) then
		face = Font.new(font:match("^%d+$") and ("rbxassetid://" .. font) or font)
	elseif type(font) == "userdata" and typeof(font) == "Font" then
		face = font
	elseif type(font) == "string" then
		font = Enum.Font[font]
		if not font then return end
	elseif not font then
		return
	end
	if face then
		Hako.FontFace = face
	else
		Hako.FontFace = nil
		Hako.Font = font
	end
	for i = #textBinds, 1, -1 do
		local b = textBinds[i]
		if b.o.Parent then
			if Hako.FontFace then b.o.FontFace = Hako.FontFace else b.o.Font = Hako.Font end
		else
			table.remove(textBinds, i)
		end
	end
end

function Hako:SetFontFromUrl(url)
	if not (writefile and isfile and getcustomasset) then
		Hako:Notify("custom font not supported here")
		return
	end
	task.spawn(function()
		local name = tostring(url):match("([^/%?]+)%.[tToO][tTfF][fF]") or "customfont"
		name = name:gsub("[^%w%-_]", "")
		if name == "" then name = "customfont" end
		local ext = tostring(url):match("%.([tToO][tTfF][fF])") or "ttf"
		local file = "HakoFonts/" .. name .. "." .. ext:lower()
		local ok, err = pcall(function()
			if makefolder and not (isfolder and isfolder("HakoFonts")) then makefolder("HakoFonts") end
			if not isfile(file) then
				writefile(file, game:HttpGet(url))
			end
			local json = game:GetService("HttpService"):JSONEncode({
				name = name,
				faces = { { name = "Regular", weight = 400, style = "normal", assetId = getcustomasset(file) } },
			})
			writefile("HakoFonts/" .. name .. ".json", json)
			Hako:SetFont(Font.new(getcustomasset("HakoFonts/" .. name .. ".json")))
		end)
		if ok then
			Hako:Notify("font: " .. name)
		else
			Hako:Notify("font failed: " .. name)
		end
	end)
end

function Hako:SetTextScale(s)
	Hako.TextScale = s
	for i = #textBinds, 1, -1 do
		local b = textBinds[i]
		if b.o.Parent then
			if b.size then b.o.TextSize = b.size * s end
		else
			table.remove(textBinds, i)
		end
	end
end

function Hako:SetCornerScale(s)
	Hako.CornerScale = s
	for i = #cornerBinds, 1, -1 do
		local b = cornerBinds[i]
		if b.o.Parent then b.o.CornerRadius = UDim.new(0, b.base * s) else table.remove(cornerBinds, i) end
	end
end

function Hako:SetStrokeScale(s)
	Hako.StrokeScale = s
	for i = #strokeBinds, 1, -1 do
		local b = strokeBinds[i]
		if b.o.Parent then b.o.Thickness = b.base * s else table.remove(strokeBinds, i) end
	end
end

local function repaintTheme()
	for i = #colorBinds, 1, -1 do
		local b = colorBinds[i]
		if b.o.Parent then b.o[b.prop] = ink[b.key] else table.remove(colorBinds, i) end
	end
end

local iconsModule, iconsFailed
local iconCache = {}
local function resolveIcon(icon)
	if type(icon) == "number" then return "rbxassetid://" .. icon end
	if type(icon) ~= "string" then return nil end
	if icon:find("rbxasset", 1, true) or icon:find("://", 1, true) then return icon end
	if iconCache[icon] ~= nil then return iconCache[icon] or nil end
	if not iconsModule and not iconsFailed then
		local ok, mod = pcall(function()
			return loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua"))()
		end)
		if ok and type(mod) == "table" and mod.GetIcon then
			iconsModule = mod
			pcall(function() mod.SetIconsType("lucide") end)
		else
			iconsFailed = true
		end
	end
	local asset
	if iconsModule then
		local ok, got = pcall(function() return iconsModule.GetIcon(icon) end)
		if ok and type(got) == "string" and got ~= "" then asset = got end
	end
	iconCache[icon] = asset or false
	return asset
end

local function iconImage(parent, icon, size)
	local asset = resolveIcon(icon)
	if not asset then return nil end
	return mk("ImageLabel", {
		BackgroundTransparency = 1, Image = asset, ImageColor3 = ink.dim,
		Size = UDim2.fromOffset(size, size), ZIndex = 2, ScaleType = Enum.ScaleType.Fit, Parent = parent,
	})
end

local function label(parent, text, size, color)
	return mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, size or 18),
		Font = Enum.Font.Code, Text = text,
		TextColor3 = color or ink.text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent,
	})
end

local accentGrads = {}
local themeStops = nil

local function accentSequence()
	if themeStops then
		local ks = {}
		for _, st in ipairs(themeStops) do table.insert(ks, ColorSequenceKeypoint.new(math.clamp(st.Offset, 0, 1), st.Color)) end
		return ColorSequence.new(ks)
	end
	return ColorSequence.new(ink.accent)
end

local function accentGradient(parent)
	local g = new("UIGradient", { Color = accentSequence() })
	g.Parent = parent
	table.insert(accentGrads, g)
	return g
end

local flowConn
local function flowStart()
	if flowConn then return end
	flowConn = game:GetService("RunService").RenderStepped:Connect(function()
		if not themeStops then return end
		local off = (os.clock() * Hako.AccentSpeed) % 2 - 1
		for i = #accentGrads, 1, -1 do
			local g = accentGrads[i]
			if g.Parent then g.Offset = Vector2.new(off, 0) else table.remove(accentGrads, i) end
		end
	end)
end

function Hako:SetAccent(c)
	themeStops = nil
	ink.accent = c
	repaintTheme()
	for _, g in ipairs(accentGrads) do if g.Parent then g.Color = accentSequence() g.Offset = Vector2.zero end end
	for _, fn in ipairs(Hako._refresh) do fn() end
end

function Hako:SetAccentGradient(stops)
	themeStops = stops
	ink.accent = stops[1].Color
	repaintTheme()
	for _, g in ipairs(accentGrads) do if g.Parent then g.Color = accentSequence() end end
	for _, fn in ipairs(Hako._refresh) do fn() end
	flowStart()
end

function Hako:BindAccent(colorObj)
	local function apply()
		if colorObj.Gradient then Hako:SetAccentGradient(colorObj.Gradient.Stops)
		else Hako:SetAccent(colorObj.Value) end
	end
	colorObj:OnChanged(apply)
	apply()
end

local cursorImg, cursorConns
function Hako:SetCursor(id)
	if cursorConns then
		for _, c in ipairs(cursorConns) do c:Disconnect() end
		cursorConns = nil
	end
	if cursorImg then cursorImg:Destroy() cursorImg = nil end
	if not id or id == "" then
		UIS.MouseIconEnabled = true
		return
	end
	if not gui then return end
	local tint = nil
	local isDefault = (id == true or id == "default")
	if isDefault then
		id = "rbxasset://textures/Cursors/KeyboardMouse/ArrowCursor.png"
		tint = ink.accent
	elseif type(id) == "number" then
		id = "rbxassetid://" .. id
	end
	cursorImg = mk("ImageLabel", {
		BackgroundTransparency = 1, Image = id, ImageColor3 = tint or Color3.fromRGB(255, 255, 255),
		Size = UDim2.fromOffset(32, 32), ZIndex = 95, Parent = gui,
	})
	local inset = game:GetService("GuiService"):GetGuiInset()
	cursorConns = {}
	if UIS.MouseEnabled and not isDefault then
		UIS.MouseIconEnabled = false
		table.insert(cursorConns, game:GetService("RunService").RenderStepped:Connect(function()
			if not cursorImg then return end
			local m = UIS:GetMouseLocation() - inset
			cursorImg.AnchorPoint = Vector2.new(0, 0)
			cursorImg.Position = UDim2.fromOffset(m.X, m.Y)
			cursorImg.ImageTransparency = 0
		end))
	else
		cursorImg.ImageTransparency = 1
		if UIS.MouseEnabled then UIS.MouseIconEnabled = true end
	end
	if UIS.TouchEnabled then
		cursorImg.AnchorPoint = Vector2.new(0.5, 0.5)
		cursorImg.ImageTransparency = 1
		local sc = Instance.new("UIScale")
		sc.Parent = cursorImg
		local function place(pos)
			cursorImg.Position = UDim2.fromOffset(pos.X, pos.Y - 30)
		end
		table.insert(cursorConns, UIS.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch or not cursorImg then return end
			place(input.Position)
			sc.Scale = 0.7
			tw(cursorImg, { ImageTransparency = 0 }, 0.1)
			tw(sc, { Scale = 1 }, 0.16)
		end))
		table.insert(cursorConns, UIS.InputChanged:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch or not cursorImg then return end
			place(input.Position)
		end))
		table.insert(cursorConns, UIS.InputEnded:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch or not cursorImg then return end
			tw(cursorImg, { ImageTransparency = 1 }, 0.18)
			tw(sc, { Scale = 0.7 }, 0.18)
		end))
	end
end

local function note(group, name, obj, row)
	if row and not obj._row then obj._row = row end
	table.insert(Hako._elements, { name = name, obj = obj, group = group })
	return obj
end

local function sameFinger(i, input)
	if input.UserInputType == Enum.UserInputType.Touch then return i == input end
	return i == input or i.UserInputType == Enum.UserInputType.MouseMovement
end

local dpiFollowers = {}
local function followDpi(fn)
	table.insert(dpiFollowers, fn)
	fn((Hako.DPIScale or 100) / 100)
end
local function dpiUIScale(parent)
	local sc = Instance.new("UIScale")
	sc.Parent = parent
	followDpi(function(k)
		if not sc.Parent then return false end
		sc.Scale = k
	end)
	return sc
end

local dragCleanups = setmetatable({}, { __mode = "k" })
local function drag(frame, handle, opts)
	opts = opts or {}
	handle.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if dragCleanups[frame] then return end
		local start, startTime = input.Position, os.clock()
		local from = frame.Position
		local target = from
		local moved = false
		local ghost
		local useGhost = opts.Ghost and Hako.DragGhost and gui
		local function cleanup()
			if ghost then ghost:Destroy() ghost = nil end
			if dragCleanups[frame] == cleanup then dragCleanups[frame] = nil end
		end
		dragCleanups[frame] = cleanup
		local move, up
		move = UIS.InputChanged:Connect(function(i)
			if not sameFinger(i, input) then return end
			local d = i.Position - start
			if not moved and opts.OnTap and d.Magnitude <= 8 then return end
			if not moved then
				moved = true
				if useGhost then
					ghost = mk("Frame", {
						BackgroundTransparency = 1, BorderSizePixel = 0, Corner = 5,
						Position = target, Size = frame.Size, AnchorPoint = frame.AnchorPoint, ZIndex = 60, Parent = gui,
					})
					local ghostScale = Instance.new("UIScale")
					ghostScale.Scale = (Hako.DPIScale or 100) / 100
					ghostScale.Parent = ghost
					local stroke = Instance.new("UIStroke")
					stroke.Color = ink.accent
					stroke.Thickness = 1
					stroke.Transparency = 0.25
					stroke.Parent = ghost
				end
			end
			target = UDim2.new(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y)
			if ghost then
				ghost.Position = target
			else
				frame.Position = target
			end
		end)
		up = UIS.InputEnded:Connect(function(i)
			if i ~= input then return end
			move:Disconnect() up:Disconnect()
			if not moved and opts.OnTap and os.clock() - startTime < 0.5 then
				cleanup()
				opts.OnTap()
				return
			end
			if ghost then frame.Position = target end
			cleanup()
			if opts.OnEnd then opts.OnEnd(target) end
		end)
	end)
end

local popupBack

local popupConn

local function closePopups()
	if popupConn then popupConn:Disconnect() popupConn = nil end
	if popupBack then popupBack:Destroy() popupBack = nil end
end

local function popup(anchor, w, h, side)
	closePopups()
	popupBack = mk("TextButton", {
		Name = "pop", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = gui,
	})
	popupBack.MouseButton1Click:Connect(closePopups)
	local p = mk("CanvasGroup", {
		BackgroundColor3 = ink.box, BorderSizePixel = 0, Stroke = ink.line, Corner = 4,
		Size = UDim2.fromOffset(w, h), ZIndex = 41, GroupTransparency = 1, Parent = popupBack,
	})
	local baseW, baseH = w, h
	local popScale = Instance.new("UIScale")
	popScale.Parent = p
	followDpi(function(k)
		if not popScale.Parent then return false end
		popScale.Scale = k
		w, h = baseW * k, baseH * k
	end)
	local function place()
		local a, as = anchor.AbsolutePosition, anchor.AbsoluteSize
		local vs = gui.AbsoluteSize
		local x, y
		if side == "Left" then
			x, y = a.X - w - 6, a.Y
		elseif side == "Right" then
			x, y = a.X + as.X + 6, a.Y
		else
			x, y = a.X, a.Y + as.Y + 4
		end
		x = math.clamp(x, 4, math.max(4, vs.X - w - 4))
		y = math.clamp(y, 4, math.max(4, vs.Y - h - 4))
		return Vector2.new(x, y)
	end
	new("TextButton", {
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = p,
	})
	local pos = place()
	p.Position = UDim2.fromOffset(pos.X, pos.Y + 6)
	tw(p, { GroupTransparency = 0, Position = UDim2.fromOffset(pos.X, pos.Y) }, 0.12)
	popupConn = game:GetService("RunService").RenderStepped:Connect(function()
		if not popupBack or not anchor.Parent then closePopups() return end
		local np = place()
		p.Position = UDim2.fromOffset(np.X, np.Y)
	end)
	return p
end

local function fire(obj, v)
	Hako.Flags[obj.Flag] = v
	if obj.Callback then task.spawn(obj.Callback, v) end
	if obj._cbs then for _, fn in ipairs(obj._cbs) do task.spawn(fn, v) end end
end

local function reg(obj)
	obj._cbs = {}
	function obj:OnChanged(fn) table.insert(obj._cbs, fn) end
	if obj.Flag then Hako._set[obj.Flag] = function(v) obj:Set(v, true) end end
	return obj
end

local function rowBase(parent, h)
	return mk("Frame", {
		BackgroundColor3 = ink.row, BorderSizePixel = 0, Corner = 3,
		Size = UDim2.new(1, 0, 0, h), LayoutOrder = #parent:GetChildren(), Parent = parent,
	})
end

local function miniSlider(parent, name, max, val, cb)
	local row = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Parent = parent })
	local t = label(row, name, 22, ink.dim)
	t.Size = UDim2.new(0, 16, 1, 0)
	local bar = mk("Frame", {
		BackgroundColor3 = ink.line, BorderSizePixel = 0, Corner = 2,
		Position = UDim2.new(0, 20, 0.5, -3), Size = UDim2.new(1, -76, 0, 6), Parent = row,
	})
	local fill = mk("Frame", { BackgroundColor3 = ink.accent, BorderSizePixel = 0, Corner = 2, Size = UDim2.fromScale(val / max, 1), Parent = bar })
	local num = label(row, tostring(val), 22, ink.text)
	num.Position = UDim2.new(1, -52, 0, 0) num.Size = UDim2.new(0, 52, 1, 0) num.TextXAlignment = Enum.TextXAlignment.Right
	local function setFromX(x)
		local f = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local v = math.floor(f * max + 0.5)
		fill.Size = UDim2.fromScale(v / max, 1) num.Text = tostring(v) cb(v)
	end
	bar.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		setFromX(input.Position.X)
		local move = UIS.InputChanged:Connect(function(i)
			if sameFinger(i, input) then setFromX(i.Position.X) end
		end)
		local up
		up = UIS.InputEnded:Connect(function(i) if i == input then move:Disconnect() up:Disconnect() end end)
	end)
	return { Set = function(v) fill.Size = UDim2.fromScale(v / max, 1) num.Text = tostring(math.floor(v)) end }
end

function Hako:Notify(text, dur)
	if type(text) == "table" then
		local tt = text.Title and (text.Title .. "  ") or ""
		dur = text.Time or text.Duration or dur
		text = tt .. (text.Text or text.Description or text.Content or "")
	end
	if not gui then return end
	local holder = gui:FindFirstChild("notes")
	if not holder then return end
	local n = mk("CanvasGroup", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 30), GroupTransparency = 1, ZIndex = 90, Parent = holder,
	})
	local inner = mk("Frame", {
		BackgroundColor3 = ink.box, BorderSizePixel = 0, Stroke = ink.line, Corner = 4,
		Size = UDim2.fromScale(1, 1), Parent = n,
	})
	local nbar = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Corner = 2, Position = UDim2.fromOffset(3, 5), Size = UDim2.fromOffset(3, 20), Parent = inner })
	accentGradient(nbar)
	local l = label(inner, text, 30)
	l.Position = UDim2.fromOffset(10, 0)
	local from = Hako.NotifyFrom or "Right"
	local dx, dy = 0, 0
	if from == "Right" then dx = 56
	elseif from == "Left" then dx = -56
	elseif from == "Top" then dy = -36
	elseif from == "Bottom" then dy = 36 end
	inner.Position = UDim2.fromOffset(dx, dy)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.94
	sc.Parent = inner
	TS:Create(inner, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 0) }):Play()
	TS:Create(sc, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	tw(n, { GroupTransparency = 0 }, 0.18)
	task.delay(dur or 3, function()
		if not n.Parent then return end
		TS:Create(inner, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Position = UDim2.fromOffset(dx, dy) }):Play()
		tw(n, { GroupTransparency = 1 }, 0.22)
		task.delay(0.24, function()
			if not n.Parent then return end
			TS:Create(n, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 0, 0) }):Play()
			task.delay(0.2, function() if n.Parent then n:Destroy() end end)
		end)
	end)
end

local Group = {}
Group.__index = Group
local Tab = {}
Tab.__index = Tab
local Win = {}
Win.__index = Win

function Group:Toggle(text, cfg)
	cfg = cfg or {}
	local obj = { Flag = cfg.Flag or text, Value = cfg.Default or false, Callback = cfg.Callback }
	local row = rowBase(self.holder, 26)
	local box = mk("TextButton", {
		BackgroundColor3 = ink.line, BorderSizePixel = 0, Corner = 8, Text = "", AutoButtonColor = false,
		Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(30, 16), Parent = row,
	})
	local knob = mk("Frame", {
		BackgroundColor3 = ink.text, BorderSizePixel = 0, Corner = 6, Active = false,
		Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(12, 12), Parent = box,
	})
	local t = label(row, text, 26) t.Position = UDim2.fromOffset(42, 0)
	local tgrad = accentGradient(box)
	function obj:Set(v, silent)
		obj.Value = v and true or false
		tgrad.Enabled = obj.Value
		tw(box, { BackgroundColor3 = obj.Value and Color3.fromRGB(255, 255, 255) or ink.line }, 0.12)
		tw(knob, { Position = obj.Value and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2) }, 0.12)
		if not silent then fire(obj, obj.Value) else Hako.Flags[obj.Flag] = obj.Value end
	end
	themeRefresh(function() box.BackgroundColor3 = obj.Value and Color3.fromRGB(255, 255, 255) or ink.line end)
	obj._row = row obj._ax = 0
	function obj:AddColorPicker(name, c) return attach.color(row, obj, name, c) end
	function obj:AddKeyPicker(name, c) return attach.key(row, obj, name, c) end
	local hit = mk("TextButton", {
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.new(1, -90, 1, 0), ZIndex = 5, Parent = row,
	})
	hit.MouseButton1Click:Connect(function() obj:Set(not obj.Value) end)
	box.MouseButton1Click:Connect(function() obj:Set(not obj.Value) end)
	obj:Set(obj.Value, true)
	return note(self, text, reg(obj), row)
end

function Group:Slider(text, cfg)
	cfg = cfg or {}
	local obj = { Flag = cfg.Flag or text, Value = cfg.Default or cfg.Min or 0, Callback = cfg.Callback }
	local min, max = cfg.Min or 0, cfg.Max or 100
	local dec = cfg.Decimals or 0
	local row = rowBase(self.holder, 44)
	local t = label(row, text, 20) t.Position = UDim2.fromOffset(6, 1)
	local num = mk("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.new(1, -66, 0, 1), Size = UDim2.new(0, 60, 0, 20),
		Font = Enum.Font.Code, Text = "", TextColor3 = ink.accent, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = true, Parent = row,
	})
	num.Position = UDim2.new(1, -66, 0, 1) num.Size = UDim2.new(0, 60, 0, 20) num.TextXAlignment = Enum.TextXAlignment.Right
	local bar = mk("Frame", {
		BackgroundColor3 = ink.line, BorderSizePixel = 0, Corner = 2,
		Position = UDim2.new(0, 6, 0, 28), Size = UDim2.new(1, -12, 0, 7), Parent = row,
	})
	local fill = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Corner = 2, Parent = bar })
	accentGradient(fill)
	local knob = mk("Frame", {
		BackgroundColor3 = ink.text, BorderSizePixel = 0, Corner = 5, Stroke = ink.bg,
		Size = UDim2.fromOffset(11, 11), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Parent = bar,
	})
	local function show()
		local f = (obj.Value - min) / (max - min)
		if obj._drag then fill.Size = UDim2.fromScale(math.clamp(f, 0, 1), 1) knob.Position = UDim2.new(math.clamp(f, 0, 1), 0, 0.5, 0)
		else tw(fill, { Size = UDim2.fromScale(math.clamp(f, 0, 1), 1) }, 0.1) tw(knob, { Position = UDim2.new(math.clamp(f, 0, 1), 0, 0.5, 0) }, 0.1) end
		if not num:IsFocused() then
			num.Text = cfg.FormatDisplayValue and cfg.FormatDisplayValue(obj.Value) or ((cfg.Prefix or "") .. string.format("%." .. dec .. "f", obj.Value) .. (cfg.Suffix or ""))
		end
	end
	num.FocusLost:Connect(function(enter)
		if enter then local v = tonumber(num.Text) if v then obj:Set(v) end end
		show()
	end)
	function obj:Set(v, silent)
		v = tonumber(v)
		if not v then return end
		obj.Value = math.clamp(v, min, max)
		show()
		if not silent then fire(obj, obj.Value) else Hako.Flags[obj.Flag] = obj.Value end
	end
	bar.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		obj._drag = true
		local function fromX(x)
			local f = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			local raw = min + f * (max - min)
			local step = cfg.Step or 10 ^ -dec
			obj:Set(math.floor(raw / step + 0.5) * step)
		end
		fromX(input.Position.X)
		local move = UIS.InputChanged:Connect(function(i)
			if sameFinger(i, input) then fromX(i.Position.X) end
		end)
		local up
		up = UIS.InputEnded:Connect(function(i) if i == input then move:Disconnect() up:Disconnect() obj._drag = false end end)
	end)
	obj:Set(obj.Value, true)
	return note(self, text, reg(obj), row)
end

function Group:Button(text, cfg)
	if type(cfg) == "function" then cfg = { Callback = cfg } end
	cfg = cfg or {}
	local row = rowBase(self.holder, 26)
	local obj = {}
	local b = mk("TextButton", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.Code,
		Text = text, TextColor3 = cfg.Risky and Color3.fromRGB(230, 70, 55) or ink.text, TextSize = 13, Parent = row,
	})
	hover(row, ink.row, Color3.fromRGB(40, 40, 40))
	local armed = false
	b.MouseButton1Click:Connect(function()
		if cfg.Double and not armed then
			armed = true b.Text = "sure?"
			task.delay(2, function() armed = false b.Text = text end)
			return
		end
		armed = false b.Text = text
		if cfg.Callback then cfg.Callback() end
	end)
	function obj:SetVisible(v)
		row.Visible = v and true or false
	end
	function obj:AddButton(text2, cb2)
		b.Size = UDim2.new(0.5, -2, 1, 0)
		local b2 = mk("TextButton", {
			BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Position = UDim2.new(0.5, 2, 0, 0),
			Size = UDim2.new(0.5, -2, 1, 0), Font = Enum.Font.Code, Text = text2,
			TextColor3 = ink.text, TextSize = 13, Parent = row,
		})
		b2.MouseButton1Click:Connect(function() if cb2 then cb2() end end)
		return b2
	end
	return note(self, text, obj, row)
end

function Group:Divider()
	local frame = mk("Frame", { BackgroundColor3 = ink.line, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), LayoutOrder = #self.holder:GetChildren(), Parent = self.holder })
	local obj = { _row = frame }
	function obj:SetVisible(v) frame.Visible = v and true or false end
	return obj
end

function Group:Depbox()
	local holder = mk("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = self.holder,
	})
	mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = holder
	local dep = setmetatable({ holder = holder, _tab = self._tab, _title = self._title, _side = self._side }, Group)
	function dep:SetupDependency(deps)
		if deps and deps[1] and type(deps[1]) ~= "table" then deps = { deps } end
		local function check()
			local ok = true
			for _, d in ipairs(deps or {}) do
				if d[1].Value ~= d[2] then ok = false break end
			end
			holder.Visible = ok
		end
		for _, d in ipairs(deps or {}) do
			if d[1].OnChanged then d[1]:OnChanged(check) end
		end
		check()
	end
	return dep
end
function Group:Paragraph(title, content)
	local row = rowBase(self.holder, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	local t = label(row, title, 18, ink.text) t.Position = UDim2.fromOffset(6, 2)
	local c = mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 20), Size = UDim2.new(1, -12, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Font = Enum.Font.Code, Text = content,
		TextColor3 = ink.dim, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
	})
	mk("UIPadding", { PaddingBottom = UDim.new(0, 6) }).Parent = row
	return { _text = c, SetText = function(_, s) c.Text = s end }
end

function Group:Code(text)
	local row = rowBase(self.holder, 64)
	return mk("TextBox", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4),
		Font = Enum.Font.Code, Text = text, TextColor3 = ink.dim, TextSize = 12, MultiLine = true,
		TextEditable = false, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Parent = row,
	})
end

function Group:Label(text, wrap)
	local row = rowBase(self.holder, wrap and 0 or 20)
	if wrap then row.AutomaticSize = Enum.AutomaticSize.Y end
	local l = label(row, text, 18, ink.dim)
	l.Position = UDim2.fromOffset(6, 1)
	if wrap then
		l.Size = UDim2.new(1, -12, 0, 0) l.AutomaticSize = Enum.AutomaticSize.Y l.TextWrapped = true
		mk("UIPadding", { PaddingBottom = UDim.new(0, 4) }).Parent = row
	end
	local obj = { _row = row, _ax = 0 }
	function obj:SetText(s) l.Text = s end
	function obj:AddColorPicker(name, c) return attach.color(row, obj, name, c) end
	function obj:AddKeyPicker(name, c) return attach.key(row, obj, name, c) end
	return note(self, text, obj, row)
end

function Group:Input(text, cfg)
	cfg = cfg or {}
	local obj = { Flag = cfg.Flag or text, Value = cfg.Default or "", Callback = cfg.Callback }
	local row = rowBase(self.holder, 44)
	local t = label(row, text, 20) t.Position = UDim2.fromOffset(6, 1)
	local box = mk("TextBox", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
		Position = UDim2.new(0, 6, 0, 21), Size = UDim2.new(1, -12, 0, 19),
		Font = Enum.Font.Code, Text = obj.Value, PlaceholderText = cfg.Placeholder or "",
		TextColor3 = ink.text, PlaceholderColor3 = ink.dim, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Parent = row,
	})
	function obj:Set(v, silent)
		local s = tostring(v)
		if cfg.Numeric then s = s:gsub("[^%d%.%-]", "") end
		if cfg.MaxLength and #s > cfg.MaxLength then s = s:sub(1, cfg.MaxLength) end
		obj.Value = s
		obj._silentSet = true
		box.Text = s
		obj._silentSet = false
		if not silent then fire(obj, obj.Value) else Hako.Flags[obj.Flag] = obj.Value end
	end
	if cfg.Finished then
		box.FocusLost:Connect(function(enter) if enter then obj:Set(box.Text) end end)
	else
		box:GetPropertyChangedSignal("Text"):Connect(function()
			if obj._silentSet then return end
			local s = box.Text
			if cfg.Numeric then s = s:gsub("[^%d%.%-]", "") end
			if cfg.MaxLength and #s > cfg.MaxLength then s = s:sub(1, cfg.MaxLength) end
			if s ~= box.Text then box.Text = s return end
			obj.Value = s Hako.Flags[obj.Flag] = s
			if obj.Callback then task.spawn(obj.Callback, s) end
			if obj._cbs then for _, fn in ipairs(obj._cbs) do task.spawn(fn, s) end end
		end)
		box.FocusLost:Connect(function() if box.Text ~= obj.Value then obj:Set(box.Text) end end)
	end
	Hako.Flags[obj.Flag] = obj.Value
	return note(self, text, reg(obj), row)
end
local function cfgPath(name) return Hako.Folder .. "/" .. name .. ".json" end
local function trimName(name)
	if type(name) ~= "string" then return nil end
	return name:gsub("^%s+", ""):gsub("%s+$", "")
end
local function badConfigName(name) return name:find("[/\\]") ~= nil end
local function themesDir() return Hako.ThemesFolder or (Hako.Folder .. "/themes") end
local function themePath(name) return themesDir() .. "/" .. name .. ".json" end
local function ensureDir(path)
	if not isfolder or not makefolder then return end
	local cur = ""
	for seg in path:gmatch("[^/]+") do
		cur = cur == "" and seg or (cur .. "/" .. seg)
		if not isfolder(cur) then makefolder(cur) end
	end
end

Hako._buttons = {}
Hako._panels = {}
Hako._configName = "default"
local layoutData = { buttons = {}, panels = {}, notify = nil, ui = {} }
local layoutLoaded = false

local function readConfig(name)
	if not readfile or type(name) ~= "string" then return nil end
	local ok, raw = pcall(readfile, cfgPath(name))
	if not ok or not raw then return nil end
	local ok2, decoded = pcall(function() return Http:JSONDecode(raw) end)
	if ok2 and type(decoded) == "table" then return decoded end
	return nil
end

local function loadLayout()
	if layoutLoaded then return end
	layoutLoaded = true
	local decoded = readConfig(Hako._configName)
	if decoded then
		layoutData.buttons = decoded.__buttons or {}
		layoutData.panels = decoded.__panels or {}
		layoutData.notify = decoded.__notify
		layoutData.ui = decoded.__ui or {}
		if layoutData.notify then
			Hako.NotifyAnchor = Vector2.new(layoutData.notify.ax or 1, layoutData.notify.ay or 0)
			Hako.NotifyOffset = Vector2.new(layoutData.notify.x or -10, layoutData.notify.y or 10)
			if layoutData.notify.from then Hako.NotifyFrom = layoutData.notify.from end
		end
	end
end

local function applyNotifyPos()
	if not gui then return end
	local holder = gui:FindFirstChild("notes")
	if not holder then return end
	holder.AnchorPoint = Hako.NotifyAnchor
	holder.Position = UDim2.new(Hako.NotifyAnchor.X, Hako.NotifyOffset.X, Hako.NotifyAnchor.Y, Hako.NotifyOffset.Y)
	local layout = holder:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.VerticalAlignment = Hako.NotifyAnchor.Y >= 0.5 and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top
		layout.HorizontalAlignment = Hako.NotifyAnchor.X >= 0.5 and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left
	end
end

local function setUi(key, value)
	layoutData.ui[key] = value
end

local function applyUi()
	local ui = layoutData.ui or {}
	if ui.fontId and ui.fontId:match("^https?://") then Hako:SetFontFromUrl(ui.fontId) elseif ui.fontId and ui.fontId ~= "" then Hako:SetFont(ui.fontId) elseif ui.font then Hako:SetFont(ui.font) end
	if ui.textScale then Hako:SetTextScale(ui.textScale) end
	if ui.cornerScale then Hako:SetCornerScale(ui.cornerScale) end
	if ui.strokeScale then Hako:SetStrokeScale(ui.strokeScale) end
	if ui.accentSpeed then Hako.AccentSpeed = ui.accentSpeed end
	if ui.transparency then Hako.WindowTransparency = ui.transparency end
	if ui.cursor then Hako:SetCursor(ui.cursor) end
	if ui.dragSmooth ~= nil then Hako.DragSmooth = ui.dragSmooth end
	if ui.dragGhost ~= nil then Hako.DragGhost = ui.dragGhost end
	if ui.glow ~= nil then Hako:SetGlow(ui.glow) end
	if ui.dpi and Hako.SetDPIScale then Hako:SetDPIScale(ui.dpi) end
	local win = Hako._wins[#Hako._wins]
	if win then
		if ui.tabPos then win:SetTabPosition(ui.tabPos, true) end
		if ui.bgImage ~= nil or ui.bgTrans ~= nil then win:SetBackground(ui.bgImage, ui.bgTrans) end
		if win._open then win.frame.GroupTransparency = Hako.WindowTransparency end
	end
	if ui.watermark and ui.watermark.visible and Hako.Watermark then
		Hako:Watermark()
	end
end

function Hako:SetNotifyPosition(ax, ay, x, y)
	Hako.NotifyAnchor = Vector2.new(ax, ay)
	Hako.NotifyOffset = Vector2.new(x, y)
	applyNotifyPos()
	layoutData.notify = { ax = ax, ay = ay, x = x, y = y, from = Hako.NotifyFrom }
end

function Hako:SetNotifyFrom(dir)
	Hako.NotifyFrom = dir
	layoutData.notify = layoutData.notify or { ax = Hako.NotifyAnchor.X, ay = Hako.NotifyAnchor.Y, x = Hako.NotifyOffset.X, y = Hako.NotifyOffset.Y }
	layoutData.notify.from = dir
end

function Group:Dropdown(text, cfg)
	cfg = cfg or {}
	local multi = cfg.Multi or false
	local obj = { Flag = cfg.Flag or text, Callback = cfg.Callback, Options = cfg.Values or {} }
	local function optName(entry)
		if type(entry) == "table" then return entry.Name or entry.Value or entry[1] end
		return entry
	end
	local function optIcon(entry)
		if type(entry) == "table" and entry.Icon then return entry.Icon end
		if cfg.Icons then return cfg.Icons[optName(entry)] end
		return nil
	end
	local function iconFor(name)
		for _, entry in ipairs(obj.Options) do
			if optName(entry) == name then return optIcon(entry) end
		end
		return cfg.Icons and cfg.Icons[name] or nil
	end
	obj.Value = cfg.Default or (multi and {} or (cfg.AllowNull and nil or optName(obj.Options[1])))
	local row = rowBase(self.holder, 44)
	local t = label(row, text, 20) t.Position = UDim2.fromOffset(6, 1)
	local btn = mk("TextButton", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
		Position = UDim2.new(0, 6, 0, 21), Size = UDim2.new(1, -12, 0, 19),
		Font = Enum.Font.Code, TextColor3 = ink.text, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
	})
	btn.Text = ""
	local btnIcon = mk("ImageLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(15, 15),
		ScaleType = Enum.ScaleType.Fit, Visible = false, Parent = btn,
	})
	local btnText = mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.new(0, 6, 0, 0),
		Size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.Code, Text = "",
		TextColor3 = ink.text, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		Parent = btn,
	})
	local chev = mk("TextLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(14, 14), Font = Enum.Font.Code, Text = "v", TextColor3 = ink.dim, TextSize = 12, Parent = btn,
	})
	local function show()
		if multi then
			btnText.Text = #obj.Value > 0 and table.concat(obj.Value, ", ") or "..."
			btnIcon.Visible = false
			btnText.Position = UDim2.new(0, 6, 0, 0)
		else
			btnText.Text = tostring(obj.Value or (cfg.AllowNull and "None" or "..."))
			local icon = obj.Value and iconFor(obj.Value)
			if icon then
				btnIcon.Image = icon
				btnIcon.Visible = true
				btnText.Position = UDim2.new(0, 25, 0, 0)
			else
				btnIcon.Visible = false
				btnText.Position = UDim2.new(0, 6, 0, 0)
			end
		end
	end
	function obj:Set(v, silent)
		if cfg.AllowNull and not multi and v == "None" then v = nil end
		obj.Value = v show()
		if not silent then fire(obj, obj.Value) else Hako.Flags[obj.Flag] = obj.Value end
	end
	function obj:SetValues(list)
		obj.Options = list
		local names = {}
		for _, entry in ipairs(list) do table.insert(names, optName(entry)) end
		if not multi and obj.Value ~= nil and not table.find(names, obj.Value) then obj:Set(cfg.AllowNull and nil or names[1], true) end
		if multi then
			local keep = {}
			for _, v in ipairs(obj.Value) do if table.find(names, v) then table.insert(keep, v) end end
			obj:Set(keep, true)
		end
		show()
	end
	btn.MouseButton1Click:Connect(function()
		if popupBack then
			closePopups()
			tw(chev, { Rotation = 0 }, 0.15)
			return
		end
		tw(chev, { Rotation = 180 }, 0.15)
		if cfg.SpecialType == "Player" then
			local list = {}
			for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
				if not (cfg.ExcludeLocalPlayer and pl == plr) then table.insert(list, pl.Name) end
			end
			obj.Options = list
		elseif cfg.SpecialType == "Team" then
			local list = {}
			for _, t in ipairs(game:GetService("Teams"):GetTeams()) do table.insert(list, t.Name) end
			obj.Options = list
		end
		local searchable = cfg.Searchable
		local opts = obj.Options
		if cfg.AllowNull and not multi then
			opts = { "None" }
			for _, v in ipairs(obj.Options) do table.insert(opts, v) end
		end
		local h = math.min(#opts * 22 + 8 + (searchable and 26 or 0), 216)
		local p = popup(btn, btn.AbsoluteSize.X / ((Hako.DPIScale or 100) / 100), h)
		local top = 0
		local search
		if searchable then
			top = 26
			search = mk("TextBox", {
				BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
				Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 20),
				Font = Enum.Font.Code, Text = "", PlaceholderText = "search", TextColor3 = ink.text,
				PlaceholderColor3 = ink.dim, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
				ClearTextOnFocus = false, Parent = p,
			})
			new("UIPadding", { PaddingLeft = UDim.new(0, 6) }).Parent = search
		end
		local scroll = mk("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3,
			ScrollBarImageColor3 = ink.accent, Parent = p,
		})
		mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = scroll
		mk("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }).Parent = scroll
		local optBtns = {}
		for _, entry in ipairs(opts) do
			local name = optName(entry)
			local icon = optIcon(entry)
			local on = multi and table.find(obj.Value, name) or obj.Value == name
			local o = mk("TextButton", {
				BackgroundColor3 = on and ink.row or ink.box, BorderSizePixel = 0, Corner = 3,
				Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.Code, Text = "",
				TextColor3 = on and ink.accent or ink.text, TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left, Parent = scroll,
			})
			o.Name = name
			if icon then
				mk("ImageLabel", {
					BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(15, 15),
					ScaleType = Enum.ScaleType.Fit, Image = icon, Parent = o,
				})
			end
			local oText = mk("TextLabel", {
				BackgroundTransparency = 1, Position = UDim2.new(0, icon and 25 or 6, 0, 0),
				Size = UDim2.new(1, icon and -29 or -10, 1, 0), Font = Enum.Font.Code, Text = name,
				TextColor3 = on and ink.accent or ink.text, TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left, Parent = o,
			})
			oText.Name = "Text"
			table.insert(optBtns, o)
			o.MouseButton1Click:Connect(function()
				if cfg.AllowNull and not multi and name == "None" then obj:Set(nil)
				elseif multi then
					local i = table.find(obj.Value, name)
					if i then table.remove(obj.Value, i) else table.insert(obj.Value, name) end
					obj:Set(obj.Value)
				else
					obj:Set(name)
				end
				for _, b in ipairs(optBtns) do
					local bon = multi and table.find(obj.Value, b.Name) or obj.Value == b.Name
					b.BackgroundColor3 = bon and ink.row or ink.box
					b.TextColor3 = bon and ink.accent or ink.text
					local bl = b:FindFirstChild("Text")
					if bl then bl.TextColor3 = bon and ink.accent or ink.text end
				end
			end)
		end
		if search then
			search:GetPropertyChangedSignal("Text"):Connect(function()
				local q = search.Text:lower()
				for _, o in ipairs(optBtns) do o.Visible = q == "" or o.Name:lower():find(q, 1, true) ~= nil end
				scroll.CanvasPosition = Vector2.new(0, 0)
			end)
		end
		for i, o in ipairs(optBtns) do
			local on = multi and table.find(obj.Value, o.Name) or obj.Value == o.Name
				or (cfg.AllowNull and not multi and obj.Value == nil and o.Name == "None")
			if on then
				local y = 4 + (i - 1) * 22
				local view = h - top
				local maxY = math.max(0, #optBtns * 22 + 6 - view)
				local target = math.clamp(y - view / 2 + 10, 0, maxY)
				task.defer(function() if scroll.Parent then scroll.CanvasPosition = Vector2.new(0, target) end end)
				break
			end
		end
	end)
	obj:Set(obj.Value, true)
	return note(self, text, reg(obj), row)
end

local function pointer(frame, cb)
	frame.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		cb(input.Position.X - frame.AbsolutePosition.X, input.Position.Y - frame.AbsolutePosition.Y)
		local move = UIS.InputChanged:Connect(function(i)
			if sameFinger(i, input) then
				cb(i.Position.X - frame.AbsolutePosition.X, i.Position.Y - frame.AbsolutePosition.Y)
			end
		end)
		local up
		up = UIS.InputEnded:Connect(function(i) if i == input then move:Disconnect() up:Disconnect() end end)
	end)
end

local openPicker

local function makeColor(cfg)
	local obj = { Flag = cfg.Flag, Value = cfg.Default or Color3.fromRGB(255, 255, 255), Callback = cfg.Callback, Side = cfg.Side }
	obj.Transparency = cfg.Transparency
	obj.Gradient = nil
	local sw
	local function syncFlags()
		Hako.Flags[obj.Flag] = obj.Value
		if obj.Flag then Hako.Flags[obj.Flag .. "Transparency"] = obj.Transparency end
		if obj.Flag then Hako.Flags[obj.Flag .. "Gradient"] = obj.Gradient end
	end
	function obj:Set(v, silent)
		if type(v) == "table" and #v == 3 and type(v[1]) == "number" then v = Color3.fromRGB(v[1], v[2], v[3]) end
		if typeof(v) ~= "Color3" then return end
		obj.Value = v
		if sw and sw.Parent then
			sw.BackgroundColor3 = v
			local gr = sw:FindFirstChildOfClass("UIGradient") if gr then gr.Enabled = false end
		end
		syncFlags()
		if not silent then fire(obj, obj.Value) end
	end
	function obj:SetRGB(v) obj:Set(v) end
	function obj:SetGradient(g, silent)
		obj.Gradient = g
		if g then obj.Value = g.From end
		if sw and sw.Parent then
			local gr = sw:FindFirstChildOfClass("UIGradient")
			if g and gr then
				local ks = {}
				for _, st in ipairs(g.Stops or {}) do table.insert(ks, ColorSequenceKeypoint.new(math.clamp(st.Offset, 0, 1), st.Color)) end
				if #ks >= 2 then gr.Color = ColorSequence.new(ks) gr.Rotation = g.Rotation or 0 gr.Enabled = true sw.BackgroundColor3 = Color3.fromRGB(255, 255, 255) end
			elseif gr then
				gr.Enabled = false sw.BackgroundColor3 = obj.Value
			end
		end
		syncFlags()
		if not silent and obj.Callback then task.spawn(obj.Callback, obj.Value) end
		if not silent and obj._cbs then for _, fn in ipairs(obj._cbs) do task.spawn(fn, obj.Value) end end
	end
	function obj:OpenPicker(anchor) openPicker(obj, anchor) end
	obj._makeSwatch = function(parent, pos, size)
		sw = mk("TextButton", {
			BackgroundColor3 = obj.Value, BorderSizePixel = 0, Corner = 3, Stroke = ink.line, Text = "",
			Position = pos, Size = size, Parent = parent,
		})
		new("UIGradient", { Enabled = false }).Parent = sw
		sw.MouseButton1Click:Connect(function()
			if popupBack then closePopups() return end
			openPicker(obj, sw)
		end)
		obj._sw = sw
		return sw
	end
	reg(obj)
	if obj.Flag then
		Hako._grad[obj.Flag] = function(g) obj:SetGradient(g, true) end
		Hako._set[obj.Flag .. "Transparency"] = function(v) obj.Transparency = v end
	end
	syncFlags()
	return obj
end

function openPicker(obj, anchor)
	local p = popup(anchor, 216, obj.Transparency ~= nil and 290 or 270, obj.Side)
	local h, s, v = obj.Value:ToHSV()
	local alpha = 1 - (obj.Transparency or 0)
	local gradOn = true
	local solid = obj.Gradient == nil
	local rot = 0
	local stops = {}
	local function stopAt(o, col)
		local sh, ss, sv = col:ToHSV()
		return { o = o, h = sh, s = ss, v = sv }
	end
	if obj.Gradient and obj.Gradient.Stops then
		for _, st in ipairs(obj.Gradient.Stops) do table.insert(stops, stopAt(st.Offset, st.Color)) end
		rot = obj.Gradient.Rotation or 0
	elseif obj.Gradient and obj.Gradient.From then
		table.insert(stops, stopAt(0, obj.Gradient.From))
		table.insert(stops, stopAt(1, obj.Gradient.To))
		rot = obj.Gradient.Rotation or 0
	else
		table.insert(stops, stopAt(0, obj.Value))
		table.insert(stops, stopAt(1, obj.Value))
	end
	local sel = 1
	if gradOn then h, s, v = stops[1].h, stops[1].s, stops[1].v end
	local function sortedStops()
		local cp = {}
		for _, st in ipairs(stops) do table.insert(cp, st) end
		table.sort(cp, function(a, b) return a.o < b.o end)
		return cp
	end
	local function buildGradient()
		local ks, out = {}, {}
		for _, st in ipairs(sortedStops()) do
			table.insert(ks, ColorSequenceKeypoint.new(math.clamp(st.o, 0, 1), Color3.fromHSV(st.h, st.s, st.v)))
			table.insert(out, { Offset = st.o, Color = Color3.fromHSV(st.h, st.s, st.v) })
		end
		return { Stops = out, Rotation = rot, From = out[1].Color, To = out[#out].Color }, ColorSequence.new(ks)
	end
	local svBase = mk("Frame", { BackgroundColor3 = Color3.fromHSV(h, 1, 1), BorderSizePixel = 0, Position = UDim2.fromOffset(8, 76), Size = UDim2.fromOffset(200, 118), Parent = p })
	local ov1 = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = svBase })
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }).Parent = ov1
	local ov2 = mk("Frame", { BackgroundColor3 = Color3.fromRGB(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = svBase })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(0, 0, 0)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }).Parent = ov2
	local dot = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Corner = 4, Stroke = ink.bg, Size = UDim2.fromOffset(9, 9), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 43, Parent = svBase })
	local hueBar = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Position = UDim2.fromOffset(8, 200), Size = UDim2.fromOffset(200, 12), Parent = p })
	new("UIGradient", { Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)), ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
		ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)), ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
		ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)), ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
	}) }).Parent = hueBar
	local hueDot = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Size = UDim2.fromOffset(3, 14), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 43, Parent = hueBar })
	local alphaBar, alphaDot
	if obj.Transparency ~= nil then
		alphaBar = mk("Frame", { BackgroundColor3 = Color3.fromHSV(h, s, v), BorderSizePixel = 0, Position = UDim2.fromOffset(8, 218), Size = UDim2.fromOffset(200, 12), Parent = p })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }).Parent = alphaBar
		alphaDot = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Size = UDim2.fromOffset(3, 14), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 43, Parent = alphaBar })
	end
	local yInputs = obj.Transparency ~= nil and 238 or 218
	local hexBox = mk("TextBox", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line, Position = UDim2.fromOffset(8, yInputs),
		Size = UDim2.fromOffset(76, 20), Font = Enum.Font.Code, Text = "", TextColor3 = ink.text, TextSize = 12,
		ClearTextOnFocus = false, Parent = p,
	})
	local rgbBoxes = {}
	for i = 1, 3 do
		local b = mk("TextBox", {
			BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
			Position = UDim2.fromOffset(90 + (i - 1) * 40, yInputs), Size = UDim2.fromOffset(36, 20),
			Font = Enum.Font.Code, Text = "", TextColor3 = ink.text, TextSize = 12, ClearTextOnFocus = false, Parent = p,
		})
		rgbBoxes[i] = b
	end
	local gradUI = {}
	local function current() return h, s, v end
	local function apply()
		if solid then
			for _, st in ipairs(stops) do st.h, st.s, st.v = h, s, v end
			obj:Set(Color3.fromHSV(h, s, v))
		elseif gradOn then
			local st = stops[sel]
			if st then st.h, st.s, st.v = h, s, v end
			local g = buildGradient()
			obj:SetGradient(g)
		else
			obj:Set(Color3.fromHSV(h, s, v))
		end
		if obj.Transparency ~= nil then obj.Transparency = 1 - alpha Hako.Flags[obj.Flag .. "Transparency"] = obj.Transparency end
	end
	local function refresh()
		local ch, cs, cv = current()
		h, s, v = ch, cs, cv
		local col = Color3.fromHSV(ch, cs, cv)
		svBase.BackgroundColor3 = Color3.fromHSV(ch, 1, 1)
		dot.Position = UDim2.fromScale(cs, 1 - cv)
		hueDot.Position = UDim2.fromScale(ch, 0.5)
		if alphaBar then alphaBar.BackgroundColor3 = col alphaDot.Position = UDim2.fromScale(alpha, 0.5) end
		if not hexBox:IsFocused() then hexBox.Text = "#" .. col:ToHex() end
		for i, comp in ipairs({ col.R, col.G, col.B }) do
			if not rgbBoxes[i]:IsFocused() then rgbBoxes[i].Text = tostring(math.floor(comp * 255 + 0.5)) end
		end
		if gradUI.refresh then gradUI.refresh() end
	end
	pointer(svBase, function(x, y)
		s = math.clamp(x / svBase.AbsoluteSize.X, 0, 1)
		v = 1 - math.clamp(y / svBase.AbsoluteSize.Y, 0, 1)
		apply() refresh()
	end)
	pointer(hueBar, function(x)
		h = math.clamp(x / hueBar.AbsoluteSize.X, 0, 1)
		apply() refresh()
	end)
	if alphaBar then
		pointer(alphaBar, function(x)
			alpha = math.clamp(x / alphaBar.AbsoluteSize.X, 0, 1)
			apply() refresh()
		end)
	end
	hexBox.FocusLost:Connect(function(enter)
		if enter then
			local ok, col = pcall(Color3.fromHex, hexBox.Text)
			if ok and col then h, s, v = col:ToHSV() apply() end
		end
		refresh()
	end)
	for i = 1, 3 do
		local idx = i
		rgbBoxes[idx].FocusLost:Connect(function(enter)
			if enter then
				local col = Color3.fromHSV(h, s, v)
				local parts = { math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5) }
				parts[idx] = math.clamp(tonumber(rgbBoxes[idx].Text) or parts[idx], 0, 255)
				h, s, v = Color3.fromRGB(parts[1], parts[2], parts[3]):ToHSV()
				apply()
			end
			refresh()
		end)
	end
	local gy = 6
	local gl = label(p, "Gradient", 20, ink.text) gl.Position = UDim2.fromOffset(8, gy) gl.Size = UDim2.fromOffset(70, 20)
	local delBtn = mk("TextButton", {
		BackgroundColor3 = ink.row, BorderSizePixel = 0, Corner = 3, Text = "x", Font = Enum.Font.Code,
		TextColor3 = ink.dim, TextSize = 11, Position = UDim2.fromOffset(184, gy + 1), Size = UDim2.fromOffset(24, 18),
		Visible = false, Parent = p,
	})
	local barArea = mk("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, gy + 22), Size = UDim2.fromOffset(200, 38), Parent = p })
	local gBar = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Corner = 3, Stroke = ink.line, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 15), Parent = barArea })
	local gGrad = new("UIGradient", {}) gGrad.Parent = gBar
	local handles = {}
	local function lerpCol(a, b, f)
		return Color3.new(a.R + (b.R - a.R) * f, a.G + (b.G - a.G) * f, a.B + (b.B - a.B) * f)
	end
	local function colAt(o)
		local ss = sortedStops()
		if o <= ss[1].o then return Color3.fromHSV(ss[1].h, ss[1].s, ss[1].v) end
		if o >= ss[#ss].o then return Color3.fromHSV(ss[#ss].h, ss[#ss].s, ss[#ss].v) end
		for i = 1, #ss - 1 do
			local a, b = ss[i], ss[i + 1]
			if o >= a.o and o <= b.o then
				local f = (o - a.o) / math.max(0.001, b.o - a.o)
				return lerpCol(Color3.fromHSV(a.h, a.s, a.v), Color3.fromHSV(b.h, b.s, b.v), f)
			end
		end
	end
	local function buildHandles()
		for _, hd in ipairs(handles) do hd:Destroy() end
		handles = {}
		if not gradOn then return end
		for i, st in ipairs(stops) do
			local idx = i
			local hd = mk("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(st.o * 200 - 7, 0), Size = UDim2.fromOffset(14, 20), ZIndex = 44, Parent = barArea })
			local swb = mk("TextButton", {
				BackgroundColor3 = Color3.fromHSV(st.h, st.s, st.v), BorderSizePixel = 0, Corner = 3,
				Stroke = sel == idx and ink.accent or ink.bg, Text = "", AutoButtonColor = false,
				Size = UDim2.fromOffset(13, 13), ZIndex = 45, Parent = hd,
			})
			mk("Frame", { BackgroundColor3 = ink.text, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 13), Size = UDim2.fromOffset(2, 7), ZIndex = 44, Parent = hd })
			table.insert(handles, hd)
			swb.MouseButton1Click:Connect(function()
				sel = idx
				h, s, v = stops[idx].h, stops[idx].s, stops[idx].v
				refresh()
			end)
			swb.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				solid = false
				sel = idx
				local move, up
				move = UIS.InputChanged:Connect(function(ii)
					if not sameFinger(ii, input) then return end
					stops[idx].o = math.clamp((ii.Position.X - gBar.AbsolutePosition.X) / gBar.AbsoluteSize.X, 0, 1)
					hd.Position = UDim2.fromOffset(stops[idx].o * 200 - 7, 0)
					local _, seq = buildGradient()
					gGrad.Color = seq
					obj:SetGradient((buildGradient()))
				end)
				up = UIS.InputEnded:Connect(function(ii) if ii == input then move:Disconnect() up:Disconnect() end end)
			end)
		end
	end
	function gradUI.refresh()
		if not gradOn then delBtn.Visible = false return end
		local _, seq = buildGradient()
		gGrad.Color = seq
		buildHandles()
		delBtn.Visible = #stops > 2
	end
	gBar.InputBegan:Connect(function(input)
		if not gradOn then return end
		solid = false
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if #stops >= 10 then return end
		local o = math.clamp((input.Position.X - gBar.AbsolutePosition.X) / gBar.AbsoluteSize.X, 0, 1)
		local col = colAt(o)
		local nh, ns, nv = col:ToHSV()
		table.insert(stops, { o = o, h = nh, s = ns, v = nv })
		sel = #stops
		h, s, v = nh, ns, nv
		apply() refresh()
	end)
	delBtn.MouseButton1Click:Connect(function()
		if #stops <= 2 then return end
		table.remove(stops, sel)
		sel = 1
		h, s, v = stops[1].h, stops[1].s, stops[1].v
		apply() refresh()
	end)
	local rotRow = mk("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, yInputs + 26), Size = UDim2.new(1, -16, 0, 22), Parent = p })
	miniSlider(rotRow, "Rot", 360, rot, function(val) rot = val if gradOn then solid = false apply() end end)
	gradUI.refresh()
	refresh()
end

function Group:Color(text, cfg)
	cfg = cfg or {}
	cfg.Flag = cfg.Flag or text
	local obj = makeColor(cfg)
	local row = rowBase(self.holder, 26)
	local t = label(row, text, 26) t.Position = UDim2.fromOffset(6, 0)
	obj._makeSwatch(row, UDim2.new(1, -46, 0.5, -8), UDim2.fromOffset(40, 16))
	obj._row = row
	return note(self, text, obj, row)
end

local function attachBox(row, parent)
	if parent._abox then return parent._abox end
	local box = mk("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Parent = row,
	})
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }).Parent = box
	parent._abox = box
	parent._acount = 0
	return box
end

attach.color = function(row, parent, name, cfg)
	cfg = cfg or {}
	cfg.Flag = cfg.Flag or name
	local obj = makeColor(cfg)
	table.insert(Hako._elements, { name = name, obj = obj, group = {} })
	local box = attachBox(row, parent)
	parent._acount += 1
	local sw = obj._makeSwatch(box, UDim2.fromOffset(0, 0), UDim2.fromOffset(34, 16))
	sw.LayoutOrder = parent._acount
	return obj
end

local function keyName(k)
	if typeof(k) == "EnumItem" then return k.Name end
	return tostring(k)
end

local function toKey(k)
	if typeof(k) == "EnumItem" then return k end
	if k == "MB1" or k == "MouseButton1" then return Enum.UserInputType.MouseButton1 end
	if k == "MB2" or k == "MouseButton2" then return Enum.UserInputType.MouseButton2 end
	local ok, key = pcall(function() return Enum.KeyCode[k] end)
	return ok and key or Enum.KeyCode.Unknown
end

local function makeKey(cfg, parentToggle)
	local obj = { Flag = cfg.Flag, Callback = cfg.Callback, Mode = cfg.Mode or "Press", State = false }
	obj.Value = toKey(cfg.Default or "Unknown")
	local btn
	local function syncFlags() if obj.Flag then Hako.Flags[obj.Flag] = keyName(obj.Value) Hako.Flags[obj.Flag .. "Mode"] = obj.Mode end end
	function obj:GetState()
		if obj.Mode == "Always" then return true end
		return obj.State
	end
	function obj:Set(v, silent)
		if type(v) == "table" then
			obj.Value = toKey(v[1])
			if btn and btn.Parent then btn.Text = keyName(obj.Value) end
			if type(v[2]) == "string" then obj.Mode = v[2] obj.State = false end
			syncFlags()
			return
		end
		obj.Value = toKey(v)
		if btn and btn.Parent then btn.Text = keyName(obj.Value) end
		syncFlags()
	end
	obj.SetKey = obj.Set
	function obj:SetMode(m)
		obj.Mode = m obj.State = false syncFlags()
		if parentToggle and cfg.SyncToggleState then parentToggle:Set(false) end
	end
	function obj:OnClick(fn) obj._click = fn end
	local function press()
		if obj.Mode == "Press" then
			if obj.Callback then task.spawn(obj.Callback, true) end
			if obj._click then task.spawn(obj._click) end
		elseif obj.Mode == "Toggle" then
			obj.State = not obj.State
			if parentToggle and cfg.SyncToggleState then parentToggle:Set(obj.State) end
			if obj.Callback then task.spawn(obj.Callback, obj.State) end
			if obj._click and obj.State then task.spawn(obj._click) end
		elseif obj.Mode == "Hold" then
			obj.State = true
			if obj.Callback then task.spawn(obj.Callback, true) end
		end
	end
	local function release()
		if obj.Mode == "Hold" then
			obj.State = false
			if obj.Callback then task.spawn(obj.Callback, false) end
		end
	end
	UIS.InputBegan:Connect(function(input, gpe)
		if obj._listening then return end
		if btn and not btn.Parent then return end
		if typeof(obj.Value) == "EnumItem" and obj.Value.EnumType == Enum.KeyCode then
			if input.KeyCode == obj.Value and not gpe then press() end
		elseif input.UserInputType == obj.Value and not gpe then
			press()
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if btn and not btn.Parent then return end
		if typeof(obj.Value) == "EnumItem" and obj.Value.EnumType == Enum.KeyCode then
			if input.KeyCode == obj.Value then release() end
		elseif input.UserInputType == obj.Value then release() end
	end)
	obj._makeBtn = function(parent, pos, size)
		btn = mk("TextButton", {
			BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
			Position = pos, Size = size, Font = Enum.Font.Code, Text = keyName(obj.Value), TextColor3 = ink.text, TextSize = 11, Parent = parent,
		})
		obj._btn = btn
		btn.MouseButton1Click:Connect(function()
			if obj._listening then return end
			obj._listening = true btn.Text = "..."
			local conn
			conn = UIS.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Keyboard then
					conn:Disconnect() obj._listening = false
					obj:Set(input.KeyCode == Enum.KeyCode.Escape and Enum.KeyCode.Unknown or input.KeyCode)
					if obj.ChangedCallback then task.spawn(obj.ChangedCallback, obj.Value) end
				elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
					task.defer(function()
						if obj._listening then
							conn:Disconnect() obj._listening = false
							obj:Set(input.UserInputType == Enum.UserInputType.MouseButton1 and "MB1" or "MB2")
							if obj.ChangedCallback then task.spawn(obj.ChangedCallback, obj.Value) end
						end
					end)
				end
			end)
		end)
		btn.MouseButton2Click:Connect(function()
			if popupBack then closePopups() return end
			local p = popup(btn, 110, 104)
			mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = p
			mk("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }).Parent = p
			for _, m in ipairs({ "Press", "Toggle", "Hold", "Always" }) do
				local b = mk("TextButton", {
					BackgroundColor3 = obj.Mode == m and ink.row or ink.box, BorderSizePixel = 0, Corner = 3,
					Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.Code, Text = m,
					TextColor3 = obj.Mode == m and ink.accent or ink.text, TextSize = 12, Parent = p,
				})
				b.MouseButton1Click:Connect(function() obj:SetMode(m) closePopups() end)
			end
		end)
		return btn
	end
	obj.ChangedCallback = cfg.ChangedCallback
	reg(obj)
	obj._cbs = obj._cbs or {}
	if obj.Flag then
		Hako._set[obj.Flag] = function(v) obj:Set(v, true) end
		Hako._set[obj.Flag .. "Mode"] = function(v) if type(v) == "string" then obj.Mode = v obj.State = false syncFlags() end end
	end
	syncFlags()
	return obj
end

function Group:Keybind(text, cfg)
	cfg = cfg or {}
	cfg.Flag = cfg.Flag or text
	local obj = makeKey(cfg, nil)
	local row = rowBase(self.holder, 26)
	local t = label(row, text, 26) t.Position = UDim2.fromOffset(6, 0)
	local btn = obj._makeBtn(row, UDim2.new(1, -6, 0.5, 0), UDim2.fromOffset(0, 18))
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.AutomaticSize = Enum.AutomaticSize.X
	btn.TextSize = 10
	new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }).Parent = btn
	new("UISizeConstraint", { MinSize = Vector2.new(28, 18) }).Parent = btn
	obj._row = row
	return note(self, text, obj, row)
end

attach.key = function(row, parent, name, cfg)
	cfg = cfg or {}
	cfg.Flag = cfg.Flag or name
	local obj = makeKey(cfg, parent.Value ~= nil and parent or nil)
	table.insert(Hako._elements, { name = name, obj = obj, group = {} })
	local box = attachBox(row, parent)
	parent._acount += 1
	local btn = obj._makeBtn(box, UDim2.fromOffset(0, 0), UDim2.fromOffset(0, 18))
	btn.AutomaticSize = Enum.AutomaticSize.X
	btn.LayoutOrder = parent._acount
	btn.TextSize = 10
	new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }).Parent = btn
	new("UISizeConstraint", { MinSize = Vector2.new(28, 18) }).Parent = btn
	return obj
end

function Group:Graph(text, cfg)
	cfg = cfg or {}
	local min, max = cfg.Min or 0, cfg.Max or 100
	local hgt = cfg.Height or 44
	local row = rowBase(self.holder, hgt + 22)
	local t = label(row, text, 20) t.Position = UDim2.fromOffset(6, 1)
	local val = label(row, "", 20, ink.accent)
	val.Position = UDim2.new(1, -66, 0, 1) val.Size = UDim2.fromOffset(60, 20) val.TextXAlignment = Enum.TextXAlignment.Right
	themeRefresh(function() val.TextColor3 = ink.accent end)
	local holder = mk("Frame", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
		Position = UDim2.new(0, 6, 0, 20), Size = UDim2.new(1, -12, 0, hgt), ClipsDescendants = true, Parent = row,
	})
	local N = 48
	local bars = {}
	for i = 1, N do
		bars[i] = mk("Frame", {
			BackgroundColor3 = ink.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new((i - 1) / N, 1, 1, 0), Size = UDim2.new(1 / N, -2, 0, 1), Parent = holder,
		})
	end
	themeRefresh(function() for _, b in ipairs(bars) do b.BackgroundColor3 = ink.accent end end)
	local vals = {}
	local obj = {}
	function obj:Push(v)
		table.insert(vals, v)
		if #vals > N then table.remove(vals, 1) end
		val.Text = cfg.Format and string.format(cfg.Format, v) or tostring(math.floor(v + 0.5))
		for i = 1, N do
			local vv = vals[i]
			local f = vv and math.clamp((vv - min) / (max - min), 0, 1) or 0
			bars[i].Size = UDim2.new(1 / N, -2, f, 0)
		end
	end
	return note(self, text, obj, row)
end

function Group:AvatarPreview(text, cfg)
	cfg = cfg or {}
	local hgt = cfg.Height or 180
	local row = rowBase(self.holder, hgt + 22)
	local t = label(row, text, 20) t.Position = UDim2.fromOffset(6, 1)
	local view = mk("ViewportFrame", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
		Position = UDim2.new(0, 6, 0, 20), Size = UDim2.new(1, -12, 0, hgt),
		Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(0, -1, -1), Parent = row,
	})
	local world = Instance.new("WorldModel")
	world.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.Parent = view
	view.CurrentCamera = cam
	local boxFrame = mk("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Corner = 2,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(74, hgt - 34), Visible = false, Parent = view,
	})
	local boxStroke = mk("UIStroke", { Color = ink.accent, Thickness = 1.5, Parent = boxFrame })
	local nameLabel = label(view, "", 16, ink.text)
	nameLabel.AnchorPoint = Vector2.new(0.5, 1)
	nameLabel.Position = UDim2.new(0.5, 0, 0.52, -(hgt - 34) / 2 - 2)
	nameLabel.Size = UDim2.fromOffset(160, 16)
	nameLabel.TextXAlignment = Enum.TextXAlignment.Center
	nameLabel.Visible = false
	local hpBack = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(20, 20, 20), BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, -42, 0.52, 0),
		Size = UDim2.fromOffset(3, hgt - 34), Visible = false, Parent = view,
	})
	local hpFill = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(80, 220, 100), BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 1), Parent = hpBack,
	})
	local clone, highlight
	local source = cfg.Model
	local yaw = cfg.Yaw or 0
	local function placeCam()
		local dist = cfg.Distance or 7
		local target = Vector3.new(0, 2.6, 0)
		local pos = target + Vector3.new(math.sin(yaw) * dist, 0.6, math.cos(yaw) * dist)
		cam.CFrame = CFrame.lookAt(pos, target)
	end
	local obj = {}
	function obj:Refresh()
		if clone then clone:Destroy() end
		clone = nil
		highlight = nil
		local char = source or (game.Players.LocalPlayer and game.Players.LocalPlayer.Character)
		if not char then return end
		local ok, copy = pcall(function()
			char.Archivable = true
			return char:Clone()
		end)
		if not ok or not copy then return end
		clone = copy
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("BaseScript") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		if clone:IsA("Model") then
			local pivot = clone:GetPivot()
			clone:PivotTo(CFrame.new(-pivot.Position.X, -pivot.Position.Y + 3, -pivot.Position.Z) * (pivot - pivot.Position))
		elseif clone:IsA("BasePart") then
			clone.CFrame = CFrame.new(0, 3, 0)
		end
		clone.Parent = world
		nameLabel.Text = game.Players.LocalPlayer.DisplayName
		local hum = clone:FindFirstChildOfClass("Humanoid")
		if hum then hpFill.Size = UDim2.fromScale(1, math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)) end
		placeCam()
	end
	function obj:SetBoxESP(on, color)
		boxFrame.Visible = on and true or false
		hpBack.Visible = on and true or false
		if color then boxStroke.Color = color end
	end
	function obj:SetNameESP(on)
		nameLabel.Visible = on and true or false
	end
	function obj:SetHighlight(on, fill, outline, fillTrans)
		if not clone then return end
		if not highlight then
			highlight = Instance.new("Highlight")
			highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			highlight.Parent = clone
		end
		highlight.Enabled = on and true or false
		if fill then highlight.FillColor = fill end
		if outline then highlight.OutlineColor = outline end
		highlight.FillTransparency = fillTrans or 0.5
		highlight.OutlineTransparency = 0
	end
	function obj:SetMaterial(material, color, transparency)
		if not clone then return end
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				if material then d.Material = material end
				if color then d.Color = color end
				if transparency ~= nil then d.Transparency = transparency end
			end
		end
	end
	function obj:SetModel(instance)
		source = instance
		obj:Refresh()
	end
	function obj:SetYaw(v)
		yaw = v
		placeCam()
	end
	local dragging, lastX
	view.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = input
			lastX = input.Position.X
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and sameFinger(input, dragging) then
			yaw = yaw + (input.Position.X - lastX) * 0.01
			lastX = input.Position.X
			placeCam()
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if dragging and sameFinger(input, dragging) then dragging = nil end
	end)
	obj:Refresh()
	placeCam()
	return note(self, text, obj, row)
end

function Group:Grid(text, cfg)
	cfg = cfg or {}
	local hgt = cfg.Height or 260
	local cols = cfg.Columns
	local row = rowBase(self.holder, hgt + 22)
	local t = label(row, text, 20) t.Position = UDim2.fromOffset(6, 1)
	local search
	if cfg.Searchable ~= false then
		search = mk("TextBox", {
			BackgroundColor3 = ink.row, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.fromOffset(130, 20),
			Font = Enum.Font.Code, Text = "", PlaceholderText = "Search...", TextColor3 = ink.text,
			PlaceholderColor3 = ink.dim, TextSize = 12, ClearTextOnFocus = false, Parent = row,
		})
	end
	local scroll = mk("ScrollingFrame", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
		Position = UDim2.new(0, 6, 0, 20), Size = UDim2.new(1, -12, 0, hgt),
		ScrollBarThickness = 3, ScrollBarImageColor3 = ink.accent,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, Parent = row,
	})
	local grid = mk("UIGridLayout", {
		CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	})
	grid.Parent = scroll
	mk("UIPadding", {
		PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
	}).Parent = scroll
	local obj = { Flag = cfg.Flag or text, Value = cfg.Multi and (cfg.Default or {}) or cfg.Default, Multi = cfg.Multi, Callback = cfg.Callback }
	local tiles = {}
	local function isSelected(v)
		if cfg.Multi then
			for _, x in ipairs(obj.Value) do if x == v then return true end end
			return false
		end
		return v == obj.Value
	end
	local function paint()
		for _, tile in ipairs(tiles) do
			local selected = isSelected(tile.value)
			tile.btn.BackgroundColor3 = selected and ink.accent or ink.box
			tile.name.TextColor3 = selected and Color3.new(1, 1, 1) or ink.dim
		end
	end
	local function build(items)
		for _, tile in ipairs(tiles) do tile.btn:Destroy() end
		tiles = {}
		if not cols then
			cols = math.max(1, math.floor((scroll.AbsoluteSize.X - 12 + 6) / 90))
		end
		local cellW = (scroll.AbsoluteSize.X - 12 - (cols - 1) * 6) / cols
		local cellH = cfg.CellHeight or math.max(56, cellW + 22)
		grid.CellSize = UDim2.new(1 / cols, -math.floor(12 / cols) - 6, 0, cellH)
		for i, item in ipairs(items) do
			local name = type(item) == "table" and (item.Name or item.Text or tostring(item.Value)) or tostring(item)
			local value = type(item) == "table" and (item.Value ~= nil and item.Value or name) or item
			local icon = type(item) == "table" and (item.Icon or item.Image) or nil
			local btn = mk("TextButton", {
				BackgroundColor3 = ink.box, BorderSizePixel = 0, Corner = 4, Stroke = ink.line,
				Text = "", AutoButtonColor = false, LayoutOrder = i, Parent = scroll,
			})
			if icon then
				mk("ImageLabel", {
					BackgroundTransparency = 1,
					Image = type(icon) == "number" and ("rbxassetid://" .. icon) or icon,
					Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -28),
					ScaleType = Enum.ScaleType.Fit, Parent = btn,
				})
			end
			local nameLabel = label(btn, name, 16, ink.dim)
			nameLabel.AnchorPoint = Vector2.new(0.5, 1)
			nameLabel.Position = UDim2.new(0.5, 0, 1, -2)
			nameLabel.Size = UDim2.new(1, -6, 0, 16)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Center
			nameLabel.TextSize = 11
			local tile = { btn = btn, name = nameLabel, value = value, item = item, searchName = name:lower() }
			table.insert(tiles, tile)
			btn.MouseButton1Click:Connect(function()
				if cfg.Multi then
					local found
					for i, x in ipairs(obj.Value) do if x == value then found = i end end
					if found then table.remove(obj.Value, found) else table.insert(obj.Value, value) end
					paint()
					Hako.Flags[obj.Flag] = obj.Value
					if cfg.Callback then cfg.Callback(obj.Value, item) end
					if obj._cb then obj._cb(obj.Value, item) end
				else
					obj.Value = value
					paint()
					Hako.Flags[obj.Flag] = obj.Value
					if cfg.Callback then cfg.Callback(value, item) end
					if obj._cb then obj._cb(value, item) end
				end
			end)
		end
		paint()
		for i, tile in ipairs(tiles) do
			if isSelected(tile.value) then
				local rows = math.ceil(#tiles / cols)
				local content = 12 + rows * cellH + math.max(0, rows - 1) * 6
				local maxY = math.max(0, content - hgt)
				local y = 6 + math.floor((i - 1) / cols) * (cellH + 6)
				local target = math.clamp(y - hgt / 2 + cellH / 2, 0, maxY)
				task.defer(function() if scroll.Parent then scroll.CanvasPosition = Vector2.new(0, target) end end)
				break
			end
		end
	end
	function obj:SetItems(items)
		obj.Items = items or {}
		build(obj.Items)
		if search and search.Text ~= "" then obj:Filter(search.Text) end
	end
	function obj:Filter(text)
		local q = (text or ""):lower()
		for _, tile in ipairs(tiles) do
			tile.btn.Visible = q == "" or tile.searchName:find(q, 1, true) ~= nil
		end
		scroll.CanvasPosition = Vector2.new(0, 0)
	end
	function obj:SetVisible(v)
		row.Visible = v and true or false
	end
	function obj:SetColumns(n)
		cols = n
		build(obj.Items or {})
		if search and search.Text ~= "" then obj:Filter(search.Text) end
	end
	function obj:Set(value, silent)
		if cfg.Multi and value == nil then value = {} end
		obj.Value = value
		paint()
		Hako.Flags[obj.Flag] = value
		if not silent then
			if cfg.Callback then cfg.Callback(value) end
			if obj._cb then obj._cb(value) end
		end
	end
	function obj:OnChanged(fn) obj._cb = fn end
	Hako.Flags[obj.Flag] = obj.Value
	Hako._set[obj.Flag] = function(v) obj:Set(v, true) end
	if search then
		search:GetPropertyChangedSignal("Text"):Connect(function() obj:Filter(search.Text) end)
	end
	obj:SetItems(cfg.Items or cfg.Values or {})
	return note(self, text, obj, row)
end

function Group:Segmented(text, cfg)
	cfg = cfg or {}
	local row = rowBase(self.holder, 30)
	local values = cfg.Values or {}
	local obj = { Flag = cfg.Flag or text, Value = cfg.Default or values[1], Callback = cfg.Callback }
	local btns = {}
	local function paint()
		for _, b in ipairs(btns) do
			local selected = b.value == obj.Value
			b.btn.BackgroundColor3 = selected and ink.accent or ink.row
			b.btn.TextColor3 = selected and Color3.new(1, 1, 1) or ink.dim
		end
	end
	for i, v in ipairs(values) do
		local btn = mk("TextButton", {
			BackgroundColor3 = ink.row, BorderSizePixel = 0, Corner = 4, Stroke = ink.line,
			Position = UDim2.new((i - 1) / #values, 6, 0, 3),
			Size = UDim2.new(1 / #values, -10, 0, 24),
			Font = Enum.Font.Code, Text = tostring(v), TextColor3 = ink.dim, TextSize = 13,
			AutoButtonColor = false, Parent = row,
		})
		table.insert(btns, { btn = btn, value = v })
		btn.MouseButton1Click:Connect(function()
			obj.Value = v
			paint()
			Hako.Flags[obj.Flag] = v
			if cfg.Callback then cfg.Callback(v) end
			if obj._cb then obj._cb(v) end
		end)
	end
	function obj:Set(v, silent)
		obj.Value = v
		paint()
		Hako.Flags[obj.Flag] = v
		if not silent then
			if cfg.Callback then cfg.Callback(v) end
			if obj._cb then obj._cb(v) end
		end
	end
	function obj:OnChanged(fn) obj._cb = fn end
	Hako.Flags[obj.Flag] = obj.Value
	Hako._set[obj.Flag] = function(v) obj:Set(v, true) end
	paint()
	return note(self, text, obj, row)
end

function Group:Image(text, cfg)
	cfg = cfg or {}
	local hgt = cfg.Height or 120
	local row = rowBase(self.holder, hgt + 22)
	local t = label(row, text, 20) t.Position = UDim2.fromOffset(6, 1)
	local img = mk("ImageLabel", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
		Position = UDim2.new(0, 6, 0, 20), Size = UDim2.new(1, -12, 0, hgt),
		ScaleType = cfg.ScaleType or Enum.ScaleType.Fit,
		Image = cfg.Image and (type(cfg.Image) == "number" and ("rbxassetid://" .. cfg.Image) or cfg.Image) or "",
		Parent = row,
	})
	local obj = {}
	function obj:SetImage(uri)
		img.Image = uri and (type(uri) == "number" and ("rbxassetid://" .. uri) or uri) or ""
	end
	function obj:SetVisible(v) row.Visible = v and true or false end
	return note(self, text, obj, row)
end

local searchBack
function Hako:Search()
	closePopups()
	if searchBack then
		searchBack:Destroy()
		searchBack = nil
		return
	end
	local back = mk("TextButton", {
		BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.4, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = gui,
	})
	searchBack = back
	local dpiK = (Hako.DPIScale or 100) / 100
	local box = mk("CanvasGroup", {
		BackgroundColor3 = ink.box, BorderSizePixel = 0, Stroke = ink.line, Corner = 5,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56),
		Size = UDim2.fromOffset(math.min(340, ((gui and gui.AbsoluteSize.X or 800) - 32) / dpiK), 0), AutomaticSize = Enum.AutomaticSize.Y, GroupTransparency = 1, ZIndex = 51, Parent = back,
	})
	dpiUIScale(box)
	tw(box, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0, 64) }, 0.15)
	mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = box
	mk("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }).Parent = box
	local input = mk("TextBox", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Stroke = ink.line,
		Size = UDim2.new(1, 0, 0, 26), Font = Enum.Font.Code, Text = "", PlaceholderText = "search elements",
		TextColor3 = ink.text, PlaceholderColor3 = ink.dim, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false, LayoutOrder = 1, Parent = box,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 8) }).Parent = input
	local results = mk("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 240),
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = ink.accent, LayoutOrder = 2, Parent = box,
	})
	mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = results
	local function fill(q)
		results.CanvasPosition = Vector2.new(0, 0)
		for _, c in ipairs(results:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		local shown = 0
		for _, e in ipairs(Hako._elements) do
			if q == "" or e.name:lower():find(q, 1, true) then
				shown += 1
				if shown > 40 then break end
				local g = e.group
				local where = ((g._tab and g._tab._name) or "?") .. " / " .. (g._title or "")
				local b = mk("TextButton", {
					BackgroundColor3 = ink.row, BorderSizePixel = 0, Corner = 3, Size = UDim2.new(1, 0, 0, 24),
					Font = Enum.Font.Code, Text = e.name .. "   " .. where, TextColor3 = ink.text, TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left, Parent = results,
				})
				new("UIPadding", { PaddingLeft = UDim.new(0, 8) }).Parent = b
				b.MouseButton1Click:Connect(function()
					searchBack = nil
					back:Destroy()
					if g._tab then g._tab:Show() end
					local row = e.obj._row
					if not row then return end
					local col = g._tab and g._tab.cols and g._tab.cols[g._side]
					if col then
						local y = row.AbsolutePosition.Y - col.AbsolutePosition.Y + col.CanvasPosition.Y - 30
						tw(col, { CanvasPosition = Vector2.new(0, math.max(0, y)) }, 0.25)
					end
					local old = row.BackgroundColor3
					tw(row, { BackgroundColor3 = ink.accent }, 0.12)
					task.delay(0.4, function() if row.Parent then tw(row, { BackgroundColor3 = old }, 0.45) end end)
				end)
			end
		end
	end
	input:GetPropertyChangedSignal("Text"):Connect(function() fill(input.Text:lower()) end)
	fill("")
	task.defer(function() input:CaptureFocus() end)
	back.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local p, s = box.AbsolutePosition, box.AbsoluteSize
		local inside = input.Position.X >= p.X and input.Position.X <= p.X + s.X and input.Position.Y >= p.Y and input.Position.Y <= p.Y + s.Y
		if not inside then searchBack = nil back:Destroy() end
	end)
end

function Tab:_cols()
	if not self.cols then
		self.cols = {}
		for _, s in ipairs({ "left", "right", "full" }) do
			local col = mk("ScrollingFrame", {
				BackgroundTransparency = 1, BorderSizePixel = 0,
				Size = s == "full" and UDim2.new(1, 0, 1, 0) or UDim2.new(0.5, -4, 1, 0),
				CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = 3, ScrollBarImageColor3 = ink.accent, Parent = self.page,
			})
			col.Position = s == "right" and UDim2.new(0.5, 4, 0, 0) or UDim2.new(0, 0, 0, 0)
		if s == "full" then col.Visible = false end
			mk("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = col
			self.cols[s] = col
		end
	end
	return self.cols
end

function Tab:Group(title, side, gcfg)
	side = (side == "right" or side == "full") and side or "left"
	self:_cols()
	if side == "full" then
		self.cols.full.Visible = true
		self.cols.left.Visible = false
		self.cols.right.Visible = false
	end
	local box = mk("Frame", {
		BackgroundColor3 = ink.box, BorderSizePixel = 0, Corner = 4, Stroke = ink.line,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = self.cols[side],
	})
	mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = box
	mk("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 6) }).Parent = box
	local head = mk("TextButton", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.Code, Text = title,
		TextColor3 = ink.text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, Parent = box,
	})
	local tick = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Corner = 1, Position = UDim2.fromOffset(-9, 6), Size = UDim2.fromOffset(3, 12), Parent = head })
	local headPad = new("UIPadding", { PaddingLeft = UDim.new(0, 9) })
	headPad.Parent = head
	if gcfg and gcfg.Icon then
		local gIcon = iconImage(head, gcfg.Icon, 14)
		if gIcon then
			headPad.PaddingLeft = UDim.new(0, 32)
			gIcon.Position = UDim2.fromOffset(-24, 5)
			tick.Position = UDim2.fromOffset(-32, 6)
		end
	end
	local chev = mk("TextLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0),
		Size = UDim2.fromOffset(16, 16), Font = Enum.Font.Code, Text = "v", TextColor3 = ink.dim, TextSize = 13, Parent = head,
	})
	local tickGrad = accentGradient(tick)
	if gcfg and gcfg.Tick == false then tick.Visible = false end
	if gcfg and gcfg.TickColor then tickGrad.Enabled = false tick.BackgroundColor3 = gcfg.TickColor end
	local list = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = box })
	mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = list
	if gcfg and gcfg.Collapsed then list.Visible = false chev.Rotation = -90 end
	local collapsing = false
	head.MouseButton1Click:Connect(function()
		if collapsing then return end
		collapsing = true
		if list.Visible then
			tw(chev, { Rotation = -90 }, 0.18)
			local hgt = list.AbsoluteSize.Y
			list.ClipsDescendants = true
			list.AutomaticSize = Enum.AutomaticSize.None
			list.Size = UDim2.new(1, 0, 0, hgt)
			tw(list, { Size = UDim2.new(1, 0, 0, 0) }, 0.18)
			task.delay(0.18, function()
				list.Visible = false
				list.AutomaticSize = Enum.AutomaticSize.Y
				list.Size = UDim2.new(1, 0, 0, 0)
				list.ClipsDescendants = false
				collapsing = false
			end)
		else
			tw(chev, { Rotation = 0 }, 0.18)
			local target, n = 0, 0
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("GuiObject") then target += c.AbsoluteSize.Y n += 1 end
			end
			if n > 1 then target += 4 * (n - 1) end
			list.ClipsDescendants = true
			list.AutomaticSize = Enum.AutomaticSize.None
			list.Size = UDim2.new(1, 0, 0, 0)
			list.Visible = true
			tw(list, { Size = UDim2.new(1, 0, 0, target) }, 0.18)
			task.delay(0.18, function()
				list.AutomaticSize = Enum.AutomaticSize.Y
				list.Size = UDim2.new(1, 0, 0, 0)
				list.ClipsDescendants = false
				collapsing = false
			end)
		end
	end)
	if self._boxes then table.insert(self._boxes, box) end
	local g = setmetatable({ holder = list, _tab = self, _title = title, _side = side }, Group)
	return g
end

local TabBox = {}
TabBox.__index = TabBox

function TabBox:Tab(name)
	local btn = mk("TextButton", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X,
		Font = Enum.Font.Code, Text = name, TextColor3 = ink.dim, TextSize = 12, Parent = self.head,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }).Parent = btn
	local page = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = self.body })
	mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = page
	local entry = { page = page, btn = btn }
	btn.MouseButton1Click:Connect(function()
		for _, e in ipairs(self.pages) do e.page.Visible = false e.btn.TextColor3 = ink.dim e.btn.BackgroundColor3 = ink.bg end
		page.Visible = true btn.TextColor3 = ink.text btn.BackgroundColor3 = ink.row
	end)
	table.insert(self.pages, entry)
	if #self.pages == 1 then page.Visible = true btn.TextColor3 = ink.text btn.BackgroundColor3 = ink.row end
	return setmetatable({ holder = page, _tab = self._tab, _title = name, _side = self._side }, Group)
end

function Tab:TabBox(side)
	side = side == "right" and "right" or "left"
	local cols = self:_cols()
	local box = mk("Frame", {
		BackgroundColor3 = ink.box, BorderSizePixel = 0, Corner = 4, Stroke = ink.line,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = cols[side],
	})
	mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = box
	mk("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }).Parent = box
	local head = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Parent = box })
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = head
	local body = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = box })
	return setmetatable({ head = head, body = body, pages = {}, _tab = self, _side = side }, TabBox)
end

local function layoutTabBtn(win, tab)
	local btn, ind = tab._btn, tab._ind
	local pad = btn:FindFirstChildOfClass("UIPadding")
	local textPad = tab._icon and 30 or 11
	if win._tabPos == "Top" then
		btn.Size = UDim2.fromOffset(tab._icon and 128 or 110, 28)
		if pad then pad.PaddingLeft = UDim.new(0, textPad) end
		ind.AnchorPoint = Vector2.new(0, 1)
		ind.Position = UDim2.new(0, -textPad + 4, 1, 0)
		ind.Size = UDim2.new(1, textPad - 8, 0, 3)
	else
		btn.Size = UDim2.new(1, -12, 0, 28)
		if pad then pad.PaddingLeft = UDim.new(0, textPad) end
		ind.AnchorPoint = Vector2.new(0, 0)
		ind.Position = UDim2.fromOffset(-textPad, 7)
		ind.Size = UDim2.fromOffset(3, 14)
	end
	if tab._iconImg then
		tab._iconImg.Position = UDim2.fromOffset(-textPad + 6, 6)
	end
end

local function scrollTabIntoView(win, tab)
	local list, btn = win.tabList, tab and tab._btn
	if not list or not btn or btn.Parent ~= list then return end
	local scale = win._dpiScale and win._dpiScale.Scale or 1
	if scale <= 0 then scale = 1 end
	if win._tabPos == "Top" then
		local x, w = btn.Position.X.Offset, btn.Size.X.Offset
		local view, cur = list.AbsoluteSize.X / scale, list.CanvasPosition.X
		if view <= 0 then return end
		local target = cur
		if x < cur + 6 then
			target = x - 6
		elseif x + w > cur + view - 6 then
			target = x + w - view + 6
		end
		target = math.max(0, target)
		if math.abs(target - cur) > 1 or list.CanvasPosition.Y ~= 0 then
			tw(list, { CanvasPosition = Vector2.new(target, 0) }, 0.2)
		end
	else
		local y, h = btn.Position.Y.Offset, btn.Size.Y.Offset
		local view, cur = list.AbsoluteSize.Y / scale, list.CanvasPosition.Y
		if view <= 0 then return end
		local target = cur
		if y < cur + 6 then
			target = y - 6
		elseif y + h > cur + view - 6 then
			target = y + h - view + 6
		end
		target = math.max(0, target)
		if math.abs(target - cur) > 1 or list.CanvasPosition.X ~= 0 then
			tw(list, { CanvasPosition = Vector2.new(0, target) }, 0.2)
		end
	end
end

function Win:SetTabPosition(pos, silent)
	self._tabPos = pos
	self.tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	self.tabLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	local side, content, footer = self.side, self.content, self.footer
	if pos == "Right" then
		side.AnchorPoint = Vector2.new(1, 0)
		side.Position = UDim2.new(1, -8, 0, 42)
		side.Size = UDim2.new(0, 138, 1, -50)
		content.Position = UDim2.fromOffset(8, 42)
		content.Size = UDim2.new(1, -162, 1, -50)
		if footer then footer.Position = UDim2.new(0, 8, 1, -22) end
		self.tabLayout.FillDirection = Enum.FillDirection.Vertical
	elseif pos == "Top" then
		side.AnchorPoint = Vector2.new(0, 0)
		side.Position = UDim2.fromOffset(8, 42)
		side.Size = UDim2.new(1, -16, 0, 36)
		content.Position = UDim2.fromOffset(8, 86)
		content.Size = UDim2.new(1, -16, 1, -94)
		if footer then footer.Position = UDim2.new(0, 8, 1, -22) end
		self.tabLayout.FillDirection = Enum.FillDirection.Horizontal
	else
		side.AnchorPoint = Vector2.new(0, 0)
		side.Position = UDim2.fromOffset(8, 42)
		side.Size = UDim2.new(0, 138, 1, -50)
		content.Position = UDim2.fromOffset(154, 42)
		content.Size = UDim2.new(1, -162, 1, -50)
		if footer then footer.Position = UDim2.new(0, 154, 1, -22) end
		self.tabLayout.FillDirection = Enum.FillDirection.Vertical
	end
	if pos == "Top" then
		self.tabList.ScrollingDirection = Enum.ScrollingDirection.X
		self.tabList.AutomaticCanvasSize = Enum.AutomaticSize.X
	else
		self.tabList.ScrollingDirection = Enum.ScrollingDirection.Y
		self.tabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	end
	for _, tab in ipairs(self.tabs) do layoutTabBtn(self, tab) end
	if self._selectedTab then
		local selected = self._selectedTab
		task.defer(function() scrollTabIntoView(self, selected) end)
	end
	if not silent then setUi("tabPos", pos) end
end

function Win:Tab(name, icon)
	local page = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = self.content })
	local tab = setmetatable({ page = page, groups = {}, _name = name, _boxes = {} }, Tab)
	local btn = mk("TextButton", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 3, Size = UDim2.new(1, -12, 0, 28),
		Font = Enum.Font.Code, Text = name, TextColor3 = ink.dim, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = self.tabList,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 11) }).Parent = btn
	btn.LayoutOrder = #self.tabList:GetChildren()
	local function paintTab()
		if page.Visible then
			btn.BackgroundColor3 = ink.accent
			btn.BackgroundTransparency = 0.82
			btn.TextColor3 = ink.text
			if tab._iconImg then tab._iconImg.ImageColor3 = ink.accent end
		else
			btn.BackgroundColor3 = ink.bg
			btn.BackgroundTransparency = 0
			btn.TextColor3 = ink.dim
			if tab._iconImg then tab._iconImg.ImageColor3 = ink.dim end
		end
	end
	themeRefresh(paintTab)
	function tab:Show()
		for _, t in ipairs(self._all) do
			t.page.Visible = false
			if t._paint then t._paint() end
			if t._ind then tw(t._ind, { BackgroundTransparency = 1 }, 0.12) end
		end
		page.Visible = true
		self._selectedTab = tab
		paintTab()
		scrollTabIntoView(self, tab)
		if tab._ind then tw(tab._ind, { BackgroundTransparency = 0 }, 0.12) end
		page.Position = UDim2.fromOffset(10, 0)
		tw(page, { Position = UDim2.fromOffset(0, 0) }, 0.18)

	end
	tab._btn = btn tab._all = self.tabs tab._paint = paintTab
	local ind = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Corner = 1, Position = UDim2.fromOffset(-11, 7), Size = UDim2.fromOffset(3, 14), BackgroundTransparency = 1, Parent = btn })
	accentGradient(ind)
	tab._ind = ind
	if icon then
		tab._icon = icon
		tab._iconImg = iconImage(btn, icon, 16)
	end
	layoutTabBtn(self, tab)
	hover(btn, ink.bg, ink.row)
	btn.MouseButton1Click:Connect(function() tab:Show() end)
	table.insert(self.tabs, tab)
	if #self.tabs == 1 then tab:Show() end
	return tab
end

function Win:Notify(text, dur) Hako:Notify(text, dur) end

function Hako:Dialog(cfg)
	cfg = cfg or {}
	if not gui then return end
	closePopups()
	local cam = workspace.CurrentCamera
	local view = cam and cam.ViewportSize or Vector2.new(800, 600)
	local back = mk("TextButton", {
		BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Position = UDim2.fromOffset(-gui.AbsolutePosition.X, -gui.AbsolutePosition.Y),
		Size = UDim2.fromOffset(view.X, view.Y), ZIndex = 50, Parent = gui,
	})
	local dpiK = (Hako.DPIScale or 100) / 100
	local boxW = math.min(440, (view.X - 32) / dpiK)
	local box = mk("CanvasGroup", {
		BackgroundColor3 = ink.box, BorderSizePixel = 0, Stroke = ink.line, Corner = 6,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14),
		Size = UDim2.fromOffset(boxW, 0), AutomaticSize = Enum.AutomaticSize.Y,
		GroupTransparency = 1, ZIndex = 51, Parent = back,
	})
	local boxScale = dpiUIScale(box)
	boxScale.Scale = 0.95 * dpiK
	mk("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = box
	mk("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16) }).Parent = box
	local aline = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Corner = 2, Size = UDim2.new(1, 0, 0, 3), LayoutOrder = 1, Parent = box })
	accentGradient(aline)
	mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 2,
		Font = Enum.Font.Code, Text = cfg.Title or "", TextColor3 = ink.text, TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = box,
	})
	local bodyText = cfg.Text or cfg.Content or ""
	local bodyH = 20
	pcall(function()
		bodyH = game:GetService("TextService"):GetTextSize(bodyText, 14 * Hako.TextScale, Hako.Font, Vector2.new(boxW - 44, 100000)).Y * 1.35 + 4
	end)
	local maxBodyH = math.max(60, (view.Y - 190) / dpiK)
	local scroll = mk("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, math.min(bodyH, maxBodyH)), CanvasSize = UDim2.fromOffset(0, bodyH),
		ScrollBarThickness = bodyH > maxBodyH and 3 or 0, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = box,
	})
	mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, bodyH),
		Font = Enum.Font.Code, Text = bodyText, TextColor3 = ink.dim, TextSize = 14,
		LineHeight = 1.35, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Parent = scroll,
	})
	local row = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), LayoutOrder = 4, Parent = box })
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }).Parent = row
	local closing = false
	local function close(cb)
		if closing then return end
		closing = true
		tw(back, { BackgroundTransparency = 1 }, 0.16)
		tw(box, { GroupTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 8) }, 0.16)
		tw(boxScale, { Scale = 0.96 * (Hako.DPIScale or 100) / 100 }, 0.16)
		task.delay(0.17, function() if back.Parent then back:Destroy() end end)
		if cb then cb() end
	end
	for i, b in ipairs(cfg.Buttons or { { Text = "OK" } }) do
		local primary = i == 1
		local btn = mk("TextButton", {
			BackgroundColor3 = primary and ink.accent or ink.row, BorderSizePixel = 0, Corner = 4,
			Size = UDim2.new(0, 0, 0, 38), AutomaticSize = Enum.AutomaticSize.X,
			Font = Enum.Font.Code, Text = b.Text, TextColor3 = primary and Color3.fromRGB(255, 255, 255) or ink.text,
			TextSize = 14, LayoutOrder = i, Parent = row,
		})
		new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }).Parent = btn
		btn.MouseButton1Click:Connect(function() close(b.Callback) end)
	end
	tw(back, { BackgroundTransparency = 0.45 }, 0.2)
	tw(box, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, 0.24)
	TS:Create(boxScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = dpiK }):Play()
end
function Hako:Window(cfg)
	cfg = cfg or {}
	Hako.Unloaded = false
	if cfg.Folder then Hako.Folder = cfg.Folder end
	if cfg.ThemesFolder then Hako.ThemesFolder = cfg.ThemesFolder end
	if cfg.NotifyAnchor then Hako.NotifyAnchor = cfg.NotifyAnchor end
	if cfg.NotifyOffset then Hako.NotifyOffset = cfg.NotifyOffset end
	if cfg.Font then Hako:SetFont(cfg.Font) end
	if cfg.TextScale then Hako:SetTextScale(cfg.TextScale) end
	if cfg.Transparency then Hako.WindowTransparency = cfg.Transparency end
	if cfg.AccentSpeed then Hako.AccentSpeed = cfg.AccentSpeed end
	if cfg.DragSmooth ~= nil then Hako.DragSmooth = cfg.DragSmooth end
	if cfg.DragGhost ~= nil then Hako.DragGhost = cfg.DragGhost end
	if not gui then
		gui = mk("ScreenGui", { Name = cfg.GuiName or "Hako", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
		local ok, hui = pcall(gethui)
		gui.Parent = (ok and hui) or plr:WaitForChild("PlayerGui")
		local notes = mk("Frame", {
			Name = "notes", BackgroundTransparency = 1, ZIndex = 90,
			AnchorPoint = Hako.NotifyAnchor,
			Position = UDim2.new(Hako.NotifyAnchor.X, Hako.NotifyOffset.X, Hako.NotifyAnchor.Y, Hako.NotifyOffset.Y),
			Size = UDim2.fromOffset(260, 200), Parent = gui,
		})
		mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = notes
		loadLayout()
		applyNotifyPos()
	end
	local w, h = cfg.Size and cfg.Size.X or 580, cfg.Size and cfg.Size.Y or 430
	local cam = workspace.CurrentCamera
	if cam then w = math.min(w, cam.ViewportSize.X - 24) h = math.min(h, cam.ViewportSize.Y - 24) end
	local frame = mk("CanvasGroup", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 5, Stroke = ink.line,
		Position = UDim2.fromOffset(60, 70), Size = UDim2.fromOffset(w, h), GroupTransparency = 1, Parent = gui,
	})
	local glow = mk("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Corner = 5, ZIndex = 0, Active = false, Parent = gui,
	})
	local glowScale = Instance.new("UIScale")
	glowScale.Parent = glow
	local glowStroke = Instance.new("UIStroke")
	glowStroke.Color = ink.accent
	glowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	glowStroke.Parent = glow
	accentGradient(glowStroke)
	local glowShadow
	pcall(function()
		glowShadow = Instance.new("UIShadow")
		glowShadow.Color = ink.accent
		glowShadow.Transparency = 1
		glowShadow.Offset = UDim2.fromOffset(0, 0)
		glowShadow.Parent = glow
	end)
	themeRefresh(function() if glowShadow then glowShadow.Color = ink.accent end end)
	table.insert(glowFrames, { frame = glow, stroke = glowStroke, shadow = glowShadow })
	local function syncGlow()
		glow.Position = frame.Position
		glow.Size = frame.Size
	end
	syncGlow()
	frame:GetPropertyChangedSignal("Position"):Connect(syncGlow)
	frame:GetPropertyChangedSignal("Size"):Connect(syncGlow)
	if cfg.Glow ~= nil then Hako.Glow = cfg.Glow end
	Hako:SetGlow(Hako.Glow)
	tw(frame, { GroupTransparency = Hako.WindowTransparency, Position = UDim2.fromOffset(60, 60) }, 0.18)
	local sheen = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.93, BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 1), Size = UDim2.new(1, -20, 0, 1), ZIndex = 3, Parent = frame,
	})
	local sheenGrad = new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	sheenGrad.Parent = sheen
	local bgImg = mk("ImageLabel", {
		BackgroundTransparency = 1, Image = cfg.BackgroundImage or "", ImageTransparency = cfg.BackgroundTransparency or 0.85,
		Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = frame,
	})
	pcall(function()
		local sh = new("UIShadow", { BlurRadius = 24, Color = Color3.fromRGB(0, 0, 0), Offset = UDim2.fromOffset(0, 8), Spread = 2, Transparency = 0.45 })
		sh.Parent = frame
	end)
	local bar = mk("Frame", { BackgroundColor3 = ink.box, BorderSizePixel = 0, Corner = 5, Size = UDim2.new(1, 0, 0, 34), Parent = frame })
	mk("Frame", { BackgroundColor3 = ink.box, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 5), Parent = bar })
	local aline = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), Parent = bar })
	accentGradient(aline)
	local title = label(bar, cfg.Title or "Hako", 34, ink.text)
	title.Position = UDim2.fromOffset(10, 0) title.TextSize = 14
	local close = mk("TextButton", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0),
		Size = UDim2.fromOffset(30, 34), Font = Enum.Font.Code, Text = "x", TextColor3 = ink.dim, TextSize = 14, Parent = bar,
	})
	drag(frame, bar, { Ghost = true })
	local side = mk("Frame", {
		BackgroundColor3 = ink.box, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 42),
		Size = UDim2.new(0, 138, 1, -50), Corner = 4, Parent = frame,
	})
	local tabList = mk("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.fromScale(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3,
		ScrollBarImageColor3 = ink.accent, ScrollBarImageTransparency = 0.4, Parent = side,
	})
	local tabLayout = mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	tabLayout.Parent = tabList
	local tabPad = mk("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) })
	tabPad.Parent = tabList
	local content = mk("Frame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(154, 42),
		Size = UDim2.new(1, -162, 1, -50), Parent = frame,
	})
	local footer
	if cfg.Footer then
		footer = label(frame, cfg.Footer, 16, ink.dim)
		footer.Position = UDim2.new(0, 154, 1, -22) footer.Size = UDim2.new(1, -162, 0, 16)
	end
	local grip = mk("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 1, -2), Size = UDim2.fromOffset(20, 20), Parent = frame,
	})
	local gripIcon = iconImage(grip, "move-diagonal-2", 14)
	if gripIcon then
		gripIcon.AnchorPoint = Vector2.new(1, 1)
		gripIcon.Position = UDim2.new(1, -1, 1, -1)
	else
		for i = 0, 2 do
			mk("Frame", {
				BackgroundColor3 = ink.dim, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -2 - i * 5, 1, -2), Size = UDim2.fromOffset(2, 2), Parent = grip,
			})
		end
	end
	grip.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local start = input.Position
		local from = frame.Size
		local move, up
		move = UIS.InputChanged:Connect(function(i)
			if not sameFinger(i, input) then return end
			local d = i.Position - start
			local cam2 = workspace.CurrentCamera
			local mx = cam2 and cam2.ViewportSize.X - 24 or 4000
			local my = cam2 and cam2.ViewportSize.Y - 24 or 4000
			local k = 100 / (Hako.DPIScale or 100)
			frame.Size = UDim2.fromOffset(math.clamp(from.X.Offset + d.X * k, 460, mx), math.clamp(from.Y.Offset + d.Y * k, 300, my))
		end)
		up = UIS.InputEnded:Connect(function(i) if i == input then move:Disconnect() up:Disconnect() end end)
	end)
	local win = setmetatable({
		frame = frame, tabList = tabList, content = content, tabs = {}, side = side, footer = footer,
		tabLayout = tabLayout, tabPad = tabPad, _bg = bgImg, _tabPos = cfg.TabPosition or "Left", _open = true,
		key = cfg.ToggleKey or Enum.KeyCode.RightShift,
	}, Win)
	function win:SetBackground(id, trans)
		if id ~= nil then bgImg.Image = type(id) == "number" and ("rbxassetid://" .. id) or id end
		if trans ~= nil then bgImg.ImageTransparency = trans end
	end
	local winScale = Instance.new("UIScale")
	winScale.Scale = (Hako.DPIScale or 100) / 100
	win._dpiScale = winScale
	win._titleLabel = title
	win._footerLabel = footer
	function win:SetTitle(t) title.Text = t end
	function win:SetFooter(t)
		if not footer then
			footer = label(frame, t, 16, ink.dim)
			footer.Position = UDim2.new(0, 154, 1, -22) footer.Size = UDim2.new(1, -162, 0, 16)
			win._footerLabel = footer
		else
			footer.Text = t
		end
	end
	winScale.Parent = frame
	winScale:GetPropertyChangedSignal("Scale"):Connect(function()
		glowScale.Scale = winScale.Scale
	end)
	function win:Toggle()
		if win._open then
			win._open = false
			tw(frame, { GroupTransparency = 1 }, 0.13)
			tw(winScale, { Scale = 0.96 * (Hako.DPIScale or 100) / 100 }, 0.13)
			task.delay(0.13, function() if not win._open then frame.Visible = false glow.Visible = false end end)
		else
			win._open = true
			frame.Visible = true
			glow.Visible = true
			winScale.Scale = 0.96 * (Hako.DPIScale or 100) / 100
			tw(frame, { GroupTransparency = Hako.WindowTransparency }, 0.16)
			tw(winScale, { Scale = (Hako.DPIScale or 100) / 100 }, 0.2)
		end
	end
	local find = mk("TextButton", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 0),
		Size = UDim2.fromOffset(34, 34), Font = Enum.Font.Code, Text = "", TextColor3 = ink.dim, TextSize = 12, Parent = bar,
	})
	local findIcon = iconImage(find, "search", 16)
	if findIcon then
		findIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		findIcon.Position = UDim2.fromScale(0.5, 0.5)
	else
		find.Text = "find"
	end
	find.MouseButton1Click:Connect(function() Hako:Search() end)
	close.MouseButton1Click:Connect(function() win:Toggle() end)
	UIS.InputBegan:Connect(function(input, gpe)
		if frame.Parent and not gpe and input.KeyCode == win.key then win:Toggle() end
	end)
	if UIS.TouchEnabled then
		local mbText = cfg.ButtonText or cfg.Title or "Hako"
		local mb = mk("TextButton", {
			BackgroundColor3 = ink.box, BorderSizePixel = 0, Corner = 4, Stroke = ink.line,
			Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(math.max(56, #mbText * 8 + 22), 30),
			Font = Enum.Font.Code, Text = mbText, TextColor3 = ink.text, TextSize = 12,
			TextTruncate = Enum.TextTruncate.AtEnd, Parent = gui,
		})
		mb.MouseButton1Click:Connect(function() win:Toggle() end)
		drag(mb, mb)
	end
	table.insert(Hako._wins, win)
	loadLayout()
	applyUi()
	if cfg.Cursor then Hako:SetCursor(cfg.Cursor) end
	if cfg.TabPosition then win:SetTabPosition(cfg.TabPosition, true) end
	return win
end

local function rgbOf(c) return { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) } end
local function colorOf(t) return t and Color3.fromRGB(t[1], t[2], t[3]) or nil end

function Hako:CustomButton(name, cfg)
	cfg = cfg or {}
	loadLayout()
	local saved = layoutData.buttons[name] or {}
	local obj = { _name = name, State = saved.state or false, Shape = saved.shape or cfg.Shape or "Square" }
	obj.Color = colorOf(saved.color) or cfg.Color or ink.box
	local size = saved.size or cfg.Size or 64
	local btn = mk("TextButton", {
		BackgroundColor3 = obj.Color, BorderSizePixel = 0, Stroke = ink.line,
		Corner = obj.Shape == "Circle" and 999 or 8,
		Position = UDim2.fromOffset(saved.x or cfg.X or 16, saved.y or cfg.Y or 140),
		Size = UDim2.fromOffset(size, size),
		Font = Enum.Font.Code, Text = saved.label or cfg.Label or name, TextColor3 = ink.text, TextSize = 12, TextWrapped = true,
		ZIndex = 30, Parent = gui,
	})
	btn.Visible = saved.visible ~= false and cfg.Visible ~= false
	obj.btn = btn
	local function paint()
		if cfg.Toggle and obj.State then
			btn.BackgroundColor3 = ink.accent
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			btn.BackgroundColor3 = obj.Color
			btn.TextColor3 = ink.text
		end
	end
	function obj:_persist()
		local pos = obj._pos or btn.Position
		layoutData.buttons[name] = {
			x = pos.X.Offset, y = pos.Y.Offset, visible = btn.Visible,
			label = btn.Text, size = btn.Size.X.Offset, shape = obj.Shape,
			color = rgbOf(obj.Color), state = obj.State,
		}
		end
	function obj:SetVisible(v) btn.Visible = v and true or false obj:_persist() end
	function obj:SetColor(c) obj.Color = c paint() obj:_persist() end
	function obj:SetSize(s) btn.Size = UDim2.fromOffset(s, s) obj:_persist() end
	function obj:SetLabel(s) btn.Text = s obj:_persist() end
	function obj:SetShape(s)
		obj.Shape = s
		local corner = btn:FindFirstChildOfClass("UICorner")
		if corner then corner.CornerRadius = UDim.new(0, s == "Circle" and 999 or 8) end
		obj:_persist()
	end
	function obj:SetState(v)
		obj.State = v and true or false
		paint()
		obj:_persist()
	end
	function obj:Destroy()
		btn:Destroy()
		Hako._buttons[name] = nil
	end
	paint()
	drag(btn, btn, {
		OnTap = function()
			if cfg.Toggle then
				obj:SetState(not obj.State)
				if cfg.Callback then task.spawn(cfg.Callback, obj.State) end
			elseif cfg.Callback then
				task.spawn(cfg.Callback)
			end
		end,
		OnEnd = function(target)
			obj._pos = target
			obj:_persist()
		end,
	})
	Hako._buttons[name] = obj
	return obj
end

function Hako:FloatingPanel(name, cfg)
	cfg = cfg or {}
	loadLayout()
	local saved = layoutData.panels[name] or {}
	local w, h = cfg.Width or 240, cfg.Height or 300
	local frame = mk("CanvasGroup", {
		BackgroundColor3 = ink.bg, BorderSizePixel = 0, Corner = 5, Stroke = ink.line,
		Position = UDim2.fromOffset(saved.x or cfg.X or 80, saved.y or cfg.Y or 120),
		Size = UDim2.fromOffset(w, h), ZIndex = 35, Parent = gui,
	})
	frame.Visible = saved.visible ~= false and cfg.Visible ~= false
	pcall(function()
		local sh = new("UIShadow", { BlurRadius = 20, Color = Color3.fromRGB(0, 0, 0), Offset = UDim2.fromOffset(0, 6), Spread = 2, Transparency = 0.5 })
		sh.Parent = frame
	end)
	local bar = mk("Frame", { BackgroundColor3 = ink.box, BorderSizePixel = 0, Corner = 5, Size = UDim2.new(1, 0, 0, 30), Parent = frame })
	mk("Frame", { BackgroundColor3 = ink.box, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 5), Parent = bar })
	local aline = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), Parent = bar })
	accentGradient(aline)
	local title = label(bar, name, 30, ink.text)
	title.Position = UDim2.fromOffset(10, 0)
	local close = mk("TextButton", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 0),
		Size = UDim2.fromOffset(28, 30), Font = Enum.Font.Code, Text = "x", TextColor3 = ink.dim, TextSize = 14, Parent = bar,
	})
	local body = mk("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 36),
		Size = UDim2.new(1, -12, 1, -42), CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = ink.accent, Parent = frame,
	})
	mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = body
	local panel = setmetatable({ holder = body, _frame = frame, _title = name }, Group)
	function panel:_persist(pos)
		pos = pos or frame.Position
		layoutData.panels[name] = { x = pos.X.Offset, y = pos.Y.Offset, visible = frame.Visible }
		end
	function panel:Show() frame.Visible = true panel:_persist() end
	function panel:Hide() frame.Visible = false panel:_persist() end
	function panel:Toggle() frame.Visible = not frame.Visible panel:_persist() end
	close.MouseButton1Click:Connect(function() panel:Hide() end)
	drag(frame, bar, { OnEnd = function(target) panel:_persist(target) end })
	Hako._panels[name] = panel
	return panel
end

local function buildCustomize(tab, sideB, sideP)
	local bg = tab:Group("Buttons", sideB)
	local pg = tab:Group("Panels", sideP)
	local rg = tab:Group(" ", sideP)
	local function sortedKeys(t)
		local ks = {}
		for k in pairs(t) do table.insert(ks, k) end
		table.sort(ks)
		return ks
	end
	local function fillButtons()
		for _, c in ipairs(bg.holder:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
		local names = sortedKeys(Hako._buttons)
		if #names == 0 then bg:Label("no custom buttons") end
		for _, n in ipairs(names) do
			local b = Hako._buttons[n]
			bg:Label(n)
			bg:Toggle("Show", { Flag = "__cb_" .. n .. "_vis", Default = b.btn.Visible, Callback = function(v) b:SetVisible(v) end })
			bg:Color("Color", { Flag = "__cb_" .. n .. "_col", Default = b.Color, Callback = function(c) b:SetColor(c) end })
			bg:Slider("Size", { Flag = "__cb_" .. n .. "_size", Min = 36, Max = 120, Default = b.btn.Size.X.Offset, Callback = function(v) b:SetSize(v) end })
			bg:Dropdown("Shape", { Flag = "__cb_" .. n .. "_shape", Values = { "Square", "Circle" }, Default = b.Shape, Callback = function(v) b:SetShape(v) end })
			bg:Input("Label", { Flag = "__cb_" .. n .. "_label", Default = b.btn.Text, Finished = true, Callback = function(v) b:SetLabel(v) end })
			bg:Divider()
		end
	end
	local function fillPanels()
		for _, c in ipairs(pg.holder:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
		local names = sortedKeys(Hako._panels)
		if #names == 0 then pg:Label("no custom panels") end
		for _, n in ipairs(names) do
			local p = Hako._panels[n]
			pg:Toggle(n, { Flag = "__cp_" .. n .. "_vis", Default = p._frame.Visible, Callback = function(v) if v then p:Show() else p:Hide() end end })
		end
	end
	rg:Button("Refresh list", function() fillButtons() fillPanels() end)
	fillButtons()
	fillPanels()
end

function Win:CustomizeTab(name)
	local tab = self:Tab(name or "Customize", "sliders-horizontal")
	buildCustomize(tab, "left", "right")
	return tab
end

local builtinThemes = {
	Hako = { bg = { 18, 18, 18 }, box = { 26, 26, 26 }, row = { 32, 32, 32 }, line = { 52, 52, 52 }, text = { 225, 222, 216 }, dim = { 140, 137, 130 }, accent = { 205, 62, 44 } },
	Midnight = { bg = { 13, 16, 28 }, box = { 20, 25, 42 }, row = { 27, 34, 56 }, line = { 48, 60, 92 }, text = { 220, 228, 245 }, dim = { 130, 145, 175 }, accent = { 80, 140, 255 } },
	Sakura = { bg = { 26, 18, 22 }, box = { 36, 25, 31 }, row = { 46, 32, 40 }, line = { 74, 52, 64 }, text = { 245, 230, 235 }, dim = { 175, 145, 155 }, accent = { 240, 130, 170 } },
	Forest = { bg = { 14, 22, 17 }, box = { 20, 31, 24 }, row = { 27, 41, 32 }, line = { 46, 68, 54 }, text = { 222, 238, 226 }, dim = { 138, 168, 146 }, accent = { 90, 200, 130 } },
	Mono = { bg = { 16, 16, 16 }, box = { 24, 24, 24 }, row = { 32, 32, 32 }, line = { 58, 58, 58 }, text = { 235, 235, 235 }, dim = { 150, 150, 150 }, accent = { 235, 235, 235 } },
}

function Hako:ListThemes()
	local out = {}
	for name in pairs(builtinThemes) do table.insert(out, name) end
	table.sort(out)
	if listfiles and isfolder and isfolder(themesDir()) then
		local ok, files = pcall(listfiles, themesDir())
		if ok then
			for _, f in ipairs(files) do
				local name = f:match("([^/\\]+)%.json$")
				if name and not builtinThemes[name] then table.insert(out, name) end
			end
		end
	end
	return out
end

function Hako:SaveTheme(name)
	if not writefile then return false end
	local out = {}
	for _, key in ipairs({ "bg", "box", "row", "line", "text", "dim", "accent" }) do
		out[key] = rgbOf(ink[key])
	end
	if themeStops then
		local ss = {}
		for _, st in ipairs(themeStops) do
			table.insert(ss, { st.Offset, math.floor(st.Color.R * 255), math.floor(st.Color.G * 255), math.floor(st.Color.B * 255) })
		end
		out.accentGradient = ss
	end
	local ok = pcall(function()
		ensureDir(Hako.Folder)
		ensureDir(themesDir())
		writefile(themePath(name), Http:JSONEncode(out))
	end)
	return ok
end

function Hako:LoadTheme(name)
	local data = builtinThemes[name]
	if not data then
		if not readfile then return false end
		local ok, raw = pcall(readfile, themePath(name))
		if not ok or not raw then return false end
		local ok2, decoded = pcall(function() return Http:JSONDecode(raw) end)
		if not ok2 or type(decoded) ~= "table" then return false end
		data = decoded
	end
	for _, key in ipairs({ "bg", "box", "row", "line", "text", "dim" }) do
		if data[key] then ink[key] = colorOf(data[key]) end
	end
	if data.accentGradient then
		local stops = {}
		for _, s in ipairs(data.accentGradient) do
			table.insert(stops, { Offset = s[1], Color = Color3.fromRGB(s[2], s[3], s[4]) })
		end
		Hako:SetAccentGradient(stops)
	elseif data.accent then
		Hako:SetAccent(colorOf(data.accent))
	end
	repaintTheme()
	return true
end

local function buildTheme(tab, sideC, sideT)
	local g = tab:Group("Colors", sideC)
	local pickers = {}
	local acc
	acc = g:Color("Accent", { Flag = "__theme_accent", Default = ink.accent, Callback = function(c) if not acc.Gradient then Hako:SetAccent(c) end end })
	acc:OnChanged(function() if acc.Gradient then Hako:SetAccentGradient(acc.Gradient.Stops) end end)
	pickers.accent = acc
	for _, item in ipairs({ { "bg", "Background" }, { "box", "Box" }, { "row", "Row" }, { "line", "Line" }, { "text", "Text" }, { "dim", "Dim text" } }) do
		local key = item[1]
		pickers[key] = g:Color(item[2], { Flag = "__theme_" .. key, Default = ink[key], Callback = function(c)
			ink[key] = c
			repaintTheme()
		end })
	end
	local t = tab:Group("Theme", sideT)
	local current = "custom"
	t:Input("Name", { Flag = "__theme_name", Default = "custom", Finished = true, Callback = function(v) if v ~= "" then current = v end end })
	t:Button("Save theme", function() if Hako:SaveTheme(current) then Hako:Notify("theme saved " .. current) end end)
	local dd = t:Dropdown("Load", { Flag = "__theme_load", Values = Hako:ListThemes(), AllowNull = true })
	t:Button("Load selected", function()
		if dd.Value and Hako:LoadTheme(dd.Value) then
			for key, picker in pairs(pickers) do picker:Set(ink[key]) end
			Hako:Notify("theme " .. dd.Value)
		end
	end)
	t:Button("Refresh list", function() dd:SetValues(Hako:ListThemes()) end)
end

function Win:ThemeTab(name)
	local tab = self:Tab(name or "Theme", "palette")
	buildTheme(tab, "left", "right")
	return tab
end

local watermarkObj
function Hako:Watermark(cfg)
	cfg = cfg or {}
	loadLayout()
	local saved = (layoutData.ui and layoutData.ui.watermark) or {}
	if watermarkObj then
		watermarkObj.Visible = cfg.Visible ~= false
		return watermarkObj
	end
	local holder = mk("TextButton", {
		BackgroundColor3 = ink.box, BorderSizePixel = 0, Corner = 4, Stroke = ink.line,
		Position = UDim2.fromOffset(saved.x or cfg.X or 10, saved.y or cfg.Y or 48),
		Size = UDim2.fromOffset(10, 24), AutomaticSize = Enum.AutomaticSize.X,
		Font = Enum.Font.Code, Text = "", AutoButtonColor = false, ZIndex = 40, Parent = gui,
	})
	local bar = mk("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Corner = 2, Position = UDim2.fromOffset(3, 4), Size = UDim2.fromOffset(3, 16), Parent = holder })
	accentGradient(bar)
	local text = label(holder, "", 24)
	text.Position = UDim2.fromOffset(10, 0)
	text.Size = UDim2.new(0, 10, 0, 24)
	text.AutomaticSize = Enum.AutomaticSize.X
	mk("UIPadding", { PaddingRight = UDim.new(0, 10) }).Parent = holder
	holder.Visible = cfg.Visible ~= false and saved.visible ~= false
	drag(holder, holder, { OnEnd = function(target)
		local wm = layoutData.ui.watermark or {}
		wm.x, wm.y, wm.visible = target.X.Offset, target.Y.Offset, holder.Visible
		setUi("watermark", wm)
	end })
	local frames = 0
	game:GetService("RunService").RenderStepped:Connect(function() frames += 1 end)
	task.spawn(function()
		while holder.Parent do
			task.wait(0.5)
			local ping = 0
			pcall(function()
				ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue())
			end)
			local fmt = cfg.Text or "{name} | {fps} fps | {ping} ms"
			text.Text = fmt:gsub("{name}", plr.DisplayName):gsub("{fps}", tostring(frames * 2)):gsub("{ping}", tostring(ping))
			frames = 0
		end
	end)
	watermarkObj = holder
	return holder
end

function Hako:SetWatermarkVisible(v)
	local holder = Hako:Watermark({ Visible = v })
	holder.Visible = v and true or false
	local wm = layoutData.ui.watermark or {}
	wm.visible = holder.Visible
	wm.x, wm.y = holder.Position.X.Offset, holder.Position.Y.Offset
	setUi("watermark", wm)
end

function Hako:ListConfigs()
	if delfile and isfile then
		if isfile(cfgPath("None")) then pcall(delfile, cfgPath("None")) end
		if isfile(cfgPath("none")) then pcall(delfile, cfgPath("none")) end
	end
	local out, seen = {}, {}
	local function scan(dir)
		if listfiles and isfolder and isfolder(dir) then
			for _, f in ipairs(listfiles(dir)) do
				local name = f:match("([^/\\]+)%.json$")
				if name and not seen[name] then
					seen[name] = true
					table.insert(out, name)
				end
			end
		end
	end
	scan(Hako.Folder)
	table.sort(out)
	return out
end


Hako._configUIs = Hako._configUIs or {}
function Hako:_registerConfigUI(dd, nameBox, folder, refreshFn)
	table.insert(Hako._configUIs, { dd = dd, nameBox = nameBox, folder = folder, refresh = refreshFn })
end

function Hako:DeleteConfig(name)
	name = trimName(name)
	if not name or name == "" or name:lower() == "none" or badConfigName(name) then return false end
	if not delfile or not isfile or not isfile(cfgPath(name)) then return false end
	local ok = pcall(delfile, cfgPath(name))
	if not ok or isfile(cfgPath(name)) then return false end
	local autoPath = Hako.Folder .. "/autoload.txt"
	if readfile and isfile(autoPath) then
		local okAuto, auto = pcall(readfile, autoPath)
		if okAuto and type(auto) == "string" and auto:gsub("^%s+", ""):gsub("%s+$", "") == name then
			pcall(delfile, autoPath)
		end
	end
	if Hako._configName == name then Hako._configName = nil end
	for _, ui in ipairs(Hako._configUIs or {}) do
		if ui.folder == nil or ui.folder == Hako.Folder then
			if ui.refresh then pcall(ui.refresh)
			elseif ui.dd then pcall(function() ui.dd:SetValues(Hako:ListConfigs()) end) end
			if ui.nameBox and ui.nameBox.Value == name then pcall(function() ui.nameBox:Set("", true) end) end
		end
	end
	return true
end

local function buildConfig(tab, side)
	local g = tab:Group("Config", side)
	local nameBox = g:Input("Config name", { Flag = "__cfg_name", Placeholder = "name" })
	local dd
	local function refresh(selectName)
		dd:SetValues(Hako:ListConfigs())
		if selectName then dd:Set(selectName) end
	end
	g:Button("Create config", function()
		local name = trimName(nameBox.Value)
		if not name or name == "" then Hako:Notify("enter a config name") return end
		if badConfigName(name) then Hako:Notify("invalid config name: " .. name) return end
		if table.find(Hako:ListConfigs(), name) then Hako:Notify("config already exists: " .. name) return end
		if Hako:Save(name) then
			refresh(name)
			Hako:Notify("created " .. name)
		else
			Hako:Notify("create failed: " .. name)
		end
	end)
	dd = g:Dropdown("Config list", { Flag = "__cfg_load", Values = Hako:ListConfigs(), AllowNull = true })
	Hako:_registerConfigUI(dd, nameBox, Hako.Folder)
	g:Button("Load config", function()
		if dd.Value then
			local ok, reason = Hako:Load(dd.Value, true)
			Hako:Notify(ok and ("loaded " .. dd.Value) or ("load failed: " .. dd.Value .. (reason and (" (" .. reason .. ")") or "")))
		end
	end)
	g:Button("Save config", function()
		if dd.Value then if Hako:Save(dd.Value) then Hako:Notify("saved " .. dd.Value) else Hako:Notify("save failed: " .. dd.Value) end end
	end)
	g:Button("Delete config", { Double = true, Callback = function()
		local name = dd.Value
		if name and Hako:DeleteConfig(name) then
			refresh()
			Hako:Notify("deleted " .. name)
		elseif name then
			refresh()
			Hako:Notify("delete failed: " .. name)
		end
	end })
	g:Button("Set as autoload", function()
		local name = dd.Value
		if not name then return end
		local ok = false
		if writefile then
			if makefolder and not (isfolder and isfolder(Hako.Folder)) then pcall(makefolder, Hako.Folder) end
			ok = pcall(writefile, Hako.Folder .. "/autoload.txt", name)
		end
		Hako:Notify(ok and ("autoload: " .. name) or ("autoload failed: " .. name))
	end)
	g:Button("Refresh list", function() refresh() end)
end

function Win:ConfigTab(name)
	local tab = self:Tab(name or "Config", "save")
	buildConfig(tab, "left")
	local u = tab:Group("Library", "right")
	u:Button("Unload", { Double = true, Callback = function() Hako:Unload() end })
	return tab
end

local function buildNotify(tab, side)
	local g = tab:Group("Notifications", side)
	local presets = { TopRight = { 1, 0 }, TopLeft = { 0, 0 }, BottomRight = { 1, 1 }, BottomLeft = { 0, 1 } }
	local function presetName()
		for name, a in pairs(presets) do
			if Hako.NotifyAnchor.X == a[1] and Hako.NotifyAnchor.Y == a[2] then return name end
		end
		return "TopRight"
	end
	g:Dropdown("Position", { Flag = "__notify_pos", Values = { "TopRight", "TopLeft", "BottomRight", "BottomLeft" }, Default = presetName(), Callback = function(v)
		local a = presets[v]
		if a then Hako:SetNotifyPosition(a[1], a[2], Hako.NotifyOffset.X, Hako.NotifyOffset.Y) end
	end })
	g:Slider("X offset", { Flag = "__notify_x", Min = -300, Max = 300, Default = Hako.NotifyOffset.X, Callback = function(v)
		Hako:SetNotifyPosition(Hako.NotifyAnchor.X, Hako.NotifyAnchor.Y, v, Hako.NotifyOffset.Y)
	end })
	g:Slider("Y offset", { Flag = "__notify_y", Min = -300, Max = 300, Default = Hako.NotifyOffset.Y, Callback = function(v)
		Hako:SetNotifyPosition(Hako.NotifyAnchor.X, Hako.NotifyAnchor.Y, Hako.NotifyOffset.X, v)
	end })
	g:Dropdown("Slide from", { Flag = "__notify_from", Values = { "Right", "Left", "Top", "Bottom" }, Default = Hako.NotifyFrom or "Right", Callback = function(v)
		Hako:SetNotifyFrom(v)
		Hako:Notify({ Title = "hako", Text = "from " .. v, Time = 2 })
	end })
	g:Button("Test notification", function() Hako:Notify({ Title = "hako", Text = "notification test", Time = 3 }) end)
end

local function buildAppearance(win, tab, side)
	local g = tab:Group("Appearance", side)
	local ui = layoutData.ui or {}
	local fontNames = {}
	for _, item in ipairs(Enum.Font:GetEnumItems()) do if item.Name ~= "Unknown" then table.insert(fontNames, item.Name) end end
	table.sort(fontNames)
	g:Dropdown("Font", { Flag = "__ui_font", Values = fontNames, Searchable = true, Default = ui.font or "Code", Callback = function(v)
		Hako:SetFont(v)
		setUi("font", v)
	end })
	g:Input("Custom font", { Flag = "__ui_fontid", Default = ui.fontId or "", Placeholder = "font url (.ttf) or asset id", Callback = function(v)
		v = tostring(v or ""):gsub("^%s+", ""):gsub("%s+$", "")
		setUi("fontId", v)
		if v:match("^https?://") then
			if v:match("%.[tToO][tTfF][fF]") then Hako:SetFontFromUrl(v) end
		elseif v ~= "" then
			Hako:SetFont(v)
		else
			Hako:SetFont((layoutData.ui or {}).font or "Code")
		end
	end })
	g:Dropdown("DPI scale", { Flag = "__ui_dpi", Values = { "50%", "75%", "100%", "125%", "150%", "200%" }, Default = (ui.dpi or 100) .. "%", Callback = function(v)
		local n = tonumber(tostring(v):gsub("%%", "")) or 100
		Hako:SetDPIScale(n)
		setUi("dpi", n)
	end })
	g:Slider("Text size", { Flag = "__ui_text", Min = 0.8, Max = 1.4, Step = 0.05, Default = ui.textScale or 1, Callback = function(v)
		Hako:SetTextScale(v)
		setUi("textScale", v)
	end })
	g:Slider("Transparency", { Flag = "__ui_trans", Min = 0, Max = 0.8, Step = 0.05, Default = ui.transparency or 0, Callback = function(v)
		Hako.WindowTransparency = v
		if win._open then win.frame.GroupTransparency = v end
		setUi("transparency", v)
	end })
	g:Slider("Corner radius", { Flag = "__ui_corner", Min = 0, Max = 2, Step = 0.1, Default = ui.cornerScale or 1, Callback = function(v)
		Hako:SetCornerScale(v)
		setUi("cornerScale", v)
	end })
	g:Slider("Stroke thickness", { Flag = "__ui_stroke", Min = 0, Max = 3, Step = 0.25, Default = ui.strokeScale or 1, Callback = function(v)
		Hako:SetStrokeScale(v)
		setUi("strokeScale", v)
	end })
	g:Slider("Edge glow", { Flag = "__ui_glow", Min = 0, Max = 1, Step = 0.05, Default = ui.glow or Hako.Glow, Callback = function(v)
		Hako:SetGlow(v)
		setUi("glow", v)
	end })
	g:Dropdown("Tab position", { Flag = "__ui_tabpos", Values = { "Left", "Right", "Top" }, Default = win._tabPos or "Left", Callback = function(v)
		win:SetTabPosition(v)
	end })
	g:Input("Background image", { Flag = "__ui_bg", Default = ui.bgImage or "", Finished = true, Callback = function(v)
		win:SetBackground(v ~= "" and v or "")
		setUi("bgImage", v)
	end })
	g:Slider("Background transparency", { Flag = "__ui_bgtrans", Min = 0, Max = 1, Step = 0.05, Default = ui.bgTrans or 0.85, Callback = function(v)
		win:SetBackground(nil, v)
		setUi("bgTrans", v)
	end })
	g:Slider("Accent flow speed", { Flag = "__ui_speed", Min = 0, Max = 0.5, Step = 0.02, Default = ui.accentSpeed or 0.12, Callback = function(v)
		Hako.AccentSpeed = v
		setUi("accentSpeed", v)
	end })
	g:Input("Cursor image", { Flag = "__ui_cursor", Default = ui.cursor or "", Finished = true, Callback = function(v)
		Hako:SetCursor(v ~= "" and v or nil)
		setUi("cursor", v)
	end })
	g:Toggle("Watermark", { Flag = "__ui_watermark", Default = ui.watermark and ui.watermark.visible or false, Callback = function(v)
		Hako:SetWatermarkVisible(v)
	end })
	g:Toggle("Drag ghost outline", { Flag = "__ui_dragghost", Default = ui.dragGhost ~= false, Callback = function(v)
		Hako.DragGhost = v
		setUi("dragGhost", v)
	end })
end

function Win:UITab(name)
	local tab = self:Tab(name or "UI", "settings")
	buildConfig(tab, "left")
	buildTheme(tab, "right", "left")
	buildAppearance(self, tab, "right")
	buildNotify(tab, "right")
	local u = tab:Group("Library", "right")
	u:Button("Unload", { Double = true, Callback = function() Hako:Unload() end })
	return tab
end

local function configExcluded(flag)
	if type(flag) ~= "string" then return false end
	if Hako._configExclude[flag] then return true end
	for _, suffix in ipairs({ "Gradient", "Transparency", "Mode" }) do
		if flag:sub(-#suffix) == suffix and Hako._configExclude[flag:sub(1, #flag - #suffix)] then return true end
	end
	return false
end

function Hako:SetConfigLoadExclude(flag, excluded)
	if type(flag) ~= "string" or flag == "" then return end
	if excluded == false then Hako._configExclude[flag] = nil else Hako._configExclude[flag] = true end
end

function Hako:Save(name)
	name = trimName(name)
	if not name or name == "" or name:lower() == "none" then return false, "invalid name" end
	if badConfigName(name) then
		Hako:Notify("invalid config name: " .. name)
		return false, "invalid name"
	end
	if not writefile then return false end
	local out = {}
	local function rgb(c) return { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) } end
	for flag, v in pairs(Hako.Flags) do
		if flag:sub(1, 2) == "__" then
		elseif typeof(v) == "Color3" then out[flag] = rgb(v)
		elseif type(v) == "table" and v.Stops then
			local ss = {}
			for _, st in ipairs(v.Stops) do table.insert(ss, { st.Offset, math.floor(st.Color.R * 255), math.floor(st.Color.G * 255), math.floor(st.Color.B * 255) }) end
			out[flag] = { Stops = ss, Rotation = v.Rotation }
		elseif type(v) == "table" and v.From and typeof(v.From) == "Color3" then out[flag] = { From = rgb(v.From), To = rgb(v.To), Rotation = v.Rotation }
		else out[flag] = v end
	end
	for _, entry in ipairs(Hako._elements) do
		local obj = entry.obj
		if obj and obj.Flag and obj.Flag:sub(1, 2) ~= "__" then
			if obj.Value == nil and out[obj.Flag] == nil then out[obj.Flag] = { __nil = true } end
			if obj.SetGradient and obj.Gradient == nil and out[obj.Flag .. "Gradient"] == nil then out[obj.Flag .. "Gradient"] = { __nil = true } end
			if obj.SetGradient and obj.Transparency == nil and out[obj.Flag .. "Transparency"] == nil then out[obj.Flag .. "Transparency"] = { __nil = true } end
		end
	end
	loadLayout()
	out.__buttons = layoutData.buttons
	out.__panels = layoutData.panels
	out.__notify = layoutData.notify
	out.__ui = layoutData.ui
	local ok = pcall(function()
		ensureDir(Hako.Folder)
		writefile(cfgPath(name), Http:JSONEncode(out))
	end)
	if ok then Hako._configName = name end
	return ok
end

function Hako:Load(name, fireCallbacks)
	name = trimName(name)
	if not name or name == "" or name:lower() == "none" or badConfigName(name) then return false, "invalid name" end
	if not readfile or not isfile then return false, "file access unavailable" end
	local path = cfgPath(name)
	if not isfile(path) then return false, "file not found" end
	local ok, decoded = pcall(function() return Http:JSONDecode(readfile(path)) end)
	if not ok or type(decoded) ~= "table" then return false, "corrupt file" end
	if type(decoded.objects) == "table" then return false, "old format" end
	local entries, matchable = 0, 0
	for flag in pairs(decoded) do
		if type(flag) == "string" and flag:sub(1, 2) ~= "__" and not configExcluded(flag) then
			entries += 1
			if Hako._set[flag] or (flag:sub(-8) == "Gradient" and Hako._grad[flag:sub(1, #flag - 8)]) then matchable += 1 end
		end
	end
	if entries > 0 and matchable == 0 then return false, "nothing applied" end
	loadLayout()
	if type(decoded.__buttons) == "table" then
		layoutData.buttons = decoded.__buttons
		for n, s in pairs(decoded.__buttons) do
			local b = Hako._buttons[n]
			if b then
				b.btn.Position = UDim2.fromOffset(s.x or 16, s.y or 140)
				if s.label then b:SetLabel(s.label) end
				if s.size then b:SetSize(s.size) end
				if s.shape then b:SetShape(s.shape) end
				if s.color then b:SetColor(colorOf(s.color)) end
				b:SetState(s.state or false)
				b:SetVisible(s.visible ~= false)
			end
		end
	end
	if type(decoded.__panels) == "table" then
		layoutData.panels = decoded.__panels
		for n, s in pairs(decoded.__panels) do
			local p = Hako._panels[n]
			if p then
				p._frame.Position = UDim2.fromOffset(s.x or 80, s.y or 120)
				if s.visible == false then p:Hide() else p:Show() end
			end
		end
	end
	if type(decoded.__ui) == "table" then
		layoutData.ui = decoded.__ui
		applyUi()
	end
	if type(decoded.__notify) == "table" then
		local n = decoded.__notify
		if n.from then Hako.NotifyFrom = n.from end
		Hako.NotifyAnchor = Vector2.new(n.ax or 1, n.ay or 0)
		Hako.NotifyOffset = Vector2.new(n.x or -10, n.y or 10)
		layoutData.notify = n
		applyNotifyPos()
	end
	local appliedFlags = {}
	for flag, v in pairs(decoded) do
		if type(flag) ~= "string" or flag:sub(1, 2) == "__" or configExcluded(flag) then continue end
		if type(v) == "table" and v.__nil then
			if flag:sub(-8) == "Gradient" then
				local base = flag:sub(1, #flag - 8)
				local gset = Hako._grad[base]
				if gset and pcall(gset, nil) then appliedFlags[base] = true end
			else
				local set = Hako._set[flag]
				if set and pcall(set, nil) then appliedFlags[flag] = true end
			end
			continue
		end
		if flag:sub(-8) == "Gradient" and type(v) == "table" and (v.Stops or v.From) then
			local base = flag:sub(1, #flag - 8)
			local gset = Hako._grad[base]
			if gset then
				local okg = pcall(function()
					if v.Stops and #v.Stops > 0 then
						local ss = {}
						for _, st in ipairs(v.Stops) do table.insert(ss, { Offset = st[1], Color = Color3.fromRGB(st[2], st[3], st[4]) }) end
						gset({ Stops = ss, Rotation = v.Rotation or 0, From = ss[1].Color, To = ss[#ss].Color })
					elseif v.From and v.To then
						gset({ From = Color3.fromRGB(v.From[1], v.From[2], v.From[3]), To = Color3.fromRGB(v.To[1], v.To[2], v.To[3]), Rotation = v.Rotation or 0 })
					end
				end)
				if okg then appliedFlags[base] = true end
			end
		end
		local set = Hako._set[flag]
		if set then
			local okSet = pcall(function()
				if type(v) == "table" and #v == 3 and type(v[1]) == "number" and Hako.Flags[flag] and typeof(Hako.Flags[flag]) == "Color3" then set(Color3.fromRGB(v[1], v[2], v[3])) else set(v) end
			end)
			if okSet then appliedFlags[flag] = true end
		end
	end
	local applied = 0
	for _ in pairs(appliedFlags) do applied += 1 end
	if entries > 0 and applied == 0 then return false, "nothing applied" end
	Hako._configName = name
	if fireCallbacks ~= false then
		for _, entry in ipairs(Hako._elements) do
			local obj = entry.obj
			if obj and obj.Flag and appliedFlags[obj.Flag] and not configExcluded(obj.Flag) and type(obj.Set) == "function" then
				if obj.GetState then
					if obj.ChangedCallback then task.spawn(obj.ChangedCallback, obj.Value) end
				else
					pcall(function()
						if obj.Gradient and obj.SetGradient then obj:SetGradient(obj.Gradient) else obj:Set(obj.Value) end
					end)
				end
			end
		end
	end
	return true, applied
end

function Hako:Unload()
	Hako.Unloaded = true
	closePopups()
	searchBack = nil
	watermarkObj = nil
	table.clear(accentGrads)
	Hako:SetCursor(nil)
	if gui then gui:Destroy() gui = nil end
	Hako._elements = {}
	Hako._wins = {}
	Hako._set = {}
	Hako._grad = {}
	Hako._refresh = {}
	Hako._configUIs = {}
	Hako._buttons = {}
	Hako._panels = {}
	Hako.Toggles = {}
	Hako.Options = {}
	local flagKeys = {}
	for k in pairs(Hako.Flags) do table.insert(flagKeys, k) end
	for _, k in ipairs(flagKeys) do Hako.Flags[k] = nil end
	Hako._configName = "default"
	Hako.NotifyAnchor = Vector2.new(1, 0)
	Hako.NotifyOffset = Vector2.new(-10, 10)
	Hako.NotifyFrom = "Right"
	layoutData = { buttons = {}, panels = {}, notify = nil, ui = {} }
	layoutLoaded = false
end

Hako.Toggles = {}
Hako.Options = {}
Hako.Scheme = setmetatable({}, {
	__index = function(_, k)
		if k == "AccentColor" then return ink.accent end
		if k == "BackgroundColor" then return ink.bg end
		if k == "MainColor" then return ink.box end
		if k == "OutlineColor" then return ink.line end
		if k == "FontColor" then return ink.text end
		if k == "Font" then return Hako.Font end
		if k == "RedColor" or k == "DestructiveColor" then return Color3.fromRGB(220, 38, 38) end
		if k == "DarkColor" then return Color3.new(0, 0, 0) end
		if k == "WhiteColor" then return Color3.new(1, 1, 1) end
		return nil
	end,
	__newindex = function(_, k, v)
		if k == "AccentColor" then Hako:SetAccent(v)
		elseif k == "BackgroundColor" then ink.bg = v repaintTheme()
		elseif k == "MainColor" then ink.box = v repaintTheme()
		elseif k == "OutlineColor" then ink.line = v repaintTheme()
		elseif k == "FontColor" then ink.text = v repaintTheme()
		elseif k == "Font" then Hako:SetFont(v) end
	end,
})

local unloadCbs = {}
local unloadCleanups = {}
function Hako:OnUnload(fn) table.insert(unloadCbs, fn) end
local origUnload = Hako.Unload
function Hako:Unload()
	for _, fn in ipairs(unloadCbs) do pcall(fn) end
	unloadCbs = {}
	for _, fn in ipairs(unloadCleanups) do pcall(fn) end
	origUnload(Hako)
end

function Hako:SetNotifySide(side)
	local map = {
		Left = { 0, 0.5, 10, 0 }, Right = { 1, 0, -10, 10 },
		TopLeft = { 0, 0, 10, 10 }, TopRight = { 1, 0, -10, 10 },
		BottomLeft = { 0, 1, 10, -10 }, BottomRight = { 1, 1, -10, -10 },
	}
	local m = map[side]
	if m then Hako:SetNotifyPosition(m[1], m[2], m[3], m[4]) end
end
Hako.DPIScale = 100
function Hako:SetDPIScale(pct)
	pct = math.clamp(tonumber(pct) or 100, 25, 300)
	Hako.DPIScale = pct
	for _, win in ipairs(Hako._wins) do
		if win._dpiScale then win._dpiScale.Scale = pct / 100 end
	end
	for i = #dpiFollowers, 1, -1 do
		if dpiFollowers[i](pct / 100) == false then table.remove(dpiFollowers, i) end
	end
end
function Hako:AddDraggableLabel(text)
	Hako:Watermark({ Text = text })
	return { SetText = function(_, t) Hako:Watermark({ Text = t }) end }
end

local function wrapElement(obj, kind, extra)
	local origSet = obj.Set
	if not obj.SetValue and origSet then
		function obj:SetValue(v, silent) origSet(obj, v, silent) end
	end
	if kind == "color" and not obj.SetValueRGB and origSet then
		function obj:SetValueRGB(c) origSet(obj, c) end
	end
	if kind == "key" then
		obj.Modifiers = obj.Modifiers or {}
		local origSet = obj.Set
		function obj:SetValue(v)
			if type(v) == "table" then
				if v[1] then origSet(obj, v[1]) end
				if v[2] and obj.SetMode then obj:SetMode(v[2]) end
			else
				origSet(obj, v)
			end
		end
	end
	if extra then for k, v in pairs(extra) do obj[k] = v end end
	return obj
end

local wrapGroup, wrapTab

local function addAttachments(obj)
	local origColor, origKey = obj.AddColorPicker, obj.AddKeyPicker
	if origColor then
		function obj:AddColorPicker(id, cfg)
			cfg = cfg or {}
			local c = origColor(obj, id, {
				Flag = id, Default = cfg.Default, Transparency = cfg.Transparency,
				Callback = cfg.Callback,
			})
			Hako.Options[id] = wrapElement(c, "color")
			return Hako.Options[id]
		end
	end
	if origKey then
		function obj:AddKeyPicker(id, cfg)
			cfg = cfg or {}
			local k = origKey(obj, id, {
				Flag = id, Default = cfg.Default, Mode = cfg.Mode,
				SyncToggleState = cfg.SyncToggleState, Callback = cfg.Callback,
				ChangedCallback = cfg.ChangedCallback,
			})
			Hako.Options[id] = wrapElement(k, "key")
			return Hako.Options[id]
		end
	end
	return obj
end

wrapGroup = function(group)
	local w = { _hako = group }
	local methods = {}
	function methods:AddToggle(id, cfg)
		cfg = cfg or {}
		local t = group:Toggle(cfg.Text or id, {
			Flag = id, Default = cfg.Default, Callback = cfg.Callback,
		})
		Hako.Toggles[id] = addAttachments(wrapElement(t, "toggle"))
		return Hako.Toggles[id]
	end
	methods.AddCheckbox = methods.AddToggle
	function methods:AddSlider(id, cfg)
		cfg = cfg or {}
		local step = cfg.Rounding and (10 ^ -cfg.Rounding) or cfg.Step
		local s = group:Slider(cfg.Text or id, {
			Flag = id, Min = cfg.Min, Max = cfg.Max, Default = cfg.Default, Step = step,
			Prefix = cfg.Prefix, Suffix = cfg.Suffix, Callback = cfg.Callback,
			FormatDisplayValue = cfg.FormatDisplayValue and function(v)
				return cfg.FormatDisplayValue(s, v)
			end or nil,
		})
		Hako.Options[id] = wrapElement(s, "slider")
		return Hako.Options[id]
	end
	function methods:AddInput(id, cfg)
		cfg = cfg or {}
		local i = group:Input(cfg.Text or id, {
			Flag = id, Default = cfg.Default, Numeric = cfg.Numeric, Finished = cfg.Finished,
			Placeholder = cfg.Placeholder, MaxLength = cfg.MaxLength, Callback = cfg.Callback,
		})
		Hako.Options[id] = wrapElement(i, "input")
		return Hako.Options[id]
	end
	function methods:AddDropdown(id, cfg)
		cfg = cfg or {}
		local values, keyOf = cfg.Values, nil
		if values and not cfg.SpecialType then
			local isDict = false
			for k in pairs(values) do if type(k) ~= "number" then isDict = true break end end
			if isDict then
				keyOf = {}
				local labels = {}
				for k, label in pairs(values) do
					table.insert(labels, label)
					keyOf[label] = k
				end
				values = labels
			end
		end
		local default = cfg.Default
		if type(default) == "number" and values then default = values[default] end
		if keyOf and default ~= nil and values then
			for label, k in pairs(keyOf) do if k == default then default = label break end end
		end
		local function convert(v)
			if cfg.Multi then
				local map = {}
				if type(v) == "table" then
					for _, item in ipairs(v) do map[keyOf and keyOf[item] or item] = true end
				end
				return map
			end
			if keyOf and v ~= nil then return keyOf[v] end
			return v
		end
		local d = group:Dropdown(cfg.Text or id, {
			Flag = id, Values = values, Default = default, Multi = cfg.Multi,
			Searchable = cfg.Searchable, AllowNull = cfg.AllowNull,
			SpecialType = cfg.SpecialType, ExcludeLocalPlayer = cfg.ExcludeLocalPlayer,
			Callback = cfg.Callback and function(v) cfg.Callback(convert(v)) end or nil,
		})
		local proxy = setmetatable({}, {
			__index = function(_, k)
				if k == "Value" then return convert(d.Value) end
				local v = d[k]
				if type(v) == "function" then return function(_, ...) return v(d, ...) end end
				return v
			end,
			__newindex = function(_, k, v) d[k] = v end,
		})
		function proxy:SetValue(v)
			if cfg.Multi and type(v) == "table" then
				local arr = {}
				for item, on in pairs(v) do
					if on then
						local label = item
						if keyOf then
							for l, kk in pairs(keyOf) do if kk == item then label = l break end end
						end
						table.insert(arr, label)
					end
				end
				d:Set(arr)
			else
				local label = v
				if keyOf and v ~= nil then
					for l, kk in pairs(keyOf) do if kk == v then label = l break end end
				end
				d:Set(label)
			end
		end
		function proxy:OnChanged(fn)
			d:OnChanged(function(v) fn(convert(v)) end)
		end
		Hako.Options[id] = proxy
		return proxy
	end
	function methods:AddButton(a, b)
		local text, func, double
		if type(a) == "table" then
			text, func, double = a.Text, a.Func or a.Callback, a.DoubleClick
		else
			text, func = a, b
		end
		local btn = group:Button(text, { Double = double, Callback = func })
		local origAdd = btn.AddButton
		function btn:AddButton(a2, b2)
			local t2, f2, d2
			if type(a2) == "table" then t2, f2, d2 = a2.Text, a2.Func or a2.Callback, a2.DoubleClick
			else t2, f2 = a2, b2 end
			return origAdd(btn, t2, { Double = d2, Callback = f2 })
		end
		return btn
	end
	function methods:AddLabel(a, b, c)
		local id, text
		if type(a) == "string" and type(b) == "table" then
			id, text = a, b.Text
		elseif type(c) == "string" then
			id, text = c, a
		else
			text = a
		end
		local l = group:Label(text or "")
		addAttachments(wrapElement(l, "label"))
		if id then Hako.Options[id] = l end
		return l
	end
	function methods:AddDivider()
		return group:Divider()
	end
	function methods:AddDependencyBox()
		local dep = group:Depbox()
		return wrapGroup(dep)
	end
	function methods:SetupDependency(deps)
		local converted = {}
		for _, pair in ipairs(deps) do
			table.insert(converted, { pair[1], pair[2] })
		end
		group:SetupDependency(converted)
	end
	return setmetatable(w, {
		__index = function(_, k)
			if methods[k] then return methods[k] end
			local v = group[k]
			if type(v) == "function" then return function(_, ...) return v(group, ...) end end
			return v
		end,
	})
end

wrapTab = function(tab)
	local w = { _hako = tab }
	local methods = {}
	local function sideOf(s)
		if s == 2 or (type(s) == "string" and s:lower() == "right") then return "right" end
		return "left"
	end
	function methods:AddGroupbox(a, b)
		local name, side, icon, collapsed
		if type(a) == "table" then
			name, side, icon, collapsed = a.Name, sideOf(a.Side), a.IconName or a.Icon, a.Collapsed
		else
			name, side, icon = a, "left", b
		end
		return wrapGroup(tab:Group(name or "", side, { Icon = icon, Collapsed = collapsed }))
	end
	function methods:AddLeftGroupbox(name, icon)
		return wrapGroup(tab:Group(name or "", "left", { Icon = icon }))
	end
	function methods:AddRightGroupbox(name, icon)
		return wrapGroup(tab:Group(name or "", "right", { Icon = icon }))
	end
	function methods:AddTabbox(a)
		local side = type(a) == "table" and sideOf(a.Side) or "left"
		local tb = tab:TabBox(side)
		local tw2 = { _hako = tb }
		function tw2:AddTab(name)
			return wrapGroup(tb:Tab(name))
		end
		return tw2
	end
	function methods:AddLeftTabbox() return methods.AddTabbox(w, { Side = "Left" }) end
	function methods:AddRightTabbox() return methods.AddTabbox(w, { Side = "Right" }) end
	local warnGroup, warnPara
	function methods:UpdateWarningBox(cfg)
		cfg = cfg or {}
		if cfg.Visible == false then
			if warnGroup then warnGroup.holder.Visible = false end
			return
		end
		if not warnGroup then
			warnGroup = tab:Group(cfg.Title or "Warning", "left", { Icon = "triangle-alert" })
			warnPara = warnGroup:Paragraph(cfg.Title or "Warning", cfg.Text or "")
		else
			warnGroup.holder.Visible = true
			if warnPara and warnPara.SetText then warnPara:SetText(cfg.Text or "") end
		end
	end
	function methods:AddKeyBox(fn)
		local g = wrapGroup(tab:Group("Key", "left"))
		g:AddInput("HakoKeyBox", {
			Text = "Key", Placeholder = "enter key", Finished = true,
			Callback = function(v) if fn then fn(v) end end,
		})
		return g
	end
	return setmetatable(w, {
		__index = function(_, k)
			if methods[k] then return methods[k] end
			local v = tab[k]
			if type(v) == "function" then return function(_, ...) return v(tab, ...) end end
			return v
		end,
	})
end

function Hako:CreateWindow(cfg)
	cfg = cfg or {}
	local win = Hako:Window({
		Title = cfg.Title, Footer = cfg.Footer, Size = cfg.Size,
		BackgroundImage = cfg.BackgroundImage ~= "" and cfg.BackgroundImage or nil,
		Cursor = cfg.ShowCustomCursor and true or nil,
		Font = cfg.Font,
	})
	if cfg.NotifySide then Hako:SetNotifySide(cfg.NotifySide) end
	local w = { _hako = win, Tabs = {} }
	function w:AddTab(a, icon)
		local name = a
		if type(a) == "table" then name, icon = a.Name, a.Icon end
		local tab = wrapTab(win:Tab(name, icon))
		w.Tabs[name] = tab
		return tab
	end
	function w:AddKeyTab(name)
		return w:AddTab(name, "key")
	end
	function w:Toggle() win:Toggle() end
	function w:ChangeTitle(t) win:SetTitle(t) end
	function w:SetFooter(t) win:SetFooter(t) end
	function w:SetAlwaysOnTop(on)
		if gui then gui.DisplayOrder = on and 100 or 0 end
	end
	function w:SetCornerRadius(r) Hako:SetCornerScale(r / 4 * 1.3) end
	return w
end

local origNotify = Hako.Notify
function Hako:Notify(a, dur, ...)
	if type(a) == "table" and a.Description ~= nil and a.Text == nil then
		return origNotify(Hako, { Title = a.Title, Text = a.Description, Time = a.Time })
	end
	return origNotify(Hako, a, dur, ...)
end

local flagObjs = {}
table.insert(unloadCleanups, function() table.clear(flagObjs) end)
local rawFlags = Hako.Flags
Hako.Flags = setmetatable({}, {
	__index = function(_, k)
		if flagObjs[k] ~= nil then return flagObjs[k] end
		return rawFlags[k]
	end,
	__newindex = function(_, k, v) rawFlags[k] = v end,
	__pairs = function() return pairs(rawFlags) end,
})
Hako.Version = "hako"
Hako.Themes = { "Dark", "Light", "Rose", "Hako", "Midnight", "Sakura", "Forest", "Mono" }

local function registerFlag(flag, obj)
	if not flag then return obj end
	flagObjs[flag] = obj
	if obj.Value ~= nil and rawFlags[flag] == nil then rawFlags[flag] = obj.Value end
	if obj.OnChanged then
		obj:OnChanged(function(v) rawFlags[flag] = v end)
	end
	return obj
end

local function syncCurrent(obj)
	obj.CurrentValue = obj.Value
	if obj.OnChanged then obj:OnChanged(function(v) obj.CurrentValue = v end) end
	if not obj.Set then function obj:Set(v) obj:SetValue(v) end end
	obj.value = obj.Value
	if obj.OnChanged then obj:OnChanged(function(v) obj.value = v end) end
	obj.MoveTo = obj.MoveTo or function() end
	obj.MoveToTop = obj.MoveToTop or function() end
	obj.MoveToBottom = obj.MoveToBottom or function() end
	obj.MoveUp = obj.MoveUp or function() end
	obj.MoveDown = obj.MoveDown or function() end
	return obj
end

local function normKeys(cfg)
	if type(cfg) ~= "table" then return cfg end
	local map = { name = "Name", title = "Title", callback = "Callback", currentValue = "CurrentValue",
		value = "Value", range = "Range", options = "Options", flag = "Flag", icon = "Icon",
		subtitle = "SubTitle", description = "Description", content = "Content", duration = "Duration",
		placeholder = "Placeholder", default = "Default", min = "Min", max = "Max", step = "Step",
		suffix = "Suffix", text = "Text", state = "CurrentValue", colour = "Color", color = "Color" }
	for k, v in pairs(map) do
		if cfg[k] ~= nil and cfg[v] == nil then cfg[v] = cfg[k] end
	end
	return cfg
end

local facadeGroup
facadeGroup = function(group)
	local w = { _hako = group }
	local m = {}
	local function reg(flag, obj)
		syncCurrent(obj)
		registerFlag(flag, obj)
		if flag then Hako.Options[flag] = obj end
		return obj
	end
	function m:CreateToggle(cfg, flagArg)
		local flag = cfg.Flag or flagArg or cfg.Name or cfg.Title
		local t = group:Toggle(cfg.Name or cfg.Title or flag, {
			Flag = flag, Default = cfg.CurrentValue ~= nil and cfg.CurrentValue or (cfg.Default ~= nil and cfg.Default or cfg.Value),
			Callback = cfg.Callback,
		})
		return reg(flag, wrapElement(t, "toggle"))
	end
	m.AddToggle = function(self, a, b)
		if type(a) == "string" and type(b) == "table" then
			b.Title = b.Title or b.Text or a
			local t = group:Toggle(b.Title, { Flag = a, Default = b.Default, Callback = b.Callback })
			Hako.Options[a] = reg(a, wrapElement(t, "toggle"))
			return Hako.Options[a]
		end
		return m.CreateToggle(self, a, b)
	end
	m.Toggle = m.CreateToggle
	function m:CreateSlider(cfg, flagArg)
		local flag = cfg.Flag or flagArg or cfg.Name or cfg.Title
		local min = cfg.Range and cfg.Range[1] or cfg.Min or cfg.Minimum or (cfg.Value and cfg.Value.Min)
		local max = cfg.Range and cfg.Range[2] or cfg.Max or cfg.Maximum or (cfg.Value and cfg.Value.Max)
		local default = cfg.CurrentValue
		if default == nil then default = cfg.Default end
		if default == nil and type(cfg.Value) == "table" then default = cfg.Value.Default end
		local s = group:Slider(cfg.Name or cfg.Title or flag, {
			Flag = flag, Min = min, Max = max, Default = default,
			Step = cfg.Increment or cfg.Step or (cfg.Rounding and 10 ^ -cfg.Rounding or nil),
			Suffix = cfg.Suffix or cfg.ValueName, Prefix = cfg.Prefix, Callback = cfg.Callback,
		})
		return reg(flag, wrapElement(s, "slider"))
	end
	m.AddSlider = function(self, a, b)
		if type(a) == "string" and type(b) == "table" then
			b.Title = b.Title or a
			return m.CreateSlider(self, b, a)
		end
		return m.CreateSlider(self, a, b)
	end
	m.Slider = m.CreateSlider
	function m:CreateDropdown(cfg, flagArg)
		local flag = cfg.Flag or flagArg or cfg.Name or cfg.Title
		local multi = cfg.MultipleOptions or cfg.Multi
		local default = cfg.CurrentOption or cfg.Default or cfg.Value
		if type(default) == "table" and not multi then default = default[1] end
		if type(default) == "number" and cfg.Options then default = cfg.Options[default] end
		local d = group:Dropdown(cfg.Name or cfg.Title or flag, {
			Flag = flag, Values = cfg.Options or cfg.Values, Default = default, Multi = multi,
			Searchable = cfg.SearchBarEnabled, AllowNull = cfg.AllowNone or cfg.AllowNull,
			Callback = cfg.Callback and function(v)
				if cfg.CurrentOption ~= nil or cfg.MultipleOptions ~= nil then
					cfg.Callback(multi and v or { v })
				else
					cfg.Callback(v)
				end
			end or nil,
		})
		wrapElement(d, "dropdown")
		d.CurrentOption = multi and d.Value or { d.Value }
		d:OnChanged(function(v) d.CurrentOption = multi and v or { v } end)
		function d:Set(v, silent)
			if type(v) == "table" and not multi then v = v[1] end
			d:SetValue(v, silent)
		end
		function d:Refresh(values) d:SetValues(values) end
		function d:Select(v) d:Set(v) end
		return reg(flag, d)
	end
	m.AddDropdown = function(self, a, b)
		if type(a) == "string" and type(b) == "table" then
			b.Title = b.Title or a
			return m.CreateDropdown(self, b, a)
		end
		return m.CreateDropdown(self, a, b)
	end
	m.Dropdown = m.CreateDropdown
	function m:CreateInput(cfg, flagArg)
		local flag = cfg.Flag or flagArg or cfg.Name or cfg.Title
		local i = group:Input(cfg.Name or cfg.Title or flag, {
			Flag = flag, Default = cfg.CurrentValue or cfg.Default or cfg.Value,
			Placeholder = cfg.PlaceholderText or cfg.Placeholder,
			Numeric = cfg.Numeric, Finished = cfg.Finished, Callback = cfg.Callback,
		})
		return reg(flag, wrapElement(i, "input"))
	end
	m.AddInput = function(self, a, b)
		if type(a) == "string" and type(b) == "table" then
			b.Title = b.Title or a
			return m.CreateInput(self, b, a)
		end
		return m.CreateInput(self, a, b)
	end
	m.Input = m.CreateInput
	m.AddTextbox = m.CreateInput
	function m:CreateButton(cfg)
		if type(cfg) == "string" then cfg = { Name = cfg } end
		local btn = group:Button(cfg.Name or cfg.Title or "Button", { Callback = cfg.Callback or cfg.Func })
		function btn:Set(name) if btn.SetText then btn:SetText(name) end end
		return btn
	end
	m.AddButton = function(self, a, b)
		if type(a) == "table" and a.Text then a.Name = a.Text end
		if type(a) == "string" then return m.CreateButton(self, { Name = a, Callback = b }) end
		return m.CreateButton(self, a)
	end
	m.Button = m.CreateButton
	function m:CreateColorPicker(cfg, flagArg)
		local flag = cfg.Flag or flagArg or cfg.Name or cfg.Title
		local c = group:Color(cfg.Name or cfg.Title or flag, {
			Flag = flag, Default = cfg.Color or cfg.Default, Transparency = cfg.Transparency,
			Callback = cfg.Callback and function(v) cfg.Callback(v, c and c.Transparency) end or nil,
		})
		wrapElement(c, "color")
		function c:Set(v, silent) c:SetValue(v, silent) end
		return reg(flag, c)
	end
	m.AddColorpicker = m.CreateColorPicker
	m.AddColorPicker = function(self, a, b)
		if type(a) == "string" and type(b) == "table" then
			b.Title = b.Title or a
			return m.CreateColorPicker(self, b, a)
		end
		return m.CreateColorPicker(self, a, b)
	end
	m.Colorpicker = m.CreateColorPicker
	function m:CreateKeybind(cfg, flagArg)
		local flag = cfg.Flag or flagArg or cfg.Name or cfg.Title
		local default = cfg.CurrentKeybind or cfg.Default or cfg.Value
		if typeof(default) == "EnumItem" then default = default.Name end
		local k = group:Keybind(cfg.Name or cfg.Title or flag, {
			Flag = flag, Default = default,
			Mode = cfg.HoldToInteract and "Hold" or cfg.Mode or (cfg.Hold and "Hold" or "Toggle"),
			Callback = cfg.Callback,
		})
		wrapElement(k, "key")
		k.CurrentKeybind = k.Value
		k:OnChanged(function() k.CurrentKeybind = k.Value end)
		return reg(flag, k)
	end
	m.AddBind = m.CreateKeybind
	m.AddKeybind = function(self, a, b)
		if type(a) == "string" and type(b) == "table" then
			b.Title = b.Title or a
			return m.CreateKeybind(self, b, a)
		end
		return m.CreateKeybind(self, a, b)
	end
	m.Keybind = m.CreateKeybind
	function m:CreateParagraph(cfg)
		local p = group:Paragraph(cfg.Title or "", cfg.Content or cfg.Desc or cfg.Body or "")
		function p:Set(v)
			if type(v) == "table" and p.SetText then p:SetText(v.Content or v.Desc or "") end
		end
		function p:SetDesc(v) if p.SetText then p:SetText(v) end end
		return p
	end
	m.AddParagraph = function(self, a, b)
		if type(a) == "table" then return m.CreateParagraph(self, a) end
		return m.CreateParagraph(self, { Title = a, Content = b })
	end
	m.Paragraph = m.CreateParagraph
	function m:CreateLabel(a, _icon, _color, _ignore)
		local text = type(a) == "table" and (a.Text or a.Title) or a
		local l = group:Label(text or "")
		function l:Set(v) if l.SetText then l:SetText(type(v) == "table" and (v.Text or "") or v) end end
		return l
	end
	m.AddLabel = m.CreateLabel
	m.Label = m.CreateLabel
	function m:CreateDivider()
		local d = group:Divider()
		function d:Set(_) end
		return d
	end
	m.Divider = m.CreateDivider
	function m:Code(cfg)
		return group:Code(cfg.Code or cfg.Title or "")
	end
	function m:Header(cfg)
		return group:Label(cfg.Name or cfg.Title or "")
	end
	function m:NewLabel(text) return m.CreateLabel(self, text) end
	function m:NewButton(text, _info, fn) return m.CreateButton(self, { Name = text, Callback = fn }) end
	function m:NewToggle(text, _info, fn)
		return m.CreateToggle(self, { Name = text, Callback = fn })
	end
	function m:NewSlider(text, _info, max, min, fn)
		return m.CreateSlider(self, { Name = text, Min = min, Max = max, Callback = fn })
	end
	function m:NewTextBox(text, _info, fn)
		return m.CreateInput(self, { Name = text, Callback = fn })
	end
	function m:NewKeybind(text, _info, key, fn)
		return m.CreateKeybind(self, { Name = text, Default = key, Callback = fn })
	end
	function m:NewDropdown(text, _info, options, fn)
		local d = m.CreateDropdown(self, { Name = text, Options = options, Callback = function(v) if fn then fn(type(v) == "table" and v[1] or v) end end })
		return d
	end
	function m:NewColorPicker(text, _info, default, fn)
		return m.CreateColorPicker(self, { Name = text, Default = default, Callback = fn })
	end
	function m:UpdateLabel(text) return m.CreateLabel(self, text) end
	function m:addToggle(text, default, fn)
		if type(text) == "table" then return m.CreateToggle(self, text) end
		return m.CreateToggle(self, { Name = text, CurrentValue = default, Callback = fn })
	end
	function m:addButton(text, fn)
		if type(text) == "table" then return m.CreateButton(self, text) end
		return m.CreateButton(self, { Name = text, Callback = fn })
	end
	function m:addSlider(text, min, max, default, fn)
		if type(text) == "table" then return m.CreateSlider(self, text) end
		return m.CreateSlider(self, { Name = text, Min = min, Max = max, CurrentValue = default, Callback = fn })
	end
	function m:addDropdown(text, options, fn)
		if type(text) == "table" then return m.CreateDropdown(self, text) end
		return m.CreateDropdown(self, { Name = text, Options = options, Callback = function(v) if fn then fn(type(v) == "table" and v[1] or v) end end })
	end
	function m:addColorPicker(text, default, fn)
		if type(text) == "table" then return m.CreateColorPicker(self, text) end
		return m.CreateColorPicker(self, { Name = text, Default = default, Callback = fn })
	end
	function m:addKeybind(text, key, fn)
		if type(text) == "table" then return m.CreateKeybind(self, text) end
		return m.CreateKeybind(self, { Name = text, Default = key, Callback = fn })
	end
	function m:addTextbox(text, default, fn)
		if type(text) == "table" then return m.CreateInput(self, text) end
		return m.CreateInput(self, { Name = text, CurrentValue = default, Callback = fn })
	end
	function m:addLabel(text) return m.CreateLabel(self, text) end
	m.addSection = function(self, name) return self end
	m.Seperator = m.CreateDivider
	m.TextField = function(self, cfg)
		return m.CreateInput(self, { Name = cfg.Title or cfg.Name, Callback = cfg.Callback })
	end
	m.ChipSet = function(self, cfg)
		return m.CreateDropdown(self, { Name = cfg.Title, Options = cfg.Options, Callback = cfg.Callback })
	end
	m.new_toggle = function(self, cfg) return m.CreateToggle(self, cfg) end
	m.new_button = function(self, cfg) return m.CreateButton(self, cfg) end
	m.new_slider = function(self, cfg) return m.CreateSlider(self, cfg) end
	m.new_dropdown = function(self, cfg) return m.CreateDropdown(self, cfg) end
	m.new_textbox = function(self, cfg) return m.CreateInput(self, cfg) end
	m.new_colorpicker = function(self, cfg) return m.CreateColorPicker(self, cfg) end
	m.new_keybind = function(self, cfg) return m.CreateKeybind(self, cfg) end
	m.new_label = function(self, cfg)
		if type(cfg) == "table" then return m.CreateLabel(self, cfg.text or cfg.Text or "") end
		return m.CreateLabel(self, cfg)
	end
	m.DataTable = function(self, cfg)
		return m.CreateParagraph(self, { Title = cfg.Title or "", Content = "" })
	end
	for k, fn in pairs(m) do
		if type(fn) == "function" then
			m[k] = function(self, a, ...)
				return fn(self, normKeys(a), ...)
			end
		end
	end
	return setmetatable(w, {
		__index = function(_, k)
			if m[k] then return m[k] end
			local v = group[k]
			if type(v) == "function" then return function(_, ...) return v(group, ...) end end
			return v
		end,
	})
end

local function facadeTab(tab)
	local current = nil
	local sideToggle = false
	local function groupFor(name)
		sideToggle = not sideToggle
		current = facadeGroup(tab:Group(name or "", sideToggle and "left" or "right"))
		return current
	end
	local w = { _hako = tab }
	local m = {}
	function m:CreateSection(name)
		if type(name) == "table" then name = name.Title or name.Name end
		return groupFor(name)
	end
	m.AddSection = function(self, a)
		local name = type(a) == "table" and a.Name or a
		return groupFor(name)
	end
	m.Section = function(self, a)
		local side = type(a) == "table" and a.Side or nil
		local g = tab:Group("", (side and side:lower() == "right") and "right" or "left")
		current = facadeGroup(g)
		return current
	end
	m.NewSection = function(self, name) return groupFor(name) end
	function m:Select() if tab.Show then tab:Show() end end
	m.addSection = function(self, name) return groupFor(name) end
	m.Sector = function(self, name, _side) return groupFor(name) end
	m.Channel = function(self, name) return groupFor(name) end
	m.new_group = function(self, name, right)
		return facadeGroup(tab:Group(name, right and "right" or "left"))
	end
	function m:InsertConfigSection(_side)
		local g = tab:Group("Configuration", "right", { Icon = "save" })
		local nameBox = g:Input("Config name", { Flag = "__cfg_name", Placeholder = "name" })
		local dd
		local function refresh(selectName)
			dd:SetValues(Hako:ListConfigs())
			if selectName then dd:Set(selectName) end
		end
		g:Button("Create config", function()
			local name = trimName(nameBox.Value)
			if not name or name == "" then Hako:Notify("enter a config name") return end
			if badConfigName(name) then Hako:Notify("invalid config name: " .. name) return end
			if table.find(Hako:ListConfigs(), name) then Hako:Notify("config already exists: " .. name) return end
			if Hako:Save(name) then
				refresh(name)
				Hako:Notify("created " .. name)
			else
				Hako:Notify("create failed: " .. name)
			end
		end)
		dd = g:Dropdown("Config list", { Flag = "__cfg_load", Values = Hako:ListConfigs(), AllowNull = true })
	Hako:_registerConfigUI(dd, nameBox, Hako.Folder)
		g:Button("Load config", function()
			if dd.Value then
				local ok, reason = Hako:Load(dd.Value, true)
				Hako:Notify(ok and ("loaded " .. dd.Value) or ("load failed: " .. dd.Value .. (reason and (" (" .. reason .. ")") or "")))
			end
		end)
		g:Button("Save config", function()
			if dd.Value then if Hako:Save(dd.Value) then Hako:Notify("saved " .. dd.Value) else Hako:Notify("save failed: " .. dd.Value) end end
		end)
		g:Button("Delete config", { Double = true, Callback = function()
			local name = dd.Value
			if name and Hako:DeleteConfig(name) then
				refresh()
				Hako:Notify("deleted " .. name)
			elseif name then
				refresh()
				Hako:Notify("delete failed: " .. name)
			end
		end })
		g:Button("Set as autoload", function()
			local name = dd.Value
			if not name then return end
			local ok = false
			if writefile then
				if makefolder and not (isfolder and isfolder(Hako.Folder)) then pcall(makefolder, Hako.Folder) end
				ok = pcall(writefile, Hako.Folder .. "/autoload.txt", name)
			end
			Hako:Notify(ok and ("autoload: " .. name) or ("autoload failed: " .. name))
		end)
		g:Button("Refresh list", function() refresh() end)
	end
	local groupMethods = {}
	for _, name in ipairs({
		"CreateToggle", "AddToggle", "Toggle", "CreateSlider", "AddSlider", "Slider",
		"CreateDropdown", "AddDropdown", "Dropdown", "CreateInput", "AddInput", "Input",
		"AddTextbox", "CreateButton", "AddButton", "Button", "CreateColorPicker",
		"AddColorpicker", "AddColorPicker", "Colorpicker", "CreateKeybind", "AddBind",
		"AddKeybind", "Keybind", "CreateParagraph", "AddParagraph", "Paragraph",
		"CreateLabel", "AddLabel", "Label", "CreateDivider", "Divider", "Code", "Header",
		"NewLabel", "NewButton", "NewToggle", "NewSlider", "NewTextBox", "NewKeybind",
		"NewDropdown", "NewColorPicker",
		"addToggle", "addButton", "addSlider", "addDropdown", "addColorPicker",
		"addKeybind", "addTextbox", "addLabel", "new_toggle", "new_button",
		"new_slider", "new_dropdown", "new_textbox", "new_colorpicker",
		"new_keybind", "new_label", "TextField", "ChipSet", "Seperator",
	}) do groupMethods[name] = true end
	for k, fn in pairs(m) do
		if type(fn) == "function" then
			m[k] = function(self, a, ...)
				return fn(self, normKeys(a), ...)
			end
		end
	end
	return setmetatable(w, {
		__index = function(_, k)
			if m[k] then return m[k] end
			if current and current[k] then
				local v = current[k]
				if type(v) == "function" then return function(_, ...) return v(current, ...) end end
				return v
			end
			if groupMethods[k] then
				return function(_, ...)
					if not current then groupFor("") end
					return current[k](current, ...)
				end
			end
			local v = tab[k]
			if type(v) == "function" then return function(_, ...) return v(tab, ...) end end
			return v
		end,
	})
end

local function facadeWindow(win, cfg)
	cfg = cfg or {}
	local w = { _hako = win, Tabs = {} }
	local tabList = {}
	local function addTab(name, icon)
		local t = facadeTab(win:Tab(name or "Tab", icon))
		table.insert(tabList, t)
		w.Tabs[name] = t
		return t
	end
	function w:AddTab(a, icon)
		if type(a) == "table" then return addTab(a.Title or a.Name, a.Icon) end
		return addTab(a, icon)
	end
	function w:CreateTab(a, icon)
		if type(a) == "table" then return addTab(a.Name or a.Title, a.Icon) end
		return addTab(a, icon)
	end
	function w:MakeTab(a)
		return addTab(a.Name, a.Icon)
	end
	function w:NewTab(name) return addTab(name) end
	function w:Tab(a)
		if type(a) == "table" then return addTab(a.Title or a.Name, a.Icon) end
		return addTab(a)
	end
	function w:Section(a)
		local name = type(a) == "table" and a.Title or a
		local t = addTab(name, type(a) == "table" and a.Icon or nil)
		local sec = { _tab = t }
		function sec:Tab(b)
			if type(b) == "table" then return addTab(b.Title or b.Name, b.Icon) end
			return addTab(b)
		end
		return sec
	end
	function w:TabGroup()
		local tg = {}
		function tg:Tab(a)
			if type(a) == "table" then return addTab(a.Name or a.Title, a.Image or a.Icon) end
			return addTab(a)
		end
		return tg
	end
	function w:addPage(name, icon) return addTab(name, icon) end
	function w:SelectPage(page)
		if page and page._hako and page._hako.Show then page._hako:Show() end
	end
	function w:Category(name) return addTab(name) end
	function w:Server(name, icon)
		local t = addTab(name, icon)
		return t
	end
	function w:New(a)
		if type(a) == "table" then return addTab(a.Title or a.Name, a.Icon) end
		return addTab(a)
	end
	function w:toggle() win:Toggle() end
	function w:new_tab(name, icon) return addTab(name, icon) end
	function w:Popup(cfg)
		cfg = normKeys(cfg or {})
		Hako:Dialog({ Title = cfg.Title or cfg.Name, Text = cfg.Content or cfg.Description,
			Buttons = { { Text = "OK" } } })
	end
	function w:Notify(cfg)
		cfg = normKeys(cfg or {})
		Hako:Notify({ Title = cfg.Title, Text = cfg.Content or cfg.Description, Time = cfg.Duration })
	end
	function w:SelectTab(i)
		local t = tabList[i]
		if t and t._hako.Show then t._hako:Show() end
	end
	function w:Toggle() win:Toggle() end
	function w:Destroy() Hako:Unload() end
	function w:Unload() Hako:Unload() end
	function w:Notify(a)
		if type(a) == "table" then
			Hako:Notify({ Title = a.Title, Text = a.Description or a.Content, Time = a.Lifetime or a.Duration })
		end
	end
	function w:Dialog(a)
		local buttons = {}
		for _, b in ipairs(a.Buttons or {}) do
			table.insert(buttons, { Text = b.Title or b.Name or "OK", Callback = b.Callback })
		end
		Hako:Dialog({ Title = a.Title, Text = a.Content or a.Description, Buttons = buttons })
	end
	function w:SetDPIScale(pct) Hako:SetDPIScale(pct) end
	function w:SetToggleKey(key)
		if typeof(key) == "EnumItem" then win.key = key end
	end
	function w:OnOpen(_) end
	function w:OnClose(_) end
	function w:OnDestroy(fn) Hako:OnUnload(fn) end
	function w:onUnloaded(fn) Hako:OnUnload(fn) end
	function w:CreateTopbarButton(_, _, _, _) end
	function w:EditOpenButton(_) end
	function w:ToggleTransparency(_) end
	function w:GlobalSetting(_) end
	w.ConfigManager = {
		CreateConfig = function(_, name)
			local c = { Name = name }
			function c:Register(_, _) end
			function c:Save() return Hako:Save(name) end
			function c:Load() return Hako:Load(name, true) end
			function c:Delete() return Hako:DeleteConfig(name) end
			return c
		end,
		AllConfigs = function() return Hako:ListConfigs() end,
		DeleteConfig = function(_, name) return Hako:DeleteConfig(name) end,
	}
	return w
end

local origCreateWindow = Hako.CreateWindow
function Hako:CreateWindow(cfg)
	cfg = cfg or {}
	if cfg.Name ~= nil or cfg.Author ~= nil or cfg.SubTitle ~= nil or cfg.Acrylic ~= nil
		or cfg.LoadingTitle ~= nil or cfg.Folder ~= nil then
		local win = Hako:Window({
			Title = cfg.Name or cfg.Title, Footer = cfg.Author or cfg.SubTitle or cfg.LoadingSubtitle,
			Size = cfg.Size, Folder = cfg.Folder or (cfg.ConfigurationSaving and cfg.ConfigurationSaving.FolderName),
			ToggleKey = typeof(cfg.MinimizeKey) == "EnumItem" and cfg.MinimizeKey
				or typeof(cfg.ToggleKey) == "EnumItem" and cfg.ToggleKey or nil,
			Cursor = true,
		})
		if cfg.Theme then Hako:SetTheme(cfg.Theme) end
		return facadeWindow(win, cfg)
	end
	local w = origCreateWindow(Hako, cfg)
	local fw = facadeWindow(w._hako, cfg)
	for k, v in pairs(fw) do if w[k] == nil then w[k] = v end end
	return w
end

function Hako:MakeWindow(cfg)
	cfg = cfg or {}
	local win = Hako:Window({ Title = cfg.Name, Folder = cfg.ConfigFolder, Cursor = true })
	return facadeWindow(win, cfg)
end

function Hako.CreateLib(a, b)
	local title = type(a) == "table" and "Window" or a
	local win = Hako:Window({ Title = title, Cursor = true })
	return facadeWindow(win, {})
end

local origWindow = Hako.Window
function Hako:Window(cfg)
	cfg = cfg or {}
	if cfg.Subtitle ~= nil or cfg.AcrylicBlur ~= nil or cfg.ShowUserInfo ~= nil then
		local win = origWindow(Hako, {
			Title = cfg.Title, Footer = cfg.Subtitle, Size = cfg.Size,
			ToggleKey = typeof(cfg.Keybind) == "EnumItem" and cfg.Keybind or nil, Cursor = true,
		})
		return facadeWindow(win, cfg)
	end
	return origWindow(Hako, cfg)
end

function Hako:MakeNotification(cfg)
	Hako:Notify({ Title = cfg.Name, Text = cfg.Content, Time = cfg.Time })
end
function Hako:Init() end
function Hako:Destroy() Hako:Unload() end
function Hako:ToggleUI()
	local win = Hako._wins[#Hako._wins]
	if win then win:Toggle() end
end
local configLoad = Hako.Load
function Hako:LoadConfiguration()
	configLoad(Hako, "default", true)
end
function Hako:LoadAutoloadConfig()
	configLoad(Hako, "default", true)
end
function Hako:LoadAutoLoadConfig()
	configLoad(Hako, "default", true)
end
function Hako:SetFolder(folder) Hako.Folder = folder end
function Hako:SetTheme(name)
	local map = { Dark = "Hako", Light = "Mono", Rose = "Sakura", Default = "Hako" }
	Hako:LoadTheme(map[name] or name)
end
function Hako:GetCurrentTheme() return "Hako" end
function Hako:GetThemes() return Hako.Themes end
function Hako:AddTheme(_) end
function Hako:OnThemeChange(_) end
function Hako:ToggleAcrylic(_) end
function Hako:ToggleTransparency(_) end
function Hako:GetTransparency() return Hako.WindowTransparency end
Hako.TransparencyValue = 0
function Hako:Popup(cfg)
	local buttons = {}
	for _, b in ipairs(cfg.Buttons or {}) do
		table.insert(buttons, { Text = b.Title or "OK", Callback = b.Callback })
	end
	Hako:Dialog({ Title = cfg.Title, Text = cfg.Content, Buttons = buttons })
end

local drWindow
table.insert(unloadCleanups, function() drWindow = nil end)
function Hako:Load(title, _theme)
	local name = trimName(title)
	if #Hako._wins > 0 and name and isfile and isfile(cfgPath(name)) then
		return configLoad(Hako, name, _theme)
	end
	if _theme == true then return configLoad(Hako, title, true) end
	if #Hako._wins > 0 and drWindow == nil and name == "default" then
		return configLoad(Hako, name)
	end
	local win = Hako:Window({ Title = title, Cursor = true })
	drWindow = facadeWindow(win, {})
	return drWindow
end
function Hako.newTab(name, icon)
	if not drWindow then Hako:Load("Window") end
	local t = drWindow:AddTab(name, icon)
	local dt = {}
	function dt.newLabel(text) return t:CreateLabel(text) end
	function dt.newButton(text, _desc, fn) return t:CreateButton({ Name = text, Callback = fn }) end
	function dt.newToggle(text, _desc, default, fn)
		return t:CreateToggle({ Name = text, CurrentValue = default, Callback = fn })
	end
	function dt.newDropdown(text, _desc, options, fn)
		return t:CreateDropdown({ Name = text, Options = options, Callback = function(v) if fn then fn(type(v) == "table" and v[1] or v) end end })
	end
	function dt.newInput(text, _desc, fn)
		return t:CreateInput({ Name = text, Callback = fn })
	end
	return dt
end

function Hako.new(title)
	local win = Hako:Window({ Title = type(title) == "table" and (title.Title or title.Name) or title, Cursor = true })
	return facadeWindow(win, {})
end
function Hako:New(cfg)
	cfg = cfg or {}
	local win = Hako:Window({ Title = cfg.Name or cfg.Title, Folder = cfg.FolderToSave, Cursor = true })
	return facadeWindow(win, cfg)
end
function Hako:Create(cfg)
	cfg = cfg or {}
	local win = Hako:Window({ Title = cfg.Title or cfg.Name, Cursor = true })
	return facadeWindow(win, cfg)
end
function Hako:Notification(a, b, _c)
	if type(a) == "table" then
		Hako:Notify({ Title = a.Title or a.Name, Text = a.Content or a.Description, Time = a.Duration or a.Time })
	else
		Hako:Notify({ Title = a, Text = b })
	end
end

local prevLoad = Hako.Load
function Hako:Load(a, b)
	if type(a) == "table" then
		local win = Hako:Window({ Title = a.Title or a.Name, Size = a.SizeX and UDim2.fromOffset(a.SizeX, a.SizeY or 460) or nil, Cursor = true })
		return facadeWindow(win, a)
	end
	return prevLoad(Hako, a, b)
end

local prevWindow = Hako.Window
function Hako:Window(cfg)
	if type(cfg) == "string" then
		local win = origWindow(Hako, { Title = cfg, Cursor = true })
		return facadeWindow(win, {})
	end
	cfg = cfg or {}
	if cfg.Keybind ~= nil or cfg.name ~= nil or cfg.configuration ~= nil or cfg.ToggleKey ~= nil then
		local win = origWindow(Hako, {
			Title = cfg.Title or cfg.Name or cfg.name,
			Footer = cfg.Subtitle or cfg.subtitle or cfg.Author,
			Size = cfg.Size,
			ToggleKey = typeof(cfg.Keybind) == "EnumItem" and cfg.Keybind
				or typeof(cfg.ToggleKey) == "EnumItem" and cfg.ToggleKey or nil,
			Cursor = true,
		})
		return facadeWindow(win, cfg)
	end
	return prevWindow(Hako, cfg)
end

local prevCreateWindow = Hako.CreateWindow
function Hako:CreateWindow(cfg)
	cfg = cfg or {}
	if cfg.name ~= nil or cfg.configuration ~= nil or cfg.sidebarLayout ~= nil then
		local win = origWindow(Hako, {
			Title = cfg.name or cfg.Name or cfg.Title,
			Footer = cfg.subtitle or cfg.SubTitle,
			Cursor = true,
		})
		return facadeWindow(win, cfg)
	end
	return prevCreateWindow(Hako, cfg)
end

function Hako:new_window(name, _pos, size)
	local win = Hako:Window({ Title = name, Size = size and UDim2.fromOffset(size.X, size.Y) or nil, Cursor = true })
	return facadeWindow(win, {})
end
function Hako:apply_settings(_tab) end
function Hako:CreateSettingsPage(_win) end

function Hako:Changelog(cfg)
	cfg = cfg or {}
	local folder = Hako.Folder or "Hako"
	local version = tostring(cfg.Version or "1")
	local path = folder .. "/changelog-" .. version .. ".txt"
	if readfile and isfile and isfile(path) then
		local ok, data = pcall(readfile, path)
		if ok and data and data:match("^%s*true") then return false end
	end
	Hako:Dialog({
		Title = cfg.Title or ("Update " .. version),
		Text = cfg.Text or cfg.Content or cfg.Description or "",
		Buttons = { { Text = cfg.Button or "OK", Callback = function()
			if writefile then
				pcall(function()
					if makefolder and not isfolder(folder) then makefolder(folder) end
					writefile(path, "true")
				end)
			end
			if cfg.Callback then cfg.Callback() end
		end } },
	})
	return true
end
Hako.ShowChangelog = Hako.Changelog
Hako.UpdateLog = Hako.Changelog

function Hako:KeySystem(cfg)
	cfg = cfg or {}
	local win = Hako._wins[#Hako._wins]
	if not win then return nil end
	local tab = win:Tab(cfg.Title or "Key System", "key")
	local g = tab:Group(cfg.Title or "Key System", "left", { Icon = "key" })
	if cfg.Text then g:Paragraph(cfg.Title or "Key System", cfg.Text) end
	local input = g:Input("Key", { Flag = "__key_input", Placeholder = "enter key" })
	if cfg.Link then
		g:Button("Get key", function()
			if setclipboard then setclipboard(cfg.Link) end
			Hako:Notify({ Title = "Key", Text = "link copied", Time = 3 })
		end)
	end
	local obj = { Tab = tab, Verified = false }
	g:Button("Verify", function()
		local received = input.Value or ""
		local ok = false
		if cfg.Check then
			ok = cfg.Check(received) and true or false
		elseif cfg.Keys then
			for _, k in ipairs(cfg.Keys) do if received == k then ok = true end end
		elseif cfg.Key then
			ok = received == cfg.Key
		end
		obj.Verified = ok
		Hako:Notify({ Title = "Key", Text = ok and "verified" or "invalid key", Time = 3 })
		if cfg.Callback then cfg.Callback(ok, received) end
	end)
	return obj
end

function Hako:LoadAutoloadConfig()
	if not readfile or not isfile then return false end
	local path = (Hako.Folder or "Hako") .. "/autoload.txt"
	if not isfile(path) then return false end
	local ok, raw = pcall(readfile, path)
	if not ok or type(raw) ~= "string" then return false end
	local name = trimName(raw)
	if not name or name == "" then return false end
	if not isfile(cfgPath(name)) then return false end
	local loaded, reason = Hako:Load(name, true)
	if not loaded then Hako:Notify("autoload failed: " .. name .. (reason and (" (" .. reason .. ")") or "")) end
	return loaded == true
end

return Hako
