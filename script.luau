-- ============================================
-- APOCALYPSE RISING 2 - ULTIMATE CHEAT
-- ============================================

local GUI_NAME = "COOL_ESP_GUI"
local oldGui = game:GetService("CoreGui"):FindFirstChild(GUI_NAME)
if oldGui then oldGui:Destroy() end
local oldPopup = game:GetService("CoreGui"):FindFirstChild("AR2_TargetPopup")
if oldPopup then oldPopup:Destroy() end
local oldFov = game:GetService("CoreGui"):FindFirstChild("AR2_FOV")
if oldFov then oldFov:Destroy() end

local ok_main, err_main = pcall(function()

local _G = _G
_G.gethui = _G.gethui or function() return game:GetService("CoreGui") end
_G.setreadonly = _G.setreadonly or _G.make_writable or _G.make_writeable or function() end

local function RandStr(len)
    local c = "abcdefghijklmnopqrstuvwxyz"
    local s = ""
    for _ = 1, len do
        local r = math.random(1, #c)
        s = s .. c:sub(r, r)
    end
    return s
end

local ID_HL  = RandStr(8)

-- ============================================
-- CONFIGURAÇÕES
-- ============================================
local Library = {
    MenuName           = "AR2 Ultimate v5.2",
    Enabled            = true,
    ESPTransparency    = 0.5,
    ShowNames          = true,
    ShowDistance       = true,
    ShowExceptionsESP  = false,
    Exceptions         = {},
    TextSize           = 14,
    MenuVisible        = true,
    UpdateInterval     = 0.1,
    LookDirection      = false,
    ArrowSize          = 10,
    ProximityAlert     = false,
    ShowProximityPopup = true,
    ProximityThreshold = 500,
    TargetAlertDistance = 500,
    MaxESPDistance     = 1000,
    TargetList         = {},
    SpectateTarget     = nil,
    HideKey            = Enum.KeyCode.Equals,
    Presets            = { [1] = nil, [2] = nil, [3] = nil },
    PopupPosition      = nil,

    SilentAim          = true,
    Hitscan            = true,
    NoRecoil           = true,
    NoSpread           = true,
    TargetPart         = "Head",
    TargetPlayers      = true,
    TargetZombies      = true,
    SilentAimMaxDistance = 1000,

    ShowFOV            = true,
    FOVSize            = 100,
    FOVSizeAim         = 35,
    FOVColorIdx        = 1
}

local FOVColors = {
    Color3.fromRGB(255, 255, 255),
    Color3.fromRGB(0, 255, 100),
    Color3.fromRGB(255, 50, 50),
    Color3.fromRGB(0, 220, 255)
}

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui          = game:GetService("CoreGui")
local HttpService      = game:GetService("HttpService")
local RunService       = game:GetService("RunService")
local LocalPlayer      = Players.LocalPlayer

local SAVE_FILE = "ar2_ultimate.json"

local function SaveSettings()
    local data = {}
    for k, v in pairs(Library) do
        if k == "PopupPosition" then
            if v then
                data[k] = { XS = v.X.Scale, XO = v.X.Offset, YS = v.Y.Scale, YO = v.Y.Offset }
            end
        elseif type(v) ~= "table" and type(v) ~= "userdata" and type(v) ~= "function" then
            if k == "HideKey" then data[k] = v.Name else data[k] = v end
        end
    end
    local ok, encoded = pcall(function() return HttpService:JSONEncode(data) end)
    if ok then pcall(function() writefile(SAVE_FILE, encoded) end) end
end

local function LoadSettings()
    local ok, content = pcall(function() return readfile(SAVE_FILE) end)
    if not ok or not content or content == "" then return end
    local ok2, d = pcall(function() return HttpService:JSONDecode(content) end)
    if not ok2 or not d then return end
    for k, v in pairs(d) do
        if Library[k] ~= nil then
            if k == "HideKey" then
                local ok3, kc = pcall(function() return Enum.KeyCode[v] end)
                if ok3 and kc then Library.HideKey = kc end
            elseif k == "PopupPosition" then
                if type(v) == "table" and v.XS then
                    Library.PopupPosition = UDim2.new(v.XS, v.XO, v.YS, v.YO)
                end
            elseif k ~= "Exceptions" and k ~= "TargetList" then
                Library[k] = v
            end
        end
    end
end

LoadSettings()

local NORMAL_COLOR   = Color3.fromRGB(255, 255, 255)
local TARGET_COLOR   = Color3.fromRGB(255, 150, 0)
local SPECTATE_COLOR = Color3.fromRGB(80,  200, 255)

-- ============================================
-- UNLOAD SYSTEM
-- ============================================
local unloadRefs = { connections = {}, guis = {} }
local function trackGui(gui) table.insert(unloadRefs.guis, gui); return gui end
local function trackConn(conn) table.insert(unloadRefs.connections, conn); return conn end

-- ============================================
-- VARIÁVEIS GLOBAIS
-- ============================================
local PlayerESPData = {}
local OriginalCFrame = nil
local SpectateConnection = nil
local IsBindingKey = false
local IsAiming = false

trackConn(UserInputService.InputBegan:Connect(function(input, processed)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then IsAiming = true end
end))
trackConn(UserInputService.InputEnded:Connect(function(input, processed)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then IsAiming = false end
end))

local function RestoreLocalPlayer()
    local char = LocalPlayer.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.LocalTransparencyModifier = 0 end
        end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.Anchored = false
            if OriginalCFrame then hrp.CFrame = OriginalCFrame; OriginalCFrame = nil end
        end
    end
end

local function StopSpectate()
    Library.SpectateTarget = nil
    if SpectateConnection then SpectateConnection:Disconnect(); SpectateConnection = nil end
    RestoreLocalPlayer()
end

local function UnloadAll()
    for _, c in ipairs(unloadRefs.connections) do pcall(function() c:Disconnect() end) end
    for _, g in ipairs(unloadRefs.guis) do pcall(function() g:Destroy() end) end
    
    for _, p in ipairs(Players:GetPlayers()) do
        local data = PlayerESPData and PlayerESPData[p]
        if data then
            if data.Highlight then pcall(function() data.Highlight:Destroy() end) end
            if data.BBG then pcall(function() data.BBG:Destroy() end) end
            if data.ArrowBBG then pcall(function() data.ArrowBBG:Destroy() end) end
        end
    end
    
    pcall(function()
        local fov = CoreGui:FindFirstChild("AR2_FOV")
        if fov then fov:Destroy() end
    end)
    pcall(function()
        local g = CoreGui:FindFirstChild(GUI_NAME)
        if g then g:Destroy() end
    end)
    pcall(function()
        local pop = CoreGui:FindFirstChild("AR2_TargetPopup")
        if pop then pop:Destroy() end
    end)

    pcall(function() RestoreLocalPlayer() end)
end

-- ============================================
-- FRAMEWORK HACKS
-- ============================================
local function makeWritable(t)
    if _G.setreadonly and type(t) == "table" then pcall(_G.setreadonly, t, false) end
end

local localPlayerRoot = nil
trackConn(LocalPlayer.CharacterAdded:Connect(function(c)
    localPlayerRoot = c:WaitForChild("HumanoidRootPart", 10)
end))
if LocalPlayer.Character then
    localPlayerRoot = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
end

task.spawn(function()
    pcall(function()
        local Framework = require(game:GetService("ReplicatedFirst"):WaitForChild("Framework"))
        local PlayersClass = Framework.require("Classes", "Players")
        local ItemData = Framework.require("Configs", "ItemData")
        local GlobalsConfig = Framework.require("Configs", "Globals")
        local Reticle = (Framework.Interface and Framework.Interface.Reticle) or Framework.require("Interface", "Reticle")

        local OriginalReticle = Reticle.GetFirearmTargetInfo

        if GlobalsConfig and Library.Hitscan then
            makeWritable(GlobalsConfig)
            GlobalsConfig.ProjectileGravity = 0
        end

        local RECOIL_KEYS = { "RecoilData", "RecoilDataCrouched" }
        local SPREAD_MOD_KEYS = { "HipSpread", "AimingSpread" }
        local zeroedRecoilCache = setmetatable({}, { __mode = "k" })
        local hitscanFireCache = setmetatable({}, { __mode = "k" })
        local hookedItems = setmetatable({}, { __mode = "k" })

        local function cloneTable(src, zeroNumbers)
            local copy = {}
            for k, v in pairs(src) do
                if zeroNumbers and type(v) == "number" then copy[k] = 0
                elseif type(v) == "table" then copy[k] = cloneTable(v, zeroNumbers)
                else copy[k] = v end
            end
            return copy
        end

        local function zeroAttachmentSpread(item)
            if not Library.NoSpread then return end
            local mods = item.AttachmentStatMods
            if type(mods) ~= "table" then return end
            for i = 1, 2 do
                local mod = mods[SPREAD_MOD_KEYS[i]]
                if type(mod) == "table" then
                    makeWritable(mod); mod.Multiplier = 0; mod.Bonus = 0
                end
            end
        end

        local function patchFirearm(item)
            if not item or item.Type ~= "Firearm" then return end
            local rawItem = rawget(item, "__item")
            local baseData = ItemData[item.Name]
            if not rawItem or not baseData then return end

            if Library.Hitscan and baseData.FireConfig then
                local fc = baseData.FireConfig
                local cached = hitscanFireCache[fc]
                if not cached then
                    cached = cloneTable(fc, false)
                    cached.MuzzleVelocity = 500000
                    hitscanFireCache[fc] = cached
                end
                rawset(rawItem, "FireConfig", cached)
            end

            if Library.NoRecoil or Library.NoSpread then
                for i = 1, 2 do
                    local key = RECOIL_KEYS[i]
                    local rd = baseData[key]
                    if rd then
                        local cached = zeroedRecoilCache[rd]
                        if not cached then
                            cached = cloneTable(rd, true)
                            cached.SpreadBase = 0; cached.SpreadAddTPSHip = 0
                            cached.SpreadAddTPSZoom = 0; cached.SpreadAddFPSHip = 0
                            cached.SpreadAddFPSZoom = 0; cached.SpreadAddFalling = 0
                            cached.SpreadAddMoving = 0; cached.ShiftForce = 0
                            cached.RaiseForce = 0; cached.SlideForce = 0
                            cached.KickUpForce = 0; cached.RollLeftBias = 0
                            cached.RollRightBias = 0; cached.ShiftShape = { 0, 0 }
                            zeroedRecoilCache[rd] = cached
                        end
                        rawset(rawItem, key, cached)
                    end
                end
            end
            zeroAttachmentSpread(item)
            if not hookedItems[item] and item.Changed then
                hookedItems[item] = true
                trackConn(item.Changed:Connect(function(prop)
                    if prop == "Attachments" then task.defer(zeroAttachmentSpread, item) end
                end))
            end
        end

        local function bindCharacterWeaponPatch(charObj)
            if not charObj then return end
            patchFirearm(charObj.EquippedItem)
            if charObj.Inventory then
                if type(charObj.Inventory.Containers) == "table" then
                    for _, c in next, charObj.Inventory.Containers do
                        if type(c.Occupants) == "table" then
                            for _, i in next, c.Occupants do patchFirearm(i) end
                        end
                    end
                end
                if type(charObj.Inventory.Equipment) == "table" then
                    for _, i in next, charObj.Inventory.Equipment do patchFirearm(i) end
                end
            end
            if charObj.EquipmentChanged then
                trackConn(charObj.EquipmentChanged:Connect(function()
                    patchFirearm(charObj.EquippedItem)
                end))
            end
        end

        local localPlayerObj = PlayersClass and PlayersClass.get()
        if localPlayerObj then
            if localPlayerObj.Character then bindCharacterWeaponPatch(localPlayerObj.Character) end
            if localPlayerObj.CharacterAdded then
                trackConn(localPlayerObj.CharacterAdded:Connect(bindCharacterWeaponPatch))
            end
        end

        if Reticle and Reticle.GetFirearmTargetInfo then
            local os_clock = os.clock
            local cachedTarget = nil
            local lastAimClock = 0
            makeWritable(Reticle)

            Reticle.GetFirearmTargetInfo = function(self, charObj, camObj, gunModel, isMelee)
                local origin, lookVector, flag = OriginalReticle(self, charObj, camObj, gunModel, isMelee)
                if not Library.SilentAim or isMelee or not origin then return origin, lookVector, flag end

                local now = os_clock()
                if now - lastAimClock > 0.016 or not cachedTarget or not cachedTarget.Parent then
                    lastAimClock = now
                    local Camera = workspace.CurrentCamera
                    local GetMouseLocation = UserInputService.GetMouseLocation
                    local WorldToViewportPoint = Camera and Camera.WorldToViewportPoint

                    if not Camera or not WorldToViewportPoint or not localPlayerRoot or #Players:GetPlayers() == 0 then
                        cachedTarget = nil
                    else
                        local myPos = localPlayerRoot.Position
                        local maxDist3DSqr = Library.SilentAimMaxDistance * Library.SilentAimMaxDistance
                        local mousePos = GetMouseLocation(UserInputService)
                        local mouseX, mouseY = mousePos.X, mousePos.Y
                        
                        local currentFov = IsAiming and Library.FOVSizeAim or Library.FOVSize
                        local maxFovDistSq = currentFov * currentFov
                        local checkFov = Library.ShowFOV

                        local bestDist = math.huge
                        local bestPart = nil

                        for _, p in ipairs(Players:GetPlayers()) do
                            if p ~= LocalPlayer and Library.TargetPlayers and not Library.Exceptions[p] then
                                local char = p.Character
                                local part = char and char:FindFirstChild(Library.TargetPart)
                                if part then
                                    local pPos = part.Position
                                    local offset = pPos - myPos
                                    if offset:Dot(offset) <= maxDist3DSqr then
                                        local screenPos, onScreen = WorldToViewportPoint(Camera, pPos)
                                        if onScreen then
                                            local dx = screenPos.X - mouseX
                                            local dy = screenPos.Y - mouseY
                                            local d2 = dx * dx + dy * dy
                                            
                                            if not checkFov or d2 <= maxFovDistSq then
                                                if d2 < bestDist then bestDist = d2; bestPart = part end
                                            end
                                        end
                                    end
                                end
                            end
                        end

                        if Library.TargetZombies then
                            local zombiesFolder = workspace:FindFirstChild("Zombies")
                            if zombiesFolder then
                                for _, zombie in ipairs(zombiesFolder:GetChildren()) do
                                    local part = zombie:FindFirstChild(Library.TargetPart)
                                    if part then
                                        local pPos = part.Position
                                        local offset = pPos - myPos
                                        if offset:Dot(offset) <= maxDist3DSqr then
                                            local screenPos, onScreen = WorldToViewportPoint(Camera, pPos)
                                            if onScreen then
                                                local dx = screenPos.X - mouseX
                                                local dy = screenPos.Y - mouseY
                                                local d2 = dx * dx + dy * dy
                                                
                                                if not checkFov or d2 <= maxFovDistSq then
                                                    if d2 < bestDist then bestDist = d2; bestPart = part end
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                        cachedTarget = bestPart
                    end
                end

                if cachedTarget and cachedTarget.Parent then
                    local diff = cachedTarget.Position - origin
                    if diff.Magnitude > 0 then lookVector = diff.Unit end
                end
                return origin, lookVector, flag
            end
        end
    end)
end)

-- ============================================
-- FOV CIRCLE
-- ============================================
local FOVGui = trackGui(Instance.new("ScreenGui"))
FOVGui.Name = "AR2_FOV"
FOVGui.ResetOnSpawn = false
FOVGui.IgnoreGuiInset = true
FOVGui.Parent = CoreGui

local FOVCircle = Instance.new("Frame")
FOVCircle.BackgroundTransparency = 1
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5) 
FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0) 
FOVCircle.Size = UDim2.new(0, 20, 0, 20) 
FOVCircle.Parent = FOVGui

local FOVCorner = Instance.new("UICorner")
FOVCorner.CornerRadius = UDim.new(1, 0)
FOVCorner.Parent = FOVCircle

local FOVStroke = Instance.new("UIStroke")
FOVStroke.Thickness = 2
FOVStroke.Transparency = 0.5
FOVStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
FOVStroke.Parent = FOVCircle

trackConn(RunService.RenderStepped:Connect(function()
    if Library.ShowFOV then
        FOVCircle.Visible = true
        local currentFov = IsAiming and Library.FOVSizeAim or Library.FOVSize
        local size = currentFov * 2 
        FOVCircle.Size = UDim2.new(0, size, 0, size)
        FOVStroke.Color = FOVColors[Library.FOVColorIdx]
        
        local cam = workspace.CurrentCamera
        if cam then
            FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
        end
    else
        FOVCircle.Visible = false
    end
end))

-- ============================================
-- POPUP DO ALVO (PROXIMITY ALERT) - MULTI PLAYER - DRAGGABLE
-- ============================================
local TargetPopupGui = trackGui(Instance.new("ScreenGui"))
TargetPopupGui.Name = "AR2_TargetPopup"
TargetPopupGui.ResetOnSpawn = false
TargetPopupGui.IgnoreGuiInset = true
TargetPopupGui.Parent = CoreGui

-- Wrapper (raiz do popup, é o que arrasta)
local PopupRoot = Instance.new("Frame")
PopupRoot.Name = "PopupRoot"
PopupRoot.Size = UDim2.new(0, 220, 0, 0)
PopupRoot.AutomaticSize = Enum.AutomaticSize.Y
PopupRoot.Position = Library.PopupPosition or UDim2.new(1, -230, 0, 90)
PopupRoot.BackgroundTransparency = 1
PopupRoot.Parent = TargetPopupGui

-- Container que recebe as linhas (fora do layout de drag)
local PopupContainer = Instance.new("Frame")
PopupContainer.Name = "PopupContainer"
PopupContainer.Size = UDim2.new(1, 0, 0, 0)
PopupContainer.AutomaticSize = Enum.AutomaticSize.Y
PopupContainer.BackgroundTransparency = 1
PopupContainer.Parent = PopupRoot

local PopupLayout = Instance.new("UIListLayout")
PopupLayout.Padding = UDim.new(0, 6)
PopupLayout.SortOrder = Enum.SortOrder.LayoutOrder
PopupLayout.Parent = PopupContainer

local rowPool = {}
local activeRows = {}

local function CreateRow()
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = Color3.fromRGB(18, 12, 12)
    row.BackgroundTransparency = 0.15
    row.BorderSizePixel = 0
    row.Visible = false
    row.Active = false
    row.Parent = PopupContainer
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 50, 50)
    stroke.Thickness = 2
    stroke.Transparency = 0.2
    stroke.Parent = row

    local sideBar = Instance.new("Frame")
    sideBar.Size = UDim2.new(0, 4, 1, -8)
    sideBar.Position = UDim2.new(0, 4, 0, 4)
    sideBar.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    sideBar.BorderSizePixel = 0
    Instance.new("UICorner", sideBar).CornerRadius = UDim.new(1, 0)
    sideBar.Parent = row

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, -70, 0, 16)
    nameLbl.Position = UDim2.new(0, 16, 0, 4)
    nameLbl.BackgroundTransparency = 1
    nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
    nameLbl.Text = ""
    nameLbl.Parent = row

    local distLbl = Instance.new("TextLabel")
    distLbl.Size = UDim2.new(0, 70, 0, 16)
    distLbl.Position = UDim2.new(1, -74, 0, 4)
    distLbl.BackgroundTransparency = 1
    distLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
    distLbl.Font = Enum.Font.GothamSemibold
    distLbl.TextSize = 11
    distLbl.TextXAlignment = Enum.TextXAlignment.Right
    distLbl.Text = ""
    distLbl.Parent = row

    local tagLbl = Instance.new("TextLabel")
    tagLbl.Size = UDim2.new(0, 60, 0, 12)
    tagLbl.Position = UDim2.new(0, 16, 0, 19)
    tagLbl.BackgroundTransparency = 1
    tagLbl.TextColor3 = Color3.fromRGB(255, 150, 0)
    tagLbl.Font = Enum.Font.GothamBold
    tagLbl.TextSize = 9
    tagLbl.TextXAlignment = Enum.TextXAlignment.Left
    tagLbl.Text = ""
    tagLbl.Parent = row

    return {
        Frame = row,
        Stroke = stroke,
        SideBar = sideBar,
        Name = nameLbl,
        Dist = distLbl,
        Tag = tagLbl,
    }
end

local function GetFreeRow()
    for _, row in ipairs(rowPool) do
        if not row.Frame.Visible then return row end
    end
    local newRow = CreateRow()
    table.insert(rowPool, newRow)
    return newRow
end

local function UpdateTargetPopup(entries)
    for _, row in ipairs(rowPool) do
        row.Frame.Visible = false
    end
    activeRows = {}

    if not entries or #entries == 0 then return end

    table.sort(entries, function(a, b)
        if a.isTarget ~= b.isTarget then return a.isTarget end
        return a.dist < b.dist
    end)

    for i, entry in ipairs(entries) do
        local row = GetFreeRow()
        local p = entry.player

        row.Frame.Visible = true
        row.Frame.LayoutOrder = i

        if entry.isTarget then
            row.Frame.BackgroundColor3 = Color3.fromRGB(30, 12, 12)
            row.Stroke.Color = Color3.fromRGB(255, 50, 50)
            row.SideBar.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
            row.Name.TextColor3 = Color3.fromRGB(255, 180, 180)
            row.Tag.Text = "⚠ ALVO"
            row.Tag.TextColor3 = Color3.fromRGB(255, 80, 80)
        else
            row.Frame.BackgroundColor3 = Color3.fromRGB(18, 14, 12)
            row.Stroke.Color = Color3.fromRGB(255, 150, 0)
            row.SideBar.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
            row.Name.TextColor3 = Color3.fromRGB(255, 220, 180)
            row.Tag.Text = "PLAYER"
            row.Tag.TextColor3 = Color3.fromRGB(255, 170, 60)
        end

        row.Name.Text = p.Name
        row.Dist.Text = entry.dist .. "m"

        activeRows[p] = row
    end
end

local function HideTargetPopup()
    for _, row in ipairs(rowPool) do
        row.Frame.Visible = false
    end
    activeRows = {}
end

-- ============================================
-- DRAG SYSTEM DO POPUP
-- ============================================
local popupDragging = false
local popupDragStart = nil
local popupStartPos = nil
local popupDragged = false

-- O próprio PopupRoot é quem arrasta (ele fica ATRÁS das linhas no ZIndex)
-- Usamos InputBegan no PopupRoot; as linhas têm Active=false para não bloquear
PopupRoot.Active = true
PopupRoot.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        popupDragging = true
        popupDragged = false
        popupDragStart = input.Position
        popupStartPos = PopupRoot.Position
    end
end)

trackConn(UserInputService.InputChanged:Connect(function(input)
    if popupDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - popupDragStart
        if math.abs(delta.X) > 2 or math.abs(delta.Y) > 2 then
            popupDragged = true
        end
        PopupRoot.Position = UDim2.new(
            popupStartPos.X.Scale, popupStartPos.X.Offset + delta.X,
            popupStartPos.Y.Scale, popupStartPos.Y.Offset + delta.Y
        )
    end
end))

trackConn(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if popupDragging then
            popupDragging = false
            if popupDragged then
                Library.PopupPosition = PopupRoot.Position
                SaveSettings()
            end
        end
    end
end))

-- ============================================
-- ESP SYSTEM
-- ============================================
local function GetArrowAngle(head)
    if not head or not head.Parent then return 0 end
    local lv = head.CFrame.LookVector
    local angle = math.deg(math.atan2(lv.X, -lv.Z))
    local cam = workspace.CurrentCamera
    if cam then
        local camLV = cam.CFrame.LookVector
        local camAngle = math.deg(math.atan2(camLV.X, -camLV.Z))
        angle = angle - camAngle
    end
    if angle < 0 then angle = angle + 360 end
    return math.floor((angle + 11.25) / 22.5) * 22.5
end

local function AttachESP(player, character)
    if player == LocalPlayer then return end
    local data = PlayerESPData[player]
    if not data then return end
    
    if data.Highlight and data.Highlight.Parent then data.Highlight:Destroy() end
    if data.BBG and data.BBG.Parent then data.BBG:Destroy() end
    if data.ArrowBBG and data.ArrowBBG.Parent then data.ArrowBBG.Parent:Destroy() end

    local hrp = character:WaitForChild("HumanoidRootPart", 5)
    if not hrp then return end

    local hl = Instance.new("Highlight")
    hl.Name = ID_HL
    hl.FillColor = NORMAL_COLOR
    hl.OutlineColor = NORMAL_COLOR
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Enabled = Library.Enabled
    hl.FillTransparency = 0.7
    hl.OutlineTransparency = Library.ESPTransparency
    hl.Parent = character
    data.Highlight = hl

    local bbg = Instance.new("BillboardGui")
    bbg.Size = UDim2.new(0,200,0,40)
    bbg.StudsOffsetWorldSpace = Vector3.new(0, -2.8, 0) 
    bbg.AlwaysOnTop = true
    bbg.ResetOnSpawn = false
    bbg.Parent = hrp
    data.BBG = bbg

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1,0,0,20)
    nameLbl.Position = UDim2.new(0,0,0,0)
    nameLbl.BackgroundTransparency = 1
    nameLbl.TextColor3 = NORMAL_COLOR
    nameLbl.TextStrokeTransparency = 0.4
    nameLbl.TextStrokeColor3 = Color3.fromRGB(0,0,0)
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = Library.TextSize
    nameLbl.Text = ""
    nameLbl.Parent = bbg

    local distLbl = Instance.new("TextLabel")
    distLbl.Size = UDim2.new(1,0,0,20)
    distLbl.Position = UDim2.new(0,0,0,20)
    distLbl.BackgroundTransparency = 1
    distLbl.TextColor3 = Color3.fromRGB(200,200,200)
    distLbl.TextStrokeTransparency = 0.4
    distLbl.TextStrokeColor3 = Color3.fromRGB(0,0,0)
    distLbl.Font = Enum.Font.GothamSemibold
    distLbl.TextSize = 12
    distLbl.Text = ""
    distLbl.Parent = bbg
    
    data.Label = nameLbl
    data.DistLabel = distLbl

    local sz = Library.ArrowSize
    local gSize = sz * 2
    local arrowBBG = Instance.new("BillboardGui")
    arrowBBG.Size = UDim2.new(0, gSize, 0, gSize)
    arrowBBG.StudsOffset = Vector3.new(0, 8, 0)
    arrowBBG.AlwaysOnTop = true
    arrowBBG.ResetOnSpawn = false
    arrowBBG.Enabled = Library.LookDirection
    arrowBBG.Parent = hrp
    data.ArrowBBG = arrowBBG

    local rotFrame = Instance.new("Frame")
    rotFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    rotFrame.Size = UDim2.new(1, 0, 1, 0)
    rotFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    rotFrame.BackgroundTransparency = 1
    rotFrame.BorderSizePixel = 0
    rotFrame.Rotation = 0
    rotFrame.Parent = arrowBBG
    data.RotFrame = rotFrame

    local arrowLbl = Instance.new("TextLabel")
    arrowLbl.AnchorPoint = Vector2.new(0.5, 0.5)
    arrowLbl.Size = UDim2.new(1, 0, 1, 0)
    arrowLbl.Position = UDim2.new(0.5, 0, 0.5, 0)
    arrowLbl.BackgroundTransparency = 1
    arrowLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
    arrowLbl.TextStrokeTransparency = 0.15
    arrowLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    arrowLbl.Font = Enum.Font.GothamBlack
    arrowLbl.TextSize = gSize
    arrowLbl.TextScaled = false
    arrowLbl.Text = "▲"
    arrowLbl.Parent = rotFrame
    data.ArrowLbl = arrowLbl

    data.Character = character
    data.HRP = hrp
    data.Humanoid = character:WaitForChild("Humanoid", 5)
    data.Head = character:WaitForChild("Head", 5)
end

local function SetupPlayerESP(player)
    if player == LocalPlayer then return end
    PlayerESPData[player] = { Character=nil, Highlight=nil, BBG=nil, Label=nil, DistLabel=nil, ArrowBBG=nil, RotFrame=nil, ArrowLbl=nil, HRP=nil, Humanoid=nil, Head=nil }
    local char = player.Character
    if char then task.wait(); AttachESP(player, char) end
    trackConn(player.CharacterAdded:Connect(function(newChar)
        task.wait(); AttachESP(player, newChar)
    end))
end

for _, p in ipairs(Players:GetPlayers()) do task.spawn(SetupPlayerESP, p) end
trackConn(Players.PlayerAdded:Connect(SetupPlayerESP))
trackConn(Players.PlayerRemoving:Connect(function(player)
    Library.TargetList[player] = nil
    if Library.SpectateTarget == player then StopSpectate() end
    if Library.Exceptions[player] then Library.Exceptions[player] = nil end
    PlayerESPData[player] = nil
end))

-- ============================================
-- UPDATE LOOP
-- ============================================
local accumulatedTime = 0

local function ClearAllESP()
    for _, data in pairs(PlayerESPData) do
        if data.Highlight then data.Highlight.Enabled = false end
        if data.BBG then data.BBG.Enabled = false end
        if data.ArrowBBG then data.ArrowBBG.Enabled = false end
    end
    HideTargetPopup()
end

trackConn(RunService.Heartbeat:Connect(function(dt)
    if not Library.Enabled then 
        ClearAllESP()
        return 
    end
    accumulatedTime = accumulatedTime + dt
    local interval = Library.UpdateInterval or 0.1
    if accumulatedTime < interval then return end
    accumulatedTime = 0

    pcall(function()
        local localChar = LocalPlayer.Character
        local localHRP = localChar and localChar:FindFirstChild("HumanoidRootPart")
        local refHRP = localHRP
        if Library.SpectateTarget ~= nil then
            local tChar = Library.SpectateTarget.Character
            local tHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")
            if tHRP then refHRP = tHRP end
        end

        local limitVal = Library.ESPLimit or 10000
        local limitSq = limitVal * limitVal
        local showNames = Library.ShowNames
        local showDist = Library.ShowDistance
        local lookDir = Library.LookDirection
        local textSz = Library.TextSize
        local spectateTarget = Library.SpectateTarget
        local maxDist = Library.MaxESPDistance
        local espTransparency = Library.ESPTransparency
        local textTransparency = 1 - espTransparency

        local popupEntries = {}
        local seenInPopup = {}

        for player, data in pairs(PlayerESPData) do
            local isException = Library.Exceptions[player] ~= nil
            local isTarget = Library.TargetList[player] == true
            
            local function HideAll()
                if data.Highlight then data.Highlight.Enabled = false end
                if data.BBG then data.BBG.Enabled = false end
                if data.ArrowBBG then data.ArrowBBG.Enabled = false end
            end

            if isException or player == LocalPlayer or player == spectateTarget then
                HideAll()
                continue
            end

            local hrp = data.HRP
            local humanoid = data.Humanoid
            local alive = hrp and humanoid and humanoid.Health > 0 and hrp.Parent ~= nil

            if not data.Highlight or not data.Label or not alive then
                HideAll()
                continue
            end

            local diffVector = hrp.Position - (refHRP and refHRP.Position or Vector3.new())
            local distSq = diffVector.X * diffVector.X + diffVector.Y * diffVector.Y + diffVector.Z * diffVector.Z
            local dist = math.sqrt(distSq)
            local distRounded = math.floor(dist)

            if Library.ProximityAlert and Library.ShowProximityPopup and localHRP then
                local myPos = localHRP.Position
                local alertDistSq = Library.ProximityThreshold * Library.ProximityThreshold
                local distToMeSq = (hrp.Position - myPos).Magnitude^2
                if distToMeSq <= alertDistSq and not seenInPopup[player] then
                    seenInPopup[player] = true
                    table.insert(popupEntries, {
                        player = player,
                        dist = distRounded,
                        isTarget = isTarget,
                    })
                end
            end

            if (distSq > limitSq) or (dist > maxDist) then
                HideAll()
                continue
            end

            local baseOutlineCol = isTarget and TARGET_COLOR 
                or (spectateTarget ~= nil and SPECTATE_COLOR or NORMAL_COLOR)

            data.Highlight.Enabled = true
            data.Highlight.OutlineColor = baseOutlineCol
            data.Highlight.FillColor = baseOutlineCol
            data.Highlight.OutlineTransparency = espTransparency

            data.BBG.Enabled = true
            data.Label.TextTransparency = textTransparency
            data.Label.TextStrokeTransparency = 1 - (espTransparency * 0.5) 
            data.Label.TextColor3 = baseOutlineCol
            data.Label.TextSize = textSz
            
            data.DistLabel.TextTransparency = textTransparency
            data.DistLabel.TextStrokeTransparency = 1 - (espTransparency * 0.5) 
            data.DistLabel.TextColor3 = baseOutlineCol
            
            local namePart = ""
            if showNames then 
                if isTarget then
                    namePart = "[ALVO] " .. player.Name
                else
                    namePart = player.Name 
                end
            end
            data.Label.Text = namePart
            
            local distPart = ""
            if showDist then distPart = "[" .. distRounded .. "m]" end
            data.DistLabel.Text = distPart

            if not (showNames or showDist) then
                data.BBG.Enabled = false
            end

            if lookDir and data.Head then
                data.RotFrame.Rotation = GetArrowAngle(data.Head)
                data.ArrowBBG.Enabled = true
            else
                data.ArrowBBG.Enabled = false
            end
        end

        if Library.ProximityAlert and Library.ShowProximityPopup and #popupEntries > 0 then
            UpdateTargetPopup(popupEntries)
        else
            HideTargetPopup()
        end
    end)
end))

-- ============================================
-- INTERFACE (LAYOUT COM SCROLL)
-- ============================================
local ScreenGui = trackGui(Instance.new("ScreenGui"))
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

local PANEL_W = 300
local TITLE_H = 44
local BTN_H = 34
local BTN_GAP = 8
local BTN_SIDE = 10
local SLIDER_H = 54
local SEC_H = 24
local TAB_H = 32
local MAX_VIEWPORT_H = 420

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0,PANEL_W,0,MAX_VIEWPORT_H)
MainFrame.Position = UDim2.new(0.3,0,0.1,0)
MainFrame.BackgroundColor3 = Color3.fromRGB(14,14,14)
MainFrame.BorderSizePixel = 0
MainFrame.Visible = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner",MainFrame).CornerRadius = UDim.new(0,8)

local PresetFrame = Instance.new("Frame")
PresetFrame.Size = UDim2.new(0, 130, 0, 300)
PresetFrame.Position = UDim2.new(0, -138, 0, 0)
PresetFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
PresetFrame.BorderSizePixel = 0
PresetFrame.Parent = MainFrame
Instance.new("UICorner", PresetFrame).CornerRadius = UDim.new(0, 8)

local PresetTitle = Instance.new("Frame")
PresetTitle.Size = UDim2.new(1, 0, 0, TITLE_H)
PresetTitle.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
PresetTitle.BorderSizePixel = 0
PresetTitle.Parent = PresetFrame
Instance.new("UICorner", PresetTitle).CornerRadius = UDim.new(0, 8)

local PTitleLbl = Instance.new("TextLabel")
PTitleLbl.Size = UDim2.new(1, 0, 1, 0)
PTitleLbl.BackgroundTransparency = 1
PTitleLbl.Text = "PRESETS"
PTitleLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
PTitleLbl.Font = Enum.Font.GothamBlack
PTitleLbl.TextSize = 10
PTitleLbl.Parent = PresetTitle

local updateGUIElements = nil
local slotUI = {}

local function BuildPresetSlots()
    local startY = TITLE_H + 8
    local slotH = (300 - TITLE_H - 24) / 3
    for i = 1, 3 do
        local slotY = startY + (i - 1) * (slotH + 4)
        local container = Instance.new("Frame")
        container.Size = UDim2.new(1, -12, 0, slotH)
        container.Position = UDim2.new(0, 6, 0, slotY)
        container.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
        container.BorderSizePixel = 0
        container.Parent = PresetFrame
        Instance.new("UICorner", container).CornerRadius = UDim.new(0, 6)

        local iconBox = Instance.new("Frame")
        iconBox.Size = UDim2.new(0, 36, 1, -8)
        iconBox.Position = UDim2.new(0, 4, 0, 4)
        iconBox.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
        iconBox.BorderSizePixel = 0
        iconBox.Parent = container
        Instance.new("UICorner", iconBox).CornerRadius = UDim.new(0, 4)

        local plusLbl = Instance.new("TextLabel")
        plusLbl.Size = UDim2.new(1, 0, 1, 0)
        plusLbl.BackgroundTransparency = 1
        plusLbl.Text = "+"
        plusLbl.TextColor3 = Color3.fromRGB(70, 70, 70)
        plusLbl.Font = Enum.Font.GothamBold
        plusLbl.TextSize = 18
        plusLbl.Parent = iconBox

        local numLbl = Instance.new("TextLabel")
        numLbl.Size = UDim2.new(0, 12, 0, 12)
        numLbl.Position = UDim2.new(0, 2, 0, 2)
        numLbl.BackgroundTransparency = 1
        numLbl.Text = tostring(i)
        numLbl.TextColor3 = Color3.fromRGB(150, 150, 150)
        numLbl.Font = Enum.Font.GothamBold
        numLbl.TextSize = 9
        numLbl.Parent = iconBox

        local btnContainer = Instance.new("Frame")
        btnContainer.Size = UDim2.new(1, -48, 1, -8)
        btnContainer.Position = UDim2.new(0, 44, 0, 4)
        btnContainer.BackgroundTransparency = 1
        btnContainer.Parent = container

        local subBtnH = (slotH - 8 - 4) / 3

        local function MakeSubBtn(text, order, color)
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(1, 0, 0, subBtnH)
            b.Position = UDim2.new(0, 0, 0, (order - 1) * (subBtnH + 2))
            b.BackgroundColor3 = color
            b.BorderSizePixel = 0
            b.AutoButtonColor = false
            b.Text = text
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.Font = Enum.Font.GothamBold
            b.TextSize = 8
            b.Parent = btnContainer
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 3)
            return b
        end

        local setBtn = MakeSubBtn("Set", 1, Color3.fromRGB(180, 110, 20))
        local applyBtn = MakeSubBtn("Apply", 2, Color3.fromRGB(34, 130, 58))
        local clearBtn = MakeSubBtn("Clear", 3, Color3.fromRGB(140, 40, 40))

        slotUI[i] = { IconBox = iconBox, Plus = plusLbl }

        local function UpdateSlotVisual()
            local hasData = Library.Presets[i] ~= nil
            plusLbl.TextColor3 = hasData and Color3.fromRGB(80, 200, 255) or Color3.fromRGB(70, 70, 70)
            iconBox.BackgroundColor3 = hasData and Color3.fromRGB(20, 45, 60) or Color3.fromRGB(28, 28, 28)
        end

        setBtn.MouseButton1Click:Connect(function()
            local p = {}
            for k, v in pairs(Library) do
                if type(v) ~= "table" and type(v) ~= "userdata" and k ~= "HideKey" and k ~= "MenuName" and k ~= "Presets" and k ~= "TargetList" and k ~= "SpectateTarget" and k ~= "Exceptions" and k ~= "PopupPosition" then
                    p[k] = v
                end
            end
            Library.Presets[i] = p
            SaveSettings()
            UpdateSlotVisual()
        end)
        applyBtn.MouseButton1Click:Connect(function()
            local p = Library.Presets[i]
            if not p then return end
            for k, v in pairs(p) do if Library[k] ~= nil and k ~= "Exceptions" then Library[k] = v end end
            if updateGUIElements then updateGUIElements() end
            SaveSettings()
        end)
        clearBtn.MouseButton1Click:Connect(function()
            Library.Presets[i] = nil
            SaveSettings()
            UpdateSlotVisual()
        end)
        UpdateSlotVisual()
    end
end
BuildPresetSlots()

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1,0,0,TITLE_H)
TitleBar.BackgroundColor3 = Color3.fromRGB(22,22,22)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame
Instance.new("UICorner",TitleBar).CornerRadius = UDim.new(0,8)

local tfill = Instance.new("Frame")
tfill.Size = UDim2.new(1,0,0.5,0)
tfill.Position = UDim2.new(0,0,0.5,0)
tfill.BackgroundColor3 = Color3.fromRGB(22,22,22)
tfill.BorderSizePixel = 0
tfill.Parent = TitleBar

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -40, 1, 0)
TitleLabel.Position = UDim2.new(0, 20, 0, 0)
TitleLabel.Text = Library.MenuName
TitleLabel.TextColor3 = Color3.fromRGB(240, 240, 240)
TitleLabel.BackgroundTransparency = 1
TitleLabel.TextSize = 12
TitleLabel.Font = Enum.Font.GothamBlack
TitleLabel.TextXAlignment = Enum.TextXAlignment.Center
TitleLabel.Parent = TitleBar

local dragging, dragStart, startPos
TitleBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = i.Position
        startPos = MainFrame.Position
    end
end)
trackConn(UserInputService.InputChanged:Connect(function(i)
    if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset+d.X, startPos.Y.Scale, startPos.Y.Offset+d.Y)
    end
end))
trackConn(UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end))

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -20, 0, TAB_H)
TabBar.Position = UDim2.new(0, 10, 0, TITLE_H - 4)
TabBar.BackgroundColor3 = Color3.fromRGB(18,18,18)
TabBar.BorderSizePixel = 0
TabBar.Parent = MainFrame
Instance.new("UICorner", TabBar).CornerRadius = UDim.new(0, 6)

local TAB_NAMES = { "Combat", "ESP", "Player", "Settings" }
local TAB_COLORS = {
    Color3.fromRGB(220, 60, 60),
    Color3.fromRGB(60, 130, 220),
    Color3.fromRGB(160, 80, 200),
    Color3.fromRGB(120, 120, 120),
}

local pages = {}
local tabButtons = {}

for i = 1, 4 do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1/4, -4, 1, -4)
    btn.Position = UDim2.new((i-1)/4, 2, 0, 2)
    btn.BackgroundColor3 = (i == 1) and TAB_COLORS[i] or Color3.fromRGB(30,30,30)
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Text = TAB_NAMES[i]
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = TabBar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    tabButtons[i] = btn

    local f = Instance.new("ScrollingFrame")
    f.Size = UDim2.new(1,0,1,-TITLE_H-TAB_H+4)
    f.Position = UDim2.new(0,0,0,TITLE_H+TAB_H-4)
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.ScrollBarThickness = 2
    f.ScrollBarImageColor3 = Color3.fromRGB(100,100,100)
    f.CanvasSize = UDim2.new(0,0,0,0)
    f.AutomaticCanvasSize = Enum.AutomaticSize.Y
    f.Visible = (i==1)
    f.Parent = MainFrame
    pages[i] = f
end

local function SetPage(p)
    for i, f in ipairs(pages) do f.Visible = (i==p) end
    for i, b in ipairs(tabButtons) do
        b.BackgroundColor3 = (i == p) and TAB_COLORS[i] or Color3.fromRGB(30,30,30)
    end
end

for i, b in ipairs(tabButtons) do
    b.MouseButton1Click:Connect(function() SetPage(i) end)
end

local function MakeButton(parent, label, yPos, onColor, offColor, isOn)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1,-(BTN_SIDE*2),0,BTN_H)
    btn.Position = UDim2.new(0,BTN_SIDE,0,yPos)
    btn.BackgroundColor3 = isOn and onColor or offColor
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Text = ""
    btn.Parent = parent
    Instance.new("UICorner",btn).CornerRadius = UDim.new(0,5)

    local nl = Instance.new("TextLabel")
    nl.Size = UDim2.new(0.7,0,1,0)
    nl.Position = UDim2.new(0,12,0,0)
    nl.BackgroundTransparency = 1
    nl.TextColor3 = Color3.fromRGB(255,255,255)
    nl.Font = Enum.Font.GothamSemibold
    nl.TextSize = 12
    nl.TextXAlignment = Enum.TextXAlignment.Left
    nl.Text = label
    nl.Parent = btn

    local st = Instance.new("TextLabel")
    st.Size = UDim2.new(0,36,1,0)
    st.Position = UDim2.new(1,-44,0,0)
    st.BackgroundTransparency = 1
    st.TextColor3 = Color3.fromRGB(255,255,255)
    st.TextTransparency = 0.35
    st.Font = Enum.Font.Gotham
    st.TextSize = 10
    st.TextXAlignment = Enum.TextXAlignment.Right
    st.Text = isOn and "ON" or "OFF"
    st.Parent = btn
    return btn, st
end

local function MakeSlider(parent, label, yPos, initVal, minVal, maxVal, isInt, fillColor, fmtFn)
    local sec = Instance.new("Frame")
    sec.Size = UDim2.new(1,-(BTN_SIDE*2),0,SLIDER_H)
    sec.Position = UDim2.new(0,BTN_SIDE,0,yPos)
    sec.BackgroundColor3 = Color3.fromRGB(22,22,22)
    sec.BorderSizePixel = 0
    sec.Parent = parent
    Instance.new("UICorner",sec).CornerRadius = UDim.new(0,5)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.6,0,0,20)
    lbl.Position = UDim2.new(0,10,0,6)
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(160,160,160)
    lbl.BackgroundTransparency = 1
    lbl.TextSize = 10
    lbl.Font = Enum.Font.GothamSemibold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = sec

    local vl = Instance.new("TextLabel")
    vl.Size = UDim2.new(0.4,-10,0,20)
    vl.Position = UDim2.new(0.6,0,0,6)
    vl.TextColor3 = Color3.fromRGB(200,200,200)
    vl.BackgroundTransparency = 1
    vl.TextSize = 10
    vl.Font = Enum.Font.GothamSemibold
    vl.TextXAlignment = Enum.TextXAlignment.Right
    vl.Parent = sec

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1,-20,0,4)
    bar.Position = UDim2.new(0,10,0,36)
    bar.BackgroundColor3 = Color3.fromRGB(45,45,45)
    bar.BorderSizePixel = 0
    Instance.new("UICorner",bar).CornerRadius = UDim.new(1,0)
    bar.Parent = sec

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = fillColor or Color3.fromRGB(90,170,245)
    fill.BorderSizePixel = 0
    Instance.new("UICorner",fill).CornerRadius = UDim.new(1,0)
    fill.Parent = bar

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0,14,0,14)
    dot.BackgroundColor3 = Color3.fromRGB(255,255,255)
    dot.BorderSizePixel = 0
    Instance.new("UICorner",dot).CornerRadius = UDim.new(1,0)
    dot.Parent = bar

    local onChange = nil
    local function SetVal(v)
        local cl = math.clamp(v,minVal,maxVal)
        local p = (cl-minVal)/(maxVal-minVal)
        fill.Size = UDim2.new(p,0,1,0)
        dot.Position = UDim2.new(p,-7,0.5,-7)
        if isInt then cl = math.floor(cl) end
        if fmtFn then vl.Text = fmtFn(cl) else vl.Text = tostring(cl) end
        return cl
    end
    SetVal(initVal)

    local dt = false
    sec.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dt=true end
    end)
    trackConn(UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dt=false end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(i)
        if dt and i.UserInputType==Enum.UserInputType.MouseMovement then
            local v = minVal+math.clamp((i.Position.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)*(maxVal-minVal)
            if isInt then v=math.floor(v) end
            SetVal(v)
            if onChange then onChange(v) end
        end
    end))
    return sec, function(cb) onChange=cb end, SetVal
end

local function MakeSecLabel(parent, text, yPos)
    local line = Instance.new("Frame")
    line.Size = UDim2.new(1,-(BTN_SIDE*2),0,1)
    line.Position = UDim2.new(0,BTN_SIDE,0,yPos)
    line.BackgroundColor3 = Color3.fromRGB(38,38,38)
    line.BorderSizePixel = 0
    line.Parent = parent

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1,-(BTN_SIDE*2),0,16)
    l.Position = UDim2.new(0,BTN_SIDE,0,yPos+4)
    l.BackgroundTransparency = 1
    l.TextColor3 = Color3.fromRGB(90,90,90)
    l.Font = Enum.Font.GothamSemibold
    l.TextSize = 10
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = parent
end

local function MakePlayerList(parent, yPos, getTarget, setTarget, rowColor, nameColor, isExceptionsList, onToggleException)
    local ROW_H = 28
    local MAX_ROWS = 4

    local searchBox = Instance.new("TextBox")
    searchBox.Size = UDim2.new(1,-(BTN_SIDE*2) - (isExceptionsList and 34 or 0),0,30)
    searchBox.Position = UDim2.new(0,BTN_SIDE,0,yPos)
    searchBox.BackgroundColor3 = Color3.fromRGB(28,28,28)
    searchBox.BorderSizePixel = 0
    searchBox.PlaceholderText = "Search player..."
    searchBox.PlaceholderColor3 = Color3.fromRGB(65,65,65)
    searchBox.Text = ""
    searchBox.TextColor3 = Color3.fromRGB(220,220,220)
    searchBox.Font = Enum.Font.GothamSemibold
    searchBox.TextSize = 12
    searchBox.ClearTextOnFocus = false
    searchBox.Parent = parent
    Instance.new("UICorner",searchBox).CornerRadius = UDim.new(0,5)

    local excepBtn = nil
    if isExceptionsList and onToggleException then
        excepBtn = Instance.new("TextButton")
        excepBtn.Size = UDim2.new(0, 30, 0, 30)
        excepBtn.Position = UDim2.new(1, -BTN_SIDE - 30, 0, yPos)
        excepBtn.BackgroundColor3 = Library.ShowExceptionsESP and Color3.fromRGB(200,150,30) or Color3.fromRGB(60,60,60)
        excepBtn.BorderSizePixel = 0
        excepBtn.AutoButtonColor = false
        excepBtn.Text = "E"
        excepBtn.TextColor3 = Color3.fromRGB(255,255,255)
        excepBtn.Font = Enum.Font.GothamBlack
        excepBtn.TextSize = 14
        excepBtn.Parent = parent
        Instance.new("UICorner",excepBtn).CornerRadius = UDim.new(0,5)
        
        excepBtn.MouseButton1Click:Connect(onToggleException)
    end
    yPos = yPos+30+8

    local listFrame = Instance.new("ScrollingFrame")
    listFrame.Size = UDim2.new(1,-(BTN_SIDE*2),0,ROW_H*MAX_ROWS)
    listFrame.Position = UDim2.new(0,BTN_SIDE,0,yPos)
    listFrame.BackgroundColor3 = Color3.fromRGB(20,20,20)
    listFrame.BorderSizePixel = 0
    listFrame.ScrollBarThickness = 4
    listFrame.ScrollBarImageColor3 = Color3.fromRGB(90,90,90)
    listFrame.CanvasSize = UDim2.new(0,0,0,0)
    listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    listFrame.Parent = parent
    Instance.new("UICorner",listFrame).CornerRadius = UDim.new(0,5)
    Instance.new("UIListLayout",listFrame).SortOrder = Enum.SortOrder.LayoutOrder

    local rows = {}
    local function Rebuild(q)
        for _,r in pairs(rows) do r:Destroy() end
        rows={}
        q = string.lower(q)
        local count = 0
        for _,p in ipairs(Players:GetPlayers()) do
            if p==LocalPlayer then continue end
            if q~="" and not string.find(string.lower(p.Name),q,1,true) then continue end
            
            local isTarget = false
            if isExceptionsList then
                isTarget = getTarget(p) == true
            else
                isTarget = getTarget(p) == true
            end

            count=count+1
            local row = Instance.new("TextButton")
            row.Size = UDim2.new(1,0,0,ROW_H)
            row.BackgroundColor3 = isTarget and rowColor or Color3.fromRGB(28,28,28)
            row.BorderSizePixel = 0
            row.AutoButtonColor = false
            row.Text = ""
            row.LayoutOrder = count
            row.Parent = listFrame

            local nl = Instance.new("TextLabel")
            nl.Size = UDim2.new(1,-12,1,0)
            nl.Position = UDim2.new(0,10,0,0)
            nl.BackgroundTransparency = 1
            nl.TextColor3 = isTarget and nameColor or Color3.fromRGB(210,210,210)
            nl.Font = Enum.Font.GothamSemibold
            nl.TextSize = 11
            nl.TextXAlignment = Enum.TextXAlignment.Left
            nl.Text = isExceptionsList and (p.Name .. (isTarget and " [Ignored]" or "")) or p.Name
            nl.Parent = row

            local pl = p
            row.MouseButton1Click:Connect(function()
                if isExceptionsList then
                    if getTarget(pl) then
                        setTarget(pl, nil)
                    else
                        setTarget(pl, true)
                    end
                else
                    if getTarget(pl) then
                        setTarget(pl, nil)
                    else
                        setTarget(pl, true)
                    end
                end
                Rebuild(searchBox.Text)
            end)
            table.insert(rows, row)
        end
    end

    Rebuild("")
    searchBox:GetPropertyChangedSignal("Text"):Connect(function() Rebuild(searchBox.Text) end)
    trackConn(Players.PlayerAdded:Connect(function() Rebuild(searchBox.Text) end))
    trackConn(Players.PlayerRemoving:Connect(function(p)
        if not isExceptionsList and getTarget()==p then setTarget(nil) end
        task.wait()
        Rebuild(searchBox.Text)
    end))
    
    return yPos + ROW_H*MAX_ROWS
end

-- ============================================
-- PAGE 1: COMBAT
-- ============================================
local P1 = pages[1]
local y = 8
MakeSecLabel(P1,"AIMBOT & WEAPONS",y)
y = y + SEC_H
local b_sa, s_sa = MakeButton(P1,"Silent Aim", y, Color3.fromRGB(200,50,50), Color3.fromRGB(80,20,20), Library.SilentAim)
y = y + BTN_H + BTN_GAP
local b_hs, s_hs = MakeButton(P1,"Hitscan", y, Color3.fromRGB(30,110,200), Color3.fromRGB(16,44,80), Library.Hitscan)
y = y + BTN_H + BTN_GAP
local b_nr, s_nr = MakeButton(P1,"No Recoil", y, Color3.fromRGB(122,58,185), Color3.fromRGB(50,24,75), Library.NoRecoil)
y = y + BTN_H + BTN_GAP
local b_ns, s_ns = MakeButton(P1,"No Spread", y, Color3.fromRGB(185,110,16), Color3.fromRGB(75,44,8), Library.NoSpread)
y = y + BTN_H + BTN_GAP
local b_tp, s_tp = MakeButton(P1,"Target Players", y, Color3.fromRGB(34,130,58), Color3.fromRGB(20,55,28), Library.TargetPlayers)
y = y + BTN_H + BTN_GAP
local b_tz, s_tz = MakeButton(P1,"Target Zombies", y, Color3.fromRGB(34,130,58), Color3.fromRGB(20,55,28), Library.TargetZombies)
y = y + BTN_H + BTN_GAP

MakeSecLabel(P1,"COMBAT OPTIONS",y)
y = y + SEC_H
local _, onSA, setSA = MakeSlider(P1,"Aim Distance", y, Library.SilentAimMaxDistance, 100, 3000, true, Color3.fromRGB(255,80,80), tostring)
onSA(function(v) Library.SilentAimMaxDistance = v; SaveSettings() end)
y = y + SLIDER_H + BTN_GAP

-- ============================================
-- PAGE 2: ESP
-- ============================================
local P2 = pages[2]
y = 8
MakeSecLabel(P2,"ESP MASTER",y)
y = y + SEC_H
local b1, s1 = MakeButton(P2,"ESP Enabled", y, Color3.fromRGB(34,130,58), Color3.fromRGB(20,55,28), Library.Enabled)
y = y + BTN_H + BTN_GAP
local b2, s2 = MakeButton(P2,"Show Names", y, Color3.fromRGB(30,110,200), Color3.fromRGB(16,44,80), Library.ShowNames)
y = y + BTN_H + BTN_GAP
local b3, s3 = MakeButton(P2,"Show Distance", y, Color3.fromRGB(122,58,185), Color3.fromRGB(50,24,75), Library.ShowDistance)
y = y + BTN_H + BTN_GAP

MakeSecLabel(P2,"ESP DISTANCE & SIZE",y)
y = y + SEC_H
local _, onMaxDist, setMaxDist = MakeSlider(P2,"Max Distance", y, Library.MaxESPDistance, 100, 5000, true, Color3.fromRGB(90,170,245), tostring)
onMaxDist(function(v) Library.MaxESPDistance = v; SaveSettings() end)
y = y + SLIDER_H + BTN_GAP
local _, onTrans, setTrans = MakeSlider(P2,"Transparency", y, Library.ESPTransparency, 0, 1, false, Color3.fromRGB(90,170,245), function(v) return math.floor(v*100).."%" end)
onTrans(function(v) Library.ESPTransparency = v; SaveSettings() end)
y = y + SLIDER_H + BTN_GAP
local b5, s5 = MakeButton(P2,"Look Direction", y, Color3.fromRGB(122,58,185), Color3.fromRGB(50,24,75), Library.LookDirection)
y = y + BTN_H + BTN_GAP

MakeSecLabel(P2,"EXCEPTIONS (IGNORE PLAYER)",y)
y = y + SEC_H
local b_excep_esp, s_excep_esp = MakeButton(P2,"ESP on Exceptions", y, Color3.fromRGB(200,150,30), Color3.fromRGB(80,60,10), Library.ShowExceptionsESP)
y = y + BTN_H + BTN_GAP

MakePlayerList(P2, y, function(p) return Library.Exceptions[p] end, function(p, isEx) Library.Exceptions[p] = isEx end, Color3.fromRGB(60, 60, 80), Color3.fromRGB(200, 200, 200), true, function()
    Library.ShowExceptionsESP = not Library.ShowExceptionsESP
    updateGUIElements()
    SaveSettings()
end)

-- ============================================
-- PAGE 3: PLAYER (Proximity + Target)
-- ============================================
local P3 = pages[3]
y = 8
MakeSecLabel(P3,"PROXIMITY ALERT (GERAL)",y)
y = y + SEC_H
local b_pa, s_pa = MakeButton(P3,"Proximity Alert", y, Color3.fromRGB(185,110,16), Color3.fromRGB(75,44,8), Library.ProximityAlert)
y = y + BTN_H + BTN_GAP
local b_popup, s_popup = MakeButton(P3,"Show Proximity Popup", y, Color3.fromRGB(122,58,185), Color3.fromRGB(50,24,75), Library.ShowProximityPopup)
y = y + BTN_H + BTN_GAP
local _, onProxR, setProxR = MakeSlider(P3,"Alert Range (Geral)", y, Library.ProximityThreshold, 100, 2000, true, Color3.fromRGB(255,80,80), tostring)
onProxR(function(v) Library.ProximityThreshold = v; SaveSettings() end)
y = y + SLIDER_H + BTN_GAP

MakeSecLabel(P3,"ALVO ESPECIFICO (MULTIPLOS)",y)
y = y + SEC_H
local _, onTargR, setTargR = MakeSlider(P3,"Target Alert Range", y, Library.TargetAlertDistance, 100, 2000, true, Color3.fromRGB(255,80,80), tostring)
onTargR(function(v) Library.TargetAlertDistance = v; SaveSettings() end)
y = y + SLIDER_H + BTN_GAP

MakePlayerList(P3, y, function(p) return Library.TargetList[p] end, function(p, isT) Library.TargetList[p] = isT end, Color3.fromRGB(255,150,0), Color3.fromRGB(255,200,150), false)

-- ============================================
-- PAGE 4: SETTINGS
-- ============================================
local P4 = pages[4]
y = 8
MakeSecLabel(P4,"CONFIGURATION",y)
y = y + SEC_H
local b_fov, s_fov = MakeButton(P4,"Show FOV", y, Color3.fromRGB(34,130,58), Color3.fromRGB(20,55,28), Library.ShowFOV)
y = y + BTN_H + BTN_GAP
local _, onFovSize, setFovVal = MakeSlider(P4,"FOV Normal (Hip)", y, Library.FOVSize, 10, 500, true, Color3.fromRGB(90,170,245), tostring)
onFovSize(function(v) Library.FOVSize = v; SaveSettings() end)
y = y + SLIDER_H + BTN_GAP
local _, onFovSizeAim, setFovAimVal = MakeSlider(P4,"FOV Mira (ADS)", y, Library.FOVSizeAim, 10, 500, true, Color3.fromRGB(255,80,80), tostring)
onFovSizeAim(function(v) Library.FOVSizeAim = v; SaveSettings() end)
y = y + SLIDER_H + BTN_GAP

local keyBtn = Instance.new("TextButton")
keyBtn.Size = UDim2.new(1, -BTN_SIDE*2, 0, BTN_H)
keyBtn.Position = UDim2.new(0, BTN_SIDE, 0, y)
keyBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 75)
keyBtn.BorderSizePixel = 0
keyBtn.AutoButtonColor = false
keyBtn.Text = ""
keyBtn.Parent = P4
Instance.new("UICorner", keyBtn).CornerRadius = UDim.new(0, 5)

local keyLbl = Instance.new("TextLabel")
keyLbl.Size = UDim2.new(1, -20, 1, 0)
keyLbl.Position = UDim2.new(0, 10, 0, 0)
keyLbl.BackgroundTransparency = 1
keyLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
keyLbl.Font = Enum.Font.GothamSemibold
keyLbl.TextSize = 11
keyLbl.TextXAlignment = Enum.TextXAlignment.Left
keyLbl.Text = "Hide Key: " .. Library.HideKey.Name
keyLbl.Parent = keyBtn
y = y + BTN_H + BTN_GAP

keyBtn.MouseButton1Click:Connect(function()
    IsBindingKey = true
    keyLbl.Text = "Press any key..."
    keyLbl.TextColor3 = Color3.fromRGB(255, 255, 100)
end)

MakeSecLabel(P4,"UNLOAD",y)
y = y + SEC_H
local unloadFullBtn = Instance.new("TextButton")
unloadFullBtn.Size = UDim2.new(1, -BTN_SIDE*2, 0, 40)
unloadFullBtn.Position = UDim2.new(0, BTN_SIDE, 0, y)
unloadFullBtn.BackgroundColor3 = Color3.fromRGB(140, 40, 40)
unloadFullBtn.BorderSizePixel = 0
unloadFullBtn.AutoButtonColor = false
unloadFullBtn.Text = "UNLOAD ALL"
unloadFullBtn.TextColor3 = Color3.fromRGB(255,255,255)
unloadFullBtn.Font = Enum.Font.GothamBlack
unloadFullBtn.TextSize = 13
unloadFullBtn.Parent = P4
Instance.new("UICorner", unloadFullBtn).CornerRadius = UDim.new(0, 6)

unloadFullBtn.MouseButton1Click:Connect(function()
    UnloadAll()
end)

-- ============================================
-- UPDATE GUI
-- ============================================
updateGUIElements = function()
    TitleLabel.Text = Library.MenuName
    s1.Text = Library.Enabled and "ON" or "OFF"
    b1.BackgroundColor3 = Library.Enabled and Color3.fromRGB(34,130,58) or Color3.fromRGB(20,55,28)
    s_sa.Text = Library.SilentAim and "ON" or "OFF"
    b_sa.BackgroundColor3 = Library.SilentAim and Color3.fromRGB(200,50,50) or Color3.fromRGB(80,20,20)
    s_hs.Text = Library.Hitscan and "ON" or "OFF"
    b_hs.BackgroundColor3 = Library.Hitscan and Color3.fromRGB(30,110,200) or Color3.fromRGB(16,44,80)
    s_nr.Text = Library.NoRecoil and "ON" or "OFF"
    b_nr.BackgroundColor3 = Library.NoRecoil and Color3.fromRGB(122,58,185) or Color3.fromRGB(50,24,75)
    s_ns.Text = Library.NoSpread and "ON" or "OFF"
    b_ns.BackgroundColor3 = Library.NoSpread and Color3.fromRGB(185,110,16) or Color3.fromRGB(75,44,8)
    s_tp.Text = Library.TargetPlayers and "ON" or "OFF"
    b_tp.BackgroundColor3 = Library.TargetPlayers and Color3.fromRGB(34,130,58) or Color3.fromRGB(20,55,28)
    s_tz.Text = Library.TargetZombies and "ON" or "OFF"
    b_tz.BackgroundColor3 = Library.TargetZombies and Color3.fromRGB(34,130,58) or Color3.fromRGB(20,55,28)
    s2.Text = Library.ShowNames and "ON" or "OFF"
    b2.BackgroundColor3 = Library.ShowNames and Color3.fromRGB(30,110,200) or Color3.fromRGB(16,44,80)
    s3.Text = Library.ShowDistance and "ON" or "OFF"
    b3.BackgroundColor3 = Library.ShowDistance and Color3.fromRGB(122,58,185) or Color3.fromRGB(50,24,75)
    s_excep_esp.Text = Library.ShowExceptionsESP and "ON" or "OFF"
    b_excep_esp.BackgroundColor3 = Library.ShowExceptionsESP and Color3.fromRGB(200,150,30) or Color3.fromRGB(80,60,10)
    s_fov.Text = Library.ShowFOV and "ON" or "OFF"
    b_fov.BackgroundColor3 = Library.ShowFOV and Color3.fromRGB(34,130,58) or Color3.fromRGB(20,55,28)
    s5.Text = Library.LookDirection and "ON" or "OFF"
    b5.BackgroundColor3 = Library.LookDirection and Color3.fromRGB(122,58,185) or Color3.fromRGB(50,24,75)
    s_pa.Text = Library.ProximityAlert and "ON" or "OFF"
    b_pa.BackgroundColor3 = Library.ProximityAlert and Color3.fromRGB(185,110,16) or Color3.fromRGB(75,44,8)
    s_popup.Text = Library.ShowProximityPopup and "ON" or "OFF"
    b_popup.BackgroundColor3 = Library.ShowProximityPopup and Color3.fromRGB(122,58,185) or Color3.fromRGB(50,24,75)
    
    setTrans(Library.ESPTransparency)
    setMaxDist(Library.MaxESPDistance)
    setFovVal(Library.FOVSize)
    setFovAimVal(Library.FOVSizeAim)
    setProxR(Library.ProximityThreshold)
    setTargR(Library.TargetAlertDistance)
    setSA(Library.SilentAimMaxDistance)
    keyLbl.Text = "Hide Key: " .. Library.HideKey.Name
end

b1.MouseButton1Click:Connect(function() Library.Enabled = not Library.Enabled; updateGUIElements(); SaveSettings() end)
b_sa.MouseButton1Click:Connect(function() Library.SilentAim = not Library.SilentAim; updateGUIElements(); SaveSettings() end)
b_hs.MouseButton1Click:Connect(function() Library.Hitscan = not Library.Hitscan; updateGUIElements(); SaveSettings() end)
b_nr.MouseButton1Click:Connect(function() Library.NoRecoil = not Library.NoRecoil; updateGUIElements(); SaveSettings() end)
b_ns.MouseButton1Click:Connect(function() Library.NoSpread = not Library.NoSpread; updateGUIElements(); SaveSettings() end)
b_tp.MouseButton1Click:Connect(function() Library.TargetPlayers = not Library.TargetPlayers; updateGUIElements(); SaveSettings() end)
b_tz.MouseButton1Click:Connect(function() Library.TargetZombies = not Library.TargetZombies; updateGUIElements(); SaveSettings() end)
b2.MouseButton1Click:Connect(function() Library.ShowNames = not Library.ShowNames; updateGUIElements(); SaveSettings() end)
b3.MouseButton1Click:Connect(function() Library.ShowDistance = not Library.ShowDistance; updateGUIElements(); SaveSettings() end)
b_excep_esp.MouseButton1Click:Connect(function() Library.ShowExceptionsESP = not Library.ShowExceptionsESP; updateGUIElements(); SaveSettings() end)
b_fov.MouseButton1Click:Connect(function() Library.ShowFOV = not Library.ShowFOV; updateGUIElements(); SaveSettings() end)
b5.MouseButton1Click:Connect(function() Library.LookDirection = not Library.LookDirection; updateGUIElements(); SaveSettings() end)
b_pa.MouseButton1Click:Connect(function() Library.ProximityAlert = not Library.ProximityAlert; updateGUIElements(); SaveSettings() end)
b_popup.MouseButton1Click:Connect(function() Library.ShowProximityPopup = not Library.ShowProximityPopup; updateGUIElements(); SaveSettings() end)

SetPage(1)

trackConn(UserInputService.InputBegan:Connect(function(input, processed)
    if IsBindingKey then
        IsBindingKey = false
        Library.HideKey = input.KeyCode
        updateGUIElements()
        SaveSettings()
        return
    end
    
    if processed then return end
    if input.KeyCode == Library.HideKey then
        Library.MenuVisible = not Library.MenuVisible
        MainFrame.Visible = Library.MenuVisible
        PresetFrame.Visible = Library.MenuVisible
    end
end))

end)

if not ok_main then
    warn("[AR2 Ultimate] Error: " .. tostring(err_main))
end