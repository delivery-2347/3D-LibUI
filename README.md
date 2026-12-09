# HubLib

Самостоятельная UI-библиотека для Roblox (Luau). Меню рисуется **не на экране, а в мире**: это 3D-панель, которая висит перед камерой, плавно за ней едет и которую можно схватить и перенести.

API специально сделан как у **Kavo UI**: `CreateLib → NewTab → NewSection → NewToggle / NewSlider / ...`. Если ты когда-то писал под Kavo, тут всё знакомо. Но внутри всё своё: своя графика, свои темы, своя система кликов, своя «уборка» при закрытии.

**Что умеет, если коротко:**

- 8 элементов: кнопка, переключатель, слайдер, текстовое поле, клавиша, выпадающий список, выбор цвета, подпись
- 8 готовых тем + смена любого цвета на лету
- автоматическая вкладка **Settings** (всегда последняя)
- уведомления, подсказки при наведении, прокрутка колесом
- все Part'ы меню лежат в папке `workspace["<имя хаба>"]`
- при закрытии **останавливается всё**: все включённые Toggle выключаются, все циклы и соединения отрезаются, папка удаляется
- повторный запуск скрипта сам закрывает старую копию

---

## Содержание

1. [Быстрый старт](#быстрый-старт)
2. [Как выглядит окно](#как-выглядит-окно)
3. [Как это работает под капотом](#как-это-работает-под-капотом)
4. [Справочник API](#справочник-api)
5. [Вкладка Settings](#вкладка-settings)
6. [Темы и цвета](#темы-и-цвета)
7. [Закрытие: что именно останавливается](#закрытие-что-именно-останавливается)
8. [Примеры](#примеры)
9. [FAQ и частые проблемы](#faq-и-частые-проблемы)

---

## Быстрый старт

Положи `HubLib.lua` в папку workspace своего executor'а и подключи:

```lua
local UI = loadstring(readfile("HubLib.lua"))()

local Hub  = UI.CreateLib("My Hub", "DarkTheme")
local Tab  = Hub:NewTab("Main")
local Sec  = Tab:NewSection("Hello")

Sec:NewButton("Say hi", "Показывает уведомление", function()
    Hub:Notify("Hi!", "Всё работает", 3)
end)
```

Что произойдёт после запуска:

1. В `workspace` появится папка **`My Hub`** с двумя Part'ами.
2. Перед камерой появится панель с вкладками `Main` и `Settings`.
3. **Кликать по элементам нужно правой кнопкой мыши** (по умолчанию, почему так, читай ниже). Поменять можно в `Settings → Click button`.

> Хочешь подключать не из файла, а по ссылке? Замени первую строку на `loadstring(game:HttpGet("ТВОЯ_ССЫЛКА"))()`. Библиотека в конце делает `return UI`, так что подойдёт любой способ.

---

## Как выглядит окно

Размер по умолчанию: **800×500 пикселей** (это 8×5 studs, потому что `PixelsPerStud = 100`). Менять можно третьим аргументом: `UI.CreateLib("Hub", "DarkTheme", { Width = 900, Height = 560 })`.

```
┌────────────────────────────────────────────────────────────────┐
│ My Hub                                                      [X]│  ← шапка, 40 px
├──────────────┬─────────────────────────────────────────────────┤
│  Main        │ ┌─ Player ──────────────────────────────────┐   │
│  Combat      │ │ Walk speed                          (●──) │   │
│  Visuals     │ │ Speed value                        32     │   │
│              │ │ ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬░░░░░░░░░░░░               │   │
│              │ │ Fly key                          [ F ]    │   │
│  Settings    │ └───────────────────────────────────────────┘   │
│  (всегда     │                                  ┌──────────┐   │
│  последняя)  │                                  │ уведомл. │   │
├──────────────┴──────────────────────────────────┴──────────┴───┤
│ подсказка (tip) того элемента, на который навёл мышь           │  ← подвал, 28 px
└────────────────────────────────────────────────────────────────┘
  левая колонка 150 px             справа — страница выбранной вкладки

                   ┌────────────────┐
                   │ ------J------  │  ← «ручка» (menu perenos): за неё
                   └────────────────┘     панель можно схватить и перенести
```

- **Шапка** — название хаба и кнопка `X`. Закрывает хаб при **отпускании** кнопки (как в оригинальном скрипте).
- **Левая колонка** — вкладки. Вкладка `Settings` всегда внизу списка.
- **Страница** — набор секций, внутри секций элементы. Страница прокручивается колесом мыши.
- **Подвал** — сюда выводится `tip`, который ты передал элементу, пока на него наведена мышь.
- **Ручка** — отдельный маленький Part под панелью. На нём написана клавиша переключения следования за камерой (`------J------`) или `------grab------`, если включён Only grab UI.

---

## Как это работает под капотом

Здесь самое интересное. Если нужно только пользоваться, можно пропустить до [Справочника API](#справочник-api).

### 1. Что лежит в workspace

Библиотека создаёт одну папку и два Part'а:

```
workspace
└── Folder "My Hub"                 ← имя папки = имя хаба
    │                                  (на ней стоит атрибут HubLib = true)
    ├── Part "menu okno"            ← окно, 8 × 5 × 0.1 studs
    │   ├── SurfaceGui (Face = Back) → вся графика: шапка, вкладки, страницы
    │   └── SelectionBox "obvid menu"              ← белая обводка
    │
    └── Part "menu perenos"         ← ручка, 2 × 0.5 × 0.1 studs
        ├── SurfaceGui (Face = Back) → TextLabel "------J------"
        └── SelectionBox "obvid menu_perenos"
```

Обе Part'ы `Anchored` и `CanCollide = false`. Графика рисуется через **SurfaceGui на грани Back**, с `SizingMode = PixelsPerStud` и `PixelsPerStud = 100`. То есть 1 stud = 100 пикселей интерфейса. Кроме того, у обоих SurfaceGui стоит `AlwaysOnTop = true` (окно видно поверх объектов мира), а у всех GUI-объектов `AutoLocalize = false` (Roblox не переводит твой текст сам).

Почему Back? Камера по умолчанию смотрит в сторону **−Z**. Панель повёрнута так же, как камера, поэтому к игроку обращена её грань **+Z**, то есть как раз `Back`.

### 2. Где панель висит и как она «едет»

Положение считается от камеры двумя смещениями:

```
ручка (handle) = Camera.CFrame * CFrame.new(0, -0.5, -5) * Angles(-25°, 0, 0)
                  └ 5 studs вперёд, на 0.5 вниз, наклон назад на 25°

окно  (menu)   = handle * CFrame.new(0, H/2 + 0.5, 1) * Angles(40°, 0, 0)
                  └ над ручкой (H = высота окна в studs), чуть ближе к игроку,
                    плюс ещё 40° наклона → итого панель чуть откинута на ~15°
```

Вид сбоку:

```
                      ╱ окно (menu okno)
                    ╱
                  ╱         ← стоит НАД ручкой на (высота/2 + 0.5) stud
                ▔▔▔▔▔
                ручка (menu perenos)
        ·──────→ взгляд камеры, 5 studs до ручки
      камера
```

Окно **всегда** считается от ручки (каждый кадр в `RenderStepped`). Поэтому двигать нужно только ручку, окно поедет за ней.

**Плавное следование за камерой.** Когда включено следование (клавиша из `Grab UI bind`), каждый кадр ручка подтягивается к цели:

```lua
alpha = 1 - math.exp(-Fluidity * dt)
handle.CFrame = handle.CFrame:Lerp(target, alpha)
```

Зачем `exp`, а не просто `0.2`? Чтобы скорость **не зависела от FPS**. Сравни для `Fluidity = 13`:

| FPS | dt | alpha за кадр |
|---|---|---|
| 60 | 0.0167 | 0.195 |
| 30 | 0.0333 | 0.352 |

За одну секунду панель в обоих случаях подбирается к цели одинаково. Ещё удобно думать «периодом полураспада»: `ln 2 / Fluidity`. При 13 панель проходит половину расстояния за ~0.05 с (резкая), при 1 — за ~0.7 с (ленивая, «плывёт»).

### 3. Перенос панели руками (GrabParts)

Это логика из исходного скрипта, она сохранена полностью. В игре, на которую рассчитан скрипт, при захвате предмета в `workspace` появляется модель `GrabParts` с `GrabPart` внутри. Ручка реагирует на неё так:

```
        появился GrabPart рядом (≤ 1 stud от ручки)?
                  │
        ┌─────────┴──────────┐
       да                   нет / GrabPart пропал
        │                     │
 CanCollide = true      CanCollide = false
 Anchored   = false     Anchored   = true
 (физика игры можно     (ручка снова «прибита»
  тащить ручку)          на новом месте)
```

Окно к ручке привязано через CFrame-смещение, поэтому переезжает вместе с ней. Все соединения (`ChildAdded` / `ChildRemoved` у `workspace` и у `GrabParts`) привязаны к хабу и отключаются при закрытии.

Если включён **Only grab UI**, следование за камерой отключается, и панель двигается только руками.

### 4. Как работают клики

Тут есть тонкость. Кликать по SurfaceGui обычным `MouseButton1Click` в этой игре нельзя: **ЛКМ в игре «хватает» предметы**. Поэтому оригинальный скрипт придумал так: *навёл мышь* (`MouseEnter`) + *нажал ПКМ* (`UIS.InputBegan`). Библиотека обобщает этот приём.

```
   MouseEnter / MouseLeave на элементе  ──►  def.hovered = true / false
                                             def.tick   = порядковый номер входа

   UIS.InputBegan (кнопка клика)  ──►  _onPress():
        1. берём все элементы с hovered = true
        2. выкидываем те, что не видны (вкладка переключилась,
           список свернулся)  — shown() проверяет Visible у всех предков
        3. из оставшихся берём «зашедшего последним» (самый большой tick)
        4. вызываем его press()

   UIS.InputEnded  ──►  _onRelease():
        up()       — всегда  (вернуть цвет кнопки, закончить перетаскивание)
        release()  — только если мышь всё ещё над элементом (так закрывает «X»)
```

**Почему один центральный обработчик, а не по `InputBegan` на каждую кнопку?** Во-первых, быстрее. Во-вторых, если элементы перекрываются, срабатывает только верхний. В-третьих, при скрытии элемента `MouseLeave` может не прийти, а проверка `shown()` защищает от «призрачных» кликов.

**Все строки-кнопки сделаны `TextButton` с пустым `Text`.** Это нужно, чтобы `MouseEnter` срабатывал надёжно, а надписи внутри сделаны обычными `TextLabel`, которые наведение не перехватывают. Единственное исключение — `TextBox`: он перехватывает мышь сам, поэтому там регистрируются и строка, и само поле.

### 5. Слайдеры, цвета и прокрутка: мышь → пиксели панели

Слайдеру недостаточно знать, что мышь «над ним»: нужно знать **в каком месте**. А координаты мыши у SurfaceGui в мире не работают. Поэтому библиотека сама переводит положение курсора в пиксели панели:

```
 1. Луч из камеры через курсор:
        ray = Camera:ViewportPointToRay(мышь.X, мышь.Y)       (точка O, направление D)

 2. Плоскость задней грани панели:
        n = menu.CFrame.ZVector                 (нормаль, смотрит на игрока)
        P = menu.Position + n * (толщина / 2)   (точка на грани)

 3. Пересечение луча с плоскостью:
        t   = ((P - O) · n) / (D · n)
        hit = O + D * t

 4. В локальные координаты панели и в пиксели:
        local = menu.CFrame:PointToObjectSpace(hit)
        px = (local.X + Ширина/2)  * 100
        py = (Высота/2 - local.Y)  * 100
```

Если луч идёт «не туда» (смотришь на панель сзади, мимо панели, или `t < 0`), функция возвращает `nil`, и слайдер просто не двигается.

Дальше всё просто. У слайдера при нажатии запоминается «перетаскиваем эту дорожку», и **каждый кадр** (`RenderStepped`), пока кнопка зажата:

```lua
alpha = clamp((px - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
value = snap(min + alpha * (max - min))      -- округление по step
```

Тот же механизм крутит колесо мыши. Если курсор на панели, меняется `CanvasPosition` у страницы (или у списка вкладок, если мышь в левых 150 px). Нативная прокрутка у страниц отключена (`ScrollingEnabled = false`), всё делает библиотека.

### 6. Темы: как перекрашивается всё сразу

Каждый элемент при создании регистрирует маленькую функцию-«стилизатор»:

```lua
win:_themed(function()
    row.BackgroundColor3 = win.Theme.ElementColor
    lbl.TextColor3       = win.Theme.TextColor
end)
```

Она запускается сразу и кладётся в список. `ChangeColor` / `SetTheme` просто меняют таблицу `Hub.Theme` и прогоняют весь список заново. Поэтому смена темы мгновенная и ничего не пересоздаёт.

### 7. «Уборка» при закрытии (janitor)

Всё, что должно умереть вместе с хабом, складывается в один список, а при закрытии разбирается **с конца к началу** (как стек):

```
 Hub:Connect(signal, fn)  ─┐
 Hub:Spawn(fn)            ─┤
 Hub:Delay(sec, fn)       ─┼──►  список `_janitor`
 Hub:Track(x)             ─┤        (Connection / thread / Instance / function)
 Hub:OnClose(fn)          ─┘
```

Библиотека сама использует тот же механизм для всех своих соединений (ввод, `RenderStepped`, GrabParts и т.д.). Подробный порядок закрытия смотри в [отдельном разделе](#закрытие-что-именно-останавливается).

### 8. Замена старой копии

Запустил скрипт второй раз? Библиотека делает следующее:

```
 CreateLib("My Hub")
   │
   ├─ ищет в workspace Folder с именем "My Hub" И с атрибутом HubLib = true
   │    (чужие папки с таким же именем не трогаем)
   ├─ ставит ей атрибут  Destroy = true   → старая копия сама закрывается
   │    (у неё подключён GetAttributeChangedSignal("Destroy"))
   ├─ ждёт 0.1 с
   └─ если папка всё ещё жива — удаляет принудительно
```

Благодаря этому не нужно вручную закрывать хаб перед перезапуском, и ничего не дублируется.

---

## Справочник API

### `UI.CreateLib(name, theme, opts)` → `Window`

| Параметр | Что это |
|---|---|
| `name` | Название хаба. **Оно же имя папки в workspace.** |
| `theme` | Строка с именем темы (`"DarkTheme"`), **или** таблица с цветами (см. [Темы](#темы-и-цвета)). По умолчанию `DarkTheme`. |
| `opts` | Необязательно: `{ Width = 800, Height = 500 }` (в пикселях). |

### Window (то, что возвращает `CreateLib`)

| Метод / поле | Что делает |
|---|---|
| `Hub:NewTab(name)` → `Tab` | Добавляет вкладку. Первая созданная вкладка открывается по умолчанию. |
| `Hub:Notify(title, message, duration)` | Всплывающее уведомление в правом нижнем углу окна. `duration` по умолчанию 4 с. |
| `Hub:ToggleUI(force)` | Показать/скрыть окно и ручку. Без аргумента переключает; `true` показать; `false` скрыть. |
| `Hub:Destroy()` | Закрыть хаб (см. [закрытие](#закрытие-что-именно-останавливается)). Повторный вызов безопасен. |
| `Hub:ChangeColor(key, color)` | Изменить один цвет темы. Ключи: `SchemeColor`, `Background`, `Header`, `TextColor`, `ElementColor`. |
| `Hub:SetTheme(name)` | Применить готовую тему по имени. |
| `Hub:handleset(txt)` | Написать свой текст на ручке (`menu perenos`). `nil` вернуть стандартный. |
| `Hub:Connect(signal, fn)` | `signal:Connect(fn)`, который отключится при закрытии. Возвращает соединение. |
| `Hub:Spawn(fn, ...)` | `task.spawn`, поток отменится при закрытии. После закрытия возвращает `nil`. |
| `Hub:Delay(sec, fn, ...)` | `task.delay`, отменится при закрытии. |
| `Hub:Track(x)` | Привязать к хабу что угодно: Connection, Instance, thread, функцию (будет вызвана при закрытии) или таблицу с методом `Destroy`. |
| `Hub:OnClose(fn)` | То же, что `Track(fn)`: «вызови мою функцию при закрытии». |
| `Hub.Alive` | `true`, пока хаб жив. Идеально для `while Hub.Alive do`. |
| `Hub.Visible` | Сейчас ли окно показано. |
| `Hub.Folder` | Папка в workspace. |
| `Hub.Theme` | Текущая таблица цветов. |
| `Hub.SettingsTab` | Вкладка Settings: можно добавлять свои секции. |
| `Hub.Config` | Состояние меню: `Fluidity`, `GrabBind`, `OnlyGrab`, `Follow`, `ClickType`. |
| `Hub.ForbiddenKeys` | Клавиши, которые нельзя назначать в Keybind. По умолчанию `{ E = true }`. |

> **Удобство:** те же методы (`NewTab`, `Notify`, `ToggleUI`, `Destroy`, `ChangeColor`, `SetTheme`, `handleset`, `Connect`, `Spawn`, `Delay`, `Track`, `OnClose`) можно вызвать и на самом `UI`: `UI:Notify("a", "b")`. Они работают с последним созданным окном.

### Tab и Section

```lua
local Tab = Hub:NewTab("Main")
local Sec = Tab:NewSection("Player")           -- с заголовком секции
local Sec2 = Tab:NewSection("Extra", true)     -- hidden = true → без заголовка
```

### Элементы секции

Во всех элементах второй аргумент `tip` — подсказка, которая показывается **в подвале окна** при наведении. Для `NewButton`, `NewToggle` и `NewTextBox` `tip` можно вообще пропустить: `NewButton("Name", function() end)`.

#### `NewButton(name, tip, callback)`

```lua
local btn = Sec:NewButton("Rejoin", "Перезайти на сервер", function()
    print("нажато")
end)
btn:UpdateButton("Rejoin (3)")     -- сменить надпись
```

#### `NewToggle(name, tip, callback)`

`callback(state)` получает `true` или `false`.

```lua
local tg = Sec:NewToggle("ESP", "Подсветка игроков", function(on)
    print("ESP:", on)
end)

tg:Set(true)          -- включить (вызовет callback)
tg:Set(false, true)   -- выключить БЕЗ вызова callback (второй аргумент = silent)
print(tg:GetValue())  -- true / false
tg:SetName("ESP v2")  -- переименовать
```

> **Важно:** при закрытии хаба каждый включённый Toggle получает `callback(false)`. Так твой код узнаёт, что пора остановиться.

#### `NewSlider(name, tip, max, min, callback, step)`

Порядок аргументов как в Kavo: **сначала `max`, потом `min`**. `step` (необязательно, по умолчанию 1) — шаг значения; можно дробный, например `0.1`.

```lua
local sl = Sec:NewSlider("Speed", "Скорость бега", 100, 16, function(v)
    print("speed =", v)
end)

sl:SetValue(50)          -- задать (вызовет callback)
sl:SetValue(50, true)    -- задать молча
print(sl:GetValue())

Sec:NewSlider("Opacity", "", 1, 0, function(v) end, 0.05)   -- шаг 0.05
```

#### `NewTextBox(name, tip, callback)`

`callback(text)` вызывается **при каждом изменении текста** (после каждой буквы). `Enter` только убирает фокус и callback отдельно не вызывает.

```lua
local tb = Sec:NewTextBox("Target", "Ник игрока", function(text)
    print("сейчас в поле:", text)
end)

tb:SetText("Roblox")          -- записать БЕЗ вызова callback
tb:SetText("Roblox", true)    -- записать И вызвать callback
print(tb:GetText())
tb:SetName("Target name")
```

Нажатие на поле (кнопкой клика) сразу ставит туда курсор.

#### `NewKeybind(name, tip, keyCode, callback)`

`keyCode` — `Enum.KeyCode.F` **или** строка `"F"`. `callback()` вызывается при нажатии клавиши (если ты в этот момент не печатаешь в текстовом поле).

```lua
local kb = Sec:NewKeybind("Fly key", "Клавиша полёта", Enum.KeyCode.F, function()
    print("F нажата")
end)

kb.OnChanged = function(newKey)          -- вызывается, когда игрок выбрал другую клавишу
    print("теперь:", newKey.Name)
end

kb:SetKey(Enum.KeyCode.G)         -- сменить клавишу (вызовет OnChanged)
kb:SetKey("H", true)              -- сменить молча
print(kb:GetKey())
```

Как игрок меняет клавишу: нажимает на элемент (на нём появляется `...`), потом жмёт нужную клавишу. `Esc` отменяет. Клавиши из `Hub.ForbiddenKeys` (по умолчанию `E`) принять нельзя: появится уведомление, а старая клавиша останется.

#### `NewDropdown(name, tip, items, callback)`

```lua
local dd = Sec:NewDropdown("Team", "Выбор команды", { "Red", "Blue", "Green" }, function(item)
    print("выбрано:", item)
end)

dd:Refresh({ "Alpha", "Beta" })     -- заменить список
dd:SetValue("Beta", true)           -- выбрать пункт молча (без закрытия списка и callback)
print(dd:GetValue())
```

Список раскрывается прямо в странице и сдвигает элементы ниже. После выбора в заголовке пишется `Team: Blue`.

#### `NewColorPicker(name, tip, color, callback)`

Три полоски: **оттенок**, **насыщенность**, **яркость** (HSV). `callback(color3)` вызывается пока тянешь полоску.

```lua
local cp = Sec:NewColorPicker("ESP color", "Цвет подсветки", Color3.fromRGB(255, 80, 80), function(c)
    print(c)
end)

cp:SetColor(Color3.new(0, 1, 0))         -- задать (вызовет callback)
cp:SetColor(Color3.new(0, 1, 0), true)   -- задать молча
print(cp:GetColor())
```

#### `NewLabel(text)`

```lua
local lb = Sec:NewLabel("FPS: ...")
lb:UpdateLabel("FPS: 60")
```

Переносит длинный текст на несколько строк сам.

### Таблица «что вернуть / какой метод»

| Элемент | Методы |
|---|---|
| Button | `UpdateButton(text)` |
| Toggle | `Set(value, silent)`, `GetValue()`, `SetName(text)` |
| Slider | `SetValue(value, silent)`, `GetValue()` |
| TextBox | `SetText(text, fire)`, `GetText()`, `SetName(text)` |
| Keybind | `SetKey(key, silent)`, `GetKey()`, поле `OnChanged` |
| Dropdown | `Refresh(items)`, `SetValue(item, silent)`, `GetValue()` |
| ColorPicker | `SetColor(color, silent)`, `GetColor()` |
| Label | `UpdateLabel(text)` |

---

## Вкладка Settings

Создаётся сама, всегда последняя в списке. Что там есть:

**Секция Menu**

| Настройка | Что делает |
|---|---|
| **Only grab UI** (toggle) | Выключает следование за камерой: панель двигается только руками. На ручке пишется `------grab------`. |
| **UI fluidity** (слайдер 1–40, по умолчанию 13) | «Резкость» следования за камерой. Больше — быстрее догоняет (см. [формулу](#2-где-панель-висит-и-как-она-едет)). |
| **Grab UI bind** (клавиша, по умолчанию `J`) | Включает/выключает следование панели за камерой. Если включён Only grab UI, не работает. Выбранная клавиша пишется на ручке. |
| **Click button** (список) | Какой кнопкой мыши жать по элементам: `Right mouse button` (по умолчанию) или `Left mouse button`. |
| **Theme** (список) | Смена темы оформления на лету. |

**Секция Hub**

| Что | Что делает |
|---|---|
| Подпись `Hub: <имя>` | Просто название. |
| **Close hub** | Полное закрытие. Всё то же самое, что и крестик `X`. |

**Добавить свои настройки** в эту же вкладку:

```lua
local mine = Hub.SettingsTab:NewSection("My settings")
mine:NewToggle("Auto save", "", function(on) end)
```

Появятся они ниже стандартных секций.

---

## Темы и цвета

Готовые темы: `DarkTheme` (по умолчанию), `LightTheme`, `GrapeTheme`, `BloodTheme`, `Ocean`, `Midnight`, `Sentinel`, `Synapse`.

У темы пять цветов, и вот что каждый красит:

| Ключ | Что красит |
|---|---|
| `SchemeColor` | Акцент: выбранная вкладка, включённый переключатель, заполнение слайдера, заголовки секций, обводка уведомлений |
| `Background` | Фон окна, дорожка слайдера, поля ввода |
| `Header` | Шапка, левая колонка, подвал, фон секций |
| `TextColor` | Весь основной текст |
| `ElementColor` | Фон строк-элементов (кнопки, переключатели и т.д.) |

```lua
-- 1) готовая тема
local Hub = UI.CreateLib("Hub", "Ocean")

-- 2) своя тема: недостающие ключи возьмутся из DarkTheme
local Hub = UI.CreateLib("Hub", {
    SchemeColor  = Color3.fromRGB(255, 90, 160),
    Background   = Color3.fromRGB(20, 12, 18),
})

-- 3) поменять один цвет уже после создания
Hub:ChangeColor("SchemeColor", Color3.fromRGB(0, 255, 140))

-- 4) сменить тему целиком
Hub:SetTheme("BloodTheme")
```

---

## Закрытие: что именно останавливается

Хаб закрывается любым из способов:

- кнопка **X** в шапке;
- **Close hub** в Settings;
- `Hub:Destroy()` из кода;
- повторный запуск скрипта с тем же именем хаба (старую копию закроет новая).

Порядок такой:

```
 Hub:Destroy()
   │
   ├─ 0. Alive = false          ← с этого момента Spawn/Delay ничего не запускают,
   │                               а while Hub.Alive do ... end сам завершится
   │
   ├─ 1. Все ВКЛЮЧЁННЫЕ Toggle получают  callback(false)
   │        (в обратном порядке создания). Твой код в этом callback'е
   │        должен остановить свой процесс.
   │
   ├─ 2. Всё, что привязано через Connect / Spawn / Delay / Track / OnClose,
   │        разбирается с конца к началу:
   │          соединение  → Disconnect
   │          поток       → task.cancel
   │          Instance    → Destroy
   │          функция     → вызывается
   │
   └─ 3. Folder "<имя хаба>" удаляется вместе с обеими панелями
```

### Три надёжных способа делать «процессы» под Toggle

Главное правило: **если процесс запущен не через `Hub:...`, ты сам отвечаешь за его остановку в `callback(false)`.** Вот три способа, от самого простого.

**Способ 1. Цикл в `Hub:Spawn` + флаг** (самый простой, остановится даже без твоей помощи):

```lua
local running = false
Sec:NewToggle("Auto jump", "Прыгает каждую секунду", function(on)
    running = on
    if on then
        Hub:Spawn(function()
            while Hub.Alive and running do
                local hum = game.Players.LocalPlayer.Character
                    and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if hum then hum.Jump = true end
                task.wait(1)
            end
        end)
    end
end)
```

**Способ 2. Соединение внутри Toggle**: подключаем при включении, отключаем при выключении:

```lua
local conn
Sec:NewToggle("Spin", "Крутит персонажа", function(on)
    if on then
        conn = Hub:Connect(game:GetService("RunService").Heartbeat, function(dt)
            local hrp = game.Players.LocalPlayer.Character
                and game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrp then hrp.CFrame = hrp.CFrame * CFrame.Angles(0, dt * 6, 0) end
        end)
    elseif conn then
        conn:Disconnect()
        conn = nil
    end
end)
```

**Способ 3. Один вечный цикл, а Toggle только меняет флаг:**

```lua
local enabled = false
Sec:NewToggle("ESP", "", function(on) enabled = on end)

Hub:Spawn(function()
    while Hub.Alive do
        if enabled then
            -- ... рисуем / обновляем ESP ...
        end
        task.wait(0.1)
    end
end)
```

### Что делать, если надо «откатить» изменения

Например, ты поменял освещение и хочешь вернуть при закрытии. Используй `OnClose`:

```lua
local Lighting = game:GetService("Lighting")
local oldAmbient = Lighting.Ambient
Hub:OnClose(function()
    Lighting.Ambient = oldAmbient
end)
```

---

## Примеры

### Полный мини-хаб

```lua
local UI = loadstring(readfile("HubLib.lua"))()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer

local Hub = UI.CreateLib("Demo Hub", "DarkTheme")

----------------------------------------------------------------
-- Вкладка Main
----------------------------------------------------------------
local Main   = Hub:NewTab("Main")
local Player = Main:NewSection("Player")

local speed = 32
local function applySpeed(on)
    local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = on and speed or 16 end
end

local speedToggle = Player:NewToggle("Walk speed", "Включить быстрый бег", applySpeed)

Player:NewSlider("Speed value", "Значение скорости", 100, 16, function(v)
    speed = v
    if speedToggle:GetValue() then applySpeed(true) end   -- обновляем «на лету»
end)

----------------------------------------------------------------
-- Вкладка Info
----------------------------------------------------------------
local Info  = Hub:NewTab("Info")
local Stats = Info:NewSection("Stats")
local fpsLabel = Stats:NewLabel("FPS: -")
local fpsThread

Stats:NewToggle("Show FPS", "Показывать FPS", function(on)
    if on then
        fpsThread = Hub:Spawn(function()
            while Hub.Alive do
                fpsLabel:UpdateLabel("FPS: " .. math.floor(1 / RunService.Heartbeat:Wait()))
            end
        end)
    elseif fpsThread then
        task.cancel(fpsThread)
        fpsThread = nil
    end
end)

Hub:Notify("Demo Hub", "Загружено. Жми ПКМ по элементам.", 4)
```

Закроешь хаб, и скорость вернётся к 16 (Toggle получит `false`), а поток с FPS отменится.

### Живой поиск: TextBox + Dropdown

Раз `TextBox` вызывает callback на каждый символ, делать «поиск по мере ввода» очень просто:

```lua
local Players = game:GetService("Players")

local function names()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do table.insert(t, p.Name) end
    return t
end

local Sec = Hub:NewTab("Players"):NewSection("Find player")
local dd = Sec:NewDropdown("Result", "Найденные игроки", names(), function(name)
    Hub:Notify("Выбран", name, 2)
end)

Sec:NewTextBox("Search", "Начни печатать ник", function(text)
    local found = {}
    for _, n in ipairs(names()) do
        if n:lower():find(text:lower(), 1, true) then table.insert(found, n) end
    end
    dd:Refresh(found)
end)
```

### Клавиша, которую игрок может перенастроить

```lua
local Sec = Hub:NewTab("Binds"):NewSection("Keys")

local kb = Sec:NewKeybind("Heal", "Лечится по нажатию", Enum.KeyCode.H, function()
    local hum = game.Players.LocalPlayer.Character
        and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = hum.MaxHealth end
end)

kb.OnChanged = function(key)
    Hub:Notify("Bind", "Heal теперь на " .. key.Name, 2)
end
```

Если нужно разрешить клавишу `E` или запретить ещё что-то:

```lua
Hub.ForbiddenKeys = { Q = true, R = true }   -- теперь запрещены Q и R, а E можно
```

### Цвет с откатом

```lua
local Lighting = game:GetService("Lighting")
local old = Lighting.Ambient
Hub:OnClose(function() Lighting.Ambient = old end)

Sec:NewColorPicker("Ambient", "Цвет окружающего света", old, function(c)
    Lighting.Ambient = c
end)
```

### Кнопка, которая меняет сама себя

```lua
local n = 0
local btn
btn = Sec:NewButton("Clicked: 0", "Счётчик", function()
    n = n + 1
    btn:UpdateButton("Clicked: " .. n)
end)
```

### Своя клавиша для показа/скрытия меню

В Settings отдельной кнопки на это нет (так задумано), зато делается в одну строку:

```lua
Sec:NewKeybind("Show / hide", "Спрятать меню", Enum.KeyCode.RightControl, function()
    Hub:ToggleUI()
end)
```

> Если спрятать меню и не оставить способа вернуть его, оно останется скрытым. Поэтому такую клавишу лучше добавлять.

### Текст на ручке

```lua
Hub:handleset("ESP: ON")      -- вместо ------J------
Hub:handleset(nil)            -- вернуть стандартный текст

-- например, показывать статус
Sec:NewToggle("ESP", "", function(on)
    Hub:handleset(on and "ESP: ON" or nil)
end)
```

Пока задан свой текст, надпись `------grab------` / `------J------` не показывается.

### Свои настройки в Settings

```lua
local mine = Hub.SettingsTab:NewSection("My settings")
mine:NewToggle("Notifications", "Показывать уведомления", function(on)
    notificationsEnabled = on
end)
mine:NewSlider("Volume", "", 100, 0, function(v) end)
```

### Несколько хабов

Хабы с разными именами живут одновременно (у каждого своя папка и своя ручка). `UI:Notify(...)`, `UI:Destroy()` и остальные «короткие» вызовы работают с **последним созданным**. Если нужен конкретный, зови метод у его переменной: `HubA:Destroy()`.

---

## FAQ и частые проблемы

**Нажимаю на элементы, ничего не происходит.**
По умолчанию кликать нужно **правой** кнопкой мыши, и мышь должна быть наведена на элемент. Можно переключиться на левую в `Settings → Click button`, но в играх, где ЛКМ что-то делает в мире, будут лишние срабатывания.

**Слайдер не двигается / колесо не прокручивает.**
Смотри на панель **спереди**: курсор должен быть над ней. Если камера в режиме блокировки мыши (shift lock / first person), положение курсора фиксировано в центре экрана, и слайдеры работать не будут.

**Не могу назначить клавишу `E`.**
Это сделано специально, как в исходном скрипте: `E` в `Hub.ForbiddenKeys`. Список можно заменить, см. [пример](#клавиша-которую-игрок-может-перенастроить).

**Панель потерялась / уехала.**
Нажми клавишу из `Grab UI bind` (по умолчанию `J`): панель прилетит к камере. Если включён `Only grab UI`, выключи его или тащи панель за ручку.

**Меню спряталось через `ToggleUI`, не могу вернуть.**
Для этого и нужна своя клавиша (пример выше) или вызов `Hub:ToggleUI(true)` из другого места кода.

**Русский текст показывается квадратиками.**
Все надписи библиотеки (Settings и т.д.) на английском. Если ставишь свои русские названия и они отображаются криво, проблема в шрифте `Gotham`: в Roblox поддержка символов у шрифтов разная. Пиши названия латиницей или проверь отображение кириллицы на нужном шрифте.

**Я создал цикл, а после закрытия он продолжает работать.**
Значит, он запущен мимо `Hub:Spawn` / `Hub:Connect`. Либо запускай через них, либо останавливай свой процесс в `callback(false)` у Toggle, либо проверяй `Hub.Alive` в цикле. Все три способа разобраны в [закрытии](#три-надёжных-способа-делать-процессы-под-toggle).

**Хочу удалить хаб из своего же кода.**
`Hub:Destroy()`. Безопасно вызывать хоть из callback'а кнопки, хоть из потока, и сколько угодно раз подряд.

**Как сменить размер окна?**
Третьим аргументом `CreateLib`: `UI.CreateLib("Hub", "DarkTheme", { Width = 1000, Height = 600 })`. Положение ручки и окна пересчитывается автоматически.

---

### Краткая шпаргалка

```lua
local UI  = loadstring(readfile("HubLib.lua"))()
local Hub = UI.CreateLib("Name", "DarkTheme")          -- окно + папка workspace.Name
local Tab = Hub:NewTab("Main")
local Sec = Tab:NewSection("Section")

Sec:NewButton     ("Name", "tip", function() end)
Sec:NewToggle     ("Name", "tip", function(on) end)
Sec:NewSlider     ("Name", "tip", max, min, function(v) end, step)
Sec:NewTextBox    ("Name", "tip", function(text) end)         -- на каждый символ
Sec:NewKeybind    ("Name", "tip", Enum.KeyCode.F, function() end)
Sec:NewDropdown   ("Name", "tip", {"a","b"}, function(item) end)
Sec:NewColorPicker("Name", "tip", Color3.new(1,1,1), function(c) end)
Sec:NewLabel      ("text")

Hub:Notify("Title", "Message", 4)
Hub:handleset("text on handle")
Hub:Spawn(fn)  Hub:Connect(sig, fn)  Hub:Delay(s, fn)  Hub:OnClose(fn)
Hub:Destroy()
```
