-- ── Trash Farm | Instant Start (No UI) ──────────────────────────────────────
-- Target: "Search Trash" 
-- Aesthetic: White Chams (No Outline)
-- Movement: Sine-wave Vertical Bobbing
-- ─────────────────────────────────────────────────────────────────────────────

local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local PathfindingService = game:GetService("PathfindingService")
local LocalPlayer      = Players.LocalPlayer

-- CONFIG
local WALK_SPEED    = 23
local ARRIVE_DIST   = 4
local PROMPT_PAD    = 0.2
local RECENT_LIMIT  = 5
local TARGET_NAME   = "Search Trash"
local BOB_AMPLITUDE = 1.5 
local BOB_SPEED     = 4  

local recentlySearched = {}

-- ── HIGHLIGHT SETUP (WHITE) ──────────────────────────────────────────────────
local targetHighlight = Instance.new("Highlight")
targetHighlight.Name = "TrashTargetChams"
targetHighlight.FillColor = Color3.fromRGB(255, 255, 255)
targetHighlight.FillTransparency = 0.4
targetHighlight.OutlineTransparency = 1 -- No Outline
targetHighlight.Parent = game:GetService("CoreGui")

-- ── HELPER FUNCTIONS ─────────────────────────────────────────────────────────
local function GetTrash()
    local folder = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Interactions")
    if not folder then return {} end
    local t = {}
    for _, child in ipairs(folder:GetChildren()) do
        local isRecent = false
        for _, ref in ipairs(recentlySearched) do if ref == child then isRecent = true break end end
        if child.Name == TARGET_NAME and not isRecent then 
            table.insert(t, child) 
        end
    end
    return t
end

-- ── PATHFINDING LOGIC ────────────────────────────────────────────────────────
local function WalkTo(targetObj)
    local char = LocalPlayer.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local targetPos = targetObj:GetPivot().Position
    local path = PathfindingService:CreatePath({AgentRadius=2, AgentHeight=5, AgentCanJump=true})
    local ok = pcall(function() path:ComputeAsync(hrp.Position, targetPos) end)

    if ok and path.Status == Enum.PathStatus.Success then
        local wps = path:GetWaypoints()
        for i=2, #wps do
            local wp = wps[i]
            local wpDist = (wp.Position - hrp.Position).Magnitude

            if wpDist >= 0.5 then
                -- Vertical Bobbing Logic
                local yOffset = math.sin(tick() * BOB_SPEED) * BOB_AMPLITUDE

                local t = TweenService:Create(hrp, TweenInfo.new(wpDist/WALK_SPEED, Enum.EasingStyle.Linear), {
                    CFrame = CFrame.new(wp.Position + Vector3.new(0, 3 + yOffset, 0)) * (hrp.CFrame - hrp.CFrame.Position)
                })
                t:Play()

                local elapsed = 0
                while elapsed < wpDist/WALK_SPEED do
                    task.wait(0.05); elapsed = elapsed + 0.05
                end
            end
        end
    end
end

-- ── MAIN LOOP (INSTANT START) ────────────────────────────────────────────────
task.spawn(function()
    print("[TrashFarm] Running instantly...")
    while true do
        local trashItems = GetTrash()

        table.sort(trashItems, function(a, b)
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then return false end
            return (a:GetPivot().Position - hrp.Position).Magnitude < (b:GetPivot().Position - hrp.Position).Magnitude
        end)

        if #trashItems == 0 then 
            task.wait(1) 
        else
            local target = trashItems[1]
            targetHighlight.Adornee = target

            WalkTo(target)

            local p = target:FindFirstChildOfClass("ProximityPrompt") or target:FindFirstChild("Prompt", true)
            if p and fireproximityprompt then
                fireproximityprompt(p)
                table.insert(recentlySearched, target)
                if #recentlySearched > RECENT_LIMIT then table.remove(recentlySearched, 1) end
                task.wait((p.HoldDuration or 0) + PROMPT_PAD)
            end
            
            targetHighlight.Adornee = nil
        end
        task.wait(0.1)
    end
end)
