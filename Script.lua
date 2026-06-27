--[[
    Potassium UI Library v2.0
    iOS-Style Menu with Blur, Dynamic Island HUD
    Premium Executor UI
]]

local Potassium = {}
Potassium.__index = Potassium

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local Player = Players.LocalPlayer
local Mouse = Player:GetMouse()

-- ==================== УТИЛИТЫ ====================
local function Create(className, properties, children)
    local inst = Instance.new(className)
    for k, v in pairs(properties or {}) do
        inst[k] = v
    end
    for _, child in pairs(children or {}) do
        child.Parent = inst
    end
    return inst
end

local function Tween(obj, duration, props, style, direction)
    local tweenInfo = TweenInfo.new(
        duration,
        style or Enum.EasingStyle.Quint,
        direction or Enum.EasingDirection.Out
    )
    local tween = TweenService:Create(obj, tweenInfo, props)
    tween:Play()
    return tween
end

local function AddCorner(parent, radius)
    return Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 12),
        Parent = parent
    })
end

local function AddStroke(parent, color, thickness, transparency)
    return Create("UIStroke", {
        Color = color or Color3.fromRGB(255, 255, 255),
        Thickness = thickness or 1,
        Transparency = transparency or 0.85,
        Parent = parent
    })
end

local function AddPadding(parent, t, b, l, r)
    return Create("UIPadding", {
        PaddingTop = UDim.new(0, t or 8),
        PaddingBottom = UDim.new(0, b or 8),
        PaddingLeft = UDim.new(0, l or 12),
        PaddingRight = UDim.new(0, r or 12),
        Parent = parent
    })
end

local function Ripple(button, x, y)
    local ripple = Create("Frame", {
        Name = "Ripple",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, x, 0, y),
        Size = UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.7,
        Parent = button
    })
    AddCorner(ripple, 999)
    
    local maxSize = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2.5
    Tween(ripple, 0.6, {
        Size = UDim2.new(0, maxSize, 0, maxSize),
        BackgroundTransparency = 1
    })
    
    task.delay(0.6, function()
        ripple:Destroy()
    end)
end

-- ==================== THEME ====================
local Theme = {
    -- iOS Colors
    Background = Color3.fromRGB(28, 28, 30),
    BackgroundSecondary = Color3.fromRGB(44, 44, 46),
    BackgroundTertiary = Color3.fromRGB(58, 58, 60),
    
    Surface = Color3.fromRGB(36, 36, 38),
    SurfaceHover = Color3.fromRGB(48, 48, 50),
    
    AccentBlue = Color3.fromRGB(10, 132, 255),
    AccentGreen = Color3.fromRGB(48, 209, 88),
    AccentRed = Color3.fromRGB(255, 69, 58),
    AccentOrange = Color3.fromRGB(255, 159, 10),
    AccentPurple = Color3.fromRGB(175, 82, 222),
    AccentTeal = Color3.fromRGB(100, 210, 255),
    
    TextPrimary = Color3.fromRGB(255, 255, 255),
    TextSecondary = Color3.fromRGB(152, 152, 157),
    TextTertiary = Color3.fromRGB(99, 99, 102),
    
    Separator = Color3.fromRGB(56, 56, 58),
    
    ToggleOn = Color3.fromRGB(48, 209, 88),
    ToggleOff = Color3.fromRGB(56, 56, 58),
    ToggleKnob = Color3.fromRGB(255, 255, 255),
    
    SliderTrack = Color3.fromRGB(56, 56, 58),
    SliderFill = Color3.fromRGB(10, 132, 255),
    
    DynamicIsland = Color3.fromRGB(0, 0, 0),
    
    BlurSize = 24,
    AnimationSpeed = 0.35,
    FastAnimation = 0.2,
    SpringAnimation = 0.5,
}

-- ==================== MAIN LIBRARY ====================
function Potassium.new(config)
    local self = setmetatable({}, Potassium)
    
    config = config or {}
    self.Title = config.Title or "Potassium"
    self.Subtitle = config.Subtitle or "Premium Executor"
    self.Tabs = {}
    self.CurrentTab = nil
    self.Visible = false
    self.Minimized = false
    self.DynamicIsland = nil
    
    -- Основной ScreenGui
    self.ScreenGui = Create("ScreenGui", {
        Name = "PotassiumUI_" .. math.random(100000, 999999),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
    })
    
    -- Пробуем CoreGui, если нет - PlayerGui
    pcall(function()
        self.ScreenGui.Parent = CoreGui
    end)
    if not self.ScreenGui.Parent then
        self.ScreenGui.Parent = Player:WaitForChild("PlayerGui")
    end
    
    self:_CreateBlurEffect()
    self:_CreateDynamicIsland()
    self:_CreateMainFrame()
    self:_CreateNavigation()
    self:_SetupDragging()
    self:_SetupKeybind(config.ToggleKey or Enum.KeyCode.RightShift)
    
    -- Анимированное появление
    task.delay(0.5, function()
        self:Show()
    end)
    
    return self
end

-- ==================== BLUR EFFECT ====================
function Potassium:_CreateBlurEffect()
    -- Блюр только для меню (через ViewportFrame хак или BlurEffect)
    self.BlurEffect = Create("BlurEffect", {
        Name = "PotassiumBlur",
        Size = 0,
        Parent = game:GetService("Lighting")
    })
end

function Potassium:_SetBlur(enabled)
    Tween(self.BlurEffect, Theme.AnimationSpeed, {
        Size = enabled and Theme.BlurSize or 0
    })
end

-- ==================== DYNAMIC ISLAND ====================
function Potassium:_CreateDynamicIsland()
    local island = Create("Frame", {
        Name = "DynamicIsland",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, -60),
        Size = UDim2.new(0, 200, 0, 36),
        BackgroundColor3 = Theme.DynamicIsland,
        Parent = self.ScreenGui
    })
    AddCorner(island, 18)
    
    -- Глянцевый эффект
    local gloss = Create("Frame", {
        Name = "Gloss",
        Size = UDim2.new(1, 0, 0.5, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.95,
        Parent = island
    })
    AddCorner(gloss, 18)
    
    -- Иконка статуса (точка)
    local statusDot = Create("Frame", {
        Name = "StatusDot",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 14, 0.5, 0),
        Size = UDim2.new(0, 8, 0, 8),
        BackgroundColor3 = Theme.AccentGreen,
        Parent = island
    })
    AddCorner(statusDot, 4)
    
    -- Пульсация статусной точки
    task.spawn(function()
        while island and island.Parent do
            Tween(statusDot, 1, {BackgroundTransparency = 0.5}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(1)
            Tween(statusDot, 1, {BackgroundTransparency = 0}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(1)
        end
    end)
    
    -- Текст
    local titleLabel = Create("TextLabel", {
        Name = "Title",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, -60, 1, 0),
        BackgroundTransparency = 1,
        Text = self.Title,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Parent = island
    })
    
    -- FPS Counter справа
    local fpsLabel = Create("TextLabel", {
        Name = "FPS",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.new(0, 40, 1, 0),
        BackgroundTransparency = 1,
        Text = "60",
        TextColor3 = Theme.AccentGreen,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = island
    })
    
    -- FPS Updater
    local frameCount = 0
    local lastTime = tick()
    RunService.RenderStepped:Connect(function()
        frameCount = frameCount + 1
        local now = tick()
        if now - lastTime >= 1 then
            local fps = math.floor(frameCount / (now - lastTime))
            fpsLabel.Text = tostring(fps)
            
            if fps >= 50 then
                fpsLabel.TextColor3 = Theme.AccentGreen
            elseif fps >= 30 then
                fpsLabel.TextColor3 = Theme.AccentOrange
            else
                fpsLabel.TextColor3 = Theme.AccentRed
            end
            
            frameCount = 0
            lastTime = now
        end
    end)
    
    self.DynamicIsland = island
    self.DynamicIslandTitle = titleLabel
    self.DynamicIslandFPS = fpsLabel
    
    -- Появление Dynamic Island
    task.delay(0.3, function()
        Tween(island, 0.8, {
            Position = UDim2.new(0.5, 0, 0, 8)
        }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    end)
    
    -- Клик на Dynamic Island для toggle
    island.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            self:Toggle()
        end
    end)
end

function Potassium:NotifyIsland(text, duration, color)
    if not self.DynamicIsland then return end
    
    local island = self.DynamicIsland
    local originalSize = island.Size
    local originalTitle = self.DynamicIslandTitle.Text
    
    -- Expand
    Tween(island, 0.4, {
        Size = UDim2.new(0, 340, 0, 44)
    }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    
    self.DynamicIslandTitle.Text = text
    if color then
        self.DynamicIslandTitle.TextColor3 = color
    end
    
    task.delay(duration or 2, function()
        Tween(island, 0.4, {
            Size = originalSize
        }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        
        task.delay(0.2, function()
            self.DynamicIslandTitle.Text = originalTitle
            self.DynamicIslandTitle.TextColor3 = Theme.TextPrimary
        end)
    end)
end

-- ==================== MAIN FRAME ====================
function Potassium:_CreateMainFrame()
    -- Контейнер для блюра за меню
    -- Тень
    local shadow = Create("ImageLabel", {
        Name = "Shadow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 20),
        Size = UDim2.new(0, 620, 0, 440),
        BackgroundTransparency = 1,
        Image = "rbxassetid://6015897843",
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.4,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        Parent = self.ScreenGui
    })
    self.Shadow = shadow
    
    -- Основной фрейм
    local mainFrame = Create("Frame", {
        Name = "MainFrame",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 20),
        Size = UDim2.new(0, 580, 0, 400),
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 0.08,
        ClipsDescendants = true,
        Parent = self.ScreenGui
    })
    AddCorner(mainFrame, 16)
    AddStroke(mainFrame, Color3.fromRGB(255, 255, 255), 1, 0.92)
    
    self.MainFrame = mainFrame
    
    -- Внутренний блюр-эффект (имитация через полупрозрачные слои)
    local blurOverlay = Create("Frame", {
        Name = "BlurOverlay",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 0.15,
        ZIndex = 0,
        Parent = mainFrame
    })
    AddCorner(blurOverlay, 16)
    
    -- Градиент для глубины
    local gradient = Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(45, 45, 50)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(30, 30, 35)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 20, 25)),
        }),
        Rotation = 160,
        Parent = blurOverlay
    })
    
    -- Верхняя панель (Title Bar)
    local topBar = Create("Frame", {
        Name = "TopBar",
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = Theme.BackgroundSecondary,
        BackgroundTransparency = 0.3,
        Parent = mainFrame
    })
    
    local topBarCorner = Create("Frame", {
        Name = "TopBarBG",
        Size = UDim2.new(1, 0, 0, 52),
        Position = UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = Theme.BackgroundSecondary,
        BackgroundTransparency = 0.5,
        Parent = mainFrame
    })
    -- Только верхние углы скруглены
    AddCorner(topBarCorner, 16)
    
    local bottomCover = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 16),
        Position = UDim2.new(0, 0, 1, -16),
        BackgroundColor3 = Theme.BackgroundSecondary,
        BackgroundTransparency = 0.5,
        Parent = topBarCorner
    })
    
    -- Separator
    local separator = Create("Frame", {
        Size = UDim2.new(1, -24, 0, 1),
        Position = UDim2.new(0, 12, 0, 51),
        AnchorPoint = Vector2.new(0, 0),
        BackgroundColor3 = Theme.Separator,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Parent = mainFrame
    })
    
    -- Заголовок
    local titleLabel = Create("TextLabel", {
        Name = "Title",
        Position = UDim2.new(0, 18, 0, 0),
        Size = UDim2.new(0.5, 0, 0, 52),
        BackgroundTransparency = 1,
        Text = self.Title,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
        Parent = mainFrame
    })
    
    -- Подзаголовок
    local subtitleLabel = Create("TextLabel", {
        Name = "Subtitle",
        Position = UDim2.new(0, 18, 0, 22),
        Size = UDim2.new(0.5, 0, 0, 30),
        BackgroundTransparency = 1,
        Text = self.Subtitle,
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
        Parent = mainFrame
    })
    
    -- Кнопка закрытия (iOS style)
    local closeBtn = Create("TextButton", {
        Name = "CloseBtn",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0, 26),
        Size = UDim2.new(0, 28, 0, 28),
        BackgroundColor3 = Theme.BackgroundTertiary,
        BackgroundTransparency = 0.3,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
        Parent = mainFrame
    })
    AddCorner(closeBtn, 14)
    
    local closeIcon = Create("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "✕",
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        ZIndex = 6,
        Parent = closeBtn
    })
    
    closeBtn.MouseEnter:Connect(function()
        Tween(closeBtn, 0.2, {BackgroundColor3 = Theme.AccentRed, BackgroundTransparency = 0})
        Tween(closeIcon, 0.2, {TextColor3 = Theme.TextPrimary})
    end)
    closeBtn.MouseLeave:Connect(function()
        Tween(closeBtn, 0.2, {BackgroundColor3 = Theme.BackgroundTertiary, BackgroundTransparency = 0.3})
        Tween(closeIcon, 0.2, {TextColor3 = Theme.TextSecondary})
    end)
    closeBtn.MouseButton1Click:Connect(function()
        self:Hide()
    end)
    
    -- Minimize button
    local minBtn = Create("TextButton", {
        Name = "MinBtn",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -48, 0, 26),
        Size = UDim2.new(0, 28, 0, 28),
        BackgroundColor3 = Theme.BackgroundTertiary,
        BackgroundTransparency = 0.3,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
        Parent = mainFrame
    })
    AddCorner(minBtn, 14)
    
    local minIcon = Create("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "─",
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        ZIndex = 6,
        Parent = minBtn
    })
    
    minBtn.MouseEnter:Connect(function()
        Tween(minBtn, 0.2, {BackgroundColor3 = Theme.AccentOrange, BackgroundTransparency = 0})
        Tween(minIcon, 0.2, {TextColor3 = Theme.TextPrimary})
    end)
    minBtn.MouseLeave:Connect(function()
        Tween(minBtn, 0.2, {BackgroundColor3 = Theme.BackgroundTertiary, BackgroundTransparency = 0.3})
        Tween(minIcon, 0.2, {TextColor3 = Theme.TextSecondary})
    end)
    minBtn.MouseButton1Click:Connect(function()
        self:Hide()
    end)
    
    -- Content Area
    local contentArea = Create("Frame", {
        Name = "ContentArea",
        Position = UDim2.new(0, 0, 0, 52),
        Size = UDim2.new(1, 0, 1, -52),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = mainFrame
    })
    self.ContentArea = contentArea
    
    -- Масштаб при появлении
    mainFrame.Size = UDim2.new(0, 580, 0, 400)
    mainFrame.BackgroundTransparency = 1
    shadow.ImageTransparency = 1
end

-- ==================== NAVIGATION (Tab Bar) ====================
function Potassium:_CreateNavigation()
    -- Левая панель навигации (iOS sidebar style)
    local navPanel = Create("Frame", {
        Name = "NavPanel",
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(0, 150, 1, 0),
        BackgroundColor3 = Theme.BackgroundSecondary,
        BackgroundTransparency = 0.5,
        Parent = self.ContentArea
    })
    
    -- Separator line
    local navSep = Create("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 8),
        Size = UDim2.new(0, 1, 1, -16),
        BackgroundColor3 = Theme.Separator,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Parent = navPanel
    })
    
    local navScroll = Create("ScrollingFrame", {
        Name = "NavScroll",
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, -1, 1, 0),
        BackgroundTransparency = 1,
        ScrollBarThickness = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Parent = navPanel
    })
    AddPadding(navScroll, 8, 8, 8, 8)
    
    local navLayout = Create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
        Parent = navScroll
    })
    
    self.NavPanel = navPanel
    self.NavScroll = navScroll
    
    -- Контент справа
    local pageContainer = Create("Frame", {
        Name = "PageContainer",
        Position = UDim2.new(0, 150, 0, 0),
        Size = UDim2.new(1, -150, 1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = self.ContentArea
    })
    self.PageContainer = pageContainer
end

-- ==================== TAB ====================
function Potassium:AddTab(config)
    config = config or {}
    local tabName = config.Name or "Tab"
    local tabIcon = config.Icon or "⚙️"
    local tabOrder = #self.Tabs + 1
    
    local tab = {
        Name = tabName,
        Button = nil,
        Page = nil,
        Sections = {}
    }
    
    -- Кнопка навигации
    local navBtn = Create("TextButton", {
        Name = tabName .. "_NavBtn",
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Theme.AccentBlue,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = tabOrder,
        Parent = self.NavScroll
    })
    AddCorner(navBtn, 10)
    
    -- Icon
    local iconLabel = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 10, 0.5, 0),
        Size = UDim2.new(0, 20, 0, 20),
        BackgroundTransparency = 1,
        Text = tabIcon,
        TextSize = 14,
        Font = Enum.Font.GothamBold,
        TextColor3 = Theme.TextSecondary,
        Parent = navBtn
    })
    
    -- Tab Name
    local nameLabel = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 34, 0.5, 0),
        Size = UDim2.new(1, -44, 1, 0),
        BackgroundTransparency = 1,
        Text = tabName,
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = navBtn
    })
    
    tab.Button = navBtn
    tab.IconLabel = iconLabel
    tab.NameLabel = nameLabel
    
    -- Страница
    local page = Create("ScrollingFrame", {
        Name = tabName .. "_Page",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.TextTertiary,
        ScrollBarImageTransparency = 0.5,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = self.PageContainer
    })
    AddPadding(page, 12, 12, 14, 14)
    
    local pageLayout = Create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 10),
        Parent = page
    })
    
    tab.Page = page
    
    -- Hover и Click эффекты
    navBtn.MouseEnter:Connect(function()
        if self.CurrentTab ~= tab then
            Tween(navBtn, 0.2, {BackgroundTransparency = 0.85})
        end
    end)
    navBtn.MouseLeave:Connect(function()
        if self.CurrentTab ~= tab then
            Tween(navBtn, 0.2, {BackgroundTransparency = 1})
        end
    end)
    navBtn.MouseButton1Click:Connect(function()
        self:_SelectTab(tab)
    end)
    
    table.insert(self.Tabs, tab)
    
    -- Автовыбор первого таба
    if #self.Tabs == 1 then
        self:_SelectTab(tab)
    end
    
    -- Возвращаем объект секции для добавления элементов
    local tabAPI = {}
    setmetatable(tabAPI, {__index = tab})
    
    function tabAPI:AddSection(sectionConfig)
        return Potassium._AddSection(Potassium, tab, sectionConfig)
    end
    
    return tabAPI
end

function Potassium:_SelectTab(tab)
    if self.CurrentTab == tab then return end
    
    -- Деактивируем предыдущий
    if self.CurrentTab then
        local prev = self.CurrentTab
        Tween(prev.Button, Theme.FastAnimation, {BackgroundTransparency = 1})
        Tween(prev.IconLabel, Theme.FastAnimation, {TextColor3 = Theme.TextSecondary})
        Tween(prev.NameLabel, Theme.FastAnimation, {TextColor3 = Theme.TextSecondary})
        
        -- Fade out
        Tween(prev.Page, 0.15, {})
        prev.Page.Visible = false
    end
    
    -- Активируем новый
    self.CurrentTab = tab
    Tween(tab.Button, Theme.FastAnimation, {BackgroundTransparency = 0.15})
    Tween(tab.IconLabel, Theme.FastAnimation, {TextColor3 = Theme.TextPrimary})
    Tween(tab.NameLabel, Theme.FastAnimation, {TextColor3 = Theme.TextPrimary})
    
    tab.Page.Visible = true
    
    -- Анимация контента появления
    for _, child in pairs(tab.Page:GetChildren()) do
        if child:IsA("Frame") then
            child.BackgroundTransparency = 1
            local targetTransparency = child:GetAttribute("TargetTransparency") or 0.4
            Tween(child, 0.3, {BackgroundTransparency = targetTransparency})
        end
    end
end

-- ==================== SECTION ====================
function Potassium:_AddSection(tab, config)
    config = config or {}
    local sectionName = config.Name or "Section"
    local order = #tab.Sections + 1
    
    local section = {}
    
    -- Section Header
    local sectionHeader = Create("TextLabel", {
        Name = sectionName .. "_Header",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        Text = string.upper(sectionName),
        TextColor3 = Theme.TextTertiary,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = order * 100,
        Parent = tab.Page
    })
    AddPadding(sectionHeader, 8, 0, 4, 0)
    
    -- Section Container (iOS grouped style)
    local sectionFrame = Create("Frame", {
        Name = sectionName .. "_Frame",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.4,
        LayoutOrder = order * 100 + 1,
        Parent = tab.Page
    })
    AddCorner(sectionFrame, 14)
    sectionFrame:SetAttribute("TargetTransparency", 0.4)
    
    local sectionLayout = Create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 0),
        Parent = sectionFrame
    })
    
    section.Frame = sectionFrame
    section.ItemCount = 0
    
    table.insert(tab.Sections, section)
    
    -- API
    local sectionAPI = {}
    
    function sectionAPI:AddToggle(toggleConfig)
        return Potassium._CreateToggle(Potassium, section, toggleConfig)
    end
    
    function sectionAPI:AddSlider(sliderConfig)
        return Potassium._CreateSlider(Potassium, section, sliderConfig)
    end
    
    function sectionAPI:AddButton(btnConfig)
        return Potassium._CreateButton(Potassium, section, btnConfig)
    end
    
    function sectionAPI:AddDropdown(ddConfig)
        return Potassium._CreateDropdown(Potassium, section, ddConfig)
    end
    
    function sectionAPI:AddInput(inputConfig)
        return Potassium._CreateInput(Potassium, section, inputConfig)
    end
    
    function sectionAPI:AddKeybind(kbConfig)
        return Potassium._CreateKeybind(Potassium, section, kbConfig)
    end
    
    function sectionAPI:AddLabel(labelConfig)
        return Potassium._CreateLabel(Potassium, section, labelConfig)
    end
    
    function sectionAPI:AddColorPicker(cpConfig)
        return Potassium._CreateColorPicker(Potassium, section, cpConfig)
    end
    
    return sectionAPI
end

-- Helper: создать separator в секции
function Potassium:_AddSeparator(section)
    if section.ItemCount > 0 then
        local sep = Create("Frame", {
            Name = "Sep_" .. section.ItemCount,
            Size = UDim2.new(1, -28, 0, 1),
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 0),
            BackgroundColor3 = Theme.Separator,
            BackgroundTransparency = 0.6,
            BorderSizePixel = 0,
            LayoutOrder = section.ItemCount * 10 + 5,
            Parent = section.Frame
        })
        -- Центрирование separator
        local sepContainer = Create("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundTransparency = 1,
            LayoutOrder = section.ItemCount * 10 + 5,
            Parent = section.Frame
        })
        local sepLine = Create("Frame", {
            Size = UDim2.new(1, -28, 0, 1),
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 0),
            BackgroundColor3 = Theme.Separator,
            BackgroundTransparency = 0.6,
            BorderSizePixel = 0,
            Parent = sepContainer
        })
        return sepContainer
    end
end

-- ==================== TOGGLE (iOS Style) ====================
function Potassium:_CreateToggle(section, config)
    config = config or {}
    local name = config.Name or "Toggle"
    local description = config.Description or nil
    local default = config.Default or false
    local callback = config.Callback or function() end
    
    self:_AddSeparator(section)
    section.ItemCount = section.ItemCount + 1
    
    local itemHeight = description and 58 or 44
    
    local container = Create("Frame", {
        Name = name .. "_Toggle",
        Size = UDim2.new(1, 0, 0, itemHeight),
        BackgroundTransparency = 1,
        LayoutOrder = section.ItemCount * 10,
        Parent = section.Frame
    })
    AddPadding(container, 0, 0, 16, 16)
    
    -- Label
    local label = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0, description and 15 or itemHeight/2),
        Size = UDim2.new(1, -70, 0, 20),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = container
    })
    
    -- Description
    if description then
        local descLabel = Create("TextLabel", {
            AnchorPoint = Vector2.new(0, 0),
            Position = UDim2.new(0, 0, 0, 28),
            Size = UDim2.new(1, -70, 0, 20),
            BackgroundTransparency = 1,
            Text = description,
            TextColor3 = Theme.TextTertiary,
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = container
        })
    end
    
    -- iOS Toggle Switch
    local toggleBG = Create("Frame", {
        Name = "ToggleBG",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.new(0, 51, 0, 31),
        BackgroundColor3 = default and Theme.ToggleOn or Theme.ToggleOff,
        Parent = container
    })
    AddCorner(toggleBG, 16)
    
    -- Inner shadow для OFF state
    local innerShadow = Create("Frame", {
        Name = "InnerShadow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(1, -4, 1, -4),
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = default and 1 or 0,
        Parent = toggleBG
    })
    AddCorner(innerShadow, 14)
    
    -- Knob
    local knob = Create("Frame", {
        Name = "Knob",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, default and 22 or 2, 0.5, 0),
        Size = UDim2.new(0, 27, 0, 27),
        BackgroundColor3 = Theme.ToggleKnob,
        Parent = toggleBG
    })
    AddCorner(knob, 14)
    
    -- Knob shadow
    Create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 1),
        Size = UDim2.new(1, 6, 1, 6),
        BackgroundTransparency = 1,
        Image = "rbxassetid://6015897843",
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.75,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = knob
    })
    
    local state = default
    
    -- Click handler
    local clickArea = Create("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        Parent = container
    })
    
    local function updateToggle(newState, animate)
        state = newState
        local duration = animate and 0.3 or 0
        
        if state then
            Tween(toggleBG, duration, {BackgroundColor3 = Theme.ToggleOn}, Enum.EasingStyle.Quint)
            Tween(innerShadow, duration, {BackgroundTransparency = 1}, Enum.EasingStyle.Quint)
            Tween(knob, duration, {Position = UDim2.new(0, 22, 0.5, 0)}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            
            -- Stretch effect
            if animate then
                Tween(knob, 0.15, {Size = UDim2.new(0, 31, 0, 27)}, Enum.EasingStyle.Quint)
                task.delay(0.15, function()
                    Tween(knob, 0.2, {Size = UDim2.new(0, 27, 0, 27)}, Enum.EasingStyle.Back)
                end)
            end
        else
            Tween(toggleBG, duration, {BackgroundColor3 = Theme.ToggleOff}, Enum.EasingStyle.Quint)
            Tween(innerShadow, duration, {BackgroundTransparency = 0}, Enum.EasingStyle.Quint)
            Tween(knob, duration, {Position = UDim2.new(0, 2, 0.5, 0)}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            
            if animate then
                Tween(knob, 0.15, {Size = UDim2.new(0, 31, 0, 27)}, Enum.EasingStyle.Quint)
                task.delay(0.15, function()
                    Tween(knob, 0.2, {Size = UDim2.new(0, 27, 0, 27)}, Enum.EasingStyle.Back)
                end)
            end
        end
        
        callback(state)
    end
    
    clickArea.MouseButton1Click:Connect(function()
        updateToggle(not state, true)
    end)
    
    -- Hover effect
    clickArea.MouseEnter:Connect(function()
        Tween(container, 0.15, {BackgroundTransparency = 0.9})
        container.BackgroundColor3 = Theme.SurfaceHover
    end)
    clickArea.MouseLeave:Connect(function()
        Tween(container, 0.15, {BackgroundTransparency = 1})
    end)
    
    -- Initial state
    if default then
        updateToggle(true, false)
    end
    
    -- Return API
    local toggleAPI = {}
    function toggleAPI:Set(value)
        updateToggle(value, true)
    end
    function toggleAPI:Get()
        return state
    end
    
    return toggleAPI
end

-- ==================== SLIDER (iOS Style) ====================
function Potassium:_CreateSlider(section, config)
    config = config or {}
    local name = config.Name or "Slider"
    local min = config.Min or 0
    local max = config.Max or 100
    local default = config.Default or min
    local increment = config.Increment or 1
    local suffix = config.Suffix or ""
    local callback = config.Callback or function() end
    
    self:_AddSeparator(section)
    section.ItemCount = section.ItemCount + 1
    
    local container = Create("Frame", {
        Name = name .. "_Slider",
        Size = UDim2.new(1, 0, 0, 62),
        BackgroundTransparency = 1,
        LayoutOrder = section.ItemCount * 10,
        Parent = section.Frame
    })
    AddPadding(container, 8, 8, 16, 16)
    
    -- Top row: name and value
    local nameLabel = Create("TextLabel", {
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(0.7, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = container
    })
    
    local valueLabel = Create("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.new(0.3, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = tostring(default) .. suffix,
        TextColor3 = Theme.AccentBlue,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = container
    })
    
    -- Slider track
    local trackContainer = Create("Frame", {
        Position = UDim2.new(0, 0, 0, 28),
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Parent = container
    })
    
    local track = Create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = Theme.SliderTrack,
        Parent = trackContainer
    })
    AddCorner(track, 3)
    
    -- Fill
    local fillPercent = (default - min) / (max - min)
    local fill = Create("Frame", {
        Size = UDim2.new(fillPercent, 0, 1, 0),
        BackgroundColor3 = Theme.SliderFill,
        Parent = track
    })
    AddCorner(fill, 3)
    
    -- Knob
    local knob = Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(fillPercent, 0, 0.5, 0),
        Size = UDim2.new(0, 22, 0, 22),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex = 3,
        Parent = trackContainer
    })
    AddCorner(knob, 11)
    
    -- Knob shadow
    Create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 1),
        Size = UDim2.new(1, 8, 1, 8),
        BackgroundTransparency = 1,
        Image = "rbxassetid://6015897843",
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.7,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 2,
        Parent = knob
    })
    
    local value = default
    local dragging = false
    
    local function updateSlider(percent)
        percent = math.clamp(percent, 0, 1)
        
        local rawValue = min + (max - min) * percent
        value = math.floor(rawValue / increment + 0.5) * increment
        value = math.clamp(value, min, max)
        
        local displayPercent = (value - min) / (max - min)
        
        Tween(fill, 0.05, {Size = UDim2.new(displayPercent, 0, 1, 0)})
        Tween(knob, 0.05, {Position = UDim2.new(displayPercent, 0, 0.5, 0)})
        valueLabel.Text = tostring(value) .. suffix
        
        callback(value)
    end
    
    trackContainer.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            -- Enlarge knob
            Tween(knob, 0.2, {Size = UDim2.new(0, 26, 0, 26)}, Enum.EasingStyle.Back)
            
            local percent = (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X
            updateSlider(percent)
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local percent = (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X
            updateSlider(percent)
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
            Tween(knob, 0.3, {Size = UDim2.new(0, 22, 0, 22)}, Enum.EasingStyle.Back)
        end
    end)
    
    -- API
    local sliderAPI = {}
    function sliderAPI:Set(val)
        local percent = (val - min) / (max - min)
        updateSlider(percent)
    end
    function sliderAPI:Get()
        return value
    end
    
    return sliderAPI
end

-- ==================== BUTTON (iOS Style) ====================
function Potassium:_CreateButton(section, config)
    config = config or {}
    local name = config.Name or "Button"
    local description = config.Description or nil
    local callback = config.Callback or function() end
    
    self:_AddSeparator(section)
    section.ItemCount = section.ItemCount + 1
    
    local itemHeight = description and 58 or 44
    
    local container = Create("Frame", {
        Name = name .. "_Button",
        Size = UDim2.new(1, 0, 0, itemHeight),
        BackgroundTransparency = 1,
        LayoutOrder = section.ItemCount * 10,
        Parent = section.Frame
    })
    AddPadding(container, 0, 0, 16, 16)
    
    -- Label
    local label = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0, description and 15 or itemHeight/2),
        Size = UDim2.new(1, -30, 0, 20),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.AccentBlue,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = container
    })
    
    if description then
        Create("TextLabel", {
            Position = UDim2.new(0, 0, 0, 28),
            Size = UDim2.new(1, -30, 0, 20),
            BackgroundTransparency = 1,
            Text = description,
            TextColor3 = Theme.TextTertiary,
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = container
        })
    end
    
    -- Chevron
    local chevron = Create("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.new(0, 20, 0, 20),
        BackgroundTransparency = 1,
        Text = "›",
        TextColor3 = Theme.TextTertiary,
        Font = Enum.Font.GothamBold,
        TextSize = 20,
        Parent = container
    })
    
    local btn = Create("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 5,
        Parent = container
    })
    
    btn.MouseButton1Click:Connect(function()
        -- Flash effect
        container.BackgroundColor3 = Theme.SurfaceHover
        Tween(container, 0.05, {BackgroundTransparency = 0.5})
        task.delay(0.1, function()
            Tween(container, 0.2, {BackgroundTransparency = 1})
        end)
        callback()
    end)
    
    btn.MouseEnter:Connect(function()
        Tween(container, 0.15, {BackgroundTransparency = 0.85})
        container.BackgroundColor3 = Theme.SurfaceHover
    end)
    btn.MouseLeave:Connect(function()
        Tween(container, 0.15, {BackgroundTransparency = 1})
    end)
end

-- ==================== DROPDOWN (iOS Style) ====================
function Potassium:_CreateDropdown(section, config)
    config = config or {}
    local name = config.Name or "Dropdown"
    local options = config.Options or {"Option 1", "Option 2", "Option 3"}
    local default = config.Default or options[1]
    local callback = config.Callback or function() end
    
    self:_AddSeparator(section)
    section.ItemCount = section.ItemCount + 1
    
    local isOpen = false
    
    local container = Create("Frame", {
        Name = name .. "_Dropdown",
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        LayoutOrder = section.ItemCount * 10,
        Parent = section.Frame
    })
    
    -- Header
    local header = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        Parent = container
    })
    AddPadding(header, 0, 0, 16, 16)
    
    local nameLabel = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0.5, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = header
    })
    
    -- Selected value badge
    local valueBadge = Create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.new(0, 0, 0, 28),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.BackgroundTertiary,
        BackgroundTransparency = 0.3,
        Parent = header
    })
    AddCorner(valueBadge, 8)
    AddPadding(valueBadge, 0, 0, 10, 10)
    
    local valueText = Create("TextLabel", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = default or "Select",
        TextColor3 = Theme.AccentBlue,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        Parent = valueBadge
    })
    
    local chevron = Create("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 18, 0.5, 0),
        Size = UDim2.new(0, 14, 0, 14),
        BackgroundTransparency = 1,
        Text = "▾",
        TextColor3 = Theme.TextTertiary,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        Rotation = 0,
        Parent = valueBadge
    })
    
    -- Options container
    local optionsContainer = Create("Frame", {
        Position = UDim2.new(0, 0, 0, 44),
        Size = UDim2.new(1, 0, 0, #options * 36 + 8),
        BackgroundTransparency = 1,
        Parent = container
    })
    AddPadding(optionsContainer, 4, 4, 16, 16)
    
    local optLayout = Create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
        Parent = optionsContainer
    })
    
    local selectedValue = default
    local optionButtons = {}
    
    for i, opt in ipairs(options) do
        local optBtn = Create("TextButton", {
            Name = opt,
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = (opt == selectedValue) and Theme.AccentBlue or Theme.BackgroundTertiary,
            BackgroundTransparency = (opt == selectedValue) and 0.2 or 0.6,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = i,
            Parent = optionsContainer
        })
        AddCorner(optBtn, 8)
        
        local optLabel = Create("TextLabel", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0),
            Size = UDim2.new(1, -40, 1, 0),
            BackgroundTransparency = 1,
            Text = opt,
            TextColor3 = (opt == selectedValue) and Theme.TextPrimary or Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = optBtn
        })
        
        -- Checkmark
        local check = Create("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.new(0, 16, 0, 16),
            BackgroundTransparency = 1,
            Text = (opt == selectedValue) and "✓" or "",
            TextColor3 = Theme.AccentBlue,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            Parent = optBtn
        })
        
        optionButtons[opt] = {Button = optBtn, Label = optLabel, Check = check}
        
        optBtn.MouseEnter:Connect(function()
            if opt ~= selectedValue then
                Tween(optBtn, 0.15, {BackgroundTransparency = 0.4})
            end
        end)
        optBtn.MouseLeave:Connect(function()
            if opt ~= selectedValue then
                Tween(optBtn, 0.15, {BackgroundTransparency = 0.6})
            end
        end)
        
        optBtn.MouseButton1Click:Connect(function()
            -- Deselect old
            if optionButtons[selectedValue] then
                local old = optionButtons[selectedValue]
                Tween(old.Button, 0.2, {BackgroundColor3 = Theme.BackgroundTertiary, BackgroundTransparency = 0.6})
                Tween(old.Label, 0.2, {TextColor3 = Theme.TextSecondary})
                old.Check.Text = ""
            end
            
            -- Select new
            selectedValue = opt
            valueText.Text = opt
            Tween(optBtn, 0.2, {BackgroundColor3 = Theme.AccentBlue, BackgroundTransparency = 0.2})
            Tween(optLabel, 0.2, {TextColor3 = Theme.TextPrimary})
            check.Text = "✓"
            
            callback(opt)
            
            -- Close dropdown
            task.delay(0.15, function()
                isOpen = false
                Tween(container, 0.3, {Size = UDim2.new(1, 0, 0, 44)}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
                Tween(chevron, 0.3, {Rotation = 0})
            end)
        end)
    end
    
    -- Toggle dropdown
    local headerBtn = Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 5,
        Parent = container
    })
    
    headerBtn.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        if isOpen then
            local totalHeight = 44 + #options * 36 + 12
            Tween(container, 0.35, {Size = UDim2.new(1, 0, 0, totalHeight)}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            Tween(chevron, 0.3, {Rotation = 180})
        else
            Tween(container, 0.3, {Size = UDim2.new(1, 0, 0, 44)}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
            Tween(chevron, 0.3, {Rotation = 0})
        end
    end)
    
    -- API
    local ddAPI = {}
    function ddAPI:Set(val)
        if optionButtons[val] then
            optionButtons[val].Button.MouseButton1Click:Fire()
        end
    end
    function ddAPI:Get()
        return selectedValue
    end
    function ddAPI:Refresh(newOptions)
        -- можно расширить
    end
    
    return ddAPI
end

-- ==================== INPUT (iOS Style) ====================
function Potassium:_CreateInput(section, config)
    config = config or {}
    local name = config.Name or "Input"
    local placeholder = config.Placeholder or "Enter text..."
    local default = config.Default or ""
    local callback = config.Callback or function() end
    
    self:_AddSeparator(section)
    section.ItemCount = section.ItemCount + 1
    
    local container = Create("Frame", {
        Name = name .. "_Input",
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        LayoutOrder = section.ItemCount * 10,
        Parent = section.Frame
    })
    AddPadding(container, 0, 0, 16, 16)
    
    local nameLabel = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 0, 0, 20),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = container
    })
    
    local inputBox = Create("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.new(0.5, 0, 0, 30),
        BackgroundColor3 = Theme.BackgroundTertiary,
        BackgroundTransparency = 0.4,
        Text = default,
        PlaceholderText = placeholder,
        PlaceholderColor3 = Theme.TextTertiary,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        ClearTextOnFocus = false,
        Parent = container
    })
    AddCorner(inputBox, 8)
    AddPadding(inputBox, 0, 0, 10, 10)
    
    inputBox.Focused:Connect(function()
        Tween(inputBox, 0.2, {BackgroundTransparency = 0.2})
        AddStroke(inputBox, Theme.AccentBlue, 1.5, 0.3)
    end)
    
    inputBox.FocusLost:Connect(function(enterPressed)
        Tween(inputBox, 0.2, {BackgroundTransparency = 0.4})
        for _, child in pairs(inputBox:GetChildren()) do
            if child:IsA("UIStroke") then
                Tween(child, 0.2, {Transparency = 1})
                task.delay(0.2, function() child:Destroy() end)
            end
        end
        if enterPressed then
            callback(inputBox.Text)
        end
    end)
    
    local inputAPI = {}
    function inputAPI:Set(val)
        inputBox.Text = val
    end
    function inputAPI:Get()
        return inputBox.Text
    end
    
    return inputAPI
end

-- ==================== KEYBIND (iOS Style) ====================
function Potassium:_CreateKeybind(section, config)
    config = config or {}
    local name = config.Name or "Keybind"
    local default = config.Default or Enum.KeyCode.Unknown
    local callback = config.Callback or function() end
    
    self:_AddSeparator(section)
    section.ItemCount = section.ItemCount + 1
    
    local container = Create("Frame", {
        Name = name .. "_Keybind",
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        LayoutOrder = section.ItemCount * 10,
        Parent = section.Frame
    })
    AddPadding(container, 0, 0, 16, 16)
    
    local nameLabel = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0.6, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = container
    })
    
    local keyBadge = Create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.new(0, 0, 0, 28),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.BackgroundTertiary,
        BackgroundTransparency = 0.3,
        Text = "",
        AutoButtonColor = false,
        Parent = container
    })
    AddCorner(keyBadge, 8)
    AddPadding(keyBadge, 0, 0, 12, 12)
    
    local keyText = Create("TextLabel", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = default ~= Enum.KeyCode.Unknown and default.Name or "None",
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        Parent = keyBadge
    })
    
    local currentKey = default
    local listening = false
    
    keyBadge.MouseButton1Click:Connect(function()
        if listening then return end
        listening = true
        keyText.Text = "..."
        Tween(keyBadge, 0.2, {BackgroundColor3 = Theme.AccentBlue, BackgroundTransparency = 0.2})
        Tween(keyText, 0.2, {TextColor3 = Theme.TextPrimary})
        
        local conn
        conn = UserInputService.InputBegan:Connect(function(input, gpe)
            if input.UserInputType == Enum.UserInputType.Keyboard then
                currentKey = input.KeyCode
                keyText.Text = input.KeyCode.Name
                listening = false
                conn:Disconnect()
                
                Tween(keyBadge, 0.2, {BackgroundColor3 = Theme.BackgroundTertiary, BackgroundTransparency = 0.3})
                Tween(keyText, 0.2, {TextColor3 = Theme.TextSecondary})
                
                callback(currentKey)
            end
        end)
    end)
    
    -- Bind detection
    UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == currentKey and not listening then
            -- Trigger callback
        end
    end)
    
    local kbAPI = {}
    function kbAPI:Set(key)
        currentKey = key
        keyText.Text = key.Name
    end
    function kbAPI:Get()
        return currentKey
    end
    
    return kbAPI
end

-- ==================== LABEL ====================
function Potassium:_CreateLabel(section, config)
    config = config or {}
    local text = config.Text or "Label"
    
    self:_AddSeparator(section)
    section.ItemCount = section.ItemCount + 1
    
    local container = Create("Frame", {
        Name = "Label",
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundTransparency = 1,
        LayoutOrder = section.ItemCount * 10,
        Parent = section.Frame
    })
    AddPadding(container, 0, 0, 16, 16)
    
    local label = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = container
    })
    
    local labelAPI = {}
    function labelAPI:Set(newText)
        label.Text = newText
    end
    
    return labelAPI
end

-- ==================== COLOR PICKER (iOS Style) ====================
function Potassium:_CreateColorPicker(section, config)
    config = config or {}
    local name = config.Name or "Color"
    local default = config.Default or Color3.fromRGB(255, 0, 0)
    local callback = config.Callback or function() end
    
    self:_AddSeparator(section)
    section.ItemCount = section.ItemCount + 1
    
    local isOpen = false
    
    local container = Create("Frame", {
        Name = name .. "_ColorPicker",
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        LayoutOrder = section.ItemCount * 10,
        Parent = section.Frame
    })
    
    -- Header
    local header = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        Parent = container
    })
    AddPadding(header, 0, 0, 16, 16)
    
    local nameLabel = Create("TextLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0.6, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = header
    })
    
    -- Color preview circle
    local preview = Create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.new(0, 28, 0, 28),
        BackgroundColor3 = default,
        Parent = header
    })
    AddCorner(preview, 14)
    AddStroke(preview, Color3.fromRGB(255, 255, 255), 2, 0.85)
    
    -- Color picker area
    local pickerArea = Create("Frame", {
        Position = UDim2.new(0, 16, 0, 50),
        Size = UDim2.new(1, -32, 0, 120),
        BackgroundTransparency = 1,
        Parent = container
    })
    
    -- Hue slider
    local hueSlider = Create("Frame", {
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        Parent = pickerArea
    })
    AddCorner(hueSlider, 10)
    
    -- Rainbow gradient for hue
    local hueGradient = Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(0.167, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(0.333, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(0.667, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(0.833, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
        }),
        Parent = hueSlider
    })
    
    local hueKnob = Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 24, 0, 24),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex = 3,
        Parent = hueSlider
    })
    AddCorner(hueKnob, 12)
    AddStroke(hueKnob, Color3.fromRGB(200, 200, 200), 1.5, 0.3)
    
    -- Saturation-Value picker
    local svPicker = Create("Frame", {
        Position = UDim2.new(0, 0, 0, 28),
        Size = UDim2.new(1, 0, 0, 85),
        BackgroundColor3 = Color3.fromRGB(255, 0, 0),
        Parent = pickerArea
    })
    AddCorner(svPicker, 8)
    
    -- White gradient overlay
    local whiteOverlay = Create("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        Parent = svPicker
    })
    AddCorner(whiteOverlay, 8)
    Create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = whiteOverlay
    })
    
    -- Black gradient overlay
    local blackOverlay = Create("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        Parent = svPicker
    })
    AddCorner(blackOverlay, 8)
    Create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0),
        }),
        Rotation = 90,
        Parent = blackOverlay
    })
    
    -- SV Cursor
    local svCursor = Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.new(0, 18, 0, 18),
        BackgroundTransparency = 1,
        ZIndex = 5,
        Parent = svPicker
    })
    AddCorner(svCursor, 9)
    AddStroke(svCursor, Color3.fromRGB(255, 255, 255), 2, 0)
    
    local h, s, v = Color3.toHSV(default)
    local currentColor = default
    
    local function updateColor()
        currentColor = Color3.fromHSV(h, s, v)
        preview.BackgroundColor3 = currentColor
        svPicker.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        callback(currentColor)
    end
    
    -- Hue drag
    local hueDragging = false
    hueSlider.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            hueDragging = true
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if hueDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            h = math.clamp((input.Position.X - hueSlider.AbsolutePosition.X) / hueSlider.AbsoluteSize.X, 0, 1)
            hueKnob.Position = UDim2.new(h, 0, 0.5, 0)
            updateColor()
        end
    end)
    
    -- SV drag
    local svDragging = false
    svPicker.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            svDragging = true
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if svDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            s = math.clamp((input.Position.X - svPicker.AbsolutePosition.X) / svPicker.AbsoluteSize.X, 0, 1)
            v = 1 - math.clamp((input.Position.Y - svPicker.AbsolutePosition.Y) / svPicker.AbsoluteSize.Y, 0, 1)
            svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
            updateColor()
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            hueDragging = false
            svDragging = false
        end
    end)
    
    -- Toggle
    local headerBtn = Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 5,
        Parent = container
    })
    
    headerBtn.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        if isOpen then
            Tween(container, 0.35, {Size = UDim2.new(1, 0, 0, 180)}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        else
            Tween(container, 0.3, {Size = UDim2.new(1, 0, 0, 44)}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        end
    end)
    
    -- Init
    hueKnob.Position = UDim2.new(h, 0, 0.5, 0)
    svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
    updateColor()
    
    local cpAPI = {}
    function cpAPI:Set(color)
        h, s, v = Color3.toHSV(color)
        hueKnob.Position = UDim2.new(h, 0, 0.5, 0)
        svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
        updateColor()
    end
    function cpAPI:Get()
        return currentColor
    end
    
    return cpAPI
end

-- ==================== DRAGGING ====================
function Potassium:_SetupDragging()
    local dragging = false
    local dragStart = nil
    local startPos = nil
    
    local dragArea = Create("Frame", {
        Name = "DragArea",
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundTransparency = 1,
        ZIndex = 10,
        Parent = self.MainFrame
    })
    
    dragArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = self.MainFrame.Position
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            local newPos = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
            Tween(self.MainFrame, 0.08, {Position = newPos}, Enum.EasingStyle.Linear)
            self.Shadow.Position = newPos
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

-- ==================== KEYBIND ====================
function Potassium:_SetupKeybind(key)
    UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == key then
            self:Toggle()
        end
    end)
end

-- ==================== SHOW / HIDE / TOGGLE ====================
function Potassium:Show()
    self.Visible = true
    self.MainFrame.Visible = true
    self.Shadow.Visible = true
    
    -- Blur ON
    self:_SetBlur(true)
    
    -- Scale + Fade animation
    self.MainFrame.BackgroundTransparency = 1
    self.MainFrame.Size = UDim2.new(0, 550, 0, 370)
    
    Tween(self.MainFrame, 0.5, {
        BackgroundTransparency = 0.08,
        Size = UDim2.new(0, 580, 0, 400)
    }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    
    Tween(self.Shadow, 0.5, {
        ImageTransparency = 0.4,
        Size = UDim2.new(0, 620, 0, 440)
    }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    
    -- Fade in all children
    for _, desc in pairs(self.MainFrame:GetDescendants()) do
        if desc:IsA("TextLabel") or desc:IsA("TextButton") or desc:IsA("TextBox") then
            desc.TextTransparency = 1
            Tween(desc, 0.4, {TextTransparency = 0})
        end
    end
    
    -- Dynamic Island notification
    self:NotifyIsland("✨ " .. self.Title .. " Active", 2, Theme.AccentGreen)
end

function Potassium:Hide()
    self.Visible = false
    
    -- Blur OFF
    self:_SetBlur(false)
    
    Tween(self.MainFrame, 0.4, {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 550, 0, 370)
    }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    
    Tween(self.Shadow, 0.4, {
        ImageTransparency = 1,
        Size = UDim2.new(0, 560, 0, 380)
    })
    
    task.delay(0.4, function()
        if not self.Visible then
            self.MainFrame.Visible = false
            self.Shadow.Visible = false
        end
    end)
    
    self:NotifyIsland("Menu Hidden", 1.5)
end

function Potassium:Toggle()
    if self.Visible then
        self:Hide()
    else
        self:Show()
    end
end

-- ==================== NOTIFICATION SYSTEM ====================
function Potassium:Notify(config)
    config = config or {}
    local title = config.Title or "Notification"
    local text = config.Text or ""
    local duration = config.Duration or 3
    local notifType = config.Type or "Info" -- Info, Success, Warning, Error
    
    local typeColors = {
        Info = Theme.AccentBlue,
        Success = Theme.AccentGreen,
        Warning = Theme.AccentOrange,
        Error = Theme.AccentRed,
    }
    local accentColor = typeColors[notifType] or Theme.AccentBlue
    
    local typeIcons = {
        Info = "ℹ️",
        Success = "✅",
        Warning = "⚠️",
        Error = "❌",
    }
    
    local notif = Create("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 320, 1, -20),
        Size = UDim2.new(0, 300, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 0.05,
        Parent = self.ScreenGui
    })
    AddCorner(notif, 16)
    AddStroke(notif, accentColor, 1, 0.7)
    AddPadding(notif, 14, 14, 16, 16)
    
    -- Shadow
    Create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 3),
        Size = UDim2.new(1, 20, 1, 20),
        BackgroundTransparency = 1,
        Image = "rbxassetid://6015897843",
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.5,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = notif
    })
    
    -- Accent bar
    Create("Frame", {
        Position = UDim2.new(0, -16, 0, -14),
        Size = UDim2.new(0, 3, 1, 28),
        BackgroundColor3 = accentColor,
        BorderSizePixel = 0,
        Parent = notif
    })
    
    -- Title
    Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = (typeIcons[notifType] or "") .. "  " .. title,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
        Parent = notif
    })
    
    if text ~= "" then
        Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            LayoutOrder = 2,
            Parent = notif
        })
    end
    
    Create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
        Parent = notif
    })
    
    -- Progress bar
    local progressBG = Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, 14),
        Size = UDim2.new(1, 32, 0, 3),
        BackgroundColor3 = Theme.BackgroundTertiary,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Parent = notif
    })
    
    local progressFill = Create("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = accentColor,
        BorderSizePixel = 0,
        Parent = progressBG
    })
    AddCorner(progressFill, 2)
    
    -- Slide in
    Tween(notif, 0.5, {
        Position = UDim2.new(1, -20, 1, -20)
    }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    
    -- Progress countdown
    Tween(progressFill, duration, {Size = UDim2.new(0, 0, 1, 0)}, Enum.EasingStyle.Linear)
    
    -- Slide out
    task.delay(duration, function()
        Tween(notif, 0.4, {
            Position = UDim2.new(1, 320, 1, -20)
        }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.delay(0.5, function()
            notif:Destroy()
        end)
    end)
end

-- ==================== DESTROY ====================
function Potassium:Destroy()
    self:_SetBlur(false)
    task.delay(0.3, function()
        if self.BlurEffect then
            self.BlurEffect:Destroy()
        end
        if self.ScreenGui then
            self.ScreenGui:Destroy()
        end
    end)
end

-- ==================== RETURN ====================
return Potassium