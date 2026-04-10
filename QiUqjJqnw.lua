-- ── Pyxo | Car Rob Auto Farm (Instant Run + White Highlight) ────────────────
local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local TweenService       = game:GetService("TweenService")
local PathfindingService = game:GetService("PathfindingService")
local LocalPlayer        = Players.LocalPlayer

local WALK_SPEED    = 23
local ARRIVE_DIST   = 4
local PROMPT_PAD    = 0.2
local BETWEEN_CAR   = 0.8
local MAX_PATH_DIST = 800

local function GetCars()
    local ok, folder = pcall(function() return workspace.Map.Interactions end)
    if not ok or not folder then return {} end
    local t = {}
    for _, child in ipairs(folder:GetChildren()) do
        if child.Name == "Car Rob" then table.insert(t, child) end
    end
    return t
end

local function GetCarPart(car)
    local body = car:FindFirstChild("Body")
    if body and body:IsA("BasePart") then return body end
    return car:FindFirstChildWhichIsA("BasePart", true)
end

local function Shuffle(t)
    for i = #t, 2, -1 do
        local j = math.random(1, i); t[i], t[j] = t[j], t[i]
    end
end

local function FirePrompt(prompt)
    if not prompt then return false end
    if fireproximityprompt then fireproximityprompt(prompt); return true end
    local old = prompt.HoldDuration; prompt.HoldDuration = 0
    task.wait(0.05)
    pcall(function() prompt:InputHoldBegin() end)
    task.wait(0.15)
    pcall(function() prompt:InputHoldEnd() end)
    prompt.HoldDuration = old; return true
end

local function FindPrompt(model, kw)
    for _, v in ipairs(model:GetDescendants()) do
        if v:IsA("ProximityPrompt") then
            if v.ActionText:lower():find(kw:lower()) or v.ObjectText:lower():find(kw:lower()) then
                return v
            end
        end
    end
    return nil
end

local function WalkTo(targetPos)
    local char = LocalPlayer.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end
    
    local path = PathfindingService:CreatePath({
        AgentRadius=2, AgentHeight=5, AgentCanJump=true, WaypointSpacing=4,
    })

    local ok = pcall(function() path:ComputeAsync(hrp.Position, targetPos) end)
    if ok and path.Status == Enum.PathStatus.Success then
        local wps = path:GetWaypoints()
        for i=2,#wps do
            local wp = wps[i]
            local wpDist = (wp.Position - hrp.Position).Magnitude
            if wpDist >= 0.5 then
                if wp.Action == Enum.PathWaypointAction.Jump then
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end
                local t = TweenService:Create(hrp, TweenInfo.new(wpDist/WALK_SPEED, Enum.EasingStyle.Linear), {CFrame = CFrame.new(wp.Position)*(hrp.CFrame-hrp.CFrame.Position)})
                t:Play()
                local elapsed = 0
                while elapsed < wpDist/WALK_SPEED do
                    task.wait(0.05); elapsed = elapsed + 0.05
                end
            end
        end
    end
end

local function RobCar(car)
    local part = GetCarPart(car)
    if not part then return end
    
    local char = LocalPlayer.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or (part.Position - hrp.Position).Magnitude > MAX_PATH_DIST then return end

    -- Clean White Highlight
    local hl = Instance.new("Highlight")
    hl.Name = "ActiveRobHighlight"
    hl.FillColor = Color3.fromRGB(255, 255, 255)
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency = 0.4
    hl.OutlineTransparency = 0
    hl.Adornee = car
    hl.Parent = car

    print("[CarRob] Target: " .. car.Name)
    WalkTo(part.Position + Vector3.new(3,0,0))
    
    task.wait(0.2)
    local bp = FindPrompt(car,"Break")
    if bp then FirePrompt(bp); task.wait((bp.HoldDuration or 0)+PROMPT_PAD) end
    
    task.wait(0.2)
    local gp = FindPrompt(car,"Grab")
    if gp then FirePrompt(gp); task.wait((gp.HoldDuration or 0)+PROMPT_PAD) end
    
    hl:Destroy()
    task.wait(BETWEEN_CAR)
end

-- Main Loop (Starts Instantly)
task.spawn(function()
    print("[CarRob] Instant-start active.")
    while true do
        local cars = GetCars()
        if #cars == 0 then 
            task.wait(2) 
        else
            Shuffle(cars)
            for _, car in ipairs(cars) do
                if car and car.Parent then 
                    RobCar(car) 
                end
            end
        end
        task.wait(1)
    end
end)
