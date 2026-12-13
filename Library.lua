--[[
    Obsidian + Linoria Mobile UI Library (Library.lua)
    - Target Size: 350x250
    - Mobile Touch Drag & Floating Toggle Button
    - Linoria Dual Black/Gray Borders
    - Top Tabs with Emoji Support
    - Zig-Zag Auto-Arranged Groupboxes
    - Full ColorPicker, Keybind, Slider, Toggle, Dropdown, Button
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Library = {}
Library.__index = Library

Library.Flags = {}
Library.Options = {}
Library.Signals = {}
Library.ThemeObjects = {}
Library.AccentObjects = {}
Library.EmojiObjects = {}
Library.ToggleButtonObjects = {}

Library.Theme = {
    BackgroundColor = Color3.fromRGB(16, 16, 19),
    SecondaryColor = Color3.fromRGB(22, 22, 26),
    GroupboxColor = Color3.fromRGB(19, 19, 23),
    ElementColor = Color3.fromRGB(28, 28, 33),
    OutlineDark = Color3.fromRGB(5, 5, 6),
    OutlineLight = Color3.fromRGB(46, 46, 54),
    TextColor = Color3.fromRGB(238, 238, 244),
    SubTextColor = Color3.fromRGB(155, 155, 168),
    AccentColor = Color3.fromRGB(124, 92, 255),
    EmojiColor = Color3.fromRGB(255, 214, 102),
    ToggleBtnColor = Color3.fromRGB(24, 24, 30),
    ToggleBtnAccent = Color3.fromRGB(124, 92, 255),
}

local function SafeParentGui(gui)
    if gethui then
        local ok, res = pcall(function()
            gui.Parent = gethui()
        end)
        if ok and gui.Parent then
            return
        end
    end

    local okCore = pcall(function()
        gui.Parent = CoreGui
    end)
    if okCore and gui.Parent then
        return
    end

    local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        gui.Parent = playerGui
    end
end

local function CreateInstance(className, props, children)
    local inst = Instance.new(className)
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then
                inst[k] = v
            end
        end
    end
    if children then
        for _, child in ipairs(children) do
            if typeof(child) == "Instance" then
                child.Parent = inst
            end
        end
    end
    if props and props.Parent then
        inst.Parent = props.Parent
    end
    return inst
end

-- 리노리아 특유의 바깥 검정(1px) + 안쪽 회색(1px) 테두리 생성기
local function ApplyLinoriaBorder(frame, opts)
    opts = opts or {}
    local darkColor = opts.DarkColor or Library.Theme.OutlineDark
    local lightColor = opts.LightColor or Library.Theme.OutlineLight
    local cornerRadius = opts.CornerRadius or 2

    local existingOuter = frame:FindFirstChild("LinoriaOuterStroke")
    if existingOuter then existingOuter:Destroy() end
    local existingInner = frame:FindFirstChild("LinoriaInnerBorder")
    if existingInner then existingInner:Destroy() end

    if cornerRadius > 0 then
        local c = frame:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, cornerRadius)
        c.Parent = frame
    end

    local outerStroke = CreateInstance("UIStroke", {
        Name = "LinoriaOuterStroke",
        Color = darkColor,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = frame,
    })

    local innerFrame = CreateInstance("Frame", {
        Name = "LinoriaInnerBorder",
        Size = UDim2.new(1, -2, 1, -2),
        Position = UDim2.fromOffset(1, 1),
        BackgroundTransparency = 1,
        ZIndex = (frame.ZIndex or 1),
        Parent = frame,
    })

    if cornerRadius > 0 then
        CreateInstance("UICorner", {
            CornerRadius = UDim.new(0, math.max(0, cornerRadius - 1)),
            Parent = innerFrame,
        })
    end

    local innerStroke = CreateInstance("UIStroke", {
        Name = "LinoriaInnerStroke",
        Color = lightColor,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = innerFrame,
    })

    table.insert(Library.ThemeObjects, {
        Outer = outerStroke,
        Inner = innerStroke,
        Type = "Border",
    })

    return outerStroke, innerStroke, innerFrame
end

local function ClampToScreen(pos, size, screenSize)
    local maxX = math.max(4, screenSize.X - size.X - 4)
    local maxY = math.max(4, screenSize.Y - size.Y - 4)
    local x = math.clamp(pos.X, 4, maxX)
    local y = math.clamp(pos.Y, 4, maxY)
    return UDim2.fromOffset(math.floor(x), math.floor(y))
end

local function MakeDraggable(dragHandle, targetFrame, onMoved)
    local dragging = false
    local dragInput = nil
    local dragStart = Vector2.zero
    local startPos = UDim2.new()

    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = targetFrame.Position
            dragInput = input

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    if dragInput == input then
                        dragging = false
                        dragInput = nil
                    end
                end
            end)
        end
    end)

    dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
            local nextPos = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
            local cam = workspace.CurrentCamera
            if cam then
                nextPos = ClampToScreen(nextPos, targetFrame.AbsoluteSize, cam.ViewportSize)
            end
            targetFrame.Position = nextPos
            if onMoved then
                onMoved(nextPos)
            end
        end
    end)
end

function Library:Connect(signal, callback)
    local conn = signal:Connect(callback)
    table.insert(self.Signals, conn)
    return conn
end

function Library:Unload()
    for _, conn in ipairs(self.Signals) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(self.Signals)
    if self.ScreenGui then
        self.ScreenGui:Destroy()
        self.ScreenGui = nil
    end
end

function Library:ApplyTheme(newTheme)
    for k, v in pairs(newTheme) do
        if self.Theme[k] ~= nil then
            self.Theme[k] = v
        end
    end

    for _, entry in ipairs(self.ThemeObjects) do
        pcall(function()
            if entry.Type == "Border" then
                if entry.Outer and entry.Outer.Parent then
                    entry.Outer.Color = self.Theme.OutlineDark
                end
                if entry.Inner and entry.Inner.Parent then
                    entry.Inner.Color = self.Theme.OutlineLight
                end
            elseif entry.Type == "Bg" and entry.Inst and entry.Inst.Parent then
                entry.Inst.BackgroundColor3 = self.Theme.BackgroundColor
            elseif entry.Type == "Sec" and entry.Inst and entry.Inst.Parent then
                entry.Inst.BackgroundColor3 = self.Theme.SecondaryColor
            elseif entry.Type == "Group" and entry.Inst and entry.Inst.Parent then
                entry.Inst.BackgroundColor3 = self.Theme.GroupboxColor
            elseif entry.Type == "Elem" and entry.Inst and entry.Inst.Parent then
                entry.Inst.BackgroundColor3 = self.Theme.ElementColor
            elseif entry.Type == "Text" and entry.Inst and entry.Inst.Parent then
                entry.Inst.TextColor3 = self.Theme.TextColor
            elseif entry.Type == "SubText" and entry.Inst and entry.Inst.Parent then
                entry.Inst.TextColor3 = self.Theme.SubTextColor
            end
        end)
    end

    for _, obj in ipairs(self.AccentObjects) do
        pcall(function()
            if obj and obj.Parent then
                if obj:IsA("Frame") or obj:IsA("TextButton") or obj:IsA("ImageButton") then
                    obj.BackgroundColor3 = self.Theme.AccentColor
                elseif obj:IsA("UIStroke") then
                    obj.Color = self.Theme.AccentColor
                elseif obj:IsA("TextLabel") then
                    obj.TextColor3 = self.Theme.AccentColor
                end
            end
        end)
    end

    for _, lbl in ipairs(self.EmojiObjects) do
        pcall(function()
            if lbl and lbl.Parent and lbl:IsA("TextLabel") then
                lbl.TextColor3 = self.Theme.EmojiColor
            end
        end)
    end

    for _, entry in ipairs(self.ToggleButtonObjects) do
        pcall(function()
            if entry.Button and entry.Button.Parent then
                entry.Button.BackgroundColor3 = self.Theme.ToggleBtnColor
            end
            if entry.AccentStroke and entry.AccentStroke.Parent then
                entry.AccentStroke.Color = self.Theme.ToggleBtnAccent
            end
            if entry.Icon and entry.Icon.Parent then
                entry.Icon.TextColor3 = self.Theme.ToggleBtnAccent
            end
        end)
    end
end

function Library:SetAccentColor(color)
    self.Theme.AccentColor = color
    self:ApplyTheme(self.Theme)
end

function Library:SetEmojiColor(color)
    self.Theme.EmojiColor = color
    self:ApplyTheme(self.Theme)
end

function Library:SetToggleButtonColors(bgColor, accentColor)
    if bgColor then
        self.Theme.ToggleBtnColor = bgColor
    end
    if accentColor then
        self.Theme.ToggleBtnAccent = accentColor
    end
    self:ApplyTheme(self.Theme)
end

function Library:CreateWindow(opts)
    opts = opts or {}
    local titleText = opts.Title or "OBSIDIAN"
    local subTitleText = opts.SubTitle or "MOBILE"
    local windowSize = opts.Size or UDim2.fromOffset(350, 250)
    local toggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
    local showToggleBtn = (opts.ShowToggleButton ~= false)

    local screenGui = CreateInstance("ScreenGui", {
        Name = "ObsidianLinoriaMobileUI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 999,
        IgnoreGuiInset = true,
    })
    SafeParentGui(screenGui)
    self.ScreenGui = screenGui

    local windowState = {
        Open = true,
        ToggleKey = toggleKey,
        BindingMenuKey = false,
        Tabs = {},
        ActiveTab = nil,
    }

    -- 모바일 전용 간지 토글 버튼 (화면 우상단 부근 배치, 드래그 + 탭 지원)
    local toggleHolder = CreateInstance("Frame", {
        Name = "MobileToggleHolder",
        Size = UDim2.fromOffset(44, 44),
        Position = UDim2.new(1, -58, 0, 18),
        BackgroundTransparency = 1,
        Visible = showToggleBtn,
        ZIndex = 50,
        Parent = screenGui,
    })

    local toggleBtn = CreateInstance("TextButton", {
        Name = "MobileToggleButton",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = self.Theme.ToggleBtnColor,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 51,
        Parent = toggleHolder,
    })
    ApplyLinoriaBorder(toggleBtn, { CornerRadius = 10 })

    local toggleAccentStroke = CreateInstance("UIStroke", {
        Name = "ToggleAccentStroke",
        Color = self.Theme.ToggleBtnAccent,
        Thickness = 1.5,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = toggleBtn,
    })

    local toggleIcon = CreateInstance("TextLabel", {
        Name = "ToggleGlyph",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "◈",
        Font = Enum.Font.GothamBold,
        TextSize = 20,
        TextColor3 = self.Theme.ToggleBtnAccent,
        ZIndex = 52,
        Parent = toggleBtn,
    })

    local toggleSubDot = CreateInstance("Frame", {
        Name = "StatusDot",
        Size = UDim2.fromOffset(7, 7),
        Position = UDim2.new(1, -11, 0, 4),
        BackgroundColor3 = Color3.fromRGB(80, 250, 140),
        BorderSizePixel = 0,
        ZIndex = 53,
        Parent = toggleBtn,
    }, {
        CreateInstance("UICorner", { CornerRadius = UDim.new(1, 0) }),
    })

    table.insert(self.ToggleButtonObjects, {
        Button = toggleBtn,
        AccentStroke = toggleAccentStroke,
        Icon = toggleIcon,
        Dot = toggleSubDot,
    })

    -- 메인 350x250 윈도우
    local mainFrame = CreateInstance("Frame", {
        Name = "MainWindow",
        Size = windowSize,
        Position = UDim2.fromOffset(20, 40),
        BackgroundColor3 = self.Theme.BackgroundColor,
        ClipsDescendants = true,
        ZIndex = 10,
        Parent = screenGui,
    })
    table.insert(self.ThemeObjects, { Inst = mainFrame, Type = "Bg" })
    ApplyLinoriaBorder(mainFrame, { CornerRadius = 3 })

    -- 상단 타이틀 바 (24px)
    local topBar = CreateInstance("Frame", {
        Name = "TopBar",
        Size = UDim2.new(1, -2, 0, 24),
        Position = UDim2.fromOffset(1, 1),
        BackgroundColor3 = self.Theme.SecondaryColor,
        BorderSizePixel = 0,
        ZIndex = 12,
        Parent = mainFrame,
    })
    table.insert(self.ThemeObjects, { Inst = topBar, Type = "Sec" })

    local titleLabel = CreateInstance("TextLabel", {
        Name = "TitleLabel",
        Size = UDim2.new(0.62, -8, 1, 0),
        Position = UDim2.fromOffset(8, 0),
        BackgroundTransparency = 1,
        Text = titleText,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = self.Theme.TextColor,
        ZIndex = 13,
        Parent = topBar,
    })
    table.insert(self.ThemeObjects, { Inst = titleLabel, Type = "Text" })

    local subTitleLabel = CreateInstance("TextLabel", {
        Name = "SubTitleLabel",
        Size = UDim2.new(0.35, -24, 1, 0),
        Position = UDim2.new(0.65, 0, 0, 0),
        BackgroundTransparency = 1,
        Text = subTitleText,
        Font = Enum.Font.GothamMedium,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = self.Theme.AccentColor,
        ZIndex = 13,
        Parent = topBar,
    })
    table.insert(self.AccentObjects, subTitleLabel)

    -- 창 우상단 빠른 닫기 버튼 (x)
    local quickCloseBtn = CreateInstance("TextButton", {
        Name = "QuickCloseBtn",
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -21, 0, 3),
        BackgroundColor3 = self.Theme.ElementColor,
        Text = "×",
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextColor3 = self.Theme.SubTextColor,
        AutoButtonColor = false,
        ZIndex = 14,
        Parent = topBar,
    })
    table.insert(self.ThemeObjects, { Inst = quickCloseBtn, Type = "Elem" })
    table.insert(self.ThemeObjects, { Inst = quickCloseBtn, Type = "SubText" })
    ApplyLinoriaBorder(quickCloseBtn, { CornerRadius = 2 })

    -- 타이틀바 아래 리노리아 구분선 (회색/검정)
    local topDividerDark = CreateInstance("Frame", {
        Name = "TopDividerDark",
        Size = UDim2.new(1, -2, 0, 1),
        Position = UDim2.fromOffset(1, 25),
        BackgroundColor3 = self.Theme.OutlineDark,
        BorderSizePixel = 0,
        ZIndex = 13,
        Parent = mainFrame,
    })
    local topDividerLight = CreateInstance("Frame", {
        Name = "TopDividerLight",
        Size = UDim2.new(1, -2, 0, 1),
        Position = UDim2.fromOffset(1, 26),
        BackgroundColor3 = self.Theme.OutlineLight,
        BorderSizePixel = 0,
        ZIndex = 13,
        Parent = mainFrame,
    })

    -- Main 탭 영역 (상단 배치, 24px 높이)
    local tabBarFrame = CreateInstance("Frame", {
        Name = "TopTabBar",
        Size = UDim2.new(1, -2, 0, 24),
        Position = UDim2.fromOffset(1, 27),
        BackgroundColor3 = self.Theme.SecondaryColor,
        BorderSizePixel = 0,
        ZIndex = 12,
        Parent = mainFrame,
    })
    table.insert(self.ThemeObjects, { Inst = tabBarFrame, Type = "Sec" })

    local tabScroll = CreateInstance("ScrollingFrame", {
        Name = "TabScroll",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        CanvasSize = UDim2.fromOffset(0, 0),
        ZIndex = 13,
        Parent = tabBarFrame,
    })

    local tabListLayout = CreateInstance("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Parent = tabScroll,
    })

    CreateInstance("UIPadding", {
        PaddingLeft = UDim.new(0, 3),
        PaddingRight = UDim.new(0, 3),
        Parent = tabScroll,
    })

    -- 탭바 하단 리노리아 구분선
    CreateInstance("Frame", {
        Name = "TabDividerDark",
        Size = UDim2.new(1, -2, 0, 1),
        Position = UDim2.fromOffset(1, 51),
        BackgroundColor3 = self.Theme.OutlineDark,
        BorderSizePixel = 0,
        ZIndex = 13,
        Parent = mainFrame,
    })
    CreateInstance("Frame", {
        Name = "TabDividerLight",
        Size = UDim2.new(1, -2, 0, 1),
        Position = UDim2.fromOffset(1, 52),
        BackgroundColor3 = self.Theme.OutlineLight,
        BorderSizePixel = 0,
        ZIndex = 13,
        Parent = mainFrame,
    })

    -- 탭 콘텐츠 컨테이너 (350x250 기준 상단 53px 제외 -> 높이 196px)
    local contentContainer = CreateInstance("Frame", {
        Name = "ContentContainer",
        Size = UDim2.new(1, -4, 1, -55),
        Position = UDim2.fromOffset(2, 53),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 11,
        Parent = mainFrame,
    })

    -- 드래그 연결 (메인 창 + 토글 버튼)
    MakeDraggable(topBar, mainFrame)

    do
        local dragging = false
        local movedDistance = 0
        local activeInput = nil
        local dragStart = Vector2.zero
        local startPos = UDim2.new()

        toggleBtn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                movedDistance = 0
                activeInput = input
                dragStart = Vector2.new(input.Position.X, input.Position.Y)
                startPos = toggleHolder.Position

                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End and activeInput == input then
                        local wasTap = movedDistance < 10
                        dragging = false
                        activeInput = nil
                        if wasTap then
                            windowState:SetOpen(not windowState.Open)
                        end
                    end
                end)
            end
        end)

        toggleBtn.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                activeInput = input
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if dragging and input == activeInput then
                local cur = Vector2.new(input.Position.X, input.Position.Y)
                local delta = cur - dragStart
                movedDistance = math.max(movedDistance, delta.Magnitude)
                local nextPos = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
                local cam = workspace.CurrentCamera
                if cam then
                    nextPos = ClampToScreen(nextPos, toggleHolder.AbsoluteSize, cam.ViewportSize)
                end
                toggleHolder.Position = nextPos
            end
        end)
    end

    function windowState:SetOpen(isOpen)
        self.Open = (isOpen == true)
        mainFrame.Visible = self.Open

        if self.Open then
            toggleIcon.Text = "◈"
            toggleSubDot.BackgroundColor3 = Color3.fromRGB(80, 250, 140)
            TweenService:Create(toggleBtn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(1, 1),
            }):Play()
        else
            toggleIcon.Text = "❖"
            toggleSubDot.BackgroundColor3 = Color3.fromRGB(255, 110, 110)
            TweenService:Create(toggleBtn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(0.94, 0.94),
            }):Play()
        end
    end

    function windowState:SetToggleButtonVisible(vis)
        toggleHolder.Visible = (vis == true)
    end

    function windowState:SetMenuKeybind(keyCode)
        self.ToggleKey = keyCode
    end

    quickCloseBtn.MouseButton1Click:Connect(function()
        windowState:SetOpen(false)
    end)

    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            if input.KeyCode == windowState.ToggleKey then
                windowState:SetOpen(not windowState.Open)
            end
        end
    end)

    -- 탭 생성 함수 (상단 배치 + 이모지 옆 표시)
    function windowState:AddTab(tabOpts)
        tabOpts = tabOpts or {}
        local tabName = tabOpts.Name or ("Tab " .. tostring(#self.Tabs + 1))
        local emojiStr = tabOpts.Emoji or "✦"

        local tabBtn = CreateInstance("TextButton", {
            Name = "TabBtn_" .. tabName,
            Size = UDim2.fromOffset(0, 19),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = Library.Theme.ElementColor,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = #self.Tabs + 1,
            ZIndex = 14,
            Parent = tabScroll,
        })
        table.insert(Library.ThemeObjects, { Inst = tabBtn, Type = "Elem" })
        local outerS, innerS = ApplyLinoriaBorder(tabBtn, { CornerRadius = 2 })

        CreateInstance("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 4),
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Parent = tabBtn,
        })

        CreateInstance("UIPadding", {
            PaddingLeft = UDim.new(0, 7),
            PaddingRight = UDim.new(0, 7),
            Parent = tabBtn,
        })

        local tabTitle = CreateInstance("TextLabel", {
            Name = "TabTitle",
            Size = UDim2.fromOffset(0, 17),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = tabName,
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextColor3 = Library.Theme.SubTextColor,
            LayoutOrder = 1,
            ZIndex = 15,
            Parent = tabBtn,
        })
        table.insert(Library.ThemeObjects, { Inst = tabTitle, Type = "SubText" })

        local emojiLabel = CreateInstance("TextLabel", {
            Name = "TabEmoji",
            Size = UDim2.fromOffset(14, 17),
            BackgroundTransparency = 1,
            Text = emojiStr,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextColor3 = Library.Theme.EmojiColor,
            LayoutOrder = 2,
            ZIndex = 15,
            Parent = tabBtn,
        })
        table.insert(Library.EmojiObjects, emojiLabel)

        -- 탭 전용 스크롤 캔버스 (그룹박스 지그재그 자동 배치 영역)
        local tabPage = CreateInstance("ScrollingFrame", {
            Name = "Page_" .. tabName,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = Library.Theme.AccentColor,
            CanvasSize = UDim2.fromOffset(0, 0),
            Visible = false,
            ZIndex = 12,
            Parent = contentContainer,
        })
        table.insert(Library.AccentObjects, tabPage)

        local tabObj = {
            Name = tabName,
            Emoji = emojiStr,
            Button = tabBtn,
            TitleLabel = tabTitle,
            EmojiLabel = emojiLabel,
            Page = tabPage,
            Groupboxes = {},
        }

        -- 지그재그 자동 정렬 함수:
        -- 그룹박스의 높이 차이를 이용해 좌/우 컬럼 중 현재 더 짧은 쪽에 번갈아가며 배치
        function tabObj:ArrangeZigZag()
            local totalWidth = self.Page.AbsoluteSize.X
            if totalWidth <= 10 then
                totalWidth = (windowSize.X.Offset - 4)
            end

            local gap = 5
            local colWidth = math.floor((totalWidth - gap * 3) / 2)
            local leftHeight = gap
            local rightHeight = gap
            local zigzagToggle = true

            for idx, gb in ipairs(self.Groupboxes) do
                gb:RecalculateHeight()
                local gbHeight = gb.Frame.Size.Y.Offset

                -- 지그재그 패턴: 기본은 좌/우 번갈아가되, 한쪽이 현저히 짧으면 짧은 쪽에 배치해 지그재그 리듬 유지
                local placeLeft
                if idx == 1 then
                    placeLeft = true
                elseif idx == 2 then
                    placeLeft = false
                else
                    if math.abs(leftHeight - rightHeight) >= 18 then
                        placeLeft = (leftHeight <= rightHeight)
                    else
                        placeLeft = zigzagToggle
                        zigzagToggle = not zigzagToggle
                    end
                end

                if placeLeft then
                    gb.Frame.Size = UDim2.fromOffset(colWidth, gbHeight)
                    gb.Frame.Position = UDim2.fromOffset(gap, leftHeight)
                    leftHeight = leftHeight + gbHeight + gap
                else
                    gb.Frame.Size = UDim2.fromOffset(colWidth, gbHeight)
                    gb.Frame.Position = UDim2.fromOffset(gap * 2 + colWidth, rightHeight)
                    rightHeight = rightHeight + gbHeight + gap
                end
            end

            local maxHeight = math.max(leftHeight, rightHeight) + gap
            self.Page.CanvasSize = UDim2.fromOffset(0, math.max(maxHeight, self.Page.AbsoluteSize.Y))
        end

        function tabObj:Select()
            for _, t in ipairs(windowState.Tabs) do
                local active = (t == self)
                t.Page.Visible = active
                t.TitleLabel.TextColor3 = active and Library.Theme.TextColor or Library.Theme.SubTextColor
                t.Button.BackgroundColor3 = active and Library.Theme.BackgroundColor or Library.Theme.ElementColor
            end
            windowState.ActiveTab = self
            task.defer(function()
                self:ArrangeZigZag()
            end)
        end

        tabBtn.MouseButton1Click:Connect(function()
            tabObj:Select()
        end)

        -- 그룹박스 생성기
        function tabObj:AddGroupbox(gbOpts)
            gbOpts = gbOpts or {}
            local gbName = gbOpts.Name or "Groupbox"

            local gbFrame = CreateInstance("Frame", {
                Name = "Groupbox_" .. gbName,
                Size = UDim2.fromOffset(160, 40),
                Position = UDim2.fromOffset(4, 4),
                BackgroundColor3 = Library.Theme.GroupboxColor,
                ClipsDescendants = false,
                ZIndex = 13,
                Parent = self.Page,
            })
            table.insert(Library.ThemeObjects, { Inst = gbFrame, Type = "Group" })
            ApplyLinoriaBorder(gbFrame, { CornerRadius = 2 })

            -- 그룹박스 상단 헤더 바
            local gbHeader = CreateInstance("Frame", {
                Name = "GBHeader",
                Size = UDim2.new(1, -2, 0, 18),
                Position = UDim2.fromOffset(1, 1),
                BackgroundColor3 = Library.Theme.SecondaryColor,
                BorderSizePixel = 0,
                ZIndex = 14,
                Parent = gbFrame,
            })
            table.insert(Library.ThemeObjects, { Inst = gbHeader, Type = "Sec" })

            local gbTitle = CreateInstance("TextLabel", {
                Name = "GBTitle",
                Size = UDim2.new(1, -8, 1, 0),
                Position = UDim2.fromOffset(5, 0),
                BackgroundTransparency = 1,
                Text = gbName,
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = Library.Theme.TextColor,
                ZIndex = 15,
                Parent = gbHeader,
            })
            table.insert(Library.ThemeObjects, { Inst = gbTitle, Type = "Text" })

            -- 헤더 아래 이중 선
            CreateInstance("Frame", {
                Size = UDim2.new(1, -2, 0, 1),
                Position = UDim2.fromOffset(1, 19),
                BackgroundColor3 = Library.Theme.OutlineDark,
                BorderSizePixel = 0,
                ZIndex = 14,
                Parent = gbFrame,
            })
            CreateInstance("Frame", {
                Size = UDim2.new(1, -2, 0, 1),
                Position = UDim2.fromOffset(1, 20),
                BackgroundColor3 = Library.Theme.OutlineLight,
                BorderSizePixel = 0,
                ZIndex = 14,
                Parent = gbFrame,
            })

            local itemContainer = CreateInstance("Frame", {
                Name = "Items",
                Size = UDim2.new(1, -8, 1, -24),
                Position = UDim2.fromOffset(4, 22),
                BackgroundTransparency = 1,
                ZIndex = 14,
                Parent = gbFrame,
            })

            local itemLayout = CreateInstance("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 4),
                Parent = itemContainer,
            })

            local gbObj = {
                Name = gbName,
                Frame = gbFrame,
                Container = itemContainer,
                Layout = itemLayout,
                Tab = self,
                OrderCounter = 0,
            }

            function gbObj:NextOrder()
                self.OrderCounter = self.OrderCounter + 1
                return self.OrderCounter
            end

            function gbObj:RecalculateHeight()
                local contentH = self.Layout.AbsoluteContentSize.Y
                local totalH = math.max(32, contentH + 28)
                self.Frame.Size = UDim2.fromOffset(self.Frame.Size.X.Offset, totalH)
            end

            itemLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                gbObj:RecalculateHeight()
                tabObj:ArrangeZigZag()
            end)

            -- 1. Toggle 위젯
            function gbObj:AddToggle(flag, cfg)
                cfg = cfg or {}
                local text = cfg.Text or flag
                local val = (cfg.Default == true)
                local callback = cfg.Callback

                local row = CreateInstance("Frame", {
                    Name = "Toggle_" .. flag,
                    Size = UDim2.new(1, 0, 0, 18),
                    BackgroundTransparency = 1,
                    LayoutOrder = self:NextOrder(),
                    ZIndex = 15,
                    Parent = itemContainer,
                })

                local box = CreateInstance("TextButton", {
                    Name = "CheckBox",
                    Size = UDim2.fromOffset(14, 14),
                    Position = UDim2.new(0, 0, 0.5, -7),
                    BackgroundColor3 = val and Library.Theme.AccentColor or Library.Theme.ElementColor,
                    Text = val and "✓" or "",
                    Font = Enum.Font.GothamBold,
                    TextSize = 10,
                    TextColor3 = Color3.fromRGB(255, 255, 255),
                    AutoButtonColor = false,
                    ZIndex = 16,
                    Parent = row,
                })
                ApplyLinoriaBorder(box, { CornerRadius = 2 })

                local lbl = CreateInstance("TextLabel", {
                    Name = "Label",
                    Size = UDim2.new(1, -20, 1, 0),
                    Position = UDim2.fromOffset(19, 0),
                    BackgroundTransparency = 1,
                    Text = text,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 16,
                    Parent = row,
                })
                table.insert(Library.ThemeObjects, { Inst = lbl, Type = "Text" })

                local option = {
                    Type = "Toggle",
                    Value = val,
                }

                function option:SetValue(newVal)
                    self.Value = (newVal == true)
                    Library.Flags[flag] = self.Value
                    box.BackgroundColor3 = self.Value and Library.Theme.AccentColor or Library.Theme.ElementColor
                    box.Text = self.Value and "✓" or ""
                    if callback then
                        task.spawn(callback, self.Value)
                    end
                end

                box.MouseButton1Click:Connect(function()
                    option:SetValue(not option.Value)
                end)

                Library.Flags[flag] = val
                Library.Options[flag] = option
                return option
            end

            -- 2. Button 위젯
            function gbObj:AddButton(cfg)
                cfg = cfg or {}
                local text = cfg.Text or "Button"
                local func = cfg.Func

                local btn = CreateInstance("TextButton", {
                    Name = "Btn_" .. text,
                    Size = UDim2.new(1, 0, 0, 20),
                    BackgroundColor3 = Library.Theme.ElementColor,
                    Text = text,
                    Font = Enum.Font.GothamBold,
                    TextSize = 10,
                    TextColor3 = Library.Theme.TextColor,
                    AutoButtonColor = false,
                    LayoutOrder = self:NextOrder(),
                    ZIndex = 15,
                    Parent = itemContainer,
                })
                table.insert(Library.ThemeObjects, { Inst = btn, Type = "Elem" })
                table.insert(Library.ThemeObjects, { Inst = btn, Type = "Text" })
                ApplyLinoriaBorder(btn, { CornerRadius = 2 })

                btn.MouseButton1Click:Connect(function()
                    TweenService:Create(btn, TweenInfo.new(0.08), { BackgroundColor3 = Library.Theme.AccentColor }):Play()
                    task.delay(0.12, function()
                        if btn and btn.Parent then
                            TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = Library.Theme.ElementColor }):Play()
                        end
                    end)
                    if func then
                        task.spawn(func)
                    end
                end)

                return btn
            end

            -- 3. Slider 위젯 (터치 슬라이드 완벽 지원)
            function gbObj:AddSlider(flag, cfg)
                cfg = cfg or {}
                local text = cfg.Text or flag
                local minVal = cfg.Min or 0
                local maxVal = cfg.Max or 100
                local decimals = cfg.Decimals or 0
                local callback = cfg.Callback

                local function RoundNum(n)
                    local clamped = math.clamp(n, minVal, maxVal)
                    if decimals <= 0 then
                        return math.floor(clamped + 0.5)
                    end
                    local mult = 10 ^ decimals
                    return math.floor(clamped * mult + 0.5) / mult
                end

                local curVal = RoundNum(cfg.Default or minVal)

                local holder = CreateInstance("Frame", {
                    Name = "Slider_" .. flag,
                    Size = UDim2.new(1, 0, 0, 26),
                    BackgroundTransparency = 1,
                    LayoutOrder = self:NextOrder(),
                    ZIndex = 15,
                    Parent = itemContainer,
                })

                local topRow = CreateInstance("Frame", {
                    Size = UDim2.new(1, 0, 0, 12),
                    BackgroundTransparency = 1,
                    ZIndex = 16,
                    Parent = holder,
                })

                local titleLbl = CreateInstance("TextLabel", {
                    Size = UDim2.new(0.68, 0, 1, 0),
                    BackgroundTransparency = 1,
                    Text = text,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 16,
                    Parent = topRow,
                })
                table.insert(Library.ThemeObjects, { Inst = titleLbl, Type = "Text" })

                local valLbl = CreateInstance("TextLabel", {
                    Size = UDim2.new(0.32, 0, 1, 0),
                    Position = UDim2.fromScale(0.68, 0),
                    BackgroundTransparency = 1,
                    Text = tostring(curVal),
                    Font = Enum.Font.GothamBold,
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextColor3 = Library.Theme.AccentColor,
                    ZIndex = 16,
                    Parent = topRow,
                })
                table.insert(Library.AccentObjects, valLbl)

                local barBg = CreateInstance("TextButton", {
                    Name = "SliderBar",
                    Size = UDim2.new(1, 0, 0, 11),
                    Position = UDim2.fromOffset(0, 14),
                    BackgroundColor3 = Library.Theme.ElementColor,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 16,
                    Parent = holder,
                })
                table.insert(Library.ThemeObjects, { Inst = barBg, Type = "Elem" })
                ApplyLinoriaBorder(barBg, { CornerRadius = 2 })

                local fill = CreateInstance("Frame", {
                    Name = "Fill",
                    Size = UDim2.new(0, 0, 1, -2),
                    Position = UDim2.fromOffset(1, 1),
                    BackgroundColor3 = Library.Theme.AccentColor,
                    BorderSizePixel = 0,
                    ZIndex = 17,
                    Parent = barBg,
                })
                table.insert(Library.AccentObjects, fill)

                local option = {
                    Type = "Slider",
                    Value = curVal,
                }

                function option:SetValue(newVal)
                    local v = RoundNum(tonumber(newVal) or minVal)
                    self.Value = v
                    Library.Flags[flag] = v
                    valLbl.Text = tostring(v)
                    local ratio = (maxVal == minVal) and 0 or ((v - minVal) / (maxVal - minVal))
                    ratio = math.clamp(ratio, 0, 1)
                    local innerW = math.max(0, barBg.AbsoluteSize.X - 2)
                    fill.Size = UDim2.fromOffset(math.floor(innerW * ratio), math.max(2, barBg.AbsoluteSize.Y - 2))
                    if callback then
                        task.spawn(callback, v)
                    end
                end

                local sliding = false
                local activeInput = nil

                local function UpdateFromX(posX)
                    local absPos = barBg.AbsolutePosition.X
                    local absSize = math.max(1, barBg.AbsoluteSize.X)
                    local alpha = math.clamp((posX - absPos) / absSize, 0, 1)
                    option:SetValue(minVal + (maxVal - minVal) * alpha)
                end

                barBg.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        sliding = true
                        activeInput = input
                        UpdateFromX(input.Position.X)
                        input.Changed:Connect(function()
                            if input.UserInputState == Enum.UserInputState.End and activeInput == input then
                                sliding = false
                                activeInput = nil
                            end
                        end)
                    end
                end)

                barBg.InputChanged:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                        activeInput = input
                    end
                end)

                UserInputService.InputChanged:Connect(function(input)
                    if sliding and input == activeInput then
                        UpdateFromX(input.Position.X)
                    end
                end)

                task.defer(function()
                    option:SetValue(curVal)
                end)

                Library.Flags[flag] = curVal
                Library.Options[flag] = option
                return option
            end

            -- 4. Dropdown 위젯 (Config List 등 선택용)
            function gbObj:AddDropdown(flag, cfg)
                cfg = cfg or {}
                local text = cfg.Text or flag
                local values = cfg.Values or {}
                local defaultVal = cfg.Default or values[1] or ""
                local callback = cfg.Callback

                local holder = CreateInstance("Frame", {
                    Name = "Dropdown_" .. flag,
                    Size = UDim2.new(1, 0, 0, 32),
                    BackgroundTransparency = 1,
                    LayoutOrder = self:NextOrder(),
                    ZIndex = 15,
                    Parent = itemContainer,
                })

                local lbl = CreateInstance("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 12),
                    BackgroundTransparency = 1,
                    Text = text,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 16,
                    Parent = holder,
                })
                table.insert(Library.ThemeObjects, { Inst = lbl, Type = "Text" })

                local selectBtn = CreateInstance("TextButton", {
                    Name = "SelectBtn",
                    Size = UDim2.new(1, 0, 0, 18),
                    Position = UDim2.fromOffset(0, 13),
                    BackgroundColor3 = Library.Theme.ElementColor,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 16,
                    Parent = holder,
                })
                table.insert(Library.ThemeObjects, { Inst = selectBtn, Type = "Elem" })
                ApplyLinoriaBorder(selectBtn, { CornerRadius = 2 })

                local selectedText = CreateInstance("TextLabel", {
                    Size = UDim2.new(1, -20, 1, 0),
                    Position = UDim2.fromOffset(6, 0),
                    BackgroundTransparency = 1,
                    Text = tostring(defaultVal),
                    Font = Enum.Font.GothamBold,
                    TextSize = 10,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 17,
                    Parent = selectBtn,
                })
                table.insert(Library.ThemeObjects, { Inst = selectedText, Type = "Text" })

                local arrowLbl = CreateInstance("TextLabel", {
                    Size = UDim2.fromOffset(16, 18),
                    Position = UDim2.new(1, -16, 0, 0),
                    BackgroundTransparency = 1,
                    Text = "▾",
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    TextColor3 = Library.Theme.AccentColor,
                    ZIndex = 17,
                    Parent = selectBtn,
                })
                table.insert(Library.AccentObjects, arrowLbl)

                -- 드롭다운 팝업 리스트 (ScreenGui 최상단에 띄워 잘림 방지)
                local popupFrame = CreateInstance("Frame", {
                    Name = "DropdownPopup_" .. flag,
                    Size = UDim2.fromOffset(150, 90),
                    Position = UDim2.fromOffset(0, 0),
                    BackgroundColor3 = Library.Theme.SecondaryColor,
                    Visible = false,
                    ZIndex = 80,
                    Parent = screenGui,
                })
                table.insert(Library.ThemeObjects, { Inst = popupFrame, Type = "Sec" })
                ApplyLinoriaBorder(popupFrame, { CornerRadius = 2 })

                local popupScroll = CreateInstance("ScrollingFrame", {
                    Size = UDim2.new(1, -4, 1, -4),
                    Position = UDim2.fromOffset(2, 2),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ScrollBarThickness = 2,
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    CanvasSize = UDim2.fromOffset(0, 0),
                    ZIndex = 81,
                    Parent = popupFrame,
                })

                CreateInstance("UIListLayout", {
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 2),
                    Parent = popupScroll,
                })

                local option = {
                    Type = "Dropdown",
                    Value = defaultVal,
                    Values = values,
                }

                local function RebuildPopupList()
                    for _, child in ipairs(popupScroll:GetChildren()) do
                        if child:IsA("TextButton") then
                            child:Destroy()
                        end
                    end

                    for i, v in ipairs(option.Values) do
                        local itemBtn = CreateInstance("TextButton", {
                            Name = "Item_" .. tostring(i),
                            Size = UDim2.new(1, 0, 0, 18),
                            BackgroundColor3 = (v == option.Value) and Library.Theme.AccentColor or Library.Theme.ElementColor,
                            Text = tostring(v),
                            Font = Enum.Font.Gotham,
                            TextSize = 10,
                            TextColor3 = Library.Theme.TextColor,
                            AutoButtonColor = false,
                            LayoutOrder = i,
                            ZIndex = 82,
                            Parent = popupScroll,
                        })
                        ApplyLinoriaBorder(itemBtn, { CornerRadius = 2 })

                        itemBtn.MouseButton1Click:Connect(function()
                            option:SetValue(v)
                            popupFrame.Visible = false
                        end)
                    end

                    local h = math.min(110, math.max(24, #option.Values * 20 + 6))
                    local w = math.max(120, selectBtn.AbsoluteSize.X)
                    popupFrame.Size = UDim2.fromOffset(w, h)
                end

                function option:SetValue(newVal)
                    self.Value = newVal
                    Library.Flags[flag] = newVal
                    selectedText.Text = tostring(newVal or "")
                    if callback then
                        task.spawn(callback, newVal)
                    end
                end

                function option:SetValues(newValues, newDefault)
                    self.Values = newValues or {}
                    RebuildPopupList()
                    if newDefault ~= nil then
                        self:SetValue(newDefault)
                    elseif #self.Values > 0 then
                        self:SetValue(self.Values[1])
                    else
                        self:SetValue("")
                    end
                end

                selectBtn.MouseButton1Click:Connect(function()
                    local nextVis = not popupFrame.Visible
                    if nextVis then
                        RebuildPopupList()
                        local absPos = selectBtn.AbsolutePosition
                        local absSize = selectBtn.AbsoluteSize
                        popupFrame.Position = UDim2.fromOffset(absPos.X, absPos.Y + absSize.Y + 2)
                    end
                    popupFrame.Visible = nextVis
                end)

                RebuildPopupList()
                Library.Flags[flag] = defaultVal
                Library.Options[flag] = option
                return option
            end

            -- 5. TextInput 위젯 (Config 이름 입력용)
            function gbObj:AddInput(flag, cfg)
                cfg = cfg or {}
                local text = cfg.Text or flag
                local placeholder = cfg.Placeholder or "Enter text..."
                local defaultVal = cfg.Default or ""
                local callback = cfg.Callback

                local holder = CreateInstance("Frame", {
                    Name = "Input_" .. flag,
                    Size = UDim2.new(1, 0, 0, 32),
                    BackgroundTransparency = 1,
                    LayoutOrder = self:NextOrder(),
                    ZIndex = 15,
                    Parent = itemContainer,
                })

                local lbl = CreateInstance("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 12),
                    BackgroundTransparency = 1,
                    Text = text,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 16,
                    Parent = holder,
                })
                table.insert(Library.ThemeObjects, { Inst = lbl, Type = "Text" })

                local boxBg = CreateInstance("Frame", {
                    Size = UDim2.new(1, 0, 0, 18),
                    Position = UDim2.fromOffset(0, 13),
                    BackgroundColor3 = Library.Theme.ElementColor,
                    ZIndex = 16,
                    Parent = holder,
                })
                table.insert(Library.ThemeObjects, { Inst = boxBg, Type = "Elem" })
                ApplyLinoriaBorder(boxBg, { CornerRadius = 2 })

                local textBox = CreateInstance("TextBox", {
                    Size = UDim2.new(1, -8, 1, 0),
                    Position = UDim2.fromOffset(4, 0),
                    BackgroundTransparency = 1,
                    Text = tostring(defaultVal),
                    PlaceholderText = placeholder,
                    PlaceholderColor3 = Library.Theme.SubTextColor,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 17,
                    Parent = boxBg,
                })
                table.insert(Library.ThemeObjects, { Inst = textBox, Type = "Text" })

                local option = {
                    Type = "Input",
                    Value = tostring(defaultVal),
                }

                function option:SetValue(newVal)
                    self.Value = tostring(newVal or "")
                    textBox.Text = self.Value
                    Library.Flags[flag] = self.Value
                    if callback then
                        task.spawn(callback, self.Value)
                    end
                end

                textBox.FocusLost:Connect(function()
                    option:SetValue(textBox.Text)
                end)

                Library.Flags[flag] = tostring(defaultVal)
                Library.Options[flag] = option
                return option
            end

            -- 6. ColorPicker 위젯 (SV Saturation/Value Map + Hue Bar + RGB 적용)
            function gbObj:AddColorPicker(flag, cfg)
                cfg = cfg or {}
                local text = cfg.Text or flag
                local defaultColor = cfg.Default or Color3.fromRGB(124, 92, 255)
                local callback = cfg.Callback

                local hInit, sInit, vInit = defaultColor:ToHSV()
                local state = {
                    Hue = hInit,
                    Sat = sInit,
                    Val = vInit,
                    Color = defaultColor,
                }

                local row = CreateInstance("Frame", {
                    Name = "ColorPicker_" .. flag,
                    Size = UDim2.new(1, 0, 0, 18),
                    BackgroundTransparency = 1,
                    LayoutOrder = self:NextOrder(),
                    ZIndex = 15,
                    Parent = itemContainer,
                })

                local lbl = CreateInstance("TextLabel", {
                    Size = UDim2.new(1, -34, 1, 0),
                    BackgroundTransparency = 1,
                    Text = text,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 16,
                    Parent = row,
                })
                table.insert(Library.ThemeObjects, { Inst = lbl, Type = "Text" })

                local previewBtn = CreateInstance("TextButton", {
                    Name = "ColorPreview",
                    Size = UDim2.fromOffset(28, 15),
                    Position = UDim2.new(1, -28, 0.5, -7),
                    BackgroundColor3 = defaultColor,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 16,
                    Parent = row,
                })
                ApplyLinoriaBorder(previewBtn, { CornerRadius = 2 })

                -- 컬러피커 팝업 패널 (모바일 터치 최적화 186x126)
                local pickerPanel = CreateInstance("Frame", {
                    Name = "ColorPickerPanel_" .. flag,
                    Size = UDim2.fromOffset(186, 128),
                    Position = UDim2.fromOffset(0, 0),
                    BackgroundColor3 = Library.Theme.SecondaryColor,
                    Visible = false,
                    ZIndex = 90,
                    Parent = screenGui,
                })
                table.insert(Library.ThemeObjects, { Inst = pickerPanel, Type = "Sec" })
                ApplyLinoriaBorder(pickerPanel, { CornerRadius = 2 })

                -- SV 맵
                local svBox = CreateInstance("TextButton", {
                    Name = "SVBox",
                    Size = UDim2.fromOffset(136, 92),
                    Position = UDim2.fromOffset(8, 8),
                    BackgroundColor3 = Color3.fromHSV(state.Hue, 1, 1),
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 91,
                    Parent = pickerPanel,
                })
                ApplyLinoriaBorder(svBox, { CornerRadius = 2 })

                CreateInstance("UIGradient", {
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
                    }),
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(1, 1),
                    }),
                    Parent = svBox,
                })

                local valOverlay = CreateInstance("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
                    BorderSizePixel = 0,
                    ZIndex = 92,
                    Parent = svBox,
                }, {
                    CreateInstance("UIGradient", {
                        Rotation = 90,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(1, 0),
                        }),
                    }),
                })

                local svCursor = CreateInstance("Frame", {
                    Size = UDim2.fromOffset(8, 8),
                    Position = UDim2.fromOffset(0, 0),
                    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                    ZIndex = 94,
                    Parent = svBox,
                }, {
                    CreateInstance("UICorner", { CornerRadius = UDim.new(1, 0) }),
                    CreateInstance("UIStroke", { Color = Color3.fromRGB(0, 0, 0), Thickness = 1.5 }),
                })

                -- Hue 세로 바
                local hueBar = CreateInstance("TextButton", {
                    Name = "HueBar",
                    Size = UDim2.fromOffset(22, 92),
                    Position = UDim2.fromOffset(152, 8),
                    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 91,
                    Parent = pickerPanel,
                })
                ApplyLinoriaBorder(hueBar, { CornerRadius = 2 })

                CreateInstance("UIGradient", {
                    Rotation = 90,
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
                        ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
                        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
                        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
                        ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
                        ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
                        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
                    }),
                    Parent = hueBar,
                })

                local hueCursor = CreateInstance("Frame", {
                    Size = UDim2.new(1, 2, 0, 3),
                    Position = UDim2.fromOffset(-1, 0),
                    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                    ZIndex = 94,
                    Parent = hueBar,
                }, {
                    CreateInstance("UIStroke", { Color = Color3.fromRGB(0, 0, 0), Thickness = 1 }),
                })

                -- 하단 RGB 값 + 닫기 버튼
                local rgbLabel = CreateInstance("TextLabel", {
                    Size = UDim2.new(1, -56, 0, 18),
                    Position = UDim2.fromOffset(8, 104),
                    BackgroundTransparency = 1,
                    Text = string.format("%d, %d, %d", math.floor(defaultColor.R * 255), math.floor(defaultColor.G * 255), math.floor(defaultColor.B * 255)),
                    Font = Enum.Font.Code,
                    TextSize = 9,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 92,
                    Parent = pickerPanel,
                })

                local doneBtn = CreateInstance("TextButton", {
                    Size = UDim2.fromOffset(42, 18),
                    Position = UDim2.new(1, -50, 0, 104),
                    BackgroundColor3 = Library.Theme.ElementColor,
                    Text = "Done",
                    Font = Enum.Font.GothamBold,
                    TextSize = 9,
                    TextColor3 = Library.Theme.TextColor,
                    AutoButtonColor = false,
                    ZIndex = 92,
                    Parent = pickerPanel,
                })
                ApplyLinoriaBorder(doneBtn, { CornerRadius = 2 })

                doneBtn.MouseButton1Click:Connect(function()
                    pickerPanel.Visible = false
                end)

                local option = {
                    Type = "ColorPicker",
                    Value = defaultColor,
                }

                local function RefreshVisuals()
                    local col = Color3.fromHSV(state.Hue, state.Sat, state.Val)
                    state.Color = col
                    option.Value = col
                    Library.Flags[flag] = col
                    previewBtn.BackgroundColor3 = col
                    svBox.BackgroundColor3 = Color3.fromHSV(state.Hue, 1, 1)

                    local svW = math.max(1, svBox.AbsoluteSize.X)
                    local svH = math.max(1, svBox.AbsoluteSize.Y)
                    svCursor.Position = UDim2.fromOffset(
                        math.clamp(state.Sat * svW - 4, -2, svW - 6),
                        math.clamp((1 - state.Val) * svH - 4, -2, svH - 6)
                    )

                    local hBarH = math.max(1, hueBar.AbsoluteSize.Y)
                    hueCursor.Position = UDim2.fromOffset(-1, math.clamp(state.Hue * hBarH - 1, 0, hBarH - 2))

                    rgbLabel.Text = string.format(
                        "%d, %d, %d",
                        math.floor(col.R * 255 + 0.5),
                        math.floor(col.G * 255 + 0.5),
                        math.floor(col.B * 255 + 0.5)
                    )

                    if callback then
                        task.spawn(callback, col)
                    end
                end

                function option:SetValue(newColor)
                    if typeof(newColor) == "table" and newColor.R and newColor.G and newColor.B then
                        newColor = Color3.new(newColor.R, newColor.G, newColor.B)
                    end
                    if typeof(newColor) ~= "Color3" then
                        return
                    end
                    local h, s, v = newColor:ToHSV()
                    state.Hue = h
                    state.Sat = s
                    state.Val = v
                    RefreshVisuals()
                end

                local draggingSV = false
                local draggingHue = false
                local activeInput = nil

                local function UpdateSV(pos)
                    local x0 = svBox.AbsolutePosition.X
                    local y0 = svBox.AbsolutePosition.Y
                    local w = math.max(1, svBox.AbsoluteSize.X)
                    local h = math.max(1, svBox.AbsoluteSize.Y)
                    state.Sat = math.clamp((pos.X - x0) / w, 0, 1)
                    state.Val = 1 - math.clamp((pos.Y - y0) / h, 0, 1)
                    RefreshVisuals()
                end

                local function UpdateHue(posY)
                    local y0 = hueBar.AbsolutePosition.Y
                    local h = math.max(1, hueBar.AbsoluteSize.Y)
                    state.Hue = math.clamp((posY - y0) / h, 0, 1)
                    RefreshVisuals()
                end

                svBox.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        draggingSV = true
                        activeInput = input
                        UpdateSV(input.Position)
                        input.Changed:Connect(function()
                            if input.UserInputState == Enum.UserInputState.End and activeInput == input then
                                draggingSV = false
                                activeInput = nil
                            end
                        end)
                    end
                end)

                hueBar.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        draggingHue = true
                        activeInput = input
                        UpdateHue(input.Position.Y)
                        input.Changed:Connect(function()
                            if input.UserInputState == Enum.UserInputState.End and activeInput == input then
                                draggingHue = false
                                activeInput = nil
                            end
                        end)
                    end
                end)

                UserInputService.InputChanged:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                        if draggingSV and (activeInput == nil or input == activeInput) then
                            UpdateSV(input.Position)
                        elseif draggingHue and (activeInput == nil or input == activeInput) then
                            UpdateHue(input.Position.Y)
                        end
                    end
                end)

                previewBtn.MouseButton1Click:Connect(function()
                    local nextVis = not pickerPanel.Visible
                    if nextVis then
                        local p = previewBtn.AbsolutePosition
                        local cam = workspace.CurrentCamera
                        local xPos = p.X - 150
                        local yPos = p.Y + 20
                        if cam then
                            xPos = math.clamp(xPos, 6, cam.ViewportSize.X - pickerPanel.AbsoluteSize.X - 6)
                            yPos = math.clamp(yPos, 6, cam.ViewportSize.Y - pickerPanel.AbsoluteSize.Y - 6)
                        end
                        pickerPanel.Position = UDim2.fromOffset(xPos, yPos)
                        pickerPanel.Visible = true
                        task.defer(RefreshVisuals)
                    else
                        pickerPanel.Visible = false
                    end
                end)

                task.defer(RefreshVisuals)
                Library.Flags[flag] = defaultColor
                Library.Options[flag] = option
                return option
            end

            -- 7. Keybind 위젯 (메뉴 키바인드 및 일반 키바인드)
            function gbObj:AddKeybind(flag, cfg)
                cfg = cfg or {}
                local text = cfg.Text or flag
                local defaultKey = cfg.Default or Enum.KeyCode.RightShift
                local callback = cfg.Callback

                local row = CreateInstance("Frame", {
                    Name = "Keybind_" .. flag,
                    Size = UDim2.new(1, 0, 0, 18),
                    BackgroundTransparency = 1,
                    LayoutOrder = self:NextOrder(),
                    ZIndex = 15,
                    Parent = itemContainer,
                })

                local lbl = CreateInstance("TextLabel", {
                    Size = UDim2.new(1, -62, 1, 0),
                    BackgroundTransparency = 1,
                    Text = text,
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = Library.Theme.TextColor,
                    ZIndex = 16,
                    Parent = row,
                })
                table.insert(Library.ThemeObjects, { Inst = lbl, Type = "Text" })

                local keyBtn = CreateInstance("TextButton", {
                    Name = "KeyBtn",
                    Size = UDim2.fromOffset(58, 16),
                    Position = UDim2.new(1, -58, 0.5, -8),
                    BackgroundColor3 = Library.Theme.ElementColor,
                    Text = (typeof(defaultKey) == "EnumItem") and defaultKey.Name or tostring(defaultKey),
                    Font = Enum.Font.GothamBold,
                    TextSize = 9,
                    TextColor3 = Library.Theme.AccentColor,
                    AutoButtonColor = false,
                    ZIndex = 16,
                    Parent = row,
                })
                table.insert(Library.ThemeObjects, { Inst = keyBtn, Type = "Elem" })
                table.insert(Library.AccentObjects, keyBtn)
                ApplyLinoriaBorder(keyBtn, { CornerRadius = 2 })

                local listening = false
                local option = {
                    Type = "Keybind",
                    Value = (typeof(defaultKey) == "EnumItem") and defaultKey.Name or tostring(defaultKey),
                    KeyCode = (typeof(defaultKey) == "EnumItem") and defaultKey or Enum.KeyCode.RightShift,
                }

                function option:SetValue(newKey)
                    local kc = newKey
                    if typeof(newKey) == "string" then
                        local ok, found = pcall(function()
                            return Enum.KeyCode[newKey]
                        end)
                        if ok and found then
                            kc = found
                        end
                    end
                    if typeof(kc) == "EnumItem" then
                        self.KeyCode = kc
                        self.Value = kc.Name
                        keyBtn.Text = kc.Name
                        Library.Flags[flag] = kc.Name
                        if callback then
                            task.spawn(callback, kc)
                        end
                    end
                end

                keyBtn.MouseButton1Click:Connect(function()
                    listening = true
                    keyBtn.Text = "[...]"
                end)

                UserInputService.InputBegan:Connect(function(input, gp)
                    if listening then
                        if input.UserInputType == Enum.UserInputType.Keyboard then
                            listening = false
                            option:SetValue(input.KeyCode)
                        end
                        return
                    end
                end)

                Library.Flags[flag] = option.Value
                Library.Options[flag] = option
                return option
            end

            table.insert(self.Groupboxes, gbObj)
            self:ArrangeZigZag()
            return gbObj
        end

        table.insert(windowState.Tabs, tabObj)
        if #windowState.Tabs == 1 then
            tabObj:Select()
        end

        return tabObj
    end

    windowState.WindowFrame = mainFrame
    windowState.ToggleHolder = toggleHolder
    return windowState
end

return Library
