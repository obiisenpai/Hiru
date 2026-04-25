--[[
    ================================================================
        Swroyx | Premium  -  UI Library
        By: pro
    ================================================================

    HƯỚNG DẪN SỬ DỤNG (GitHub loadstring):
    --------------------------------------------------------------
    Sau khi upload file này lên GitHub (Raw), gọi như sau:

        local Swroyx = loadstring(game:HttpGet("https://raw.githubusercontent.com/<user>/<repo>/main/Swroyx_Premium.lua"))()

        -- Tạo cửa sổ chính
        local Window = Swroyx:CreateWindow("Swroyx | Premium")

        -- Tạo Tab
        local Main = Window:CreateTab("Main")
        local Combat = Window:CreateTab("Combat")
        local Visuals = Window:CreateTab("Visuals")
        local Misc   = Window:CreateTab("Misc")

        -- Thêm chức năng
        Main:CreateToggle("Auto Farm", false, function(state) print(state) end)
        Main:CreateSlider("Speed", 16, 100, 16, function(v) print(v) end)
        Main:CreateButton("Reset Character", function() end)
        Main:CreateDropdown("Mode", {"PvP","PvE","AFK"}, function(opt) print(opt) end)
        Main:CreateLabel("Phiên bản: 1.0.0")

        Swroyx:Notify("Thành công")
    --------------------------------------------------------------
]]

-- ================================================================
--  SERVICES
-- ================================================================
local Players           = game:GetService("Players")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local CoreGui           = game:GetService("CoreGui")
local HttpService       = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Mouse       = LocalPlayer:GetMouse()

-- ================================================================
--  THEME (Dark Blue Premium)
-- ================================================================
local THEME = {
    DeepBlue       = Color3.fromRGB(8, 14, 32),
    PanelBG        = Color3.fromRGB(18, 22, 38),
    PanelBG2       = Color3.fromRGB(24, 30, 50),
    Sidebar        = Color3.fromRGB(14, 18, 32),
    Stroke         = Color3.fromRGB(40, 50, 80),
    Accent         = Color3.fromRGB(86, 142, 255),    -- Light Blue
    AccentSoft     = Color3.fromRGB(60, 110, 220),
    TextPrimary    = Color3.fromRGB(235, 240, 255),
    TextSecondary  = Color3.fromRGB(150, 160, 190),
    Success        = Color3.fromRGB(86, 142, 255),
    Track          = Color3.fromRGB(45, 55, 85),
    ToggleOff      = Color3.fromRGB(60, 70, 100),
    ToggleOn       = Color3.fromRGB(86, 142, 255),
}

local AVATAR_ASSET = "rbxassetid://16060333448"

-- ================================================================
--  UTIL
-- ================================================================
local function safeParent()
    local ok, gethui = pcall(function() return gethui and gethui() end)
    if ok and gethui then return gethui end
    if RunService:IsStudio() then
        return LocalPlayer:WaitForChild("PlayerGui")
    end
    local okC = pcall(function() return CoreGui:GetChildren() end)
    if okC then return CoreGui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function new(class, props, children)
    local inst = Instance.new(class)
    if props then
        for k,v in pairs(props) do
            if k ~= "Parent" then inst[k] = v end
        end
    end
    if children then
        for _,c in ipairs(children) do c.Parent = inst end
    end
    if props and props.Parent then inst.Parent = props.Parent end
    return inst
end

local function corner(parent, r)
    return new("UICorner", {Parent = parent, CornerRadius = UDim.new(0, r or 8)})
end

local function stroke(parent, color, thick, trans)
    return new("UIStroke", {
        Parent = parent,
        Color = color or THEME.Stroke,
        Thickness = thick or 1,
        Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function padding(parent, p)
    p = p or 8
    return new("UIPadding", {
        Parent = parent,
        PaddingTop    = UDim.new(0, p),
        PaddingBottom = UDim.new(0, p),
        PaddingLeft   = UDim.new(0, p),
        PaddingRight  = UDim.new(0, p),
    })
end

local function tween(o, t, props, style, dir)
    local ti = TweenInfo.new(t or 0.25, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out)
    local tw = TweenService:Create(o, ti, props)
    tw:Play()
    return tw
end

-- Drag helper
local function makeDraggable(frame, handle)
    handle = handle or frame
    local dragging, dragInput, dragStart, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local d = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end)
end

-- ================================================================
--  CLEANUP cũ (nếu chạy lại)
-- ================================================================
local PARENT = safeParent()
for _,name in ipairs({"SwroyxIntro","SwroyxNotifs","SwroyxMain","SwroyxToggleBtn"}) do
    local g = PARENT:FindFirstChild(name)
    if g then g:Destroy() end
end

-- ================================================================
--  1) INTRO SPLASH (5 giây)
--     - Vignette xanh dương, nhạt dần về tâm
--     - Chữ "Swroyx" trắng phát sáng + viền ở vìa
-- ================================================================
local function playIntro()
    local intro = new("ScreenGui", {
        Name = "SwroyxIntro",
        Parent = PARENT,
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 9998,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })

    -- Lớp nền tối toàn màn
    local base = new("Frame", {
        Parent = intro,
        Size = UDim2.fromScale(1,1),
        BackgroundColor3 = THEME.DeepBlue,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    })

    -- Vignette: dùng ImageLabel gradient radial (đậm ở mép, nhạt ở tâm)
    -- Sử dụng UIGradient + Frame xanh dương full màn, gradient transparency từ tâm ra mép
    local vignette = new("Frame", {
        Parent = intro,
        Size = UDim2.fromScale(1,1),
        BackgroundColor3 = THEME.DeepBlue,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    })
    local vGrad = new("UIGradient", {
        Parent = vignette,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.DeepBlue),
            ColorSequenceKeypoint.new(1, THEME.DeepBlue),
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.00, 0.55),  -- tâm: nhạt
            NumberSequenceKeypoint.new(0.55, 0.20),
            NumberSequenceKeypoint.new(1.00, 0.00),  -- mép: đậm
        }),
        Rotation = 90,
    })

    -- Lớp vignette thứ hai xoay 0 độ để tạo cảm giác phủ đều 4 cạnh
    local vignette2 = new("Frame", {
        Parent = intro,
        Size = UDim2.fromScale(1,1),
        BackgroundColor3 = THEME.DeepBlue,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    })
    new("UIGradient", {
        Parent = vignette2,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.00, 0.55),
            NumberSequenceKeypoint.new(0.55, 0.25),
            NumberSequenceKeypoint.new(1.00, 0.00),
        }),
        Rotation = 0,
    })

    -- Viền sáng trắng chạy quanh mép màn
    local edgeFrame = new("Frame", {
        Parent = intro,
        Size = UDim2.fromScale(1,1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    })
    local edgeStroke = new("UIStroke", {
        Parent = edgeFrame,
        Color = Color3.fromRGB(255,255,255),
        Thickness = 2,
        Transparency = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })

    -- Chữ "Swroyx" ở giữa, trắng tinh, glow
    local title = new("TextLabel", {
        Parent = intro,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(800, 200),
        Position = UDim2.new(0.5, -400, 0.5, -100),
        Font = Enum.Font.GothamBold,
        Text = "Swroyx",
        TextColor3 = Color3.fromRGB(255,255,255),
        TextSize = 96,
        TextTransparency = 1,
    })
    local titleGlow = new("UIStroke", {
        Parent = title,
        Color = Color3.fromRGB(255,255,255),
        Thickness = 2,
        Transparency = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })

    -- ANIMATION 5 GIÂY
    -- 0.0s -> 0.6s : Fade-in nền + vignette + edge + title
    tween(base,       0.5, {BackgroundTransparency = 0})
    tween(vignette,   0.6, {BackgroundTransparency = 0})
    tween(vignette2,  0.6, {BackgroundTransparency = 0})
    tween(edgeStroke, 0.6, {Transparency = 0})
    tween(title,      0.7, {TextTransparency = 0})
    tween(titleGlow,  0.7, {Transparency = 0.15, Thickness = 4})

    -- 0.6s -> 3.5s : Pulse glow nhẹ cho chữ
    task.spawn(function()
        local t0 = tick()
        while tick() - t0 < 2.9 do
            tween(titleGlow, 0.9, {Thickness = 6, Transparency = 0.05})
            task.wait(0.95)
            tween(titleGlow, 0.9, {Thickness = 3, Transparency = 0.25})
            task.wait(0.95)
        end
    end)

    -- 4.0s -> 5.0s : Mờ dần và biến mất
    task.delay(4.0, function()
        tween(title,      0.9, {TextTransparency = 1})
        tween(titleGlow,  0.9, {Transparency = 1})
        tween(base,       0.9, {BackgroundTransparency = 1})
        tween(vignette,   0.9, {BackgroundTransparency = 1})
        tween(vignette2,  0.9, {BackgroundTransparency = 1})
        tween(edgeStroke, 0.9, {Transparency = 1})
    end)

    task.delay(5.0, function()
        if intro and intro.Parent then intro:Destroy() end
    end)
end

-- ================================================================
--  2) NOTIFICATION SYSTEM
-- ================================================================
local NotifGui
local function ensureNotifGui()
    if NotifGui and NotifGui.Parent then return NotifGui end
    NotifGui = new("ScreenGui", {
        Name = "SwroyxNotifs",
        Parent = PARENT,
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 9999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    local holder = new("Frame", {
        Name = "Holder",
        Parent = NotifGui,
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.fromOffset(280, 400),
        BackgroundTransparency = 1,
    })
    new("UIListLayout", {
        Parent = holder,
        FillDirection = Enum.FillDirection.Vertical,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
    return NotifGui
end

local function notify(text, duration)
    duration = duration or 5
    local gui = ensureNotifGui()
    local holder = gui:FindFirstChild("Holder")

    local card = new("Frame", {
        Parent = holder,
        Size = UDim2.fromOffset(260, 56),
        BackgroundColor3 = THEME.PanelBG,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    })
    corner(card, 10)
    local cs = stroke(card, THEME.Accent, 1, 1)

    local bar = new("Frame", {
        Parent = card,
        Size = UDim2.new(0, 3, 1, -16),
        Position = UDim2.new(0, 8, 0, 8),
        BackgroundColor3 = THEME.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    })
    corner(bar, 2)

    local lbl = new("TextLabel", {
        Parent = card,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 22, 0, 0),
        Size = UDim2.new(1, -32, 1, 0),
        Font = Enum.Font.GothamSemibold,
        Text = "[ "..tostring(text).." ]",
        TextColor3 = THEME.TextPrimary,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTransparency = 1,
    })

    -- Animate vào
    card.Position = UDim2.new(1, 40, 0, 0)
    tween(card, 0.35, {BackgroundTransparency = 0})
    tween(cs,   0.35, {Transparency = 0.4})
    tween(bar,  0.35, {BackgroundTransparency = 0})
    tween(lbl,  0.35, {TextTransparency = 0})

    task.delay(duration, function()
        tween(card, 0.4, {BackgroundTransparency = 1})
        tween(cs,   0.4, {Transparency = 1})
        tween(bar,  0.4, {BackgroundTransparency = 1})
        tween(lbl,  0.4, {TextTransparency = 1})
        task.wait(0.45)
        if card and card.Parent then card:Destroy() end
    end)
end

-- ================================================================
--  3) MAIN UI FRAMEWORK
-- ================================================================
local Library = {}
Library.__index = Library

function Library:CreateWindow(title)
    title = title or "Swroyx | Premium"

    local screen = new("ScreenGui", {
        Name = "SwroyxMain",
        Parent = PARENT,
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 9000,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })

    -- Cửa sổ chính
    local main = new("Frame", {
        Name = "Main",
        Parent = screen,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(720, 500),
        BackgroundColor3 = THEME.PanelBG,
        BorderSizePixel = 0,
    })
    corner(main, 14)
    stroke(main, THEME.Stroke, 1, 0.2)

    -- Sidebar (trái)
    local sidebar = new("Frame", {
        Name = "Sidebar",
        Parent = main,
        Size = UDim2.new(0, 200, 1, 0),
        BackgroundColor3 = THEME.Sidebar,
        BorderSizePixel = 0,
    })
    corner(sidebar, 14)
    -- Bo chỉ bên trái (che bên phải bằng 1 frame nhỏ)
    new("Frame", {
        Parent = sidebar,
        Size = UDim2.new(0, 14, 1, 0),
        Position = UDim2.new(1, -14, 0, 0),
        BackgroundColor3 = THEME.Sidebar,
        BorderSizePixel = 0,
    })

    -- Header trong sidebar (Title + Avatar)
    local header = new("Frame", {
        Name = "Header",
        Parent = sidebar,
        Size = UDim2.new(1, 0, 0, 80),
        BackgroundTransparency = 1,
    })
    padding(header, 16)

    local avatar = new("ImageLabel", {
        Name = "Avatar",
        Parent = header,
        Size = UDim2.fromOffset(40, 40),
        Position = UDim2.new(1, -56, 0, 4),
        BackgroundColor3 = THEME.PanelBG2,
        BorderSizePixel = 0,
        Image = AVATAR_ASSET,
        ScaleType = Enum.ScaleType.Crop,
    })
    corner(avatar, 10)
    stroke(avatar, THEME.Accent, 1, 0.3)

    local titleLbl = new("TextLabel", {
        Parent = header,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 4),
        Size = UDim2.new(1, -64, 0, 22),
        Font = Enum.Font.GothamBold,
        Text = title,
        TextColor3 = THEME.TextPrimary,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    new("TextLabel", {
        Parent = header,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 28),
        Size = UDim2.new(1, -64, 0, 16),
        Font = Enum.Font.Gotham,
        Text = "Build - Premium (Stable) | Universal",
        TextColor3 = THEME.TextSecondary,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    })

    -- Đường kẻ
    new("Frame", {
        Parent = sidebar,
        Position = UDim2.new(0, 16, 0, 88),
        Size = UDim2.new(1, -32, 0, 1),
        BackgroundColor3 = THEME.Stroke,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
    })

    -- Danh sách Tab
    local tabList = new("ScrollingFrame", {
        Name = "TabList",
        Parent = sidebar,
        Position = UDim2.new(0, 12, 0, 100),
        Size = UDim2.new(1, -24, 1, -180),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        CanvasSize = UDim2.new(0,0,0,0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    })
    new("UIListLayout", {
        Parent = tabList,
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    -- Footer (Author - "By: pro")
    local footer = new("Frame", {
        Name = "Footer",
        Parent = sidebar,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 70),
        BackgroundTransparency = 1,
    })
    padding(footer, 12)
    new("Frame", {
        Parent = footer,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = THEME.Stroke,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
    })
    local fAvatar = new("ImageLabel", {
        Parent = footer,
        Size = UDim2.fromOffset(34, 34),
        Position = UDim2.new(0, 0, 0, 8),
        BackgroundColor3 = THEME.PanelBG2,
        BorderSizePixel = 0,
        Image = AVATAR_ASSET,
        ScaleType = Enum.ScaleType.Crop,
    })
    corner(fAvatar, 8)
    new("TextLabel", {
        Parent = footer,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 42, 0, 8),
        Size = UDim2.new(1, -42, 0, 18),
        Font = Enum.Font.GothamSemibold,
        Text = "Swroyx | Premium",
        TextColor3 = THEME.TextPrimary,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    new("TextLabel", {
        Parent = footer,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 42, 0, 26),
        Size = UDim2.new(1, -42, 0, 14),
        Font = Enum.Font.Gotham,
        Text = "By: pro",
        TextColor3 = THEME.Accent,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    })

    -- Khu vực bên phải
    local right = new("Frame", {
        Name = "Right",
        Parent = main,
        Position = UDim2.new(0, 200, 0, 0),
        Size = UDim2.new(1, -200, 1, 0),
        BackgroundTransparency = 1,
    })

    -- Header bên phải (tên Tab + drag handle)
    local rHeader = new("Frame", {
        Parent = right,
        Size = UDim2.new(1, 0, 0, 50),
        BackgroundTransparency = 1,
    })
    local currentTabName = new("TextLabel", {
        Parent = rHeader,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 20, 0, 0),
        Size = UDim2.new(1, -60, 1, 0),
        Font = Enum.Font.GothamSemibold,
        Text = "Main",
        TextColor3 = THEME.TextPrimary,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    local closeBtn = new("TextButton", {
        Parent = rHeader,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -16, 0.5, 0),
        Size = UDim2.fromOffset(22, 22),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = "✕",
        TextColor3 = THEME.TextSecondary,
        TextSize = 14,
        AutoButtonColor = false,
    })

    -- Container chứa các Tab Page
    local pages = new("Frame", {
        Name = "Pages",
        Parent = right,
        Position = UDim2.new(0, 0, 0, 50),
        Size = UDim2.new(1, 0, 1, -50),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    })

    makeDraggable(main, rHeader)
    makeDraggable(main, header)

    -- TOGGLE [ Hide ] / [ Show ] - nút nổi
    local toggleGui = new("ScreenGui", {
        Name = "SwroyxToggleBtn",
        Parent = PARENT,
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 9500,
    })
    local toggleBtn = new("TextButton", {
        Parent = toggleGui,
        AnchorPoint = Vector2.new(0, 0),
        Position = UDim2.new(0, 16, 0, 16),
        Size = UDim2.fromOffset(96, 30),
        BackgroundColor3 = THEME.Accent,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamSemibold,
        Text = "[ Hide ]",
        TextColor3 = Color3.fromRGB(255,255,255),
        TextSize = 13,
        AutoButtonColor = false,
    })
    corner(toggleBtn, 8)
    stroke(toggleBtn, Color3.fromRGB(255,255,255), 1, 0.7)
    makeDraggable(toggleBtn, toggleBtn)

    local visible = true
    local function setVisible(v)
        visible = v
        if v then
            main.Visible = true
            main.Size = UDim2.fromOffset(720, 500)
            toggleBtn.Text = "[ Hide ]"
        else
            main.Visible = false
            toggleBtn.Text = "[ Show ]"
        end
    end
    toggleBtn.MouseButton1Click:Connect(function()
        setVisible(not visible)
    end)
    closeBtn.MouseButton1Click:Connect(function() setVisible(false) end)

    -- Hotkey RightControl để toggle
    UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == Enum.KeyCode.RightControl then
            setVisible(not visible)
        end
    end)

    -- ============================================================
    --  WINDOW OBJECT
    -- ============================================================
    local Window = {}
    Window.Tabs = {}
    Window._activeTab = nil
    Window._screen = screen
    Window._main   = main

    local function selectTab(tab)
        if Window._activeTab == tab then return end
        for _,t in pairs(Window.Tabs) do
            t._page.Visible = false
            t._btn.BackgroundColor3 = THEME.Sidebar
            t._btn.BackgroundTransparency = 1
            t._lbl.TextColor3 = THEME.TextSecondary
            t._icon.ImageColor3 = THEME.TextSecondary
        end
        tab._page.Visible = true
        tab._btn.BackgroundTransparency = 0
        tab._btn.BackgroundColor3 = THEME.PanelBG2
        tab._lbl.TextColor3 = THEME.TextPrimary
        tab._icon.ImageColor3 = THEME.Accent
        currentTabName.Text = tab.Name
        Window._activeTab = tab
    end

    function Window:CreateTab(name, iconId)
        local tab = {Name = name}

        -- Nút Tab ở sidebar
        local btn = new("TextButton", {
            Parent = tabList,
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = THEME.PanelBG2,
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Text = "",
            BorderSizePixel = 0,
        })
        corner(btn, 8)

        local icon = new("ImageLabel", {
            Parent = btn,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 10, 0.5, -8),
            Size = UDim2.fromOffset(16, 16),
            Image = iconId or "rbxassetid://10723407389",
            ImageColor3 = THEME.TextSecondary,
        })
        local lbl = new("TextLabel", {
            Parent = btn,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 36, 0, 0),
            Size = UDim2.new(1, -40, 1, 0),
            Font = Enum.Font.GothamSemibold,
            Text = name,
            TextColor3 = THEME.TextSecondary,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        })

        -- Page chứa nội dung tab
        local page = new("ScrollingFrame", {
            Parent = pages,
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = false,
            ScrollBarThickness = 4,
            ScrollBarImageColor3 = THEME.Accent,
            CanvasSize = UDim2.new(0,0,0,0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
        })
        padding(page, 14)
        new("UIGridLayout", {
            Parent = page,
            CellSize = UDim2.new(0.5, -8, 0, 0),  -- 2 cột
            CellPadding = UDim2.fromOffset(12, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
            FillDirectionMaxCells = 2,
        })
        -- UIGridLayout không co dãn theo content -> dùng UIListLayout cho từng section
        for _,c in ipairs(page:GetChildren()) do
            if c:IsA("UIGridLayout") then c:Destroy() end
        end
        local listLayout = new("UIListLayout", {
            Parent = page,
            FillDirection = Enum.FillDirection.Vertical,
            Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
        })

        tab._btn  = btn
        tab._lbl  = lbl
        tab._icon = icon
        tab._page = page

        btn.MouseButton1Click:Connect(function() selectTab(tab) end)
        btn.MouseEnter:Connect(function()
            if Window._activeTab ~= tab then
                tween(btn, 0.15, {BackgroundTransparency = 0.6})
                tween(lbl, 0.15, {TextColor3 = THEME.TextPrimary})
            end
        end)
        btn.MouseLeave:Connect(function()
            if Window._activeTab ~= tab then
                tween(btn, 0.15, {BackgroundTransparency = 1})
                tween(lbl, 0.15, {TextColor3 = THEME.TextSecondary})
            end
        end)

        -- ========== Section helper ==========
        local function section(titleText)
            local sec = new("Frame", {
                Parent = page,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = THEME.PanelBG2,
                BorderSizePixel = 0,
            })
            corner(sec, 10)
            stroke(sec, THEME.Stroke, 1, 0.4)
            padding(sec, 12)
            local sl = new("UIListLayout", {
                Parent = sec,
                Padding = UDim.new(0, 10),
                SortOrder = Enum.SortOrder.LayoutOrder,
            })
            if titleText then
                new("TextLabel", {
                    Parent = sec,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.GothamBold,
                    Text = titleText,
                    TextColor3 = THEME.TextPrimary,
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = 0,
                })
            end
            return sec
        end

        local activeSection = section()  -- section mặc định

        -- ====================================================
        --  COMPONENTS
        -- ====================================================
        function tab:CreateSection(name)
            activeSection = section(name)
            return activeSection
        end

        function tab:CreateLabel(text)
            local lab = new("TextLabel", {
                Parent = activeSection,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 22),
                Font = Enum.Font.Gotham,
                Text = text or "",
                TextColor3 = THEME.TextSecondary,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
            })
            return {
                Set = function(_, t) lab.Text = t end,
                Instance = lab,
            }
        end

        function tab:CreateButton(text, callback)
            callback = callback or function() end
            local row = new("Frame", {
                Parent = activeSection,
                Size = UDim2.new(1, 0, 0, 32),
                BackgroundTransparency = 1,
            })
            local b = new("TextButton", {
                Parent = row,
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundColor3 = THEME.AccentSoft,
                Text = text or "Button",
                Font = Enum.Font.GothamSemibold,
                TextSize = 13,
                TextColor3 = Color3.fromRGB(255,255,255),
                BorderSizePixel = 0,
                AutoButtonColor = false,
            })
            corner(b, 8)
            b.MouseEnter:Connect(function() tween(b, 0.15, {BackgroundColor3 = THEME.Accent}) end)
            b.MouseLeave:Connect(function() tween(b, 0.15, {BackgroundColor3 = THEME.AccentSoft}) end)
            b.MouseButton1Click:Connect(function()
                local ok, err = pcall(callback)
                if not ok then warn("[Swroyx] Button error:", err) end
            end)
            return {Instance = b}
        end

        function tab:CreateToggle(text, default, callback)
            callback = callback or function() end
            local state = default and true or false

            local row = new("Frame", {
                Parent = activeSection,
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
            })
            local lab = new("TextLabel", {
                Parent = row,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -50, 1, 0),
                Font = Enum.Font.Gotham,
                Text = text or "Toggle",
                TextColor3 = THEME.TextPrimary,
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
            })
            local sw = new("TextButton", {
                Parent = row,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(38, 20),
                BackgroundColor3 = state and THEME.ToggleOn or THEME.ToggleOff,
                Text = "",
                AutoButtonColor = false,
                BorderSizePixel = 0,
            })
            corner(sw, 10)
            local knob = new("Frame", {
                Parent = sw,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(16, 16),
                BackgroundColor3 = Color3.fromRGB(255,255,255),
                BorderSizePixel = 0,
            })
            corner(knob, 8)

            local function set(v)
                state = v and true or false
                tween(sw, 0.18, {BackgroundColor3 = state and THEME.ToggleOn or THEME.ToggleOff})
                tween(knob, 0.18, {Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)})
                local ok, err = pcall(callback, state)
                if not ok then warn("[Swroyx] Toggle error:", err) end
            end
            sw.MouseButton1Click:Connect(function() set(not state) end)

            return {
                Set = function(_, v) set(v) end,
                Get = function() return state end,
                Instance = sw,
            }
        end

        function tab:CreateSlider(text, minV, maxV, default, callback)
            callback = callback or function() end
            minV = minV or 0; maxV = maxV or 100
            default = math.clamp(default or minV, minV, maxV)

            local row = new("Frame", {
                Parent = activeSection,
                Size = UDim2.new(1, 0, 0, 44),
                BackgroundTransparency = 1,
            })
            local lab = new("TextLabel", {
                Parent = row,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -60, 0, 18),
                Font = Enum.Font.Gotham,
                Text = text or "Slider",
                TextColor3 = THEME.TextPrimary,
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
            })
            local valBox = new("Frame", {
                Parent = row,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, 0, 0, 0),
                Size = UDim2.fromOffset(50, 22),
                BackgroundColor3 = THEME.PanelBG,
                BorderSizePixel = 0,
            })
            corner(valBox, 6)
            local valLbl = new("TextLabel", {
                Parent = valBox,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1,1),
                Font = Enum.Font.GothamSemibold,
                Text = tostring(default),
                TextColor3 = THEME.TextPrimary,
                TextSize = 12,
            })

            local track = new("Frame", {
                Parent = row,
                Position = UDim2.new(0, 0, 1, -10),
                Size = UDim2.new(1, -60, 0, 4),
                BackgroundColor3 = THEME.Track,
                BorderSizePixel = 0,
            })
            corner(track, 2)
            local fill = new("Frame", {
                Parent = track,
                Size = UDim2.new((default-minV)/(maxV-minV), 0, 1, 0),
                BackgroundColor3 = THEME.Accent,
                BorderSizePixel = 0,
            })
            corner(fill, 2)
            local knob = new("Frame", {
                Parent = track,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new((default-minV)/(maxV-minV), 0, 0.5, 0),
                Size = UDim2.fromOffset(12, 12),
                BackgroundColor3 = Color3.fromRGB(255,255,255),
                BorderSizePixel = 0,
            })
            corner(knob, 6)

            local value = default
            local dragging = false
            local function update(x)
                local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
                value = math.floor(minV + (maxV - minV) * rel + 0.5)
                fill.Size = UDim2.new(rel, 0, 1, 0)
                knob.Position = UDim2.new(rel, 0, 0.5, 0)
                valLbl.Text = tostring(value)
                local ok, err = pcall(callback, value)
                if not ok then warn("[Swroyx] Slider error:", err) end
            end
            track.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    update(input.Position.X)
                end
            end)
            UserInputService.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                end
            end)
            UserInputService.InputChanged:Connect(function(input)
                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
                    update(input.Position.X)
                end
            end)

            return {
                Set = function(_, v)
                    value = math.clamp(v, minV, maxV)
                    local rel = (value-minV)/(maxV-minV)
                    fill.Size = UDim2.new(rel, 0, 1, 0)
                    knob.Position = UDim2.new(rel, 0, 0.5, 0)
                    valLbl.Text = tostring(value)
                end,
                Get = function() return value end,
            }
        end

        function tab:CreateDropdown(text, options, callback)
            callback = callback or function() end
            options = options or {}
            local current = options[1] or "—"
            local open = false

            local row = new("Frame", {
                Parent = activeSection,
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
            })
            local lab = new("TextLabel", {
                Parent = row,
                BackgroundTransparency = 1,
                Size = UDim2.new(0.45, 0, 1, 0),
                Font = Enum.Font.Gotham,
                Text = text or "Dropdown",
                TextColor3 = THEME.TextPrimary,
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
            })
            local btn = new("TextButton", {
                Parent = row,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.new(0.55, 0, 0, 24),
                BackgroundColor3 = THEME.PanelBG,
                Text = current.." ▾",
                Font = Enum.Font.GothamSemibold,
                TextSize = 12,
                TextColor3 = THEME.TextPrimary,
                BorderSizePixel = 0,
                AutoButtonColor = false,
            })
            corner(btn, 6)
            stroke(btn, THEME.Stroke, 1, 0.5)

            local list = new("Frame", {
                Parent = row,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, 0, 1, 4),
                Size = UDim2.new(0.55, 0, 0, 0),
                BackgroundColor3 = THEME.PanelBG,
                Visible = false,
                ZIndex = 10,
                BorderSizePixel = 0,
            })
            corner(list, 6)
            stroke(list, THEME.Stroke, 1, 0.5)
            local llay = new("UIListLayout", {Parent = list, SortOrder = Enum.SortOrder.LayoutOrder})

            local function refresh()
                for _,c in ipairs(list:GetChildren()) do
                    if c:IsA("TextButton") then c:Destroy() end
                end
                for i,opt in ipairs(options) do
                    local ob = new("TextButton", {
                        Parent = list,
                        Size = UDim2.new(1, 0, 0, 24),
                        BackgroundTransparency = 1,
                        Text = opt,
                        Font = Enum.Font.Gotham,
                        TextSize = 12,
                        TextColor3 = THEME.TextPrimary,
                        AutoButtonColor = false,
                        ZIndex = 10,
                    })
                    ob.MouseEnter:Connect(function() ob.BackgroundTransparency = 0.7; ob.BackgroundColor3 = THEME.AccentSoft end)
                    ob.MouseLeave:Connect(function() ob.BackgroundTransparency = 1 end)
                    ob.MouseButton1Click:Connect(function()
                        current = opt
                        btn.Text = current.." ▾"
                        list.Visible = false
                        open = false
                        local ok, err = pcall(callback, opt)
                        if not ok then warn("[Swroyx] Dropdown error:", err) end
                    end)
                end
                list.Size = UDim2.new(0.55, 0, 0, math.min(#options, 5)*24)
            end

            btn.MouseButton1Click:Connect(function()
                open = not open
                list.Visible = open
                if open then refresh() end
            end)
            refresh()

            return {
                Set = function(_, v) current = v; btn.Text = v.." ▾" end,
                Get = function() return current end,
                Refresh = function(_, opts) options = opts; refresh() end,
            }
        end

        -- Tự chọn tab đầu tiên
        if not Window._activeTab then
            selectTab(tab)
        end

        table.insert(Window.Tabs, tab)
        return tab
    end

    -- Window helpers
    function Window:Notify(text, dur) notify(text, dur) end
    function Window:Toggle() setVisible(not visible) end
    function Window:Destroy()
        if screen and screen.Parent then screen:Destroy() end
        if toggleGui and toggleGui.Parent then toggleGui:Destroy() end
    end

    return Window
end

function Library:Notify(text, dur) notify(text, dur) end

-- ================================================================
--  RUN INTRO + DEFAULT NOTIFY (theo yêu cầu)
-- ================================================================
playIntro()

-- Sau khi intro xong (5s) -> hiện thông báo "[ Thành công ]"
task.delay(5.0, function()
    notify("Thành công", 5)
end)

-- Trả về Library để loadstring(...)() có thể gán biến
return Library

--[[
    ================================================================
    VÍ DỤ DÙNG (chèn nối tiếp sau loadstring):
    ================================================================
    local Swroyx = loadstring(game:HttpGet("https://raw.githubusercontent.com/<user>/<repo>/main/Swroyx_Premium.lua"))()
    local Window = Swroyx:CreateWindow("Swroyx | Premium")

    local Main = Window:CreateTab("Main")
    Main:CreateSection("General")
    Main:CreateToggle("Auto Farm", false, function(s) print("AutoFarm:", s) end)
    Main:CreateSlider("WalkSpeed", 16, 200, 16, function(v)
        local hum = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = v end
    end)
    Main:CreateButton("Reset", function()
        local p = game.Players.LocalPlayer
        if p.Character then p.Character:BreakJoints() end
    end)

    local Combat = Window:CreateTab("Combat")
    Combat:CreateSection("Aim")
    Combat:CreateToggle("Silent Aim", false, function(s) end)
    Combat:CreateSlider("FOV", 0, 360, 180, function(v) end)
    Combat:CreateDropdown("Hitbox", {"Head","Torso","HumanoidRootPart"}, function(o) end)

    Window:Notify("Thành công")
    ================================================================
]]
