-- ============================================
--   Dandy's World AutoFarm Script w/ GUI
--   Educational Purposes Only
--   Compatible with most Roblox executors
-- ============================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local Character = Player.Character or Player.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
local Humanoid = Character:WaitForChild("Humanoid")

-- ============================================
--   CONFIG
-- ============================================
local Config = {
    AutoFarm        = false,
    AutoCollect     = false,
    AutoMachine     = false,
    AutoAvoid       = false,
    AutoRevive      = false,
    AntiAFK         = true,
    WalkSpeed       = 24,
    FarmRadius      = 60,
    Teleport        = true,
    DebugMode       = false,
}

-- ============================================
--   UTILITY
-- ============================================
local function Log(msg)
    if Config.DebugMode then print("[DW-Farm] " .. tostring(msg)) end
end

local function GetDistance(a, b)
    return (a.Position - b.Position).Magnitude
end

local function TeleportTo(pos)
    if HumanoidRootPart then
        HumanoidRootPart.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    end
end

Player.CharacterAdded:Connect(function(c)
    Character = c
    HumanoidRootPart = c:WaitForChild("HumanoidRootPart")
    Humanoid = c:WaitForChild("Humanoid")
    task.wait(1)
    Humanoid.WalkSpeed = Config.WalkSpeed
end)

-- ============================================
--   ANTI AFK
-- ============================================
Player.Idled:Connect(function()
    if Config.AntiAFK then
        VirtualUser:Button2Down(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
        task.wait(0.5)
        VirtualUser:Button2Up(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
    end
end)

-- ============================================
--   FARM LOGIC
-- ============================================
local function FindNearest(keywords, radius)
    local nearest, shortest = nil, radius or Config.FarmRadius
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            for _, kw in ipairs(keywords) do
                if obj.Name:lower():find(kw:lower()) then
                    local part = obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")) or obj
                    if part then
                        local d = GetDistance(HumanoidRootPart, part)
                        if d < shortest then
                            shortest = d
                            nearest = part
                        end
                    end
                    break
                end
            end
        end
    end
    return nearest
end

local ItemKeywords    = {"Collectible","Item","Coin","Star","Flower","Seed","Note","Page","Cog","Battery","Resource"}
local MachineKeywords = {"Machine","Generator","Extractor","Pump","Repair"}
local EnemyKeywords   = {"Twister","Toon","Shelly","Rodger","Pebbles","Cosmo","Flutter","Goob","Brightney","Sprout","Enemy"}

local function DoAutoCollect()
    local item = FindNearest(ItemKeywords)
    if item then
        if Config.Teleport then TeleportTo(item.Position)
        else Humanoid:MoveTo(item.Position) end
        Log("Collecting: " .. item.Name)
    end
end

local function DoAutoMachine()
    local machine = FindNearest(MachineKeywords, math.huge)
    if machine then
        if Config.Teleport then TeleportTo(machine.Position)
        else Humanoid:MoveTo(machine.Position) end
        -- Fire repair interaction if available
        local args = {[1] = machine.Parent or machine}
        pcall(function()
            game:GetService("ReplicatedStorage"):FindFirstChild("Repair", true):FireServer(table.unpack(args))
        end)
        Log("Repairing machine: " .. machine.Name)
    end
end

local function DoAutoAvoid()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") then
            for _, kw in ipairs(EnemyKeywords) do
                if obj.Name:lower():find(kw:lower()) then
                    local root = obj:FindFirstChild("HumanoidRootPart")
                    if root and GetDistance(HumanoidRootPart, root) < 18 then
                        local dir = (HumanoidRootPart.Position - root.Position).Unit
                        local safePos = HumanoidRootPart.Position + dir * 30
                        TeleportTo(safePos)
                        Log("Avoided enemy: " .. obj.Name)
                    end
                    break
                end
            end
        end
    end
end

local function DoAutoRevive()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= Player then
            local char = p.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                local root = char:FindFirstChild("HumanoidRootPart")
                if hum and root and hum.Health <= 0 then
                    TeleportTo(root.Position)
                    pcall(function()
                        game:GetService("ReplicatedStorage"):FindFirstChild("Revive", true):FireServer(p)
                    end)
                    Log("Reviving: " .. p.Name)
                end
            end
        end
    end
end

-- ============================================
--   MAIN LOOP
-- ============================================
task.spawn(function()
    while true do
        task.wait(0.1)
        pcall(function()
            if Character and HumanoidRootPart and Humanoid and Humanoid.Health > 0 then
                if Config.AutoAvoid   then DoAutoAvoid()   end
                if Config.AutoCollect then DoAutoCollect() end
                if Config.AutoMachine then DoAutoMachine() end
                if Config.AutoRevive  then DoAutoRevive()  end
            end
        end)
    end
end)

-- ============================================
--   GUI
-- ============================================

-- Remove old GUI if reinjected
if PlayerGui:FindFirstChild("DWFarmGui") then
    PlayerGui:FindFirstChild("DWFarmGui"):Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DWFarmGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

-- ============================================
--   MAIN FRAME
-- ============================================
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 
