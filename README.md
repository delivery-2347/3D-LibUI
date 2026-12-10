# 3D-LibUI

3D UI-библиотека для Roblox. Меню висит в мире перед камерой, едет за ней и переносится руками. API как у Kavo.

- Клик по элементам: **наведи мышь + ПКМ** (меняется в `Settings → Click button`)
- Папка с частями меню в `workspace` называется так же, как хаб
- Вкладка **Settings** создаётся сама и всегда последняя
- Рабочий пример со **всеми** функциями: [`Example.lua`](Example.lua)

---

## UI

```lua
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/delivery-2347/3D-LibUI/refs/heads/main/VR%20LIB.lua"))()
```

| Поле | Что это |
|---|---|
| `UI.Version` | Версия библиотеки |
| `UI.Themes` | Таблица готовых тем (`UI.Themes.Ocean`) |
| `UI.Active` | Последнее созданное окно |

Короткие вызовы на самом `UI` (работают с последним созданным окном): `UI:Notify(...)`, `UI:Destroy()`, `UI:ToggleUI()`, `UI:ChangeColor(...)`, `UI:SetTheme(...)`, `UI:handleset(...)`, `UI:NewTab(...)`, `UI:Spawn(...)`, `UI:Connect(...)`, `UI:Delay(...)`, `UI:Track(...)`, `UI:OnClose(...)`.

---

## Window

```lua
local Window = UI.CreateLib("My Hub", "DarkTheme")
```

Своя тема вместо готовой (недостающие цвета берутся из `DarkTheme`):

```lua
local Window = UI.CreateLib("My Hub", {
    SchemeColor  = Color3.fromRGB(255, 90, 160),
    Background   = Color3.fromRGB(20, 12, 18),
    Header       = Color3.fromRGB(32, 20, 29),
    TextColor    = Color3.fromRGB(245, 230, 238),
    ElementColor = Color3.fromRGB(48, 30, 42),
})
```

Размер окна в пикселях третьим аргументом (по умолчанию 800×500):

```lua
local Window = UI.CreateLib("My Hub", "DarkTheme", { Width = 900, Height = 560 })
```

Повторный запуск скрипта с тем же именем сам закрывает старую копию.

### Темы и цвета

Готовые темы: `DarkTheme` `LightTheme` `GrapeTheme` `BloodTheme` `Ocean` `Midnight` `Sentinel` `Synapse`

```lua
Window:SetTheme("Ocean")                                          -- сменить тему целиком
Window:ChangeColor("SchemeColor", Color3.fromRGB(0, 255, 140))    -- один цвет
```

| Ключ цвета | Что красит |
|---|---|
| `SchemeColor` | Акцент: выбранная вкладка, включённый переключатель, слайдер, заголовки |
| `Background` | Фон окна, дорожка слайдера, поля ввода |
| `Header` | Шапка, левая колонка, подвал, фон секций |
| `TextColor` | Текст |
| `ElementColor` | Фон строк-элементов |

### Уведомления

```lua
Window:Notify("Title", "Message", 4)     -- 4 = секунды (по умолчанию 4)
```

### Ручка (menu perenos)

За неё панель можно схватить. На ней написана клавиша следования (`------J------`) или `------grab------`.

```lua
Window:handleset("ESP: ON")     -- свой текст на ручке
Window:handleset(nil)           -- вернуть стандартный
```

### Показать / скрыть / закрыть

```lua
Window:ToggleUI()          -- переключить
Window:ToggleUI(false)     -- спрятать
Window:ToggleUI(true)      -- показать
Window:Destroy()           -- закрыть (повторный вызов безопасен)
```

В Settings кнопки для показа/скрытия нет. Если нужна, добавь свою:

```lua
Section:NewKeybind("Show / hide", "Спрятать меню", Enum.KeyCode.K, function()
    Window:ToggleUI()
end)
```

### Поля окна

| Поле | Что это |
|---|---|
| `Window.Name` | Имя хаба |
| `Window.Alive` | `true`, пока хаб жив |
| `Window.Visible` | Показано ли окно |
| `Window.Folder` | Папка в workspace |
| `Window.Theme` | Текущая таблица цветов |
| `Window.SettingsTab` | Вкладка Settings (можно добавлять свои секции) |
| `Window.Config` | `Fluidity`, `GrabBind`, `OnlyGrab`, `Follow`, `ClickType` |
| `Window.ForbiddenKeys` | Клавиши, которые нельзя назначать в Keybind. По умолчанию `{ E = true }` |

```lua
Window.Config.Follow = true                      -- панель едет за камерой
Window.ForbiddenKeys = { Q = true, R = true }    -- запретить Q и R, E теперь можно
```

---

## Tab

```lua
local Tab = Window:NewTab("Main")
```

## Section

```lua
local Section = Tab:NewSection("Player")
local Sec2 = Tab:NewSection("Extra", true)    -- true = заголовок скрыт
```

Свои настройки во вкладке Settings:

```lua
local My = Window.SettingsTab:NewSection("My settings")
```

---

## Элементы

Второй аргумент `tip` — подсказка в подвале окна при наведении. У `NewButton`, `NewToggle` и `NewTextBox` его можно пропустить: `Section:NewButton("Name", function() end)`.

Везде, где есть `silent` / `fire`: `true` значит «поменять без вызова callback» (для `SetText` наоборот: `true` значит «вызвать»).

### Label

```lua
local Label = Section:NewLabel("FPS: ...")
Label:UpdateLabel("FPS: 60")
```

### Button

```lua
local Button = Section:NewButton("Rejoin", "Перезайти на сервер", function()
    print("нажато")
end)

Button:UpdateButton("Rejoin (3)")     -- сменить надпись
```

### Toggle

```lua
local Toggle = Section:NewToggle("ESP", "Подсветка", function(on)
    print(on)                         -- true / false
end)

Toggle:Set(true)
Toggle:Set(false, true)               -- без callback
Toggle:GetValue()
Toggle:SetName("ESP v2")
```

### Slider

```lua
-- сначала max, потом min; последний аргумент — шаг (по умолчанию 1)
local Slider = Section:NewSlider("Speed", "Скорость", 100, 16, function(v)
    print(v)
end, 1)

Slider:SetValue(50)
Slider:SetValue(50, true)             -- без callback
Slider:GetValue()
```

Значение меняется, пока держишь кнопку клика на слайдере и ведёшь мышь.

### TextBox

```lua
local TextBox = Section:NewTextBox("Target", "Ник", function(text)
    print(text)                       -- на каждый символ; Enter только убирает фокус
end)

TextBox:SetText("Roblox")             -- без callback
TextBox:SetText("Roblox", true)       -- с callback
TextBox:GetText()
TextBox:SetName("Target name")
```

### Keybind

```lua
local Keybind = Section:NewKeybind("Fly", "Клавиша полёта", Enum.KeyCode.F, function()
    print("F")                        -- не срабатывает, пока печатаешь в TextBox
end)

Keybind.OnChanged = function(key)     -- игрок выбрал другую клавишу
    print(key.Name)
end
Keybind:SetKey(Enum.KeyCode.G)        -- можно и строкой: Keybind:SetKey("G")
Keybind:SetKey("G", true)             -- без OnChanged
Keybind:GetKey()
```

Игрок меняет клавишу так: клик по элементу (появится `...`), потом нужная клавиша. `Esc` отменяет. Клавиши из `Window.ForbiddenKeys` не принимаются.

### Dropdown

```lua
local Dropdown = Section:NewDropdown("Team", "Команда", { "Red", "Blue" }, function(item)
    print(item)
end)

Dropdown:Refresh({ "Alpha", "Beta" })     -- заменить пункты
Dropdown:SetValue("Beta", true)           -- выбрать молча
Dropdown:GetValue()
```

### ColorPicker

```lua
local ColorPicker = Section:NewColorPicker("ESP color", "Цвет", Color3.fromRGB(255, 80, 80), function(c)
    print(c)                              -- вызывается, пока тянешь полоски
end)

ColorPicker:SetColor(Color3.new(0, 1, 0))
ColorPicker:SetColor(Color3.new(0, 1, 0), true)   -- без callback
ColorPicker:GetColor()
```

---

## Процессы и закрытие

Хаб закрывается кнопкой `X`, `Close hub` в Settings, `Window:Destroy()` или повторным запуском скрипта. Порядок:

1. Все включённые Toggle получают `callback(false)`.
2. Всё, что привязано через методы ниже, останавливается.
3. Папка в `workspace` удаляется.

```lua
Window:Spawn(function()                  -- поток; отменится при закрытии
    while Window.Alive do
        task.wait(1)
    end
end)

Window:Connect(signal, function() end)   -- соединение; отключится при закрытии
Window:Delay(5, function() end)          -- отложенный вызов; отменится при закрытии
Window:OnClose(function() end)           -- вызвать функцию при закрытии
Window:Track(object)                     -- Instance / Connection / thread / function
```

Типичный Toggle, который сам останавливается:

```lua
local running = false
Section:NewToggle("Auto jump", "Прыгает раз в секунду", function(on)
    running = on
    if on then
        Window:Spawn(function()
            while Window.Alive and running do
                local char = game.Players.LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then hum.Jump = true end
                task.wait(1)
            end
        end)
    end
end)
```

Откат изменений при закрытии:

```lua
local old = game.Lighting.Ambient
Window:OnClose(function() game.Lighting.Ambient = old end)
```

Что запущено обычными `task.spawn` / `:Connect` мимо `Window:...`, само не остановится: такие процессы гаси в `callback(false)` у Toggle.

---

## Вкладка Settings

| Настройка | Что делает |
|---|---|
| Only grab UI | Панель не едет за камерой, двигается только руками |
| UI fluidity (1–40, по умолчанию 13) | Резкость следования за камерой |
| Grab UI bind (по умолчанию `J`) | Клавиша, которая включает/выключает следование за камерой |
| Click button | Кнопка клика: ПКМ (по умолчанию) или ЛКМ |
| Theme | Смена темы |
| Close hub | Закрыть хаб |

---

## Если что-то не работает

| Проблема | Решение |
|---|---|
| Клики не срабатывают | Клик это ПКМ по умолчанию. Мышь должна быть наведена на элемент |
| Слайдер и прокрутка не работают | Смотри на панель спереди. В shift lock / first person курсор зафиксирован, слайдеры не работают |
| Не назначается клавиша `E` | Она в `Window.ForbiddenKeys`. Замени список: `Window.ForbiddenKeys = {}` |
| Панель потерялась | Нажми клавишу из `Grab UI bind` (по умолчанию `J`) |
| Спрятал меню и не вернуть | Добавь свою клавишу с `Window:ToggleUI()` (пример выше) |
| Процесс не остановился при закрытии | Запускай его через `Window:Spawn` / `Window:Connect` или останавливай в `callback(false)` |

Подробная версия со схемами внутреннего устройства: [`README_full.md`](README_full.md).
-- klod postoralsya klasno vislo mb
