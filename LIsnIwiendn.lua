-- ── Box Autofarm | Instant Start | White Highlight ──────────────────────────
local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local rootPart = character:WaitForChild("HumanoidRootPart")

-- Update character reference on respawn
player.CharacterAdded:Connect(function(char)
    character = char
    rootPart = char:WaitForChild("HumanoidRootPart")
end)

-- CONFIGURATION
local WALK_SPEED = 23
local PICKUP_POS = Vector3.new(202.69, 52.40, 340.52)
local DELIVER_POS = Vector3.new(157.17, 66.99, 253.54)

local agentParams = {
    AgentCanJump = true,
    WaypointSpacing = 2,
    AgentHeight = 5,
    AgentRadius = 3
}

-- HIGHLIGHT SETUP
local targetHighlight = Instance.new("Highlight")
targetHighlight.Name = "BoxFarmHighlight"
targetHighlight.FillColor = Color3.fromRGB(255, 255, 255)
targetHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
targetHighlight.FillTransparency = 0.4
targetHighlight.OutlineTransparency = 0
targetHighlight.Parent = game:GetService("CoreGui")

-- FUNCTION: Smooth Tween
local function tweenTo(targetCFrame)
    if not rootPart then return end
    local distance = (rootPart.Position - targetCFrame.Position).Magnitude
    if distance < 0.5 then return end
    local duration = distance / WALK_SPEED

    local tween = TweenService:Create(rootPart, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = targetCFrame})
    tween:Play()
    tween.Completed:Wait()
end

-- FUNCTION: Get Path Waypoints
local function getPath(destination)
    local path = PathfindingService:CreatePath(agentParams)
    local success, _ = pcall(function()
        path:ComputeAsync(rootPart.Position, destination)
    end)

    if success and path.Status == Enum.PathStatus.Success then
        return path:GetWaypoints()
    end
    return nil
end

-- FUNCTION: Interact + Highlight Target
local function interact(actionName)
    for _, prompt in pairs(workspace:GetDescendants()) do
        if prompt:IsA("ProximityPrompt") and (prompt.ObjectText:find(actionName) or prompt.ActionText:find(actionName)) then
            if (rootPart.Position - prompt.Parent:GetPivot().Position).Magnitude < 20 then
                targetHighlight.Adornee = prompt.Parent -- Highlight the box or station
                fireproximityprompt(prompt)
                task.wait(0.5)
                targetHighlight.Adornee = nil
                return true
            end
        end
    end
    return false
end

-- THE MAIN CYCLE (INSTANT START)
task.spawn(function()
    print("[BoxFarm] Loop started.")
    while true do
        -- 1. Walk to Pickup
        local waypointsToPickup = getPath(PICKUP_POS)
        if waypointsToPickup then
            for _, wp in pairs(waypointsToPickup) do
                tweenTo(CFrame.new(wp.Position + Vector3.new(0, 3, 0)))
            end
        end
        
        -- Try to interact with "Pickup"
        local grabbed = interact("Pickup") 
        task.wait(0.5)

        -- 2. Walk to Delivery
        local waypointsToDeliver = getPath(DELIVER_POS)
        if waypointsToDeliver then
            for _, wp in pairs(waypointsToDeliver) do
                tweenTo(CFrame.new(wp.Position + Vector3.new(0, 3, 0)))
            end
        end
        
        -- Try to interact with "Deliver"
        interact("Deliver")
        task.wait(0.8)
        
        print("[BoxFarm] Cycle complete.")
    end
end)
