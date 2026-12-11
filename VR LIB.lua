--!nonstrict
--========================================================--
--  VRLIB — самостоятельная UI-библиотека (3D-панель в workspace)
--
--  API как у Kavo Ultimate, но своя графика и свои функции.
--
--    local UI  = loadstring(game:HttpGet("https://raw.githubusercontent.com/delivery-2347/3D-LibUI/refs/heads/main/VR%20LIB"))()
--    local Hub = UI.CreateLib("My Hub", "DarkTheme")
--    local Tab = Hub:NewTab("Main")
--    local Sec = Tab:NewSection("Player")
--    Sec:NewToggle("Speed", "tip", function(on) end)
--
--  • Все Part'ы меню лежат в Folder workspace["<имя хаба>"]
--  • Вкладка "Settings" создаётся автоматически (всегда последняя):
--      Only grab UI / UI fluidity / Grab UI bind /
--      Click button / Theme / Close hub
--  • Hub:handleset("текст") — свой текст на панели переноса (nil = по умолчанию)
--  • Hub:ToggleUI() остаётся в API, но кнопки в Settings для него нет
--    Свои настройки: Hub.SettingsTab:NewSection("...")
--  • При закрытии (X, Close hub, Hub:Destroy(), атрибут Destroy):
--      1) все включённые Toggle получают callback(false)
--      2) все соединения/потоки/инстансы, привязанные к хабу, останавливаются
--      3) папка с частями меню удаляется
--
--  Помощники для «процессов», которые остановятся при закрытии:
--      Hub:Connect(signal, fn)   -- соединение, отключится само
--      Hub:Spawn(fn, ...)        -- поток, будет отменён
--      Hub:Delay(sec, fn, ...)   -- отложенный вызов, будет отменён
--      Hub:Track(x)              -- Connection / Instance / thread / function
--      Hub:OnClose(fn)           -- вызвать fn при закрытии
--      Hub.Alive                 -- false после закрытия (для while-циклов)
--========================================================--

local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local PPS = 100

local UI = {}
UI.Version = "1.0.0"

local Themes = {
	DarkTheme = {
		SchemeColor = Color3.fromRGB(86, 156, 255),
		Background = Color3.fromRGB(24, 24, 28),
		Header = Color3.fromRGB(34, 34, 40),
		TextColor = Color3.fromRGB(235, 235, 235),
		ElementColor = Color3.fromRGB(46, 46, 54),
	},
	LightTheme = {
		SchemeColor = Color3.fromRGB(50, 120, 255),
		Background = Color3.fromRGB(236, 236, 240),
		Header = Color3.fromRGB(220, 220, 228),
		TextColor = Color3.fromRGB(30, 30, 34),
		ElementColor = Color3.fromRGB(248, 248, 252),
	},
	GrapeTheme = {
		SchemeColor = Color3.fromRGB(170, 90, 255),
		Background = Color3.fromRGB(28, 20, 38),
		Header = Color3.fromRGB(40, 28, 54),
		TextColor = Color3.fromRGB(240, 230, 250),
		ElementColor = Color3.fromRGB(56, 40, 76),
	},
	BloodTheme = {
		SchemeColor = Color3.fromRGB(230, 50, 60),
		Background = Color3.fromRGB(26, 16, 16),
		Header = Color3.fromRGB(40, 22, 22),
		TextColor = Color3.fromRGB(245, 230, 230),
		ElementColor = Color3.fromRGB(58, 32, 32),
	},
	Ocean = {
		SchemeColor = Color3.fromRGB(30, 190, 210),
		Background = Color3.fromRGB(14, 28, 38),
		Header = Color3.fromRGB(20, 42, 56),
		TextColor = Color3.fromRGB(225, 245, 250),
		ElementColor = Color3.fromRGB(28, 58, 76),
	},
	Midnight = {
		SchemeColor = Color3.fromRGB(120, 120, 255),
		Background = Color3.fromRGB(10, 10, 20),
		Header = Color3.fromRGB(16, 16, 32),
		TextColor = Color3.fromRGB(225, 225, 245),
		ElementColor = Color3.fromRGB(26, 26, 48),
	},
	Sentinel = {
		SchemeColor = Color3.fromRGB(80, 220, 120),
		Background = Color3.fromRGB(18, 24, 20),
		Header = Color3.fromRGB(26, 36, 30),
		TextColor = Color3.fromRGB(230, 245, 235),
		ElementColor = Color3.fromRGB(36, 50, 42),
	},
	Synapse = {
		SchemeColor = Color3.fromRGB(255, 150, 40),
		Background = Color3.fromRGB(22, 22, 22),
		Header = Color3.fromRGB(32, 32, 32),
		TextColor = Color3.fromRGB(240, 240, 240),
		ElementColor = Color3.fromRGB(44, 44, 44),
	},
}
local ThemeNames = { "DarkTheme", "LightTheme", "GrapeTheme", "BloodTheme", "Ocean", "Midnight", "Sentinel", "Synapse" }
UI.Themes = Themes

local function resolveTheme(theme)
	local out = {}
	for k, v in pairs(Themes.DarkTheme) do
		out[k] = v
	end
	if type(theme) == "string" then
		local src = Themes[theme] or Themes[theme .. "Theme"]
		if src then
			for k, v in pairs(src) do
				out[k] = v
			end
		end
	elseif type(theme) == "table" then
		for k, v in pairs(theme) do
			if out[k] ~= nil and typeof(v) == "Color3" then
				out[k] = v
			end
		end
	end
	return out
end

local function new(class, props, parent)
	local inst = Instance.new(class)
	if inst:IsA("GuiBase2d") then
		pcall(function()
			inst.AutoLocize = false
		end)
	end
	for k, v in pairs(props) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function textObj(class, props, parent)
	local p = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in pairs(props) do
		p[k] = v
	end
	return new(class, p, parent)
end

local function corner(parent, r)
	return new("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local function pad(parent, l, t, r, b)
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, l),
		PaddingTop = UDim.new(0, t),
		PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, b),
	}, parent)
end

local function list(parent, gap)
	return new("UIListLayout", {
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, parent)
end

local function lighten(c, a)
	return c:Lerp(Color3.new(1, 1, 1), a)
end

local function safe(fn, ...)
	if type(fn) == "function" then
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[VRLIB] " .. tostring(err))
		end
	end
end

local function toKey(k)
	if typeof(k) == "EnumItem" and k.EnumType == Enum.KeyCode then
		return k
	end
	if type(k) == "string" then
		for _, candidate in ipairs({ k, k:upper() }) do
			local ok, v = pcall(function()
				return Enum.KeyCode[candidate]
			end)
			if ok and v then
				return v
			end
		end
	end
	return Enum.KeyCode.Unknown
end

local function keyName(k)
	return (k == Enum.KeyCode.Unknown) and "None" or k.Name
end

local function shown(gui)
	local o = gui
	while o and o:IsA("GuiObject") do
		if not o.Visible then
			return false
		end
		o = o.Parent
	end
	return true
end

local function cleanup(obj)
	local t = typeof(obj)
	if t == "RBXScriptConnection" then
		obj:Disconnect()
	elseif t == "Instance" then
		obj:Destroy()
	elseif t == "function" then
		obj()
	elseif t == "thread" then
		if obj ~= coroutine.running() then
			pcall(task.cancel, obj)
		end
	elseif t == "table" and type(obj.Destroy) == "function" then
		obj:Destroy()
	end
end

local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab
local Section = {}
Section.__index = Section

function Window:_themed(fn)
	fn()
	table.insert(self._themeHooks, fn)
end

function Window:_applyTheme()
	for _, fn in ipairs(self._themeHooks) do
		safe(fn)
	end
end

function Window:_untrack(obj)
	for i, v in ipairs(self._janitor) do
		if v == obj then
			table.remove(self._janitor, i)
			return
		end
	end
end

function Window:Track(obj)
	if obj == nil then
		return obj
	end
	if not self.Alive then
		pcall(cleanup, obj)
		return obj
	end
	table.insert(self._janitor, obj)
	return obj
end

function Window:OnClose(fn)
	return self:Track(fn)
end

function Window:Connect(signal, fn)
	return self:Track(signal:Connect(fn))
end

function Window:Spawn(fn, ...)
	if not self.Alive then
		return nil
	end
	local th = task.spawn(fn, ...)
	if coroutine.status(th) ~= "dead" then
		table.insert(self._janitor, th)
	end
	return th
end

function Window:Delay(sec, fn, ...)
	if not self.Alive then
		return nil
	end
	local args = table.pack(...)
	local th
	th = task.delay(sec, function()
		self:_untrack(th)
		fn(table.unpack(args, 1, args.n))
	end)
	table.insert(self._janitor, th)
	return th
end

function Window:_click(gui, def)
	def.gui = gui
	def.hovered = false
	def.tick = 0
	table.insert(self._clickables, def)
	self:Connect(gui.MouseEnter, function()
		def.hovered = true
		self._tick = self._tick + 1
		def.tick = self._tick
		if def.hover then
			safe(def.hover, true)
		end
		if def.tip and def.tip ~= "" then
			self._tip.Text = def.tip
		end
	end)
	self:Connect(gui.MouseLeave, function()
		def.hovered = false
		if def.hover then
			safe(def.hover, false)
		end
		if def.tip and self._tip.Text == def.tip then
			self._tip.Text = ""
		end
	end)
	return def
end

function Window:_unclick(def)
	for i, v in ipairs(self._clickables) do
		if v == def then
			table.remove(self._clickables, i)
			return
		end
	end
end

function Window:_pointer()
	local cam = workspace.CurrentCamera
	if not cam or not self.Visible or not self._menu then
		return nil
	end
	local m = UIS:GetMouseLocation()
	local ray = cam:ViewportPointToRay(m.X, m.Y)

	local cf = self._menu.CFrame
	local s = self._menu.Size
	local n = cf.ZVector
	local denom = ray.Direction:Dot(n)
	if denom >= -1e-6 then
		return nil
	end
	local planePoint = cf.Position + n * (s.Z / 2)
	local t = (planePoint - ray.Origin):Dot(n) / denom
	if t < 0 then
		return nil
	end
	local hitPos = ray.Origin + ray.Direction * t
	local lp = cf:PointToObjectSpace(hitPos)
	if math.abs(lp.X) > s.X / 2 or math.abs(lp.Y) > s.Y / 2 then
		return nil
	end
	return Vector2.new((lp.X + s.X / 2) * PPS, (s.Y / 2 - lp.Y) * PPS)
end

function Window:_dragUpdate()
	local d = self._drag
	if not d then
		return
	end
	local p = self:_pointer()
	if not p then
		return
	end
	local track = d.track
	local w = math.max(track.AbsoluteSize.X, 1)
	d.fn(math.clamp((p.X - track.AbsolutePosition.X) / w, 0, 1))
end

function Window:_onPress()
	if not self.Visible then
		return
	end
	local best
	for _, c in ipairs(self._clickables) do
		if c.hovered then
			if shown(c.gui) then
				if not best or c.tick > best.tick then
					best = c
				end
			else
				c.hovered = false
			end
		end
	end
	if best then
		self._active = best
		if best.press then
			safe(best.press)
		end
	end
end

function Window:_onRelease()
	local a = self._active
	self._active = nil
	self._drag = nil
	if a then
		if a.up then
			safe(a.up)
		end
		if a.hovered and a.release then
			safe(a.release)
		end
	end
end

function Window:_onKey(input)
	local waiting = self._waiting
	if waiting then
		self._waiting = nil
		local code = input.KeyCode
		if code == Enum.KeyCode.Escape then
			waiting:_render()
		elseif self.ForbiddenKeys[code.Name] then
			waiting:_render()
			self:Notify("Keybind", code.Name .. " is reserved", 2)
		else
			waiting:SetKey(code)
		end
		return
	end
	if UIS:GetFocusedTextBox() then
		return
	end
	for _, kb in ipairs(self._keybinds) do
		if kb.Key ~= Enum.KeyCode.Unknown and kb.Key == input.KeyCode then
			safe(kb.callback)
		end
	end
end

function Window:_refreshHandle()
	if self._handleCustom then
		self._handleText.Text = self._handleCustom
		return
	end
	local c = self.Config
	self._handleText.Text = "------" .. (c.OnlyGrab and "grab" or keyName(c.GrabBind)) .. "------"
end

function Window:handleset(txt)
	self._handleCustom = (txt ~= nil) and tostring(txt) or nil
	if self.Alive then
		self:_refreshHandle()
	end
end

function Window:NewTab(name)
	return self:_newTab(name, false)
end

function Window:ChangeColor(key, color)
	if self.Theme[key] == nil or typeof(color) ~= "Color3" then
		warn("[VRLIB] ChangeColor: unknown key or not a Color3: " .. tostring(key))
		return
	end
	self.Theme[key] = color
	self:_applyTheme()
end

function Window:SetTheme(name)
	local src = Themes[name]
	if not src then
		return
	end
	for k, v in pairs(src) do
		self.Theme[k] = v
	end
	self:_applyTheme()
end

function Window:ToggleUI(force)
	if not self.Alive then
		return
	end
	if force == nil then
		self.Visible = not self.Visible
	else
		self.Visible = force and true or false
	end
	local v = self.Visible
	self._gui.Enabled = v
	self._handleGui.Enabled = v
	self._menu.Transparency = v and 0.6 or 1
	self._handle.Transparency = v and 0.6 or 1
	for _, box in ipairs(self._boxes) do
		box.Visible = v
	end
	if not v then
		self._active = nil
		self._drag = nil
		local w = self._waiting
		self._waiting = nil
		if w then
			w:_render()
		end
	end
end

function Window:Notify(title, message, duration)
	if not self.Alive then
		return
	end
	duration = tonumber(duration) or 4
	local T = self.Theme
	local card = new("Frame", {
		Size = UDim2.new(0, 280, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = T.ElementColor,
		BorderSizePixel = 0,
		ZIndex = 20,
		LayoutOrder = self._notifyOrder,
	}, self._notifyHolder)
	self._notifyOrder = self._notifyOrder + 1
	corner(card, 8)
	pad(card, 12, 8, 10, 8)
	list(card, 2)
	new("UIStroke", { Color = T.SchemeColor, Thickness = 1.5 }, card)
	textObj("TextLabel", {
		Size = UDim2.new(1, 0, 0, 20),
		Text = tostring(title or ""),
		Font = Enum.Font.GothamBold,
		TextColor3 = T.SchemeColor,
		ZIndex = 21,
		LayoutOrder = 1,
	}, card)
	textObj("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = tostring(message or ""),
		TextWrapped = true,
		TextSize = 14,
		TextColor3 = T.TextColor,
		ZIndex = 21,
		LayoutOrder = 2,
	}, card)
	self:Delay(duration, function()
		if card.Parent then
			card:Destroy()
		end
	end)
end

function Window:Destroy()
	if not self.Alive then
		return
	end
	self.Alive = false

	for i = #self._toggles, 1, -1 do
		local t = self._toggles[i]
		if t.value then
			pcall(t.Set, t, false)
		end
	end

	local jan = self._janitor
	self._janitor = {}
	for i = #jan, 1, -1 do
		pcall(cleanup, jan[i])
	end

	if self.Folder then
		self.Folder:Destroy()
	end
	if UI.Active == self then
		UI.Active = nil
	end
end

function Window:_newTab(name, isSettings)
	local tab = setmetatable({ Window = self, Name = tostring(name), isSettings = isSettings, _order = 1 }, Tab)

	local btn = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = isSettings and 9999 or (#self.Tabs + 1),
	}, self._tabList)
	corner(btn, 6)
	local lbl = textObj("TextLabel", {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.new(0, 10, 0, 0),
		Text = tab.Name,
		Font = Enum.Font.GothamMedium,
	}, btn)

	local page = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollingEnabled = false,
		Visible = false,
	}, self._content)
	pad(page, 8, 8, 12, 8)
	list(page, 8)

	tab.Button = btn
	tab.Page = page

	local def = {}
	local function style()
		local T = self.Theme
		local sel = (self._selected == tab)
		local base = sel and T.SchemeColor or T.ElementColor
		btn.BackgroundColor3 = (def.hovered and not sel) and lighten(base, 0.1) or base
		lbl.TextColor3 = sel and Color3.new(1, 1, 1) or T.TextColor
		page.ScrollBarImageColor3 = T.SchemeColor
	end
	tab._style = style
	def.hover = function()
		style()
	end
	def.press = function()
		tab:_select()
	end
	self:_click(btn, def)
	self:_themed(style)

	table.insert(self.Tabs, tab)
	if not self._selected or (self._selected.isSettings and not isSettings) then
		tab:_select()
	end
	return tab
end

function Tab:_select()
	local win = self.Window
	win._selected = self
	for _, t in ipairs(win.Tabs) do
		t.Page.Visible = (t == self)
		t._style()
	end
end

function Tab:NewSection(name, hidden)
	local win = self.Window
	local frame = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
		LayoutOrder = self._order,
	}, self.Page)
	self._order = self._order + 1
	corner(frame, 8)
	pad(frame, 8, 8, 8, 8)
	list(frame, 6)

	local title
	if not hidden then
		title = textObj("TextLabel", {
			Size = UDim2.new(1, 0, 0, 22),
			Text = tostring(name),
			Font = Enum.Font.GothamBold,
			LayoutOrder = 0,
		}, frame)
	end
	win:_themed(function()
		frame.BackgroundColor3 = win.Theme.Header
		if title then
			title.TextColor3 = win.Theme.SchemeColor
		end
	end)

	return setmetatable({ Window = win, Tab = self, Frame = frame, _order = 1 }, Section)
end

function Section:_next()
	local n = self._order
	self._order = n + 1
	return n
end

function Section:_row(h)
	local win = self.Window
	local row = new("TextButton", {
		Size = UDim2.new(1, 0, 0, h or 34),
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = self:_next(),
	}, self.Frame)
	corner(row, 6)
	win:_themed(function()
		row.BackgroundColor3 = win.Theme.ElementColor
	end)
	return row
end

function Section:_bind(row, tip, def)
	local win = self.Window
	def.tip = tip
	local userHover = def.hover
	def.hover = function(h)
		local T = win.Theme
		row.BackgroundColor3 = h and lighten(T.ElementColor, 0.1) or T.ElementColor
		if userHover then
			userHover(h)
		end
	end
	return win:_click(row, def)
end

local function rowLabel(row, text, rightGap)
	return textObj("TextLabel", {
		Size = UDim2.new(1, -(rightGap or 20), 1, 0),
		Position = UDim2.new(0, 10, 0, 0),
		Text = tostring(text),
		Font = Enum.Font.GothamMedium,
	}, row)
end

local function normTipCb(tip, callback)
	if type(tip) == "function" then
		return "", tip
	end
	return tip or "", callback
end

function Section:NewButton(name, tip, callback)
	local win = self.Window
	tip, callback = normTipCb(tip, callback)
	local row = self:_row(34)
	local lbl = rowLabel(row, name)
	win:_themed(function()
		lbl.TextColor3 = win.Theme.TextColor
	end)

	local def = {}
	def.press = function()
		row.BackgroundColor3 = win.Theme.SchemeColor
		safe(callback)
	end
	def.up = function()
		local T = win.Theme
		row.BackgroundColor3 = def.hovered and lighten(T.ElementColor, 0.1) or T.ElementColor
	end
	self:_bind(row, tip, def)

	local obj = {}
	function obj:UpdateButton(text)
		lbl.Text = tostring(text)
	end
	return obj
end

function Section:NewToggle(name, tip, callback)
	local win = self.Window
	tip, callback = normTipCb(tip, callback)
	local row = self:_row(34)
	local lbl = rowLabel(row, name, 70)
	local pill = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 40, 0, 20),
		BorderSizePixel = 0,
	}, row)
	corner(pill, 10)
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.new(0, 16, 0, 16),
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, pill)
	corner(knob, 8)

	local obj = { value = false }
	local function render()
		local T = win.Theme
		lbl.TextColor3 = T.TextColor
		pill.BackgroundColor3 = obj.value and T.SchemeColor or T.Background
		knob.Position = obj.value and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
	end
	win:_themed(render)

	function obj:Set(value, silent)
		value = value and true or false
		if self.value == value then
			return
		end
		self.value = value
		render()
		if not silent then
			safe(callback, value)
		end
	end
	function obj:GetValue()
		return self.value
	end
	function obj:SetName(text)
		lbl.Text = tostring(text)
	end

	self:_bind(row, tip, {
		press = function()
			obj:Set(not obj.value)
		end,
	})
	table.insert(win._toggles, obj)
	return obj
end

function Section:NewSlider(name, tip, max, min, callback, step)
	local win = self.Window
	max = tonumber(max) or 100
	min = tonumber(min) or 0
	if min > max then
		min, max = max, min
	end
	step = tonumber(step) or 1
	if step <= 0 then
		step = 1
	end

	local row = self:_row(48)
	local lbl = textObj("TextLabel", {
		Size = UDim2.new(1, -100, 0, 20),
		Position = UDim2.new(0, 10, 0, 5),
		Text = tostring(name),
		Font = Enum.Font.GothamMedium,
	}, row)
	local val = textObj("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.new(0, 80, 0, 20),
		Position = UDim2.new(1, -10, 0, 5),
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.GothamBold,
	}, row)
	local track = new("Frame", {
		Position = UDim2.new(0, 10, 0, 33),
		Size = UDim2.new(1, -20, 0, 8),
		BorderSizePixel = 0,
	}, row)
	corner(track, 4)
	local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0 }, track)
	corner(fill, 4)

	local obj = { value = min }
	local function render()
		local T = win.Theme
		local a = (max > min) and (obj.value - min) / (max - min) or 0
		fill.Size = UDim2.new(a, 0, 1, 0)
		val.Text = tostring(obj.value)
		lbl.TextColor3 = T.TextColor
		val.TextColor3 = T.SchemeColor
		track.BackgroundColor3 = T.Background
		fill.BackgroundColor3 = T.SchemeColor
	end
	win:_themed(render)

	local function snap(x)
		local v = math.floor((x - min) / step + 0.5) * step + min
		v = math.clamp(v, min, max)
		return tonumber(string.format("%.6g", v))
	end

	function obj:SetValue(v, silent)
		v = snap(tonumber(v) or min)
		if v == self.value then
			return
		end
		self.value = v
		render()
		if not silent then
			safe(callback, v)
		end
	end
	function obj:GetValue()
		return self.value
	end

	self:_bind(row, tip, {
		press = function()
			win._drag = {
				track = track,
				fn = function(a)
					obj:SetValue(min + a * (max - min))
				end,
			}
			win:_dragUpdate()
		end,
	})
	return obj
end

function Section:NewTextBox(name, tip, callback)
	local win = self.Window
	tip, callback = normTipCb(tip, callback)
	local row = self:_row(34)
	local lbl = rowLabel(row, name, 20)
	lbl.Size = UDim2.new(0.5, -10, 1, 0)
	local box = textObj("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.new(0.5, -12, 0, 26),
		BackgroundTransparency = 0,
		Text = "",
		PlaceholderText = "...",
		ClearTextOnFocus = false,
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
	corner(box, 5)
	pad(box, 8, 0, 8, 0)
	win:_themed(function()
		local T = win.Theme
		lbl.TextColor3 = T.TextColor
		box.BackgroundColor3 = T.Background
		box.TextColor3 = T.TextColor
		box.PlaceholderColor3 = T.TextColor:Lerp(T.Background, 0.55)
	end)

	local ignore = nil
	win:Connect(box:GetPropertyChangedSignal("Text"), function()
		if ignore ~= nil and box.Text == ignore then
			ignore = nil
			return
		end
		ignore = nil
		safe(callback, box.Text)
	end)

	local focus = function()
		box:CaptureFocus()
	end
	self:_bind(row, tip, { press = focus })
	win:_click(box, { tip = tip, press = focus })

	local obj = {}
	function obj:SetText(text, fire)
		text = tostring(text)
		if not fire and box.Text ~= text then
			ignore = text
		end
		box.Text = text
	end
	function obj:GetText()
		return box.Text
	end
	function obj:SetName(text)
		lbl.Text = tostring(text)
	end
	return obj
end

function Section:NewKeybind(name, tip, keyCode, callback)
	local win = self.Window
	local row = self:_row(34)
	local lbl = rowLabel(row, name, 150)
	local keyLbl = textObj("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.new(0, 130, 0, 24),
		BackgroundTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
	}, row)
	corner(keyLbl, 5)

	local obj = { Key = toKey(keyCode), callback = callback }
	function obj:_render()
		keyLbl.Text = (win._waiting == self) and "..." or keyName(self.Key)
	end
	function obj:SetKey(k, silent)
		self.Key = toKey(k)
		self:_render()
		if not silent and self.OnChanged then
			safe(self.OnChanged, self.Key)
		end
	end
	function obj:GetKey()
		return self.Key
	end
	win:_themed(function()
		local T = win.Theme
		lbl.TextColor3 = T.TextColor
		keyLbl.BackgroundColor3 = T.Background
		keyLbl.TextColor3 = T.SchemeColor
	end)

	self:_bind(row, tip, {
		press = function()
			local prev = win._waiting
			win._waiting = obj
			if prev and prev ~= obj then
				prev:_render()
			end
			obj:_render()
		end,
	})
	table.insert(win._keybinds, obj)
	obj:_render()
	return obj
end

function Section:NewDropdown(name, tip, items, callback)
	local win = self.Window
	local holder = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = self:_next(),
	}, self.Frame)
	list(holder, 4)

	local head = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = 1,
	}, holder)
	corner(head, 6)
	local lbl = rowLabel(head, name, 44)
	local arrow = textObj("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.new(0, 24, 1, 0),
		Position = UDim2.new(1, -8, 0, 0),
		Text = "v",
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBold,
	}, head)

	local options = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		LayoutOrder = 2,
	}, holder)
	list(options, 3)
	pad(options, 12, 0, 0, 0)

	local obj = { Items = {}, Selected = nil, Open = false }
	local baseName = tostring(name)
	local entries = {}

	local function restyle()
		local T = win.Theme
		head.BackgroundColor3 = T.ElementColor
		lbl.TextColor3 = T.TextColor
		arrow.TextColor3 = T.SchemeColor
		for _, e in ipairs(entries) do
			e.btn.BackgroundColor3 = T.Background
			e.t.TextColor3 = T.TextColor
		end
	end
	win:_themed(restyle)

	local function setOpen(v)
		obj.Open = v
		options.Visible = v
		arrow.Text = v and "^" or "v"
	end

	local function pick(item, silent)
		obj.Selected = item
		lbl.Text = baseName .. ": " .. tostring(item)
		if not silent then
			setOpen(false)
			safe(callback, item)
		end
	end

	function obj:Refresh(newItems)
		for _, e in ipairs(entries) do
			win:_unclick(e.def)
			e.btn:Destroy()
		end
		entries = {}
		self.Items = newItems or {}
		for i, item in ipairs(self.Items) do
			local btn = new("TextButton", {
				Size = UDim2.new(1, 0, 0, 28),
				Text = "",
				AutoButtonColor = false,
				BorderSizePixel = 0,
				LayoutOrder = i,
			}, options)
			corner(btn, 5)
			local t = textObj("TextLabel", {
				Size = UDim2.new(1, -16, 1, 0),
				Position = UDim2.new(0, 8, 0, 0),
				Text = tostring(item),
				TextSize = 15,
			}, btn)
			local e = { btn = btn, t = t }
			e.def = win:_click(btn, {
				hover = function(h)
					local T = win.Theme
					btn.BackgroundColor3 = h and lighten(T.Background, 0.1) or T.Background
				end,
				press = function()
					pick(item)
				end,
			})
			table.insert(entries, e)
		end
		restyle()
	end

	function obj:SetValue(item, silent)
		pick(item, silent)
	end
	function obj:GetValue()
		return self.Selected
	end

	self:_bind(head, tip, {
		press = function()
			setOpen(not obj.Open)
		end,
	})
	obj:Refresh(items)
	return obj
end

function Section:NewColorPicker(name, tip, color, callback)
	local win = self.Window
	local holder = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = self:_next(),
	}, self.Frame)
	list(holder, 4)

	local head = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = 1,
	}, holder)
	corner(head, 6)
	local lbl = rowLabel(head, name, 70)
	local swatch = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 40, 0, 20),
		BorderSizePixel = 0,
	}, head)
	corner(swatch, 5)

	local panel = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
		Visible = false,
		LayoutOrder = 2,
	}, holder)
	corner(panel, 6)
	pad(panel, 10, 10, 10, 10)
	list(panel, 8)

	win:_themed(function()
		local T = win.Theme
		head.BackgroundColor3 = T.ElementColor
		lbl.TextColor3 = T.TextColor
		panel.BackgroundColor3 = T.Background
	end)

	if typeof(color) ~= "Color3" then
		color = Color3.new(1, 1, 1)
	end
	local h, s, v = color:ToHSV()
	local obj = {}
	local bars = {}

	local function render()
		swatch.BackgroundColor3 = Color3.fromHSV(h, s, v)
		bars[2].grad.Color = ColorSequence.new(Color3.fromHSV(h, 0, v), Color3.fromHSV(h, 1, v))
		bars[3].grad.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(h, s, 1))
		bars[1].mark.Position = UDim2.new(h, 0, 0.5, 0)
		bars[2].mark.Position = UDim2.new(s, 0, 0.5, 0)
		bars[3].mark.Position = UDim2.new(v, 0, 0.5, 0)
	end
	local function commit()
		render()
		safe(callback, Color3.fromHSV(h, s, v))
	end

	local function mkBar(order, apply)
		local bar = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 20),
			Text = "",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(1, 1, 1),
			LayoutOrder = order,
		}, panel)
		corner(bar, 5)
		local grad = new("UIGradient", {}, bar)
		local mark = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, 6, 1, 6),
			Position = UDim2.new(0, 0, 0.5, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 1,
			BorderColor3 = Color3.new(0, 0, 0),
			ZIndex = 2,
		}, bar)
		win:_click(bar, {
			tip = tip,
			press = function()
				win._drag = { track = bar, fn = apply }
				win:_dragUpdate()
			end,
		})
		return { bar = bar, grad = grad, mark = mark }
	end

	bars[1] = mkBar(1, function(a)
		h = a
		commit()
	end)
	bars[2] = mkBar(2, function(a)
		s = a
		commit()
	end)
	bars[3] = mkBar(3, function(a)
		v = a
		commit()
	end)
	local rainbow = {}
	for i = 0, 6 do
		table.insert(rainbow, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
	end
	bars[1].grad.Color = ColorSequence.new(rainbow)

	function obj:SetColor(c, silent)
		if typeof(c) ~= "Color3" then
			return
		end
		h, s, v = c:ToHSV()
		render()
		if not silent then
			safe(callback, Color3.fromHSV(h, s, v))
		end
	end
	function obj:GetColor()
		return Color3.fromHSV(h, s, v)
	end

	self:_bind(head, tip, {
		press = function()
			panel.Visible = not panel.Visible
		end,
	})
	render()
	return obj
end

function Section:NewLabel(text)
	local win = self.Window
	local lbl = textObj("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = tostring(text),
		TextWrapped = true,
		TextSize = 15,
		LayoutOrder = self:_next(),
	}, self.Frame)
	win:_themed(function()
		lbl.TextColor3 = win.Theme.TextColor
	end)
	local obj = {}
	function obj:UpdateLabel(newText)
		lbl.Text = tostring(newText)
	end
	return obj
end

function UI.CreateLib(name, theme, opts)
	name = tostring(name or "Hub")
	opts = type(opts) == "table" and opts or {}
	local W = tonumber(opts.Width) or 800
	local H = tonumber(opts.Height) or 500
	local HEAD, FOOT, SIDEBAR = 40, 28, 150

	local old = workspace:FindFirstChild(name)
	if old and old:IsA("Folder") and old:GetAttribute("VRLIB") then
		old:SetAttribute("Destroy", true)
		task.wait(0.1)
		if old.Parent then
			old:Destroy()
		end
	end

	local self = setmetatable({}, Window)
	self.Name = name
	self.Alive = true
	self.Visible = true
	self.Theme = resolveTheme(theme)
	self.Tabs = {}
	self.Config = {
		Fluidity = 13,
		GrabBind = Enum.KeyCode.J,
		OnlyGrab = false,
		Follow = false,
		ClickType = Enum.UserInputType.MouseButton2,
	}
	self.ForbiddenKeys = { E = true }
	self._janitor = {}
	self._themeHooks = {}
	self._toggles = {}
	self._keybinds = {}
	self._clickables = {}
	self._tick = 0
	self._notifyOrder = 1

	local folder = Instance.new("Folder")
	folder.Name = name
	folder:SetAttribute("VRLIB", true)
	folder.Parent = workspace
	self.Folder = folder

	self:Connect(folder:GetAttributeChangedSignal("Destroy"), function()
		if folder:GetAttribute("Destroy") then
			self:Destroy()
		end
	end)

	local HANDLE_OFFSET = CFrame.new(0, -0.5, -5) * CFrame.Angles(math.rad(-25), 0, 0)
	local MENU_OFFSET = CFrame.new(0, H / PPS / 2 + 0.5, 1) * CFrame.Angles(math.rad(40), 0, 0)

	local menu = new("Part", {
		Name = "menu okno",
		Size = Vector3.new(W / PPS, H / PPS, 0.1),
		Color = Color3.new(0, 0, 0),
		Transparency = 0.6,
		Material = Enum.Material.SmoothPlastic,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CastShadow = false,
	}, folder)

	local handle = new("Part", {
		Name = "menu perenos",
		Size = Vector3.new(2, 0.5, 0.1),
		Color = Color3.new(0, 0, 0),
		Transparency = 0.6,
		Material = Enum.Material.SmoothPlastic,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CastShadow = false,
	}, folder)

	local cam = workspace.CurrentCamera
	handle.CFrame = (cam and cam.CFrame or CFrame.new()) * HANDLE_OFFSET
	menu.CFrame = handle.CFrame * MENU_OFFSET

	self._menu = menu
	self._handle = handle

	local gui = new("SurfaceGui", {
		Name = "gui",
		Face = Enum.NormalId.Back,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = PPS,
		LightInfluence = 0,
		AlwaysOnTop = true,
		Active = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, menu)
	self._gui = gui

	local handleGui = new("SurfaceGui", {
		Name = "gui",
		Face = Enum.NormalId.Back,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = PPS,
		LightInfluence = 0,
        AlwaysOnTop = true,
	}, handle)
	self._handleGui = handleGui

	local handleText = textObj("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 0.2,
		TextScaled = true,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
	}, handleGui)
	self._handleText = handleText

	self._boxes = {}
	local function addOutline(target, boxName)
		local box = new("SelectionBox", {
			Name = "obvid " .. boxName,
			Adornee = target,
			LineThickness = 0.03,
			SurfaceTransparency = 1,
		}, target)
		table.insert(self._boxes, box)
		self:_themed(function()
			box.Color3 = self.Theme.SchemeColor
		end)
	end
	addOutline(handle, "menu_perenos")
	addOutline(menu, "menu")

	self:_themed(function()
		handleText.BackgroundColor3 = self.Theme.Background
		handleText.TextColor3 = self.Theme.TextColor
	end)

	local main = new("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BorderSizePixel = 0,
		BackgroundTransparency = 0.08,
		ClipsDescendants = true,
	}, gui)
	self:_themed(function()
		main.BackgroundColor3 = self.Theme.Background
	end)

	local header = new("Frame", { Size = UDim2.new(1, 0, 0, HEAD), BorderSizePixel = 0 }, main)
	local title = textObj("TextLabel", {
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(1, -70, 1, 0),
		Text = name,
		Font = Enum.Font.GothamBold,
		TextSize = 20,
	}, header)
	local closeBtn = new("TextButton", {
		Size = UDim2.new(0, HEAD, 0, HEAD),
		Position = UDim2.new(1, -HEAD, 0, 0),
		Text = "X",
		Font = Enum.Font.GothamBold,
		TextSize = 20,
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, header)
	self:_themed(function()
		header.BackgroundColor3 = self.Theme.Header
		title.TextColor3 = self.Theme.SchemeColor
		closeBtn.BackgroundColor3 = self.Theme.Header
		closeBtn.TextColor3 = self.Theme.TextColor
	end)
	self:_click(closeBtn, {
		tip = "Close hub",
		hover = function(h)
			closeBtn.BackgroundColor3 = h and Color3.fromRGB(200, 60, 60) or self.Theme.Header
		end,
		release = function()
			self:Destroy()
		end,
	})

	local sidebar = new("Frame", {
		Position = UDim2.new(0, 0, 0, HEAD),
		Size = UDim2.new(0, SIDEBAR, 1, -HEAD - FOOT),
		BorderSizePixel = 0,
	}, main)
	self:_themed(function()
		sidebar.BackgroundColor3 = self.Theme.Header
	end)
	local tabList = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingEnabled = false,
	}, sidebar)
	pad(tabList, 8, 8, 8, 8)
	list(tabList, 4)
	self._tabList = tabList

	local content = new("Frame", {
		Position = UDim2.new(0, SIDEBAR, 0, HEAD),
		Size = UDim2.new(1, -SIDEBAR, 1, -HEAD - FOOT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, main)
	self._content = content

	local footer = new("Frame", {
		Position = UDim2.new(0, 0, 1, -FOOT),
		Size = UDim2.new(1, 0, 0, FOOT),
		BorderSizePixel = 0,
	}, main)
	local tipLabel = textObj("TextLabel", {
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(1, -28, 1, 0),
		Text = "",
		TextSize = 14,
	}, footer)
	self._tip = tipLabel
	self:_themed(function()
		footer.BackgroundColor3 = self.Theme.Header
		tipLabel.TextColor3 = self.Theme.TextColor:Lerp(self.Theme.Header, 0.35)
	end)

	local notifyHolder = new("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -FOOT - 10),
		Size = UDim2.new(0, 280, 0, 300),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 10,
	}, main)
	new("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}, notifyHolder)
	self._notifyHolder = notifyHolder

	self:Connect(UIS.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			self:_onKey(input)
		elseif input.UserInputType == self.Config.ClickType then
			self:_onPress()
		end
	end)
	self:Connect(UIS.InputEnded, function(input)
		if input.UserInputType == self.Config.ClickType then
			self:_onRelease()
		end
	end)
	self:Connect(UIS.InputChanged, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseWheel or not self.Visible then
			return
		end
		local p = self:_pointer()
		if not p then
			return
		end
		local frame = (p.X < SIDEBAR) and tabList or (self._selected and self._selected.Page)
		if not frame then
			return
		end
		local maxY = math.max(0, frame.AbsoluteCanvasSize.Y - frame.AbsoluteWindowSize.Y)
		frame.CanvasPosition = Vector2.new(0, math.clamp(frame.CanvasPosition.Y - input.Position.Z * 60, 0, maxY))
	end)

	self:Connect(RunService.RenderStepped, function(dt)
		if not self.Alive then
			return
		end
		local c = workspace.CurrentCamera
		if self.Config.Follow and c and handle.Anchored then
			local target = c.CFrame * HANDLE_OFFSET
			local alpha = 1 - math.exp(-self.Config.Fluidity * dt)
			handle.CFrame = handle.CFrame:Lerp(target, alpha)
		end
		menu.CFrame = handle.CFrame * MENU_OFFSET
		self:_dragUpdate()
	end)

	do
		local grabConns = {}

		local function updateState(grab)
			local close = grab and (grab.Position - handle.Position).Magnitude <= 1
			handle.CanCollide = close == true
			handle.Anchored = close ~= true
		end

		local function disconnectAll()
			for _, c in ipairs(grabConns) do
				c:Disconnect()
			end
			grabConns = {}
		end

		local function listenGrabParts(grabParts)
			disconnectAll()
			if not grabParts then
				updateState(nil)
				return
			end
			table.insert(grabConns, grabParts.ChildAdded:Connect(function(c)
				if c.Name == "GrabPart" then
					updateState(c)
				end
			end))
			table.insert(grabConns, grabParts.ChildRemoved:Connect(function(c)
				if c.Name == "GrabPart" then
					updateState(nil)
				end
			end))
			updateState(grabParts:FindFirstChild("GrabPart"))
		end

		self:Connect(workspace.ChildAdded, function(child)
			if child.Name == "GrabParts" then
				listenGrabParts(child)
			end
		end)
		self:Connect(workspace.ChildRemoved, function(child)
			if child.Name == "GrabParts" then
				listenGrabParts(nil)
			end
		end)
		self:Track(disconnectAll)
		listenGrabParts(workspace:FindFirstChild("GrabParts"))
	end

	local st = self:_newTab("Settings", true)
	self.SettingsTab = st

	local menuSec = st:NewSection("Menu")
	menuSec:NewToggle("Only grab UI", "Panel moves only when grabbed, no camera following", function(v)
		self.Config.OnlyGrab = v
		if v then
			self.Config.Follow = false
		end
		self:_refreshHandle()
	end)

	local fluid = menuSec:NewSlider("UI fluidity", "How fast the panel follows the camera", 40, 1, function(v)
		self.Config.Fluidity = v
	end)
	fluid:SetValue(self.Config.Fluidity, true)

	local grabKey = menuSec:NewKeybind("Grab UI bind", "Toggles panel following the camera", Enum.KeyCode.J, function()
		if self.Config.OnlyGrab then
			return
		end
		self.Config.Follow = not self.Config.Follow
	end)
	grabKey.OnChanged = function(k)
		self.Config.GrabBind = k
		self:_refreshHandle()
	end

	local clickDD = menuSec:NewDropdown("Click button", "Mouse button that presses UI elements", {
		"Right mouse button",
		"Left mouse button",
	}, function(item)
		self.Config.ClickType = (item == "Left mouse button") and Enum.UserInputType.MouseButton1
			or Enum.UserInputType.MouseButton2
	end)
	clickDD:SetValue("Right mouse button", true)

	menuSec:NewDropdown("Theme", "Change the color theme", ThemeNames, function(item)
		self:SetTheme(item)
	end)

	local hubSec = st:NewSection("Hub")
	hubSec:NewLabel("Hub: " .. name)
	hubSec:NewButton("Close hub", "Turns everything off and removes the menu", function()
		self:Destroy()
	end)

	self:_refreshHandle()

	UI.Active = self
	return self
end

for _, method in ipairs({
	"NewTab", "Notify", "ToggleUI", "Destroy", "ChangeColor", "SetTheme", "handleset",
	"Connect", "Spawn", "Delay", "Track", "OnClose",
}) do
	UI[method] = function(self, ...)
		local win = (type(self) == "table" and getmetatable(self) == Window) and self or UI.Active
		if win then
			return win[method](win, ...)
		end
	end
end

return UI
