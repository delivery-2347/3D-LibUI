--========================================================--
--  Example.lua — ВСЁ, что умеет 3D-LibUI, в одном файле
--
--  Вкладки:
--    Elements  — все 8 элементов + все их методы
--    Processes — Spawn / Connect / Delay / Track / OnClose / Alive
--    Window    — Notify, handleset, ToggleUI, темы, ChangeColor,
--                Config, ForbiddenKeys, Destroy, UI:...
--    Settings  — стандартная вкладка + своя секция
--
--  Клик по элементам: навёл мышь + ПКМ (по умолчанию).
--========================================================--

local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/delivery-2347/3D-LibUI/refs/heads/main/VR%20LIB.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer

print("3D-LibUI version:", UI.Version)

local function rgb(c)
	return string.format("%d, %d, %d", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

--========================================================--
--  WINDOW
--========================================================--
-- Вариант 1: готовая тема
--   local Window = UI.CreateLib("Example Hub", "DarkTheme")
-- Вариант 2: своя тема со всеми ключами
--   (если какой-то ключ не указать, он возьмётся из DarkTheme)
--   + третий аргумент: размер окна в пикселях
local Window = UI.CreateLib("Example Hub", {
	SchemeColor  = Color3.fromRGB(255, 90, 160),   -- акцент: вкладка, переключатель, слайдер, заголовки
	Background   = Color3.fromRGB(20, 12, 18),     -- фон окна, дорожка слайдера, поля ввода
	Header       = Color3.fromRGB(32, 20, 29),     -- шапка, левая колонка, подвал, фон секций
	TextColor    = Color3.fromRGB(245, 230, 238),  -- весь текст
	ElementColor = Color3.fromRGB(48, 30, 42),     -- фон строк-элементов
}, { Width = 900, Height = 560 })

-- Папка в workspace называется так же, как хаб: workspace["Example Hub"]
print("Folder:", Window.Folder:GetFullName())

--========================================================--
--  TAB 1: ELEMENTS
--========================================================--
local Elements = Window:NewTab("Elements")

---------------------------------------------------------
-- Label
---------------------------------------------------------
local S = Elements:NewSection("Label")
local label = S:NewLabel("Обычная подпись. Длинный текст переносится на несколько строк автоматически.")
S:NewButton("label:UpdateLabel(...)", "Меняет текст подписи", function()
	label:UpdateLabel("Обновлено: " .. os.date("%X"))
end)

---------------------------------------------------------
-- Button
---------------------------------------------------------
S = Elements:NewSection("Button")
local clicks = 0
local counter
counter = S:NewButton("Clicked: 0", "button:UpdateButton(text) меняет надпись", function()
	clicks = clicks + 1
	counter:UpdateButton("Clicked: " .. clicks)
end)
-- tip (подсказку) можно пропустить: второй аргумент сразу callback
S:NewButton("Кнопка без подсказки", function()
	Window:Notify("Button", "tip можно пропустить", 2)
end)

---------------------------------------------------------
-- Toggle
---------------------------------------------------------
S = Elements:NewSection("Toggle")
local toggle = S:NewToggle("Toggle", "callback(on) получает true / false", function(on)
	Window:Notify("Toggle", "состояние: " .. tostring(on), 1.5)
end)
S:NewButton("toggle:Set(true)", "Включить (вызовет callback)", function()
	toggle:Set(true)
end)
S:NewButton("toggle:Set(false, true)", "Выключить молча (без callback)", function()
	toggle:Set(false, true)
end)
S:NewButton("toggle:GetValue()", "Узнать состояние", function()
	Window:Notify("GetValue", tostring(toggle:GetValue()), 2)
end)
S:NewButton("toggle:SetName(...)", "Переименовать переключатель", function()
	toggle:SetName("Renamed toggle")
end)
S:NewToggle("Toggle без подсказки", function(on)
	print("toggle without tip:", on)
end)

---------------------------------------------------------
-- Slider
---------------------------------------------------------
S = Elements:NewSection("Slider")
-- порядок аргументов: сначала max, потом min
local slider = S:NewSlider("Slider 0..100", "Тяни, держа кнопку клика", 100, 0, function(v)
	print("slider:", v)
end)
-- шаг 0.25 (последний аргумент)
S:NewSlider("Slider 0..5, step 0.25", "Дробный шаг", 5, 0, function(v)
	print("step slider:", v)
end, 0.25)
S:NewButton("slider:SetValue(75)", "Задать значение (вызовет callback)", function()
	slider:SetValue(75)
end)
S:NewButton("slider:SetValue(25, true)", "Задать молча", function()
	slider:SetValue(25, true)
end)
S:NewButton("slider:GetValue()", "Прочитать значение", function()
	Window:Notify("GetValue", tostring(slider:GetValue()), 2)
end)

---------------------------------------------------------
-- TextBox
---------------------------------------------------------
S = Elements:NewSection("TextBox")
local typed = S:NewLabel("typed: ")
-- callback вызывается на КАЖДЫЙ символ, Enter только убирает фокус
local textbox = S:NewTextBox("TextBox", "Печатай: callback идёт после каждой буквы", function(text)
	typed:UpdateLabel("typed: " .. text)
end)
S:NewButton("textbox:SetText('hello')", "Записать БЕЗ вызова callback", function()
	textbox:SetText("hello")
end)
S:NewButton("textbox:SetText('hello!', true)", "Записать И вызвать callback", function()
	textbox:SetText("hello!", true)
end)
S:NewButton("textbox:GetText()", "Прочитать текст", function()
	Window:Notify("GetText", "'" .. textbox:GetText() .. "'", 2)
end)
S:NewButton("textbox:SetName(...)", "Переименовать подпись поля", function()
	textbox:SetName("Renamed box")
end)
S:NewTextBox("TextBox без подсказки", function(text)
	print("textbox without tip:", text)
end)

---------------------------------------------------------
-- Keybind
---------------------------------------------------------
S = Elements:NewSection("Keybind")
local keybind = S:NewKeybind("Keybind (F)", "Нажми на элемент, потом на любую клавишу. Esc отменяет", Enum.KeyCode.F, function()
	Window:Notify("Keybind", "F (или твоя клавиша) нажата", 1.5)
end)
-- вызывается, когда игрок выбрал другую клавишу
keybind.OnChanged = function(key)
	Window:Notify("Keybind", "теперь клавиша: " .. key.Name, 2)
end
-- клавишу можно задать и строкой
S:NewKeybind("Keybind из строки (G)", "keyCode = 'G'", "G", function()
	Window:Notify("Keybind", "G нажата", 1.5)
end)
S:NewButton("keybind:SetKey(Enum.KeyCode.H)", "Сменить клавишу (вызовет OnChanged)", function()
	keybind:SetKey(Enum.KeyCode.H)
end)
S:NewButton("keybind:SetKey('F', true)", "Сменить молча", function()
	keybind:SetKey("F", true)
end)
S:NewButton("keybind:GetKey()", "Узнать клавишу", function()
	Window:Notify("GetKey", keybind:GetKey().Name, 2)
end)
S:NewLabel("Клавиша E запрещена (Window.ForbiddenKeys) — попробуй назначить её.")

---------------------------------------------------------
-- Dropdown
---------------------------------------------------------
S = Elements:NewSection("Dropdown")
local dropdown = S:NewDropdown("Dropdown", "Список раскрывается прямо в странице", { "One", "Two", "Three" }, function(item)
	Window:Notify("Dropdown", "выбрано: " .. tostring(item), 1.5)
end)
S:NewButton("dropdown:Refresh({...})", "Заменить пункты списка", function()
	dropdown:Refresh({ "Alpha", "Beta", "Gamma", "Delta" })
end)
S:NewButton("dropdown:SetValue('Beta', true)", "Выбрать пункт молча", function()
	dropdown:SetValue("Beta", true)
end)
S:NewButton("dropdown:GetValue()", "Что сейчас выбрано", function()
	Window:Notify("GetValue", tostring(dropdown:GetValue()), 2)
end)

---------------------------------------------------------
-- ColorPicker
---------------------------------------------------------
S = Elements:NewSection("ColorPicker")
local colorLabel = S:NewLabel("color: 255, 80, 80")
local picker = S:NewColorPicker("ColorPicker", "Три полоски: оттенок, насыщенность, яркость", Color3.fromRGB(255, 80, 80), function(c)
	colorLabel:UpdateLabel("color: " .. rgb(c))
end)
S:NewButton("picker:SetColor(green)", "Задать цвет (вызовет callback)", function()
	picker:SetColor(Color3.fromRGB(0, 255, 120))
end)
S:NewButton("picker:SetColor(blue, true)", "Задать молча", function()
	picker:SetColor(Color3.fromRGB(60, 120, 255), true)
end)
S:NewButton("picker:GetColor()", "Прочитать цвет", function()
	Window:Notify("GetColor", rgb(picker:GetColor()), 2)
end)

---------------------------------------------------------
-- Секция без заголовка
---------------------------------------------------------
S = Elements:NewSection("hidden", true) -- true = заголовок скрыт
S:NewLabel("Эта секция создана с hidden = true: заголовка нет.")

--========================================================--
--  TAB 2: PROCESSES
--  Всё, что запущено через Window:..., остановится при закрытии.
--========================================================--
local Processes = Window:NewTab("Processes")

---------------------------------------------------------
-- Toggle, который останавливается при закрытии (callback(false))
---------------------------------------------------------
S = Processes:NewSection("Toggle -> callback(false) при закрытии")
local walkSpeed = 32
local function applySpeed(on)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = on and walkSpeed or 16
	end
end
local speedToggle = S:NewToggle("Walk speed", "При закрытии хаба скорость сама вернётся к 16", applySpeed)
local speedSlider = S:NewSlider("Speed value", "Значение скорости", 100, 16, function(v)
	walkSpeed = v
	if speedToggle:GetValue() then
		applySpeed(true)
	end
end)
speedSlider:SetValue(walkSpeed, true)

---------------------------------------------------------
-- Window:Spawn + Window.Alive
---------------------------------------------------------
S = Processes:NewSection("Window:Spawn + Window.Alive")
local tickLabel = S:NewLabel("ticks: 0")
local spawnThread
S:NewToggle("Counter loop", "Цикл в Window:Spawn; пока Window.Alive == true", function(on)
	if on then
		spawnThread = Window:Spawn(function()
			local n = 0
			while Window.Alive do
				n = n + 1
				tickLabel:UpdateLabel("ticks: " .. n)
				task.wait(0.2)
			end
		end)
	elseif spawnThread then
		task.cancel(spawnThread)
		spawnThread = nil
	end
end)

---------------------------------------------------------
-- Window:Connect
---------------------------------------------------------
S = Processes:NewSection("Window:Connect")
local frameLabel = S:NewLabel("frames: 0")
local heartbeatConn
S:NewToggle("Heartbeat counter", "Соединение через Window:Connect (отключится само)", function(on)
	if on then
		local frames = 0
		heartbeatConn = Window:Connect(RunService.Heartbeat, function()
			frames = frames + 1
			if frames % 30 == 0 then
				frameLabel:UpdateLabel("frames: " .. frames)
			end
		end)
	elseif heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
end)

---------------------------------------------------------
-- Window:Delay
---------------------------------------------------------
S = Processes:NewSection("Window:Delay")
S:NewButton("Window:Delay(3, ...)", "Через 3 секунды, если хаб ещё жив. Доп. аргументы передаются в функцию", function()
	Window:Delay(3, function(a, b)
		Window:Notify("Delay", a .. " " .. b, 2)
	end, "сработал", "Delay")
	Window:Notify("Delay", "ждём 3 секунды...", 1.5)
end)

---------------------------------------------------------
-- Window:Track (4 вида объектов)
---------------------------------------------------------
S = Processes:NewSection("Window:Track")
S:NewButton("Track(Instance)", "Part над головой удалится при закрытии", function()
	local char = lp.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local part = Instance.new("Part")
	part.Name = "TrackedPart"
	part.Anchored = true
	part.CanCollide = false
	part.Material = Enum.Material.Neon
	part.Size = Vector3.new(1, 1, 1)
	part.Position = hrp.Position + Vector3.new(0, 6, 0)
	part.Parent = workspace
	Window:Track(part)
end)
S:NewButton("Track(Connection)", "Печатает в консоль при прыжке; отключится при закрытии", function()
	Window:Track(UserInputService.JumpRequest:Connect(function()
		print("[Example] jump")
	end))
end)
S:NewButton("Track(thread)", "Бесконечный поток; будет отменён при закрытии", function()
	Window:Track(task.spawn(function()
		while true do
			task.wait(5)
			print("[Example] tracked thread is alive")
		end
	end))
end)
S:NewButton("Track(function)", "Функция вызовется при закрытии", function()
	Window:Track(function()
		print("[Example] Track(function) вызвана при закрытии")
	end)
end)

---------------------------------------------------------
-- Window:OnClose (откат изменений)
---------------------------------------------------------
S = Processes:NewSection("Window:OnClose")
local oldAmbient = Lighting.Ambient
Window:OnClose(function()
	Lighting.Ambient = oldAmbient -- вернуть освещение при закрытии
end)
S:NewColorPicker("Lighting.Ambient", "При закрытии хаба цвет вернётся (OnClose)", oldAmbient, function(c)
	Lighting.Ambient = c
end)

--========================================================--
--  TAB 3: WINDOW
--========================================================--
local WindowTab = Window:NewTab("Window")

---------------------------------------------------------
-- Notify
---------------------------------------------------------
S = WindowTab:NewSection("Notify")
S:NewButton("Window:Notify(title, message, 4)", "Уведомление на 4 секунды", function()
	Window:Notify("Title", "Message text", 4)
end)
S:NewButton("Window:Notify(...) без duration", "По умолчанию 4 секунды", function()
	Window:Notify("Default", "duration не указан")
end)
S:NewButton("UI:Notify(...)", "Короткий вызов на UI: работает с последним созданным окном", function()
	UI:Notify("UI:Notify", "Вызвано через UI, а не через Window", 3)
end)

---------------------------------------------------------
-- handleset (текст на ручке)
---------------------------------------------------------
S = WindowTab:NewSection("handleset (текст на ручке)")
S:NewTextBox("Handle text", "Пиши: текст сразу появится на ручке; пусто = стандартный", function(text)
	if text == "" then
		Window:handleset(nil)
	else
		Window:handleset(text)
	end
end)
S:NewButton("Window:handleset('ESP: ON')", "Свой текст", function()
	Window:handleset("ESP: ON")
end)
S:NewButton("Window:handleset(nil)", "Вернуть стандартный текст", function()
	Window:handleset(nil)
end)

---------------------------------------------------------
-- ToggleUI
---------------------------------------------------------
S = WindowTab:NewSection("ToggleUI")
S:NewKeybind("Show / hide key", "Своя клавиша: в Settings её нет", Enum.KeyCode.K, function()
	Window:ToggleUI()
end)
S:NewButton("Window:ToggleUI(false) на 3 секунды", "Спрятать, потом показать обратно", function()
	Window:ToggleUI(false)
	Window:Delay(3, function()
		Window:ToggleUI(true)
	end)
end)
S:NewButton("Window.Visible", "Показано ли окно сейчас", function()
	Window:Notify("Visible", tostring(Window.Visible), 2)
end)

---------------------------------------------------------
-- Темы
---------------------------------------------------------
S = WindowTab:NewSection("Window:SetTheme")
local themeNames = {}
for name in pairs(UI.Themes) do
	table.insert(themeNames, name)
end
table.sort(themeNames)
S:NewDropdown("Theme", "Window:SetTheme(name). Те же темы есть в Settings", themeNames, function(item)
	Window:SetTheme(item)
end)

S = WindowTab:NewSection("Window:ChangeColor")
for _, key in ipairs({ "SchemeColor", "Background", "Header", "TextColor", "ElementColor" }) do
	S:NewColorPicker(key, "Window:ChangeColor('" .. key .. "', color)", Window.Theme[key], function(c)
		Window:ChangeColor(key, c)
	end)
end

---------------------------------------------------------
-- Config / поля окна
---------------------------------------------------------
S = WindowTab:NewSection("Config и поля окна")
S:NewButton("Показать Window.Config", "Fluidity, GrabBind, OnlyGrab, Follow, ClickType", function()
	local c = Window.Config
	Window:Notify(
		"Config",
		string.format(
			"Fluidity=%s  GrabBind=%s  OnlyGrab=%s  Follow=%s  Click=%s",
			tostring(c.Fluidity), c.GrabBind.Name, tostring(c.OnlyGrab), tostring(c.Follow), c.ClickType.Name
		),
		5
	)
end)
S:NewToggle("Window.Config.Follow", "Включает следование панели за камерой из кода", function(on)
	Window.Config.Follow = on
end)
S:NewButton("Показать Name / Alive / Folder", "Поля окна", function()
	Window:Notify("Window", Window.Name .. " | Alive=" .. tostring(Window.Alive) .. " | " .. Window.Folder:GetFullName(), 4)
end)
S:NewButton("UI.Active == Window ?", "UI.Active — последнее созданное окно", function()
	Window:Notify("UI.Active", tostring(UI.Active == Window), 2)
end)

S = WindowTab:NewSection("ForbiddenKeys")
S:NewButton("Window.ForbiddenKeys = { Q, R }", "Теперь Keybind не принимает Q и R, а E можно", function()
	Window.ForbiddenKeys = { Q = true, R = true }
end)
S:NewButton("Window.ForbiddenKeys = { E }", "Вернуть по умолчанию", function()
	Window.ForbiddenKeys = { E = true }
end)

---------------------------------------------------------
-- Закрытие
---------------------------------------------------------
S = WindowTab:NewSection("Destroy")
S:NewButton("Window:Destroy()", "Закрыть хаб: выключит Toggle, остановит процессы, удалит папку", function()
	Window:Destroy()
end)

--========================================================--
--  TAB 4: SETTINGS (стандартная вкладка Settings создаётся сама)
--  Свои настройки добавляем в Window.SettingsTab
--========================================================--
local Mine = Window.SettingsTab:NewSection("Example settings")
Mine:NewToggle("Notifications", "Своя настройка в стандартной вкладке Settings", function(on)
	print("notifications:", on)
end)
Mine:NewSlider("Volume", "", 100, 0, function(v)
	print("volume:", v)
end)

--========================================================--
--  Готово
--========================================================--
Window:Notify("Example Hub", "Загружено. Наведи мышь на элемент и жми ПКМ.", 5)
