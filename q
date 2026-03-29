local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

-- CONFIGURATION
local GUN_NAMES = {"Honey Badger"} 
local TARGET_PARTS = {"Main", "Collapsible Stock", "Handguard", "RearSight", "DustCover"} 
local TEXTURE_ID = "rbxassetid://115929460742391"
local DETECTION_RANGE = 2.5 -- Studs to apply; further than this removes it

-- VISUAL SETTINGS
local MOVE_SPEED = 0.12
local FADE_SPEED = 0.84
local ULTRA_LIGHT_RED = Color3.fromRGB(255, 170, 170) 
local WHITE = Color3.fromRGB(218, 218, 218)

local activeParts = {} -- Tracks parts currently within range
local currentOffset = 0
local timePassed = 0

local SIDES = {
    Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, 
    Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom
}

local function tableContains(tbl, str)
    for _, v in ipairs(tbl) do
        if v == str then return true end
    end
    return false
end

-- Function to create and return textures for a part
local function createTextures(part)
    local textures = {}
    for _, side in ipairs(SIDES) do
        local tex = Instance.new("Texture")
        tex.Name = "ProximityTexture" -- Named so we can find/remove it easily
        tex.Texture = TEXTURE_ID
        tex.Face = side
        tex.StudsPerTileU = 0.5
        tex.StudsPerTileV = 0.5
        tex.Parent = part
        table.insert(textures, tex)
    end
    return textures
end

-- Function to safely remove textures from a part
local function removeTextures(part)
    activeParts[part] = nil
    for _, child in ipairs(part:GetChildren()) do
        if child.Name == "ProximityTexture" then
            child:Destroy()
        end
    end
end

RunService.RenderStepped:Connect(function(deltaTime)
    -- MODIFIED: Finds the model in Workspace named after the local player
    local worldModel = workspace:FindFirstChild(Players.LocalPlayer.Name)
    local leftArm = worldModel and (worldModel:FindFirstChild("Left Arm") or worldModel:FindFirstChild("LeftHand"))

    -- 1. PROXIMITY CHECK
    if leftArm then
        -- Scan workspace for guns
        for _, item in ipairs(workspace:GetDescendants()) do
            if item:IsA("Model") and tableContains(GUN_NAMES, item.Name) then
                local primary = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
                
                if primary then
                    local distance = (leftArm.Position - primary.Position).Magnitude
                    
                    if distance <= DETECTION_RANGE then
                        -- IN RANGE: Apply textures to all target parts if not already tracking
                        for _, v in ipairs(item:GetDescendants()) do
                            if v:IsA("BasePart") and tableContains(TARGET_PARTS, v.Name) then
                                if not activeParts[v] then
                                    activeParts[v] = createTextures(v)
                                end
                            end
                        end
                    else
                        -- OUT OF RANGE: Remove textures from all target parts
                        for _, v in ipairs(item:GetDescendants()) do
                            if v:IsA("BasePart") and activeParts[v] then
                                removeTextures(v)
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2. ANIMATION LOOP
    currentOffset = currentOffset - (MOVE_SPEED * deltaTime)
    timePassed = timePassed + (deltaTime * FADE_SPEED)
    
    local alpha = (math.sin(timePassed) + 1) / 2 
    local newColor = ULTRA_LIGHT_RED:Lerp(WHITE, alpha)

    for part, textures in pairs(activeParts) do
        if part and part.Parent then
            for _, tex in ipairs(textures) do
                tex.OffsetStudsU = currentOffset
                tex.Color3 = newColor
            end
        else
            activeParts[part] = nil 
        end
    end
end)
