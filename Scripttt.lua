-- KANHA DOORS FARM v12
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local LP = Players.LocalPlayer
local RepStore = game:GetService("ReplicatedStorage")

local knobsActive, deathActive = false, false
local knobsTarget = 90
local knobsRevive = true
local deathRevive = true
local fastMode = true
local connections = {}
local threads = {}
local killCount, roomCount = 0, 0
local doorsOpened = 0

local getCurrentRoom

local function track(n, c) if connections[n] then pcall(function() connections[n]:Disconnect() end) end connections[n] = c end
local function trackThread(n, t) if threads[n] then pcall(function() task.cancel(threads[n]) end) end threads[n] = t end
local function cancelThread(n) if threads[n] then pcall(function() task.cancel(threads[n]) end) threads[n] = nil end end
local function notify(t, c, d) pcall(function() Rayfield:Notify({Title=t, Content=c, Duration=d or 3, Image=4483362458}) end) end

-- ============ HUD ============
local hud = Instance.new("ScreenGui", game.CoreGui)
hud.Name = "KanhaDoorsHUD"
hud.ResetOnSpawn = false
local hudFrame = Instance.new("Frame", hud)
hudFrame.Size = UDim2.new(0, 220, 0, 150)
hudFrame.Position = UDim2.new(0, 20, 0, 20)
hudFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
hudFrame.BackgroundTransparency = 0.15
hudFrame.BorderSizePixel = 0
hudFrame.Visible = false

local hudTitle = Instance.new("TextLabel", hudFrame)
hudTitle.Size = UDim2.new(1, 0, 0, 25)
hudTitle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
hudTitle.BorderSizePixel = 0
hudTitle.Text = "KANHA FARM v12"
hudTitle.TextColor3 = Color3.fromRGB(255, 200, 100)
hudTitle.TextScaled = true
hudTitle.Font = Enum.Font.GothamBold

local labels = {}
local function mkLabel(y, text, color)
    local lbl = Instance.new("TextLabel", hudFrame)
    lbl.Size = UDim2.new(1, -10, 0, 20)
    lbl.Position = UDim2.new(0, 5, 0, y)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = color or Color3.new(1, 1, 1)
    lbl.TextScaled = true
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    return lbl
end
labels.mode = mkLabel(30, "Mod: --", Color3.fromRGB(200, 200, 255))
labels.room = mkLabel(52, "Oda: 0", Color3.new(1, 1, 1))
labels.kills = mkLabel(74, "Ölüm: 0", Color3.fromRGB(255, 100, 100))
labels.status = mkLabel(96, "Durum: Bekliyor", Color3.fromRGB(100, 255, 100))
labels.cycle = mkLabel(118, "Döngü: --", Color3.fromRGB(255, 255, 100))

local lastRoomUpdate = 0
track("hud_update", RS.Heartbeat:Connect(function()
    if not hudFrame.Visible then return end
    local now = tick()
    if now - lastRoomUpdate > 0.5 then
        if getCurrentRoom then
            roomCount = getCurrentRoom()
        end
        lastRoomUpdate = now
    end
    if deathActive then
        labels.room.Text = "Oda: " .. roomCount
    else
        labels.room.Text = "Oda: " .. roomCount .. " / " .. knobsTarget
    end
    labels.kills.Text = "Ölüm: " .. killCount
end))

-- ============ GRAFİK ============
local function applyGraphic(mode)
    if mode == "Default" then
        pcall(function() game.Lighting.GlobalShadows = true game.Lighting.FogEnd = 1000 end)
    elseif mode == "Low" then
        pcall(function() game.Lighting.GlobalShadows = false game.Lighting.FogEnd = 500 end)
        for _, v in ipairs(game:GetDescendants()) do
            if v:IsA("ParticleEmitter") then pcall(function() v.Enabled = false end) end
        end
    elseif mode == "Extra Low" then
        pcall(function() game.Lighting.GlobalShadows = false game.Lighting.FogEnd = 200 game.Lighting.Brightness = 0.5 end)
        for _, v in ipairs(game:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Smoke") or v:IsA("Fire") then pcall(function() v.Enabled = false end) end
        end
    elseif mode == "Ultra" then
        for _, v in ipairs(game:GetDescendants()) do
            if v:IsA("Texture") or v:IsA("Decal") then pcall(function() v.Transparency = 1 end) end
            if v:IsA("ParticleEmitter") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then pcall(function() v.Enabled = false end) end
            if v:IsA("BasePart") and v.Material ~= Enum.Material.SmoothPlastic then pcall(function() v.Material = Enum.Material.SmoothPlastic end) end
        end
        pcall(function()
            game.Lighting.GlobalShadows = false
            game.Lighting.FogEnd = 100000
            game.Lighting.EnvironmentDiffuseScale = 0
            game.Lighting.EnvironmentSpecularScale = 0
        end)
    end
    notify("Grafik", mode, 2)
end

-- ============ MOD ALGILAMA ============
local function detectMode()
    local mines, hotel = 0, 0
    for _, obj in ipairs(workspace:GetDescendants()) do
        local n = obj.Name:lower()
        if n:find("crate") or n:find("mine") or n:find("cart") or n:find("crusher") then mines = mines + 1
        elseif n:find("door") or n:find("elevator") or n:find("key") then hotel = hotel + 1 end
    end
    return mines > hotel and "Mines" or "Hotel"
end

getCurrentRoom = function()
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, v in ipairs(pg:GetDescendants()) do
            if v:IsA("TextLabel") and v.Visible then
                local n = v.Name:lower()
                if n:find("room") or n:find("door") or n:find("floor") then
                    local num = tonumber(v.Text:match("%d+"))
                    if num and num > 0 and num < 500 then return num end
                end
            end
        end
    end
    for _, v in ipairs(workspace:GetDescendants()) do
        local n = v.Name:lower()
        if (v:IsA("IntValue") or v:IsA("NumberValue")) and
           (n == "roomnumber" or n == "currentroom" or n == "doornumber" or n == "roomcount" or n == "doornum") then
            if v.Value > 0 and v.Value < 500 then return v.Value end
        end
    end
    return doorsOpened
end

-- ============ PROMPT / TP ============
local function firePrompt(p)
    if not p then return end
    pcall(function()
        if fireproximityprompt then fireproximityprompt(p)
        else p:InputHoldBegin() task.wait(0.05) p:InputHoldEnd() end
    end)
end

local function getNearestPrompt()
    local char = LP.Character if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart") if not hrp then return nil end
    local nearest, d = nil, 999
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") and v.Enabled then
            local par = v.Parent
            if par then
                local part = par:IsA("BasePart") and par or (par:IsA("Model") and par.PrimaryPart)
                if part then
                    local dist = (part.Position - hrp.Position).Magnitude
                    if dist < d then nearest, d = v, dist end
                end
            end
        end
    end
    return nearest
end

local function isDoorPrompt(p)
    if not p then return false end
    local obj = p.Parent
    local depth = 0
    while obj and depth < 4 do
        if obj.Name:lower():find("door") then return true end
        obj = obj.Parent
        depth = depth + 1
    end
    return false
end

local function tpToNearestKey()
    local char = LP.Character if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart") if not hrp then return false end
    local best, bestDist = nil, math.huge
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") and v.Name:lower():find("key") then
            local d = (v.Position - hrp.Position).Magnitude
            if d < bestDist then best, bestDist = v, d end
        end
    end
    if best then hrp.CFrame = best.CFrame + Vector3.new(0, 3, 0) return true end
    return false
end

local function findFurthestDoor()
    local char = LP.Character if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart") if not hrp then return nil end
    local furthest, dist = nil, 0
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") and v.Name:lower():find("door") then
            local d = (v.Position - hrp.Position).Magnitude
            if d > dist then furthest, dist = v, d end
        end
    end
    return furthest
end

local function tpToFurthestDoor()
    local door = findFurthestDoor()
    if not door then return false end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    hrp.CFrame = door.CFrame * CFrame.new(0, 3, -3)
    return true
end

-- ============ ÖLÜM / REVIVE ============
local function killSelf()
    local char = LP.Character if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then hum.Health = 0 killCount = killCount + 1 return true end
    return false
end

local function tryRevive(enabled)
    if not enabled then return false end
    local success = false
    pcall(function()
        local bricks = RepStore:FindFirstChild("Bricks")
        if bricks then
            local rev = bricks:FindFirstChild("Revive")
            if rev and rev:IsA("RemoteEvent") then rev:FireServer() success = true end
        end
    end)
    if success then return true end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, v in ipairs(pg:GetDescendants()) do
            if v:IsA("TextButton") and v.Visible then
                local t = (v.Text or ""):lower()
                if t:find("revive") then pcall(function() v:Activate() end) return true end
            end
        end
    end
    return false
end

local function tryPlayAgain()
    local found = false
    pcall(function()
        local bricks = RepStore:FindFirstChild("Bricks")
        if bricks then
            for _, name in ipairs({"PlayAgain", "Restart", "Replay", "Start", "Continue", "Play"}) do
                local ev = bricks:FindFirstChild(name)
                if ev and ev:IsA("RemoteEvent") then ev:FireServer() found = true return end
            end
        end
        for _, v in ipairs(RepStore:GetDescendants()) do
            if v:IsA("RemoteEvent") then
                local n = v.Name:lower()
                if n:find("playagain") or n:find("restart") or n:find("replay") then
                    v:FireServer() found = true return
                end
            end
        end
    end)
    if found then return true end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, v in ipairs(pg:GetDescendants()) do
            if v:IsA("TextButton") and v.Visible then
                local t = (v.Text or ""):lower()
                if t:find("play again") or t:find("tekrar") or t:find("retry") or t:find("restart") then
                    pcall(function() v:Activate() end) return true
                end
            end
        end
    end
    return false
end

local function skipAnimation()
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, v in ipairs(pg:GetDescendants()) do
            if v:IsA("TextButton") and v.Visible then
                local t = (v.Text or ""):lower()
                if t:find("ready") or t:find("skip") or t:find("continue") or t:find("start") then
                    pcall(function() v:Activate() end) return true
                end
            end
        end
    end
    return false
end

-- ============ KNOBS FARM ============
local function startKnobsFarm()
    if knobsActive then return end
    if deathActive then notify("Knobs", "Death Farm açık", 3) return end
    knobsActive = true
    killCount = 0
    doorsOpened = 0
    roomCount = 0
    hudFrame.Visible = true
    labels.cycle.Text = "Döngü: İlerle"

    local mode = detectMode()
    notify("Knobs", "Mod: " .. mode .. " | Hedef: " .. knobsTarget, 3)
    labels.mode.Text = "Mod: " .. mode
    labels.status.Text = "Durum: Başladı"

    trackThread("knobs_loop", task.spawn(function()
        local reached = false
        local lastRoomCheck = 0
        local lastTpCheck = 0 -- FIX: TP ve Prompt Throttle
        
        while knobsActive do
            local char = LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not char or not hum or hum.Health <= 0 then
                if not knobsRevive then
                    notify("Knobs", "Revive kapalı, farm durdu", 4)
                    knobsActive = false
                    break
                end
                task.wait(0.3)
                tryRevive(true)
                continue
            end

            local now2 = tick()
            if now2 - lastRoomCheck > 0.5 then
                roomCount = getCurrentRoom()
                lastRoomCheck = now2
            end

            if not reached and roomCount >= knobsTarget then
                reached = true
                labels.status.Text = "Durum: Ölüm döngüsü"
                labels.cycle.Text = "Döngü: Öl/Revive"
                notify("Knobs", "Hedef "..roomCount, 3)
            end

            if not reached then
                -- FIX: 0.2 saniyede bir TP ve Prompt kontrolü
                local nowTp = tick()
                if nowTp - lastTpCheck > 0.2 then
                    if fastMode then tpToFurthestDoor() else tpToNearestKey() end
                    local p = getNearestPrompt()
                    if p then
                        firePrompt(p)
                        if isDoorPrompt(p) then doorsOpened = doorsOpened + 1 end
                    end
                    lastTpCheck = nowTp
                end
                task.wait(0.05)
            else
                if not knobsRevive then
                    labels.status.Text = "Durum: Revive KAPALI"
                    task.wait(0.5)
                    continue
                end
                killSelf()
                labels.status.Text = "Durum: Öldü"
                task.wait(0.4)
                local revived = tryRevive(true)
                labels.status.Text = revived and "Durum: Revive OK" or "Durum: Revive FAIL"
                task.wait(0.6)
            end
        end
    end))
end

local function stopKnobsFarm()
    knobsActive = false
    cancelThread("knobs_loop")
    if not deathActive then hudFrame.Visible = false end
    notify("Knobs", "Durduruldu — "..killCount.." ölüm", 3)
end

-- ============ DEATH FARM ============
local function startDeathFarm()
    if deathActive then return end
    if knobsActive then notify("Death", "Knobs Farm açık", 3) return end
    deathActive = true
    killCount = 0
    hudFrame.Visible = true
    labels.mode.Text = "Mod: Death Farm"
    labels.status.Text = "Durum: Başladı"
    labels.cycle.Text = "Döngü: Öl→Rev→Öl→PA"
    notify("Death", "Başladı", 3)

    trackThread("death_loop", task.spawn(function()
        local lastRoomCheck2 = 0
        while deathActive do
            local char = LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not char or not hum or hum.Health <= 0 then
                if not deathRevive then
                    notify("Death", "Revive kapalı, farm durdu", 4)
                    deathActive = false
                    break
                end
                task.wait(0.3)
                tryRevive(true)
                continue
            end

            local now3 = tick()
            if now3 - lastRoomCheck2 > 0.5 then
                roomCount = getCurrentRoom()
                lastRoomCheck2 = now3
            end

            labels.status.Text = "Durum: Setup"
            skipAnimation()
            task.wait(0.05)
            tpToNearestKey()
            task.wait(0.05)
            local p = getNearestPrompt()
            if p then firePrompt(p) end
            task.wait(0.15)

            labels.status.Text = "Durum: Ölüm 1"
            if not killSelf() then task.wait(0.3) continue end
            task.wait(0.4)

            if deathRevive then
                labels.status.Text = "Durum: Revive"
                tryRevive(true)
                task.wait(0.5)
            else
                labels.status.Text = "Durum: Revive KAPALI"
                task.wait(0.5)
                continue
            end

            labels.status.Text = "Durum: Ölüm 2"
            if not killSelf() then task.wait(0.3) continue end
            task.wait(0.4)

            labels.status.Text = "Durum: Play Again"
            local ok = tryPlayAgain()
            labels.status.Text = ok and "Durum: PA OK" or "Durum: PA FAIL"
            task.wait(ok and 2 or 0.5)
        end
    end))
end

local function stopDeathFarm()
    deathActive = false
    cancelThread("death_loop")
    if not knobsActive then hudFrame.Visible = false end
    notify("Death", "Durduruldu — "..killCount.." ölüm", 3)
end

-- ============ UI ============
local Window = Rayfield:CreateWindow({
    Name = "Kanha Doors Farm v12",
    LoadingTitle = "Kanha Doors Farm",
    LoadingSubtitle = "v12",
    ConfigurationSaving = {Enabled = false},
    KeySystem = false
})

local knobsTab = Window:CreateTab("Knobs Farm", 4483362458)
local deathTab = Window:CreateTab("Death Farm", 4483362458)
local graphTab = Window:CreateTab("Grafik", 4483362458)
local sysTab = Window:CreateTab("Sistem", 4483362458)

knobsTab:CreateSection("Knobs Farm")
knobsTab:CreateLabel("Hotel 80-100 | Mines 180-200")
knobsTab:CreateLabel("Hedefe gel → Öl/Revive döngü")
knobsTab:CreateLabel("Play Again YOK")
knobsTab:CreateSlider({Name="Hedef Oda", Range={50, 250}, Increment=5, CurrentValue=90, Callback=function(v) knobsTarget = v end})
knobsTab:CreateToggle({Name="Fast Mode", CurrentValue=true, Callback=function(s) fastMode = s end})
knobsTab:CreateToggle({Name="Knobs Auto Revive", CurrentValue=true, Callback=function(s) knobsRevive = s end})
knobsTab:CreateButton({Name="Başlat", Callback=startKnobsFarm})
knobsTab:CreateButton({Name="Durdur", Callback=stopKnobsFarm})

deathTab:CreateSection("Death Farm")
deathTab:CreateLabel("Animasyon atla → key TP → kapı aç")
deathTab:CreateLabel("Öl → Revive → Öl → Play Again")
deathTab:CreateToggle({Name="Death Auto Revive", CurrentValue=true, Callback=function(s) deathRevive = s end})
deathTab:CreateButton({Name="Başlat", Callback=startDeathFarm})
deathTab:CreateButton({Name="Durdur", Callback=stopDeathFarm})
deathTab:CreateSection("Death Grafik")
deathTab:CreateButton({Name="Default", Callback=function() applyGraphic("Default") end})
deathTab:CreateButton({Name="Low", Callback=function() applyGraphic("Low") end})
deathTab:CreateButton({Name="Extra Low", Callback=function() applyGraphic("Extra Low") end})
deathTab:CreateButton({Name="Ultra", Callback=function() applyGraphic("Ultra") end})

graphTab:CreateSection("Genel Grafik")
graphTab:CreateButton({Name="Default", Callback=function() applyGraphic("Default") end})
graphTab:CreateButton({Name="Low", Callback=function() applyGraphic("Low") end})
graphTab:CreateButton({Name="Extra Low", Callback=function() applyGraphic("Extra Low") end})
graphTab:CreateButton({Name="Ultra", Callback=function() applyGraphic("Ultra") end})

sysTab:CreateButton({Name="Rejoin", Callback=function() pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end) end})
sysTab:CreateButton({Name="Unload", Callback=function() stopKnobsFarm() stopDeathFarm() pcall(function() Rayfield:Destroy() end) pcall(function() hud:Destroy() end) end})

notify("Kanha Doors Farm v12", "TP ve Prompt Traversal Throttle eklendi", 4)
