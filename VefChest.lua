
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Player = Players.LocalPlayer

local ENV = getgenv()
local STATE = ENV.TackleNoCooldownState

if STATE and STATE.Connections then
    for _, c in ipairs(STATE.Connections) do
        pcall(function() c:Disconnect() end)
    end
end

STATE = {
    Enabled = true,
    Connections = {},
    Kick = false,
    Equipped = false,
    Generation = 0,
}
ENV.TackleNoCooldownState = STATE

local function FindTackle()
    local bp = Player:FindFirstChildOfClass("Backpack")
    local char = Player.Character

    return (char and char:FindFirstChild("Tackle"))
        or (bp and bp:FindFirstChild("Tackle"))
end

local Tool = FindTackle()
if not Tool then
    Tool = Player:WaitForChild("Backpack"):WaitForChild("Tackle", 10)
end

if not Tool then
    warn("Tackle tool bulunamadi.")
    return
end

local OriginalScript = Tool:FindFirstChild("Chest")

if OriginalScript and OriginalScript:IsA("LocalScript") then
    local success = pcall(function()
        OriginalScript.Disabled = true
    end)

    if not success or not OriginalScript.Disabled then
        warn("Tackle Chest LocalScript devre disi birakilamadi. Cakisma olabilir.")
        return
    end
end

local TMModule = Player.Backpack:WaitForChild("ToolManagment", 10)
if not TMModule then
    warn("ToolManagment bulunamadi.")
    return
end

local ok, TM = pcall(require, TMModule)
if not ok or type(TM) ~= "table" then
    warn("ToolManagment yuklenemedi.")
    return
end

local Character
local Humanoid
local AnimationTrack
local Keybind
local HeadConnection
local TorsoConnection

local function LoadCharacter(char)
    Character = char
    Humanoid = char:WaitForChild("Humanoid")

    local anim = Instance.new("Animation")
    anim.AnimationId = "rbxassetid://126816577486014"

    local success, track = pcall(function()
        return Humanoid:LoadAnimation(anim)
    end)

    if success then
        AnimationTrack = track
    end

    local data = Player:WaitForChild("Data")
    local keybinds = data:WaitForChild("Keybinds")
    local tackleKeys = keybinds:WaitForChild("Tackle")
    Keybind = tackleKeys:WaitForChild("Chest")

    if HeadConnection then
        HeadConnection:Disconnect()
    end

    if TorsoConnection then
        TorsoConnection:Disconnect()
    end

    local function React(part, target, speed, extraY)
        if not STATE.Enabled or not STATE.Kick then
            return
        end

        if not part or part.Name ~= "VEF" then
            return
        end

        if target == "Torso" and part.Position.Y < 6 then
            return
        end

        STATE.Kick = false

        local root = Character:FindFirstChild("HumanoidRootPart")
        if not root then return end

        local velocity = Instance.new("BodyVelocity")
        velocity.Velocity = root.CFrame.LookVector * speed
        velocity.Velocity = velocity.Velocity * Vector3.new(1, 0, 1)

        if extraY then
            velocity.Velocity += Vector3.new(0, 5, 0)
        end

        velocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)

        pcall(function()
            TM.React(part, target, velocity)
            part.AssemblyAngularVelocity =
                part.AssemblyAngularVelocity / 4
        end)
    end

    HeadConnection = char:WaitForChild("Head").Touched:Connect(function(part)
        if part.Name == "Legs" and part.Parent ~= Character then
            STATE.Kick = false
            return
        end

        React(part, "Head", 21.5, true)
    end)

    TorsoConnection = char:WaitForChild("Torso").Touched:Connect(function(part)
        if part.Name == "Legs" and part.Parent ~= Character then
            STATE.Kick = false
            return
        end

        React(part, "Torso", 26.5, false)
    end)
end

LoadCharacter(Player.Character or Player.CharacterAdded:Wait())

table.insert(STATE.Connections, Player.CharacterAdded:Connect(function(char)
    STATE.Kick = false
    STATE.Equipped = false
    task.wait(1)
    LoadCharacter(char)
end))

table.insert(STATE.Connections, Tool.Equipped:Connect(function()
    STATE.Equipped = true
end))

table.insert(STATE.Connections, Tool.Unequipped:Connect(function()
    STATE.Equipped = false
    STATE.Kick = false
end))

local function ActivateTackle()
    if not STATE.Enabled or not STATE.Equipped then
        return
    end

    if not Character or not AnimationTrack then
        return
    end

    STATE.Generation += 1
    local thisGeneration = STATE.Generation

    STATE.Kick = true

    pcall(function()
        TM.SetUsing(true)
    end)

    pcall(function()
        AnimationTrack:Play(0, 1, 1)
        AnimationTrack:AdjustWeight(1, 0)
    end)

    local head = Character:FindFirstChild("Head")
    local torso = Character:FindFirstChild("Torso")
    local h = Character:FindFirstChild("H")
    local t = Character:FindFirstChild("T")

    if head and h then
        local motor = Instance.new("Motor6D")
        motor.Part0 = head
        motor.Part1 = h
        motor.Parent = head
        Debris:AddItem(motor, 0.5)
    end

    if torso and t then
        local motor2 = Instance.new("Motor6D")
        motor2.Part0 = torso
        motor2.Part1 = t
        motor2.Parent = torso
        Debris:AddItem(motor2, 0.5)
    end

    pcall(function()
        TM.SetUsing(false)
    end)

    task.delay(1000000, function()
        if STATE.Generation == thisGeneration then
            STATE.Kick = false
        end
    end)
end

table.insert(STATE.Connections, UIS.InputBegan:Connect(function(input, processed)
    if processed or not STATE.Enabled or not STATE.Equipped then
        return
    end

    if not Keybind then return end

    local key = Keybind.Value

    if key == input.KeyCode.Name
        or key == input.UserInputType.Name then
        ActivateTackle()
    end
end))

table.insert(STATE.Connections, UIS.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.RightControl then
        STATE.Enabled = not STATE.Enabled

        if not STATE.Enabled then
            STATE.Kick = false
            pcall(function()
                TM.SetUsing(false)
            end)
        end

        print("Tackle No Cooldown:", STATE.Enabled and "ON" or "OFF")
    end
end))

print("Tackle No Cooldown aktif. RightControl: ON/OFF")
