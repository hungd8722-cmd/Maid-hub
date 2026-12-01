--[[
    ██████╗  █████╗ ███████╗███████╗███╗   ██╗    ██╗  ██╗██╗   ██╗██████╗ 
    ██╔══██╗██╔══██╗╚══███╔╝██╔════╝████╗  ██║    ██║  ██║██║   ██║██╔══██╗
    ██████╔╝███████║  ███╔╝ █████╗  ██╔██╗ ██║    ███████║██║   ██║██████╔╝
    ██╔══██╗██╔══██║ ███╔╝  ██╔══╝  ██║╚██╗██║    ██╔══██║██║   ██║██╔══██╗
    ██║  ██║██║  ██║███████╗███████╗██║ ╚████║    ██║  ██║╚██████╔╝██████╔╝
    ╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚══════╝╚═╝  ╚═══╝    ╚═╝  ╚═╝ ╚═════╝ ╚═════╝ 
    
    Script  : Razen Hub
    Game    : Vox Seas
    Author  : Razen Hub Dev
    Version : 1.0.0
]]--

-- ============================================================
-- [ SERVICES ]
-- ============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local CoreGui           = game:GetService("CoreGui")
local HttpService       = game:GetService("HttpService")

-- ============================================================
-- [ LOCALS ]
-- ============================================================
local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")
local Character   = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid    = Character:WaitForChild("Humanoid")
local RootPart    = Character:WaitForChild("HumanoidRootPart")
local Camera      = Workspace.CurrentCamera

-- ============================================================
-- [ STATE TABLE ]
-- Centralized toggle/value state — no globals scattered around
-- ============================================================
local State = {
    -- Main
    AutoFarm        = false,
    AutoCollect     = false,
    AutoSell        = false,

    -- Player
    WalkSpeed       = 16,
    JumpPower       = 50,
    InfiniteJump    = false,
    NoFall          = false,
    NoclipActive    = false,
    AntiVoid        = false,

    -- Combat
    AutoAttack      = false,
    SilentAim       = false,
    AimPart         = "Head",
    AimFOV          = 120,
    ShowFOV         = false,

    -- Farm
    AutoFarmEnabled = false,
    AutoFarmMob     = "Enemy",
    FarmRadius      = 50,
    AutoFarmLoop    = nil,

    -- Settings
    Notifications   = true,
    KeybindOpen     = Enum.KeyCode.RightShift,
    UIScale         = 1,
}

-- ============================================================
-- [ CONNECTIONS REGISTRY ]
-- Keeps every connection so we can safely disconnect on toggle
-- ============================================================
local Connections = {}

local function AddConnection(name, conn)
    if Connections[name] then
        pcall(function() Connections[name]:Disconnect() end)
    end
    Connections[name] = conn
end

local function RemoveConnection(name)
    if Connections[name] then
        pcall(function() Connections[name]:Disconnect() end)
        Connections[name] = nil
    end
end

-- ============================================================
-- [ UTILITY ]
-- ============================================================
local Util = {}

function Util.Notify(title, msg, duration)
    if not State.Notifications then return end
    duration = duration or 3
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title    = title,
            Text     = msg,
            Duration = duration,
        })
    end)
end

function Util.Tween(obj, props, t, style, dir)
    style = style or Enum.EasingStyle.Quad
    dir   = dir   or Enum.EasingDirection.Out
    local info = TweenInfo.new(t or 0.2, style, dir)
    TweenService:Create(obj, info, props):Play()
end

function Util.GetCharacter()
    Character = LocalPlayer.Character
    if Character then
        Humanoid = Character:FindFirstChildOfClass("Humanoid")
        RootPart = Character:FindFirstChild("HumanoidRootPart")
    end
    return Character, Humanoid, RootPart
end

function Util.GetNearestEnemy(radius, targetName)
    local nearest, nearestDist = nil, radius or math.huge
    local _, _, root = Util.GetCharacter()
    if not root then return nil end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local dist = (hrp.Position - root.Position).Magnitude
                if dist < nearestDist then
                    nearest     = plr.Character
                    nearestDist = dist
                end
            end
        end
    end

    -- Also scan workspace NPCs
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj ~= Character then
            local hrp = obj:FindFirstChild("HumanoidRootPart")
            local hum = obj:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local nameMatch = targetName == nil or obj.Name:lower():find(targetName:lower())
                if nameMatch then
                    local dist = (hrp.Position - root.Position).Magnitude
                    if dist < nearestDist then
                        nearest     = obj
                        nearestDist = dist
                    end
                end
            end
        end
    end

    return nearest
end

-- ============================================================
-- [ THEME ]
-- ============================================================
local Theme = {
    BG          = Color3.fromRGB(10,  12,  20),
    BGSecondary = Color3.fromRGB(15,  18,  30),
    Surface     = Color3.fromRGB(20,  24,  40),
    SurfaceHov  = Color3.fromRGB(28,  34,  55),
    Accent      = Color3.fromRGB(50, 120, 220),
    AccentDark  = Color3.fromRGB(30,  80, 160),
    TextPrimary = Color3.fromRGB(220, 225, 240),
    TextSub     = Color3.fromRGB(120, 130, 160),
    Success     = Color3.fromRGB(50,  200, 100),
    Danger      = Color3.fromRGB(220,  60,  60),
    Border      = Color3.fromRGB(35,  42,  70),
    TabActive   = Color3.fromRGB(50, 120, 220),
    TabInactive = Color3.fromRGB(20,  24,  40),
    Toggle_ON   = Color3.fromRGB(50,  200, 100),
    Toggle_OFF  = Color3.fromRGB(60,  30,  30),
    Knob_ON     = Color3.fromRGB(230, 255, 230),
    Knob_OFF    = Color3.fromRGB(160, 160, 160),
    Shadow      = Color3.fromRGB(0,   0,   0),
}

-- ============================================================
-- [ GUI BUILDER HELPERS ]
-- ============================================================
local GUI = {}

function GUI.Make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do
        pcall(function() obj[k] = v end)
    end
    if parent then obj.Parent = parent end
    return obj
end

function GUI.Corner(radius, parent)
    return GUI.Make("UICorner", {CornerRadius = UDim.new(0, radius or 6)}, parent)
end

function GUI.Stroke(color, thickness, parent)
    return GUI.Make("UIStroke", {Color = color or Theme.Border, Thickness = thickness or 1}, parent)
end

function GUI.Padding(all, parent)
    return GUI.Make("UIPadding", {
        PaddingLeft   = UDim.new(0, all),
        PaddingRight  = UDim.new(0, all),
        PaddingTop    = UDim.new(0, all),
        PaddingBottom = UDim.new(0, all),
    }, parent)
end

function GUI.ListLayout(parent, dir, padding, halign, valign)
    return GUI.Make("UIListLayout", {
        FillDirection       = dir or Enum.FillDirection.Vertical,
        Padding             = UDim.new(0, padding or 6),
        HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
        VerticalAlignment   = valign or Enum.VerticalAlignment.Top,
        SortOrder           = Enum.SortOrder.LayoutOrder,
    }, parent)
end

-- ============================================================
-- [ COMPONENT BUILDERS ]
-- ============================================================

-- Label
function GUI.Label(parent, text, size, color, layoutOrder)
    local lbl = GUI.Make("TextLabel", {
        Text               = text,
        TextSize           = size or 13,
        TextColor3         = color or Theme.TextPrimary,
        Font               = Enum.Font.GothamMedium,
        BackgroundTransparency = 1,
        Size               = UDim2.new(1, 0, 0, 20),
        TextXAlignment     = Enum.TextXAlignment.Left,
        LayoutOrder        = layoutOrder or 0,
    }, parent)
    return lbl
end

-- Toggle Button (clean pill style)
function GUI.Toggle(parent, label, default, callback, layoutOrder)
    local row = GUI.Make("Frame", {
        Size            = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Theme.Surface,
        LayoutOrder     = layoutOrder or 0,
    }, parent)
    GUI.Corner(6, row)
    GUI.Padding(10, row)

    local lbl = GUI.Make("TextLabel", {
        Text               = label,
        TextSize           = 13,
        TextColor3         = Theme.TextPrimary,
        Font               = Enum.Font.GothamMedium,
        BackgroundTransparency = 1,
        Size               = UDim2.new(1, -50, 1, 0),
        TextXAlignment     = Enum.TextXAlignment.Left,
    }, row)

    local track = GUI.Make("Frame", {
        Size             = UDim2.new(0, 40, 0, 20),
        Position         = UDim2.new(1, -40, 0.5, -10),
        BackgroundColor3 = default and Theme.Toggle_ON or Theme.Toggle_OFF,
        AnchorPoint      = Vector2.new(0, 0),
    }, row)
    GUI.Corner(10, track)

    local knob = GUI.Make("Frame", {
        Size             = UDim2.new(0, 14, 0, 14),
        Position         = default and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
        BackgroundColor3 = default and Theme.Knob_ON or Theme.Knob_OFF,
    }, track)
    GUI.Corner(7, knob)

    local state = default or false

    local btn = GUI.Make("TextButton", {
        Size               = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text               = "",
    }, row)

    btn.MouseButton1Click:Connect(function()
        state = not state
        Util.Tween(track, {BackgroundColor3 = state and Theme.Toggle_ON or Theme.Toggle_OFF}, 0.15)
        Util.Tween(knob, {
            Position         = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
            BackgroundColor3 = state and Theme.Knob_ON or Theme.Knob_OFF,
        }, 0.15)
        pcall(callback, state)
    end)

    -- hover
    btn.MouseEnter:Connect(function()
        Util.Tween(row, {BackgroundColor3 = Theme.SurfaceHov}, 0.1)
    end)
    btn.MouseLeave:Connect(function()
        Util.Tween(row, {BackgroundColor3 = Theme.Surface}, 0.1)
    end)

    return row
end

-- Slider
function GUI.Slider(parent, label, min, max, default, callback, layoutOrder)
    local row = GUI.Make("Frame", {
        Size             = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = Theme.Surface,
        LayoutOrder      = layoutOrder or 0,
    }, parent)
    GUI.Corner(6, row)
    GUI.Padding(10, row)

    local topRow = GUI.Make("Frame", {
        Size               = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
    }, row)

    local lbl = GUI.Make("TextLabel", {
        Text               = label,
        TextSize           = 13,
        TextColor3         = Theme.TextPrimary,
        Font               = Enum.Font.GothamMedium,
        BackgroundTransparency = 1,
        Size               = UDim2.new(0.7, 0, 1, 0),
        TextXAlignment     = Enum.TextXAlignment.Left,
    }, topRow)

    local valLbl = GUI.Make("TextLabel", {
        Text               = tostring(default),
        TextSize           = 13,
        TextColor3         = Theme.Accent,
        Font               = Enum.Font.GothamMedium,
        BackgroundTransparency = 1,
        Size               = UDim2.new(0.3, 0, 1, 0),
        Position           = UDim2.new(0.7, 0, 0, 0),
        TextXAlignment     = Enum.TextXAlignment.Right,
    }, topRow)

    local track = GUI.Make("Frame", {
        Size             = UDim2.new(1, 0, 0, 6),
        Position         = UDim2.new(0, 0, 0, 30),
        BackgroundColor3 = Theme.BGSecondary,
    }, row)
    GUI.Corner(3, track)

    local pct = (default - min) / (max - min)
    local fill = GUI.Make("Frame", {
        Size             = UDim2.new(pct, 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
    }, track)
    GUI.Corner(3, fill)

    local knob = GUI.Make("Frame", {
        Size             = UDim2.new(0, 12, 0, 12),
        Position         = UDim2.new(pct, -6, 0.5, -6),
        BackgroundColor3 = Theme.TextPrimary,
    }, track)
    GUI.Corner(6, knob)

    local dragging = false

    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
        end
    end)

    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement
        or inp.UserInputType == Enum.UserInputType.Touch) then
            local trackAbs = track.AbsolutePosition
            local trackSize = track.AbsoluteSize
            local relX = math.clamp(inp.Position.X - trackAbs.X, 0, trackSize.X)
            local newPct = relX / trackSize.X
            local val = math.floor(min + (max - min) * newPct)
            valLbl.Text = tostring(val)
            fill.Size = UDim2.new(newPct, 0, 1, 0)
            knob.Position = UDim2.new(newPct, -6, 0.5, -6)
            pcall(callback, val)
        end
    end)

    return row
end

-- Button
function GUI.Button(parent, text, callback, layoutOrder)
    local btn = GUI.Make("TextButton", {
        Text             = text,
        TextSize         = 13,
        TextColor3       = Theme.TextPrimary,
        Font             = Enum.Font.GothamMedium,
        BackgroundColor3 = Theme.Accent,
        Size             = UDim2.new(1, 0, 0, 34),
        AutoButtonColor  = false,
        LayoutOrder      = layoutOrder or 0,
    }, parent)
    GUI.Corner(6, btn)

    btn.MouseButton1Click:Connect(function()
        Util.Tween(btn, {BackgroundColor3 = Theme.AccentDark}, 0.08)
        task.delay(0.15, function()
            Util.Tween(btn, {BackgroundColor3 = Theme.Accent}, 0.08)
        end)
        pcall(callback)
    end)
    btn.MouseEnter:Connect(function()
        Util.Tween(btn, {BackgroundColor3 = Theme.AccentDark}, 0.1)
    end)
    btn.MouseLeave:Connect(function()
        Util.Tween(btn, {BackgroundColor3 = Theme.Accent}, 0.1)
    end)

    return btn
end

-- Dropdown (simple)
function GUI.Dropdown(parent, label, options, default, callback, layoutOrder)
    local open = false
    local selected = default or options[1]

    local container = GUI.Make("Frame", {
        Size             = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Theme.Surface,
        ClipsDescendants = true,
        LayoutOrder      = layoutOrder or 0,
    }, parent)
    GUI.Corner(6, container)

    local header = GUI.Make("TextButton", {
        Size               = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Text               = "",
    }, container)

    local headerLbl = GUI.Make("TextLabel", {
        Text               = label .. ":  " .. selected,
        TextSize           = 13,
        TextColor3         = Theme.TextPrimary,
        Font               = Enum.Font.GothamMedium,
        BackgroundTransparency = 1,
        Size               = UDim2.new(1, -20, 1, 0),
        Position           = UDim2.new(0, 10, 0, 0),
        TextXAlignment     = Enum.TextXAlignment.Left,
    }, container)

    local arrow = GUI.Make("TextLabel", {
        Text               = "▼",
        TextSize           = 10,
        TextColor3         = Theme.TextSub,
        Font               = Enum.Font.GothamMedium,
        BackgroundTransparency = 1,
        Size               = UDim2.new(0, 20, 0, 36),
        Position           = UDim2.new(1, -24, 0, 0),
        TextXAlignment     = Enum.TextXAlignment.Center,
    }, container)

    local optionContainer = GUI.Make("Frame", {
        Size               = UDim2.new(1, 0, 0, #options * 30),
        Position           = UDim2.new(0, 0, 0, 36),
        BackgroundTransparency = 1,
    }, container)
    GUI.ListLayout(optionContainer, nil, 2)

    for _, opt in ipairs(options) do
        local optBtn = GUI.Make("TextButton", {
            Text             = opt,
            TextSize         = 12,
            TextColor3       = opt == selected and Theme.Accent or Theme.TextPrimary,
            Font             = Enum.Font.GothamMedium,
            BackgroundColor3 = Theme.SurfaceHov,
            Size             = UDim2.new(1, 0, 0, 28),
            AutoButtonColor  = false,
        }, optionContainer)
        GUI.Corner(4, optBtn)

        optBtn.MouseButton1Click:Connect(function()
            selected = opt
            headerLbl.Text = label .. ":  " .. selected
            open = false
            container.Size = UDim2.new(1, 0, 0, 36)
            pcall(callback, opt)
        end)
    end

    header.MouseButton1Click:Connect(function()
        open = not open
        local targetH = open and (36 + #options * 30 + 4) or 36
        Util.Tween(container, {Size = UDim2.new(1, 0, 0, targetH)}, 0.15)
        arrow.Text = open and "▲" or "▼"
    end)

    return container
end

-- Separator
function GUI.Sep(parent, layoutOrder)
    local f = GUI.Make("Frame", {
        Size             = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Theme.Border,
        LayoutOrder      = layoutOrder or 0,
    }, parent)
    return f
end

-- Section Header
function GUI.Section(parent, text, layoutOrder)
    local lbl = GUI.Make("TextLabel", {
        Text               = "── " .. text .. " ──",
        TextSize           = 11,
        TextColor3         = Theme.TextSub,
        Font               = Enum.Font.GothamMedium,
        BackgroundTransparency = 1,
        Size               = UDim2.new(1, 0, 0, 22),
        TextXAlignment     = Enum.TextXAlignment.Center,
        LayoutOrder        = layoutOrder or 0,
    }, parent)
    return lbl
end

-- ============================================================
-- [ MAIN GUI CONSTRUCTION ]
-- ============================================================

-- Clean up existing
pcall(function()
    if CoreGui:FindFirstChild("RazenHub_VS") then
        CoreGui:FindFirstChild("RazenHub_VS"):Destroy()
    end
end)

local ScreenGui = GUI.Make("ScreenGui", {
    Name             = "RazenHub_VS",
    ResetOnSpawn     = false,
    ZIndexBehavior   = Enum.ZIndexBehavior.Sibling,
    DisplayOrder     = 999,
}, CoreGui)

-- Main Window
local Window = GUI.Make("Frame", {
    Name             = "Window",
    Size             = UDim2.new(0, 520, 0, 420),
    Position         = UDim2.new(0.5, -260, 0.5, -210),
    BackgroundColor3 = Theme.BG,
    ClipsDescendants = false,
}, ScreenGui)
GUI.Corner(10, Window)
GUI.Stroke(Theme.Border, 1, Window)

-- Drop shadow
local Shadow = GUI.Make("ImageLabel", {
    Size               = UDim2.new(1, 30, 1, 30),
    Position           = UDim2.new(0, -15, 0, -15),
    BackgroundTransparency = 1,
    Image              = "rbxassetid://6014261993",
    ImageColor3        = Color3.fromRGB(0, 0, 0),
    ImageTransparency  = 0.4,
    ScaleType          = Enum.ScaleType.Slice,
    SliceCenter        = Rect.new(49, 49, 450, 450),
    ZIndex             = -1,
}, Window)

-- ── TITLE BAR ──
local TitleBar = GUI.Make("Frame", {
    Name             = "TitleBar",
    Size             = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = Theme.BGSecondary,
}, Window)
GUI.Corner(10, TitleBar)

-- bottom-cover to square off the bottom corners of titlebar
GUI.Make("Frame", {
    Size             = UDim2.new(1, 0, 0, 10),
    Position         = UDim2.new(0, 0, 1, -10),
    BackgroundColor3 = Theme.BGSecondary,
    ZIndex           = 1,
}, TitleBar)

-- Logo accent bar
GUI.Make("Frame", {
    Size             = UDim2.new(0, 3, 0, 24),
    Position         = UDim2.new(0, 12, 0.5, -12),
    BackgroundColor3 = Theme.Accent,
    ZIndex           = 2,
}, TitleBar)
GUI.Corner(2, TitleBar:FindFirstChildOfClass("Frame"):FindFirstChildOfClass("UICorner") and TitleBar or TitleBar)

-- Title text
local TitleLbl = GUI.Make("TextLabel", {
    Text               = "Razen Hub",
    TextSize           = 16,
    TextColor3         = Theme.TextPrimary,
    Font               = Enum.Font.GothamBold,
    BackgroundTransparency = 1,
    Size               = UDim2.new(0, 160, 1, 0),
    Position           = UDim2.new(0, 22, 0, 0),
    TextXAlignment     = Enum.TextXAlignment.Left,
    ZIndex             = 3,
}, TitleBar)

-- Subtitle
GUI.Make("TextLabel", {
    Text               = "Vox Seas",
    TextSize           = 11,
    TextColor3         = Theme.TextSub,
    Font               = Enum.Font.Gotham,
    BackgroundTransparency = 1,
    Size               = UDim2.new(0, 160, 1, 0),
    Position           = UDim2.new(0, 22, 0, 18),
    TextXAlignment     = Enum.TextXAlignment.Left,
    ZIndex             = 3,
}, TitleBar)

-- Close button
local CloseBtn = GUI.Make("TextButton", {
    Text             = "✕",
    TextSize         = 14,
    TextColor3       = Theme.TextSub,
    Font             = Enum.Font.GothamBold,
    BackgroundColor3 = Theme.BG,
    Size             = UDim2.new(0, 28, 0, 28),
    Position         = UDim2.new(1, -38, 0.5, -14),
    AutoButtonColor  = false,
    ZIndex           = 3,
}, TitleBar)
GUI.Corner(14, CloseBtn)

local MinBtn = GUI.Make("TextButton", {
    Text             = "─",
    TextSize         = 12,
    TextColor3       = Theme.TextSub,
    Font             = Enum.Font.GothamBold,
    BackgroundColor3 = Theme.BG,
    Size             = UDim2.new(0, 28, 0, 28),
    Position         = UDim2.new(1, -70, 0.5, -14),
    AutoButtonColor  = false,
    ZIndex           = 3,
}, TitleBar)
GUI.Corner(14, MinBtn)

-- ── TAB BAR ──
local TabBar = GUI.Make("Frame", {
    Name             = "TabBar",
    Size             = UDim2.new(0, 110, 1, -44),
    Position         = UDim2.new(0, 0, 0, 44),
    BackgroundColor3 = Theme.BGSecondary,
}, Window)

-- Right border line on tabbar
GUI.Make("Frame", {
    Size             = UDim2.new(0, 1, 1, 0),
    Position         = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = Theme.Border,
}, TabBar)

local TabList = GUI.Make("Frame", {
    Size               = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
}, TabBar)
GUI.ListLayout(TabList, nil, 2)
GUI.Padding(8, TabList)

-- ── CONTENT AREA ──
local ContentArea = GUI.Make("Frame", {
    Name             = "ContentArea",
    Size             = UDim2.new(1, -110, 1, -44),
    Position         = UDim2.new(0, 110, 0, 44),
    BackgroundTransparency = 1,
}, Window)

-- ============================================================
-- [ TAB SYSTEM ]
-- ============================================================
local Tabs = {}
local ActiveTab = nil

local function CreateTab(name, icon)
    -- Tab button
    local tabBtn = GUI.Make("TextButton", {
        Text             = icon .. "  " .. name,
        TextSize         = 12,
        TextColor3       = Theme.TextSub,
        Font             = Enum.Font.GothamMedium,
        BackgroundColor3 = Theme.TabInactive,
        Size             = UDim2.new(1, 0, 0, 34),
        AutoButtonColor  = false,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, TabList)
    GUI.Corner(6, tabBtn)
    GUI.Padding(10, tabBtn)

    -- Active indicator bar
    local indicator = GUI.Make("Frame", {
        Size             = UDim2.new(0, 3, 0, 20),
        Position         = UDim2.new(0, -8, 0.5, -10),
        BackgroundColor3 = Theme.Accent,
        Visible          = false,
    }, tabBtn)
    GUI.Corner(2, indicator)

    -- Content scroll frame
    local scrollFrame = GUI.Make("ScrollingFrame", {
        Size               = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Accent,
        CanvasSize         = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible            = false,
    }, ContentArea)
    GUI.Padding(10, scrollFrame)
    GUI.ListLayout(scrollFrame, nil, 6)

    local tab = {
        Button    = tabBtn,
        Scroll    = scrollFrame,
        Indicator = indicator,
        Name      = name,
    }
    Tabs[name] = tab

    tabBtn.MouseButton1Click:Connect(function()
        -- Deactivate all
        for _, t in pairs(Tabs) do
            t.Scroll.Visible  = false
            t.Indicator.Visible = false
            Util.Tween(t.Button, {
                BackgroundColor3 = Theme.TabInactive,
                TextColor3       = Theme.TextSub,
            }, 0.1)
        end
        -- Activate this
        scrollFrame.Visible   = true
        indicator.Visible     = true
        Util.Tween(tabBtn, {
            BackgroundColor3 = Theme.SurfaceHov,
            TextColor3       = Theme.TextPrimary,
        }, 0.1)
        ActiveTab = name
    end)

    return scrollFrame
end

-- ============================================================
-- [ BUILD TABS ]
-- ============================================================
local MainTab     = CreateTab("Main",     "⚙")
local PlayerTab   = CreateTab("Player",   "👤")
local CombatTab   = CreateTab("Combat",   "⚔")
local FarmTab     = CreateTab("Farm",     "🌾")
local TeleportTab = CreateTab("Teleport", "🌀")
local SettingsTab = CreateTab("Settings", "🔧")

-- Activate Main by default
task.defer(function()
    Tabs["Main"].Button.MouseButton1Click:Fire()
end)

-- ============================================================
-- [ DRAGGING ]
-- ============================================================
local dragging, dragInput, dragStart, startPos = false, nil, nil, nil

TitleBar.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then
        dragging   = true
        dragStart  = inp.Position
        startPos   = Window.Position
        inp.Changed:Connect(function()
            if inp.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

TitleBar.InputChanged:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseMovement
    or inp.UserInputType == Enum.UserInputType.Touch then
        dragInput = inp
    end
end)

UserInputService.InputChanged:Connect(function(inp)
    if inp == dragInput and dragging then
        local delta = inp.Position - dragStart
        Window.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

-- ============================================================
-- [ CLOSE / MINIMIZE ]
-- ============================================================
local minimized = false
local normalSize = Window.Size

CloseBtn.MouseButton1Click:Connect(function()
    Util.Tween(Window, {Size = UDim2.new(0, 0, 0, 0)}, 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    task.delay(0.25, function() ScreenGui:Destroy() end)
end)

MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    if minimized then
        Util.Tween(Window, {Size = UDim2.new(0, 520, 0, 44)}, 0.2)
    else
        Util.Tween(Window, {Size = normalSize}, 0.2)
    end
end)

-- Keybind open/close
UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == State.KeybindOpen then
        Window.Visible = not Window.Visible
    end
end)

-- ============================================================
-- [ FEATURE IMPLEMENTATIONS ]
-- ============================================================

-- ── CHARACTER REFRESH ──
LocalPlayer.CharacterAdded:Connect(function(char)
    Character = char
    Humanoid  = char:WaitForChild("Humanoid")
    RootPart  = char:WaitForChild("HumanoidRootPart")

    -- Re-apply persistent features
    if State.InfiniteJump then
        -- will reconnect below
    end
end)

-- ─────────────────────────────────────────
-- INFINITE JUMP
-- ─────────────────────────────────────────
local function SetInfiniteJump(enabled)
    State.InfiniteJump = enabled
    RemoveConnection("InfJump")
    if enabled then
        AddConnection("InfJump", UserInputService.JumpRequest:Connect(function()
            local _, hum = Util.GetCharacter()
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end))
    end
end

-- ─────────────────────────────────────────
-- NO FALL DAMAGE
-- ─────────────────────────────────────────
local function SetNoFallDamage(enabled)
    State.NoFall = enabled
    RemoveConnection("NoFall")
    if enabled then
        AddConnection("NoFall", RunService.Heartbeat:Connect(function()
            local _, hum = Util.GetCharacter()
            if hum then hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end
        end))
    end
end

-- ─────────────────────────────────────────
-- WALKSPEED
-- ─────────────────────────────────────────
local function SetWalkSpeed(val)
    State.WalkSpeed = val
    RemoveConnection("SpeedLoop")
    AddConnection("SpeedLoop", RunService.Heartbeat:Connect(function()
        local _, hum = Util.GetCharacter()
        if hum then hum.WalkSpeed = val end
    end))
end

-- ─────────────────────────────────────────
-- JUMP POWER
-- ─────────────────────────────────────────
local function SetJumpPower(val)
    State.JumpPower = val
    RemoveConnection("JumpLoop")
    AddConnection("JumpLoop", RunService.Heartbeat:Connect(function()
        local _, hum = Util.GetCharacter()
        if hum then hum.JumpPower = val end
    end))
end

-- ─────────────────────────────────────────
-- NOCLIP
-- ─────────────────────────────────────────
local function SetNoclip(enabled)
    State.NoclipActive = enabled
    RemoveConnection("Noclip")
    if enabled then
        AddConnection("Noclip", RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        part.CanCollide = false
                    end
                end
            end
        end))
    else
        local char = LocalPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
end

-- ─────────────────────────────────────────
-- ANTI-VOID  (teleport back if Y < -200)
-- ─────────────────────────────────────────
local lastSafePos = Vector3.new(0, 10, 0)
local function SetAntiVoid(enabled)
    State.AntiVoid = enabled
    RemoveConnection("AntiVoid")
    if enabled then
        AddConnection("AntiVoid", RunService.Heartbeat:Connect(function()
            local _, _, root = Util.GetCharacter()
            if root then
                if root.Position.Y > -100 then
                    lastSafePos = root.Position
                elseif root.Position.Y < -150 then
                    root.CFrame = CFrame.new(lastSafePos)
                end
            end
        end))
    end
end

-- ─────────────────────────────────────────
-- SILENT AIM
-- ─────────────────────────────────────────
local SilentAimEnabled = false
local function SetSilentAim(enabled)
    SilentAimEnabled = enabled
    State.SilentAim  = enabled
    RemoveConnection("SilentAim")
    if enabled then
        -- Hook Camera:WorldToScreenPoint isn't the right vector; we hijack
        -- the raycast prediction via a metatable hook on workspace
        local mt = getrawmetatable and getrawmetatable(game)
        if mt then
            local oldNamecall = mt.__namecall
            setreadonly(mt, false)
            mt.__namecall = newcclosure(function(self, ...)
                local method = getnamecallmethod()
                if SilentAimEnabled and method == "FindPartOnRayWithIgnoreList" then
                    local target = Util.GetNearestEnemy(State.AimFOV)
                    if target then
                        local part = target:FindFirstChild(State.AimPart)
                            or target:FindFirstChild("HumanoidRootPart")
                        if part then
                            return part, part.Position
                        end
                    end
                end
                return oldNamecall(self, ...)
            end)
            setreadonly(mt, true)
            AddConnection("SilentAim", {Disconnect = function()
                setreadonly(mt, false)
                mt.__namecall = oldNamecall
                setreadonly(mt, true)
            end})
        end
    end
end

-- ─────────────────────────────────────────
-- FOV CIRCLE
-- ─────────────────────────────────────────
local FOVCircle = Drawing and Drawing.new("Circle") or nil
if FOVCircle then
    FOVCircle.Visible   = false
    FOVCircle.Thickness = 1
    FOVCircle.Filled    = false
    FOVCircle.Color     = Color3.fromRGB(255, 255, 255)
    FOVCircle.Transparency = 0.6
    FOVCircle.NumSides  = 64
end

RemoveConnection("FOVDraw")
AddConnection("FOVDraw", RunService.RenderStepped:Connect(function()
    if FOVCircle and State.ShowFOV then
        FOVCircle.Visible = true
        FOVCircle.Radius  = State.AimFOV
        FOVCircle.Position = UserInputService:GetMouseLocation()
    elseif FOVCircle then
        FOVCircle.Visible = false
    end
end))

-- ─────────────────────────────────────────
-- AUTO ATTACK (melee/tool rapid fire)
-- ─────────────────────────────────────────
local function SetAutoAttack(enabled)
    State.AutoAttack = enabled
    RemoveConnection("AutoAtk")
    if enabled then
        AddConnection("AutoAtk", RunService.Heartbeat:Connect(function()
            local target = Util.GetNearestEnemy(State.AimFOV)
            if target then
                -- Simulate left click (tool/weapon activate)
                local mouse = LocalPlayer:GetMouse()
                -- Equip logic depends on game tools, we fire the click event
                pcall(function()
                    mouse:Button1Down()
                    mouse:Button1Up()
                end)
            end
        end))
    end
end

-- ─────────────────────────────────────────
-- TELEPORT HELPER
-- ─────────────────────────────────────────
local function TeleportTo(cframe)
    local _, _, root = Util.GetCharacter()
    if root then
        root.CFrame = cframe
        Util.Notify("Razen Hub", "Teleported!", 2)
    end
end

-- Known Vox Seas island positions (approximate — adjust if needed)
local Locations = {
    ["Spawn Island"]  = CFrame.new(0,    10,    0),
    ["East Island"]   = CFrame.new(800,  10,  200),
    ["West Island"]   = CFrame.new(-800, 10,  200),
    ["North Island"]  = CFrame.new(0,    10, -900),
    ["Deep Sea Base"] = CFrame.new(0,    10, 1200),
    ["Hidden Cove"]   = CFrame.new(400,  10, -600),
}

-- ─────────────────────────────────────────
-- AUTO FARM (NPC killer loop)
-- ─────────────────────────────────────────
local function SetAutoFarm(enabled)
    State.AutoFarmEnabled = enabled
    if State.AutoFarmLoop then
        task.cancel(State.AutoFarmLoop)
        State.AutoFarmLoop = nil
    end
    if enabled then
        State.AutoFarmLoop = task.spawn(function()
            while State.AutoFarmEnabled do
                local target = Util.GetNearestEnemy(State.FarmRadius, State.AutoFarmMob)
                if target then
                    local hrp = target:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        -- Teleport behind enemy and attack
                        local _, _, myRoot = Util.GetCharacter()
                        if myRoot then
                            local atkCFrame = hrp.CFrame * CFrame.new(0, 0, 3)
                            myRoot.CFrame = atkCFrame
                            task.wait(0.05)
                            pcall(function()
                                local mouse = LocalPlayer:GetMouse()
                                mouse:Button1Down()
                                mouse:Button1Up()
                            end)
                        end
                    end
                end
                task.wait(0.1)
            end
        end)
    end
end

-- ─────────────────────────────────────────
-- AUTO COLLECT (pick up items in radius)
-- ─────────────────────────────────────────
local function SetAutoCollect(enabled)
    State.AutoCollect = enabled
    RemoveConnection("AutoCollect")
    if enabled then
        AddConnection("AutoCollect", RunService.Heartbeat:Connect(function()
            local _, _, root = Util.GetCharacter()
            if not root then return end
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("BasePart") or obj:IsA("MeshPart") then
                    -- Look for collectible items (loot, coins, drops)
                    local name = obj.Name:lower()
                    if (name:find("coin") or name:find("loot") or name:find("drop")
                    or name:find("gem") or name:find("chest") or name:find("item")) then
                        local dist = (obj.Position - root.Position).Magnitude
                        if dist < 60 then
                            root.CFrame = CFrame.new(obj.Position)
                            task.wait(0.05)
                        end
                    end
                end
            end
        end))
    end
end

-- ─────────────────────────────────────────
-- AUTO SELL (walk to sell NPC and interact)
-- ─────────────────────────────────────────
local function SetAutoSell(enabled)
    State.AutoSell = enabled
    RemoveConnection("AutoSell")
    if enabled then
        AddConnection("AutoSell", task.spawn(function()
            while State.AutoSell do
                -- Find sell NPC
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    local name = obj.Name:lower()
                    if name:find("sell") or name:find("merchant") or name:find("shop") then
                        if obj:IsA("BasePart") then
                            local _, _, root = Util.GetCharacter()
                            if root then
                                root.CFrame = CFrame.new(obj.Position + Vector3.new(0, 3, 3))
                                task.wait(0.3)
                                -- Fire proximity prompt if any
                                local prompt = obj.Parent:FindFirstChildOfClass("ProximityPrompt")
                                    or obj:FindFirstChildOfClass("ProximityPrompt")
                                if prompt then
                                    fireproximityprompt(prompt)
                                end
                            end
                        end
                    end
                end
                task.wait(5)
            end
        end))
    end
end

-- ============================================================
-- [ POPULATE TABS — MAIN ]
-- ============================================================
GUI.Section(MainTab, "Overview", 1)
GUI.Label(MainTab, "  Welcome to Razen Hub v1.0", 12, Theme.TextSub, 2)
GUI.Sep(MainTab, 3)

GUI.Section(MainTab, "Farm & Collect", 4)

GUI.Toggle(MainTab, "Auto Farm", false, function(v)
    SetAutoFarm(v)
    Util.Notify("Auto Farm", v and "Enabled" or "Disabled", 2)
end, 5)

GUI.Toggle(MainTab, "Auto Collect Loot", false, function(v)
    SetAutoCollect(v)
    Util.Notify("Auto Collect", v and "Enabled" or "Disabled", 2)
end, 6)

GUI.Toggle(MainTab, "Auto Sell", false, function(v)
    SetAutoSell(v)
    Util.Notify("Auto Sell", v and "Enabled" or "Disabled", 2)
end, 7)

GUI.Sep(MainTab, 8)
GUI.Section(MainTab, "Utilities", 9)

GUI.Button(MainTab, "Rejoin Server", function()
    local id = game.PlaceId
    TeleportService = game:GetService("TeleportService")
    TeleportService:Teleport(id, LocalPlayer)
end, 10)

GUI.Button(MainTab, "Copy Player Position", function()
    local _, _, root = Util.GetCharacter()
    if root then
        local pos = root.Position
        setclipboard(("Vector3.new(%d, %d, %d)"):format(pos.X, pos.Y, pos.Z))
        Util.Notify("Razen Hub", "Position copied!", 2)
    end
end, 11)

-- ============================================================
-- [ POPULATE TABS — PLAYER ]
-- ============================================================
GUI.Section(PlayerTab, "Movement", 1)

GUI.Slider(PlayerTab, "Walk Speed", 16, 500, 16, function(v)
    SetWalkSpeed(v)
end, 2)

GUI.Slider(PlayerTab, "Jump Power", 50, 500, 50, function(v)
    SetJumpPower(v)
end, 3)

GUI.Toggle(PlayerTab, "Infinite Jump", false, function(v)
    SetInfiniteJump(v)
    Util.Notify("Infinite Jump", v and "ON" or "OFF", 2)
end, 4)

GUI.Toggle(PlayerTab, "No Fall Damage", false, function(v)
    SetNoFallDamage(v)
    Util.Notify("No Fall Damage", v and "ON" or "OFF", 2)
end, 5)

GUI.Toggle(PlayerTab, "Noclip", false, function(v)
    SetNoclip(v)
    Util.Notify("Noclip", v and "ON" or "OFF", 2)
end, 6)

GUI.Toggle(PlayerTab, "Anti-Void", false, function(v)
    SetAntiVoid(v)
    Util.Notify("Anti-Void", v and "ON" or "OFF", 2)
end, 7)

GUI.Sep(PlayerTab, 8)
GUI.Section(PlayerTab, "Visual", 9)

GUI.Toggle(PlayerTab, "Full Bright", false, function(v)
    if v then
        for _, light in ipairs(Workspace:GetDescendants()) do
            if light:IsA("PointLight") or light:IsA("SpotLight") or light:IsA("SurfaceLight") then
                light.Brightness = 10
            end
        end
        Workspace.GlobalShadows = false
        Workspace.Brightness    = 2
        game:GetService("Lighting").Brightness = 2
        game:GetService("Lighting").Ambient    = Color3.fromRGB(255, 255, 255)
        game:GetService("Lighting").OutdoorAmbient = Color3.fromRGB(255, 255, 255)
    else
        game:GetService("Lighting").Brightness = 1
        game:GetService("Lighting").Ambient    = Color3.fromRGB(127, 127, 127)
        game:GetService("Lighting").OutdoorAmbient = Color3.fromRGB(127, 127, 127)
        Workspace.GlobalShadows = true
    end
    Util.Notify("Full Bright", v and "ON" or "OFF", 2)
end, 10)

GUI.Toggle(PlayerTab, "Hide Other Players", false, function(v)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            for _, part in ipairs(plr.Character:GetDescendants()) do
                if part:IsA("BasePart") or part:IsA("Decal") then
                    part.LocalTransparencyModifier = v and 1 or 0
                end
            end
        end
    end
    Util.Notify("Hide Players", v and "ON" or "OFF", 2)
end, 11)

-- ============================================================
-- [ POPULATE TABS — COMBAT ]
-- ============================================================
GUI.Section(CombatTab, "Aimbot", 1)

GUI.Toggle(CombatTab, "Silent Aim", false, function(v)
    SetSilentAim(v)
    Util.Notify("Silent Aim", v and "ON" or "OFF", 2)
end, 2)

GUI.Toggle(CombatTab, "Show FOV Circle", false, function(v)
    State.ShowFOV = v
end, 3)

GUI.Slider(CombatTab, "FOV Radius (px)", 30, 600, 120, function(v)
    State.AimFOV = v
    if FOVCircle then FOVCircle.Radius = v end
end, 4)

GUI.Dropdown(CombatTab, "Aim Part", {"Head", "HumanoidRootPart", "Torso"}, "Head", function(v)
    State.AimPart = v
end, 5)

GUI.Sep(CombatTab, 6)
GUI.Section(CombatTab, "Attack", 7)

GUI.Toggle(CombatTab, "Auto Attack", false, function(v)
    SetAutoAttack(v)
    Util.Notify("Auto Attack", v and "ON" or "OFF", 2)
end, 8)

GUI.Slider(CombatTab, "Attack Range", 10, 200, 60, function(v)
    State.AimFOV = v
end, 9)

GUI.Sep(CombatTab, 10)
GUI.Section(CombatTab, "Defense", 11)

GUI.Toggle(CombatTab, "Anti-Stun (State Lock)", false, function(v)
    RemoveConnection("AntiStun")
    if v then
        AddConnection("AntiStun", RunService.Heartbeat:Connect(function()
            local _, hum = Util.GetCharacter()
            if hum then
                hum:SetStateEnabled(Enum.HumanoidStateType.StrafingNoPhysics, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            end
        end))
    end
    Util.Notify("Anti-Stun", v and "ON" or "OFF", 2)
end, 12)

-- ============================================================
-- [ POPULATE TABS — FARM ]
-- ============================================================
GUI.Section(FarmTab, "Auto Farm Config", 1)

GUI.Dropdown(FarmTab, "Target Mob", {
    "Enemy", "NPC", "Boss", "SeaCreature", "Monster"
}, "Enemy", function(v)
    State.AutoFarmMob = v
end, 2)

GUI.Slider(FarmTab, "Farm Radius", 20, 300, 50, function(v)
    State.FarmRadius = v
end, 3)

GUI.Toggle(FarmTab, "Auto Farm (Mob)", false, function(v)
    SetAutoFarm(v)
    Util.Notify("Auto Farm", v and "ON" or "OFF", 2)
end, 4)

GUI.Toggle(FarmTab, "Auto Collect Loot", false, function(v)
    SetAutoCollect(v)
    Util.Notify("Auto Collect", v and "ON" or "OFF", 2)
end, 5)

GUI.Toggle(FarmTab, "Auto Sell", false, function(v)
    SetAutoSell(v)
    Util.Notify("Auto Sell", v and "ON" or "OFF", 2)
end, 6)

GUI.Sep(FarmTab, 7)
GUI.Section(FarmTab, "Quick Actions", 8)

GUI.Button(FarmTab, "Teleport to Nearest Enemy", function()
    local target = Util.GetNearestEnemy(math.huge, State.AutoFarmMob)
    if target then
        local hrp = target:FindFirstChild("HumanoidRootPart")
        if hrp then TeleportTo(hrp.CFrame * CFrame.new(0, 0, 4)) end
    else
        Util.Notify("Razen Hub", "No enemy found nearby", 2)
    end
end, 9)

GUI.Button(FarmTab, "Kill Nearest Enemy (Teleport Atk)", function()
    local target = Util.GetNearestEnemy(math.huge, State.AutoFarmMob)
    if target then
        local hrp = target:FindFirstChild("HumanoidRootPart")
        local hum = target:FindFirstChildOfClass("Humanoid")
        if hrp and hum then
            local _, _, root = Util.GetCharacter()
            if root then
                for i = 1, 20 do
                    root.CFrame = hrp.CFrame * CFrame.new(0, 0, 2)
                    task.wait(0.05)
                    pcall(function()
                        LocalPlayer:GetMouse():Button1Down()
                        LocalPlayer:GetMouse():Button1Up()
                    end)
                    if hum.Health <= 0 then break end
                end
            end
        end
    end
end, 10)

-- ============================================================
-- [ POPULATE TABS — TELEPORT ]
-- ============================================================
GUI.Section(TeleportTab, "Islands & Locations", 1)

local layoutIdx = 2
for locName, cframePos in pairs(Locations) do
    local captured = cframePos
    GUI.Button(TeleportTab, "→ " .. locName, function()
        TeleportTo(captured)
    end, layoutIdx)
    layoutIdx += 1
end

GUI.Sep(TeleportTab, layoutIdx)
layoutIdx += 1

GUI.Section(TeleportTab, "Custom Teleport", layoutIdx)
layoutIdx += 1

GUI.Button(TeleportTab, "Teleport to Waypoint (Save Current)", function()
    local _, _, root = Util.GetCharacter()
    if root then
        lastSafePos = root.Position
        Util.Notify("Razen Hub", "Waypoint saved at " ..
            math.floor(root.Position.X) .. ", " ..
            math.floor(root.Position.Y) .. ", " ..
            math.floor(root.Position.Z), 3)
    end
end, layoutIdx)
layoutIdx += 1

GUI.Button(TeleportTab, "Go to Saved Waypoint", function()
    TeleportTo(CFrame.new(lastSafePos))
end, layoutIdx)
layoutIdx += 1

GUI.Sep(TeleportTab, layoutIdx)
layoutIdx += 1

GUI.Section(TeleportTab, "Player Teleport", layoutIdx)
layoutIdx += 1

for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LocalPlayer then
        local captured = plr
        GUI.Button(TeleportTab, "→ " .. plr.Name, function()
            if captured.Character then
                local hrp = captured.Character:FindFirstChild("HumanoidRootPart")
                if hrp then TeleportTo(hrp.CFrame * CFrame.new(0, 0, 3)) end
            end
        end, layoutIdx)
        layoutIdx += 1
    end
end

-- ============================================================
-- [ POPULATE TABS — SETTINGS ]
-- ============================================================
GUI.Section(SettingsTab, "Interface", 1)

GUI.Toggle(SettingsTab, "Notifications", true, function(v)
    State.Notifications = v
end, 2)

GUI.Dropdown(SettingsTab, "Open Keybind", {
    "RightShift", "F1", "F2", "Delete", "Insert", "Home"
}, "RightShift", function(v)
    local map = {
        RightShift = Enum.KeyCode.RightShift,
        F1         = Enum.KeyCode.F1,
        F2         = Enum.KeyCode.F2,
        Delete     = Enum.KeyCode.Delete,
        Insert     = Enum.KeyCode.Insert,
        Home       = Enum.KeyCode.Home,
    }
    State.KeybindOpen = map[v] or Enum.KeyCode.RightShift
    Util.Notify("Keybind", "Set to: " .. v, 2)
end, 3)

GUI.Sep(SettingsTab, 4)
GUI.Section(SettingsTab, "Script", 5)

GUI.Button(SettingsTab, "🔄 Reload Script", function()
    Util.Notify("Razen Hub", "Reloading...", 2)
    task.delay(0.5, function()
        ScreenGui:Destroy()
        -- Clear all connections
        for name, conn in pairs(Connections) do
            pcall(function() conn:Disconnect() end)
        end
    end)
end, 6)

GUI.Button(SettingsTab, "💀 Unload Script", function()
    for name, conn in pairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    if State.AutoFarmLoop then
        task.cancel(State.AutoFarmLoop)
    end
    if FOVCircle then FOVCircle:Remove() end
    -- Restore humanoid
    local _, hum = Util.GetCharacter()
    if hum then
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
    ScreenGui:Destroy()
    Util.Notify("Razen Hub", "Unloaded. Goodbye!", 2)
end, 7)

GUI.Sep(SettingsTab, 8)
GUI.Label(SettingsTab, "  Razen Hub v1.0 | Vox Seas", 11, Theme.TextSub, 9)
GUI.Label(SettingsTab, "  Press keybind to toggle visibility", 10, Theme.TextSub, 10)

-- ============================================================
-- [ STARTUP ANIMATION ]
-- ============================================================
Window.Size = UDim2.new(0, 0, 0, 0)
Window.Visible = true
Util.Tween(Window, {Size = UDim2.new(0, 520, 0, 420)}, 0.35,
    Enum.EasingStyle.Back, Enum.EasingDirection.Out)

task.delay(0.5, function()
    Util.Notify("Razen Hub", "Loaded successfully! Press RightShift to toggle.", 4)
end)

print("[Razen Hub] Loaded — Vox Seas | v1.0")
