--[[
    Title: High-End Universal Visual Enhancement Engine (Mobile Optimized)
    Author: Kodlama Desteği (AI)
    Version: 1.0.0
    Target: Delta, Codex, Fluxus, Hydrogen
    Theme: Natural Golden Hour (Cinematic)
]]

--// Services
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

--// Global Settings (GetGenV Support)
getgenv().VisualConfig = {
    AutoLoad = true,
    PerformanceMode = false, -- Starts in performance mode if true
    LowFPSThreshold = 25, -- LOD triggers below this FPS
}

--// Engine Controller
local VisualEngine = {
    Instances = {},
    Defaults = {},
    State = {
        IsCinematic = false,
        IsUltra = false,
        MenuOpen = true
    }
}

--// UI Constants
local UI_THEME = {
    Background = Color3.fromRGB(20, 20, 25),
    Accent = Color3.fromRGB(255, 180, 100), -- Soft Golden Accent
    Text = Color3.fromRGB(240, 240, 240),
    Transparency = 0.3, -- Glass effect base
    CornerRadius = UDim.new(0, 12)
}

--// Helper: Safe UI Parent
local function GetSafeGui()
    local success, result = pcall(function()
        return CoreGui
    end)
    return success and result or Players.LocalPlayer:WaitForChild("PlayerGui")
end

--// Helper: Tween
local function Tween(obj, props, info)
    local t = TweenService:Create(obj, info or TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

--// 1. Lighting Logic
function VisualEngine:SnapshotDefaults()
    -- Save original settings to revert later
    self.Defaults.ClockTime = Lighting.ClockTime
    self.Defaults.Brightness = Lighting.Brightness
    self.Defaults.OutdoorAmbient = Lighting.OutdoorAmbient
    self.Defaults.GlobalShadows = Lighting.GlobalShadows
    self.Defaults.Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") and Lighting:FindFirstChildOfClass("Atmosphere"):Clone() or nil
    self.Defaults.Sky = Lighting:FindFirstChildOfClass("Sky") and Lighting:FindFirstChildOfClass("Sky"):Clone() or nil
end

function VisualEngine:CreateEffects()
    -- ColorCorrection (The core of the look)
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "VE_ColorCorrection"
    cc.Saturation = 0.1 -- Slight boost as requested (0 is normal in properties, 0.1 is +10%)
    cc.Contrast = 0.15 -- Cinematic pop
    cc.TintColor = Color3.fromRGB(255, 248, 240) -- Warm yellow/pastel mix, avoiding deep orange
    cc.Enabled = false
    cc.Parent = Lighting
    self.Instances.CC = cc

    -- SunRays
    local sun = Instance.new("SunRaysEffect")
    sun.Name = "VE_SunRays"
    sun.Intensity = 0.05
    sun.Spread = 0.8
    sun.Enabled = false
    sun.Parent = Lighting
    self.Instances.Sun = sun

    -- Bloom
    local bloom = Instance.new("BloomEffect")
    bloom.Name = "VE_Bloom"
    bloom.Intensity = 0.4
    bloom.Size = 24
    bloom.Threshold = 0.8
    bloom.Enabled = false
    bloom.Parent = Lighting
    self.Instances.Bloom = bloom
    
    -- Atmosphere (Procedural)
    local atm = Instance.new("Atmosphere")
    atm.Name = "VE_Atmosphere"
    atm.Density = 0.35
    atm.Offset = 0.25
    atm.Haze = 2
    atm.Color = Color3.fromRGB(200, 180, 160) -- Dusty horizon
    atm.Decay = Color3.fromRGB(100, 90, 110) -- Pastel purple undertone
    atm.Glare = 0.3
    atm.WaterHaze = 5
    atm.Parent = nil -- Only parented when active
    self.Instances.Atm = atm
end

function VisualEngine:ToggleCinematic(state)
    self.State.IsCinematic = state
    
    if state then
        -- Apply Golden Hour
        Tween(Lighting, {
            ClockTime = 17.8,
            OutdoorAmbient = Color3.fromRGB(120, 110, 100), -- Warm soft shadows, not pitch black
            Brightness = 1.5,
            GlobalShadows = true
        })
        
        self.Instances.CC.Enabled = true
        self.Instances.Sun.Enabled = true
        self.Instances.Bloom.Enabled = true
        
        -- Handle Atmosphere
        local oldAtm = Lighting:FindFirstChildOfClass("Atmosphere")
        if oldAtm then oldAtm.Parent = nil end -- Hide default
        self.Instances.Atm.Parent = Lighting
        
    else
        -- Revert
        Tween(Lighting, {
            ClockTime = self.Defaults.ClockTime,
            OutdoorAmbient = self.Defaults.OutdoorAmbient,
            Brightness = self.Defaults.Brightness
        })
        
        self.Instances.CC.Enabled = false
        self.Instances.Sun.Enabled = false
        self.Instances.Bloom.Enabled = false
        
        self.Instances.Atm.Parent = nil
        if self.Defaults.Atmosphere then
            self.Defaults.Atmosphere.Parent = Lighting
        end
    end
end

function VisualEngine:ToggleUltra(state)
    self.State.IsUltra = state
    settings().Rendering.QualityLevel = state and Enum.QualityLevel.Level21 or Enum.QualityLevel.Automatic
    
    -- Future Lighting check (only works if game supports it, but we can try)
    if state then
        pcall(function() Lighting.Technology = Enum.Technology.Future end)
    end
end

--// 2. Performance Manager (LOD)
function VisualEngine:StartPerformanceMonitor()
    task.spawn(function()
        local lastUpdate = tick()
        local frames = 0
        
        RunService.RenderStepped:Connect(function()
            frames = frames + 1
            if tick() - lastUpdate >= 1 then
                local fps = frames
                frames = 0
                lastUpdate = tick()
                
                if fps < getgenv().VisualConfig.LowFPSThreshold and self.State.IsCinematic then
                    -- Drop quality dynamically
                    if self.Instances.Sun.Enabled then
                        self.Instances.Sun.Enabled = false
                        -- Notify user via console or subtle UI hint could go here
                    end
                elseif fps > 45 and self.State.IsCinematic and not self.Instances.Sun.Enabled then
                    self.Instances.Sun.Enabled = true
                end
            end
        end)
    end)
end

--// 3. UI Implementation (Glass/Acrylic Style)
function VisualEngine:CreateUI()
    -- Clean up old UI
    for _, v in pairs(GetSafeGui():GetChildren()) do
        if v.Name == "VisualEngineUI" then v:Destroy() end
    end

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "VisualEngineUI"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = GetSafeGui()

    -- Main Frame (Glass)
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Size = UDim2.new(0, 220, 0, 280) -- Compact for mobile
    MainFrame.Position = UDim2.new(0.05, 0, 0.3, 0)
    MainFrame.BackgroundColor3 = UI_THEME.Background
    MainFrame.BackgroundTransparency = UI_THEME.Transparency
    MainFrame.BorderSizePixel = 0
    MainFrame.Parent = ScreenGui

    -- Styling
    local UICorner = Instance.new("UICorner")
    UICorner.CornerRadius = UI_THEME.CornerRadius
    UICorner.Parent = MainFrame
    
    local UIStroke = Instance.new("UIStroke")
    UIStroke.Color = Color3.fromRGB(255, 255, 255)
    UIStroke.Transparency = 0.8
    UIStroke.Thickness = 1
    UIStroke.Parent = MainFrame

    -- Drag Logic (Mobile Friendly)
    local dragging, dragInput, dragStart, startPos
    local function update(input)
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
    MainFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = MainFrame.Position
            
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    MainFrame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then update(input) end
    end)

    -- Header
    local Title = Instance.new("TextLabel")
    Title.Text = "VISUAL ENGINE"
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 16
    Title.TextColor3 = UI_THEME.Accent
    Title.BackgroundTransparency = 1
    Title.Size = UDim2.new(1, 0, 0, 40)
    Title.Parent = MainFrame

    -- Container for buttons
    local Container = Instance.new("UIListLayout")
    Container.Padding = UDim.new(0, 8)
    Container.HorizontalAlignment = Enum.HorizontalAlignment.Center
    Container.SortOrder = Enum.SortOrder.LayoutOrder
    Container.Parent = MainFrame

    local ContentFrame = Instance.new("Frame")
    ContentFrame.BackgroundTransparency = 1
    ContentFrame.Size = UDim2.new(0.9, 0, 0.8, 0)
    ContentFrame.Position = UDim2.new(0.05, 0, 0.15, 0)
    ContentFrame.Parent = MainFrame
    
    Container.Parent = ContentFrame

    -- Button Creator Function
    local function CreateButton(text, order, callback)
        local btn = Instance.new("TextButton")
        btn.LayoutOrder = order
        btn.Text = text
        btn.Font = Enum.Font.GothamSemibold
        btn.TextSize = 14
        btn.TextColor3 = UI_THEME.Text
        btn.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
        btn.BackgroundTransparency = 0.5
        btn.Size = UDim2.new(1, 0, 0, 35)
        btn.AutoButtonColor = false
        btn.Parent = ContentFrame

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = btn
        
        -- State Tracker
        local active = false

        btn.MouseButton1Click:Connect(function()
            active = not active
            
            -- Animation
            Tween(btn, {
                BackgroundColor3 = active and UI_THEME.Accent or Color3.fromRGB(50, 50, 60),
                TextColor3 = active and Color3.fromRGB(20, 20, 20) or UI_THEME.Text
            })
            
            callback(active)
        end)
        
        return btn
    end

    -- Create Buttons
    CreateButton("Cinematic Sunset", 1, function(s) VisualEngine:ToggleCinematic(s) end)
    CreateButton("Ultra Graphics", 2, function(s) VisualEngine:ToggleUltra(s) end)
    
    -- Reset Button (Special Case)
    local resetBtn = CreateButton("Reset All", 3, function() end) -- Callback overridden
    resetBtn.MouseButton1Click:Connect(function()
        VisualEngine:ToggleCinematic(false)
        VisualEngine:ToggleUltra(false)
        -- Reset UI states visually would require more complex binding, keeping simple for lightweight
    end)

    -- Minimalist Toggle Icon (to hide/show menu)
    local ToggleIcon = Instance.new("TextButton")
    ToggleIcon.Name = "ToggleIcon"
    ToggleIcon.Size = UDim2.new(0, 40, 0, 40)
    ToggleIcon.Position = UDim2.new(0.02, 0, 0.2, 0) -- Left side safe zone
    ToggleIcon.BackgroundColor3 = UI_THEME.Background
    ToggleIcon.BackgroundTransparency = 0.2
    ToggleIcon.Text = "V"
    ToggleIcon.Font = Enum.Font.GothamBold
    ToggleIcon.TextColor3 = UI_THEME.Accent
    ToggleIcon.Parent = ScreenGui
    
    local iconCorner = Instance.new("UICorner")
    iconCorner.CornerRadius = UDim.new(0, 10)
    iconCorner.Parent = ToggleIcon

    ToggleIcon.MouseButton1Click:Connect(function()
        VisualEngine.State.MenuOpen = not VisualEngine.State.MenuOpen
        Tween(MainFrame, {
            BackgroundTransparency = VisualEngine.State.MenuOpen and UI_THEME.Transparency or 1,
            Position = VisualEngine.State.MenuOpen and UDim2.new(0.05, 0, 0.3, 0) or UDim2.new(-0.5, 0, 0.3, 0) -- Slide out
        })
        -- Hide children for cleaner effect
        for _, child in pairs(ContentFrame:GetChildren()) do
            if child:IsA("GuiObject") then
                child.Visible = VisualEngine.State.MenuOpen
            end
        end
        Title.Visible = VisualEngine.State.MenuOpen
    end)
end

--// Initialization
function VisualEngine:Init()
    self:SnapshotDefaults()
    self:CreateEffects()
    self:CreateUI()
    self:StartPerformanceMonitor()
    
    print(":: Visual Engine Loaded ::")
    print(":: Optimized for Mobile Executors ::")
end

--// Execute
VisualEngine:Init()
