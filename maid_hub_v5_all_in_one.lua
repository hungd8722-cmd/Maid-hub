-- ============================================================================
-- 🌸 MAID HUB V5.8 (ALL-IN-ONE) - HOP PRO V6 + BUGFIXES + AUTO SAVE + V4 TRIAL 🌸
-- Cập nhật & Kiểm thử tự động theo yêu cầu:
-- [1] Hệ thống Bay Mượt Thuần Túy (Pure Linear Flight):
--     - BỎ hoàn toàn dịch chuyển tức thời (bỏ Portal, bỏ nhảy Y, bỏ giật 24 studs).
--     - Nhân vật bay đều từng bước mượt mà theo từng khung hình Heartbeat (Speed * dt)
--       thẳng từ vị trí hiện tại tới mục tiêu, không giật lên xuống, không giật lùi.
-- [2] Chỉnh Tốc Độ Bay theo từng +1 / -1 (kèm nút -10 / +10 & ô nhập số trực tiếp).
-- [3] Vuốt Lên / Vuốt Xuống mượt mà (Hỗ trợ vuốt cảm ứng trực tiếp trên danh sách
--     nút bấm + Tự động tính CanvasSize + Nút cuộn nhanh ▲ / ▼ trên thanh tiêu đề).
-- [4] Auto Lưu Config (Tự động lưu & khôi phục toàn bộ trạng thái bật/tắt, vũ khí,
--     nguyên liệu và tốc độ bay vào file JSON riêng của từng tài khoản).
-- [5] Sửa triệt để Hop Server (3 Tầng: __ServerBrowser + Public API lọc phòng 3-10
--     người tránh phòng 1 người bị khóa 773 + Fallback TeleportService:Teleport).
-- ============================================================================

local env = (getgenv and getgenv()) or _G
if env.__MaidHubCleanup then
    pcall(env.__MaidHubCleanup)
elseif env.__StarHubV4Cleanup then
    pcall(env.__StarHubV4Cleanup)
end

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local unpackFn = table.unpack or unpack

-- ============================================================================
-- 1. DỊCH VỤ & CẤU HÌNH TRUNG TÂM (KÈM AUTO SAVE / LOAD CONFIG)
-- ============================================================================
local function safeGetService(serviceName)
    local ok, svc = pcall(function()
        return game:GetService(serviceName)
    end)
    return ok and svc or nil
end

local Players = safeGetService("Players")
local ReplicatedStorage = safeGetService("ReplicatedStorage")
local RunService = safeGetService("RunService")
local TweenService = safeGetService("TweenService")
local TeleportService = safeGetService("TeleportService")
local HttpService = safeGetService("HttpService")
local VirtualUser = safeGetService("VirtualUser")
local UserInputService = safeGetService("UserInputService")
local CoreGui = safeGetService("CoreGui")
local GuiService = safeGetService("GuiService")
local Lighting = safeGetService("Lighting")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CommF_ = Remotes:WaitForChild("CommF_")

local PlaceId = game.PlaceId
local CurrentJobId = game.JobId
local CurrentSea = 1
if PlaceId == 4442272183 or PlaceId == 79091703265657 then
    CurrentSea = 2
elseif PlaceId == 7449423635 or PlaceId == 100117331123089 then
    CurrentSea = 3
end

local PlayerSafeName = tostring(LocalPlayer.Name or "Player"):gsub("[^%w_]", "")
local ConfigFileName = "MaidHub_V5_Config_" .. PlayerSafeName .. ".json"
local LegacyConfigFileName = "StarHub_V4_Config_" .. PlayerSafeName .. ".json"
local VisitedServersFile = "MaidHub_V5_VisitedServers.json"

local Config = {
    AutoSaveConfig = true,       -- Tự động lưu mọi cài đặt khi thay đổi
    AutoFarmLevel = false,
    AutoGodhuman = false,
    AutoMaterial = false,
    AutoFarmKata = false,        -- 1. Farm 500 quái Đảo Bánh & tự đánh Kata (Cake Prince / Dough King) + Cake Queen
    AutoSummonKata = false,      -- 2. Tự động triệu hồi Kata (mở cổng CakePrinceSpawner khi đủ 500 quái)
    AutoTrainRaceV4 = false,     -- Tự động Train Tộc V4 tại Đảo Cacao (Đủ nộ bật V4 bay lên cao -> Hết nộ bay xuống đánh tiếp)
    AutoFlyBuyGear = false,      -- Tự động vào Temple of Time, mua nâng cấp Ancient One & bay tới Đồng Hồ Cổ Đại (Ancient Clock) lắp Gear
    AutoTrialRaceV4 = false,     -- Tự động hoàn thành Ải Trial Tộc V4 cho đủ 6 Tộc (Mink, Angel/Skypiea, Cyborg, Human, Ghoul, Shark/Fishman)
    AutoHopNearFullMoon = false, -- Tự động tiếp tục đổi Server cho đến khi vào đúng pha trăng mục tiêu
    MoonTargetMode = "Moon4SetAndSun5", -- "Moon4SetAndSun5" (Trăng 4 đang lặn 00:00-05:00 + Mặt trời Trăng 5 lên 05:15-17:59), "Moon4SetSun5AndFM" (+ Đầu đêm FM), "FullMoonOnly"
    AutoSelectTeam = false,      -- Tự động chọn phe (Hải Tặc / Hải Quân) khi vào game hoặc đổi phe
    SelectedTeam = "Pirates",    -- "Pirates" (Hải Tặc) hoặc "Marines" (Hải Quân)
    ActiveMainMode = "None",
    SelectedMaterial = "Fish Tail",
    SelectWeapon = "Melee",      -- "Melee", "Sword", "Blox Fruit"
    FastAttack = true,
    FastAttackMode = "SuperFast", -- "SuperFast" (Siêu Nhanh X2), "HyperBurst" (Cực Nhanh X3), "SafeHuman" (An Toàn)
    BringMob = true,
    AutoBuso = true,
    AutoRaceV3 = false,          -- Tự động bật kỹ năng Tộc V3 (CommE: ActivateAbility)
    AutoRaceV4 = false,          -- Tự động thức tỉnh Tộc V4 khi đầy thanh nộ (Awakening)
    AutoRandomBones = true,      -- Tự động Random Xương (Death King) khi cày Bones / lấy Dragon Talon
    AutoRandomFruit = false,     -- Tự động Random Trái Ác Quỷ (Blox Fruit Gacha) khi hết cooldown
    AutoCollectFruit = false,    -- Tự động bay tới nhặt Trái Ác Quỷ rơi trên bản đồ
    AutoStoreFruit = false,      -- Tự động cất Trái Ác Quỷ trong Balo vào Kho
    NoStun = true,
    AutoHopWhenEmpty = false,
    HopServerMode = "Smart",     -- "Smart", "LowPlayers", "LowPing", "Normal", "Fastest"
    WaitOutCombatBeforeHop = true, -- Chờ thoát trạng thái InCombat trên cao trước khi Hop
    EmptyMobTimeout = 25,
    TweenSpeed = 250,            -- Chỉnh từng +1 / -1 (từ 50 đến 400 studs/s)
    MinTweenSpeed = 50,
    MaxTweenSpeed = 400,
    FarmDistance = 14,
    BringRadius = 340,
    FastAttackDelay = 0.035,
    MasteryCache = {},           -- Lưu vĩnh viễn các võ đã đủ 400 Mastery để không mua lại khi chuyển Sea
    ToggleKey = Enum.KeyCode.RightControl
}

local SavedConfigKeys = {
    "AutoSaveConfig",
    "AutoFarmLevel",
    "AutoGodhuman",
    "AutoMaterial",
    "AutoFarmKata",
    "AutoSummonKata",
    "AutoTrainRaceV4",
    "AutoFlyBuyGear",
    "AutoTrialRaceV4",
    "AutoHopNearFullMoon",
    "MoonTargetMode",
    "AutoSelectTeam",
    "SelectedTeam",
    "ActiveMainMode",
    "SelectedMaterial",
    "SelectWeapon",
    "FastAttack",
    "FastAttackMode",
    "BringMob",
    "AutoBuso",
    "AutoRaceV3",
    "AutoRaceV4",
    "AutoRandomBones",
    "AutoRandomFruit",
    "AutoCollectFruit",
    "AutoStoreFruit",
    "NoStun",
    "AutoHopWhenEmpty",
    "HopServerMode",
    "WaitOutCombatBeforeHop",
    "TweenSpeed",
    "MasteryCache"
}

local function saveConfig()
    if not Config.AutoSaveConfig then return false end
    if not writefile then return false end
    local ok = pcall(function()
        local dataToSave = {}
        for _, key in ipairs(SavedConfigKeys) do
            dataToSave[key] = Config[key]
        end
        local encoded = HttpService:JSONEncode(dataToSave)
        writefile(ConfigFileName, encoded)
        writefile(LegacyConfigFileName, encoded)
    end)
    return ok
end

local function loadConfig()
    if not readfile or not isfile then return false end
    local targetFile = ConfigFileName
    local ok, exists = pcall(isfile, targetFile)
    if not ok or not exists then
        local okLegacy, existsLegacy = pcall(isfile, LegacyConfigFileName)
        if okLegacy and existsLegacy then
            targetFile = LegacyConfigFileName
        else
            return false
        end
    end

    local rOk, content = pcall(readfile, targetFile)
    if not rOk or type(content) ~= "string" or #content == 0 then return false end

    local dOk, decoded = pcall(HttpService.JSONDecode, HttpService, content)
    if not dOk or type(decoded) ~= "table" then return false end

    for _, key in ipairs(SavedConfigKeys) do
        if decoded[key] ~= nil and type(decoded[key]) == type(Config[key]) then
            Config[key] = decoded[key]
        end
    end
    Config.TweenSpeed = math.floor(math.max(Config.MinTweenSpeed, math.min(Config.MaxTweenSpeed, tonumber(Config.TweenSpeed) or 250)))
    return true
end

-- Tự động nạp lại Config đã lưu ngay khi khởi động script
loadConfig()
Config.AutoHopWhenEmpty = false

local State = {
    Running = true,
    IsHopping = false,
    HopSessionId = 0,
    HopStartedClock = nil,
    HopLastProgressClock = nil,
    LastTeleportFailedClock = 0,
    LastTeleportFailReason = "",
    MoveTargetPos = nil,         -- Tọa độ Vector3 đích để nhân vật bay đều tới (không dịch chuyển tức thời)
    LastCharacter = LocalPlayer.Character,
    NeedsMirrorPortalEntry = false,
    IsHoveringV4Sky = false,
    LastBossDamageClock = os.clock(),
    LastBossHealth = nil,
    LockedMob = nil,
    PosMon = nil,
    PosMonGroupKey = nil,
    CurrentMonFilter = nil,
    LastAcceptedQuestName = nil,
    LastAcceptedQuestId = nil,
    SpawnPointIndex = 1,
    LastSpawnSwitch = -999,
    ScriptStartClock = os.clock(),
    GhostMobBlacklist = {},
    LastMobSeenClock = os.clock(),
    HasGodhuman = false,
    MasteryCache = type(Config.MasteryCache) == "table" and Config.MasteryCache or {},
    ActiveMainMode = (Config.ActiveMainMode ~= "None" and Config.ActiveMainMode) or nil,
    InventoryCounts = {
        ["Fish Tail"] = 0,
        ["Magma Ore"] = 0,
        ["Mystic Droplet"] = 0,
        ["Dragon Scale"] = 0,
        ["Bones"] = 0,
        ["Ectoplasm"] = 0,
        ["Conjured Cocoa"] = 0,
        ["Demonic Wisp"] = 0,
        ["Mini Tusk"] = 0,
        ["Vampire Fang"] = 0,
        ["Radioactive Material"] = 0,
        ["Gunpowder"] = 0,
        ["Scrap Metal"] = 0,
        ["Leather"] = 0,
        ["Angel Wings"] = 0,
        ["Nightmare Catcher"] = 0,
        ["Mirror Fractal"] = 0,
        ["Meteorite"] = 0,
        ["Yeti Fur"] = 0,
        ["Dark Fragment"] = 0,
        ["Fire Essence"] = 0,
        ["Library Key"] = 0,
        ["Water Key"] = 0
    },
    VisitedServers = {},
    Connections = {}
}

local updateStatusUI
local updateDashboardUI
local CachedCombatCtrlTable = nil
local getObjectCFrame

local function toFlatCFrame(cfOrVec, extraY)
    if not cfOrVec then return CFrame.new(0, extraY or 0, 0) end
    local t = (typeof and typeof(cfOrVec)) or type(cfOrVec)
    local p = (t == "CFrame" or (t == "table" and cfOrVec.Position)) and cfOrVec.Position or cfOrVec
    return CFrame.new(p.X, p.Y + (extraY or 0), p.Z)
end

-- ============================================================================
-- 2. HỆ THỐNG HOP SERVER ĐA TẦNG (ĐẢM BẢO HOẠT ĐỘNG 100% TRÊN MỌI SEA)
-- ============================================================================
local function loadVisitedServers()
    State.VisitedServers[CurrentJobId] = os.time()
    if readfile and isfile then
        local ok, exists = pcall(isfile, VisitedServersFile)
        if ok and exists then
            local rOk, content = pcall(readfile, VisitedServersFile)
            if rOk and type(content) == "string" and #content > 0 then
                local dOk, decoded = pcall(HttpService.JSONDecode, HttpService, content)
                if dOk and type(decoded) == "table" then
                    local now = os.time()
                    for jid, ts in pairs(decoded) do
                        if type(ts) == "number" and (now - ts) < 600 then
                            State.VisitedServers[jid] = ts
                        end
                    end
                end
            end
        end
    end
end

local function saveVisitedServers()
    State.VisitedServers[CurrentJobId] = os.time()
    if writefile then
        pcall(function()
            writefile(VisitedServersFile, HttpService:JSONEncode(State.VisitedServers))
        end)
    end
end

loadVisitedServers()
saveVisitedServers()

local function hookSingleErrorPrompt(v)
    pcall(function()
        if v and v.Name == "ErrorPrompt" then
            v.Visible = false
            if v.GetPropertyChangedSignal then
                table.insert(State.Connections, v:GetPropertyChangedSignal("Visible"):Connect(function()
                    if v.Visible then
                        v.Visible = false
                    end
                end))
            end
        end
    end)
end

local function dismissTeleportErrorPrompts()
    pcall(function()
        if GuiService and GuiService.ClearError then
            GuiService:ClearError()
        end
        local promptGui = CoreGui:FindFirstChild("RobloxPromptGui")
        local overlay = promptGui and promptGui:FindFirstChild("promptOverlay")
        if overlay then
            for _, v in ipairs(overlay:GetChildren()) do
                hookSingleErrorPrompt(v)
            end
        end
    end)
end

pcall(function()
    local promptGui = CoreGui:FindFirstChild("RobloxPromptGui")
    local overlay = promptGui and promptGui:FindFirstChild("promptOverlay")
    if overlay then
        for _, v in ipairs(overlay:GetChildren()) do
            hookSingleErrorPrompt(v)
        end
        table.insert(State.Connections, overlay.ChildAdded:Connect(function(child)
            hookSingleErrorPrompt(child)
            task.wait(0.05)
            dismissTeleportErrorPrompts()
        end))
    end
end)

-- Khởi tạo ngầm giao diện ServerBrowser gốc của Blox Fruits (đặt vùng Singapore và đẩy ra ngoài màn hình)
-- Giúp kích hoạt kịch bản nội bộ để ReplicatedStorage.__ServerBrowser luôn trả danh sách server chuẩn
local function initBloxFruitsServerBrowser()
    pcall(function()
        local pGui = LocalPlayer:FindFirstChild("PlayerGui")
        local sbGui = pGui and pGui:FindFirstChild("ServerBrowser")
        if sbGui then
            if not sbGui.Enabled then
                sbGui.Enabled = true
            end
            local frame = sbGui:FindFirstChild("Frame")
            if frame then
                frame.Position = UDim2.new(3, 0, 3, 0)
                local filters = frame:FindFirstChild("Filters")
                local searchRegion = filters and filters:FindFirstChild("SearchRegion")
                local textBox = searchRegion and searchRegion:FindFirstChild("TextBox")
                if textBox then
                    textBox.Text = "Singapore"
                end
            end
        end
    end)
end

local function httpGetUrl(url)
    local ok, res = pcall(game.HttpGet, game, url)
    if ok and type(res) == "string" and #res > 0 then
        return res
    end
    local reqFn = (syn and syn.request) or http_request or request or (fluxus and fluxus.request)
    if reqFn then
        local rOk, resp = pcall(reqFn, { Url = url, Method = "GET" })
        if rOk and type(resp) == "table" and type(resp.Body) == "string" then
            return resp.Body
        end
    end
    return nil
end

local function fetchFromPublicApi(sortOrder, minPlayers, maxPlayersCap)
    local list = {}
    local seen = {}
    local cursor = ""
    sortOrder = sortOrder or "Asc"
    minPlayers = minPlayers or 2

    for _ = 1, 4 do
        local url = string.format(
            "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100&excludeFullGames=true%s",
            PlaceId, sortOrder,
            cursor ~= "" and ("&cursor=" .. HttpService:UrlEncode(cursor)) or ""
        )
        local raw = httpGetUrl(url)
        if raw then
            local dOk, data = pcall(HttpService.JSONDecode, HttpService, raw)
            if dOk and type(data) == "table" and type(data.data) == "table" then
                for _, srv in ipairs(data.data) do
                    if type(srv) == "table" and type(srv.id) == "string" then
                        local count = tonumber(srv.playing) or 0
                        local maxP = tonumber(srv.maxPlayers) or 12
                        local upper = maxPlayersCap and math.min(maxPlayersCap, maxP - 1) or (maxP - 2)
                        if srv.id ~= CurrentJobId
                            and not seen[srv.id]
                            and not State.VisitedServers[srv.id]
                            and count >= minPlayers
                            and count <= upper
                        then
                            seen[srv.id] = true
                            table.insert(list, {
                                id = srv.id,
                                playing = count,
                                maxPlayers = maxP,
                                ping = tonumber(srv.ping) or 999,
                                fps = tonumber(srv.fps) or 60
                            })
                        end
                    end
                end
                if #list >= 25 then break end
                if data.nextPageCursor and data.nextPageCursor ~= "" then
                    cursor = data.nextPageCursor
                    task.wait(0.2)
                else
                    break
                end
            else
                break
            end
        else
            break
        end
    end

    return list
end

-- ============================================================================
-- HỆ THỐNG NHẬN DIỆN PHA MẶT TRĂNG (FULL MOON 5/5 & GẦN FULL MOON 4/5 - 75%)
-- ============================================================================
local updateMoonButtonText

local function getMoonPhaseInfo()
    local tex = ""
    local clockTime = nil
    pcall(function()
        if not Lighting then
            Lighting = safeGetService("Lighting")
        end
        if Lighting then
            if Lighting.ClockTime ~= nil then
                clockTime = tonumber(Lighting.ClockTime)
            end
            local sky = Lighting:FindFirstChildOfClass("Sky") or Lighting:FindFirstChild("Sky")
            if sky and sky.MoonTextureId then
                tex = tostring(sky.MoonTextureId)
            end
        end
    end)

    local isLoaded = (clockTime ~= nil and tex ~= "")
    clockTime = clockTime or 12.0

    local h = math.floor(clockTime) % 24
    local m = math.floor((clockTime - math.floor(clockTime)) * 60)
    local timeStr = string.format("%02d:%02d", h, m)

    -- Chu kỳ đêm Blox Fruits: 18:00 (mọc) -> 00:00 (đỉnh trời) -> 05:00 (lặn hết)
    -- Chu kỳ ngày Trăng 5 (trước đêm Full Moon): 05:15 -> 12:00 (mặt trời lên) -> 17:59 (chiều sắp Full Moon)
    local isNight = (clockTime >= 18.0 or clockTime < 5.0)
    local isRising = (clockTime >= 18.0 and clockTime < 24.0)
    local isDescending = (clockTime >= 0.0 and clockTime < 5.0)
    local descentPct = isDescending and math.floor(math.min(100, math.max(0, (clockTime / 5.0) * 100)) + 0.5) or 0
    local isSun5Rising = (clockTime >= 5.25 and clockTime < 12.5)
    local isSun5Afternoon = (clockTime >= 12.5 and clockTime < 18.0)
    local targetMode = Config.MoonTargetMode or "Moon4SetAndSun5"

    -- 1. Full Moon 5/5 (100%) - Asset ID: 9709149431
    if string.find(tex, "9709149431", 1, true) then
        if isSun5Rising then
            -- Mặt trời của ngày Trăng 5 đang lên (05:15 -> 12:30)
            local matchTarget = (targetMode == "Moon4SetAndSun5") or (targetMode == "Moon4SetSun5AndFM")
            return {
                Phase = 5, Percent = 100, Loaded = isLoaded, ClockTime = clockTime,
                IsFullMoon = false, IsNearFullMoon = true, IsTargetMoon = matchTarget,
                TimeStr = timeStr,
                Name = "☀️ Mặt Trời Trăng 5 Đang Lên (Sắp FM Tối Nay)",
                ShortName = "☀️ Trời T5 ↑ ✅"
            }
        elseif isSun5Afternoon then
            -- Buổi chiều của ngày Trăng 5 (12:30 -> 17:59, sát đêm Full Moon)
            local matchTarget = (targetMode == "Moon4SetAndSun5") or (targetMode == "Moon4SetSun5AndFM") or (targetMode == "FullMoonOnly")
            return {
                Phase = 5, Percent = 100, Loaded = isLoaded, ClockTime = clockTime,
                IsFullMoon = false, IsNearFullMoon = true, IsTargetMoon = matchTarget,
                TimeStr = timeStr,
                Name = "🌇 Chiều Trăng 5 (Sắp Lên Full Moon)",
                ShortName = "🌇 Chiều T5 ✅"
            }
        elseif isNight then
            local matchTarget = ((targetMode == "Moon4SetSun5AndFM") or (targetMode == "FullMoonOnly")) and (isRising or clockTime <= 2.0)
            return {
                Phase = 5, Percent = 100, Loaded = isLoaded, ClockTime = clockTime,
                IsFullMoon = true, IsNearFullMoon = true, IsTargetMoon = matchTarget,
                TimeStr = timeStr,
                Name = string.format("🌕 Đang Full Moon 5/5 (%s)", isDescending and ("Xuống " .. descentPct .. "%") or "Đang Lên"),
                ShortName = isDescending and ("🌕 FM ↓" .. descentPct .. "%") or "🌕 FM ↑"
            }
        else
            -- Khoảng giao thời 05:00 - 05:14 ngay lúc hết đêm (tránh dính Full Moon vừa kết thúc)
            return {
                Phase = 1, Percent = 10, Loaded = isLoaded, ClockTime = clockTime,
                IsFullMoon = false, IsNearFullMoon = false, IsTargetMoon = false,
                TimeStr = timeStr,
                Name = "🌖 Giao Thời Bình Minh (Chờ Ổn Định)",
                ShortName = "🌖 Bình Minh"
            }
        end
    -- 2. Trăng 4 / Waxing Gibbous (4/5 - 75%) - Asset ID: 9709149052
    elseif string.find(tex, "9709149052", 1, true) then
        if isDescending then
            -- Trăng 4 đang lặn (00:00 -> 04:59, sắp sang bình minh Trăng 5)
            local matchTarget = (targetMode == "Moon4SetAndSun5") or (targetMode == "Moon4SetSun5AndFM")
            return {
                Phase = 4, Percent = 75, Loaded = isLoaded, ClockTime = clockTime,
                IsFullMoon = false, IsNearFullMoon = true, IsTargetMoon = matchTarget,
                TimeStr = timeStr,
                Name = string.format("🌔 Trăng 4 Đang Lặn (%d%% - Sắp Mặt Trời T5)", descentPct),
                ShortName = string.format("🌔 T4 Lặn %d%% ✅", descentPct)
            }
        elseif isRising then
            return {
                Phase = 4, Percent = 75, Loaded = isLoaded, ClockTime = clockTime,
                IsFullMoon = false, IsNearFullMoon = false, IsTargetMoon = false,
                TimeStr = timeStr,
                Name = "🌔 Trăng 4 Đang Lên (Chưa Lặn)",
                ShortName = "🌔 T4 ↑"
            }
        else
            return {
                Phase = 4, Percent = 75, Loaded = isLoaded, ClockTime = clockTime,
                IsFullMoon = false, IsNearFullMoon = false, IsTargetMoon = false,
                TimeStr = timeStr,
                Name = "🌔 Trăng 4 Ban Ngày (Chưa Mọc)",
                ShortName = "🌔 T4 Ngày"
            }
        end
    -- 3. Trăng 3 / Bán Nguyệt (3/5 - 50%) - Asset ID: 9709143733 (LUÔN BỎ QUA)
    elseif string.find(tex, "9709143733", 1, true) then
        return {
            Phase = 3, Percent = 50, Loaded = isLoaded, ClockTime = clockTime,
            IsFullMoon = false, IsNearFullMoon = false, IsTargetMoon = false,
            TimeStr = timeStr,
            Name = "🌓 Trăng 3 (50% - Bỏ Qua)",
            ShortName = "🌓 Trăng 3"
        }
    -- 4. Trăng 2 / Trăng Non (2/5 - 25%) - Asset ID: 9709149680
    elseif string.find(tex, "9709149680", 1, true) then
        return {
            Phase = 2, Percent = 25, Loaded = isLoaded, ClockTime = clockTime,
            IsFullMoon = false, IsNearFullMoon = false, IsTargetMoon = false,
            TimeStr = timeStr,
            Name = "🌒 Trăng 2 (25%)",
            ShortName = "🌒 Trăng 2"
        }
    -- 5. Không Trăng / New Moon (0/5 - 0%) - Asset ID: 9709135895
    elseif string.find(tex, "9709135895", 1, true) then
        return {
            Phase = 0, Percent = 0, Loaded = isLoaded, ClockTime = clockTime,
            IsFullMoon = false, IsNearFullMoon = false, IsTargetMoon = false,
            TimeStr = timeStr,
            Name = "🌑 Không Trăng (0%)",
            ShortName = "🌑 0%"
        }
    -- 6. Trăng Tàn Sau Full Moon (9709150401, 9709150086, 9709139597)
    elseif string.find(tex, "9709150401", 1, true)
        or string.find(tex, "9709150086", 1, true)
        or string.find(tex, "9709139597", 1, true)
    then
        return {
            Phase = 1, Percent = 15, Loaded = isLoaded, ClockTime = clockTime,
            IsFullMoon = false, IsNearFullMoon = false, IsTargetMoon = false,
            TimeStr = timeStr,
            Name = "🌘 Trăng Tàn Sau FM (Bỏ Qua)",
            ShortName = "🌘 Trăng Tàn"
        }
    end

    return {
        Phase = 2, Percent = 25, Loaded = isLoaded, ClockTime = clockTime,
        IsFullMoon = false, IsNearFullMoon = false, IsTargetMoon = false,
        TimeStr = timeStr,
        Name = "🌓 Trăng Thường (Chưa Đạt)",
        ShortName = "🌓 Thường"
    }
end

-- ============================================================================
-- HỆ THỐNG HOP SERVER PRO V6 (CHỐNG RACE-CONDITION, CHỜ INCOMBAT, FAIL-FAST, 4 TẦNG)
-- ============================================================================
local HopSystem = {}

function HopSystem.resolveEffectiveMode(requestedMode)
    if Config.HopServerMode and Config.HopServerMode ~= "Smart" then
        return Config.HopServerMode
    end
    return requestedMode or "Normal"
end

function HopSystem.isInCombat()
    local inCombat = false
    pcall(function()
        local pGui = LocalPlayer:FindFirstChild("PlayerGui")
        local mainGui = pGui and pGui:FindFirstChild("Main")
        local combatLbl = mainGui and mainGui:FindFirstChild("InCombat")
        if combatLbl and combatLbl.Visible then
            local txt = tostring(combatLbl.Text or "")
            if txt == "" or string.find(string.lower(txt), "combat", 1, true) or string.find(txt, "%d") then
                inCombat = true
            end
        end
    end)
    return inCombat
end

function HopSystem.liftCharacterSafe()
    pcall(function()
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root then
            local highPos = Vector3.new(root.Position.X, math.max(root.Position.Y + 260, 380), root.Position.Z)
            State.MoveTargetPos = highPos
            root.CFrame = CFrame.new(highPos.X, highPos.Y, highPos.Z)
            if root.AssemblyLinearVelocity then
                root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            end
        end
    end)
end

function HopSystem.sortCandidates(candidates, mode)
    if #candidates <= 1 then return candidates end
    if mode == "LowPlayers" then
        table.sort(candidates, function(a, b)
            if a.playing ~= b.playing then return a.playing < b.playing end
            return (a.ping or 999) < (b.ping or 999)
        end)
    elseif mode == "LowPing" then
        table.sort(candidates, function(a, b)
            local pa, pb = a.ping or 999, b.ping or 999
            if pa ~= pb then return pa < pb end
            return a.playing < b.playing
        end)
    elseif mode == "Fastest" then
        -- Giữ nguyên thứ tự phát hiện sớm nhất nhưng ưu tiên nhẹ phòng 2-9 người
        table.sort(candidates, function(a, b)
            local sa = (a.playing >= 2 and a.playing <= 9) and 0 or 1
            local sb = (b.playing >= 2 and b.playing <= 9) and 0 or 1
            if sa ~= sb then return sa < sb end
            return (a.ping or 999) < (b.ping or 999)
        end)
    else
        -- Chế độ Normal / Cân bằng: chấm điểm theo độ ổn định (3-9 người + ping tốt) và xáo trộn nhẹ tốp đầu
        table.sort(candidates, function(a, b)
            local scoreA = (a.ping or 250) + math.abs((a.playing or 6) - 5.5) * 18
            local scoreB = (b.ping or 250) + math.abs((b.playing or 6) - 5.5) * 18
            return scoreA < scoreB
        end)
        local topN = math.min(#candidates, 6)
        for i = topN, 2, -1 do
            local j = math.random(1, i)
            candidates[i], candidates[j] = candidates[j], candidates[i]
        end
    end
    return candidates
end

function HopSystem.waitTeleportResult(sessionId, maxWaitSec, beforeFailClock)
    local deadline = os.clock() + (maxWaitSec or 2.2)
    while os.clock() < deadline do
        if not State.Running or not State.IsHopping or State.HopSessionId ~= sessionId then
            return "cancelled"
        end
        if State.LastTeleportFailedClock and State.LastTeleportFailedClock > beforeFailClock then
            dismissTeleportErrorPrompts()
            return "failed"
        end
        task.wait(0.15)
    end
    return "timeout"
end

function HopSystem.cancelHop(customMsg)
    State.HopSessionId = (State.HopSessionId or 0) + 1
    State.IsHopping = false
    State.HopStartedClock = nil
    State.HopLastProgressClock = nil
    if HopSystem.updateHopNowBtnText then pcall(HopSystem.updateHopNowBtnText) end
    if customMsg and updateStatusUI then
        updateStatusUI(customMsg, Color3.fromRGB(255, 185, 105))
    end
end

function HopSystem.clearVisitedServers()
    State.VisitedServers = { [CurrentJobId] = os.time() }
    saveVisitedServers()
end

function HopSystem.rejoinCurrentServer()
    HopSystem.cancelHop()
    State.HopSessionId = (State.HopSessionId or 0) + 1
    local mySession = State.HopSessionId
    State.IsHopping = true
    State.HopStartedClock = os.clock()
    State.HopLastProgressClock = os.clock()
    if HopSystem.updateHopNowBtnText then pcall(HopSystem.updateHopNowBtnText) end
    if updateStatusUI then
        updateStatusUI("🔄 Đang vào lại server hiện tại (Rejoin)...", Color3.fromRGB(130, 225, 255))
    end
    task.spawn(function()
        dismissTeleportErrorPrompts()
        HopSystem.liftCharacterSafe()
        local serverBrowser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
        local beforeFail = State.LastTeleportFailedClock or 0
        if serverBrowser then
            pcall(function()
                serverBrowser:InvokeServer("teleport", tostring(CurrentJobId))
            end)
            local res = HopSystem.waitTeleportResult(mySession, 2.5, beforeFail)
            if res == "cancelled" then return end
        end
        pcall(function()
            TeleportService:TeleportToPlaceInstance(PlaceId, tostring(CurrentJobId), LocalPlayer)
        end)
        task.wait(2.5)
        if State.HopSessionId == mySession then
            HopSystem.cancelHop()
            State.HopStartedClock = nil
            if HopSystem.updateHopNowBtnText then pcall(HopSystem.updateHopNowBtnText) end
        end
    end)
end

local function hopToServer(mode, reason, forceRestart)
    if State.IsHopping and not forceRestart then return end
    State.HopSessionId = (State.HopSessionId or 0) + 1
    local mySession = State.HopSessionId
    State.IsHopping = true
    State.HopStartedClock = os.clock()
    State.HopLastProgressClock = os.clock()
    mode = HopSystem.resolveEffectiveMode(mode)
    State.LastHopEffectiveMode = mode
    if HopSystem.updateHopNowBtnText then pcall(HopSystem.updateHopNowBtnText) end

    if updateStatusUI then
        updateStatusUI("🌐 Đang Hop Server [" .. tostring(mode) .. "] (" .. tostring(reason or mode) .. ")...", Color3.fromRGB(255, 205, 85))
    end

    task.spawn(function()
        local function isSessionValid()
            return State.Running and State.IsHopping and State.HopSessionId == mySession
        end

        local function finishSession(msg, color)
            if State.HopSessionId == mySession then
                HopSystem.cancelHop()
                State.HopStartedClock = nil
                State.HopLastProgressClock = nil
                if HopSystem.updateHopNowBtnText then pcall(HopSystem.updateHopNowBtnText) end
                if msg and updateStatusUI then
                    updateStatusUI(msg, color or Color3.fromRGB(255, 175, 100))
                end
            end
        end

        dismissTeleportErrorPrompts()
        initBloxFruitsServerBrowser()
        HopSystem.liftCharacterSafe()

        -- Chờ thoát InCombat an toàn trên không trung (tối đa 12s) để tránh bị chặn dịch chuyển / mất điểm
        if Config.WaitOutCombatBeforeHop and HopSystem.isInCombat() then
            local waitStart = os.clock()
            while isSessionValid() and HopSystem.isInCombat() and (os.clock() - waitStart) < 12.0 do
                State.HopLastProgressClock = os.clock()
                HopSystem.liftCharacterSafe()
                local left = math.max(1, math.ceil(12.0 - (os.clock() - waitStart)))
                if updateStatusUI then
                    updateStatusUI(string.format("🛡️ Đang ở trên cao chờ thoát InCombat trước khi Hop (%ds)...", left), Color3.fromRGB(255, 210, 105))
                end
                task.wait(0.5)
            end
            if not isSessionValid() then return end
        end

        local serverBrowser = ReplicatedStorage:FindFirstChild("__ServerBrowser")

        local function tryTeleportCandidate(srv, viaLabel)
            if not isSessionValid() then return false end
            State.HopLastProgressClock = os.clock()
            State.VisitedServers[srv.id] = os.time()
            saveVisitedServers()

            local pingText = (srv.ping and srv.ping < 999) and (tostring(math.floor(srv.ping)) .. "ms") or "?"
            if updateStatusUI then
                updateStatusUI(
                    string.format("🌐 Chuyển server [%d/%d người | Ping %s | %s]...", srv.playing, srv.maxPlayers or 12, pingText, viaLabel),
                    Color3.fromRGB(115, 255, 160)
                )
            end

            dismissTeleportErrorPrompts()
            local beforeFail = State.LastTeleportFailedClock or 0
            local invokeErr = false
            task.spawn(function()
                local ok = pcall(function()
                    if serverBrowser then
                        serverBrowser:InvokeServer("teleport", tostring(srv.id))
                    else
                        TeleportService:TeleportToPlaceInstance(PlaceId, tostring(srv.id), LocalPlayer)
                    end
                end)
                if not ok then invokeErr = true end
            end)

            local waitSec = serverBrowser and 2.1 or 2.6
            local outcome = HopSystem.waitTeleportResult(mySession, waitSec, beforeFail)
            if outcome == "cancelled" then return false end
            if invokeErr then
                dismissTeleportErrorPrompts()
            end
            return true
        end

        for pass = 1, 2 do
            if not isSessionValid() then return end
            State.HopLastProgressClock = os.clock()

            local minPlayers = (pass == 1) and 2 or 1
            local maxPlayersAllowed = (mode == "LowPlayers") and ((pass == 1) and 6 or 8) or ((pass == 1) and 10 or 11)

            if pass == 2 then
                HopSystem.clearVisitedServers()
                if updateStatusUI then
                    updateStatusUI("🌐 Đã quét hết lượt 1, đang mở rộng bộ lọc lượt 2...", Color3.fromRGB(255, 210, 110))
                end
            end

            local candidates = {}
            local seen = {}

            -- TẦNG 1: Gom ứng viên đa trang qua ReplicatedStorage.__ServerBrowser (dừng sớm khi hết trang)
            if serverBrowser then
                local maxPages = (mode == "Fastest") and 3 or 10
                local targetCount = (mode == "Fastest") and 6 or 24
                for page = 1, maxPages do
                    if not isSessionValid() then return end
                    State.HopLastProgressClock = os.clock()
                    local ok, servers = pcall(function()
                        return serverBrowser:InvokeServer(page)
                    end)
                    if not ok or type(servers) ~= "table" or next(servers) == nil then
                        break
                    end
                    for jobId, info in pairs(servers) do
                        if type(jobId) == "string"
                            and jobId ~= CurrentJobId
                            and not seen[jobId]
                            and not State.VisitedServers[jobId]
                            and type(info) == "table"
                        then
                            local count = tonumber(info.Count or info["Count"] or info.playing) or 12
                            local ping = tonumber(info.Ping or info["Ping"] or info.ping) or 999
                            if count >= minPlayers and count <= maxPlayersAllowed then
                                seen[jobId] = true
                                table.insert(candidates, {
                                    id = jobId,
                                    playing = count,
                                    maxPlayers = 12,
                                    ping = ping
                                })
                            end
                        end
                    end
                    if #candidates >= targetCount then break end
                    task.wait(0.08)
                end
            end

            if #candidates > 0 then
                HopSystem.sortCandidates(candidates, mode)
                local maxTries = math.min(#candidates, 10)
                for i = 1, maxTries do
                    if not isSessionValid() then return end
                    tryTeleportCandidate(candidates[i], serverBrowser and "ServerBrowser" or "TeleportAPI")
                end
            end

            -- TẦNG 2 & 3: Lấy danh sách từ Roblox Public API (vẫn ưu tiên gọi teleport qua __ServerBrowser nếu có để tránh lỗi 773)
            if isSessionValid() then
                local apiSort = (mode == "LowPlayers") and "Asc" or "Desc"
                local apiCandidates = fetchFromPublicApi(apiSort, minPlayers, maxPlayersAllowed)
                if #apiCandidates > 0 then
                    HopSystem.sortCandidates(apiCandidates, mode)
                    local maxApiTries = math.min(#apiCandidates, 8)
                    for i = 1, maxApiTries do
                        if not isSessionValid() then return end
                        tryTeleportCandidate(apiCandidates[i], serverBrowser and "API→Browser" or "PublicAPI")
                    end
                end
            end
        end

        -- TẦNG 4 (Dự phòng cuối): Nếu cả __ServerBrowser lẫn Public API đều không thể chuyển phòng
        if isSessionValid() and not serverBrowser then
            if updateStatusUI then
                updateStatusUI("🌐 Dùng phương án dự phòng: Teleport ngẫu nhiên...", Color3.fromRGB(255, 200, 110))
            end
            pcall(function()
                TeleportService:Teleport(PlaceId, LocalPlayer)
            end)
            task.wait(2.5)
        end

        finishSession("⚠️ Chưa chuyển được server (sẽ tự thử lại khi cần hoặc bấm Hop Ngay)", Color3.fromRGB(255, 175, 110))
    end)
end

table.insert(State.Connections, TeleportService.TeleportInitFailed:Connect(function(player, teleportResult, errorMessage)
    if player == LocalPlayer then
        State.LastTeleportFailedClock = os.clock()
        State.LastTeleportFailReason = tostring(teleportResult or errorMessage or "Failed")
        dismissTeleportErrorPrompts()
    end
end))

local function travelToSea(targetSea)
    if CurrentSea == targetSea then return true end
    if updateStatusUI then
        updateStatusUI(string.format("🚢 Đang chuyển sang Sea %d...", targetSea), Color3.fromRGB(130, 210, 255))
    end
    pcall(function()
        if targetSea == 1 then
            CommF_:InvokeServer("TravelMain")
        elseif targetSea == 2 then
            CommF_:InvokeServer("TravelDressrosa")
        elseif targetSea == 3 then
            CommF_:InvokeServer("TravelZou")
        end
    end)
    task.wait(3.5)
    return false
end

-- ============================================================================
-- 3. HỆ THỐNG BAY MƯỢT THUẦN TÚY (KHÔNG DỊCH CHUYỂN TỨC THỜI, KHÔNG GIẬT)
-- ============================================================================
local function onPlayerRespawned(newChar)
    State.LastCharacter = newChar
    State.LockedMob = nil
    State.PosMon = nil
    State.PosMonGroupKey = nil
    State.MoveTargetPos = nil
    State.ManualIslandTarget = nil
    State.TargetWorldFruit = nil
    State.IsRollingFruit = false
    State.GhostMobBlacklist = {}
    State.NeedsMirrorPortalEntry = true
    State.IsHoveringV4Sky = false
    CachedCombatCtrlTable = nil
    State.LastBossHealth = nil
    State.LastBossDamageClock = os.clock()
    State.LastMobSeenClock = os.clock()
    State.ReequippedForStaleMob = false
end

if LocalPlayer.CharacterAdded then
    table.insert(State.Connections, LocalPlayer.CharacterAdded:Connect(function(newChar)
        onPlayerRespawned(newChar)
    end))
end

local function getCharacterRoot()
    local char = LocalPlayer.Character
    if not char then
        State.NeedsMirrorPortalEntry = true
        return nil, nil
    end
    if char ~= State.LastCharacter then
        onPlayerRespawned(char)
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if root and hum and hum.Health > 0 then
        return root, hum
    end
    if hum and hum.Health <= 0 then
        State.NeedsMirrorPortalEntry = true
        State.LockedMob = nil
        State.PosMon = nil
        State.MoveTargetPos = nil
    end
    return nil, nil
end

local function isAnyAutomationActive()
    return Config.AutoFarmLevel or Config.AutoGodhuman or Config.AutoMaterial or Config.AutoFarmKata or Config.AutoTrainRaceV4 or Config.AutoFlyBuyGear or Config.AutoTrialRaceV4 or (State.ManualIslandTarget ~= nil) or (State.TargetWorldFruit ~= nil)
end

local function stopTween()
    State.MoveTargetPos = nil
end

local function setCharacterCollision(canCollide)
    local char = LocalPlayer.Character
    if not char then return end
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") then
            if canCollide then
                if obj.Name == "HumanoidRootPart" or obj.Name == "Head" or obj.Name == "Torso" or obj.Name == "UpperTorso" or obj.Name == "LowerTorso" then
                    obj.CanCollide = true
                end
            else
                obj.CanCollide = false
            end
        end
    end
end

local function removeAntiFall()
    local char = LocalPlayer.Character
    if not char then return end
    -- Khôi phục va chạm vật lý (CanCollide = true) trước khi gỡ BodyVelocity để nhân vật KHÔNG BAO GIỜ rơi xuyên sàn!
    setCharacterCollision(true)
    for _, partName in ipairs({ "Head", "HumanoidRootPart" }) do
        local p = char:FindFirstChild(partName)
        local bv = p and p:FindFirstChild("StarHubV4AntiFall")
        if bv then bv:Destroy() end
    end
end

-- Đặt mục tiêu bay: Chỉ cập nhật tọa độ đích State.MoveTargetPos, KHÔNG dịch chuyển tức thời!
local function moveToTarget(rawTargetCFrame)
    local root, hum = getCharacterRoot()
    if not root or not hum or not rawTargetCFrame then return end

    if hum.Sit then
        hum.Sit = false
    end

    local targetPos = (type(rawTargetCFrame) == "table" and rawTargetCFrame.Position) and rawTargetCFrame.Position or rawTargetCFrame
    State.MoveTargetPos = Vector3.new(targetPos.X, targetPos.Y, targetPos.Z)

    -- Hỗ trợ bước di chuyển trong môi trường giả lập đơn luồng nếu Heartbeat chưa kịp chạy giữa 2 lệnh
    local currentPos = root.Position
    local diff = State.MoveTargetPos - currentPos
    local dist = diff.Magnitude
    if dist > 0.05 then
        local step = math.min(dist, math.max(Config.MinTweenSpeed, math.min(Config.MaxTweenSpeed, Config.TweenSpeed)) * 0.05)
        local dir = Vector3.new(diff.X / dist, diff.Y / dist, diff.Z / dist)
        local nextPos = Vector3.new(currentPos.X + dir.X * step, currentPos.Y + dir.Y * step, currentPos.Z + dir.Z * step)
        root.CFrame = CFrame.new(nextPos.X, nextPos.Y, nextPos.Z)
    end
end

-- Bộ điều khiển bay tuyến tính theo từng khung hình (Heartbeat Linear Stepper)
local function stepPureFlight(dt)
    local char = LocalPlayer.Character
    if not char then return end

    local root = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then return end

    -- BẢO VỆ CHỐNG RƠI XUYÊN SÀN NGÔI ĐỀN THỜI GIAN (Hoạt động KỂ CẢ KHI ĐÃ TẮT TOGGLE!):
    -- Trong video (00:20 - 00:27), sàn Ngôi Đền Thời Gian ở Y ~ 14890 đôi khi chưa tải kịp va chạm khiến nhân vật rơi xuống vực đen và chết ở Đại Dương.
    -- Nếu nhân vật đang ở khu vực Ngôi Đền Thời Gian (X > 27500, Y > 10000) mà bị tụt xuống dưới mặt sàn (Y < 14889.0),
    -- lập tức đỡ nhân vật đứng vững trên mặt sàn (Y = 14893.0) và khóa vận tốc rơi = 0!
    if root.Position.X > 27500 and root.Position.Y > 10000 and root.Position.Y < 14889.0 then
        root.CFrame = CFrame.new(root.Position.X, 14893.0, root.Position.Z)
        root.AssemblyLinearVelocity = Vector3.zero
        pcall(function() root.Velocity = Vector3.zero end)
        setCharacterCollision(true)
    end

    if not isAnyAutomationActive() then return end

    -- QUAN TRỌNG 1: Ngay khi nhân vật đã lên tới khu vực Đền/Trial (Y >= 3500 hoặc X > 10000), xóa ngay cờ chờ dịch chuyển
    -- để giữ BodyVelocity (StarHubV4AntiFall) tức thì, tuyệt đối không bị rơi tự do xuống dưới đền như ở giây 00:17 trong video!
    if root.Position.Y >= 3500 or root.Position.X > 10000 then
        State.TeleportingToTempleUntil = nil
    end
    if State.TeleportingToTempleUntil and os.clock() < State.TeleportingToTempleUntil then
        return
    end

    -- QUAN TRỌNG 2: Nếu nhân vật vừa được dịch chuyển vào trong Trial Temple (Y >= 12000) mà mục tiêu cũ vẫn ở ngoài đảo (Y < 10000) -> Xóa mục tiêu cũ ngay!
    if root.Position.Y >= 12000 and State.MoveTargetPos and State.MoveTargetPos.Y < 10000 then
        State.MoveTargetPos = nil
        return
    end

    -- Xử lý NoClip (Xuyên tường) hoặc Tắt Xuyên Tường (khi bay đến Cửa Trial Tộc V4: State.DisableNoClip == true)
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") then
            if State.DisableNoClip then
                if obj.Name == "HumanoidRootPart" or obj.Name == "Head" or obj.Name == "Torso" or obj.Name == "UpperTorso" or obj.Name == "LowerTorso" then
                    obj.CanCollide = true
                end
            elseif obj.CanCollide then
                obj.CanCollide = false
            end
        elseif Config.NoStun and (obj.ClassName == "BodyGyro" or obj.ClassName == "BodyPosition") then
            pcall(function() obj:Destroy() end)
        end
    end

    if hum.PlatformStand then
        hum.PlatformStand = false
    end

    -- Chỉ giữ BodyVelocity chống rơi khi đang thực sự bay (State.MoveTargetPos ~= nil) hoặc đang treo V4 trên không / đánh quái
    if State.MoveTargetPos or State.PosMon or State.IsHoveringV4Sky then
        local holdTarget = root or head
        if holdTarget then
            local bv = holdTarget:FindFirstChild("StarHubV4AntiFall")
            if not bv then
                bv = Instance.new("BodyVelocity")
                bv.Name = "StarHubV4AntiFall"
                bv.P = 1500
                bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
                bv.Velocity = Vector3.zero
                bv.Parent = holdTarget
            else
                bv.Velocity = Vector3.zero
            end
        end
    else
        removeAntiFall()
    end

    -- Di chuyển đều từng bước (Speed * dt) thẳng tới State.MoveTargetPos (0 dịch chuyển tức thời!)
    if State.MoveTargetPos then
        local frameDt = tonumber(dt) or (1 / 60)
        if frameDt <= 0 or frameDt > 0.5 then
            frameDt = 1 / 60
        end

        local currentPos = root.Position
        local targetPos = State.MoveTargetPos
        local diff = targetPos - currentPos
        local dist = diff.Magnitude

        if dist > 1400 then
            pcall(function()
                LocalPlayer:RequestStreamAroundAsync(targetPos)
            end)
        end

        local speed = math.max(Config.MinTweenSpeed, math.min(Config.MaxTweenSpeed, tonumber(Config.TweenSpeed) or 250))
        local maxStep = speed * frameDt

        if dist <= maxStep or dist <= 0.5 then
            root.CFrame = CFrame.new(targetPos.X, targetPos.Y, targetPos.Z)
        else
            local nx = currentPos.X + (diff.X / dist) * maxStep
            local ny = currentPos.Y + (diff.Y / dist) * maxStep
            local nz = currentPos.Z + (diff.Z / dist) * maxStep
            root.CFrame = CFrame.new(nx, ny, nz)
        end

        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
end

table.insert(State.Connections, RunService.Stepped:Connect(function()
    if not isAnyAutomationActive() then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") then
            if State.DisableNoClip then
                if obj.Name == "HumanoidRootPart" or obj.Name == "Head" or obj.Name == "Torso" or obj.Name == "UpperTorso" or obj.Name == "LowerTorso" then
                    obj.CanCollide = true
                end
            elseif obj.CanCollide then
                obj.CanCollide = false
            end
        end
    end
end))
table.insert(State.Connections, RunService.Heartbeat:Connect(function(dt)
    stepPureFlight(dt or (1 / 60))
end))

-- ============================================================================
-- 4. BẢNG DỮ LIỆU NHIỆM VỤ AUTO FARM LEVEL (SEA 1, SEA 2, SEA 3 ĐẦY ĐỦ)
-- ============================================================================
local QuestList = {
    [1] = {
        { Min = 1,   Max = 9,   Mon = "Bandit",              QName = "BanditQuest1",     QId = 1, QPos = CFrame.new(1059, 16, 1549),    MPos = CFrame.new(1145, 17, 1634) },
        { Min = 10,  Max = 14,  Mon = "Monkey",              QName = "JungleQuest",      QId = 1, QPos = CFrame.new(-1598, 36, 153),    MPos = CFrame.new(-1448, 50, 63) },
        { Min = 15,  Max = 29,  Mon = "Gorilla",             QName = "JungleQuest",      QId = 2, QPos = CFrame.new(-1598, 36, 153),    MPos = CFrame.new(-1142, 40, -515) },
        { Min = 30,  Max = 39,  Mon = "Pirate",              QName = "BuggyQuest1",      QId = 1, QPos = CFrame.new(-1140, 4, 3829),    MPos = CFrame.new(-1201, 40, 3857) },
        { Min = 40,  Max = 59,  Mon = "Brute",               QName = "BuggyQuest1",      QId = 2, QPos = CFrame.new(-1140, 4, 3829),    MPos = CFrame.new(-1387, 24, 4100) },
        { Min = 60,  Max = 74,  Mon = "Desert Bandit",       QName = "DesertQuest",      QId = 1, QPos = CFrame.new(894, 6, 4392),      MPos = CFrame.new(984, 16, 4417) },
        { Min = 75,  Max = 89,  Mon = "Desert Officer",      QName = "DesertQuest",      QId = 2, QPos = CFrame.new(894, 6, 4392),      MPos = CFrame.new(1547, 14, 4381) },
        { Min = 90,  Max = 99,  Mon = "Snow Bandit",         QName = "SnowQuest",        QId = 1, QPos = CFrame.new(1389, 87, -1298),   MPos = CFrame.new(1356, 106, -1328) },
        { Min = 100, Max = 119, Mon = "Snowman",             QName = "SnowQuest",        QId = 2, QPos = CFrame.new(1389, 87, -1298),   MPos = CFrame.new(1218, 138, -1488) },
        { Min = 120, Max = 149, Mon = "Chief Petty Officer", QName = "MarineQuest2",     QId = 1, QPos = CFrame.new(-5039, 28, 4324),   MPos = CFrame.new(-4931, 65, 4121) },
        { Min = 150, Max = 174, Mon = "Sky Bandit",          QName = "SkyQuest",         QId = 1, QPos = CFrame.new(-4839, 717, -2617),  MPos = CFrame.new(-4955, 365, -2908) },
        { Min = 175, Max = 189, Mon = "Dark Master",         QName = "SkyQuest",         QId = 2, QPos = CFrame.new(-4839, 717, -2617),  MPos = CFrame.new(-5148, 439, -2332) },
        { Min = 190, Max = 209, Mon = "Prisoner",            QName = "PrisonerQuest",    QId = 1, QPos = CFrame.new(5308, 2, 474),      MPos = CFrame.new(5098, 2, 474) },
        { Min = 210, Max = 249, Mon = "Dangerous Prisoner",  QName = "PrisonerQuest",    QId = 2, QPos = CFrame.new(5308, 2, 474),      MPos = CFrame.new(5654, 15, 866) },
        { Min = 250, Max = 274, Mon = "Toga Warrior",        QName = "ColosseumQuest",   QId = 1, QPos = CFrame.new(-1580, 7, -2986),   MPos = CFrame.new(-1820, 51, -2740) },
        { Min = 275, Max = 299, Mon = "Gladiator",           QName = "ColosseumQuest",   QId = 2, QPos = CFrame.new(-1580, 7, -2986),   MPos = CFrame.new(-1292, 56, -3339) },
        { Min = 300, Max = 324, Mon = "Military Soldier",    QName = "MagmaQuest",       QId = 1, QPos = CFrame.new(-5313, 12, 8515),   MPos = CFrame.new(-5369, 61, 8556) },
        { Min = 325, Max = 374, Mon = "Military Spy",        QName = "MagmaQuest",       QId = 2, QPos = CFrame.new(-5313, 12, 8515),   MPos = CFrame.new(-5787, 75, 8651) },
        { Min = 375, Max = 399, Mon = "Fishman Warrior",     QName = "FishmanQuest",     QId = 1, QPos = CFrame.new(61122, 18, 1569),   MPos = CFrame.new(60878, 50, 1543),   EntranceVec = Vector3.new(61163.85, 11.68, 1819.78), PortalFlyCFrame = CFrame.new(3876, 35, -1939), EntranceDist = 3500 },
        { Min = 400, Max = 449, Mon = "Fishman Commando",    QName = "FishmanQuest",     QId = 2, QPos = CFrame.new(61122, 18, 1569),   MPos = CFrame.new(61922, 50, 1493),   EntranceVec = Vector3.new(61163.85, 11.68, 1819.78), PortalFlyCFrame = CFrame.new(3876, 35, -1939), EntranceDist = 3500 },
        { Min = 450, Max = 474, Mon = "God's Guard",         QName = "SkyExp1Quest",     QId = 1, QPos = CFrame.new(-4721, 845, -1954),  MPos = CFrame.new(-4628, 866, -1931) },
        { Min = 475, Max = 524, Mon = "Shanda",              QName = "SkyExp1Quest",     QId = 2, QPos = CFrame.new(-7859, 5545, -381),  MPos = CFrame.new(-7678, 5566, -497),  EntranceVec = Vector3.new(-7894.62, 5547.14, -380.29), EntranceDist = 2500 },
        { Min = 525, Max = 549, Mon = "Royal Squad",         QName = "SkyExp2Quest",     QId = 1, QPos = CFrame.new(-7906, 5634, -1411), MPos = CFrame.new(-7654, 5637, -1407), EntranceVec = Vector3.new(-7894.62, 5547.14, -380.29), EntranceDist = 2500 },
        { Min = 550, Max = 624, Mon = "Royal Soldier",       QName = "SkyExp2Quest",     QId = 2, QPos = CFrame.new(-7906, 5634, -1411), MPos = CFrame.new(-7836, 5650, -1750), EntranceVec = Vector3.new(-7894.62, 5547.14, -380.29), EntranceDist = 2500 },
        { Min = 625, Max = 649, Mon = "Galley Pirate",       QName = "FountainQuest",    QId = 1, QPos = CFrame.new(5259, 38, 4050),    MPos = CFrame.new(5551, 78, 3930) },
        { Min = 650, Max = 700, Mon = "Galley Captain",      QName = "FountainQuest",    QId = 2, QPos = CFrame.new(5259, 38, 4050),    MPos = CFrame.new(5677, 52, 4926) }
    },
    [2] = {
        { Min = 700,  Max = 724,  Mon = "Raider",            QName = "Area1Quest",       QId = 1, QPos = CFrame.new(-429, 72, 1836),    MPos = CFrame.new(-728, 52, 2345) },
        { Min = 725,  Max = 774,  Mon = "Mercenary",         QName = "Area1Quest",       QId = 2, QPos = CFrame.new(-429, 72, 1836),    MPos = CFrame.new(-1004, 80, 1424) },
        { Min = 775,  Max = 799,  Mon = "Swan Pirate",       QName = "Area2Quest",       QId = 1, QPos = CFrame.new(638, 73, 918),      MPos = CFrame.new(1068, 137, 1322) },
        { Min = 800,  Max = 874,  Mon = "Factory Staff",     QName = "Area2Quest",       QId = 2, QPos = CFrame.new(632, 73, 918),      MPos = CFrame.new(73, 81, -27) },
        { Min = 875,  Max = 899,  Mon = "Marine Lieutenant", QName = "MarineQuest3",     QId = 1, QPos = CFrame.new(-2440, 73, -3216),  MPos = CFrame.new(-2821, 73, -3070) },
        { Min = 900,  Max = 949,  Mon = "Marine Captain",    QName = "MarineQuest3",     QId = 2, QPos = CFrame.new(-2440, 73, -3216),  MPos = CFrame.new(-1861, 80, -3254) },
        { Min = 950,  Max = 974,  Mon = "Zombie",            QName = "ZombieQuest",      QId = 1, QPos = CFrame.new(-5497, 47, -795),   MPos = CFrame.new(-5657, 78, -928) },
        { Min = 975,  Max = 999,  Mon = "Vampire",           QName = "ZombieQuest",      QId = 2, QPos = CFrame.new(-5497, 47, -795),   MPos = CFrame.new(-6037, 32, -1340) },
        { Min = 1000, Max = 1049, Mon = "Snow Trooper",      QName = "SnowMountainQuest",QId = 1, QPos = CFrame.new(609, 400, -5372),   MPos = CFrame.new(549, 427, -5563) },
        { Min = 1050, Max = 1099, Mon = "Winter Warrior",    QName = "SnowMountainQuest",QId = 2, QPos = CFrame.new(609, 400, -5372),   MPos = CFrame.new(1142, 456, -5199) },
        { Min = 1100, Max = 1124, Mon = "Lab Subordinate",   QName = "IceSideQuest",     QId = 1, QPos = CFrame.new(-6064, 15, -4902),  MPos = CFrame.new(-5707, 15, -4513) },
        { Min = 1125, Max = 1174, Mon = "Horned Warrior",    QName = "IceSideQuest",     QId = 2, QPos = CFrame.new(-6064, 15, -4902),  MPos = CFrame.new(-6341, 15, -5723) },
        { Min = 1175, Max = 1199, Mon = "Magma Ninja",       QName = "FireSideQuest",    QId = 1, QPos = CFrame.new(-5428, 15, -5299),  MPos = CFrame.new(-5449, 76, -5808) },
        { Min = 1200, Max = 1249, Mon = "Lava Pirate",       QName = "FireSideQuest",    QId = 2, QPos = CFrame.new(-5428, 15, -5299),  MPos = CFrame.new(-5213, 49, -4701) },
        { Min = 1250, Max = 1274, Mon = "Ship Deckhand",     QName = "ShipQuest1",       QId = 1, QPos = CFrame.new(1037, 125, 32911),  MPos = CFrame.new(1212, 150, 33059),  EntranceVec = Vector3.new(923.21, 125.06, 32852.83), EntranceDist = 2500 },
        { Min = 1275, Max = 1299, Mon = "Ship Engineer",     QName = "ShipQuest1",       QId = 2, QPos = CFrame.new(1037, 125, 32911),  MPos = CFrame.new(919, 43, 32779),    EntranceVec = Vector3.new(923.21, 125.06, 32852.83), EntranceDist = 2500 },
        { Min = 1300, Max = 1324, Mon = "Ship Steward",      QName = "ShipQuest2",       QId = 1, QPos = CFrame.new(968, 125, 33244),   MPos = CFrame.new(919, 129, 33436),   EntranceVec = Vector3.new(923.21, 125.06, 32852.83), EntranceDist = 2500 },
        { Min = 1325, Max = 1349, Mon = "Ship Officer",      QName = "ShipQuest2",       QId = 2, QPos = CFrame.new(968, 125, 33244),   MPos = CFrame.new(1036, 181, 33315),  EntranceVec = Vector3.new(923.21, 125.06, 32852.83), EntranceDist = 2500 },
        { Min = 1350, Max = 1374, Mon = "Arctic Warrior",    QName = "FrostQuest",       QId = 1, QPos = CFrame.new(5667, 26, -6486),   MPos = CFrame.new(5966, 62, -6179) },
        { Min = 1375, Max = 1424, Mon = "Snow Lurker",       QName = "FrostQuest",       QId = 2, QPos = CFrame.new(5667, 26, -6486),   MPos = CFrame.new(5407, 69, -6880) },
        { Min = 1425, Max = 1449, Mon = "Sea Soldier",       QName = "ForgottenQuest",   QId = 1, QPos = CFrame.new(-3054, 235, -10142),MPos = CFrame.new(-3028, 64, -9775) },
        { Min = 1450, Max = 1500, Mon = "Water Fighter",     QName = "ForgottenQuest",   QId = 2, QPos = CFrame.new(-3054, 235, -10142),MPos = CFrame.new(-3352, 285, -10534) }
    },
    [3] = {
        { Min = 1500, Max = 1524, Mon = "Pirate Millionaire",QName = "PiratePortQuest",  QId = 1, QPos = CFrame.new(-290, 42, 5581),    MPos = CFrame.new(-245, 47, 5584) },
        { Min = 1525, Max = 1574, Mon = "Pistol Billionaire",QName = "PiratePortQuest",  QId = 2, QPos = CFrame.new(-290, 42, 5581),    MPos = CFrame.new(-187, 86, 6013) },
        { Min = 1575, Max = 1599, Mon = "Dragon Crew Warrior",QName = "AmazonQuest",     QId = 1, QPos = CFrame.new(5832, 51, -1101),   MPos = CFrame.new(6141, 51, -1340) },
        { Min = 1600, Max = 1624, Mon = "Dragon Crew Archer",QName = "AmazonQuest",      QId = 2, QPos = CFrame.new(5832, 51, -1101),   MPos = CFrame.new(6616, 378, 446) },
        { Min = 1625, Max = 1649, Mon = "Hydra Enforcer",    AltMons = { "Hydra Enforcer", "Female Islander" },   QName = "AmazonQuest2",     QId = 1, QPos = CFrame.new(5448, 601, 751),    MPos = CFrame.new(4685, 735, 815) },
        { Min = 1650, Max = 1699, Mon = "Venomous Assailant",AltMons = { "Venomous Assailant", "Giant Islander" },QName = "AmazonQuest2",     QId = 2, QPos = CFrame.new(5448, 601, 751),    MPos = CFrame.new(4729, 590, -36) },
        { Min = 1700, Max = 1724, Mon = "Marine Commodore",  QName = "MarineTreeIsland", QId = 1, QPos = CFrame.new(2180, 27, -6741),   MPos = CFrame.new(2286, 73, -7159) },
        { Min = 1725, Max = 1774, Mon = "Marine Rear Admiral",QName = "MarineTreeIsland",QId = 2, QPos = CFrame.new(2180, 27, -6741),   MPos = CFrame.new(3656, 160, -7001) },
        { Min = 1775, Max = 1799, Mon = "Fishman Raider",    QName = "DeepForestIsland3",QId = 1, QPos = CFrame.new(-10581, 330, -8761),MPos = CFrame.new(-10407, 331, -8368) },
        { Min = 1800, Max = 1824, Mon = "Fishman Captain",   QName = "DeepForestIsland3",QId = 2, QPos = CFrame.new(-10581, 330, -8761),MPos = CFrame.new(-10994, 352, -9002) },
        { Min = 1825, Max = 1849, Mon = "Forest Pirate",     QName = "DeepForestIsland", QId = 1, QPos = CFrame.new(-13234, 331, -7625),MPos = CFrame.new(-13479, 332, -7769) },
        { Min = 1850, Max = 1899, Mon = "Mythological Pirate",QName = "DeepForestIsland",QId = 2, QPos = CFrame.new(-13234, 331, -7625),MPos = CFrame.new(-13680, 501, -6991) },
        { Min = 1900, Max = 1924, Mon = "Jungle Pirate",     QName = "DeepForestIsland2",QId = 1, QPos = CFrame.new(-12680, 389, -9902),MPos = CFrame.new(-12256, 331, -10485) },
        { Min = 1925, Max = 1974, Mon = "Musketeer Pirate",  QName = "DeepForestIsland2",QId = 2, QPos = CFrame.new(-12680, 389, -9902),MPos = CFrame.new(-13457, 391, -9859) },
        { Min = 1975, Max = 1999, Mon = "Reborn Skeleton",   QName = "HauntedQuest1",    QId = 1, QPos = CFrame.new(-9479, 141, 5566),  MPos = CFrame.new(-8763, 165, 6159) },
        { Min = 2000, Max = 2024, Mon = "Living Zombie",     QName = "HauntedQuest1",    QId = 2, QPos = CFrame.new(-9479, 141, 5566),  MPos = CFrame.new(-10144, 138, 5838) },
        { Min = 2025, Max = 2049, Mon = "Demonic Soul",      QName = "HauntedQuest2",    QId = 1, QPos = CFrame.new(-9516, 172, 6078),  MPos = CFrame.new(-9505, 172, 6158) },
        { Min = 2050, Max = 2074, Mon = "Posessed Mummy",    QName = "HauntedQuest2",    QId = 2, QPos = CFrame.new(-9516, 172, 6078),  MPos = CFrame.new(-9582, 6, 6205) },
        { Min = 2075, Max = 2099, Mon = "Peanut Scout",      QName = "NutsIslandQuest",  QId = 1, QPos = CFrame.new(-2104, 38, -10194), MPos = CFrame.new(-2143, 47, -10029) },
        { Min = 2100, Max = 2124, Mon = "Peanut President",  QName = "NutsIslandQuest",  QId = 2, QPos = CFrame.new(-2104, 38, -10194), MPos = CFrame.new(-1859, 38, -10422) },
        { Min = 2125, Max = 2149, Mon = "Ice Cream Chef",    QName = "IceCreamIslandQuest",QId = 1, QPos = CFrame.new(-820, 65, -10965), MPos = CFrame.new(-789, 65, -10919) },
        { Min = 2150, Max = 2199, Mon = "Ice Cream Commander",QName = "IceCreamIslandQuest",QId = 2, QPos = CFrame.new(-820, 65, -10965),MPos = CFrame.new(-558, 112, -11290) },
        { Min = 2200, Max = 2224, Mon = "Cookie Crafter",    QName = "CakeQuest1",       QId = 1, QPos = CFrame.new(-2021, 37, -12028), MPos = CFrame.new(-2374, 37, -12125) },
        { Min = 2225, Max = 2249, Mon = "Cake Guard",        QName = "CakeQuest1",       QId = 2, QPos = CFrame.new(-2021, 37, -12028), MPos = CFrame.new(-1598, 43, -12244) },
        { Min = 2250, Max = 2274, Mon = "Baking Staff",      QName = "CakeQuest2",       QId = 1, QPos = CFrame.new(-1927, 37, -12842), MPos = CFrame.new(-1887, 77, -12998) },
        { Min = 2275, Max = 2299, Mon = "Head Baker",        QName = "CakeQuest2",       QId = 2, QPos = CFrame.new(-1927, 37, -12842), MPos = CFrame.new(-2216, 82, -12869) },
        { Min = 2300, Max = 2324, Mon = "Cocoa Warrior",     QName = "ChocQuest1",       QId = 1, QPos = CFrame.new(233, 29, -12200),   MPos = CFrame.new(-21, 80, -12352) },
        { Min = 2325, Max = 2349, Mon = "Chocolate Bar Battler",QName = "ChocQuest1",    QId = 2, QPos = CFrame.new(233, 29, -12200),   MPos = CFrame.new(582, 77, -12463) },
        { Min = 2350, Max = 2374, Mon = "Sweet Thief",       QName = "ChocQuest2",       QId = 1, QPos = CFrame.new(150, 30, -12774),   MPos = CFrame.new(165, 76, -12600) },
        { Min = 2375, Max = 2399, Mon = "Candy Rebel",       QName = "ChocQuest2",       QId = 2, QPos = CFrame.new(150, 30, -12774),   MPos = CFrame.new(134, 77, -12876) },
        { Min = 2400, Max = 2424, Mon = "Candy Pirate",      QName = "CandyQuest1",      QId = 1, QPos = CFrame.new(-1150, 20, -14446), MPos = CFrame.new(-1310, 26, -14562) },
        { Min = 2425, Max = 2449, Mon = "Snow Demon",        QName = "CandyQuest1",      QId = 2, QPos = CFrame.new(-1150, 20, -14446), MPos = CFrame.new(-880, 71, -14538) },
        { Min = 2450, Max = 2474, Mon = "Isle Outlaw",       QName = "TikiQuest1",       QId = 1, NPCName = "Tiki Quest Giver 1", QPos = CFrame.new(-16547, 55, -173),  MPos = { CFrame.new(-16442, 116, -264), CFrame.new(-16320, 116, -210) } },
        { Min = 2475, Max = 2499, Mon = "Island Boy",        QName = "TikiQuest1",       QId = 2, NPCName = "Tiki Quest Giver 1", QPos = CFrame.new(-16547, 55, -173),  MPos = { CFrame.new(-16901, 84, -192), CFrame.new(-16780, 84, -150) } },
        { Min = 2500, Max = 2524, Mon = "Sun-kissed Warrior",QName = "TikiQuest2",       QId = 1, NPCName = "Tiki Quest Giver 2", QPos = CFrame.new(-16539, 55, 1051),  MPos = { CFrame.new(-16349, 92, 1123), CFrame.new(-16250, 92, 1080) } },
        { Min = 2525, Max = 2549, Mon = "Isle Champion",     QName = "TikiQuest2",       QId = 2, NPCName = "Tiki Quest Giver 2", QPos = CFrame.new(-16539, 55, 1051),  MPos = { CFrame.new(-16641, 85, 1140), CFrame.new(-16750, 85, 1100) } },
        -- Cập nhật mới: Tiki Outpost Mở Rộng (Lv. 2550 - 2599: TikiQuest3)
        { Min = 2550, Max = 2574, Mon = "Serpent Hunter",    QName = "TikiQuest3",       QId = 1, NPCName = "Tiki Quest Giver 3", QPos = CFrame.new(-16665, 105, 1579), MPos = { CFrame.new(-16587, 106, 1468), CFrame.new(-16521, 106, 1612) }, RequirePresence = true },
        { Min = 2575, Max = 2599, Mon = "Skull Slayer",      QName = "TikiQuest3",       QId = 2, NPCName = "Tiki Quest Giver 3", QPos = CFrame.new(-16665, 105, 1579), MPos = { CFrame.new(-16838, 71, 1648), CFrame.new(-16752, 71, 1595) }, RequirePresence = true },
        -- Cập nhật mới: Đảo Ngầm Submerged Island (Lv. 2600 - 2850+: SubmergedQuest1 / 2 / 3)
        { Min = 2600, Max = 2624, Mon = "Reef Bandit",       QName = "SubmergedQuest1",  QId = 1, NPCName = "Submerged Quest Giver 1", QPos = CFrame.new(-16539, -450, 1051), MPos = { CFrame.new(-16400, -440, 1150) }, RequirePresence = true },
        { Min = 2625, Max = 2649, Mon = "Coral Pirate",      QName = "SubmergedQuest1",  QId = 2, NPCName = "Submerged Quest Giver 1", QPos = CFrame.new(-16539, -450, 1051), MPos = { CFrame.new(-16650, -440, 1250) }, RequirePresence = true },
        { Min = 2650, Max = 2674, Mon = "Sea Chanter",       QName = "SubmergedQuest2",  QId = 1, NPCName = "Submerged Quest Giver 2", QPos = CFrame.new(-16800, -450, 1400), MPos = { CFrame.new(-16750, -440, 1550) }, RequirePresence = true },
        { Min = 2675, Max = 2699, Mon = "Ocean Prophet",     QName = "SubmergedQuest2",  QId = 2, NPCName = "Submerged Quest Giver 2", QPos = CFrame.new(-16800, -450, 1400), MPos = { CFrame.new(-16950, -440, 1600) }, RequirePresence = true },
        { Min = 2700, Max = 2724, Mon = "High Disciple",     QName = "SubmergedQuest3",  QId = 1, NPCName = "Submerged Quest Giver 3", QPos = CFrame.new(-17100, -450, 1750), MPos = { CFrame.new(-17050, -440, 1900) }, RequirePresence = true },
        { Min = 2725, Max = 9999, Mon = "Grand Devotee",     QName = "SubmergedQuest3",  QId = 2, NPCName = "Submerged Quest Giver 3", QPos = CFrame.new(-17100, -450, 1750), MPos = { CFrame.new(-17250, -440, 2000) }, RequirePresence = true }
    }
}

local function cleanMobName(name)
    if not name then return "" end
    local cleaned = string.gsub(tostring(name), "%s*%[Lv%.%s*%d+%]", "")
    return string.lower(cleaned)
end

local function isMobMatchingList(actualName, filterList)
    if not actualName or not filterList then return false end
    local cleanedActual = cleanMobName(actualName)
    for _, target in ipairs(filterList) do
        local cleanedTarget = cleanMobName(target)
        if cleanedActual == cleanedTarget or string.find(cleanedActual, cleanedTarget, 1, true) then
            return true
        end
    end
    return false
end

-- Tự động tìm tọa độ thực tế của NPC giao nhiệm vụ & Bãi quái trong Workspace (hỗ trợ các đảo mới như TikiQuest3 & Submerged Island)
local function findDynamicQuestLocations(qInfo)
    local monList = qInfo.AltMons or { qInfo.Mon }
    local foundMobCFrames = {}
    local foundNpcCFrame = nil

    -- 1. Quét tọa độ NPC giao nhiệm vụ trong workspace.NPCs hoặc ReplicatedStorage.NPCs
    if qInfo.NPCName then
        local npcTargetLower = string.lower(qInfo.NPCName)
        for _, folder in ipairs({ workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }) do
            if folder then
                for _, npc in ipairs(folder:GetChildren()) do
                    if string.find(string.lower(tostring(npc.Name or "")), npcTargetLower, 1, true) then
                        local nRoot = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChild("Head")
                        if nRoot and nRoot.CFrame then
                            foundNpcCFrame = nRoot.CFrame
                            break
                        end
                    end
                end
            end
            if foundNpcCFrame then break end
        end
    end

    -- 2. Quét tọa độ bãi quái trong workspace._WorldOrigin.EnemySpawns & workspace.Enemies
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawnsFolder = origin and origin:FindFirstChild("EnemySpawns")
    if spawnsFolder then
        for _, sp in ipairs(spawnsFolder:GetChildren()) do
            if sp:IsA("BasePart") and isMobMatchingList(sp.Name, monList) then
                table.insert(foundMobCFrames, sp.CFrame)
            end
        end
    end

    local enemies = workspace:FindFirstChild("Enemies")
    if enemies and #foundMobCFrames == 0 then
        for _, mob in ipairs(enemies:GetChildren()) do
            if isMobMatchingList(mob.Name, monList) then
                local mRoot = mob:FindFirstChild("HumanoidRootPart")
                if mRoot and mRoot.CFrame then
                    table.insert(foundMobCFrames, mRoot.CFrame)
                end
            end
        end
    end

    return foundNpcCFrame, foundMobCFrames
end

local function getQuestForPlayer()
    local level = 1
    pcall(function()
        level = LocalPlayer.Data.Level.Value
    end)

    local now = os.clock()
    if State.CachedQuestInfo
        and State.CachedQuestLevel == level
        and State.CachedQuestSea == CurrentSea
        and State.CachedQuestClock
        and (now - State.CachedQuestClock) < 5.0
    then
        return State.CachedQuestInfo, level
    end

    local list = QuestList[CurrentSea] or QuestList[1]
    local matchedIdx = #list
    for i, q in ipairs(list) do
        if level >= q.Min and level <= q.Max then
            matchedIdx = i
            break
        end
    end

    -- Nếu nhiệm vụ thuộc đảo mới (RequirePresence = true, như Submerged Island / TikiQuest3),
    -- kiểm tra xem bãi quái hoặc NPC của đảo đó đã mở/tải trong khu vực chưa; nếu chưa thì lùi về bãi cao nhất đang có mặt để không bị đứng kẹt!
    local idx = matchedIdx
    while idx >= 1 do
        local candidate = list[idx]
        local dynNpcCF, dynMobCFs = findDynamicQuestLocations(candidate)
        if not candidate.RequirePresence or dynNpcCF ~= nil or #dynMobCFs > 0 then
            local resolved = {
                Min = candidate.Min,
                Max = candidate.Max,
                Mon = candidate.Mon,
                AltMons = candidate.AltMons,
                QName = candidate.QName,
                QId = candidate.QId,
                NPCName = candidate.NPCName,
                QPos = dynNpcCF or candidate.QPos,
                MPos = (#dynMobCFs > 0) and dynMobCFs or candidate.MPos,
                EntranceVec = candidate.EntranceVec,
                PortalFlyCFrame = candidate.PortalFlyCFrame,
                EntranceDist = candidate.EntranceDist
            }
            State.CachedQuestInfo = resolved
            State.CachedQuestLevel = level
            State.CachedQuestSea = CurrentSea
            State.CachedQuestClock = now
            return resolved, level
        end
        idx = idx - 1
    end

    return list[1], level
end

local function checkQuestStatus(qInfo)
    local pGui = LocalPlayer:FindFirstChild("PlayerGui")
    local mainGui = pGui and pGui:FindFirstChild("Main")
    local questFrame = mainGui and mainGui:FindFirstChild("Quest")

    local questVisible = false
    local titleText = ""

    if questFrame and questFrame.Visible then
        questVisible = true
        pcall(function()
            local cont = questFrame:FindFirstChild("Container")
            local qTitle = cont and cont:FindFirstChild("QuestTitle")
            local tLbl = qTitle and qTitle:FindFirstChild("Title")
            if tLbl and tLbl.Text and #tostring(tLbl.Text) > 0 then
                titleText = tostring(tLbl.Text)
            else
                for _, d in ipairs(questFrame:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Visible and d.Text and (string.find(string.lower(d.Text), "defeat", 1, true) or string.find(string.lower(d.Text), "săn bỏ", 1, true) or string.find(string.lower(d.Text), "đánh bại", 1, true) or string.find(d.Text, "%(%d+/%d+%)")) then
                        titleText = tostring(d.Text)
                        break
                    end
                end
            end
        end)
    elseif pGui then
        -- Dự phòng cho giao diện Quest mới (khi khung Quest không nằm ở Main.Quest): quét nhẹ TextLabel dạng "Defeat ... (0/8)"
        pcall(function()
            for _, gui in ipairs(pGui:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "MaidHub_V5_AllInOne" then
                    for _, d in ipairs(gui:GetDescendants()) do
                        if d:IsA("TextLabel") and d.Visible and d.Text then
                            local txt = tostring(d.Text)
                            if string.find(txt, "%(%d+/%d+%)") and (string.find(string.lower(txt), "defeat", 1, true) or string.find(string.lower(txt), "tiêu diệt", 1, true) or string.find(string.lower(txt), "săn bỏ", 1, true) or string.find(string.lower(txt), "đánh bại", 1, true)) then
                                questVisible = true
                                titleText = txt
                                break
                            end
                        end
                    end
                end
                if questVisible then break end
            end
        end)
    end

    if questVisible then
        State.QuestGuiWasVisible = true
        if State.LastAcceptedQuestName and (State.LastAcceptedQuestName ~= qInfo.QName or State.LastAcceptedQuestId ~= qInfo.QId) then
            return true, false
        end
        if titleText ~= "" then
            local lowerTitle = string.lower(titleText)
            local targetMons = qInfo.AltMons or { qInfo.Mon }
            local matched = false
            for _, monName in ipairs(targetMons) do
                if string.find(lowerTitle, string.lower(monName), 1, true) then
                    matched = true
                    break
                end
            end
            if not matched and string.find(lowerTitle, "defeat", 1, true) then
                return true, false
            end
            -- Khớp đúng nhiệm vụ hiện tại -> ghi nhớ luôn để không bị kiểm tra lệch
            State.LastAcceptedQuestName = qInfo.QName
            State.LastAcceptedQuestId = qInfo.QId
        end
        return true, true
    end

    -- Nếu bảng Quest UI vừa tắt sau khi đã hiện lên (vừa xong nhiệm vụ!) -> Xóa Latch để đi nhận nhiệm vụ mới
    if State.QuestGuiWasVisible then
        State.QuestGuiWasVisible = false
        State.QuestLatchUntilClock = nil
        return false, true
    end

    -- Smart Quest Latch (45s): giữ trạng thái đang làm nhiệm vụ để bay ra đánh quái, không quay lại spam NPC!
    if State.QuestLatchUntilClock and os.clock() < State.QuestLatchUntilClock then
        if State.LastAcceptedQuestName == qInfo.QName and State.LastAcceptedQuestId == qInfo.QId then
            return true, true
        end
    end

    return false, true
end

local function getEnemySpawnPoints(mobNamesOrSingle, fallbackCFrameOrList)
    local points = {}
    local filterList = type(mobNamesOrSingle) == "table" and mobNamesOrSingle or { tostring(mobNamesOrSingle) }
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawnsFolder = origin and origin:FindFirstChild("EnemySpawns")
    if spawnsFolder then
        for _, sp in ipairs(spawnsFolder:GetChildren()) do
            if sp:IsA("BasePart") and isMobMatchingList(sp.Name, filterList) then
                table.insert(points, sp.CFrame)
            end
        end
    end
    if type(fallbackCFrameOrList) == "table" and fallbackCFrameOrList.Position == nil then
        for _, cf in ipairs(fallbackCFrameOrList) do
            table.insert(points, cf)
        end
    elseif #points == 0 and fallbackCFrameOrList then
        table.insert(points, fallbackCFrameOrList)
    end
    return points
end

-- ============================================================================
-- 5. ĐỌC KHO ĐỒ (INVENTORY) & TIẾN TRÌNH 9 VÕ GODHUMAN
-- ============================================================================
local RequiredMaterials = {
    { Name = "Fish Tail",      Required = 20 }, -- 1. Về Sea 1 farm đủ 20 Fish Tail (Đuôi Cá)
    { Name = "Dragon Scale",   Required = 10 }, -- 2. Farm đủ cá ở Sea 1 -> Lên thẳng Sea 3 farm 10 Dragon Scale (Vảy Rồng)
    { Name = "Magma Ore",      Required = 20 }, -- 3. Farm 20 Magma Ore (Quặng Magma)
    { Name = "Mystic Droplet", Required = 10 }  -- 4. Farm 10 Mystic Droplet (Giọt Nước Huyền Bí)
}

local FightingStylePipeline = {
    {
        ToolName = "Black Leg",
        AltNames = { "Black Leg", "Dark Step", "Hắc Cước", "Chân Đen", "Bước Chân Đen" },
        BuyArgs = { "BuyBlackLeg" },
        TargetMastery = 400
    },
    {
        ToolName = "Electro",
        AltNames = { "Electro", "Electric", "Điện", "Lôi Quyền", "Điện Quyền" },
        BuyArgs = { "BuyElectro" },
        TargetMastery = 400
    },
    {
        ToolName = "Fishman Karate",
        AltNames = { "Fishman Karate", "Water Kung Fu", "Karate Người Cá", "Kung Fu Nước", "Võ Người Cá" },
        BuyArgs = { "BuyFishmanKarate" },
        TargetMastery = 400
    },
    {
        ToolName = "Dragon Breath",
        AltNames = { "Dragon Breath", "Dragon Claw", "Hơi Thở Rồng", "Long Trảo" },
        BuyFunc = function()
            pcall(function() CommF_:InvokeServer("BlackbeardReward", "DragonClaw", "1") end)
            local ok, r = pcall(function() return CommF_:InvokeServer("BlackbeardReward", "DragonClaw", "2") end)
            return ok and r or nil
        end,
        TargetMastery = 400
    },
    {
        ToolName = "Superhuman",
        AltNames = { "Superhuman", "Siêu Nhân", "Siêu Phàm", "Võ Siêu Nhân" },
        BuyArgs = { "BuySuperhuman" },
        TargetMastery = 400,
        ImpliesV1 = { "Black Leg", "Electro", "Fishman Karate", "Dragon Breath" }
    },
    {
        ToolName = "Death Step",
        AltNames = { "Death Step", "Tử Cước", "Bước Chân Tử Thần", "Bước Chân Chết Chóc", "Quỷ Cước" },
        BuyArgs = { "BuyDeathStep" },
        TargetMastery = 400,
        UnlockQuest = "DeathStepKey",
        ImpliesV1 = { "Black Leg" }
    },
    {
        ToolName = "Sharkman Karate",
        AltNames = { "Sharkman Karate", "Karate Cá Mập", "Karate Người Cá V2", "Người Cá V2", "Võ Người Cá V2", "Cá Mập" },
        BuyArgs = { "BuySharkmanKarate" },
        TargetMastery = 400,
        UnlockQuest = "SharkmanKey",
        ImpliesV1 = { "Fishman Karate" }
    },
    {
        ToolName = "Electric Claw",
        AltNames = { "Electric Claw", "Vuốt Điện", "Điện Trảo", "Móng Vuốt Điện", "Điện V2" },
        BuyArgs = { "BuyElectricClaw" },
        TargetMastery = 400,
        UnlockQuest = "ElectricClawHero",
        ImpliesV1 = { "Electro" }
    },
    {
        ToolName = "Dragon Talon",
        AltNames = { "Dragon Talon", "Hỏa Long Quyền", "Hoa Long Quyen", "Vuốt Rồng", "Móng Vuốt Rồng", "Long Trảo V2", "Rồng V2" },
        BuyArgs = { "BuyDragonTalon" },
        TargetMastery = 400,
        UnlockQuest = "DragonTalonEssence",
        ImpliesV1 = { "Dragon Breath" }
    }
}

local KnownMeleeNames = {
    ["Combat"] = true, ["Black Leg"] = true, ["Dark Step"] = true, ["Hắc Cước"] = true, ["Chân Đen"] = true,
    ["Electro"] = true, ["Electric"] = true, ["Điện"] = true, ["Fishman Karate"] = true, ["Water Kung Fu"] = true,
    ["Karate Người Cá"] = true, ["Kung Fu Nước"] = true, ["Dragon Breath"] = true, ["Dragon Claw"] = true,
    ["Hơi Thở Rồng"] = true, ["Superhuman"] = true, ["Siêu Nhân"] = true, ["Death Step"] = true, ["Tử Cước"] = true,
    ["Bước Chân Tử Thần"] = true, ["Sharkman Karate"] = true, ["Karate Cá Mập"] = true, ["Electric Claw"] = true,
    ["Vuốt Điện"] = true, ["Dragon Talon"] = true, ["Hỏa Long Quyền"] = true, ["Vuốt Rồng"] = true, ["Móng Vuốt Rồng"] = true,
    ["Godhuman"] = true, ["Thần Quyền"] = true, ["Sanguine Art"] = true, ["Huyết Quyền"] = true
}

local MaterialVietnameseNames = {
    ["Fish Tail"]            = "Đuôi Cá (Sea 1/3)",
    ["Magma Ore"]            = "Quặng Magma (Sea 1/2)",
    ["Mystic Droplet"]       = "Giọt Nước Bí Ẩn (Sea 2)",
    ["Dragon Scale"]         = "Vảy Rồng (Sea 3)",
    ["Bones"]                = "Xương (Sea 3)",
    ["Ectoplasm"]            = "Linh Hồn Ma (Sea 2)",
    ["Conjured Cocoa"]       = "Ca Cao Phép Thuật (Sea 3)",
    ["Demonic Wisp"]         = "Đốm Lửa Quỷ (Sea 3)",
    ["Mini Tusk"]            = "Ngà Voi Nhỏ (Sea 3)",
    ["Vampire Fang"]         = "Nanh Ma Cà Rồng (Sea 2)",
    ["Radioactive Material"] = "Chất Phóng Xạ (Sea 2)",
    ["Gunpowder"]            = "Thuốc Súng (Sea 3)",
    ["Scrap Metal"]          = "Sắt Vụn (Sea 1/2/3)",
    ["Leather"]              = "Da Thú (Sea 1/2/3)",
    ["Angel Wings"]          = "Cánh Thiên Thần (Sea 1)",
    ["Nightmare Catcher"]    = "Bẫy Ác Mộng (Sea 3)",
    ["Mirror Fractal"]       = "Mảnh Gương / Đảo Bánh (Sea 3)",
    ["Meteorite"]            = "Thiên Thạch (Sea 2)",
    ["Yeti Fur"]             = "Lông Yeti (Sea 1)"
}

local MaterialAliasMap = {
    ["Fish Tail"] = "Fish Tail", ["FishTail"] = "Fish Tail", ["Đuôi Cá"] = "Fish Tail", ["Duoi Ca"] = "Fish Tail", ["Đuôi Người Cá"] = "Fish Tail",
    ["Magma Ore"] = "Magma Ore", ["MagmaOre"] = "Magma Ore", ["Quặng Dung Nham"] = "Magma Ore", ["Quặng Magma"] = "Magma Ore", ["Quang Magma"] = "Magma Ore", ["Quang Dung Nham"] = "Magma Ore", ["Đá Dung Nham"] = "Magma Ore",
    ["Mystic Droplet"] = "Mystic Droplet", ["MysticDroplet"] = "Mystic Droplet", ["Giọt Nước Huyền Bí"] = "Mystic Droplet", ["Giot Nuoc Huyen Bi"] = "Mystic Droplet", ["Giọt Nước Bí Ẩn"] = "Mystic Droplet",
    ["Dragon Scale"] = "Dragon Scale", ["DragonScale"] = "Dragon Scale", ["Vảy Rồng"] = "Dragon Scale", ["Vay Rong"] = "Dragon Scale", ["Vảy Của Rồng"] = "Dragon Scale",
    ["Bones"] = "Bones", ["Bone"] = "Bones", ["Xương"] = "Bones", ["Xuong"] = "Bones",
    ["Ectoplasm"] = "Ectoplasm", ["Chất Nguyên Sinh"] = "Ectoplasm", ["Chat Nguyen Sinh"] = "Ectoplasm", ["Linh Hồn Ma"] = "Ectoplasm", ["Ngoại Chất"] = "Ectoplasm",
    ["Conjured Cocoa"] = "Conjured Cocoa", ["ConjuredCocoa"] = "Conjured Cocoa", ["Ca Cao Phép Thuật"] = "Conjured Cocoa", ["Ca Cao Huyền Bí"] = "Conjured Cocoa", ["Ca Cao"] = "Conjured Cocoa", ["Cocoa"] = "Conjured Cocoa",
    ["Demonic Wisp"] = "Demonic Wisp", ["DemonicWisp"] = "Demonic Wisp", ["Đốm Lửa Quỷ"] = "Demonic Wisp", ["Dom Lua Quy"] = "Demonic Wisp", ["Linh Hồn Quỷ"] = "Demonic Wisp", ["Ma Trơi Quỷ"] = "Demonic Wisp",
    ["Mini Tusk"] = "Mini Tusk", ["MiniTusk"] = "Mini Tusk", ["Ngà Voi Nhỏ"] = "Mini Tusk", ["Nga Voi Nho"] = "Mini Tusk", ["Ngà Mini"] = "Mini Tusk", ["Ngà Nhỏ"] = "Mini Tusk",
    ["Vampire Fang"] = "Vampire Fang", ["VampireFang"] = "Vampire Fang", ["Nanh Ma Cà Rồng"] = "Vampire Fang", ["Nanh Ma Ca Rong"] = "Vampire Fang", ["Răng Ma Cà Rồng"] = "Vampire Fang",
    ["Radioactive Material"] = "Radioactive Material", ["RadioactiveMaterial"] = "Radioactive Material", ["Chất Phóng Xạ"] = "Radioactive Material", ["Chat Phong Xa"] = "Radioactive Material", ["Nguyên Liệu Phóng Xạ"] = "Radioactive Material", ["Phóng Xạ"] = "Radioactive Material",
    ["Gunpowder"] = "Gunpowder", ["Gun Powder"] = "Gunpowder", ["Thuốc Súng"] = "Gunpowder", ["Thuoc Sung"] = "Gunpowder", ["Bột Thuốc Súng"] = "Gunpowder",
    ["Scrap Metal"] = "Scrap Metal", ["ScrapMetal"] = "Scrap Metal", ["Sắt Vụn"] = "Scrap Metal", ["Sat Vun"] = "Scrap Metal", ["Kim Loại Vụn"] = "Scrap Metal", ["Phế Liệu"] = "Scrap Metal",
    ["Leather"] = "Leather", ["Da Thú"] = "Leather", ["Da Thu"] = "Leather", ["Da Thuộc"] = "Leather", ["Miếng Da"] = "Leather",
    ["Angel Wings"] = "Angel Wings", ["AngelWings"] = "Angel Wings", ["Cánh Thiên Thần"] = "Angel Wings", ["Canh Thien Than"] = "Angel Wings", ["Lông Vũ Thiên Thần"] = "Angel Wings",
    ["Nightmare Catcher"] = "Nightmare Catcher", ["NightmareCatcher"] = "Nightmare Catcher", ["Bẫy Ác Mộng"] = "Nightmare Catcher", ["Bay Ac Mong"] = "Nightmare Catcher", ["Lưới Bắt Ác Mộng"] = "Nightmare Catcher",
    ["Mirror Fractal"] = "Mirror Fractal", ["MirrorFractal"] = "Mirror Fractal", ["Mảnh Gương"] = "Mirror Fractal", ["Manh Guong"] = "Mirror Fractal", ["Mảnh Vỡ Gương"] = "Mirror Fractal",
    ["Meteorite"] = "Meteorite", ["Thiên Thạch"] = "Meteorite", ["Thien Thach"] = "Meteorite", ["Đá Thiên Thạch"] = "Meteorite",
    ["Yeti Fur"] = "Yeti Fur", ["YetiFur"] = "Yeti Fur", ["Lông Yeti"] = "Yeti Fur", ["Long Yeti"] = "Yeti Fur", ["Lông Người Tuyết"] = "Yeti Fur",
    ["Dark Fragment"] = "Dark Fragment", ["DarkFragment"] = "Dark Fragment", ["Mảnh Bóng Tối"] = "Dark Fragment", ["Manh Bong Toi"] = "Dark Fragment", ["Mảnh Tối"] = "Dark Fragment",
    ["Fire Essence"] = "Fire Essence", ["FireEssence"] = "Fire Essence", ["Tinh Hoa Lửa"] = "Fire Essence", ["Lửa Tinh Hoa"] = "Fire Essence", ["Tinh Chất Lửa"] = "Fire Essence",
    ["Library Key"] = "Library Key", ["Chìa Khóa Thư Viện"] = "Library Key", ["Chia Khoa Thu Vien"] = "Library Key",
    ["Water Key"] = "Water Key", ["Chìa Khóa Nước"] = "Water Key", ["Chia Khoa Nuoc"] = "Water Key"
}

local function resolveCanonicalMaterialName(rawName)
    if not rawName then return nil end
    if State.InventoryCounts[rawName] ~= nil then return rawName end
    if MaterialAliasMap[rawName] then return MaterialAliasMap[rawName] end
    local lower = string.lower(tostring(rawName))
    -- Ưu tiên khớp chính xác không phân biệt hoa thường trước khi khớp chuỗi con
    for alias, canonical in pairs(MaterialAliasMap) do
        if lower == string.lower(alias) then
            return canonical
        end
    end
    for alias, canonical in pairs(MaterialAliasMap) do
        if string.find(lower, string.lower(alias), 1, true) then
            return canonical
        end
    end
    return nil
end

local function extractItemNameAndCount(item)
    if type(item) ~= "table" then return nil, nil end
    local d = type(item.details) == "table" and item.details or nil
    local rawName = (d and (d.Name or d.name or d.DisplayName or d.ItemName))
        or item.Name or item.name or item.DisplayName or item.ItemName
    if not rawName then return nil, nil end

    local rawCount = (d and (d.Count or d.count or d.Value or d.value or d.Amount or d.amount or d.Quantity or d.quantity or d.Stack or d.stack))
        or item.Count or item.count or item.Value or item.value or item.Amount or item.amount or item.Quantity or item.quantity or item.Stack or item.stack
    local count = tonumber(rawCount)
    -- QUAN TRỌNG: Nếu bảng không có trường số lượng (VD: bảng danh mục / template UI trong UIController.Inventory),
    -- trả về nil để KHÔNG BAO GIỜ ghi đè số lượng thật (20) thành 1!
    if count == nil then
        return nil, nil
    end
    return rawName, count
end

local function applySingleItemUpdate(item, targetTable)
    local rawName, count = extractItemNameAndCount(item)
    if not rawName then return false end
    local canonical = resolveCanonicalMaterialName(rawName)
    local tbl = targetTable or State.InventoryCounts
    if canonical and tbl[canonical] ~= nil then
        tbl[canonical] = count
        return true
    end
    return false
end

-- Nguồn 1 (Real-Time 0ms): Lắng nghe trực tiếp mọi sự kiện cập nhật vật phẩm từ Server qua CommE.OnClientEvent:
-- Hỗ trợ đầy đủ "ItemChanged", "ItemAdded", "ItemUpdated", "UpdateInventory", "InventoryChanged" và thông báo "Notify" (+1 ...)
pcall(function()
    local commE = Remotes:FindFirstChild("CommE") or (ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE"))
    if commE and commE.OnClientEvent then
        table.insert(State.Connections, commE.OnClientEvent:Connect(function(method, arg1, arg2)
            if method == "ItemChanged" or method == "ItemAdded" or method == "ItemUpdated" or method == "UpdateInventory" or method == "InventoryChanged" or type(method) == "table" then
                local payload = (type(method) == "table") and method or arg1
                local updated = false
                if applySingleItemUpdate(payload, State.InventoryCounts) then
                    updated = true
                elseif type(payload) == "table" then
                    for k, subItem in pairs(payload) do
                        if type(subItem) == "table" then
                            if not subItem.Name and not (type(subItem.details) == "table" and subItem.details.Name) and type(k) == "string" then
                                subItem.Name = k
                            end
                            if applySingleItemUpdate(subItem, State.InventoryCounts) then
                                updated = true
                            end
                        elseif type(k) == "string" and tonumber(subItem) then
                            local canonical = resolveCanonicalMaterialName(k)
                            if canonical and State.InventoryCounts[canonical] ~= nil then
                                State.InventoryCounts[canonical] = tonumber(subItem)
                                updated = true
                            end
                        end
                    end
                elseif type(arg1) == "string" and tonumber(arg2) then
                    local canonical = resolveCanonicalMaterialName(arg1)
                    if canonical and State.InventoryCounts[canonical] ~= nil then
                        State.InventoryCounts[canonical] = tonumber(arg2)
                        updated = true
                    end
                end
                if updated then
                    State.LastDropBoostClock = os.clock()
                    if updateDashboardUI then pcall(updateDashboardUI) end
                end
            elseif method == "Notify" and type(arg1) == "string" then
                -- Nếu Server gửi thông báo nhặt nguyên liệu (VD: "+1 Dragon Scale" hoặc "Received 1x Vảy Rồng")
                local canonical = resolveCanonicalMaterialName(arg1)
                if canonical and State.InventoryCounts[canonical] ~= nil then
                    local added = tonumber(string.match(arg1, "%+(%d+)")) or tonumber(string.match(arg1, "(%d+)x")) or 1
                    State.InventoryCounts[canonical] = (State.InventoryCounts[canonical] or 0) + added
                State.LastDropBoostClock = os.clock()
                    if updateDashboardUI then pcall(updateDashboardUI) end
                end
            end
        end))
    end
end)

-- Nguồn 1B (Real-Time 0ms): Lắng nghe thông báo rớt nguyên liệu trực tiếp trên PlayerGui.Notifications
pcall(function()
    local pGui = LocalPlayer:FindFirstChild("PlayerGui")
    local notifGui = pGui and pGui:FindFirstChild("Notifications")
    if notifGui and notifGui.ChildAdded then
        table.insert(State.Connections, notifGui.ChildAdded:Connect(function(child)
            task.defer(function()
                pcall(function()
                    local txt = tostring(child.Text or "")
                    if txt == "" then
                        for _, d in ipairs(child:GetDescendants()) do
                            if d.Text and #tostring(d.Text) > 0 then
                                txt = txt .. " " .. tostring(d.Text)
                            end
                        end
                    end
                    local canonical = resolveCanonicalMaterialName(txt)
                    if canonical and State.InventoryCounts[canonical] ~= nil then
                        local added = tonumber(string.match(txt, "%+(%d+)")) or tonumber(string.match(txt, "(%d+)x")) or 1
                        State.InventoryCounts[canonical] = (State.InventoryCounts[canonical] or 0) + added
                State.LastDropBoostClock = os.clock()
                        State.LastDropBoostClock = os.clock()
                        if updateDashboardUI then pcall(updateDashboardUI) end
                    end
                end)
            end)
        end))
    end
end)

-- Nguồn 2 (Bộ nhớ Client & Giao diện Inventory 0ms): Đọc từ UIController.Inventory & PlayerGui.Main.Inventory (dùng math.max để không bao giờ kéo lùi số lượng!)
local function readFromUIControllerInventory(targetTable)
    local foundAny = false
    local function mergeCount(canonical, newCount)
        if canonical and targetTable[canonical] ~= nil and type(newCount) == "number" then
            targetTable[canonical] = math.max(targetTable[canonical] or 0, newCount)
            foundAny = true
        end
    end

    pcall(function()
        local pGui = LocalPlayer:FindFirstChild("PlayerGui")
        local mainGui = pGui and pGui:FindFirstChild("Main")
        local uiCtrl = mainGui and mainGui:FindFirstChild("UIController")
        local invScript = uiCtrl and uiCtrl:FindFirstChild("Inventory")
        local getUpval = (debug and debug.getupvalue) or getupvalue
        if invScript and getUpval then
            local ok, invMod = pcall(require, invScript)
            if ok and type(invMod) == "table" and type(invMod.UpdateSort) == "function" then
                for idx = 1, 14 do
                    local uOk, upval = pcall(getUpval, invMod.UpdateSort, idx)
                    if uOk and type(upval) == "table" then
                        for k, item in pairs(upval) do
                            if type(item) == "table" then
                                local rawName, count = extractItemNameAndCount(item)
                                if rawName and count then
                                    mergeCount(resolveCanonicalMaterialName(rawName), count)
                                end
                            elseif type(k) == "string" and tonumber(item) then
                                mergeCount(resolveCanonicalMaterialName(k), tonumber(item))
                            end
                        end
                    end
                end
            end
        end

        -- Đọc bổ sung trực tiếp từ các ô vật phẩm đang hiển thị trong PlayerGui.Main.Inventory
        local invGui = mainGui and mainGui:FindFirstChild("Inventory")
        if invGui then
            for _, frame in ipairs(invGui:GetDescendants()) do
                if frame:IsA("Frame") or frame:IsA("ImageButton") or frame:IsA("TextButton") then
                    local titleObj = frame:FindFirstChild("Title") or frame:FindFirstChild("ItemName") or frame:FindFirstChild("Name")
                    local countObj = frame:FindFirstChild("Counter") or frame:FindFirstChild("Count") or frame:FindFirstChild("Quantity") or frame:FindFirstChild("Amount")
                    local rawName = (titleObj and titleObj.Text and titleObj.Text ~= "" and titleObj.Text) or frame.Name
                    if countObj and countObj.Text then
                        local num = tonumber(string.match(tostring(countObj.Text), "(%d+)"))
                        if num then
                            mergeCount(resolveCanonicalMaterialName(rawName), num)
                        end
                    end
                end
            end
        end
    end)
    return foundAny
end

-- Nguồn 3 & 4: Đồng bộ từ CommF_:InvokeServer("getInventory")
-- SỬA TRIỆT ĐỂ LỖI: Khi getInventory trả về nil HOẶC bảng rỗng {} (do Server giới hạn tốc độ / đang tải),
-- TUYỆT ĐỐI KHÔNG xóa trắng số lượng nguyên liệu đã đếm về 0!
local function refreshInventoryCounts(forceNetwork)
    local now = os.clock()
    if forceNetwork or not State.LastInventoryFetchClock or (now - State.LastInventoryFetchClock) >= 1.0 then
        State.LastInventoryFetchClock = now
        local ok, inv = pcall(function()
            return CommF_:InvokeServer("getInventory")
        end)

        if ok and type(inv) == "table" and next(inv) ~= nil then
            local freshCounts = {}
            for k in pairs(State.InventoryCounts) do
                freshCounts[k] = 0
            end
            local parsedCount = 0
            for k, item in pairs(inv) do
                if type(item) == "table" then
                    if not item.Name and not (type(item.details) == "table" and item.details.Name) and type(k) == "string" then
                        item.Name = k
                    end
                    if applySingleItemUpdate(item, freshCounts) then
                        parsedCount = parsedCount + 1
                    end
                elseif type(k) == "string" and tonumber(item) then
                    local canonical = resolveCanonicalMaterialName(k)
                    if canonical and freshCounts[canonical] ~= nil then
                        freshCounts[canonical] = tonumber(item)
                        parsedCount = parsedCount + 1
                    end
                end
            end
            -- Chỉ ghi đè nếu bảng getInventory thực sự có dữ liệu vật phẩm hợp lệ (tránh bảng rỗng/lỗi xóa mất số lượng đã nhặt!)
            if parsedCount > 0 then
                local recentDrop = State.LastDropBoostClock and (os.clock() - State.LastDropBoostClock) < 3.0
                for k, v in pairs(freshCounts) do
                    if recentDrop then
                        State.InventoryCounts[k] = math.max(State.InventoryCounts[k] or 0, v)
                    else
                        State.InventoryCounts[k] = v
                    end
                end
            end
        end
    end

    -- Đọc bổ sung từ bộ nhớ UIController.Inventory (nếu có) để cập nhật tức thì mọi nguyên liệu vừa nhặt
    readFromUIControllerInventory(State.InventoryCounts)

    -- Kiểm tra thêm trong Backpack và Character đối với Chìa khóa / Fire Essence / Vật phẩm cầm tay
    local containers = { LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }
    for _, cont in ipairs(containers) do
        if cont then
            for _, tool in ipairs(cont:GetChildren()) do
                if tool:IsA("Tool") then
                    local canonical = resolveCanonicalMaterialName(tool.Name)
                    if canonical and State.InventoryCounts[canonical] ~= nil then
                        local toolCount = (tool:FindFirstChild("Count") and tonumber(tool.Count.Value)) or 1
                        State.InventoryCounts[canonical] = math.max(State.InventoryCounts[canonical], toolCount)
                    end
                end
            end
        end
    end
end

local function findAnyMeleeToolInPlayer()
    local containers = { LocalPlayer.Character, LocalPlayer:FindFirstChild("Backpack") }
    for _, cont in ipairs(containers) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local tip = tostring(item.ToolTip or "")
                    if tip == "Melee" or string.find(tip, "Cận Chiến") or string.find(tip, "Võ") or KnownMeleeNames[item.Name] then
                        return item
                    end
                end
            end
        end
    end
    return nil
end

function State.getPlayerCurrency()
    local beli, frags = 0, 0
    pcall(function()
        local data = LocalPlayer:FindFirstChild("Data")
        if data then
            local b = data:FindFirstChild("Beli")
            local f = data:FindFirstChild("Fragments")
            if b then beli = tonumber(b.Value) or 0 end
            if f then frags = tonumber(f.Value) or 0 end
        end
    end)
    return beli, frags
end

function State.isToolExactOrAltMatch(toolName, styleEntry)
    local lowerName = string.lower(tostring(toolName or ""))
    for _, candidateName in ipairs(styleEntry.AltNames) do
        if lowerName == string.lower(candidateName) then
            return true
        end
    end
    for _, candidateName in ipairs(styleEntry.AltNames) do
        if #candidateName >= 5 and string.find(lowerName, string.lower(candidateName), 1, true) then
            return true
        end
    end
    return false
end

local function findStyleToolInPlayer(styleEntry)
    local containers = { LocalPlayer.Character, LocalPlayer:FindFirstChild("Backpack") }
    -- Ưu tiên khớp tên chính xác tuyệt đối trước
    for _, cont in ipairs(containers) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local lowerName = string.lower(item.Name)
                    for _, candidateName in ipairs(styleEntry.AltNames) do
                        if lowerName == string.lower(candidateName) then
                            return item
                        end
                    end
                end
            end
        end
    end
    -- Fallback khớp chuỗi con an toàn (>= 5 ký tự)
    for _, cont in ipairs(containers) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") and State.isToolExactOrAltMatch(item.Name, styleEntry) then
                    return item
                end
            end
        end
    end
    return nil
end

local function recordStyleMastery(styleEntry, lvl)
    State.OwnedStyles = State.OwnedStyles or {}
    State.OwnedStyles[styleEntry.ToolName] = true
    local changed = (State.MasteryCache[styleEntry.ToolName] ~= lvl)
    State.MasteryCache[styleEntry.ToolName] = lvl

    -- Nếu sở hữu Võ V2 (Tử Cước V2, Người Cá V2, Điện V2, Rồng V2), tự động đánh dấu Võ V1 tương ứng đã đạt 400 Mastery!
    if styleEntry.ImpliesV1 then
        for _, v1Name in ipairs(styleEntry.ImpliesV1) do
            State.OwnedStyles[v1Name] = true
            if (State.MasteryCache[v1Name] or 0) < 400 then
                State.MasteryCache[v1Name] = 400
                changed = true
            end
        end
    end

    -- CHỈ lưu vào file JSON các môn võ ĐÃ ĐẠT ĐỦ >= 400 Mastery (các võ < 400 luôn được kiểm tra lại mỗi khi chạy script!)
    local persisted = {}
    for k, v in pairs(State.MasteryCache) do
        if type(v) == "number" and v >= 400 then
            persisted[k] = v
        end
    end
    Config.MasteryCache = persisted
    if changed then
        saveConfig()
    end
end

local function updateMasteryFromEquipped()
    local containers = { LocalPlayer.Character, LocalPlayer:FindFirstChild("Backpack") }
    for _, cont in ipairs(containers) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") and item:FindFirstChild("Level") then
                    local lvl = tonumber(item.Level.Value) or 0
                    State.MasteryCache[item.Name] = lvl
                    for _, entry in ipairs(FightingStylePipeline) do
                        if State.isToolExactOrAltMatch(item.Name, entry) then
                            recordStyleMastery(entry, lvl)
                            break
                        end
                    end
                    if item.Name == "Godhuman" or item.Name == "Thần Quyền" then
                        State.HasGodhuman = true
                    end
                end
            end
        end
    end
end

local function getCachedMastery(styleEntry)
    updateMasteryFromEquipped()
    if State.MasteryCache[styleEntry.ToolName] ~= nil then
        return State.MasteryCache[styleEntry.ToolName]
    end
    for _, name in ipairs(styleEntry.AltNames) do
        if State.MasteryCache[name] ~= nil then
            return State.MasteryCache[name]
        end
    end
    return nil
end

-- ============================================================================
-- 6. TRANG BỊ VŨ KHÍ, BUSO HAKI, BRING MOB & FAST ATTACK 4 TẦNG
-- ============================================================================
local NonWeaponTools = {
    ["Awakening"] = true, ["Thức Tỉnh"] = true, ["Giác Quan Nhạy Bén"] = true, ["Instinct"] = true,
    ["Library Key"] = true, ["Chìa Khóa Thư Viện"] = true, ["Water Key"] = true, ["Chìa Khóa Nước"] = true,
    ["Fire Essence"] = true, ["Tinh Hoa Lửa"] = true, ["Sweet Chalice"] = true, ["God's Chalice"] = true,
    ["Fist of Darkness"] = true, ["Hallow Essence"] = true, ["Microchip"] = true,
    ["Flower 1"] = true, ["Flower 2"] = true, ["Flower 3"] = true
}

local function isNonWeaponTool(tool)
    if not tool or not tool:IsA("Tool") then return true end
    local tName = tostring(tool.Name or "")
    if NonWeaponTools[tName] then return true end
    return false
end

local function isToolMatchingSpecificStyle(tool, targetStyleName)
    if not tool or not tool:IsA("Tool") or not targetStyleName then return false end
    local name = tostring(tool.Name or "")
    if name == targetStyleName then return true end
    for _, entry in ipairs(FightingStylePipeline) do
        if entry.ToolName == targetStyleName then
            for _, alt in ipairs(entry.AltNames) do
                if name == alt or string.find(string.lower(name), string.lower(alt), 1, true) then
                    return true
                end
            end
        end
    end
    return false
end

local function isToolMatchingType(tool, weaponType)
    if not tool or not tool:IsA("Tool") then return false end
    local tip = tostring(tool.ToolTip or "")
    local name = tostring(tool.Name or "")

    -- Nếu truyền tên một môn võ cụ thể (VD: "Dragon Talon"), chỉ khớp đúng môn võ đó (hoặc AltName của nó)
    if weaponType and weaponType ~= "Melee" and weaponType ~= "Sword" and weaponType ~= "Blox Fruit" then
        return isToolMatchingSpecificStyle(tool, weaponType)
    end

    if weaponType == "Melee" then
        if tip == "Melee" or string.find(tip, "Cận Chiến") or string.find(tip, "Võ") or KnownMeleeNames[name] then
            return true
        end
        for _, entry in ipairs(FightingStylePipeline) do
            for _, alt in ipairs(entry.AltNames) do
                if string.find(string.lower(name), string.lower(alt), 1, true) then
                    return true
                end
            end
        end
    elseif weaponType == "Sword" then
        if tip == "Sword" or string.find(tip, "Kiếm") then
            return true
        end
    elseif weaponType == "Blox Fruit" then
        if tip == "Blox Fruit" or string.find(tip, "Trái") or string.find(name, "-") then
            return true
        end
    end
    return false
end

local function forceEquipTool(hum, char, item)
    pcall(function()
        hum:EquipTool(item)
        if item.Parent ~= char then
            item.Parent = char
        end
    end)
end

local function equipWeapon(preferredType)
    local wType = preferredType or Config.SelectWeapon
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not char or not hum or not backpack then return end

    local heldTool = char:FindFirstChildOfClass("Tool")
    if heldTool and isToolMatchingType(heldTool, wType) then
        return
    end

    -- 1. Nếu truyền tên võ cụ thể, tìm đúng môn võ đó trong Backpack
    if wType ~= "Melee" and wType ~= "Sword" and wType ~= "Blox Fruit" then
        for _, item in ipairs(backpack:GetChildren()) do
            if isToolMatchingSpecificStyle(item, wType) then
                forceEquipTool(hum, char, item)
                return
            end
        end
        -- Nếu không tìm thấy đúng tên, fallback sang nhóm Melee
        if heldTool and isToolMatchingType(heldTool, "Melee") then
            return
        end
        for _, item in ipairs(backpack:GetChildren()) do
            if isToolMatchingType(item, "Melee") then
                forceEquipTool(hum, char, item)
                return
            end
        end
    end

    -- 2. Tìm theo nhóm vũ khí ("Melee", "Sword", "Blox Fruit"), bỏ qua các công cụ không phải vũ khí (Awakening / Thức Tỉnh / Chìa Khóa / Chalice)
    local fallbackTool = nil
    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") and not NonWeaponTools[tostring(item.Name or "")] and tostring(item.Name or "") ~= "Awakening" and tostring(item.Name or "") ~= "Thức Tỉnh" then
            if not fallbackTool then fallbackTool = item end
            if isToolMatchingType(item, wType) then
                forceEquipTool(hum, char, item)
                return
            end
        end
    end

    if not heldTool and fallbackTool then
        forceEquipTool(hum, char, fallbackTool)
    end
end

local function enableBusoHaki()
    if not Config.AutoBuso then return end
    local now = os.clock()
    if State.LastBusoClock and (now - State.LastBusoClock) < 3.5 then return end
    local char = LocalPlayer.Character
    if char and not char:FindFirstChild("HasBuso") then
        State.LastBusoClock = now
        task.spawn(function()
            pcall(function() CommF_:InvokeServer("Buso") end)
        end)
    end
end

-- Tự động kích hoạt Tộc V3 (CommE: ActivateAbility) & Thức tỉnh Tộc V4 (Awakening.RemoteFunction)
local function executeRaceAbilities()
    if State.IsHopping then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    -- 1. Auto Bật Tộc V3
    if Config.AutoRaceV3 and (os.clock() - (State.LastRaceV3Clock or 0)) >= 0.8 then
        State.LastRaceV3Clock = os.clock()
        pcall(function()
            local commE = Remotes:FindFirstChild("CommE") or (ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE"))
            if commE then
                commE:FireServer("ActivateAbility")
            end
        end)
    end

    -- 2. Auto Bật Tộc V4 (Khi thanh RaceEnergy >= 1 và chưa biến hình RaceTransformed — Hỗ trợ cả "Awakening" & "Thức Tỉnh")
    if (Config.AutoRaceV4 or Config.AutoTrainRaceV4) and (os.clock() - (State.LastRaceV4Clock or 0)) >= 0.35 then
        State.LastRaceV4Clock = os.clock()
        pcall(function()
            local raceTransformed = char:FindFirstChild("RaceTransformed")
            local raceEnergy = char:FindFirstChild("RaceEnergy")
            local isTransformed = raceTransformed and raceTransformed.Value == true
            local isEnergyFull = (not raceEnergy) or (tonumber(raceEnergy.Value) and tonumber(raceEnergy.Value) >= 1)

            if isEnergyFull and not isTransformed then
                local backpack = LocalPlayer:FindFirstChild("Backpack")
                local awkTool = (backpack and (backpack:FindFirstChild("Awakening") or backpack:FindFirstChild("Thức Tỉnh")))
                    or char:FindFirstChild("Awakening") or char:FindFirstChild("Thức Tỉnh")
                local awkRemote = awkTool and awkTool:FindFirstChild("RemoteFunction")
                if not awkRemote then
                    for _, cont in ipairs({ backpack, char }) do
                        if cont then
                            for _, item in ipairs(cont:GetChildren()) do
                                if item:IsA("Tool") and item:FindFirstChild("RemoteFunction") then
                                    awkRemote = item:FindFirstChild("RemoteFunction")
                                    break
                                end
                            end
                        end
                        if awkRemote then break end
                    end
                end
                if awkRemote then
                    awkRemote:InvokeServer(true)
                end
            end
        end)
    end
end

task.spawn(function()
    while State.Running do
        task.wait(0.35)
        if Config.AutoRaceV3 or Config.AutoRaceV4 then
            pcall(executeRaceAbilities)
        end
    end
end)

local isMobAlive
local BossKeywords = {
    "boss", "trùm", "cake prince", "dough king", "katakuri", "hoàng tử bột", "hoàng tử bánh",
    "vua bột", "cake queen", "nữ hoàng bánh", "island empress", "ice admiral", "tide keeper",
    "fajita", "orbitus", "yeti", "darkbeard", "soul reaper", "cursed captain"
}

local function isBossMob(mob)
    if not mob then return false end
    local lowerName = string.lower(tostring(mob.Name or ""))
    for _, kw in ipairs(BossKeywords) do
        if string.find(lowerName, kw, 1, true) then
            return true
        end
    end
    local mHum = mob:FindFirstChildOfClass("Humanoid")
    -- Quái thường ở Sea 3 (Tiki Outpost / Submerged Island) có máu khoảng 150,000 - 320,000 HP.
    -- Chỉ coi là Boss khi MaxHealth >= 500,000 hoặc có chữ Boss / Trùm trong tên!
    if mHum and mHum.MaxHealth and mHum.MaxHealth >= 500000 then
        return true
    end
    return false
end

table.insert(State.Connections, RunService.Heartbeat:Connect(function()
    if State.IsHopping or State.IsHoveringV4Sky or not isAnyAutomationActive() or not Config.BringMob or not State.PosMon then
        return
    end

    pcall(function()
        if sethiddenproperty then
            sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
        end
    end)

    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return end

    for _, mob in ipairs(enemies:GetChildren()) do
        -- QUAN TRỌNG: TUYỆT ĐỐI KHÔNG dùng BringMob (khóa CFrame / ChangeState 14 / xóa Animator) lên BOSS!
        -- Vì Boss do Server điều khiển, khóa CFrame phía Client sẽ làm hình ảnh Boss đứng im trên tường còn vị trí thật trên Server đi chỗ khác (gây lỗi đánh không mất máu!)
        local blkUntil = State.GhostMobBlacklist and State.GhostMobBlacklist[mob]
        local lockedHum = State.LockedMob and State.LockedMob:FindFirstChildOfClass("Humanoid")
        local mobHumPre = mob:FindFirstChildOfClass("Humanoid")
        local sameHealthClass = (lockedHum and mobHumPre and math.abs((lockedHum.MaxHealth or 0) - (mobHumPre.MaxHealth or -1)) < 5)
        if (not blkUntil or os.clock() >= blkUntil) and not isBossMob(mob) and (not State.CurrentMonFilter or isMobMatchingList(mob.Name, State.CurrentMonFilter) or sameHealthClass) then
            local mRoot = mob:FindFirstChild("HumanoidRootPart")
            local mHum = mob:FindFirstChildOfClass("Humanoid")
            local mHead = mob:FindFirstChild("Head")
            local isDeadState = false
            pcall(function()
                if mHum and mHum.GetState then
                    local st = mHum:GetState()
                    if st == Enum.HumanoidStateType.Dead or st == 15 then
                        isDeadState = true
                    end
                end
            end)
            if mRoot and mHum and mHum.Health > 0 and not isDeadState and (not mHead or (mHead.Transparency or 0) < 0.99) then
                if (mRoot.Position - State.PosMon.Position).Magnitude <= Config.BringRadius then
                    pcall(function()
                        mRoot.CFrame = State.PosMon
                        mRoot.CanCollide = false
                        mRoot.Size = Vector3.new(60, 60, 60)
                        mRoot.Transparency = 0.85
                        mRoot.AssemblyLinearVelocity = Vector3.zero
                        mRoot.AssemblyAngularVelocity = Vector3.zero
                        mHum.WalkSpeed = 0
                        mHum.JumpPower = 0
                        -- Không gọi ChangeState(14) hay Animator:Destroy() để Server dọn xác quái bình thường, tránh tạo NPC ảo khi quái chết!
                    end)
                end
            end
        end
    end
end))

local NetRegisterAttack, NetRegisterHit = nil, nil
CachedCombatCtrlTable = nil
local CameraShakerStopped = false

local function stopCameraShakeOnce()
    if CameraShakerStopped then return end
    CameraShakerStopped = true
    pcall(function()
        local util = ReplicatedStorage:FindFirstChild("Util")
        local shaker = util and util:FindFirstChild("CameraShaker")
        if shaker then
            local mod = require(shaker)
            if mod and mod.Stop then mod:Stop() end
        end
    end)
end

local function resolveNetRemotes()
    pcall(function()
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if net then
            NetRegisterAttack = net:FindFirstChild("RE/RegisterAttack")
            NetRegisterHit = net:FindFirstChild("RE/RegisterHit")
        end
        if not NetRegisterAttack then
            for _, desc in ipairs(ReplicatedStorage:GetDescendants()) do
                if desc.Name == "RE/RegisterAttack" then
                    NetRegisterAttack = desc
                elseif desc.Name == "RE/RegisterHit" then
                    NetRegisterHit = desc
                end
            end
        end
    end)
end
resolveNetRemotes()
stopCameraShakeOnce()

local FastAttackModes = {
    ["SuperFast"]  = { Delay = 0.035, Bursts = 2, Jitter = 0.006, Label = "Siêu Nhanh X2 (Khuyên Dùng)" },
    ["HyperBurst"] = { Delay = 0.025, Bursts = 3, Jitter = 0.004, Label = "Cực Nhanh X3 (Săn Boss)" },
    ["SafeHuman"]  = { Delay = 0.060, Bursts = 1, Jitter = 0.012, Label = "An Toàn (Nhịp Tự Nhiên)" }
}


local function isHoldingValidWeapon(char)
    if not char then return nil end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool or isNonWeaponTool(tool) then return nil end
    return tool
end

local function getActiveCombatController()
    local getUpvalues = (debug and debug.getupvalues) or getupvalues
    if not getUpvalues then return nil end
    if not CachedCombatCtrlTable then
        pcall(function()
            local pScripts = LocalPlayer:FindFirstChild("PlayerScripts")
            local cfScript = pScripts and pScripts:FindFirstChild("CombatFramework")
            if cfScript then
                local upvals = getUpvalues(require(cfScript))
                if upvals and upvals[2] then
                    CachedCombatCtrlTable = upvals[2]
                end
            end
        end)
    end
    return CachedCombatCtrlTable and CachedCombatCtrlTable.activeController or nil
end

local function executeFastAttack()
    if State.IsHoveringV4Sky then return end
    if State.ActiveMainMode == "BuyGear" then return end
    if State.ActiveMainMode == "TrialV4" and not State.InCombatTrialRoom then return end
    if (Config.AutoTrialRaceV4 or Config.AutoFlyBuyGear) and not State.PosMon and not State.InCombatTrialRoom then return end
    local char = LocalPlayer.Character
    local root, hum = getCharacterRoot()
    local enemies = workspace:FindFirstChild("Enemies")
    if not char or not root or not hum or not enemies then return end

    -- 1. Kiểm tra bắt buộc nhân vật đang cầm Vũ Khí hợp lệ trên tay trước khi gửi gói đánh (Chống lỗi kẹt đòn / Anti-Kick!)
    local heldTool = isHoldingValidWeapon(char)
    if not heldTool then
        equipWeapon(Config.SelectWeapon)
        heldTool = isHoldingValidWeapon(char)
        if not heldTool then return end
    end

    local primaryHead = nil
    local primaryRoot = nil
    local primaryTorso = nil
    local netTargetsHead = {}
    local netTargetsRoot = {}
    local bladeHits = {}
    local seenModels = {}

    local function addTargetMob(mob)
        if not mob or seenModels[mob] then return end
        local okAlive, mRoot, mHum = isMobAlive(mob)
        if not okAlive or not mRoot or not mHum then return end
        if (mRoot.Position - root.Position).Magnitude > 75 then return end

        seenModels[mob] = true
        local mHead = mob:FindFirstChild("Head") or mRoot
        local mTorso = mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Torso") or mRoot

        if not primaryRoot then
            primaryRoot = mRoot
            primaryHead = mHead
            primaryTorso = mTorso
        end

        -- Mỗi quái chỉ thêm DUY NHẤT 1 mục vào bảng mục tiêu của từng nhịp (Chuẩn cấu trúc Server Blox Fruits, không nhân đôi cùng 1 Model trong 1 gói tin!)
        table.insert(netTargetsHead, { mob, mHead })
        table.insert(netTargetsRoot, { mob, mRoot })
        table.insert(bladeHits, mRoot)
    end

    -- Ưu tiên đưa mục tiêu đang khóa (LockedMob / Boss / Leviathan Segment) lên vị trí đầu tiên (primaryPart)
    local seaBeasts = workspace:FindFirstChild("SeaBeasts")
    if State.LockedMob and (State.LockedMob.Parent == enemies or (seaBeasts and State.LockedMob.Parent == seaBeasts)) then
        addTargetMob(State.LockedMob)
    end

    for _, mob in ipairs(enemies:GetChildren()) do
        addTargetMob(mob)
    end

    -- Hỗ trợ đánh các đoạn đuôi Leviathan (Leviathan Segment) và đầu Leviathan nằm trong workspace.SeaBeasts
    if seaBeasts then
        for _, sb in ipairs(seaBeasts:GetChildren()) do
            addTargetMob(sb)
        end
    end

    if not primaryRoot or #netTargetsHead == 0 then return end

    local modeCfg = FastAttackModes[Config.FastAttackMode] or FastAttackModes["SuperFast"]
    local bursts = modeCfg.Bursts or 2

    -- 2. Gửi gói tin RE/RegisterAttack & RE/RegisterHit ghép cặp 1-1 chuẩn xác (tránh server loại bỏ gói Hit thừa)
    if not NetRegisterAttack or not NetRegisterHit then resolveNetRemotes() end
    if NetRegisterAttack and NetRegisterHit then
        pcall(function()
            NetRegisterAttack:FireServer(0)
            NetRegisterHit:FireServer(primaryHead or primaryRoot, netTargetsHead)
            if bursts >= 2 then
                NetRegisterAttack:FireServer(0)
                NetRegisterHit:FireServer(primaryRoot, netTargetsRoot)
            end
            if bursts >= 3 then
                NetRegisterAttack:FireServer(0)
                NetRegisterHit:FireServer(primaryTorso or primaryHead or primaryRoot, netTargetsHead)
            end
        end)
    end

    -- 3. Xóa hồi chiêu cục bộ trong CombatFramework (Đã lưu bộ nhớ đệm 0ms, không gọi require lặp lại gây giật lag!)
    pcall(function()
        local ctrl = getActiveCombatController()
        if ctrl then
            ctrl.timeToNextAttack = 0
            ctrl.timeToNextBlock = 0
            ctrl.attacking = false
            ctrl.blocking = false
            ctrl.focusStart = 0
            ctrl.hitboxMagnitude = 65
            ctrl.increment = (bursts >= 2) and 4 or 3
            if ctrl.humanoid then
                ctrl.humanoid.AutoRotate = true
            end
            local rigEvent = ReplicatedStorage:FindFirstChild("RigControllerEvent")
            if rigEvent and heldTool and #bladeHits > 0 then
                rigEvent:FireServer("weaponChange", tostring(heldTool.Name))
                rigEvent:FireServer("hit", bladeHits, 1, "")
                if bursts >= 2 then
                    rigEvent:FireServer("hit", bladeHits, 2, "")
                end
            end
            if ctrl.attack then pcall(function() ctrl:attack() end) end
        end
    end)

    -- 4. Kích hoạt Tool & Tự động đánh M1 thật (VirtualInputManager) nếu gói RegisterHit không làm giảm HP quái sau 1.0s!
    pcall(function()
        if heldTool then heldTool:Activate() end
    end)

    local uiOpen = (State.MainFrameRef and State.MainFrameRef.Visible) == true
    local hpStalled = (os.clock() - (State.LastBossDamageClock or 0)) >= 1.0
    if not uiOpen then
        if hpStalled and (os.clock() - (State.LastVimAttackClock or 0)) >= 0.22 then
            State.LastVimAttackClock = os.clock()
            pcall(function()
                local vim = safeGetService("VirtualInputManager")
                if vim then
                    local cam = workspace.CurrentCamera
                    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
                    local cx, cy = math.floor(vp.X * 0.5), math.floor(vp.Y * 0.5)
                    vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                    task.delay(0.04, function()
                        pcall(function() vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1) end)
                    end)
                end
            end)
        elseif VirtualUser and (os.clock() - (State.LastVuClickClock or 0)) >= 0.18 then
            State.LastVuClickClock = os.clock()
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton1(Vector2.new(600, 400))
            end)
        end
    end
end

task.spawn(function()
    while State.Running do
        local modeCfg = FastAttackModes[Config.FastAttackMode] or FastAttackModes["SuperFast"]
        local baseDelay = modeCfg.Delay or Config.FastAttackDelay or 0.035
        -- Thêm độ lệch ngẫu nhiên siêu nhỏ (Jitter 0..6ms) để nhịp gói tin tự nhiên, không bị khóa tốc độ bởi bộ lọc gói tin đều đặn
        local jitter = (math.random(0, 100) / 100) * (modeCfg.Jitter or 0.005)
        task.wait(baseDelay + jitter)
        if not State.IsHopping and not State.ManualIslandTarget and not State.TargetWorldFruit and isAnyAutomationActive() and Config.FastAttack then
            pcall(executeFastAttack)
        end
    end
end)

-- ============================================================================
-- 7. HÀM TÌM & ĐÁNH QUÁI DÙNG CHUNG
-- ============================================================================
local MaterialSpots = {
    ["Fish Tail"] = {
        PreferredSea = 1,
        SpotsBySea = {
            [1] = {
                Mobs = { "Fishman Warrior", "Fishman Commando" },
                WaitCFrame = { CFrame.new(60878, 50, 1543), CFrame.new(61922, 50, 1493) },
                PortalFlyCFrame = CFrame.new(3876.28, 35.10, -1939.32), -- Vùng xoáy nước dịch chuyển xuống Đảo Người Cá (Sea 1)
                EntranceVec = Vector3.new(61163.8515625, 11.6796875, 1819.7841796875),
                EntranceDist = 4000
            },
            [3] = {
                Mobs = { "Fishman Raider", "Fishman Captain" },
                WaitCFrame = { CFrame.new(-10407, 331, -8368), CFrame.new(-10994, 352, -9002) }
            }
        }
    },
    ["Magma Ore"] = {
        PreferredSea = 2,
        SpotsBySea = {
            [2] = {
                Mobs = { "Magma Ninja", "Lava Pirate" },
                WaitCFrame = { CFrame.new(-5449, 76, -5808), CFrame.new(-5213, 49, -4701) }
            },
            [1] = {
                Mobs = { "Military Soldier", "Military Spy" },
                WaitCFrame = { CFrame.new(-5369, 61, 8556), CFrame.new(-5787, 75, 8651) }
            }
        }
    },
    ["Mystic Droplet"] = {
        PreferredSea = 2,
        SpotsBySea = {
            [2] = {
                Mobs = { "Sea Soldier", "Water Fighter" },
                WaitCFrame = { CFrame.new(-3028, 64, -9775), CFrame.new(-3352, 285, -10534) }
            }
        }
    },
    ["Dragon Scale"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [3] = {
                Mobs = { "Dragon Crew Warrior", "Dragon Crew Archer" },
                WaitCFrame = { CFrame.new(6141, 51, -1340), CFrame.new(6616, 378, 446) }
            }
        }
    },
    ["Bones"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [3] = {
                Mobs = { "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy" },
                WaitCFrame = {
                    CFrame.new(-9505, 172, 6158),
                    CFrame.new(-8763, 165, 6159),
                    CFrame.new(-10144, 138, 5838),
                    CFrame.new(-9582, 6, 6205)
                }
            }
        }
    },
    ["Ectoplasm"] = {
        PreferredSea = 2,
        SpotsBySea = {
            [2] = {
                Mobs = { "Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer" },
                WaitCFrame = {
                    CFrame.new(1212, 150, 33059),
                    CFrame.new(919, 43, 32779),
                    CFrame.new(919, 129, 33436),
                    CFrame.new(1036, 181, 33315)
                },
                EntranceVec = Vector3.new(923.21252441406, 126.9760055542, 32852.83203125),
                EntranceDist = 3000
            }
        }
    },
    ["Conjured Cocoa"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [3] = {
                Mobs = { "Cocoa Warrior", "Chocolate Bar Battler" },
                WaitCFrame = { CFrame.new(-21, 80, -12352), CFrame.new(582, 77, -12463) }
            }
        }
    },
    ["Demonic Wisp"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [3] = {
                Mobs = { "Demonic Soul" },
                WaitCFrame = { CFrame.new(-9505, 172, 6158) }
            }
        }
    },
    ["Mini Tusk"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [3] = {
                Mobs = { "Mythological Pirate" },
                WaitCFrame = { CFrame.new(-13680, 501, -6991) }
            }
        }
    },
    ["Vampire Fang"] = {
        PreferredSea = 2,
        SpotsBySea = {
            [2] = {
                Mobs = { "Vampire" },
                WaitCFrame = { CFrame.new(-6037, 32, -1340) }
            }
        }
    },
    ["Radioactive Material"] = {
        PreferredSea = 2,
        SpotsBySea = {
            [2] = {
                Mobs = { "Factory Staff" },
                WaitCFrame = { CFrame.new(73, 81, -27) }
            }
        }
    },
    ["Gunpowder"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [3] = {
                Mobs = { "Pistol Billionaire" },
                WaitCFrame = { CFrame.new(-187, 86, 6013) }
            }
        }
    },
    ["Scrap Metal"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [1] = {
                Mobs = { "Pirate", "Brute", "Gladiator" },
                WaitCFrame = { CFrame.new(-1201, 40, 3857), CFrame.new(-1387, 24, 4100), CFrame.new(-1292, 56, -3339) }
            },
            [2] = {
                Mobs = { "Mercenary", "Marine Captain", "Lab Subordinate" },
                WaitCFrame = { CFrame.new(-1004, 80, 1424), CFrame.new(-1861, 80, -3254), CFrame.new(-5707, 15, -4513) }
            },
            [3] = {
                Mobs = { "Pirate Millionaire", "Pistol Billionaire", "Forest Pirate", "Jungle Pirate" },
                WaitCFrame = { CFrame.new(-245, 47, 5584), CFrame.new(-187, 86, 6013), CFrame.new(-13479, 332, -7769), CFrame.new(-12256, 331, -10485) }
            }
        }
    },
    ["Leather"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [1] = {
                Mobs = { "Pirate", "Brute", "Gladiator" },
                WaitCFrame = { CFrame.new(-1201, 40, 3857), CFrame.new(-1387, 24, 4100), CFrame.new(-1292, 56, -3339) }
            },
            [2] = {
                Mobs = { "Mercenary", "Marine Captain", "Lab Subordinate" },
                WaitCFrame = { CFrame.new(-1004, 80, 1424), CFrame.new(-1861, 80, -3254), CFrame.new(-5707, 15, -4513) }
            },
            [3] = {
                Mobs = { "Pirate Millionaire", "Pistol Billionaire", "Forest Pirate", "Jungle Pirate" },
                WaitCFrame = { CFrame.new(-245, 47, 5584), CFrame.new(-187, 86, 6013), CFrame.new(-13479, 332, -7769), CFrame.new(-12256, 331, -10485) }
            }
        }
    },
    ["Angel Wings"] = {
        PreferredSea = 1,
        SpotsBySea = {
            [1] = {
                Mobs = { "Shanda", "Royal Squad", "Royal Soldier", "God's Guard" },
                WaitCFrame = {
                    CFrame.new(-7678, 5566, -497),
                    CFrame.new(-7654, 5637, -1407),
                    CFrame.new(-7836, 5650, -1750),
                    CFrame.new(-4628, 866, -1931)
                },
                EntranceVec = Vector3.new(-7894.6176757813, 5547.1416015625, -380.29119873047),
                EntranceDist = 2500
            }
        }
    },
    ["Nightmare Catcher"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [3] = {
                Mobs = { "Reborn Skeleton", "Living Zombie" },
                WaitCFrame = { CFrame.new(-8763, 165, 6159), CFrame.new(-10144, 138, 5838) }
            }
        }
    },
    ["Mirror Fractal"] = {
        PreferredSea = 3,
        SpotsBySea = {
            [3] = {
                Mobs = { "Cookie Crafter", "Cake Guard", "Baking Staff", "Head Baker" },
                WaitCFrame = {
                    CFrame.new(-2374, 37, -12125),
                    CFrame.new(-1598, 43, -12244),
                    CFrame.new(-1887, 77, -12998),
                    CFrame.new(-2216, 82, -12869)
                },
                AutoCakeSpawner = true
            }
        }
    },
    ["Meteorite"] = {
        PreferredSea = 2,
        SpotsBySea = {
            [2] = {
                Mobs = { "Fajita", "Orbitus" },
                WaitCFrame = { CFrame.new(-2172, 103, -4015) }
            }
        }
    },
    ["Yeti Fur"] = {
        PreferredSea = 1,
        SpotsBySea = {
            [1] = {
                Mobs = { "Yeti" },
                WaitCFrame = { CFrame.new(1218, 138, -1488) }
            }
        }
    }
}

-- 4 cụm bãi quái chính trên Đảo Bánh (Cake Island - Sea 3)
local CakeIslandSpawnHubs = {
    CFrame.new(-2374, 37, -12125), -- Bãi 1: Cookie Crafter
    CFrame.new(-1598, 43, -12244), -- Bãi 2: Cake Guard
    CFrame.new(-1887, 77, -12998), -- Bãi 3: Baking Staff
    CFrame.new(-2216, 82, -12869)  -- Bãi 4: Head Baker
}
local CakeIslandAllMobs = { "Cookie Crafter", "Cake Guard", "Baking Staff", "Head Baker" }
local CakeIslandBosses  = { "Dough King", "Cake Prince", "Katakuri", "Hoàng Tử Bột", "Hoàng Tử Bánh", "Vua Bột" }
local CakeQueenBosses   = { "Cake Queen", "Nữ Hoàng Bánh", "Island Empress" }

-- 4 cụm bãi quái trên Đảo Cacao (Chocolate Land - Sea 3) & Tọa độ bay lên trời an toàn khi bật Tộc V4
local CocoaIslandSpawnHubs = {
    CFrame.new(-21, 80, -12352),  -- Bãi 1: Cocoa Warrior
    CFrame.new(582, 77, -12463),  -- Bãi 2: Chocolate Bar Battler
    CFrame.new(165, 76, -12600),  -- Bãi 3: Sweet Thief
    CFrame.new(134, 77, -12876)   -- Bãi 4: Candy Rebel
}
local CocoaIslandAllMobs = { "Cocoa Warrior", "Chocolate Bar Battler", "Sweet Thief", "Candy Rebel" }
local CocoaIslandSkySafeCFrame = CFrame.new(165, 310, -12550)

local MasteryGrindSpots = {
    [1] = { Mobs = { "Galley Pirate", "Galley Captain" }, WaitCFrame = CFrame.new(5551, 78, 3930) },
    [2] = { Mobs = { "Sea Soldier", "Water Fighter" },    WaitCFrame = CFrame.new(-3180, 170, -10150) },
    [3] = { Mobs = CakeIslandAllMobs,                     WaitCFrame = CakeIslandSpawnHubs }
}

isMobAlive = function(mob)
    if not mob or not mob.Parent then return false, nil, nil end
    local blkUntil = State.GhostMobBlacklist and State.GhostMobBlacklist[mob]
    if blkUntil then
        if os.clock() < blkUntil then
            return false, nil, nil
        else
            State.GhostMobBlacklist[mob] = nil
        end
    end
    local mRoot = mob:FindFirstChild("HumanoidRootPart")
    local mHum = mob:FindFirstChildOfClass("Humanoid")
    if not mRoot or not mHum or mHum.Health <= 0 then return false, nil, nil end
    if mRoot.Position.Y < -650 or (CurrentSea ~= 3 and mRoot.Position.Y < -80) then return false, nil, nil end

    local isDead = false
    pcall(function()
        if mHum.GetState then
            local st = mHum:GetState()
            if st == Enum.HumanoidStateType.Dead or st == 15 then
                isDead = true
            end
        end
        if mob.GetAttribute and mob:GetAttribute("Dead") == true then
            isDead = true
        end
    end)
    if isDead or mHum:FindFirstChild("Died") then
        return false, nil, nil
    end

    -- Khi quái chết trong Blox Fruits, phần đầu/thân mờ dần (Transparency >= 0.99) trước khi Server xóa Model
    local mHead = mob:FindFirstChild("Head")
    if mHead and (mHead.Transparency or 0) >= 0.99 then
        return false, nil, nil
    end

    return true, mRoot, mHum
end

local function findBestMob(mobNames, fallbackAreaCFrame, isBossSearch)
    local root = getCharacterRoot()
    local enemies = workspace:FindFirstChild("Enemies")
    local bestMob, bestRoot, bestDist = nil, nil, math.huge

    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            if isMobMatchingList(mob.Name, mobNames) then
                local alive, mRoot = isMobAlive(mob)
                if alive and mRoot then
                    local d = root and (mRoot.Position - root.Position).Magnitude or 0
                    if d < bestDist then
                        bestDist = d
                        bestMob = mob
                        bestRoot = mRoot
                    end
                end
            end
        end

        -- Dự phòng: Nếu tên quái bị dịch sang ngôn ngữ khác (VD: tiếng Việt), quét mọi quái thường sống trong bán kính 280 studs quanh các bãi chờ
        if not bestMob and fallbackAreaCFrame and not isBossSearch then
            local spots = (type(fallbackAreaCFrame) == "table" and fallbackAreaCFrame.Position == nil) and fallbackAreaCFrame or { fallbackAreaCFrame }
            for _, mob in ipairs(enemies:GetChildren()) do
                local alive, mRoot, mHum = isMobAlive(mob)
                if alive and mRoot and mHum and not isBossMob(mob) then
                    for _, sp in ipairs(spots) do
                        if sp and sp.Position and (mRoot.Position - sp.Position).Magnitude <= 280 then
                            local d = root and (mRoot.Position - root.Position).Magnitude or 0
                            if d < bestDist then
                                bestDist = d
                                bestMob = mob
                                bestRoot = mRoot
                            end
                            break
                        end
                    end
                end
            end
        end
    end

    if bestMob and bestRoot then
        return bestMob, bestRoot, true
    end

    -- Đối với Boss (isBossSearch == true): luôn lấy từ ReplicatedStorage để bay vào cổng gương / bãi Boss!
    -- Đối với quái thường: chỉ lấy tọa độ định hướng từ ReplicatedStorage khi nhân vật còn ở xa (> 180 studs) VÀ không có tọa độ bãi chờ fallbackAreaCFrame!
    for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
        if obj:IsA("Model") and isMobMatchingList(obj.Name, mobNames) then
            local alive, mRoot = isMobAlive(obj)
            if alive and mRoot and mRoot.Position.Magnitude > 50 then
                local distFromPlayer = root and (mRoot.Position - root.Position).Magnitude or 9999
                if isBossSearch or (not fallbackAreaCFrame and distFromPlayer > 180) then
                    return obj, mRoot, false
                end
            end
        end
    end

    return nil, nil, false
end

local function engageMobGroup(mobNames, waitCFrame, weaponOverride, statusPrefix, allowAutoHopOnEmpty)
    State.CurrentMonFilter = mobNames
    local groupKey = table.concat(mobNames, "|")
    enableBusoHaki()
    executeRaceAbilities()
    equipWeapon(weaponOverride)

    local locked = State.LockedMob
    local alive, lRoot, lHum = isMobAlive(locked)

    if not alive or not isMobMatchingList(locked.Name, mobNames) then
        local mob, mobRoot, inWorkspace = findBestMob(mobNames, waitCFrame)
        if mob and mobRoot then
            State.LastMobSeenClock = os.clock()
            State.ArrivedAtSpawnClock = nil
            if inWorkspace then
                State.LockedMob = mob
                locked = mob
                lRoot = mobRoot
                lHum = mob:FindFirstChildOfClass("Humanoid")
                State.PosMon = toFlatCFrame(mobRoot.CFrame, 0)
                State.PosMonGroupKey = groupKey
            else
                State.LockedMob = nil
                State.PosMon = nil
                if updateStatusUI then
                    updateStatusUI(statusPrefix .. " -> Đang bay tới: " .. mob.Name, Color3.fromRGB(135, 205, 255))
                end
                moveToTarget(toFlatCFrame(mobRoot.CFrame, Config.FarmDistance))
                return
            end
        else
            State.LockedMob = nil
            State.PosMon = nil

            local spawnPoints = getEnemySpawnPoints(mobNames, waitCFrame)
            if State.SpawnPointIndex > #spawnPoints or State.SpawnPointIndex < 1 then
                State.SpawnPointIndex = 1
            end
            local patrolCFrame = spawnPoints[State.SpawnPointIndex] or (type(waitCFrame) == "table" and waitCFrame[1]) or waitCFrame
            local targetFlightCF = toFlatCFrame(patrolCFrame, Config.FarmDistance)
            local root = getCharacterRoot()
            local distToSpawn = root and (root.Position - targetFlightCF.Position).Magnitude or 9999

            -- Chỉ tính thời gian trống bãi và chỉ đổi điểm tuần tra SAU KHI đã bay tới bãi (<= 30 studs)!
            if distToSpawn <= 30 then
                if not State.ArrivedAtSpawnClock then
                    State.ArrivedAtSpawnClock = os.clock()
                elseif #spawnPoints > 1 and (os.clock() - State.ArrivedAtSpawnClock) >= 1.8 then
                    State.SpawnPointIndex = (State.SpawnPointIndex % #spawnPoints) + 1
                    State.ArrivedAtSpawnClock = nil
                    patrolCFrame = spawnPoints[State.SpawnPointIndex]
                    targetFlightCF = toFlatCFrame(patrolCFrame, Config.FarmDistance)
                end

                local elapsed = os.clock() - State.LastMobSeenClock
                if allowAutoHopOnEmpty and Config.AutoHopWhenEmpty and elapsed >= Config.EmptyMobTimeout then
                    State.LastMobSeenClock = os.clock()
                    local smartMode = "LowPlayers"
                    hopToServer(smartMode, "Hết quái quá " .. Config.EmptyMobTimeout .. "s")
                    return
                end
            else
                -- Đang trên đường bay tới đảo -> giữ mới bộ đếm để không tự Hop khi đang bay xa
                State.ArrivedAtSpawnClock = nil
                State.LastMobSeenClock = os.clock()
            end

            if updateStatusUI then
                updateStatusUI(
                    string.format("%s -> Đang bay tới bãi quái #%d (%dm)", statusPrefix, State.SpawnPointIndex, math.floor(distToSpawn)),
                    Color3.fromRGB(255, 215, 90)
                )
            end
            moveToTarget(targetFlightCF)
            return
        end
    end

    -- Đối với Boss: cập nhật vị trí thực tế của Boss ở MỌI KHUNG HÌNH (0 độ trễ)!
    -- Đối với quái thường: cập nhật khi lệch > 16 studs để giữ cố định mỏ neo gom quái
    local fightingBoss = isBossMob(locked)
    if lRoot and (fightingBoss or not State.PosMon or State.PosMonGroupKey ~= groupKey or (lRoot.Position - State.PosMon.Position).Magnitude > 16) then
        State.PosMon = toFlatCFrame(lRoot.CFrame, 0)
        State.PosMonGroupKey = groupKey
    end

    -- Theo dõi sát thương thực tế trên mục tiêu đang khóa:
    -- + Sau 3.5s máu không giảm: tự làm mới trang bị vũ khí (chống kẹt CombatFramework sau khi chết).
    -- + Sau 10.0s (đối với quái thường) máu vẫn đứng im không thể đánh trúng -> Xác định là NPC ẢO (xác quái kẹt), đưa vào danh sách đen 30s & chuyển sang quái khác ngay!
    if lHum and lRoot and locked then
        local root = getCharacterRoot()
        if root and (root.Position - lRoot.Position).Magnitude <= 65 then
            if (not fightingBoss and State.LastLockedMobRef ~= locked) or State.LastBossHealth ~= lHum.Health then
                State.LastLockedMobRef = locked
                State.LastBossHealth = lHum.Health
                State.LastBossDamageClock = os.clock()
                State.ReequippedForStaleMob = false
            else
                local noDmgElapsed = os.clock() - (State.LastBossDamageClock or 0)
                if noDmgElapsed >= 3.5 and (fightingBoss or not State.ReequippedForStaleMob) then
                    if fightingBoss then State.LastBossDamageClock = os.clock() end
                    State.ReequippedForStaleMob = true
                    local char = LocalPlayer.Character
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if hum then
                        pcall(function() hum:UnequipTools() end)
                        task.wait(0.05)
                        equipWeapon(weaponOverride)
                    end
                elseif not fightingBoss and noDmgElapsed >= 7.5 then
                    local hasOtherLiveMob = false
                    local enemiesFolder = workspace:FindFirstChild("Enemies")
                    if enemiesFolder then
                        for _, otherMob in ipairs(enemiesFolder:GetChildren()) do
                            if otherMob ~= locked and isMobMatchingList(otherMob.Name, mobNames) and isMobAlive(otherMob) then
                                hasOtherLiveMob = true
                                break
                            end
                        end
                    end
                    if hasOtherLiveMob or noDmgElapsed >= 20.0 then
                        State.GhostMobBlacklist[locked] = os.clock() + 30.0
                        State.LockedMob = nil
                        State.PosMon = nil
                        State.LastLockedMobRef = nil
                        State.ReequippedForStaleMob = false
                        return
                    end
                end
            end
        end
    end

    if State.PosMon then
        State.LastMobSeenClock = os.clock()
        if State.QuestLatchUntilClock and (State.QuestLatchUntilClock - os.clock()) < 10.0 and not State.QuestGuiWasVisible then
            State.QuestLatchUntilClock = os.clock() + 20.0
        end
        if updateStatusUI then
            local hpStr = (lHum and lHum.Health) and (" [HP: " .. tostring(math.floor(lHum.Health)) .. "]") or ""
            updateStatusUI(statusPrefix .. " -> ⚔️ Đang đánh: " .. tostring(locked and locked.Name or mobNames[1]) .. hpStr, Color3.fromRGB(110, 255, 155))
        end
        local hpStalled = (os.clock() - (State.LastBossDamageClock or 0)) >= 1.0
        local attackY = hpStalled and 8 or math.min(Config.FarmDistance or 14, 11)
        moveToTarget(toFlatCFrame(State.PosMon, attackY))
        local root = getCharacterRoot()
        if root and lRoot and (root.Position - lRoot.Position).Magnitude <= 85 then
            if Config.FastAttack then
                pcall(executeFastAttack)
            else
                local held = isHoldingValidWeapon(LocalPlayer.Character)
                if held and (os.clock() - (State.LastToolActivateClock or 0)) >= 0.2 then
                    State.LastToolActivateClock = os.clock()
                    pcall(function() held:Activate() end)
                end
            end
        end
    end
end

-- ============================================================================
-- TÍNH NĂNG ẨN RIÊNG CHO AUTO FARM LEVEL: TỰ ĐỘNG LÀM NHIỆM VỤ QUA SEA 2 & SEA 3
-- (Chỉ chạy ngầm khi đang bật Auto Farm Level; nộp Trevor CHỈ dùng Quake / Love / Creation!)
-- ============================================================================
State.SeaProgressSystem = {}

function State.SeaProgressSystem.findAllowedTrevorFruitInInventory()
    -- DANH SÁCH TRẮNG TUYỆT ĐỐI: CHỈ lấy Quake, Love hoặc Creation — TUYỆT ĐỐI KHÔNG lấy bất kỳ trái nào khác!
    local allowedExact = {
        ["quake-quake"]       = "Quake-Quake",
        ["love-love"]         = "Love-Love",
        ["creation-creation"] = "Creation-Creation",
        ["quake"]             = "Quake-Quake",
        ["love"]              = "Love-Love",
        ["creation"]          = "Creation-Creation"
    }

    -- 1. Kiểm tra trước trong Backpack / Character xem đã cầm sẵn 1 trong 3 trái này chưa
    local containers = { LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }
    for _, cont in ipairs(containers) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local nLow = string.lower(tostring(item.Name or ""))
                    local base = string.gsub(nLow, "%s+fruit$", "")
                    if allowedExact[nLow] or allowedExact[base] then
                        return allowedExact[nLow] or allowedExact[base], item, true
                    end
                end
            end
        end
    end

    -- 2. Quét trong kho (getInventory) — CHỈ rút đúng Quake-Quake, Love-Love hoặc Creation-Creation
    local ok, inv = pcall(function() return CommF_:InvokeServer("getInventory") end)
    if ok and type(inv) == "table" then
        for _, item in pairs(inv) do
            if type(item) == "table" then
                local rawName = tostring(item.Name or (type(item.details) == "table" and item.details.Name) or "")
                local low = string.lower(rawName)
                local base = string.gsub(low, "%s+fruit$", "")
                if allowedExact[low] or allowedExact[base] then
                    return rawName, nil, false
                end
            end
        end
    end
    return nil, nil, false
end

function State.SeaProgressSystem.tryUnlockAndTravelSea2(playerLv, weaponOverride)
    if CurrentSea ~= 1 or playerLv < 700 then return false end

    local okP, prog = pcall(function() return CommF_:InvokeServer("DressrosaQuestProgress") end)
    if okP and type(prog) == "table" then
        -- Đã tiêu diệt Ice Admiral -> Bay sang Sea 2 ngay!
        if prog.KilledIceAdmiral == true or prog.KilledIceAdmiral == 1 then
            if updateStatusUI then
                updateStatusUI("🌊 [Sea 2] Đã xong nhiệm vụ -> Đang dịch chuyển sang Sea 2...", Color3.fromRGB(88, 166, 255))
            end
            pcall(function() CommF_:InvokeServer("TravelDressrosa") end)
            task.wait(2.5)
            return true
        end

        -- Bước 1: Nói chuyện với Military Detective ở Prison để lấy Key
        if not prog.TalkedDetective then
            local detCF = CFrame.new(4849, 10, 719)
            local root = getCharacterRoot()
            if root and (root.Position - detCF.Position).Magnitude > 22 then
                moveToTarget(detCF)
                if updateStatusUI then
                    updateStatusUI("🌊 [Qua Sea 2] Đang bay tới Military Detective (Prison)...", Color3.fromRGB(88, 166, 255))
                end
                return true
            end
            pcall(function() CommF_:InvokeServer("DressrosaQuestProgress", "Detective") end)
            task.wait(0.4)
            return true
        end

        -- Bước 2: Mở khóa cửa băng tại Frozen Village
        if not prog.UsedKey then
            local doorCF = CFrame.new(1348, 37, -1326)
            local root = getCharacterRoot()
            if root and (root.Position - doorCF.Position).Magnitude > 22 then
                moveToTarget(doorCF)
                if updateStatusUI then
                    updateStatusUI("🌊 [Qua Sea 2] Đang bay tới cửa băng Frozen Village mở khóa...", Color3.fromRGB(88, 166, 255))
                end
                return true
            end
            pcall(function()
                local bp = LocalPlayer:FindFirstChild("Backpack")
                local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                local key = bp and bp:FindFirstChild("Key")
                if key and hum then hum:EquipTool(key) end
                CommF_:InvokeServer("DressrosaQuestProgress", "Dressrosa")
            end)
            task.wait(0.4)
            return true
        end

        -- Bước 3: Tiêu diệt Boss Ice Admiral
        local boss = findBestMob({ "Ice Admiral" }, CFrame.new(1348, 37, -1326), true)
        if boss then
            engageMobGroup({ "Ice Admiral" }, CFrame.new(1348, 37, -1326), weaponOverride or Config.SelectWeapon, "🌊 [Qua Sea 2] Đánh Boss Ice Admiral", false)
            return true
        else
            moveToTarget(CFrame.new(1348, 37, -1326))
            if updateStatusUI then
                updateStatusUI("🌊 [Qua Sea 2] Đang chờ Boss Ice Admiral xuất hiện...", Color3.fromRGB(250, 204, 96))
            end
            return true
        end
    end

    -- Fallback nếu không đọc được bảng tiến trình: thử gọi TravelDressrosa định kỳ mỗi 6s
    if (os.clock() - (State.LastSea2TravelTry or 0)) >= 6.0 then
        State.LastSea2TravelTry = os.clock()
        pcall(function() CommF_:InvokeServer("DressrosaQuestProgress", "Detective") end)
        pcall(function() CommF_:InvokeServer("DressrosaQuestProgress", "Dressrosa") end)
        pcall(function() CommF_:InvokeServer("TravelDressrosa") end)
    end
    return false
end

function State.SeaProgressSystem.tryUnlockAndTravelSea3(playerLv, weaponOverride)
    if CurrentSea ~= 2 or playerLv < 1500 then return false end

    -- Bước 0: Kiểm tra xem đã mở khóa Sea 3 chưa
    local okZ, zProg = pcall(function() return CommF_:InvokeServer("ZQuestProgress", "Check") end)
    if okZ and (zProg == 1 or zProg == true) then
        if updateStatusUI then
            updateStatusUI("🌊 [Sea 3] Đã hoàn thành điều kiện -> Đang sang Sea 3...", Color3.fromRGB(82, 226, 154))
        end
        pcall(function() CommF_:InvokeServer("TravelZou") end)
        task.wait(2.5)
        return true
    end

    -- Nếu đang trong phòng đánh Boss rip_indra (nhiệm vụ qua Sea 3) -> Đánh rip_indra ngay!
    local indraBoss = findBestMob({ "rip_indra" }, CFrame.new(-5359, 424, -2735), true)
    if indraBoss then
        engageMobGroup({ "rip_indra" }, CFrame.new(-5359, 424, -2735), weaponOverride or Config.SelectWeapon, "🌊 [Qua Sea 3] Đang đánh Boss rip_indra", false)
        return true
    end

    -- Bước 1: Hoàn thành nhiệm vụ Bartilo (50 Swan Pirate -> Boss Jeremy -> Giải mã Colosseum)
    local okB, bartiloStep = pcall(function() return CommF_:InvokeServer("BartiloQuestProgress", "Bartilo") end)
    if okB and type(bartiloStep) == "number" and bartiloStep < 3 then
        if bartiloStep == 0 then
            local pGui = LocalPlayer:FindFirstChild("PlayerGui")
            local qFrame = pGui and pGui:FindFirstChild("Main") and pGui.Main:FindFirstChild("Quest")
            if not (qFrame and qFrame.Visible) then
                pcall(function() CommF_:InvokeServer("StartQuest", "BartiloQuest", 1) end)
            end
            engageMobGroup({ "Swan Pirate" }, CFrame.new(1068, 137, 1322), weaponOverride or Config.SelectWeapon, "🌊 [Qua Sea 3] Bartilo: 50 Swan Pirate", false)
            return true
        elseif bartiloStep == 1 then
            local jeremy = findBestMob({ "Jeremy" }, CFrame.new(2099, 449, 749), true)
            if jeremy then
                engageMobGroup({ "Jeremy" }, CFrame.new(2099, 449, 749), weaponOverride or Config.SelectWeapon, "🌊 [Qua Sea 3] Bartilo: Boss Jeremy", false)
                return true
            end
            -- Nếu Jeremy chưa ra -> tiếp tục farm level tạm thay vì đứng chờ
            return false
        elseif bartiloStep == 2 then
            local colCF = CFrame.new(-1836, 48, 1360)
            local root = getCharacterRoot()
            if root and (root.Position - colCF.Position).Magnitude > 25 then
                moveToTarget(colCF)
                if updateStatusUI then
                    updateStatusUI("🌊 [Qua Sea 3] Bartilo: Đang bay tới Colosseum giải mã...", Color3.fromRGB(88, 166, 255))
                end
                return true
            end
            pcall(function() CommF_:InvokeServer("BartiloQuestProgress", "DidPlates") end)
            task.wait(0.5)
            return true
        end
    end

    -- Bước 2: Kiểm tra cửa phòng Swan (Trevor) — CHỈ NỘP TRÁI QUAKE / LOVE / CREATION, KHÔNG LẤY TRÁI KHÁC!
    local okT, trevorState = pcall(function() return CommF_:InvokeServer("TalkTrevor", "1") end)
    if okT and trevorState ~= 0 then
        -- Nếu Trevor chưa được nộp trái 1M+
        if (os.clock() - (State.LastTrevorFruitCheck or 0)) >= 8.0 then
            State.LastTrevorFruitCheck = os.clock()
            local fruitName, heldTool, alreadyHeld = State.SeaProgressSystem.findAllowedTrevorFruitInInventory()
            if fruitName then
                local trevorCF = CFrame.new(-379, 336, 646)
                local root = getCharacterRoot()
                if root and (root.Position - trevorCF.Position).Magnitude > 22 then
                    moveToTarget(trevorCF)
                    if updateStatusUI then
                        updateStatusUI("🌊 [Qua Sea 3] Có trái " .. tostring(fruitName) .. " -> Bay tới Trevor nộp!", Color3.fromRGB(82, 226, 154))
                    end
                    return true
                end
                if not alreadyHeld then
                    pcall(function() CommF_:InvokeServer("LoadFruit", fruitName) end)
                    task.wait(0.35)
                end
                pcall(function()
                    local bp = LocalPlayer:FindFirstChild("Backpack")
                    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    local fTool = heldTool
                    if not fTool and bp then
                        for _, item in ipairs(bp:GetChildren()) do
                            if item:IsA("Tool") then
                                local low = string.lower(item.Name)
                                if string.find(low, "quake", 1, true) or string.find(low, "love", 1, true) or string.find(low, "creation", 1, true) then
                                    fTool = item
                                    break
                                end
                            end
                        end
                    end
                    if fTool and hum then hum:EquipTool(fTool) end
                    CommF_:InvokeServer("TalkTrevor", "1")
                    CommF_:InvokeServer("TalkTrevor", "2")
                    CommF_:InvokeServer("TalkTrevor", "3")
                end)
                task.wait(0.4)
                return true
            end
        end
        -- Nếu chưa có Quake / Love / Creation trong kho -> tuyệt đối KHÔNG đụng trái khác, quay về farm level bình thường!
        return false
    end

    -- Bước 3: Đã mở cửa phòng Swan -> Kiểm tra Don Swan hoặc kích hoạt nhiệm vụ đánh rip_indra (ZQuestProgress: Begin)
    if okZ and zProg == 0 then
        local beginCF = CFrame.new(-1926, 14, 1738)
        local root = getCharacterRoot()
        if root and (root.Position - beginCF.Position).Magnitude > 30 then
            moveToTarget(beginCF)
            if updateStatusUI then
                updateStatusUI("🌊 [Qua Sea 3] Đang bay tới Colosseum bắt đầu đánh rip_indra...", Color3.fromRGB(88, 166, 255))
            end
            return true
        end
        pcall(function() CommF_:InvokeServer("ZQuestProgress", "Begin") end)
        task.wait(0.6)
        return true
    end

    local donSwan = findBestMob({ "Don Swan" }, CFrame.new(2288, 15, 863), true)
    if donSwan then
        local root = getCharacterRoot()
        if root and (root.Position - Vector3.new(2288, 15, 863)).Magnitude > 600 then
            pcall(function() CommF_:InvokeServer("requestEntrance", Vector3.new(2284.91, 15.15, 905.48)) end)
            task.wait(0.35)
        end
        engageMobGroup({ "Don Swan" }, CFrame.new(2288, 15, 863), weaponOverride or Config.SelectWeapon, "🌊 [Qua Sea 3] Đánh Boss Don Swan", false)
        return true
    end

    return false
end

local function executeLevelFarmStep(weaponOverride, customBanner)
    if updateDashboardUI then pcall(updateDashboardUI) end
    local root, hum = getCharacterRoot()
    if not root or not hum then return end

    local qInfo, playerLv = getQuestForPlayer()

    -- Tính năng ẩn dành riêng cho Auto Farm Level: Tự động làm nhiệm vụ & chuyển sang Sea 2 (Lv 700+) / Sea 3 (Lv 1500+)
    if Config.AutoFarmLevel and not customBanner then
        if CurrentSea == 1 and playerLv >= 700 then
            if State.SeaProgressSystem.tryUnlockAndTravelSea2(playerLv, weaponOverride) then
                return
            end
        elseif CurrentSea == 2 and playerLv >= 1500 then
            if State.SeaProgressSystem.tryUnlockAndTravelSea3(playerLv, weaponOverride) then
                return
            end
        end
    end
    local hasQuest, isQuestValid = checkQuestStatus(qInfo)

    if hasQuest and not isQuestValid then
        stopTween()
        State.PosMon = nil
        State.LockedMob = nil
        State.LastAcceptedQuestName = nil
        State.QuestLatchUntilClock = nil
        State.QuestGuiWasVisible = false
        pcall(function() CommF_:InvokeServer("AbandonQuest") end)
        task.wait(0.3)
        return
    end

    -- Nếu bãi farm thuộc khu vực biệt lập (Đảo Người Cá Sea 1, Upper Skylands Sea 1, Cursed Ship Sea 2)
    -- -> Tự động đi qua xoáy nước / requestEntrance thay vì bay xuyên biển hàng chục ngàn studs!
    if qInfo.EntranceVec and State.enterSpotPortalIfNeeded then
        if not State.enterSpotPortalIfNeeded(qInfo) then
            return
        end
    end

    if not hasQuest then
        State.PosMon = nil
        State.LockedMob = nil
        local npcTargetCF = toFlatCFrame(qInfo.QPos, 2)
        local distToNpc = (root.Position - npcTargetCF.Position).Magnitude
        if updateStatusUI then
            updateStatusUI(string.format("📜 [Lv.%d] Đang bay tới NPC (%dm): %s", playerLv, math.floor(distToNpc), qInfo.Mon), Color3.fromRGB(255, 215, 85))
        end

        moveToTarget(npcTargetCF)

        -- Chỉ nhận nhiệm vụ khi đã bay đến gần NPC (<= 24 studs) và có cooldown 3.5s chống spam nhận nhiệm vụ liên tục
        if distToNpc <= 24 then
            if not State.LastQuestAcceptClock or (os.clock() - State.LastQuestAcceptClock) >= 3.5 then
                State.LastQuestAcceptClock = os.clock()
                pcall(function()
                    CommF_:InvokeServer("StartQuest", qInfo.QName, qInfo.QId)
                end)
                task.wait(0.25)
            end
            State.LastAcceptedQuestName = qInfo.QName
            State.LastAcceptedQuestId = qInfo.QId
            State.QuestLatchUntilClock = os.clock() + 45.0
            State.LastMobSeenClock = os.clock()
            State.SpawnPointIndex = 1
            State.ArrivedAtSpawnClock = nil
        else
            return
        end
    end

    local targetMons = qInfo.AltMons or { qInfo.Mon }
    local banner = customBanner or string.format("🔥 [Lv.%d] Farm %s", playerLv, qInfo.Mon)
    engageMobGroup(targetMons, qInfo.MPos, weaponOverride or Config.SelectWeapon, banner, true)
end

-- ============================================================================
-- 8. XỬ LÝ MỞ KHÓA VÕ V2 & CHU TRÌNH AUTO GODHUMAN
-- ============================================================================
local function findCurrentOwnedStyleEntry()
    local fallbackEntry, fallbackTool = nil, nil
    for _, entry in ipairs(FightingStylePipeline) do
        local tool = findStyleToolInPlayer(entry)
        if tool then
            if not fallbackEntry then
                fallbackEntry, fallbackTool = entry, tool
            end
            local mas = getCachedMastery(entry) or 0
            if mas < entry.TargetMastery then
                return entry, tool
            end
        end
    end
    return fallbackEntry, fallbackTool
end

function State.readToolMasterySafe(tool)
    if not tool then return 1 end
    local lvlObj = tool:FindFirstChild("Level")
    if lvlObj and tonumber(lvlObj.Value) then
        return tonumber(lvlObj.Value)
    end
    return 1
end

local function tryBuyAndCheckStyle(styleEntry)
    local existing = findStyleToolInPlayer(styleEntry)
    if existing then
        local lvl = State.readToolMasterySafe(existing)
        recordStyleMastery(styleEntry, lvl)
        return true
    end

    local prevMelee = findAnyMeleeToolInPlayer()
    local prevMeleeName = prevMelee and prevMelee.Name or nil
    local buyResponse = nil

    if updateStatusUI then
        updateStatusUI("🔍 Đang kiểm tra / mua võ: " .. tostring(styleEntry.ToolName) .. "...", Color3.fromRGB(160, 225, 255))
    end

    if styleEntry.BuyFunc then
        buyResponse = styleEntry.BuyFunc()
    elseif styleEntry.BuyArgs then
        local ok, res = pcall(function()
            return CommF_:InvokeServer(unpackFn(styleEntry.BuyArgs))
        end)
        if ok then buyResponse = res end
    end

    for _ = 1, 6 do
        task.wait(0.2)
        local afterBuy = findStyleToolInPlayer(styleEntry)
        if afterBuy then
            local lvl = State.readToolMasterySafe(afterBuy)
            recordStyleMastery(styleEntry, lvl)
            return true
        end

        local currentMelee = findAnyMeleeToolInPlayer()
        if currentMelee and ((not prevMelee) or (prevMeleeName and currentMelee.Name ~= prevMeleeName)) then
            local lvl = State.readToolMasterySafe(currentMelee)
            recordStyleMastery(styleEntry, lvl)
            return true
        end
    end

    -- Chỉ xác nhận theo buyResponse khi thực sự đã đổi sang võ mới hoặc tìm thấy tool khớp tên
    local finalCheck = findStyleToolInPlayer(styleEntry)
    if finalCheck then
        recordStyleMastery(styleEntry, State.readToolMasterySafe(finalCheck))
        return true
    end
    if buyResponse == 1 or buyResponse == true then
        local currentMelee = findAnyMeleeToolInPlayer()
        if currentMelee and (not prevMeleeName or currentMelee.Name ~= prevMeleeName) then
            recordStyleMastery(styleEntry, State.readToolMasterySafe(currentMelee))
            return true
        end
    end

    return false
end

-- Hàm độc lập #2: Tự động triệu hồi Katakuri (Cake Prince / Dough King) qua CakePrinceSpawner
local function trySummonKataPortal(intervalSec)
    if CurrentSea ~= 3 then return end
    local cooldown = intervalSec or 2.0
    if (os.clock() - (State.LastCakeSpawnerClock or 0)) >= cooldown then
        State.LastCakeSpawnerClock = os.clock()
        pcall(function()
            local r1 = CommF_:InvokeServer("CakePrinceSpawner", true)
            local r2 = CommF_:InvokeServer("CakePrinceSpawner")
            local msg = tostring(r1 or r2 or "")
            local rem = string.match(msg, "(%d+)")
            if rem then
                State.KataRemainingMobs = tonumber(rem)
            end
        end)
    end
end

-- Hàm hỗ trợ: Kiểm tra Boss Katakuri (Cake Prince / Dough King / Hoàng Tử Bột)
-- Tự động bay qua Cổng Gương (workspace.Map.CakeLoaf.BigMirror.Other) cả khi mới mở cổng LẪN SAU KHI CHẾT HỒI SINH (kể cả khi Boss vẫn còn lưu trong workspace.Enemies)!
local function enterMirrorOrFightKataBoss(weaponToUse, bannerText)
    local cakeBoss, bossRoot, bossInWorkspace = findBestMob(CakeIslandBosses, nil, true)
    if not cakeBoss or not bossRoot then
        return false
    end

    local root = getCharacterRoot()
    local distToBoss = root and (root.Position - bossRoot.Position).Magnitude or 9999

    -- Nếu vừa chết hồi sinh (NeedsMirrorPortalEntry) hoặc đang ở ngoài đảo chính cách xa phòng gương (> 420 studs) hoặc Boss chưa tải vào workspace:
    -- Bắt buộc phải bay chạm vào Cổng Gương (BigMirror.Other) để Server đưa vào trong chiều không gian gương (nếu bay thẳng xuyên tường sẽ bị lỗi đứng nhìn không gây sát thương!)
    if not bossInWorkspace or State.NeedsMirrorPortalEntry or distToBoss > 420 then
        local mirrorPortal = nil
        pcall(function()
            mirrorPortal = workspace.Map.CakeLoaf.BigMirror.Other
        end)
        if mirrorPortal and mirrorPortal:IsA("BasePart") then
            local distToPortal = root and (root.Position - mirrorPortal.Position).Magnitude or 9999
            if distToPortal <= 20 then
                -- Kích hoạt chạm Cổng Gương (firetouchinterest + giữ vị trí chạm 0.4s để Server đưa vào phòng Boss chắc chắn 100%)
                pcall(function()
                    if firetouchinterest and root then
                        firetouchinterest(root, mirrorPortal, 0)
                        firetouchinterest(root, mirrorPortal, 1)
                    end
                end)
                if not State.PortalTouchedClock then
                    State.PortalTouchedClock = os.clock()
                    moveToTarget(mirrorPortal.CFrame)
                    return true
                elseif (os.clock() - State.PortalTouchedClock) >= 0.3 then
                    State.PortalTouchedClock = nil
                    State.NeedsMirrorPortalEntry = false
                else
                    moveToTarget(mirrorPortal.CFrame)
                    return true
                end
            else
                State.PortalTouchedClock = nil
                State.LockedMob = nil
                State.PosMon = nil
                if updateStatusUI then
                    updateStatusUI("🌀 Đang bay qua Cổng Gương để vào phòng đánh " .. tostring(cakeBoss.Name) .. "!", Color3.fromRGB(255, 195, 90))
                end
                moveToTarget(mirrorPortal.CFrame)
                return true
            end
        else
            State.NeedsMirrorPortalEntry = false
        end
    end

    engageMobGroup(
        CakeIslandBosses,
        CFrame.new(-2077, 252, -12373),
        weaponToUse,
        bannerText or ("👑 Đang đánh Kata (" .. tostring(cakeBoss.Name) .. ")"),
        false
    )
    return true
end

function State.canTravelToSea(targetSea)
    if CurrentSea == targetSea then return true end
    local lv = 1
    pcall(function() lv = tonumber(LocalPlayer.Data.Level.Value) or 1 end)
    if targetSea == 1 then return true end
    if targetSea == 2 then
        if lv < 700 then return false end
        if CurrentSea >= 2 then return true end
        local okP, prog = pcall(function() return CommF_:InvokeServer("DressrosaQuestProgress") end)
        return okP and type(prog) == "table" and (prog.KilledIceAdmiral == true or prog.KilledIceAdmiral == 1)
    end
    if targetSea == 3 then
        if lv < 1500 then return false end
        local okZ, zProg = pcall(function() return CommF_:InvokeServer("ZQuestProgress", "Check") end)
        return okZ and (zProg == 1 or zProg == true)
    end
    return false
end

-- Hàm cày Mastery thông minh: Ở Sea 3 -> Đảo Bánh + Cake Prince; ở Sea 1/2 chưa mở Sea 3 -> tự cày Level + Mastery ngay tại Sea hiện tại (không bao giờ treo gọi TravelZou!)
local function farmCakeIslandMastery(styleEntry, currentMas)
    if CurrentSea ~= 3 then
        if State.canTravelToSea(3) then
            travelToSea(3)
            return
        end
        -- Chưa đủ cấp / chưa mở Sea 3 -> Vừa cày Level (lên 1500) vừa cày Mastery bằng đúng môn võ đang cần!
        executeLevelFarmStep(
            styleEntry.ToolName,
            string.format("👑 Cày Mastery + Lv [%s: %d/%d]", styleEntry.ToolName, currentMas, styleEntry.TargetMastery)
        )
        return
    end

    -- 1. Tự động triệu hồi Boss Cake Prince mỗi 3.5 giây (khi đủ 500 quái sẽ tự mở cổng)
    trySummonKataPortal(3.5)

    -- 2. Nếu Boss Cake Prince hoặc Dough King xuất hiện -> Bay vào Cổng Gương / đánh Boss ngay lập tức
    if enterMirrorOrFightKataBoss(styleEntry.ToolName, string.format("👑 Săn Boss Đảo Bánh [%s: %d/%d]", styleEntry.ToolName, currentMas, styleEntry.TargetMastery)) then
        return
    end

    -- 3. KHÔNG nhận nhiệm vụ -> Bay thẳng tới 4 cụm bãi quái Đảo Bánh, gom quái và đánh liên tục
    engageMobGroup(
        CakeIslandAllMobs,
        CakeIslandSpawnHubs,
        styleEntry.ToolName,
        string.format("🍰 Đảo Bánh [%s: %d/%d]", styleEntry.ToolName, currentMas, styleEntry.TargetMastery),
        true
    )
end

local function handleSpecialStyleUnlock(styleEntry)
    local uType = styleEntry.UnlockQuest

    if uType == "DeathStepKey" then
        if CurrentSea ~= 2 then travelToSea(2); return end
        refreshInventoryCounts()
        if State.InventoryCounts["Library Key"] > 0 then
            local libCF = CFrame.new(6373, 296, -6839)
            local root = getCharacterRoot()
            if updateStatusUI then
                updateStatusUI("🔑 Đã có Library Key -> Đang bay tới cửa Thư Viện học Death Step!", Color3.fromRGB(110, 255, 160))
            end
            moveToTarget(libCF)
            if root and (root.Position - libCF.Position).Magnitude <= 25 then
                -- Trang bị Library Key để mở khóa cửa phòng Phoebus / Death Step nếu có trong Balo
                pcall(function()
                    local bp = LocalPlayer:FindFirstChild("Backpack")
                    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    local keyTool = bp and (bp:FindFirstChild("Library Key") or bp:FindFirstChild("Chìa Khóa Thư Viện"))
                    if keyTool and hum then hum:EquipTool(keyTool) end
                end)
                pcall(function() CommF_:InvokeServer("BuyDeathStep", true) end)
                pcall(function() CommF_:InvokeServer("BuyDeathStep") end)
            end
            return
        end
        local boss = findBestMob({ "Awakened Ice Admiral" })
        if boss then
            engageMobGroup({ "Awakened Ice Admiral" }, CFrame.new(5668, 28, -6484), "Melee", "🔑 Săn Awakened Ice Admiral", true)
        elseif Config.AutoHopWhenEmpty and (os.clock() - (State.ScriptStartClock or 0)) >= 4.0 then
            hopToServer("LowPlayers", "Tìm Boss Awakened Ice Admiral")
        else
            moveToTarget(CFrame.new(5668, 28, -6484))
        end

    elseif uType == "SharkmanKey" then
        if CurrentSea ~= 2 then travelToSea(2); return end
        refreshInventoryCounts()
        if State.InventoryCounts["Water Key"] > 0 then
            local daigrockCF = CFrame.new(-2604, 239, -10315)
            local root = getCharacterRoot()
            local dist = root and (root.Position - daigrockCF.Position).Magnitude or 9999
            if updateStatusUI then
                updateStatusUI(string.format("🔑 Đã có Water Key -> Bay tới Daigrock học Sharkman (%dm)!", math.floor(dist)), Color3.fromRGB(110, 255, 160))
            end
            moveToTarget(daigrockCF)
            if dist <= 28 then
                pcall(function()
                    local bp = LocalPlayer:FindFirstChild("Backpack")
                    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    local keyTool = bp and (bp:FindFirstChild("Water Key") or bp:FindFirstChild("Chìa Khóa Nước"))
                    if keyTool and hum then hum:EquipTool(keyTool) end
                end)
                pcall(function() CommF_:InvokeServer("BuySharkmanKarate", true) end)
                pcall(function() CommF_:InvokeServer("BuySharkmanKarate") end)
                local bought = findStyleToolInPlayer(styleEntry)
                if bought then
                    recordStyleMastery(styleEntry, State.readToolMasterySafe(bought))
                end
            end
            return
        end
        local boss = findBestMob({ "Tide Keeper" })
        if boss then
            engageMobGroup({ "Tide Keeper" }, CFrame.new(-3570, 123, -11555), "Melee", "🔑 Săn Tide Keeper", true)
        elseif Config.AutoHopWhenEmpty and (os.clock() - (State.ScriptStartClock or 0)) >= 4.0 then
            hopToServer("LowPlayers", "Tìm Boss Tide Keeper")
        else
            moveToTarget(CFrame.new(-3570, 123, -11555))
        end

    elseif uType == "ElectricClawHero" then
        if CurrentSea ~= 3 then
            if State.canTravelToSea(3) then travelToSea(3); return end
            executeLevelFarmStep("Melee", "⚡ Cần Sea 3 mở Electric Claw -> Đang cày Lv lên 1500")
            return
        end
        local root = getCharacterRoot()
        if not root then return end
        local heroCF = CFrame.new(-10371, 330, -10131)
        local mansionCF = CFrame.new(-12550, 337, -7480)

        -- Giai đoạn 2 của nhiệm vụ Electric Claw: Sau khi đã nhận nhiệm vụ tại Previous Hero,
        -- bay thẳng về Dinh Thự (Mansion) trong 30 giây mà KHÔNG bị kéo ngược lại heroCF!
        if State.ElectricClawQuestUntil and os.clock() < State.ElectricClawQuestUntil then
            local distToMansion = (root.Position - mansionCF.Position).Magnitude
            if updateStatusUI then
                updateStatusUI(string.format("⚡ Đang bay về Mansion hoàn thành Electric Claw (%dm)...", math.floor(distToMansion)), Color3.fromRGB(115, 255, 170))
            end
            moveToTarget(mansionCF)
            if distToMansion <= 25 then
                pcall(function() CommF_:InvokeServer("BuyElectricClaw") end)
                local bought = findStyleToolInPlayer(styleEntry)
                if bought then
                    State.ElectricClawQuestUntil = nil
                    local lvl = (bought:FindFirstChild("Level") and tonumber(bought.Level.Value)) or 1
                    recordStyleMastery(styleEntry, lvl)
                end
            end
            return
        end

        if updateStatusUI then
            updateStatusUI("⚡ Đang bay tới Previous Hero nhận nhiệm vụ Electric Claw...", Color3.fromRGB(130, 210, 255))
        end
        moveToTarget(heroCF)
        if (root.Position - heroCF.Position).Magnitude <= 22 then
            pcall(function() CommF_:InvokeServer("BuyElectricClaw", "Start") end)
            State.ElectricClawQuestUntil = os.clock() + 30.0
            moveToTarget(mansionCF)
        end

    elseif uType == "DragonTalonEssence" then
        if CurrentSea ~= 3 then
            if State.canTravelToSea(3) then travelToSea(3); return end
            executeLevelFarmStep("Melee", "🔥 Cần Sea 3 mở Dragon Talon -> Đang cày Lv lên 1500")
            return
        end
        refreshInventoryCounts()

        -- 1. Nếu đã có Fire Essence -> Bay thẳng lên gặp Uzoth trên đỉnh tháp Haunted Castle để nộp & học Dragon Talon!
        if State.InventoryCounts["Fire Essence"] > 0 then
            local uzothCF = CFrame.new(5661, 1211, 865)
            local root = getCharacterRoot()
            local dist = root and (root.Position - uzothCF.Position).Magnitude or 9999
            if updateStatusUI then
                updateStatusUI(string.format("🔥 Đã có Fire Essence -> Bay lên gặp Uzoth học Dragon Talon (%dm)!", math.floor(dist)), Color3.fromRGB(110, 255, 160))
            end
            moveToTarget(uzothCF)
            if dist <= 28 then
                pcall(function()
                    local bp = LocalPlayer:FindFirstChild("Backpack")
                    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    local essTool = bp and (bp:FindFirstChild("Fire Essence") or bp:FindFirstChild("Tinh Hoa Lửa"))
                    if essTool and hum then hum:EquipTool(essTool) end
                end)
                pcall(function() CommF_:InvokeServer("BuyDragonTalon", true) end)
                pcall(function() CommF_:InvokeServer("BuyDragonTalon") end)
                local boughtTool = findStyleToolInPlayer(styleEntry)
                if boughtTool then
                    recordStyleMastery(styleEntry, State.readToolMasterySafe(boughtTool))
                end
            end
            return
        end

        -- 2. Thử kiểm tra xem tài khoản đã từng nộp Fire Essence trước đó chưa (chỉ gọi mỗi 6s để tránh spam)
        if (os.clock() - (State.LastUzothCheckClock or 0)) >= 6.0 then
            State.LastUzothCheckClock = os.clock()
            local prevMelee = findAnyMeleeToolInPlayer()
            local prevName = prevMelee and prevMelee.Name or nil
            pcall(function() CommF_:InvokeServer("BuyDragonTalon", true) end)
            pcall(function() CommF_:InvokeServer("BuyDragonTalon") end)
            local boughtTool = findStyleToolInPlayer(styleEntry)
            if boughtTool and (not prevName or boughtTool.Name ~= prevName) then
                recordStyleMastery(styleEntry, State.readToolMasterySafe(boughtTool))
                return
            end
        end

        -- 3. Tự động Random Xương tại Death King mỗi 1.5s khi đang cày Bones
        if (os.clock() - (State.LastBonesRollClock or 0)) >= 1.5 then
            State.LastBonesRollClock = os.clock()
            pcall(function()
                CommF_:InvokeServer("Bones", "Buy", 1, 1)
            end)
        end

        -- 3. Tuần tra & đánh cả 4 bãi quái Lâu Đài Bóng Đêm (Haunted Castle) để cày Xương liên tục
        local hauntedHubs = {
            CFrame.new(-9505, 172, 6158), -- Demonic Soul
            CFrame.new(-8763, 165, 6159), -- Reborn Skeleton
            CFrame.new(-10144, 138, 5838),-- Living Zombie
            CFrame.new(-9582, 6, 6205)    -- Posessed Mummy
        }
        engageMobGroup(
            { "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy" },
            hauntedHubs,
            "Melee",
            string.format("🦴 Cày Xương (%d) & Auto Random Fire Essence", State.InventoryCounts["Bones"] or 0),
            true
        )
    end
end

local function enterSpotPortalIfNeeded(spot)
    local function findDynamicSpotPortal(s)
        local portalObj = nil
        local portalCF = s.PortalFlyCFrame
        pcall(function()
            local map = workspace:FindFirstChild("Map")
            if map then
                local tpSpawn = map:FindFirstChild("TeleportSpawn")
                local ep = tpSpawn and tpSpawn:FindFirstChild("EntrancePoint")
                if ep and ep:IsA("BasePart") then
                    portalObj = ep
                    portalCF = ep.CFrame
                    return
                end
                local wp = map:FindFirstChild("Whirlpool") or map:FindFirstChild("UnderwaterEntrance")
                if wp then
                    local cf = getObjectCFrame(wp)
                    if cf then
                        portalObj = wp
                        portalCF = cf
                    end
                end
            end
        end)
        return portalCF, portalObj
    end
    if not spot or not spot.EntranceVec then return true end
    local root = getCharacterRoot()
    if not root then return false end

    local minEntranceDist = spot.EntranceDist or 3000
    if (root.Position - spot.EntranceVec).Magnitude <= minEntranceDist then
        return true
    end

    -- Nếu bãi farm có vùng dịch chuyển (VD: Xoáy nước Đảo Người Cá Sea 1 ở 3876, 35, -1939)
    -- -> Bay thẳng vào vùng dịch chuyển đó thay vì bay xuyên biển 61,000 studs!
    if spot.PortalFlyCFrame then
        local portalCF, portalObj = findDynamicSpotPortal(spot)
        if portalCF then
            local distToPortal = (root.Position - portalCF.Position).Magnitude
            moveToTarget(portalCF)
            if distToPortal > 25 then
                if updateStatusUI then
                    updateStatusUI(
                        string.format("🌀 Đang bay vào vùng dịch chuyển Đảo Người Cá (%dm)...", math.floor(distToPortal)),
                        Color3.fromRGB(125, 225, 255)
                    )
                end
                return false
            end

            -- Đã vào trong vùng xoáy nước dịch chuyển (<= 25 studs) -> Chạm cổng & gọi requestEntrance xuống Đảo Người Cá
            if portalObj and portalObj:IsA("BasePart") and firetouchinterest then
                pcall(firetouchinterest, root, portalObj, 0)
                pcall(firetouchinterest, root, portalObj, 1)
            end
            if (os.clock() - (State.LastEntranceRequestClock or 0)) >= 0.8 then
                State.LastEntranceRequestClock = os.clock()
                pcall(function()
                    CommF_:InvokeServer("requestEntrance", spot.EntranceVec)
                end)
                task.wait(0.25)
            end
            root = getCharacterRoot()
            if root and (root.Position - spot.EntranceVec).Magnitude <= minEntranceDist then
                return true
            end
            return false
        end
    end

    if (os.clock() - (State.LastEntranceRequestClock or 0)) >= 1.2 then
        State.LastEntranceRequestClock = os.clock()
        pcall(function()
            CommF_:InvokeServer("requestEntrance", spot.EntranceVec)
        end)
        task.wait(0.25)
    end
    return true
end
State.enterSpotPortalIfNeeded = enterSpotPortalIfNeeded

function State.farmCurrencyForGodhuman(needBeli, needFrags, reasonLabel)
    local beli, frags = State.getPlayerCurrency()
    -- Ưu tiên farm Fragments trước nếu thiếu F (lên Sea 3 Đảo Bánh đánh 500 quái + triệu hồi/đánh Cake Prince: +1,000 Frags + Beli mỗi lượt)
    if needFrags and frags < needFrags then
        if CurrentSea ~= 3 then
            if State.canTravelToSea(3) then
                if updateStatusUI then
                    updateStatusUI(string.format("💎 Thiếu Fragments (%d/%d) cho %s -> Đang sang Sea 3 săn Cake Prince...", frags, needFrags, reasonLabel), Color3.fromRGB(255, 200, 110))
                end
                travelToSea(3)
                return true
            end
            -- Chưa mở Sea 3 -> Cày Level + Beli tại Sea hiện tại để lên Lv 1500 qua Sea 3 thay vì treo!
            executeLevelFarmStep(
                Config.SelectWeapon,
                string.format("💎 Chưa mở Sea 3 -> Cày Lv lên 1500 (%d/%d Frags | %s)", frags, needFrags, reasonLabel)
            )
            return true
        end
        trySummonKataPortal(2.5)
        if enterMirrorOrFightKataBoss(Config.SelectWeapon, string.format("💎 Săn Cake Prince kiếm Frags (%d/%d) | %s", frags, needFrags, reasonLabel)) then
            return true
        end
        engageMobGroup(
            CakeIslandAllMobs,
            CakeIslandSpawnHubs,
            Config.SelectWeapon,
            string.format("💎 Tích quái Đảo Bánh gọi Cake Prince (%d/%d Frags) | %s", frags, needFrags, reasonLabel),
            true
        )
        return true
    end

    -- Nếu thiếu Beli -> Tự động chạy Farm Quest theo Level để kiếm Beli nhanh & ổn định
    if needBeli and beli < needBeli then
        executeLevelFarmStep(
            Config.SelectWeapon,
            string.format("💰 Cày Beli (%s/%s) cho %s", tostring(beli), tostring(needBeli), reasonLabel)
        )
        return true
    end

    return false
end

local function executeGodhumanStep()
    updateMasteryFromEquipped()
    refreshInventoryCounts()
    if updateDashboardUI then pcall(updateDashboardUI) end

    if State.HasGodhuman then
        if Config.AutoFarmLevel then
            executeLevelFarmStep("Melee", "👑 Đã có Godhuman -> Cày Level")
        else
            stopTween()
            State.PosMon = nil
            if updateStatusUI then
                updateStatusUI("🎉 Đã sở hữu võ GODHUMAN thành công!", Color3.fromRGB(100, 255, 140))
            end
        end
        return
    end

    -- Thứ tự ưu tiên kiểm tra các võ ĐANG CÓ (Kiểm tra Võ V2 trước — đặc biệt Dragon Talon V2 đầu tiên — để cày hết các võ đã mở khóa trước!)
    local PriorityCheckIndices = { 9, 8, 7, 6, 5, 4, 3, 2, 1 } -- 9=Dragon Talon, 8=Electric Claw, 7=Sharkman Karate, 6=Death Step, 5=Superhuman, 4..1=V1
    State.LastUnownedStyleCheck = State.LastUnownedStyleCheck or {}
    State.OwnedStyles = State.OwnedStyles or {}

    -- ========================================================================
    -- GIAI ĐOẠN 1: KIỂM TRA TOÀN BỘ CÁC VÕ ĐANG CÓ & ƯU TIÊN CÀY ĐỦ 400 MASTERY
    -- (Nếu bất kỳ môn võ nào — như Dragon Talon V2 — đã có sẵn mà chưa đủ 400 Mastery,
    --  script sẽ trang bị và cày môn võ đó trước, KHÔNG đi làm nhiệm vụ mở khóa võ khác!)
    -- ========================================================================
    local heldEntry = findCurrentOwnedStyleEntry()
    if heldEntry then
        local heldMas = getCachedMastery(heldEntry) or 0
        if heldMas < heldEntry.TargetMastery then
            farmCakeIslandMastery(heldEntry, heldMas)
            return
        end
    end

    for _, idx in ipairs(PriorityCheckIndices) do
        local styleEntry = FightingStylePipeline[idx]
        if styleEntry then
            local cachedMas = getCachedMastery(styleEntry)
            if not cachedMas or cachedMas < styleEntry.TargetMastery then
                local lastFailClock = State.LastUnownedStyleCheck[styleEntry.ToolName]
                local ownedAndEquipped = false

                -- Nếu môn võ này đã biết là đang sở hữu, hoặc chưa kiểm tra trong 8s gần nhất -> Gọi kiểm tra trang bị
                if State.OwnedStyles[styleEntry.ToolName] or not lastFailClock or (os.clock() - lastFailClock) >= 8.0 then
                    ownedAndEquipped = tryBuyAndCheckStyle(styleEntry)
                    if not ownedAndEquipped then
                        State.LastUnownedStyleCheck[styleEntry.ToolName] = os.clock()
                    end
                else
                    ownedAndEquipped = (findStyleToolInPlayer(styleEntry) ~= nil)
                end

                if ownedAndEquipped then
                    State.LastUnownedStyleCheck[styleEntry.ToolName] = nil
                    local currentMas = getCachedMastery(styleEntry) or 0
                    if currentMas < styleEntry.TargetMastery then
                        farmCakeIslandMastery(styleEntry, currentMas)
                        return
                    end
                end
            end
        end
    end

    -- ========================================================================
    -- GIAI ĐOẠN 1B: ĐẢM BẢO TOÀN BỘ VÕ V1 & SUPERHUMAN ĐÃ ĐỦ 400 MASTERY TRƯỚC KHI MỞ V2
    -- (Tuyệt đối không tự ghi 400 Mastery giả khi chưa sở hữu võ!)
    -- ========================================================================
    for _, styleEntry in ipairs(FightingStylePipeline) do
        if not styleEntry.UnlockQuest then
            local cachedMas = getCachedMastery(styleEntry)
            if not cachedMas or cachedMas < styleEntry.TargetMastery then
                local reqBeli, reqFrags = 0, 0
                if styleEntry.ToolName == "Black Leg" then reqBeli = 150000
                elseif styleEntry.ToolName == "Electro" then reqBeli = 500000
                elseif styleEntry.ToolName == "Fishman Karate" then reqBeli = 750000
                elseif styleEntry.ToolName == "Dragon Breath" then reqFrags = 1500
                elseif styleEntry.ToolName == "Superhuman" then reqBeli = 3000000
                end

                if State.farmCurrencyForGodhuman(reqBeli, reqFrags, styleEntry.ToolName) then
                    return
                end

                local okBuy = tryBuyAndCheckStyle(styleEntry)
                if okBuy then
                    local mas = getCachedMastery(styleEntry) or 0
                    if mas < styleEntry.TargetMastery then
                        farmCakeIslandMastery(styleEntry, mas)
                        return
                    end
                else
                    -- Nếu vẫn chưa mua được (VD chưa ở đúng Sea hoặc thiếu điều kiện ẩn) -> Cày Level tạm thay vì đứng im
                    executeLevelFarmStep(Config.SelectWeapon, "⏳ Đang cày thêm chờ mua: " .. tostring(styleEntry.ToolName))
                    return
                end
            end
        end
    end

    -- ========================================================================
    -- GIAI ĐOẠN 2: MỞ KHÓA CÁC MÔN VÕ V2 CÒN THIẾU (CHỈ KHI V1 TƯƠNG ỨNG ĐÃ ĐỦ 400 MASTERY)
    -- ========================================================================
    for _, styleEntry in ipairs(FightingStylePipeline) do
        local cachedMas = getCachedMastery(styleEntry)
        if (not cachedMas or cachedMas < styleEntry.TargetMastery) and styleEntry.UnlockQuest then
            local prereqOk = true
            if styleEntry.ImpliesV1 then
                for _, v1Name in ipairs(styleEntry.ImpliesV1) do
                    if (State.MasteryCache[v1Name] or 0) < 400 then
                        prereqOk = false
                        break
                    end
                end
            end
            if prereqOk then
                local v2Beli = (styleEntry.ToolName == "Death Step" or styleEntry.ToolName == "Sharkman Karate") and 2500000 or 3000000
                local v2Frags = 5000
                -- Chỉ tự farm tiền/F trước khi mở V2 nếu không phải bước săn Key/Boss đang chạy (hoặc thiếu hẳn tiền mua sau khi có Key)
                if State.farmCurrencyForGodhuman(v2Beli, v2Frags, styleEntry.ToolName) then
                    return
                end
                handleSpecialStyleUnlock(styleEntry)
                return
            end
        end
    end

    -- ========================================================================
    -- GIAI ĐOẠN 3: FARM NGUYÊN LIỆU THEO ĐÚNG TRÌNH TỰ:
    -- 1. Fish Tail (Về Sea 1 farm đủ 20/20) -> 2. Hop lên Sea 3 farm Dragon Scale (10/10)
    -- -> 3. Magma Ore (20/20) & Mystic Droplet (10/10) -> 4. Lên Sea 3 mua Godhuman!
    -- ========================================================================
    for _, mat in ipairs(RequiredMaterials) do
        local count = State.InventoryCounts[mat.Name] or 0
        if count < mat.Required then
            local matConfig = MaterialSpots[mat.Name]
            if matConfig then
                -- Nếu nguyên liệu yêu cầu Sea cụ thể (VD: Fish Tail bắt buộc về Sea 1, Dragon Scale lên Sea 3)
                local targetSea = matConfig.PreferredSea
                local spotInCurrentSea = matConfig.SpotsBySea[CurrentSea]

                if mat.Name == "Fish Tail" and CurrentSea ~= 1 then
                    travelToSea(1)
                    return
                elseif not spotInCurrentSea then
                    if State.canTravelToSea(targetSea) then
                        travelToSea(targetSea)
                        return
                    end
                    executeLevelFarmStep("Melee", string.format("🧪 Cần Sea %d farm %s -> Đang cày Level mở khóa Sea", targetSea, mat.Name))
                    return
                end

                -- Nếu khu vực nguyên liệu cần qua vùng dịch chuyển (VD: Vùng xoáy nước Đảo Người Cá Sea 1)
                if not enterSpotPortalIfNeeded(spotInCurrentSea) then
                    return
                end

                engageMobGroup(
                    spotInCurrentSea.Mobs,
                    spotInCurrentSea.WaitCFrame,
                    "Melee",
                    string.format("🧪 Farm [%s: %d/%d]", mat.Name, count, mat.Required),
                    true
                )
                return
            end
        end
    end

    if CurrentSea ~= 3 then
        travelToSea(3)
        return
    end

    if State.farmCurrencyForGodhuman(5000000, 5000, "GODHUMAN") then
        return
    end

    local monkCF = CFrame.new(-13774, 331, -9915)
    local root = getCharacterRoot()
    local distToMonk = root and (root.Position - monkCF.Position).Magnitude or 9999
    if updateStatusUI then
        updateStatusUI(string.format("⚡ Đang bay tới Ancient Monk mua GODHUMAN (%dm)...", math.floor(distToMonk)), Color3.fromRGB(255, 220, 80))
    end
    moveToTarget(monkCF)
    if distToMonk <= 28 then
        pcall(function()
            local r1 = CommF_:InvokeServer("BuyGodhuman", true)
            local r2 = CommF_:InvokeServer("BuyGodhuman")
            if r1 == 1 or r1 == true or r2 == 1 or r2 == true then
                State.HasGodhuman = true
            end
        end)
        updateMasteryFromEquipped()
    end
end

local function executeSingleMaterialStep()
    refreshInventoryCounts()
    if updateDashboardUI then pcall(updateDashboardUI) end

    local matName = Config.SelectedMaterial
    local matConfig = MaterialSpots[matName]
    if not matConfig then
        matName = "Fish Tail"
        Config.SelectedMaterial = matName
        matConfig = MaterialSpots[matName]
    end
    if not matConfig then return end

    local spot = matConfig.SpotsBySea[CurrentSea]
    if not spot then
        travelToSea(matConfig.PreferredSea)
        return
    end

    -- 1. Tự động bay vào vùng dịch chuyển / vào cổng đối với các khu vực biệt lập:
    --    + Underwater City (Sea 1 - Fish Tail: bay vào xoáy nước 3876, 35, -1939 để xuống Đảo Người Cá)
    --    + Cursed Ship (Sea 2 - Ectoplasm)
    --    + Upper Skylands (Sea 1 - Angel Wings)
    if not enterSpotPortalIfNeeded(spot) then
        return
    end

    -- 2. Nếu farm Bones (Xương) và bật AutoRandomBones -> Tự động Random Xương tại Death King mỗi 1.0s
    if matName == "Bones" and Config.AutoRandomBones and (os.clock() - (State.LastBonesRollClock or 0)) >= 1.0 then
        State.LastBonesRollClock = os.clock()
        pcall(function()
            CommF_:InvokeServer("Bones", "Buy", 1, 1)
        end)
    end

    -- 3. Nếu farm Mirror Fractal / Đảo Bánh -> Tự triệu hồi cổng Cake Prince / Dough King và ưu tiên đánh Boss
    local have = State.InventoryCounts[matName] or 0
    local vnDesc = MaterialVietnameseNames[matName] or matName
    if spot.AutoCakeSpawner then
        if (os.clock() - (State.LastCakeSpawnerClock or 0)) >= 3.5 then
            State.LastCakeSpawnerClock = os.clock()
            pcall(function()
                CommF_:InvokeServer("CakePrinceSpawner", true)
                CommF_:InvokeServer("CakePrinceSpawner")
            end)
        end
        local cakeBoss, bossRoot = findBestMob(CakeIslandBosses)
        if cakeBoss and bossRoot then
            engageMobGroup(
                CakeIslandBosses,
                CFrame.new(-2077, 252, -12373),
                Config.SelectWeapon,
                string.format("👑 Săn Boss [%s: %d]", matName, have),
                false
            )
            return
        end
    end

    -- 4. Bay tuần tra qua toàn bộ các bãi quái rơi nguyên liệu đang chọn, gom quái và đánh liên tục
    engageMobGroup(
        spot.Mobs,
        spot.WaitCFrame,
        Config.SelectWeapon,
        string.format("🧪 Farm Lẻ [%s - %s: %d]", matName, vnDesc, have),
        true
    )
end

-- Hàm độc lập #1: Auto Farm Cake Queen / Katakuri (Farm 500 Quái Đảo Bánh & Tự Đánh Kata / Cake Queen)
-- Tách biệt hoàn toàn với nút Tự Động Triệu Hồi Kata (Config.AutoSummonKata)!
local function executeKataFarmStep()
    if updateDashboardUI then pcall(updateDashboardUI) end
    if CurrentSea ~= 3 then
        travelToSea(3)
        return
    end

    -- CHỈ gọi triệu hồi CakePrinceSpawner khi người dùng BẬT nút "🔔 Tự Động Triệu Hồi Kata" (Config.AutoSummonKata == true)
    if Config.AutoSummonKata then
        trySummonKataPortal(2.0)
    end

    -- 1. Ưu tiên số 1: Nếu Katakuri (Cake Prince hoặc Dough King) đang xuất hiện -> Bay vào đánh Kata ngay lập tức!
    if enterMirrorOrFightKataBoss(Config.SelectWeapon, "👑 Đang đánh Katakuri (Cake Prince / Dough King)") then
        return
    end

    -- 2. Ưu tiên số 2: Nếu Boss Cake Queen (Đảo Kem - Ice Cream Island) đang xuất hiện -> Bay sang tiêu diệt Cake Queen!
    local queenBoss, queenRoot = findBestMob(CakeQueenBosses, nil, true)
    if queenBoss and queenRoot then
        engageMobGroup(
            CakeQueenBosses,
            CFrame.new(-710, 382, -11150),
            Config.SelectWeapon,
            "👑 Đang đánh Boss Cake Queen",
            false
        )
        return
    end

    -- 3. Khi chưa có Boss -> Tuần tra đánh 4 cụm bãi quái Đảo Bánh (Cookie Crafter, Cake Guard, Baking Staff, Head Baker) để tích đủ 500 quái!
    local summonStatus = Config.AutoSummonKata and "Auto Triệu Hồi: BẬT" or "Auto Triệu Hồi: TẮT"
    local remSuffix = State.KataRemainingMobs and (" | Còn: " .. tostring(State.KataRemainingMobs)) or ""
    engageMobGroup(
        CakeIslandAllMobs,
        CakeIslandSpawnHubs,
        Config.SelectWeapon,
        string.format("🍰 Farm Quái & Kata [%s%s]", summonStatus, remSuffix),
        true
    )
end

-- Hàm chuyên biệt: Auto Train Tộc V4 tại Đảo Cacao (Sea 3)
-- Chu trình:
--   1. Khi chưa đầy nộ (RaceEnergy < 1 và chưa bật RaceTransformed): Bay xuống đánh 4 bãi quái Đảo Cacao để tích nộ.
--   2. Khi tích đủ nộ (RaceEnergy >= 1) hoặc đang trong trạng thái biến hình Tộc V4 (RaceTransformed == true):
--      + Tự động kích hoạt Tộc V4 (Awakening / Thức Tỉnh) & Tộc V3
--      + Ngắt khóa quái (LockedMob = nil, PosMon = nil, IsHoveringV4Sky = true)
--      + Bay thẳng lên bầu trời phía trên Đảo Cacao (Y = 310) đứng treo an toàn chờ hết thanh nộ V4!
--   3. Ngay khi hết nộ (RaceTransformed == false và RaceEnergy < 1):
--      + Hạ IsHoveringV4Sky = false -> Tự động bay xuống Đảo Cacao đánh quái tích nộ tiếp!
local function executeTrainRaceV4Step()
    if updateDashboardUI then pcall(updateDashboardUI) end
    if CurrentSea ~= 3 then
        State.IsHoveringV4Sky = false
        travelToSea(3)
        return
    end

    local char = LocalPlayer.Character
    local root, hum = getCharacterRoot()
    if not char or not root or not hum then return end

    local raceTransformed = char:FindFirstChild("RaceTransformed")
    local raceEnergy = char:FindFirstChild("RaceEnergy")
    local isTransformed = (raceTransformed and raceTransformed.Value == true) or false
    local energyVal = (raceEnergy and tonumber(raceEnergy.Value)) or 0
    local isEnergyFull = (energyVal >= 1)

    -- Định kỳ tự mua nâng cấp Train Tộc (UpgradeRace) nếu đã đủ điều kiện
    if (os.clock() - (State.LastUpgradeRaceClock or 0)) >= 6.0 then
        State.LastUpgradeRaceClock = os.clock()
        pcall(function()
            CommF_:InvokeServer("UpgradeRace", "Buy")
        end)
    end

    -- GIAI ĐOẠN A: ĐÃ TÍCH ĐỦ NỘ (energyVal >= 1) HOẶC ĐANG TRONG TRẠNG THÁI BẬT TỘC V4 (isTransformed == true)
    -- -> Bật Tộc V4 ngay lập tức và bay lên cao trên bầu trời Đảo Cacao (Y = 310) chờ đến khi hết nộ!
    if isTransformed or isEnergyFull then
        State.IsHoveringV4Sky = true
        State.LockedMob = nil
        State.PosMon = nil

        -- Nếu đủ nộ mà chưa biến hình -> Kích hoạt Tộc V4 (Awakening / Thức Tỉnh) ngay!
        if not isTransformed then
            pcall(executeRaceAbilities)
            pcall(function()
                local commE = Remotes:FindFirstChild("CommE") or (ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE"))
                if commE then commE:FireServer("ActivateAbility") end
            end)
        end

        local skyTarget = CFrame.new(CocoaIslandSkySafeCFrame.X, CocoaIslandSkySafeCFrame.Y, CocoaIslandSkySafeCFrame.Z)
        moveToTarget(skyTarget)

        if updateStatusUI then
            local pct = math.floor(math.max(0, math.min(1, energyVal)) * 100)
            if isTransformed then
                updateStatusUI(
                    string.format("🔥 Đang Bật TỘC V4 Trên Không (Nộ: %d%%) — Chờ hết nộ sẽ bay xuống đánh tiếp!", pct),
                    Color3.fromRGB(255, 145, 220)
                )
            else
                updateStatusUI(
                    "⚡ Đã Đủ 100% Nộ -> Đang Kích Hoạt TỘC V4 & Bay Lên Trên!",
                    Color3.fromRGB(255, 225, 90)
                )
            end
        end
        return
    end

    -- GIAI ĐOẠN B: ĐÃ HẾT NỘ (isTransformed == false và energyVal < 1)
    -- -> Tự động hạ xuống Đảo Cacao đánh 4 bãi quái (Cocoa Warrior, Chocolate Bar Battler, Sweet Thief, Candy Rebel) để tích nộ tiếp!
    State.IsHoveringV4Sky = false
    local pct = math.floor(math.max(0, math.min(1, energyVal)) * 100)
    engageMobGroup(
        CocoaIslandAllMobs,
        CocoaIslandSpawnHubs,
        Config.SelectWeapon,
        string.format("🍫 Train Tộc V4 Đảo Cacao [Nộ: %d%%]", pct),
        true
    )
end

-- ============================================================================
-- TÍNH NĂNG MỚI: TỰ ĐỘNG BAY TỚI CHỖ MUA GEAR (TEMPLE OF TIME / ANCIENT CLOCK)
-- & TỰ ĐỘNG HOÀN THÀNH TRIAL TỘC V4 (ĐỦ 6 TỘC: MINK, ANGEL, CYBORG, HUMAN, GHOUL, SHARK)
-- ============================================================================
-- Tọa độ chuẩn của NPC trên đỉnh Đảo Great Tree (Misc. / Mysterious Force) & NPC Mua Gear (Ancient One) trong Trial Temple
local GreatTreeTopNpcCFrame   = CFrame.new(2860.95, 2280.42, -7218.52)
local TempleOfTimeEntranceVec = Vector3.new(28286.35546875, 14895.3017578125, 102.62469482421875)
local AncientOneCFrame        = CFrame.new(28973.08, 14891.80, -120.29)

local RaceTrialDoorCFrames = {
    ["Human"]   = CFrame.new(29221.822265625, 14890.9755859375, -205.99114990234375),
    ["Skypiea"] = CFrame.new(28960.158203125, 14919.6240234375, 235.03948974609375),
    ["Angel"]   = CFrame.new(28960.158203125, 14919.6240234375, 235.03948974609375),
    ["Mink"]    = CFrame.new(29012.341796875, 14890.9755859375, -380.1492614746094),
    ["Cyborg"]  = CFrame.new(28502.681640625, 14895.9755859375, -423.7279357910156),
    ["Fishman"] = CFrame.new(28231.17578125, 14890.9755859375, -211.64173889160156),
    ["Shark"]   = CFrame.new(28231.17578125, 14890.9755859375, -211.64173889160156),
    ["Ghoul"]   = CFrame.new(28674.244140625, 14890.6767578125, 445.4310607910156)
}

local function getPlayerRaceName()
    local r = "Human"
    pcall(function()
        r = tostring(LocalPlayer.Data.Race.Value)
    end)
    if r == "Angel" then return "Skypiea" end
    if r == "Shark" then return "Fishman" end
    return r
end

-- Lấy CFrame chuẩn xác của bất kỳ Model/NPC nào (hỗ trợ cả NPC vô hình như "Misc." / "Mysterious Force" và quả cầu "Ancient One")
getObjectCFrame = function(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then
        return obj.CFrame
    end
    local root = obj:FindFirstChild("HumanoidRootPart")
        or obj:FindFirstChild("Head")
        or obj:FindFirstChild("RootPart")
        or obj:FindFirstChild("TalkPart")
        or obj.PrimaryPart
    if root and root.CFrame then
        return root.CFrame
    end
    for _, desc in ipairs(obj:GetDescendants()) do
        if desc:IsA("BasePart") and desc.CFrame then
            return desc.CFrame
        end
    end
    local ok, piv = pcall(function() return obj:GetPivot() end)
    if ok and piv and piv.Position then
        return piv
    end
    return nil
end

-- Hàm kích hoạt nút bấm UI hộp thoại (TUYỆT ĐỐI KHÔNG gửi phím E hay phím bàn phím để tránh bật nhầm Haki Quan Sát!)
local function triggerGuiButton(btn)
    if not btn then return end
    pcall(function()
        if getconnections then
            for _, sig in ipairs({ btn.MouseButton1Click, btn.Activated, btn.MouseButton1Down }) do
                if sig then
                    for _, conn in pairs(getconnections(sig)) do
                        if conn.Function then pcall(task.spawn, conn.Function) end
                        if conn.Fire then pcall(conn.Fire, conn) end
                    end
                end
            end
        end
        if firesignal then
            if btn.MouseButton1Click then pcall(firesignal, btn.MouseButton1Click) end
            if btn.Activated then pcall(firesignal, btn.Activated) end
            if btn.MouseButton1Down then pcall(firesignal, btn.MouseButton1Down) end
        end
        if btn.MouseButton1Click and type(btn.MouseButton1Click.Fire) == "function" then
            pcall(function() btn.MouseButton1Click:Fire() end)
        end
    end)
end

-- Hàm tương tác NPC chuẩn Blox Fruits (TUYỆT ĐỐI KHÔNG nhấn phím E vì phím E trong Blox Fruits là bật Haki Quan Sát!):
-- 1. Đưa nhân vật áp sát NPC (<= 3 studs).
-- 2. Kích hoạt ProximityPrompt, ClickDetector, TouchTransmitter trên NPC & vùng lân cận (<= 30 studs).
-- 3. Tự động bấm nút Option1 ("Use it" / "Dùng nó" / "Talk") trên bảng PlayerGui.Main.Dialogue nếu mở lên.
local function interactWithNpcOrObject(obj, targetCF)
    pcall(function()
        local root = getCharacterRoot()
        if root and targetCF and (root.Position - targetCF.Position).Magnitude <= 18 and (root.Position - targetCF.Position).Magnitude > 3.0 then
            root.CFrame = CFrame.new(targetCF.Position.X, targetCF.Position.Y, targetCF.Position.Z)
        end

        local function triggerPromptsAndDetectors(container)
            if not container then return end
            if container:IsA("BasePart") and firetouchinterest and root then
                pcall(firetouchinterest, root, container, 0)
                pcall(firetouchinterest, root, container, 1)
            end
            for _, desc in ipairs(container:GetDescendants()) do
                if desc.ClassName == "ProximityPrompt" and fireproximityprompt then
                    pcall(fireproximityprompt, desc)
                elseif desc.ClassName == "ClickDetector" and fireclickdetector then
                    pcall(fireclickdetector, desc)
                elseif desc:IsA("BasePart") and firetouchinterest and root and (desc.Position - root.Position).Magnitude <= 20 then
                    pcall(firetouchinterest, root, desc, 0)
                    pcall(firetouchinterest, root, desc, 1)
                end
            end
        end

        triggerPromptsAndDetectors(obj)

        -- Quét thêm mọi NPC trong workspace.NPCs nằm trong bán kính 30 studs quanh nhân vật
        local npcsFolder = workspace:FindFirstChild("NPCs")
        if npcsFolder and root then
            for _, nearNpc in ipairs(npcsFolder:GetChildren()) do
                local nCF = getObjectCFrame(nearNpc)
                if nCF and (nCF.Position - root.Position).Magnitude <= 30 then
                    triggerPromptsAndDetectors(nearNpc)
                end
            end
        end

        -- Giả lập Click chuột (VirtualUser) để kích hoạt nút "Tương tác" (?) khi đứng tại vòng tròn NPC
        if VirtualUser then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton1(Vector2.new(500, 300))
            end)
        end

        -- Tự động nhấn nút "Tương tác" / "Interact" trên màn hình (như ở giây 00:20 trong video) và nút Option1 trên hộp thoại Dialogue
        local pGui = LocalPlayer:FindFirstChild("PlayerGui")
        if pGui then
            local mainGui = pGui:FindFirstChild("Main")
            local dialogue = mainGui and mainGui:FindFirstChild("Dialogue")
            if dialogue and dialogue.Visible then
                local opt1 = dialogue:FindFirstChild("Option1")
                if opt1 then
                    triggerGuiButton(opt1)
                end
            end
            for _, guiObj in ipairs(pGui:GetDescendants()) do
                if (guiObj:IsA("TextButton") or guiObj:IsA("ImageButton")) and guiObj.Visible then
                    local rawTxt = guiObj:IsA("TextButton") and tostring(guiObj.Text or "") or ""
                    local tLower = string.lower(rawTxt)
                    local nLower = string.lower(tostring(guiObj.Name or ""))
                    if string.find(tLower, "tương tác", 1, true)
                        or string.find(tLower, "interact", 1, true)
                        or nLower == "interact"
                    then
                        triggerGuiButton(guiObj)
                    end
                end
            end
        end
    end)
end

-- Hàm tìm tọa độ thực tế của NPC trên đỉnh Đảo Great Tree ("Misc." / "Mysterious Force") để vào Trial Temple
local function findGreatTreeNpcTarget()
    local foundCF, foundObj = nil, nil
    pcall(function()
        for _, folder in ipairs({ workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }) do
            if folder then
                -- Ưu tiên 1: Tìm theo tên NPC ("Misc.", "Mysterious Force", "Temple of Time") ở độ cao đỉnh cây Great Tree (1400 <= Y < 10000)
                for _, npc in ipairs(folder:GetChildren()) do
                    local nLower = string.lower(tostring(npc.Name or ""))
                    if nLower == "misc." or nLower == "misc"
                        or string.find(nLower, "mysterious force", 1, true)
                        or string.find(nLower, "mysteriousforce", 1, true)
                        or string.find(nLower, "temple of time", 1, true)
                        or string.find(nLower, "lực lượng bí ẩn", 1, true)
                        or string.find(nLower, "thế lực bí ẩn", 1, true)
                    then
                        local nCF = getObjectCFrame(npc)
                        if nCF and nCF.Position.Y >= 1400 and nCF.Position.Y < 10000 then
                            foundCF = nCF
                            foundObj = npc
                            break
                        end
                    end
                end
                -- Ưu tiên 2: Nếu tên bị đổi, lấy bất kỳ NPC nào nằm trên đỉnh cây Great Tree (1850 <= Y <= 5000)
                if not foundCF then
                    for _, npc in ipairs(folder:GetChildren()) do
                        local nCF = getObjectCFrame(npc)
                        if nCF and nCF.Position.Y >= 1850 and nCF.Position.Y <= 5000 then
                            foundCF = nCF
                            foundObj = npc
                            break
                        end
                    end
                end
            end
            if foundCF then break end
        end
    end)
    return foundCF or GreatTreeTopNpcCFrame, foundObj
end

-- Hàm tìm tọa độ thực tế của NPC Mua Gear (Ancient One / Red Orb / "KHÁC") bên trong Trial Temple
local function findGearNpcTarget()
    local gearNpcCF, gearNpcObj = AncientOneCFrame, nil

    pcall(function()
        for _, folder in ipairs({ workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }) do
            if folder then
                -- Ưu tiên 1: Tìm theo tên ("Ancient One", "Red Orb", "Người Xưa", hoặc "KHÁC" / "Misc." nằm gần tọa độ cầu thang 28973, 14890, -120)
                for _, npc in ipairs(folder:GetChildren()) do
                    local nLower = string.lower(tostring(npc.Name or ""))
                    local nCF = getObjectCFrame(npc)
                    if nCF and nCF.Position.Y > 12000 then
                        local distToEntrance = (nCF.Position - TempleOfTimeEntranceVec).Magnitude
                        local distToStairs = (nCF.Position - AncientOneCFrame.Position).Magnitude
                        -- Bỏ qua quả cầu "KHÁC" ở ngay cửa vào (28286, 14895, 102) vì đó là cổng thoát về Đảo Great Tree!
                        if distToEntrance > 250 and (
                            string.find(nLower, "ancient one", 1, true)
                            or string.find(nLower, "ancientone", 1, true)
                            or string.find(nLower, "red orb", 1, true)
                            or string.find(nLower, "người xưa", 1, true)
                            or distToStairs <= 120
                        ) then
                            gearNpcCF = nCF
                            gearNpcObj = npc
                            break
                        end
                    end
                end
            end
            if gearNpcObj then break end
        end

        local map = workspace:FindFirstChild("Map")
        local tot = map and (map:FindFirstChild("Temple of Time") or map:FindFirstChild("TempleOfTime"))
        if tot and not gearNpcObj then
            local ao = tot:FindFirstChild("Ancient One") or tot:FindFirstChild("AncientOne") or tot:FindFirstChild("RedOrb") or tot:FindFirstChild("KHÁC") or tot:FindFirstChild("Misc.")
            if ao then
                gearNpcObj = ao
                local aoCF = getObjectCFrame(ao)
                if aoCF then
                    gearNpcCF = aoCF
                end
            end
        end
    end)

    return gearNpcCF, gearNpcObj
end

-- Quy trình chuẩn 2 bước để vào Trial Temple (Temple of Time) từ bên ngoài:
-- Bước 1: Bay lên đỉnh Đảo Great Tree tới chỗ NPC ("Misc." / "Mysterious Force").
-- Bước 2: Khi đã tới sát NPC trên đỉnh Great Tree (<= 15 studs), NGƯNG GIỮ CFRAME BAY (stopTween + removeAntiFall)
--         và gọi đúng bộ Remote chuẩn của NPC Great Tree: CommF_:InvokeServer("RaceV4Progress", "Teleport") + requestEntrance!
local function ensureInsideTempleOfTime()
    local root = getCharacterRoot()
    if not root then return false end

    -- QUAN TRỌNG (Sửa lỗi đang trong Trial lại bay về Đảo Great Tree):
    -- Toàn bộ các đảo thường ở Sea 3 đều có X < 8000 và Y < 3000 (Đảo Great Tree ở X=2860, Y=2280).
    -- Trong khi đó, Ngôi Đền Thời Gian (Temple of Time) và TẤT CẢ các phòng Trial Tộc V4 đều nằm ở Y >= 3500 hoặc X > 10000!
    -- Do đó, hễ nhân vật đang ở Y >= 3500 hoặc X > 10000 (hoặc đang trong phòng Trial), TUYỆT ĐỐI coi là đã ở trong khu vực Đền/Trial và KHÔNG BAO GIỜ bay ngược về Đảo Great Tree!
    if root.Position.Y >= 3500 or root.Position.X > 10000 then
        State.TeleportingToTempleUntil = nil
        return true
    end

    -- Khi còn đang bay ở ngoài đảo lên đỉnh Great Tree, bật NoClip để không vướng tán cây
    State.DisableNoClip = false

    local treeNpcCF, treeNpcObj = findGreatTreeNpcTarget()
    local distToTreeNpc = (root.Position - treeNpcCF.Position).Magnitude

    -- BƯỚC 1: Bay mượt lên đỉnh Đảo Great Tree tới chỗ NPC (chưa tới gần <= 15 studs thì tiếp tục bay, KHÔNG gọi dịch chuyển sớm)
    if distToTreeNpc > 15 then
        if updateStatusUI then
            updateStatusUI(
                string.format("🌳 [Bước 1] Đang bay lên NPC Đảo Great Tree (%dm)...", math.floor(distToTreeNpc)),
                Color3.fromRGB(160, 225, 255)
            )
        end
        moveToTarget(treeNpcCF)
        return false
    end

    -- BƯỚC 2: Đã tới sát NPC trên đỉnh Đảo Great Tree (<= 15 studs)
    -- Dừng giữ CFrame bay & gọi trực tiếp chuỗi Remote "RaceV4Progress" -> "Teleport" chuẩn của NPC Misc. trên đỉnh Great Tree!
    if updateStatusUI then
        updateStatusUI(
            "🌀 [Bước 2] Đã tới NPC Đảo Great Tree -> Đang tương tác NPC vào Trial Temple...",
            Color3.fromRGB(255, 220, 95)
        )
    end

    stopTween()
    State.TeleportingToTempleUntil = os.clock() + 0.45

    interactWithNpcOrObject(treeNpcObj, treeNpcCF)

    if (os.clock() - (State.LastTempleEntranceClock or 0)) >= 0.45 then
        State.LastTempleEntranceClock = os.clock()
        pcall(function() CommF_:InvokeServer("RaceV4Progress", "Check") end)
        pcall(function() CommF_:InvokeServer("RaceV4Progress", "Begin") end)
        pcall(function() CommF_:InvokeServer("RaceV4Progress", "Teleport") end)
        pcall(function() CommF_:InvokeServer("RaceV4Progress", "Continue") end)
        pcall(function() CommF_:InvokeServer("requestEntrance", TempleOfTimeEntranceVec) end)
        task.wait(0.2)
    end

    root = getCharacterRoot()
    if root and root.Position.Y >= 12000 then
        State.TeleportingToTempleUntil = nil
        return true
    end
    return false
end

-- 1. Hàm Tự Động Bay Tới Chỗ NPC Mua Gear:
--    Bước 1: Bay lên NPC Đảo Great Tree -> Bước 2: Tương tác NPC ("RaceV4Progress", "Teleport") vào Trial Temple
--    -> Bước 3: Chỉ bay tới chỗ NPC Mua Gear (Ancient One), GIỮ NGUYÊN NEO CHỐNG RƠI (BodyVelocity + moveToTarget) để KHÔNG BAO GIỜ rơi xuyên sàn đền!
local function executeFlyBuyGearStep()
    if updateDashboardUI then pcall(updateDashboardUI) end
    if CurrentSea ~= 3 then
        travelToSea(3)
        return
    end

    local root, hum = getCharacterRoot()
    if not root or not hum then return end

    State.LockedMob = nil
    State.PosMon = nil

    -- Bước 1 & Bước 2: Nếu chưa ở trong Trial Temple -> Bay lên NPC Đảo Great Tree rồi tương tác với NPC đó để vào Trial Temple
    if not ensureInsideTempleOfTime() then
        return
    end

    -- Bước 3: Đã ở trong Trial Temple (Y >= 12000) -> Bay tới chỗ NPC Mua Gear (Ancient One)
    root = getCharacterRoot()
    if not root then return end

    local gearNpcCF, gearNpcObj = findGearNpcTarget()
    -- Đảm bảo độ cao đứng tại NPC Ancient One luôn >= 14891.8 (trên mặt sàn đền)
    local safeGearCF = CFrame.new(gearNpcCF.Position.X, math.max(gearNpcCF.Position.Y, 14891.8), gearNpcCF.Position.Z)
    local distToGearNpc = (root.Position - safeGearCF.Position).Magnitude

    -- SỬA TRIỆT ĐỂ LỖI KẸT TƯỜNG ĐEN 16m-18m TRONG VIDEO (00:19 - 00:24):
    -- Khi đang bay từ cửa đền (28286, 14895, 102) tới phòng Ancient One (28973, 14891.8, -120), đường bay cắt qua lớp tường đen dày 18m bao quanh phòng Ancient One.
    -- Nếu tắt xuyên tường (CanCollide = true) sớm khi còn cách > 8m, nhân vật sẽ bị kẹt cứng trong vách tường đen ở khoảng cách 16m - 18m (như trên video)!
    -- Vì vậy: BẮT BUỘC giữ Xuyên Tường (DisableNoClip = false, CanCollide = false) trong suốt lúc đang bay (dist > 8m) để xuyên qua lớp tường đen 18m vào hẳn bên trong phòng,
    -- và CHỈ bật lại va chạm (DisableNoClip = true, CanCollide = true) khi đã đặt chân vào tâm vòng tròn trắng của Ancient One (dist <= 8m)!
    if distToGearNpc > 8 then
        State.DisableNoClip = false
        setCharacterCollision(false)
        moveToTarget(safeGearCF)
        if updateStatusUI then
            updateStatusUI(
                string.format("⚙️ [Bước 3] Đã vào Trial Temple -> Đang bay xuyên qua vách đền tới NPC Mua Gear (Ancient One - %dm)...", math.floor(distToGearNpc)),
                Color3.fromRGB(255, 215, 95)
            )
        end
        return
    end

    -- Khi đã lọt hẳn vào trong phòng và đứng ngay trên vòng tròn trắng của Ancient One (<= 8m): Bật CanCollide = true + Giữ nguyên BodyVelocity chống rơi!
    State.DisableNoClip = true
    setCharacterCollision(true)
    moveToTarget(safeGearCF)

    -- Đã tới sát NPC Mua Gear (Ancient One <= 12 studs) -> Giữ nguyên vị trí cố định tại vòng tròn "Tương tác", tương tác NPC & gọi UpgradeRace("Check" / "Buy")
    interactWithNpcOrObject(gearNpcObj, safeGearCF)

    if (os.clock() - (State.LastUpgradeRaceClock or 0)) >= 1.2 then
        State.LastUpgradeRaceClock = os.clock()
        pcall(function() CommF_:InvokeServer("UpgradeRace", "Check") end)
        pcall(function() CommF_:InvokeServer("UpgradeRace", "Buy") end)
    end

    if updateStatusUI then
        updateStatusUI(
            "⚙️ [Hoàn Tất] Đã đứng vững tại NPC Mua Gear (Ancient One) & Tự động tương tác Mua Gear!",
            Color3.fromRGB(115, 255, 165)
        )
    end
end

-- 2. Hàm Tự Động Hoàn Thành Trial Tộc V4 Toàn Diện (V6.4):
--    - Giai đoạn 1 (Ở ngoài đảo Sea 3): KHÔNG đánh quái ngoài đảo, bay lên NPC Đảo Great Tree -> Tương tác vào Temple of Time.
--    - Giai đoạn 2 (Ở hành lang Temple of Time, chưa vào phòng Trial): Tắt xuyên tường (CanCollide = true), bay tới Cổng Trial Tộc V4 & tự kích hoạt Tộc V3 mở cổng.
--    - Giai đoạn 3 (ĐÃ VÀO TRONG PHÒNG TRIAL): TUYỆT ĐỐI KHÔNG quay lại Đảo Great Tree hay Cổng hành lang! Tự động hoàn thành thử thách của cả 6 Tộc (Mink, Angel/Skypiea, Cyborg, Human, Ghoul, Shark/Fishman)!
local executeAutoTrialRaceV4Step
do
    local function isPositionInTempleHallway(pos)
        return pos.X >= 28050 and pos.X <= 29350
            and pos.Y >= 14850 and pos.Y <= 15060
            and pos.Z >= -500 and pos.Z <= 500
    end

    local function isTrialTimerVisible()
        local visible = false
        pcall(function()
            local pGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:FindFirstChild("PlayerGui")
            local main = pGui and pGui:FindFirstChild("Main")
            local timer = main and main:FindFirstChild("Timer")
            if timer and timer.Visible == true then
                local txt = tostring(timer.Text or "")
                if txt ~= "" and not string.find(txt, "00:00", 1, true) then
                    visible = true
                end
            end
        end)
        return visible
    end

    local function findMinkTrialFinish()
        local finishPart = nil
        pcall(function()
            local map = workspace:FindFirstChild("Map")
            local minkTrial = map and map:FindFirstChild("MinkTrial")
            if minkTrial then
                finishPart = minkTrial:FindFirstChild("Ceiling")
                    or minkTrial:FindFirstChild("FinishPart")
                    or minkTrial:FindFirstChild("EndPoint")
                    or minkTrial:FindFirstChild("Finish")
                if not finishPart then
                    for _, d in ipairs(minkTrial:GetDescendants()) do
                        if d:IsA("BasePart") and (d.Name == "Ceiling" or d.Name == "FinishPart" or d.Name == "EndPoint") then
                            finishPart = d
                            break
                        end
                    end
                end
            end
            if not finishPart then
                local wo = workspace:FindFirstChild("_WorldOrigin")
                local locs = wo and wo:FindFirstChild("Locations")
                local tos = locs and locs:FindFirstChild("Trial of Speed")
                if tos and tos:IsA("BasePart") then
                    finishPart = tos
                end
            end
        end)
        return finishPart
    end

    local function findSkyTrialFinish()
        local finishPart = nil
        pcall(function()
            local map = workspace:FindFirstChild("Map")
            local skyTrial = map and map:FindFirstChild("SkyTrial")
            if skyTrial then
                local model = skyTrial:FindFirstChild("Model")
                finishPart = (model and (model:FindFirstChild("FinishPart") or model:FindFirstChild("Finish")))
                    or skyTrial:FindFirstChild("FinishPart")
                    or skyTrial:FindFirstChild("Finish")
                if not finishPart then
                    for _, d in ipairs(skyTrial:GetDescendants()) do
                        if d:IsA("BasePart") and (d.Name == "FinishPart" or d.Name == "Finish" or d.Name == "EndPart") then
                            finishPart = d
                            break
                        end
                    end
                end
            end
            if not finishPart then
                local wo = workspace:FindFirstChild("_WorldOrigin")
                local locs = wo and wo:FindFirstChild("Locations")
                local tok = locs and (locs:FindFirstChild("Trial of the King") or locs:FindFirstChild("Trial of King"))
                if tok and tok:IsA("BasePart") then
                    finishPart = tok
                end
            end
        end)
        return finishPart
    end

    local function findTrialSeaBeast(rootPos)
        local bestSB, bestRoot = nil, nil
        local bestDist = math.huge
        local function scanFolder(folder)
            if not folder then return end
            for _, obj in ipairs(folder:GetChildren()) do
                local nLower = string.lower(tostring(obj.Name or ""))
                if string.find(nLower, "seabeast", 1, true)
                    or string.find(nLower, "sea beast", 1, true)
                    or string.find(nLower, "vua biển", 1, true)
                    or folder.Name == "SeaBeasts"
                then
                    if not string.find(nLower, "leviathan", 1, true) then
                        local r = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("RootPart") or obj:FindFirstChildWhichIsA("BasePart")
                        local h = obj:FindFirstChildOfClass("Humanoid")
                        local hp = (h and tonumber(h.Health)) or 1000
                        if r and hp > 0 then
                            local d = (r.Position - rootPos).Magnitude
                            if d <= 2500 and d < bestDist then
                                bestDist = d
                                bestSB = obj
                                bestRoot = r
                            end
                        end
                    end
                end
            end
        end
        scanFolder(workspace:FindFirstChild("SeaBeasts"))
        scanFolder(workspace:FindFirstChild("Enemies"))
        return bestSB, bestRoot
    end

    local function findTrialCombatMob(rootPos)
        local enemies = workspace:FindFirstChild("Enemies")
        if not enemies then return nil, nil end
        local bestBoss, bestBossRoot = nil, nil
        local bestBossDist = math.huge
        local bestMob, bestMobRoot = nil, nil
        local bestMobDist = math.huge

        for _, mob in ipairs(enemies:GetChildren()) do
            local mRoot = mob:FindFirstChild("HumanoidRootPart")
            local mHum = mob:FindFirstChildOfClass("Humanoid")
            if mRoot and mHum and mHum.Health > 0 then
                -- Chỉ đánh quái nằm trong khu vực Đền/Trial trên cao (Y >= 3500 hoặc X > 10000), KHÔNG BAO GIỜ đánh quái ngoài đảo Sea 3!
                if mRoot.Position.Y >= 3500 or mRoot.Position.X > 10000 then
                    local d = (mRoot.Position - rootPos).Magnitude
                    if d <= 1800 then
                        if isBossMob(mob) then
                            if d < bestBossDist then
                                bestBossDist = d
                                bestBoss = mob
                                bestBossRoot = mRoot
                            end
                        else
                            if d < bestMobDist then
                                bestMobDist = d
                                bestMob = mob
                                bestMobRoot = mRoot
                            end
                        end
                    end
                end
            end
        end

        if bestBoss then return bestBoss, bestBossRoot end
        return bestMob, bestMobRoot
    end

    local function castTrialSkillKey(keyCode)
        pcall(function()
            local vim = safeGetService("VirtualInputManager")
            if vim then
                vim:SendKeyEvent(true, keyCode, false, game)
                task.wait(0.05)
                vim:SendKeyEvent(false, keyCode, false, game)
            end
        end)
    end

    -- Kiểm tra chính xác nhân vật ĐÃ Ở TRONG PHÒNG THỬ THÁCH TRIAL hay chưa
    -- QUAN TRỌNG: Phải kiểm tra `not isPositionInTempleHallway(pos)` trước khi tin vào Map.MinkTrial / SkyTrial
    -- để tránh lỗi vừa bước vào hành lang Temple of Time đã bị tưởng nhầm là đang ở trong phòng Trial!
    local function detectActiveTrialRoom(root, raceName)
        local pos = root.Position
        local inSkyOrTempleZone = (pos.Y >= 3500 or pos.X > 10000)
        if not inSkyOrTempleZone then
            State.CyborgTrialBaseY = nil
            return false
        end

        -- 1. Nếu đồng hồ đếm ngược Trial (PlayerGui.Main.Timer) đang hiển thị và đang ở ngoài hành lang -> Chắc chắn 100% đang trong phòng Trial!
        if isTrialTimerVisible() then
            return true
        end

        -- Nếu vẫn đang đứng ở hành lang Temple of Time (chưa qua cửa) -> CHƯA vào phòng Trial
        if isPositionInTempleHallway(pos) then
            State.CyborgTrialBaseY = nil
            return false
        end

        -- 2. Đã được dịch chuyển ra khỏi hành lang Temple of Time nhưng vẫn nằm trong khu vực Trial trên cao (Y >= 3500 or X > 10000)
        return true
    end

    executeAutoTrialRaceV4Step = function()
        if updateDashboardUI then pcall(updateDashboardUI) end
        if CurrentSea ~= 3 then
            travelToSea(3)
            return
        end

        local root, hum = getCharacterRoot()
        if not root or not hum then return end

        local raceName = getPlayerRaceName()

        -- ====================================================================
        -- GIAI ĐOẠN 3: NẾU ĐÃ Ở TRONG PHÒNG TRIAL -> TỰ ĐỘNG HOÀN THÀNH THỬ THÁCH NGAY!
        -- (Tuyệt đối KHÔNG gọi ensureInsideTempleOfTime, KHÔNG quay về Đảo Great Tree và KHÔNG bay ngược ra Cổng hành lang!)
        -- ====================================================================
        if detectActiveTrialRoom(root, raceName) then
            State.TeleportingToTempleUntil = nil

            if raceName == "Mink" then
                -- Tộc Mink (Trial of Speed): Bật xuyên tường bay thẳng tới điểm cuối mê cung (Ceiling / FinishPart) & chạm đích!
                State.InCombatTrialRoom = false
                State.DisableNoClip = false
                State.LockedMob = nil
                State.PosMon = nil
                local finishPart = findMinkTrialFinish()
                if finishPart then
                    local targetCF = getObjectCFrame(finishPart) or finishPart.CFrame
                    local dist = (root.Position - targetCF.Position).Magnitude
                    moveToTarget(targetCF)
                    if dist <= 30 then
                        pcall(function()
                            if firetouchinterest then
                                firetouchinterest(root, finishPart, 0)
                                firetouchinterest(root, finishPart, 1)
                            end
                        end)
                    end
                    if updateStatusUI then
                        updateStatusUI(
                            string.format("⚡ [Trial Mink] Đang bay thẳng tới đích mê cung (%dm) để hoàn thành Trial!", math.floor(dist)),
                            Color3.fromRGB(115, 255, 175)
                        )
                    end
                else
                    moveToTarget(CFrame.new(root.Position.X, math.max(root.Position.Y, 14895), root.Position.Z))
                end
                return

            elseif raceName == "Skypiea" then
                -- Tộc Angel / Skypiea (Trial of the King): Bay thẳng tới đám mây đích (SkyTrial.Model.FinishPart) & chạm đích!
                State.InCombatTrialRoom = false
                State.DisableNoClip = false
                State.LockedMob = nil
                State.PosMon = nil
                local finishPart = findSkyTrialFinish()
                if finishPart then
                    local targetCF = getObjectCFrame(finishPart) or finishPart.CFrame
                    local dist = (root.Position - targetCF.Position).Magnitude
                    moveToTarget(targetCF)
                    if dist <= 30 then
                        pcall(function()
                            if firetouchinterest then
                                firetouchinterest(root, finishPart, 0)
                                firetouchinterest(root, finishPart, 1)
                            end
                        end)
                    end
                    if updateStatusUI then
                        updateStatusUI(
                            string.format("☁️ [Trial Angel] Đang bay thẳng tới đám mây đích FinishPart (%dm)!", math.floor(dist)),
                            Color3.fromRGB(115, 255, 175)
                        )
                    end
                else
                    moveToTarget(CFrame.new(root.Position.X, math.max(root.Position.Y, 14920), root.Position.Z))
                end
                return

            elseif raceName == "Cyborg" then
                -- Tộc Cyborg (Trial of the Machine): Giữ cố định ở độ cao an toàn (nền phòng + 55 studs) tránh cộng dồn Y bay văng khỏi phòng!
                State.InCombatTrialRoom = false
                State.DisableNoClip = false
                State.LockedMob = nil
                State.PosMon = nil
                if not State.CyborgTrialBaseY then
                    State.CyborgTrialBaseY = root.Position.Y
                end
                local targetY = math.max(State.CyborgTrialBaseY + 55, 14950)
                local safeSkyCF = CFrame.new(root.Position.X, targetY, root.Position.Z)
                moveToTarget(safeSkyCF)
                if updateStatusUI then
                    updateStatusUI(
                        string.format("🤖 [Trial Cyborg] Đang giữ độ cao an toàn (Y=%d) né tên lửa chờ hết giờ hoàn thành Trial!", math.floor(root.Position.Y)),
                        Color3.fromRGB(115, 255, 175)
                    )
                end
                return

            elseif raceName == "Fishman" then
                -- Tộc Shark / Fishman (Trial of Water): Tìm SeaBeast -> Xả Skill Z/X/C + FastAttack để tiêu diệt nhanh!
                State.InCombatTrialRoom = true
                State.DisableNoClip = false
                local sb, sbRoot = findTrialSeaBeast(root.Position)
                if sb and sbRoot then
                    State.LockedMob = sb
                    local sbPos = sbRoot.Position
                    local hoverCF = CFrame.new(sbPos.X, sbPos.Y + 36, sbPos.Z)
                    State.PosMon = CFrame.new(sbPos.X, sbPos.Y, sbPos.Z)
                    equipWeapon(Config.SelectWeapon)
                    moveToTarget(hoverCF)
                    if (root.Position - sbPos).Magnitude <= 165 then
                        if Config.FastAttack then
                            pcall(executeFastAttack)
                        end
                        if (os.clock() - (State.LastTrialSkillClock or 0)) >= 0.65 then
                            State.LastTrialSkillClock = os.clock()
                            local keys = { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }
                            State.TrialSkillIdx = ((State.TrialSkillIdx or 0) % #keys) + 1
                            castTrialSkillKey(keys[State.TrialSkillIdx])
                        end
                    end
                    if updateStatusUI then
                        updateStatusUI(
                            "🦈 [Trial Shark] Đang xả Skill + Đánh SeaBeast trong phòng Trial!",
                            Color3.fromRGB(115, 255, 175)
                        )
                    end
                else
                    moveToTarget(CFrame.new(root.Position.X, math.max(root.Position.Y, 14895), root.Position.Z))
                    if updateStatusUI then
                        updateStatusUI("🦈 [Trial Shark] Đang trong phòng Trial chờ SeaBeast xuất hiện...", Color3.fromRGB(165, 225, 255))
                    end
                end
                return

            else
                -- Tộc Human (Trial of Strength) & Tộc Ghoul (Trial of Carnage): Gom quái & xả FastAttack tiêu diệt Boss/quái trong phòng Trial!
                State.InCombatTrialRoom = true
                State.DisableNoClip = false
                State.CurrentMonFilter = nil
                local mob, mobRoot = findTrialCombatMob(root.Position)
                if mob and mobRoot then
                    State.LockedMob = mob
                    State.PosMon = toFlatCFrame(mobRoot.CFrame, 0)
                    equipWeapon(Config.SelectWeapon)
                    moveToTarget(toFlatCFrame(State.PosMon, Config.FarmDistance))
                    if (root.Position - mobRoot.Position).Magnitude <= 95 and Config.FastAttack then
                        pcall(executeFastAttack)
                    end
                    if updateStatusUI then
                        updateStatusUI(
                            string.format("⚔️ [Trial %s] Đang tiêu diệt %s trong phòng Trial!", raceName, tostring(mob.Name)),
                            Color3.fromRGB(115, 255, 175)
                        )
                    end
                else
                    moveToTarget(CFrame.new(root.Position.X, math.max(root.Position.Y, 14893), root.Position.Z))
                    if updateStatusUI then
                        updateStatusUI(
                            string.format("⚔️ [Trial %s] Đang trong phòng Trial chờ đợt quái / Boss tiếp theo...", raceName),
                            Color3.fromRGB(165, 225, 255)
                        )
                    end
                end
                return
            end
        end

        -- ====================================================================
        -- GIAI ĐOẠN 1 & 2: KHI CHƯA VÀO PHÒNG TRIAL -> TUYỆT ĐỐI KHÔNG ĐÁNH QUÁI!
        -- Bay lên NPC Đảo Great Tree -> Vào Temple of Time -> Tắt xuyên tường & Bay tới Cổng Trial!
        -- ====================================================================
        State.InCombatTrialRoom = false
        State.LockedMob = nil
        State.PosMon = nil

        if not ensureInsideTempleOfTime() then
            return
        end

        root = getCharacterRoot()
        if not root then return end

        local rawDoorCF = RaceTrialDoorCFrames[raceName] or RaceTrialDoorCFrames["Human"]
        local doorCF = CFrame.new(rawDoorCF.Position.X, math.max(rawDoorCF.Position.Y, 14891.5), rawDoorCF.Position.Z)
        local distToDoor = (root.Position - doorCF.Position).Magnitude

        -- SỬA TRIỆT ĐỂ LỖI KẸT VÁCH TƯỜNG ĐEN KHI BAY TỚI CỔNG TRIAL:
        -- Khi còn cách Cổng Trial > 8 studs (đang bay từ lối vào qua vách ngăn hành lang), giữ Xuyên Tường (DisableNoClip = false, CanCollide = false)
        -- để nhân vật bay xuyên qua lớp vỏ hộp đen của đền mà không bao giờ bị kẹt ở khoảng cách 16m-18m.
        -- Ngay khi đã tới sát trước mặt Cổng Trial (<= 8 studs), lập tức TẮT XUYÊN TƯỜNG (DisableNoClip = true, CanCollide = true) và giữ nguyên BodyVelocity chống rơi!
        if distToDoor > 8 then
            State.DisableNoClip = false
            setCharacterCollision(false)
            moveToTarget(doorCF)
            if updateStatusUI then
                updateStatusUI(
                    string.format("🚪 Đang bay tới Cổng Trial Tộc [%s] (%dm)...", raceName, math.floor(distToDoor)),
                    Color3.fromRGB(165, 225, 255)
                )
            end
            return
        end

        State.DisableNoClip = true
        setCharacterCollision(true)
        moveToTarget(doorCF)

        -- Khi đã đứng tại Cổng Trial (<= 12 studs) -> Định kỳ kích hoạt kỹ năng Tộc V3 (CommE: ActivateAbility) để tự mở cửa vào phòng Trial!
        if (os.clock() - (State.LastTrialDoorV3Clock or 0)) >= 1.5 then
            State.LastTrialDoorV3Clock = os.clock()
            pcall(function()
                local commE = Remotes:FindFirstChild("CommE")
                if commE then
                    commE:FireServer("ActivateAbility")
                end
            end)
        end

        if updateStatusUI then
            updateStatusUI(
                string.format("🚪 Đã đứng tại Cổng Trial Tộc [%s] -> Tự bật Tộc V3 mở cửa & Sẵn sàng hoàn thành Trial!", raceName),
                Color3.fromRGB(115, 255, 165)
            )
        end
    end
end

local ensureSelectedTeam
do
    ensureSelectedTeam = function(forceNow)
        if not Config.AutoSelectTeam then return end
        local targetTeam = (Config.SelectedTeam == "Marines") and "Marines" or "Pirates"

        local currentTeamName = nil
        pcall(function()
            if LocalPlayer.Team then
                currentTeamName = tostring(LocalPlayer.Team.Name)
            end
        end)

        local chooseTeamVisible = false
        pcall(function()
            local pGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:FindFirstChild("PlayerGui")
            local mainGui = pGui and pGui:FindFirstChild("Main")
            local chooseTeam = mainGui and mainGui:FindFirstChild("ChooseTeam")
            if chooseTeam and chooseTeam.Visible then
                chooseTeamVisible = true
                local container = chooseTeam:FindFirstChild("Container")
                local teamBtn = container and container:FindFirstChild(targetTeam)
                local frame = teamBtn and teamBtn:FindFirstChild("Frame")
                local vp = frame and frame:FindFirstChild("ViewportFrame")
                local clickBtn = (vp and vp:FindFirstChildOfClass("TextButton"))
                    or (teamBtn and teamBtn:FindFirstChildOfClass("TextButton"))
                    or teamBtn
                if clickBtn and (forceNow or (os.clock() - (State.LastSelectTeamClock or 0)) >= 1.2) then
                    triggerGuiButton(clickBtn)
                end
            end
        end)

        if currentTeamName == targetTeam and not chooseTeamVisible then
            return
        end

        if not forceNow and (os.clock() - (State.LastSelectTeamClock or 0)) < 1.2 then
            return
        end
        State.LastSelectTeamClock = os.clock()

        pcall(function()
            CommF_:InvokeServer("SetTeam", targetTeam)
        end)
    end
end

if Config.AutoSelectTeam then
    task.spawn(function()
        pcall(ensureSelectedTeam, true)
    end)
end

-- ============================================================================
-- HỆ THỐNG TRÁI ÁC QUỶ (RANDOM 1 LẦN / AUTO RANDOM / AUTO NHẶT / AUTO CẤT)
-- ============================================================================
State.FruitSystem = {}

function State.FruitSystem.resolveFruitStoreKey(tool)
    if not tool then return nil end
    local okAttr, orig = pcall(function()
        return tool.GetAttribute and tool:GetAttribute("OriginalName")
    end)
    if okAttr and type(orig) == "string" and #orig > 0 then
        return orig
    end
    local name = tostring(tool.Name or "")
    if string.find(name, "-", 1, true) then
        return name
    end
    local base = string.gsub(name, "%s+[Ff]ruit$", "")
    base = string.gsub(base, "^%s+", "")
    base = string.gsub(base, "%s+$", "")
    if #base > 0 then
        return base .. "-" .. base
    end
    return name
end

function State.FruitSystem.isPhysicalFruitTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    local name = tostring(tool.Name or "")
    local hasHandle = (tool:FindFirstChild("Handle") ~= nil)
    if not hasHandle then return false end
    if string.find(name, "Fruit", 1, true) then
        return true
    end
    local okAttr, orig = pcall(function()
        return tool.GetAttribute and tool:GetAttribute("OriginalName")
    end)
    if okAttr and type(orig) == "string" and #orig > 0 then
        return true
    end
    return false
end

function State.FruitSystem.storeAllFruits(manualTrigger)
    local storedCount = 0
    local containers = { LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }
    for _, cont in ipairs(containers) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if State.FruitSystem.isPhysicalFruitTool(item) then
                    local storeKey = State.FruitSystem.resolveFruitStoreKey(item)
                    if storeKey then
                        local ok, res = pcall(function()
                            return CommF_:InvokeServer("StoreFruit", storeKey, item)
                        end)
                        if ok and res ~= false then
                            storedCount = storedCount + 1
                        end
                    end
                end
            end
        end
    end
    if storedCount > 0 and updateStatusUI then
        updateStatusUI(string.format("📦 Đã cất %d Trái Ác Quỷ vào kho!", storedCount), Color3.fromRGB(82, 226, 154))
    elseif manualTrigger and updateStatusUI then
        updateStatusUI("📦 Không tìm thấy Trái Ác Quỷ nào trong Balo để cất", Color3.fromRGB(250, 204, 96))
    end
    return storedCount
end

function State.FruitSystem.countOwnedPhysicalFruits()
    local cnt, latestName = 0, nil
    local containers = { LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }
    for _, cont in ipairs(containers) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if State.FruitSystem.isPhysicalFruitTool(item) then
                    cnt = cnt + 1
                    latestName = item.Name
                end
            end
        end
    end
    return cnt, latestName
end

function State.FruitSystem.getGuiDeepText(guiObj)
    local parts = {}
    if not guiObj then return "" end
    if guiObj:IsA("TextButton") or guiObj:IsA("TextLabel") or guiObj:IsA("TextBox") then
        local t = tostring(guiObj.Text or "")
        if #t > 0 then table.insert(parts, t) end
    end
    for _, desc in ipairs(guiObj:GetDescendants()) do
        if desc:IsA("TextLabel") or desc:IsA("TextButton") then
            local t = tostring(desc.Text or "")
            if #t > 0 then table.insert(parts, t) end
        end
    end
    return table.concat(parts, " ")
end

function State.FruitSystem.isGuiActuallyVisible(guiObj)
    local cur = guiObj
    while cur and cur ~= game do
        if cur:IsA("ScreenGui") then
            if cur.Name == "MaidHub_V5_AllInOne" then return false end
            if not cur.Enabled then return false end
            return true
        elseif cur:IsA("GuiObject") then
            if not cur.Visible then return false end
        end
        cur = cur.Parent
    end
    return false
end

function State.FruitSystem.clickGuiButtonReliably(btn)
    if not btn then return end
    triggerGuiButton(btn)
    pcall(function()
        local vim = safeGetService("VirtualInputManager")
        if vim and btn.AbsolutePosition and btn.AbsoluteSize and btn.AbsoluteSize.X > 4 and btn.AbsoluteSize.Y > 4 then
            local mf = State.MainFrameRef
            local wasVisible = (mf and mf.Visible) == true
            if wasVisible then mf.Visible = false end
            task.wait(0.03)
            local inset = (GuiService and GuiService.GetGuiInset and GuiService:GetGuiInset()) or Vector2.new(0, 36)
            local cx = math.floor(btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5 + inset.X)
            local cy = math.floor(btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + inset.Y)
            vim:SendMouseMoveEvent(cx, cy, game)
            task.wait(0.03)
            vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
            task.wait(0.05)
            vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
            task.wait(0.04)
            if wasVisible and mf then mf.Visible = true end
        end
    end)
end

function State.FruitSystem.clickZiolesGachaUI()
    local clicked = false
    pcall(function()
        local pGui = LocalPlayer:FindFirstChild("PlayerGui")
        if not pGui then return end

        local dialogueBtn = nil
        local gachaPriceBtn = nil

        for _, gui in ipairs(pGui:GetDescendants()) do
            if (gui:IsA("TextButton") or gui:IsA("ImageButton")) and State.FruitSystem.isGuiActuallyVisible(gui) then
                local txt = State.FruitSystem.getGuiDeepText(gui)
                local tLower = string.lower(txt)
                local nLower = string.lower(tostring(gui.Name or ""))

                -- 1. Nút hội thoại Zioles: "Mua Trái Blox Ngẫu Nhiên" / "Random Fruit"
                if string.find(tLower, "ngẫu nhiên", 1, true)
                    or string.find(tLower, "random fruit", 1, true)
                    or string.find(tLower, "buy random", 1, true)
                then
                    dialogueBtn = gui
                end

                -- 2. Nút xanh mua giá Beli trên "Hộp Gacha của Zioles" (VD: "446,350" hoặc "446.350" hoặc nút Buy trong khung Gacha)
                local hasPriceNum = (string.find(txt, "%d+[,%.]%d%d%d") ~= nil)
                if (hasPriceNum or nLower == "buybutton" or nLower == "rollbutton" or nLower == "purchase")
                    and not string.find(tLower, "robux", 1, true)
                    and not string.find(tLower, "r$", 1, true)
                then
                    local anc = gui.Parent
                    local isGachaContainer = false
                    for _ = 1, 6 do
                        if not anc or anc == pGui then break end
                        local aLower = string.lower(tostring(anc.Name or ""))
                        if string.find(aLower, "gacha", 1, true)
                            or string.find(aLower, "zioles", 1, true)
                            or string.find(aLower, "cousin", 1, true)
                            or string.find(aLower, "spin", 1, true)
                        then
                            isGachaContainer = true
                            break
                        end
                        -- Kiểm tra tiêu đề con trong khung (VD: "Hộp Gacha của Zioles" / "Zioles' Gacha" / "Truyền Thuyết")
                        for _, sib in ipairs(anc:GetChildren()) do
                            if sib:IsA("TextLabel") then
                                local sLow = string.lower(tostring(sib.Text or ""))
                                if string.find(sLow, "gacha", 1, true) or string.find(sLow, "zioles", 1, true) then
                                    isGachaContainer = true
                                    break
                                end
                            end
                        end
                        if isGachaContainer then break end
                        anc = anc.Parent
                    end
                    if isGachaContainer then
                        gachaPriceBtn = gui
                    end
                end
            end
        end

        if gachaPriceBtn then
            State.FruitSystem.clickGuiButtonReliably(gachaPriceBtn)
            clicked = true
        elseif dialogueBtn then
            State.FruitSystem.clickGuiButtonReliably(dialogueBtn)
            clicked = true
        end
    end)
    return clicked
end

function State.FruitSystem.findZiolesNpc()
    local foundObj, foundCF = nil, nil
    pcall(function()
        local npcs = workspace:FindFirstChild("NPCs")
        if npcs then
            for _, npc in ipairs(npcs:GetChildren()) do
                local nLower = string.lower(tostring(npc.Name or ""))
                if string.find(nLower, "blox fruit gacha", 1, true)
                    or string.find(nLower, "zioles", 1, true)
                    or string.find(nLower, "gacha", 1, true)
                    or string.find(nLower, "cousin", 1, true)
                then
                    foundObj = npc
                    foundCF = getObjectCFrame(npc)
                    break
                end
            end
        end
    end)
    return foundObj, foundCF
end

function State.FruitSystem.randomFruitOnce(manualTrigger)
    if State.IsRollingFruit then return false end
    State.IsRollingFruit = true

    local beforeBeli = State.getPlayerCurrency()
    local beforeCount = State.FruitSystem.countOwnedPhysicalFruits()

    local function checkSucceeded()
        local afterBeli = State.getPlayerCurrency()
        local afterCount, latestName = State.FruitSystem.countOwnedPhysicalFruits()
        if afterCount > beforeCount or (beforeBeli > 0 and afterBeli < beforeBeli) then
            if updateStatusUI then
                local suffix = latestName and (" -> Nhận: " .. tostring(latestName)) or "!"
                updateStatusUI("🎉 Random Trái Ác Quỷ thành công" .. suffix, Color3.fromRGB(82, 226, 154))
            end
            if Config.AutoStoreFruit then
                task.delay(1.2, function()
                    pcall(State.FruitSystem.storeAllFruits, false)
                end)
            end
            return true
        end
        return false
    end

    local function finishRoll(ok)
        State.IsRollingFruit = false
        return ok
    end

    if manualTrigger and updateStatusUI then
        updateStatusUI("🎲 Đang gửi yêu cầu Random Trái Ác Quỷ...", Color3.fromRGB(88, 166, 255))
    end

    -- Tầng 1 (Không bao giờ treo): Gọi chuẩn CommF_ Cousin Check + Buy (kèm các biến thể tham số mới)
    local lastStringResp = nil
    task.spawn(function()
        pcall(function() CommF_:InvokeServer("Cousin", "Check") end)
        local ok, r = pcall(function() return CommF_:InvokeServer("Cousin", "Buy") end)
        if ok and type(r) == "string" and #r > 0 then lastStringResp = r end
    end)
    task.spawn(function()
        pcall(function() CommF_:InvokeServer("Cousin", "Buy", "Standard") end)
        pcall(function() CommF_:InvokeServer("Cousin", "Buy", "Normal") end)
    end)
    task.wait(0.6)
    if checkSucceeded() then return finishRoll(true) end

    if lastStringResp then
        local low = string.lower(lastStringResp)
        if string.find(low, "wait", 1, true) or string.find(low, "come back", 1, true) or string.find(low, "hour", 1, true) or string.find(low, "giờ", 1, true) then
            if manualTrigger and updateStatusUI then
                updateStatusUI("⏳ Zioles: " .. lastStringResp, Color3.fromRGB(250, 204, 96))
            end
            return finishRoll(false)
        end
    end

    -- Tầng 2 (Không bao giờ treo): Dò động Remote Gacha mới trong ReplicatedStorage.Modules.Net & Remotes
    pcall(function()
        local searchRoots = {
            ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net"),
            ReplicatedStorage:FindFirstChild("Remotes")
        }
        for _, rootFolder in ipairs(searchRoots) do
            if rootFolder then
                for _, rem in ipairs(rootFolder:GetDescendants()) do
                    local rLower = string.lower(tostring(rem.Name or ""))
                    if string.find(rLower, "gacha", 1, true) or string.find(rLower, "cousin", 1, true) then
                        if rem:IsA("RemoteFunction") then
                            task.spawn(function() pcall(function() rem:InvokeServer("Buy") end) end)
                            task.spawn(function() pcall(function() rem:InvokeServer("Roll") end) end)
                            task.spawn(function() pcall(function() rem:InvokeServer("Standard") end) end)
                            task.spawn(function() pcall(function() rem:InvokeServer("Normal") end) end)
                            task.spawn(function() pcall(function() rem:InvokeServer() end) end)
                        elseif rem:IsA("RemoteEvent") then
                            pcall(function() rem:FireServer("Buy") end)
                            pcall(function() rem:FireServer("Roll") end)
                            pcall(function() rem:FireServer() end)
                        end
                    end
                end
            end
        end
    end)
    task.wait(0.65)
    if checkSucceeded() then return finishRoll(true) end

    -- Tầng 3 (Chuẩn Hộp Gacha của Zioles bản v26+): Bấm thẳng nút trên Hộp Gacha hoặc tự mở NPC Zioles nếu đứng gần (<= 65 studs)
    if State.FruitSystem.clickZiolesGachaUI() then
        task.wait(0.9)
        if checkSucceeded() then return finishRoll(true) end
    end

    local ziolesFallbackBySea = {
        [1] = CFrame.new(-1311, 20, 173),      -- Jungle (Sea 1)
        [2] = CFrame.new(-381, 73, 297),       -- Cafe (Sea 2)
        [3] = CFrame.new(-12550, 337, -7480)   -- Mansion (Sea 3)
    }

    local npcObj, npcCF = State.FruitSystem.findZiolesNpc()
    local targetZiolesCF = npcCF or ziolesFallbackBySea[CurrentSea]
    local root = getCharacterRoot()

    if targetZiolesCF and root then
        local savedReturnCF = root.CFrame
        local needReturn = false
        local dist = (root.Position - targetZiolesCF.Position).Magnitude

        -- CHỈ tự bay tới Zioles khi người dùng chủ động bấm nút Random 1 lần (manualTrigger == true)!
        -- Khi chạy ngầm AutoRandomFruit (manualTrigger == false), KHÔNG kéo nhân vật rời khỏi bãi Farm Level!
        if dist > 20 then
            if not manualTrigger then
                return finishRoll(false)
            end
            needReturn = true
            local flyDeadline = os.clock() + 35.0
            State.ManualIslandTarget = { Name = "Zioles (Gacha)", CFrame = targetZiolesCF }
            while State.Running and os.clock() < flyDeadline do
                root = getCharacterRoot()
                if not root then break end
                local curDist = (root.Position - targetZiolesCF.Position).Magnitude
                if curDist <= 18 then break end
                if updateStatusUI then
                    updateStatusUI(string.format("🎲 Đang tự bay tới Zioles để Random Trái (%dm)...", math.floor(curDist)), Color3.fromRGB(88, 166, 255))
                end
                moveToTarget(targetZiolesCF)
                task.wait(0.15)
            end
            State.ManualIslandTarget = nil
            npcObj, npcCF = State.FruitSystem.findZiolesNpc()
            if npcCF then targetZiolesCF = npcCF end
        end

        root = getCharacterRoot()
        if root and (root.Position - targetZiolesCF.Position).Magnitude <= 35 then
            interactWithNpcOrObject(npcObj, targetZiolesCF)
            task.wait(0.45)
            State.FruitSystem.clickZiolesGachaUI()
            task.wait(0.55)
            State.FruitSystem.clickZiolesGachaUI()
            task.wait(1.0)
            local rolledOk = checkSucceeded()

            -- Tự bay mượt trở lại vị trí cũ nếu ban đầu bấm Random từ xa
            if needReturn and savedReturnCF and not isAnyAutomationActive() then
                State.ManualIslandTarget = { Name = "Vị trí cũ", CFrame = savedReturnCF }
            end
            if rolledOk then return finishRoll(true) end
        end
    end

    if manualTrigger and updateStatusUI then
        updateStatusUI("🎲 Chưa mua được Trái (có thể đang hồi 2 giờ hoặc chưa đủ Beli)", Color3.fromRGB(250, 204, 96))
    end
    return finishRoll(false)
end

function State.FruitSystem.findDroppedWorldFruit()
    local bestObj, bestHandle, bestDist = nil, nil, math.huge
    local root = getCharacterRoot()
    local myPos = root and root.Position or Vector3.new(0, 0, 0)

    for _, obj in ipairs(workspace:GetChildren()) do
        local nLower = string.lower(tostring(obj.Name or ""))
        local isCandidate = false
        if obj:IsA("Tool") and string.find(nLower, "fruit", 1, true) then
            isCandidate = true
        elseif obj:IsA("Model") and (nLower == "fruit " or nLower == "fruit" or string.find(nLower, "fruit", 1, true)) then
            isCandidate = true
        end
        if isCandidate then
            local handle = obj:FindFirstChild("Handle") or obj:FindFirstChild("Fruit") or obj:FindFirstChildWhichIsA("BasePart")
            if handle and handle:IsA("BasePart") then
                local d = (handle.Position - myPos).Magnitude
                if d < bestDist then
                    bestDist = d
                    bestObj = obj
                    bestHandle = handle
                end
            end
        end
    end
    return bestObj, bestHandle, bestDist
end

function State.FruitSystem.stepFruitAutomation()
    -- 1. Auto Random Trái Ác Quỷ định kỳ (chạy nền task.spawn mỗi 45s, KHÔNG chặn vòng lặp Farm Level!)
    if Config.AutoRandomFruit and not State.IsRollingFruit and (os.clock() - (State.LastAutoRandomFruitClock or 0)) >= 45.0 then
        State.LastAutoRandomFruitClock = os.clock()
        task.spawn(function()
            pcall(State.FruitSystem.randomFruitOnce, false)
        end)
    end

    -- 2. Auto Cất Trái Ác Quỷ trong Balo định kỳ (chạy nền task.spawn mỗi 2.5s, KHÔNG chặn vòng lặp Farm Level!)
    if Config.AutoStoreFruit and (os.clock() - (State.LastAutoStoreFruitClock or 0)) >= 2.5 then
        State.LastAutoStoreFruitClock = os.clock()
        task.spawn(function()
            pcall(State.FruitSystem.storeAllFruits, false)
        end)
    end

    -- 3. Auto Nhặt Trái Ác Quỷ rơi trên bản đồ
    if Config.AutoCollectFruit then
        local fObj, fHandle, dist = State.FruitSystem.findDroppedWorldFruit()
        if fObj and fHandle then
            State.TargetWorldFruit = fObj
            State.LockedMob = nil
            State.PosMon = nil
            State.DisableNoClip = false
            local root = getCharacterRoot()
            if root then
                moveToTarget(fHandle.CFrame)
                if dist <= 22 then
                    pcall(function()
                        if firetouchinterest then
                            firetouchinterest(root, fHandle, 0)
                            firetouchinterest(root, fHandle, 1)
                        end
                    end)
                end
                if updateStatusUI then
                    updateStatusUI(string.format("🍏 Đang bay tới nhặt Trái Ác Quỷ: %s (%dm)", tostring(fObj.Name), math.floor(dist)), Color3.fromRGB(82, 226, 154))
                end
            end
            return true
        else
            State.TargetWorldFruit = nil
        end
    else
        State.TargetWorldFruit = nil
    end

    return false
end

task.spawn(function()
    while State.Running do
        task.wait(0.12)
        if State.IsHopping then
            local lastProgress = State.HopLastProgressClock or State.HopStartedClock or os.clock()
            if (os.clock() - lastProgress) >= 45.0 then
                HopSystem.cancelHop("⚠️ Phiên Hop bị treo quá 45s -> Đã tự động đặt lại")
            end
        end
        if not State.IsHopping then
            if updateMoonButtonText then pcall(updateMoonButtonText) end

            local triggeredMoonHop = false
            -- Nếu đang trong chu trình tìm Server Trăng Mục Tiêu (chờ 2.0s đồng bộ Sky/ClockTime khi mới vào phòng)
            if Config.AutoHopNearFullMoon then
                if (os.clock() - (State.ScriptStartClock or 0)) < 2.0 then
                    if updateStatusUI then
                        updateStatusUI("🌕 Đang đọc pha Mặt Trăng & giờ server...", Color3.fromRGB(255, 225, 120))
                    end
                    triggeredMoonHop = true
                else
                    local moon = getMoonPhaseInfo()
                    if moon.Loaded and moon.IsTargetMoon then
                        Config.AutoHopNearFullMoon = false
                        saveConfig()
                        if updateMoonButtonText then pcall(updateMoonButtonText) end
                        if updateStatusUI then
                            updateStatusUI("🎉 ĐÃ VÀO ĐÚNG " .. moon.Name .. " (" .. moon.TimeStr .. ") -> Đã dừng Hop!", Color3.fromRGB(115, 255, 165))
                        end
                    else
                        hopToServer("Normal", moon.ShortName .. " (" .. moon.TimeStr .. ") -> Tìm T4 Lặn / Trời T5")
                        triggeredMoonHop = true
                    end
                end
            end
            if not triggeredMoonHop then

            -- Nếu bật "🏴‍☠️ Auto Chọn Phe" -> Tự động chọn Hải Tặc / Hải Quân nếu chưa vào phe hoặc phe chưa khớp
            if Config.AutoSelectTeam then
                pcall(ensureSelectedTeam, false)
            end

            -- Nếu bật nút "🔔 Tự Động Triệu Hồi Kata" độc lập thì luôn tự gọi mở cổng ở Sea 3
            if Config.AutoSummonKata and CurrentSea == 3 then
                pcall(trySummonKataPortal, 2.0)
            end

            if not Config.AutoTrainRaceV4 or (State.ActiveMainMode and State.ActiveMainMode ~= "TrainV4") then
                State.IsHoveringV4Sky = false
            end
            if not Config.AutoTrialRaceV4 and not Config.AutoFlyBuyGear then
                State.DisableNoClip = false
            end

            -- Xử lý Auto Random / Auto Cất / Auto Nhặt Trái Ác Quỷ (nếu đang bay nhặt trái thì ưu tiên nhặt trước)
            local collectingFruit = false
            if Config.AutoRandomFruit or Config.AutoStoreFruit or Config.AutoCollectFruit then
                local okF, isCol = pcall(State.FruitSystem.stepFruitAutomation)
                if okF and isCol then
                    collectingFruit = true
                end
            else
                State.TargetWorldFruit = nil
            end

            -- Ưu tiên cao nhất: Nếu đang nhặt Trái Ác Quỷ hoặc đang bấm bay tới một Đảo trong tab Dịch Chuyển
            if collectingFruit then
                -- Đang bay nhặt trái ác quỷ rơi trên bản đồ
            elseif State.ManualIslandTarget then
                pcall(function()
                    local target = State.ManualIslandTarget
                    local root = getCharacterRoot()
                    if not root or not target then return end
                    State.LockedMob = nil
                    State.PosMon = nil
                    State.DisableNoClip = false

                    if target.IsTempleOfTime then
                        if ensureInsideTempleOfTime() then
                            State.ManualIslandTarget = nil
                            stopTween()
                            removeAntiFall()
                            if updateStatusUI then
                                updateStatusUI("✅ Đã vào Đền Thời Gian (Temple of Time)!", Color3.fromRGB(82, 226, 154))
                            end
                        end
                        return
                    end

                    if target.EntranceVec and State.enterSpotPortalIfNeeded then
                        if not State.enterSpotPortalIfNeeded(target) then
                            return
                        end
                    end

                    local destCF = target.CFrame
                    local dist = (root.Position - destCF.Position).Magnitude
                    if dist <= 18 then
                        State.ManualIslandTarget = nil
                        stopTween()
                        removeAntiFall()
                        if updateStatusUI then
                            updateStatusUI("✅ Đã tới đảo: " .. tostring(target.Name) .. "!", Color3.fromRGB(82, 226, 154))
                        end
                        return
                    end

                    moveToTarget(destCF)
                    if updateStatusUI then
                        updateStatusUI(string.format("🗺️ Đang bay tới %s (%dm)...", tostring(target.Name), math.floor(dist)), Color3.fromRGB(88, 166, 255))
                    end
                end)
            -- Ưu tiên đúng chức năng người dùng vừa bật gần nhất (ActiveMainMode), không bị kẹt bởi toggle cũ
            elseif State.ActiveMainMode == "TrialV4" and Config.AutoTrialRaceV4 then
                pcall(executeAutoTrialRaceV4Step)
            elseif State.ActiveMainMode == "BuyGear" and Config.AutoFlyBuyGear then
                pcall(executeFlyBuyGearStep)
            elseif State.ActiveMainMode == "TrainV4" and Config.AutoTrainRaceV4 then
                pcall(executeTrainRaceV4Step)
            elseif State.ActiveMainMode == "Kata" and Config.AutoFarmKata then
                pcall(executeKataFarmStep)
            elseif State.ActiveMainMode == "Material" and Config.AutoMaterial then
                pcall(executeSingleMaterialStep)
            elseif State.ActiveMainMode == "Godhuman" and Config.AutoGodhuman then
                pcall(executeGodhumanStep)
            elseif State.ActiveMainMode == "Level" and Config.AutoFarmLevel then
                local okLv, errLv = pcall(executeLevelFarmStep)
                if not okLv and updateStatusUI then
                    updateStatusUI("⚠️ Lỗi Farm Level: " .. tostring(errLv), Color3.fromRGB(220, 76, 98))
                end
            elseif Config.AutoTrialRaceV4 then
                pcall(executeAutoTrialRaceV4Step)
            elseif Config.AutoFlyBuyGear then
                pcall(executeFlyBuyGearStep)
            elseif Config.AutoTrainRaceV4 then
                pcall(executeTrainRaceV4Step)
            elseif Config.AutoFarmKata then
                pcall(executeKataFarmStep)
            elseif Config.AutoGodhuman then
                pcall(executeGodhumanStep)
            elseif Config.AutoMaterial then
                pcall(executeSingleMaterialStep)
            elseif Config.AutoFarmLevel then
                local okLv, errLv = pcall(executeLevelFarmStep)
                if not okLv and updateStatusUI then
                    updateStatusUI("⚠️ Lỗi Farm Level: " .. tostring(errLv), Color3.fromRGB(220, 76, 98))
                end
            else
                stopTween()
                removeAntiFall()
                State.PosMon = nil
                State.LockedMob = nil
            end
            end
        end
    end
end)

-- ============================================================================
-- 9. GIAO DIỆN STAR HUB V4.3 (VUỐT LÊN/XUỐNG MƯỢT, CHỈNH TỐC ĐỘ +1, AUTO SAVE)
-- ============================================================================
-- Hàm gắn ScreenGui an toàn tuyệt đối (bọc pcall ngay tại bước gán .Parent để chống lỗi
-- "The current thread cannot access 'CoreGui' (lacking capability Plugin)" trên các Executor thiếu quyền PluginSecurity!)
local function mountSafeScreenGui(gui)
    -- 1. Thử gắn vào gethui() nếu Executor hỗ trợ
    if gethui then
        local ok = pcall(function()
            local hui = gethui()
            if hui then
                gui.Parent = hui
            end
        end)
        if ok and gui.Parent then
            return gui.Parent
        end
    end

    -- 2. Thử gắn vào CoreGui BÊN TRONG pcall (nếu Executor chặn quyền Plugin trên CoreGui, pcall sẽ bắt lỗi êm ái và chuyển xuống bước 3!)
    if CoreGui then
        local ok = pcall(function()
            local _ = CoreGui.Name
            gui.Parent = CoreGui
        end)
        if ok and gui.Parent == CoreGui then
            return CoreGui
        end
    end

    -- 3. Fallback an toàn 100% trên mọi Executor: gắn vào LocalPlayer.PlayerGui (với ResetOnSpawn = false để giữ nguyên UI khi chết!)
    local pGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        or LocalPlayer:FindFirstChild("PlayerGui")
        or LocalPlayer:WaitForChild("PlayerGui", 5)
    if pGui then
        pcall(function()
            gui.Parent = pGui
        end)
        return pGui
    end
    return nil
end

-- ============================================================================
-- AVATAR HÌNH TRÒN MAID HUB (NHÚNG TRỰC TIẾP TỪ ẢNH "bê trà 1.jpg" ĐÃ CẮT TRÒN)
-- ============================================================================
local MaidHubAvatarFileName = "MaidHub_Avatar_Circle.png"
local MaidHubAvatarBase64 = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAMAAAD04JH5AAADAFBMVEX9+vwAAADz6PLn2fEqKDiUwv6Qu/3SyOvU1vTOxtQZGTDGutS4tdHY1Ng2NEquyPb22dauqc6wt+v94d240/spKkauqeasprXX5PzyycjGuerpqqyRmdB/v/+YlrKUpNcVFRWQqOVFRUWqqv9MRVNEOkuMiaymmrHNp6sjHSuGi5SsuMsA//8mJiY1NTXhzPjOtrZ4dorttba3tLmq//80MD2Nh5I2NjZuZ3R3mNIeIDtmZpqlncsLDSZZV2pmWmlJSGi0lZkCN4Q5NzsCAjUzPGNVqv9zdHh4dXyGeo1kZWtra4ptuOzQm6RJW4aYlp2Zo7G1xNzJl5YFBQsbJEQMN3U6RGupiJAXZcc0NGdVVatbebBnZ2dteqtmmc1///+MdXmUnOIBKXUHRpAIVKwsZrZxc4xngrSIaG+Fi8yjq7q4xtpSVFRWZo9yh8mPl6IKCBhEJi5QhsmMkp3FrsXuvMEAAP8vLy8tLVcsV1c0aGg0Z5tBQUFAQIBXVlZAgMBlZ3t/f/92pduBgYGAgMCSmaqZmf+AwMD///8aGRweHSQETaMYYrkpec5JMj1YUVpFkttsU1yapMaUuNm1Z0ywenWvjand8/01KzI7OEAtM088VIQ3htNBPkRSVGlQbqRYg7hepNxYruRiS1Rra4J6foJ0e5h7gZN5hqx6s9uFh52EiqSEjbSKlLWYpLePo7arWT2nssIMDBQXFR8YFyIWFiQdHkECWcIlFB4oLEI+P1w9QFU5Q2Q5RmsxbMAxc7xGRFFTUVRSWoddtexiXGlzdH52f7V+go59gpB9jrJ8kLx/qOZ8xPODS0+HaHeAe6axXEChfImhneC0oJzUwL7in6LywbwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADlSQLCAAABAHRSTlP/AP/////+//7////+///9//7+//z//////////wT9/Rb+RQP///////+PygEqBf//////A///N////wX/////////RQX/A3T//W3////3/63a/zL//////wUE/AX+BQL///////+S/f//tvtS//+c////lv//AQYGBgUFBAQDBI4C/wQEsgUEASYq/////////9L//////0dJrv//SnL//////4t+rf/G/62szMjG//++Rf9Acv///4xj/7fX//9jY8n/coq+laW1/////6X//////////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAupzCrwAAFoxJREFUeNq1m4V/G1fywJ/ek/ftW961pZVkWbIMshzHDLFTx5A0DTfQUCFt0iRN0pSu16Pfce96zFc4ZuYfMzPz7+/5zczuCgyx1OTeJ7YsOd75vpl5M/OIpTps73y87wF46e8fGBjYFTf4sb8fPnyg7/F3dvo81sl/vv/dfbtB9sD3T4319PS4bleXBq2ry3Xh7dip7w8Axe6+d9//6wG4//19IPyZ50/3uF0gFNvGF7fn9PPPAETf+++/5wATIH380FiPi9I0LRKoxS1CoE811/3F0XFgmLinAA8PpvqPkvRICvRVz3HO4sZ5Todfxmya5v7iL/tTgw/fM4BHBlPjb02ka66eYxuabXOmOAMMVBAyuO7fj6cGH7knAO8dTA38Zk/03K6eTcIZV8rjtqUYKYTnXC0i7Tl1IDX43rsGmJhLDYz1xI/kbHNTNn2qzOSXQsoY1x07kJqbuDsAUP4pFA9Py7GtmhLRqzSjHzjTpWAcbYF/9AoY4i4A3jeY2qXTk7bsPMkX0W+EKTnJ51KnT3IRt/63qcH3vVkA0L7rkni2TQPPiwk4qYBDQ28kFklacG+DHd4UwP19qVd60Jbbikf5jCMAR1f06Y2QIF+QL+jcpb//h1Tf/Z0D/EZqj0sjPretfGaT8nWBXVZyGV4FaAS+CzQF+ALTKWpae+BxHQIMpg5h9zWd3aGpSPkok5kF32LC5rYCJYBo08Tv4I4YKd2j2/riNgBz/U8ju8vvIN22bfJ8IZDAt1TcbBu+lCkSpyAlPN0/1wlA3/hpVH/PnXrPualLnVQAjgcSLeizENIqwAu8lRAZwCeg9SDB6fG+9gHm9ujoPbk7yqehZ+Ir9Do8srpS9atHTETgwpa6rmY9hvLRDPg0fc9cmwATgyj/DupXIbM9dDyphO9LwcOVTHro8KKTqYLlsc9cKj2nLKXTGGHcQn3qewYn2gGYeGAPmX/73lvTONjxwaaSpqkOp9NpZ8VJZ1anh1bBNFyH0ahQCVGc5qZkFBL2PDCxM8BE356encz/w1mddAtj3VShY6SjNjzkrC2QApQOlgAC3fRIvhQKO9WzZ3OZsAmgj/p/J/mMP6grHOsUfhYS8aCFzPCwSQBCgXAEkJYS4JyosB7SQd9OAH1k/zvKZ+zcbduD+AMWVkca8tNp8ARye/ABPSbQLd/3yWDCJT/ouzNA33gb8tlXn2W+wKirFpvlp9Oj09HAg1/pSVO+xNgslE0EG0djK8B9/ae1neXb00/qLy9JKdV0q/z0aBgDcL3RlAJtCQhbNsbW0/33bQ/wrt1P39n/4wxgPfnNb3/thqlKG+SnHYgB6ByiGUCHnK0ryNyKoQ6e3v2u7QAmBg/h/9hBPofi69yTf/65r32r5JDQJoAhlE8AIhaey+VgLIBsbusWY9i/Qy3hgLU4IHoq30kBHmfPPnn1xc99+urZdNrINMk3DscAiQpAeO6NnA6RC3xAAgCPBuPWAPelsP85tlOD55ee3H/9c5+6du2c0aIA42QCgE6Qo+6/8QbTb2O89k0LCyXUQeq+rQAe/uCpNgYAdAUQvKv7z12/9slrVw3HceIRiAAhawaAxuDl9hdzVLxB0GBRODj1wYe3AJgbgN+5O8qPUvCzT57b/8lrn7wKkh1ygwhDNQAEAeTY7V8eB61CxMCoiX8KhVrPwNxmgMgAO8qnIoQLsMH+/VevnsO+oxJiRSgsx2IECeJB9fqPu47DNArSsxyxyIKtRkgA3vPELgwTbQBAkDFN86v7sZ2lYRABgBHmsTjjiQ1APkTr3Bf/pev48ZxvSVn8JT0BQ92uJ96zAWBuvKctBTDLVAoARs7t33/ubDz6CQIo0rH2IwBKFrmcexxaF6Rt5VvRI9DVxudaAR6jEJRrA4DNSohtcsQ4t98YbQpBZATschQJYYJC5TKMhR8fP/7XS0FZ+uW4xMhROHqsBWAQPLDLZW21kxBXxPQLRrN8JBhGAJHIB/8nAF3/4neOf7scBKpYCWITQ7ndMzDYDPCh3WPtGQDb59OhkEOGsSEOO46x2gQAomksQFJ8+Tsgv1z0tQQAjTC2+0NNAB9GBfS0J98eNoxFK72pOenhM5I3DUN6g/EwWAoC+eKnisH1cvwMlDbw4QbAY6gArU0FnISA88JnNwOkjdd6sSyOCHIRAAVkKQFg6eL1R3//W8lDNFTBY3WAj467bSuADaWN0VFS/+gGgt5apIGo6UEdQNddvXzx2qcuvsgaKnDHP5oATOx+q7ZzEkriwBDUgBFA4gQRiHHTawGQQUtOrly8eP3iUiIEopH21t0TMcDj/W0F4aiFWAMTwGgCEL/W+EwDQG8GwPIo+PTF69derA90DMj9j8cAHzvabgwA9NnFRHZ9GEavQx7PK9GkgXILgPz0n1WuX6yHWowFRz8WAdyXGtPaHoNKrSYi68OQ3o1e4ADQMAG3irlmAP3FG5XyUkPPYIMxzAgMC9H2xyCbtYdI6N4mgKjNAIDZAMi9NNICIIRfCZoMjTKxQAWA3Ye62nZBABhO7N4CYKx63dwzqR4jH8iZGwGsslYJGrYEoYd2IwBZoN0gwGftSOlGmiLhfCx/Pr3OAACSfgKgv+1Ew/4oXxSKQdAAgFBANmCpvv4OLABT/6j/NBQz8/MxwdDQFPc8L89hqkoeAAA1EMzhS+gFApDFwLVYiw36+wDgiWfctscAs+2Tow0NzNcBbq5OTYXhf6+reBwgQG8dINCjYdECAOPAfeaJFHtH6vn2LQAAK7EGKBkhACDMD08dpgSQl2YMIKU3JQkAYnIEIMpaMwDa4PnUO9gjqdNtJ2IAmK274AsI4MzPYy22XltgYAHuTb6UAKjauh/6Cu2PAGgYv+LebnoWhP/TqUfYR9AF9HYB+GEq/tAHhl6gKsRx5kcX2ULIQHw+L8x4XqCUN6Obpq4sAHApMU0CgGp6lo5O8BH2wACQtOsCkIoWhqIROMUXYoB0+rJarJECAGASOwsK8Lz/U1MmlxaaQGCanLSuuM09zYHmBx5gbz/UfiYGDQxBOQAAxkr+hLcIBG95CyjkD0bT84vhVN7zVB4BODdhGgBv8vwlE3wwApDBUgsA5uRDb2epU+3HYYjEjiINGJffNlO7iXUYEKxU14bSo6PDU55n5qO5oWnybnjjiREEkBGAdSVoAYCen4JhONaBD4KtrUgDC97bem+mh5Fg+Fjx0qVLzx757ne97jxYAQBU3pyprV++fHlxBIRnEWASACoVnbd64ViKdRKGGIPRNk8A6zzfewGdYPgzwyvF0nT1mMkvYDDC9XOhvAufmYdo8dvpmyECSAQoWEG5BYBCEetoELDDjDmRBvhMb82JCFbBy90FmDRDOuCeEHmPXxiaPnZsxQxXR1dNGSCAFFkAaFn7o2HAOhoEvA4wlJ+ZqQ0NI0B66CVdtxRFom761s2PlfzqsRHhff5ffR2lF4ScBAC/xdg0DBBA423HoQUYiDQMIfvNzHz+szQMh/N5cDrudXdHJXl3t+fDVGzBYyOv1ZYFABRMAPCtwLrdLIprMUBX5wBAMM1nbq4OpTESguvlYQx6gAAQ8OUprvuKeb35CzApnRQBaECWLU22mICTBnZ1EgbQB6JRYGTOLnbXFhdxYji8vgnAs00YlPn8+uvY98lsYRIBKnqLE2Ig2MV2aV0dACxwtkKpaG/GMT7rXQ4pF1/ONwEAAf6IH+WnzpwwJ6H5CFAsV3IbALq0TgGskB1eoVScyaT3OQ7VZ8PrUx7JRwAYDDyRnz9zolqQKJsAKlAn3y0AO2mXFjAVZaCBHWiNanRqyvO8ugkYiwG82uvFoo/mvxVMQiC+JwBMHZ7FVOAQgENLM6MLvNZdt0CTCUYqFX8ZAArPZSdldkkL2D0AAB2s7jMWF41MZq8BGEgw1J1Xdfnd3bE6vHwxm12uYix+rjBZyEJFxlpD3psDmA1DAAgBIG1knIxz0Ekbl1ljBNQRukMEKEIY9J8ryEKlGEie2wKgo2EIoWDqJB82HO6cBRvgAtXBg6s3oSSNBHdzniDwfDWbzfoQiApXgCIolgOdt0YcGoYdBSLaKw7ZrGGok+AEeyOAld4pL5KrICSp2BNUCRSQLS5PFvwrvpTZYjbgrQC881DMoj0qtvDCtPnDTObsH6P882snemsRAfkfvvLu2X+qEEBBmssAUCiXpWStghqhONeBfHjGrODTjh0uns04i5nz588fXJ/pPaMoB3iRGbzZ0lIlApAFHynABaW+oaNRMuokHdt21AeY/5ycVrNrmbPTx5zzB5890dvbewLNAAA4QwvLRRBPANkCfN0qSFJA0vOWdNx2QYL7w7QLiKcFdGaOhAvOWcdaObjmr/diO/M/lI69qQtVmAVWliIAbLdkoSjjWRnHjdXmgqTdkszGPxTRTiTj4IvCL4WOsWivVc0jvRFBDaLBVK33QskHgjpAUCyKok8AIJ3TRmtTSdZuUYrUgqoO3BvX4SfLD4FgOrRUDACesH7if3t7/9OXpUqlnJigcMvX/UCTJB4ehDu7TUVpm2V5tAPJbdqQVtgJACiWwmNrfkG+DrIb7cSIaVpFrVxGgEIhK4u+KcuablPHUb5QTWV5mxMTO/YDgSQcV35VGPq+KvnSlOaJfG+ihN7aS9K0CmCEpWKQhXKwALmwADyWTSvItIahmiYm7U3NuN34CTcMVDE0oZ9mqYqbZ7I2QwQzM70nariba1nSL1ayQRZycSHIiivPWbS3Dn6ECoicIJ6atTc5tXnzGgE4QQi1twnyfQRQqgY1KpTJtZopcS3dAgIMhAFOB7LLfskHQ9FOcgRAZ37iyWl703N7wyqFRWc0/LBkknyJBLUa/EDyI4B/z2ZpQiTNEXAC3cY4JEKaPBNAPD1vb4FCtW4b0bkpbpasEbKAksyu4eo8TIrrAEeOFQo0I5RmyeS2F7H7NI4QIFmgaG+Jxm7smMXHJ+BnUGxIFpAstHSf0CIA0yxY0z6Uw0LAKABfTf7eNpGRAOpLNO0sUvE4BkfrP7hxRRtxVgzAwRes6ehISwwgwyopQATZQmgni/hcVUvFUtFCoPoiVTvLdAkAHRQS+I6TJ+BOkJQ8rILOSyGLTzShfLPq41kSXfoBUKpkGX0ks4JRAbSg15fp2lmojETGNhBRTjQ5AaD+SyMwyvyRuBMwPBQoIGuRB/pBuGzFS1c6HzGcg9UCHnBxGwuVbSzVcpVsxOB3EzMSZAPdCi0p2OyyH1qWbyZ7UqAm3aregumYwK0Cq2Qp1BMBYCXnVPFMgdZYqm1jsZrbjWIG8h0d3YIfJEy/WAiuABYITVVqDJPSpSJNx6TEAQF+gUdKUAP7YFLlVGXBbVqsbme5XglP0A6QMn0TWSKVwKAKfdPy0RiWOZIMVl4qVbN+AfoPDhH6FCjokBGvIoDhjOha83L9zhsWNiViW4EURQC2iowxq6DQhJBsqdDk+kiyp7C8fCuLMRIUoEoWOL+pbEuHZxwhgMya37JhsfOWTSMOgXlBJjPjYUXn2EC/dJaOhdH/g8C3fCUICEC3LUFp2DZN6ANutkFbW2rZstlx04onB0ZpKIPfK5HsT6JvwCfCpH1rUkFoCX/5ioULM1IJPYzyiGWaNitFS6yGgy7YtGm107YdjzXAwY/AmgrGAW9qCt1e4k6pGTKOZ4z8/yr6BGDx5LAp+KIYgUntXphZG5e6upYOfLiDjcsEAA+DKEtXolk+1jfc0mnTNpylA5V+1odUXCgU/OTQKbdkuILry3vT6cxBUMBftWxc7rR1qxqpADxRmc3yKVULm8UbpvSflgsyCAqBDBSLD7uK0qqxL9ptzWTAA577ncFONq9VPQjoMOZKpmgBiMJSsmWLbRn3KmE2YikeW4BnyP+x/5kHweH+ZMPm9Q7b93asR11B8AtLerMGKEyrlk8gPkg0QQAAifIi/ycF/LPW9ehDcx0dYJgNMfhBYLFKJeuIqm9Q4z88p4SVfhKosVlc+FCOujBkk0MVx2gA7AUn+GaXVvnDTQcY4iMc20SjaYdyDCQcH8ornmQmIjB1W8QzhnqDrO/LbODiUTZMCBIPHID/47rKeQh6D24+wgFGOIAEdtSU3VwFsqF9CwJyLFQAlHUbx+rxaAyWWGaLVZiyVSEIXASgwIHZyAECkO+8rHU991tzWx7j+QmwBfm8wuUdKJ0b4U9lMukRLPik5R9BT29kJkEljs1YqxOEhaBCABC1MEJBRFqIAG6AB35ly2M8oJUjoIILr/7qV//x6quvnVF112fTGcdYgDwEtd602SSfI6auINyIVhNwM1sOXN1VVIbTnEYoXNTCEdBsgA1HucYxR6yfWT9Tm5pSoq4BvuakFzikVNMKw+Y5Ps4zUMd2a/exYi5mA9y0F5YvkjoFAdABLj3Ut+1htqP1s0QYYesb5o6TDnU8PWOVNixy0DzJjIuVRrQS/i0XAAK8d6CiepiZaIKK1rX0u9seZku9a/cr8XE+3gywmHHSQzpWvyWbtQDwKAjxDVhCXvJdV9ctiFsinpOyaRiBS+gA2x/nS6qznijmJqX0LK6I7zsGjmTOslZRdLpdsY2D17aqKF/HcCCiWTkTjgE5SNP+NHXfHY90fjw60tmkAB03BQxj36rSww2SaJqtxKbgoawinaktC4EuQGfwq4bxKDrgQ31tHWoFgClVNwAC7N3nVM0NfbWj4nBT9rZsCwFkEQAgTdNnztbytzvW63I149GjTzqggQxG8X0ZvnHRBqa7QmwC0BWPAXTu4yl/+LvpfSj/0Yf62j3Y7K7P5GdAw2p4jQAgkO87slEBXInWiJlUsAQgZVnxEbr5YTrGjUj+RNtHuzVzagqKmxVnbYh2RwEgbAUA5UOwsrdY04eCHVvg+yI6wZfet0Ty2znaTYfb47sF3LNLi87wsIMr44axwQWo71sogFvMIwCYftiYJiGSvkz2b+9wOxUHZTqQHyl0zRkGAMhlavOMeQsXhMk7s2mrzvdliGNUPYi3LG48NNfBBYeP/0yLBwNlAnLDDQCk/K0soEPVjEV5YBX1qgWuWkaLjnVywQFv+PyEbrjoQk3jojSuzRvm5ijobVFAQPyxCMCvSvgX3XP5x86ueOAll6N0ySVY+z0nqqX2GuFGgC1dgOEyDQJk/WVllst0HfAbnV5ywWs+4yW6K/VgJq7mjBKPwlpTGNwKADNABOCbAT3CH+/8mg9ddPo3TM9dS+dxd2pvxpgWkjeSwbYagPyjsoEswNyALskFP3hTF53IEb5UoouVNxzaK10TOBUVyVLFNj7Alc4sAAiydEFQK3/5TV71ii67fSC6NnfjPM7ooLgTUfGTjEC647QBQIcADPVYpP3y9+7islt03e+V6Nrc0rOOMaKbyWIP1SHNazeNMAAFmV+Jeu/+4ON3dd0vuvB4IL7wqJVL0lQ63lbA+2VsFtOMzTYSgJNEttcqP7/7C4/Jlc/owimMSjwPQqtfOt3xoYmpEE33X3OUSPDf333pXlz5TC69fqAcXyXVAldSqhO0IkpFYewWTZdetcpTn7hXl17ja7+pv/i5piXXfjUXmmVZMNKxIgUceN+49qv96I9S9/Lab3Lx+RPf+FGg7XTxWQt+9jefuOcXnxtXv7/+1BcCTdv66jcoZmzXwK/p6nfz5fcDR3/6hSAItEYDAwRf+OnRA7/Wy++t1/8B48CBDzz11FPw9b0vH/g63v5/U9f//x9gP7b6lK39WgAAAABJRU5ErkJggg=="

local function decodeBase64(data)
    local b = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for i = 1, #b do
        lookup[string.byte(b, i)] = i - 1
    end
    data = string.gsub(data, "[^" .. b .. "=]", "")
    local out = {}
    local n = #data
    for i = 1, n, 4 do
        local c1 = lookup[string.byte(data, i)] or 0
        local c2 = lookup[string.byte(data, i + 1)] or 0
        local b3 = string.byte(data, i + 2)
        local b4 = string.byte(data, i + 3)
        local c3 = (b3 and b3 ~= 61) and (lookup[b3] or 0) or 0
        local c4 = (b4 and b4 ~= 61) and (lookup[b4] or 0) or 0
        local triple = c1 * 262144 + c2 * 4096 + c3 * 64 + c4
        local byte1 = math.floor(triple / 65536) % 256
        local byte2 = math.floor(triple / 256) % 256
        local byte3 = triple % 256
        if b3 == 61 then
            out[#out + 1] = string.char(byte1)
        elseif b4 == 61 then
            out[#out + 1] = string.char(byte1, byte2)
        else
            out[#out + 1] = string.char(byte1, byte2, byte3)
        end
    end
    return table.concat(out)
end

local function loadMaidCircularAvatarAsset()
    local assetUrl = ""
    pcall(function()
        local pngBytes = decodeBase64(MaidHubAvatarBase64)
        State.MaidAvatarPngBytes = pngBytes
        if writefile then
            writefile(MaidHubAvatarFileName, pngBytes)
        end
        local customAssetFn = getcustomasset or getsynasset
        if customAssetFn then
            local ok, res = pcall(customAssetFn, MaidHubAvatarFileName)
            if ok and type(res) == "string" and #res > 0 then
                assetUrl = res
            end
        end
    end)
    State.MaidAvatarAssetUrl = assetUrl
    return assetUrl
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MaidHub_V5_AllInOne"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
mountSafeScreenGui(ScreenGui)

-- Giao diện Dark Slate Tabbed Dashboard (Phong cách tối giản, thẻ Stats 3 cột, thanh Tab ngang, Footer Keybind)
local function buildMaidHubUI()
local maidAvatarAsset = loadMaidCircularAvatarAsset()

-- Bảng màu Dark Slate chuẩn UI mẫu
local C = {
    BgMain      = Color3.fromRGB(11, 15, 23),
    BgHeader    = Color3.fromRGB(13, 17, 26),
    BgTabBar    = Color3.fromRGB(14, 19, 29),
    BgTabActive = Color3.fromRGB(26, 34, 49),
    BgCard      = Color3.fromRGB(17, 22, 34),
    BgCardHover = Color3.fromRGB(23, 30, 46),
    BgInput     = Color3.fromRGB(20, 27, 41),
    Border      = Color3.fromRGB(31, 41, 58),
    BorderFocus = Color3.fromRGB(56, 118, 214),
    TextWhite   = Color3.fromRGB(240, 245, 252),
    TextMuted   = Color3.fromRGB(132, 146, 168),
    TextDim     = Color3.fromRGB(96, 110, 132),
    AccentBlue  = Color3.fromRGB(88, 166, 255),
    ToggleOn    = Color3.fromRGB(59, 130, 246),
    ToggleOff   = Color3.fromRGB(35, 44, 62),
    AccentGreen = Color3.fromRGB(82, 226, 154),
    AccentGold  = Color3.fromRGB(250, 204, 96),
    AccentRed   = Color3.fromRGB(220, 76, 98),
}

-- Nút nổi hình tròn Avatar Maid Hub (giữ nguyên để bật/tắt nhanh trên PC & Mobile)
local FloatBtn = Instance.new("TextButton")
FloatBtn.Name = "MaidHubToggleButton"
FloatBtn.Size = UDim2.new(0, 52, 0, 52)
FloatBtn.Position = UDim2.new(0, 18, 0.44, 0)
FloatBtn.BackgroundColor3 = C.BgCard
FloatBtn.Text = (maidAvatarAsset ~= "" and "") or "🌸"
FloatBtn.TextColor3 = C.AccentBlue
FloatBtn.TextSize = 20
FloatBtn.Font = Enum.Font.GothamBold
FloatBtn.ClipsDescendants = true
FloatBtn.Parent = ScreenGui
Instance.new("UICorner", FloatBtn).CornerRadius = UDim.new(1, 0)
local FloatStroke = Instance.new("UIStroke", FloatBtn)
FloatStroke.Color = C.AccentBlue
FloatStroke.Thickness = 2

local FloatAvatar = Instance.new("ImageLabel")
FloatAvatar.Name = "MaidAvatarCircle"
FloatAvatar.Size = UDim2.new(1, 0, 1, 0)
FloatAvatar.BackgroundTransparency = 1
FloatAvatar.Image = maidAvatarAsset
FloatAvatar.Parent = FloatBtn
Instance.new("UICorner", FloatAvatar).CornerRadius = UDim.new(1, 0)

-- Khung cửa sổ chính (rộng 620x420 như ảnh mẫu, tự co gọn trên màn hình nhỏ)
local isWideMode = true
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 620, 0, 420)
MainFrame.Position = UDim2.new(0.5, -310, 0.5, -210)
MainFrame.BackgroundColor3 = C.BgMain
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
State.MainFrameRef = MainFrame
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)
local MainStroke = Instance.new("UIStroke", MainFrame)
MainStroke.Color = C.Border
MainStroke.Thickness = 1.3

-- ============================================================================
-- TOP HEADER BAR
-- ============================================================================
local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 40)
TopBar.BackgroundColor3 = C.BgHeader
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame

local TopAvatar = Instance.new("ImageLabel")
TopAvatar.Name = "TopMaidAvatarCircle"
TopAvatar.Size = UDim2.new(0, 24, 0, 24)
TopAvatar.Position = UDim2.new(0, 14, 0.5, -12)
TopAvatar.BackgroundColor3 = C.BgCard
TopAvatar.Image = maidAvatarAsset
TopAvatar.ClipsDescendants = true
TopAvatar.Parent = TopBar
Instance.new("UICorner", TopAvatar).CornerRadius = UDim.new(1, 0)

local BrandTitle = Instance.new("TextLabel")
BrandTitle.Size = UDim2.new(0, 82, 1, 0)
BrandTitle.Position = UDim2.new(0, 46, 0, 0)
BrandTitle.BackgroundTransparency = 1
BrandTitle.Text = "Maid Hub"
BrandTitle.TextColor3 = C.TextWhite
BrandTitle.Font = Enum.Font.GothamBold
BrandTitle.TextSize = 14
BrandTitle.TextXAlignment = Enum.TextXAlignment.Left
BrandTitle.Parent = TopBar

local BrandSub = Instance.new("TextLabel")
BrandSub.Size = UDim2.new(0, 140, 1, 0)
BrandSub.Position = UDim2.new(0, 126, 0, 0)
BrandSub.BackgroundTransparency = 1
BrandSub.Text = "Blox Fruits"
BrandSub.TextColor3 = C.TextMuted
BrandSub.Font = Enum.Font.GothamMedium
BrandSub.TextSize = 12
BrandSub.TextXAlignment = Enum.TextXAlignment.Left
BrandSub.Parent = TopBar

local function makeTopIconBtn(text, xOffset, sizePx)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 26, 0, 26)
    b.Position = UDim2.new(1, xOffset, 0.5, -13)
    b.BackgroundTransparency = 1
    b.Text = text
    b.TextColor3 = C.TextMuted
    b.Font = Enum.Font.GothamBold
    b.TextSize = sizePx or 13
    b.Parent = TopBar
    return b
end

local SettingsIconBtn = makeTopIconBtn("⚙", -114, 15)
local TopDivider = Instance.new("Frame")
TopDivider.Size = UDim2.new(0, 1, 0, 16)
TopDivider.Position = UDim2.new(1, -86, 0.5, -8)
TopDivider.BackgroundColor3 = C.Border
TopDivider.BorderSizePixel = 0
TopDivider.Parent = TopBar
local MinBtn = makeTopIconBtn("—", -80, 12)
local ResizeBtn = makeTopIconBtn("□", -54, 13)
local CloseBtn = makeTopIconBtn("×", -28, 16)

local function makeDraggable(handle, frame)
    local dragging, dragStart, startPos = false, nil, nil
    table.insert(State.Connections, handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end))
    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end
makeDraggable(TopBar, MainFrame)
makeDraggable(FloatBtn, FloatBtn)

-- ============================================================================
-- HORIZONTAL PILL TAB BAR (Giống thanh Home | Farm Settings | Farm | ... trong ảnh)
-- ============================================================================
local TabBarHolder = Instance.new("Frame")
TabBarHolder.Name = "TabBarHolder"
TabBarHolder.Size = UDim2.new(1, -24, 0, 38)
TabBarHolder.Position = UDim2.new(0, 12, 0, 44)
TabBarHolder.BackgroundColor3 = C.BgTabBar
TabBarHolder.BorderSizePixel = 0
TabBarHolder.Parent = MainFrame
Instance.new("UICorner", TabBarHolder).CornerRadius = UDim.new(0, 10)
local TabBarStroke = Instance.new("UIStroke", TabBarHolder)
TabBarStroke.Color = C.Border
TabBarStroke.Thickness = 1

local TabScroll = Instance.new("ScrollingFrame")
TabScroll.Size = UDim2.new(1, -8, 1, -6)
TabScroll.Position = UDim2.new(0, 4, 0, 3)
TabScroll.BackgroundTransparency = 1
TabScroll.BorderSizePixel = 0
TabScroll.ScrollBarThickness = 0
TabScroll.ScrollingDirection = Enum.ScrollingDirection.X
TabScroll.CanvasSize = UDim2.new(0, 590, 0, 0)
TabScroll.Parent = TabBarHolder

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TabLayout.Padding = UDim.new(0, 6)
TabLayout.SortOrder = Enum.SortOrder.LayoutOrder
TabLayout.Parent = TabScroll

local function refreshTabScrollCanvas()
    pcall(function()
        TabScroll.CanvasSize = UDim2.new(0, math.max(TabLayout.AbsoluteContentSize.X + 12, 560), 0, 0)
    end)
end
table.insert(State.Connections, TabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refreshTabScrollCanvas))
task.defer(refreshTabScrollCanvas)

-- ============================================================================
-- CONTENT AREA & FOOTER BAR
-- ============================================================================
local ContentArea = Instance.new("Frame")
ContentArea.Name = "ContentArea"
ContentArea.Size = UDim2.new(1, -24, 1, -124)
ContentArea.Position = UDim2.new(0, 12, 0, 88)
ContentArea.BackgroundTransparency = 1
ContentArea.ClipsDescendants = true
ContentArea.Parent = MainFrame

local FooterBar = Instance.new("Frame")
FooterBar.Name = "FooterBar"
FooterBar.Size = UDim2.new(1, 0, 0, 32)
FooterBar.Position = UDim2.new(0, 0, 1, -32)
FooterBar.BackgroundColor3 = C.BgHeader
FooterBar.BorderSizePixel = 0
FooterBar.Parent = MainFrame

local FooterTopLine = Instance.new("Frame")
FooterTopLine.Size = UDim2.new(1, 0, 0, 1)
FooterTopLine.BackgroundColor3 = C.Border
FooterTopLine.BorderSizePixel = 0
FooterTopLine.Parent = FooterBar

local FooterAvatar = Instance.new("ImageLabel")
FooterAvatar.Size = UDim2.new(0, 20, 0, 20)
FooterAvatar.Position = UDim2.new(0, 12, 0.5, -10)
FooterAvatar.BackgroundColor3 = C.BgCard
FooterAvatar.Image = (LocalPlayer.UserId and LocalPlayer.UserId > 0)
    and ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=48&h=48")
    or maidAvatarAsset
FooterAvatar.ClipsDescendants = true
FooterAvatar.Parent = FooterBar
Instance.new("UICorner", FooterAvatar).CornerRadius = UDim.new(1, 0)

local FooterUser = Instance.new("TextLabel")
FooterUser.Size = UDim2.new(0, 145, 1, 0)
FooterUser.Position = UDim2.new(0, 38, 0, 0)
FooterUser.BackgroundTransparency = 1
FooterUser.Text = tostring(LocalPlayer.Name or "Player")
FooterUser.TextColor3 = C.TextWhite
FooterUser.Font = Enum.Font.GothamBold
FooterUser.TextSize = 11
FooterUser.TextXAlignment = Enum.TextXAlignment.Left
FooterUser.TextTruncate = Enum.TextTruncate.AtEnd
FooterUser.Parent = FooterBar

local FooterStatus = Instance.new("TextLabel")
FooterStatus.Size = UDim2.new(1, -285, 1, 0)
FooterStatus.Position = UDim2.new(0, 188, 0, 0)
FooterStatus.BackgroundTransparency = 1
FooterStatus.Text = "Sẵn sàng • Đã nạp Config"
FooterStatus.TextColor3 = C.AccentGreen
FooterStatus.Font = Enum.Font.GothamMedium
FooterStatus.TextSize = 11
FooterStatus.TextXAlignment = Enum.TextXAlignment.Left
FooterStatus.TextTruncate = Enum.TextTruncate.AtEnd
FooterStatus.Parent = FooterBar

local KeybindPill = Instance.new("TextButton")
KeybindPill.Size = UDim2.new(0, 76, 0, 22)
KeybindPill.Position = UDim2.new(1, -88, 0.5, -11)
KeybindPill.BackgroundColor3 = C.BgCard
KeybindPill.Text = "Right Ctrl"
KeybindPill.TextColor3 = C.TextMuted
KeybindPill.Font = Enum.Font.GothamSemibold
KeybindPill.TextSize = 10
KeybindPill.Parent = FooterBar
Instance.new("UICorner", KeybindPill).CornerRadius = UDim.new(0, 6)
local KbStroke = Instance.new("UIStroke", KeybindPill)
KbStroke.Color = C.Border
KbStroke.Thickness = 1

-- ============================================================================
-- TAB MANAGER & SCROLL HELPERS
-- ============================================================================
local TabButtons = {}
local TabPages = {}
local ActiveTabKey = "Home"

local function attachPageSwipe(scrollFrame, guiObj)
    local swipeOn, startY, startCanvas = false, 0, 0
    table.insert(State.Connections, guiObj.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            swipeOn = true
            startY = input.Position.Y
            startCanvas = (scrollFrame.CanvasPosition and scrollFrame.CanvasPosition.Y) or 0
        end
    end))
    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
        if swipeOn and input.UserInputType == Enum.UserInputType.Touch then
            local dy = startY - input.Position.Y
            if math.abs(dy) > 5 then
                local maxY = math.max(0, scrollFrame.CanvasSize.Y.Offset - scrollFrame.AbsoluteWindowSize.Y)
                scrollFrame.CanvasPosition = Vector2.new(0, math.max(0, math.min(maxY, startCanvas + dy)))
            end
        end
    end))
    table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            swipeOn = false
        end
    end))
end

local function createTabPage(key, labelText, order, btnWidth)
    local btn = Instance.new("TextButton")
    btn.Name = "Tab_" .. key
    btn.LayoutOrder = order
    btn.Size = UDim2.new(0, btnWidth or 106, 0, 30)
    btn.BackgroundColor3 = C.BgTabBar
    btn.BackgroundTransparency = 1
    btn.Text = labelText
    btn.TextColor3 = C.TextMuted
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = TabScroll
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    local st = Instance.new("UIStroke", btn)
    st.Color = C.Border
    st.Thickness = 1
    st.Transparency = 1

    local page = Instance.new("ScrollingFrame")
    page.Name = "Page_" .. key
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = C.BorderFocus
    page.ScrollingEnabled = true
    page.Visible = (key == "Home")
    page.CanvasSize = UDim2.new(0, 0, 0, 340)
    page.Parent = ContentArea

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 7)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = page

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingBottom = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 6)
    pad.Parent = page

    local function syncCanvas()
        pcall(function()
            page.CanvasSize = UDim2.new(0, 0, 0, math.max(listLayout.AbsoluteContentSize.Y + 18, 280))
        end)
    end
    table.insert(State.Connections, listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncCanvas))
    task.defer(syncCanvas)
    attachPageSwipe(page, page)

    TabButtons[key] = { Btn = btn, Stroke = st }
    TabPages[key] = page
    return page, btn
end

local function selectTab(targetKey)
    ActiveTabKey = targetKey
    for k, info in pairs(TabButtons) do
        local isAct = (k == targetKey)
        info.Btn.BackgroundTransparency = isAct and 0 or 1
        info.Btn.BackgroundColor3 = isAct and C.BgTabActive or C.BgTabBar
        info.Btn.TextColor3 = isAct and C.TextWhite or C.TextMuted
        info.Stroke.Transparency = isAct and 0 or 1
        if TabPages[k] then
            TabPages[k].Visible = isAct
        end
    end
end

local PageHome     = createTabPage("Home",     "🏠 Home",          1, 86)
local PageSettings = createTabPage("Settings", "⚙ Farm Settings",  2, 122)
local PageFarm     = createTabPage("Farm",     "⚔ Farm",           3, 86)
local PageRaceV4   = createTabPage("RaceV4",   "🌕 Race V4 & Moon",4, 134)
local PageServer   = createTabPage("Server",   "🌐 Server & Hop",  5, 122)
local PageTeleport = createTabPage("Teleport", "🗺️ Dịch Chuyển",   6, 122)
local PageFruit    = createTabPage("Fruit",    "🍎 Fruit",         7, 88)

for k, info in pairs(TabButtons) do
    info.Btn.MouseButton1Click:Connect(function() selectTab(k) end)
end
SettingsIconBtn.MouseButton1Click:Connect(function() selectTab("Settings") end)
selectTab("Home")

-- ============================================================================
-- HELPER BUILDERS (Section Header, Modern Toggle Row, Action Button)
-- ============================================================================
local function addSectionHeader(parentPage, text, order)
    local lbl = Instance.new("TextLabel")
    lbl.LayoutOrder = order
    lbl.Size = UDim2.new(1, 0, 0, 18)
    lbl.BackgroundTransparency = 1
    lbl.Text = string.upper(text)
    lbl.TextColor3 = C.TextDim
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parentPage
    return lbl
end

local function createToggleRow(parentPage, title, defaultVal, order, callback)
    local Btn = Instance.new("TextButton")
    Btn.LayoutOrder = order
    Btn.Size = UDim2.new(1, 0, 0, 38)
    Btn.BackgroundColor3 = C.BgCard
    Btn.Text = ""
    Btn.AutoButtonColor = false
    Btn.Parent = parentPage
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 8)
    attachPageSwipe(parentPage, Btn)

    local Stroke = Instance.new("UIStroke", Btn)
    Stroke.Color = defaultVal and C.BorderFocus or C.Border
    Stroke.Thickness = 1

    local Tbl = Instance.new("TextLabel")
    Tbl.Size = UDim2.new(1, -68, 1, 0)
    Tbl.Position = UDim2.new(0, 12, 0, 0)
    Tbl.BackgroundTransparency = 1
    Tbl.Text = title
    Tbl.TextColor3 = C.TextWhite
    Tbl.Font = Enum.Font.GothamSemibold
    Tbl.TextSize = 12
    Tbl.TextXAlignment = Enum.TextXAlignment.Left
    Tbl.TextTruncate = Enum.TextTruncate.AtEnd
    Tbl.Parent = Btn

    -- Modern Pill Switch
    local Track = Instance.new("Frame")
    Track.Size = UDim2.new(0, 40, 0, 20)
    Track.Position = UDim2.new(1, -52, 0.5, -10)
    Track.BackgroundColor3 = defaultVal and C.ToggleOn or C.ToggleOff
    Track.BorderSizePixel = 0
    Track.Parent = Btn
    Instance.new("UICorner", Track).CornerRadius = UDim.new(1, 0)

    local Knob = Instance.new("Frame")
    Knob.Size = UDim2.new(0, 14, 0, 14)
    Knob.Position = defaultVal and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
    Knob.BackgroundColor3 = Color3.fromRGB(245, 248, 255)
    Knob.BorderSizePixel = 0
    Knob.Parent = Track
    Instance.new("UICorner", Knob).CornerRadius = UDim.new(1, 0)

    local val = defaultVal
    Btn.MouseButton1Click:Connect(function()
        val = not val
        Track.BackgroundColor3 = val and C.ToggleOn or C.ToggleOff
        Knob.Position = val and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
        Stroke.Color = val and C.BorderFocus or C.Border
        callback(val)
        saveConfig()
    end)
    return Btn
end

local function createActionBtn(parentPage, text, order, textColor, strokeColor, callback)
    local Btn = Instance.new("TextButton")
    Btn.LayoutOrder = order
    Btn.Size = UDim2.new(1, 0, 0, 36)
    Btn.BackgroundColor3 = C.BgCard
    Btn.Text = text
    Btn.TextColor3 = textColor or C.AccentBlue
    Btn.Font = Enum.Font.GothamBold
    Btn.TextSize = 11
    Btn.Parent = parentPage
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke", Btn)
    st.Color = strokeColor or C.Border
    st.Thickness = 1
    attachPageSwipe(parentPage, Btn)
    if callback then
        Btn.MouseButton1Click:Connect(callback)
    end
    return Btn, st
end

-- ============================================================================
-- TAB 1: HOME (1:1 Layout với ảnh mẫu: Greeting + SERVER STATS 3 cột + LOCAL STATS 3 cột)
-- ============================================================================
local GreetingBox = Instance.new("Frame")
GreetingBox.LayoutOrder = 1
GreetingBox.Size = UDim2.new(1, 0, 0, 48)
GreetingBox.BackgroundTransparency = 1
GreetingBox.Parent = PageHome

local function getGreetingPrefix()
    local ok, dt = pcall(os.date, "*t")
    local hr = (ok and type(dt) == "table" and tonumber(dt.hour)) or 14
    if hr < 12 then return "Good morning, "
    elseif hr < 18 then return "Good afternoon, "
    else return "Good evening, " end
end

local GreetLabel = Instance.new("TextLabel")
GreetLabel.Size = UDim2.new(1, 0, 0, 26)
GreetLabel.BackgroundTransparency = 1
GreetLabel.RichText = true
GreetLabel.Text = string.format(
    '<font color="#F0F5FC">%s</font><font color="#58A6FF">%s</font>',
    getGreetingPrefix(),
    tostring(LocalPlayer.Name or "Player")
)
GreetLabel.Font = Enum.Font.GothamBold
GreetLabel.TextSize = 20
GreetLabel.TextXAlignment = Enum.TextXAlignment.Left
GreetLabel.Parent = GreetingBox

local HomeStatusLabel = Instance.new("TextLabel")
HomeStatusLabel.Size = UDim2.new(1, 0, 0, 18)
HomeStatusLabel.Position = UDim2.new(0, 0, 0, 28)
HomeStatusLabel.BackgroundTransparency = 1
HomeStatusLabel.Text = "Blox Fruits  •  Sea " .. tostring(CurrentSea) .. "  •  Đã nạp Config"
HomeStatusLabel.TextColor3 = C.TextMuted
HomeStatusLabel.Font = Enum.Font.GothamMedium
HomeStatusLabel.TextSize = 11
HomeStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
HomeStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
HomeStatusLabel.Parent = GreetingBox

local function createStatCardGrid(parentPage, order, rowCount)
    local gridFrame = Instance.new("Frame")
    gridFrame.LayoutOrder = order
    gridFrame.Size = UDim2.new(1, 0, 0, rowCount * 62 + (rowCount - 1) * 8)
    gridFrame.BackgroundTransparency = 1
    gridFrame.Parent = parentPage

    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0.333, -6, 0, 62)
    grid.CellPadding = UDim2.new(0, 8, 0, 8)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = gridFrame

    local function addCard(title, initVal, cardOrder)
        local card = Instance.new("Frame")
        card.LayoutOrder = cardOrder
        card.BackgroundColor3 = C.BgCard
        card.BorderSizePixel = 0
        card.Parent = gridFrame
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
        local st = Instance.new("UIStroke", card)
        st.Color = C.Border
        st.Thickness = 1

        local tLbl = Instance.new("TextLabel")
        tLbl.Size = UDim2.new(1, -20, 0, 16)
        tLbl.Position = UDim2.new(0, 10, 0, 11)
        tLbl.BackgroundTransparency = 1
        tLbl.Text = title
        tLbl.TextColor3 = C.TextMuted
        tLbl.Font = Enum.Font.GothamMedium
        tLbl.TextSize = 10
        tLbl.TextXAlignment = Enum.TextXAlignment.Left
        tLbl.Parent = card

        local vLbl = Instance.new("TextLabel")
        vLbl.Size = UDim2.new(1, -20, 0, 22)
        vLbl.Position = UDim2.new(0, 10, 0, 30)
        vLbl.BackgroundTransparency = 1
        vLbl.Text = initVal
        vLbl.TextColor3 = C.TextWhite
        vLbl.Font = Enum.Font.GothamBold
        vLbl.TextSize = 12
        vLbl.TextXAlignment = Enum.TextXAlignment.Left
        vLbl.TextTruncate = Enum.TextTruncate.AtEnd
        vLbl.Parent = card

        return vLbl
    end

    return addCard
end

addSectionHeader(PageHome, "SERVER STATS", 2)
local addServerCard = createStatCardGrid(PageHome, 3, 1)
local CardPlaceId     = addServerCard("Place Id", tostring(PlaceId), 1)
local CardSessionTime = addServerCard("Session Time", "0 Minute(s), 0 Second(s)", 2)
local CardServerAge   = addServerCard("Server Age", "0 Minute(s), 0 Second(s)", 3)

addSectionHeader(PageHome, "LOCAL STATS", 4)
local addLocalCard = createStatCardGrid(PageHome, 5, 2)
local CardMoonStatus  = addLocalCard("Moon Status", "Đang đọc...", 1)
local CardCakePrince  = addLocalCard("Cake Prince", "N/A", 2)
local CardWeaponMas   = addLocalCard("Weapon / Mastery", "Chưa cầm", 3)
local CardMat1        = addLocalCard("Fish Tail / Magma", "0/20 | 0/20", 4)
local CardMat2        = addLocalCard("Droplet / Scale", "0/10 | 0/10", 5)
local CardFlySpeed    = addLocalCard("Fly Speed / Sea", tostring(Config.TweenSpeed) .. " | Sea " .. tostring(CurrentSea), 6)

local function formatDurationText(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local mins = math.floor(sec / 60)
    local rem = sec % 60
    return string.format("%d Minute(s), %d Second(s)", mins, rem)
end

-- ============================================================================
-- TAB 2: FARM SETTINGS (Tốc độ bay, Vũ khí, Fast Attack, Bring Mob, Auto Save, Chọn Phe)
-- ============================================================================
addSectionHeader(PageSettings, "FLIGHT & COMBAT SETTINGS", 1)

local SpeedRow = Instance.new("Frame")
SpeedRow.LayoutOrder = 2
SpeedRow.Size = UDim2.new(1, 0, 0, 38)
SpeedRow.BackgroundColor3 = C.BgCard
SpeedRow.Parent = PageSettings
Instance.new("UICorner", SpeedRow).CornerRadius = UDim.new(0, 8)
local SpeedStroke = Instance.new("UIStroke", SpeedRow)
SpeedStroke.Color = C.Border
SpeedStroke.Thickness = 1

local function makeSpeedStepBtn(txt, pos, w, col)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, w, 1, -10)
    b.Position = pos
    b.BackgroundColor3 = C.BgTabActive
    b.Text = txt
    b.TextColor3 = col
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.Parent = SpeedRow
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local SpeedMinus10Btn = makeSpeedStepBtn("-10", UDim2.new(0, 6, 0, 5), 38, C.AccentGold)
local SpeedMinus1Btn  = makeSpeedStepBtn("-1",  UDim2.new(0, 48, 0, 5), 34, C.AccentGold)
local SpeedPlus1Btn   = makeSpeedStepBtn("+1",  UDim2.new(1, -82, 0, 5), 34, C.AccentGreen)
local SpeedPlus10Btn  = makeSpeedStepBtn("+10", UDim2.new(1, -44, 0, 5), 38, C.AccentGreen)

local SpeedTitle = Instance.new("TextLabel")
SpeedTitle.Size = UDim2.new(1, -176, 1, 0)
SpeedTitle.Position = UDim2.new(0, 88, 0, 0)
SpeedTitle.BackgroundTransparency = 1
SpeedTitle.Text = "✈️ Tốc Độ Bay: " .. tostring(Config.TweenSpeed)
SpeedTitle.TextColor3 = C.TextWhite
SpeedTitle.Font = Enum.Font.GothamBold
SpeedTitle.TextSize = 12
SpeedTitle.Parent = SpeedRow

local function adjustFlySpeed(delta)
    Config.TweenSpeed = math.max(Config.MinTweenSpeed, math.min(Config.MaxTweenSpeed, Config.TweenSpeed + delta))
    SpeedTitle.Text = "✈️ Tốc Độ Bay: " .. tostring(Config.TweenSpeed)
    if updateDashboardUI then pcall(updateDashboardUI) end
    saveConfig()
end
SpeedMinus10Btn.MouseButton1Click:Connect(function() adjustFlySpeed(-10) end)
SpeedMinus1Btn.MouseButton1Click:Connect(function() adjustFlySpeed(-1) end)
SpeedPlus1Btn.MouseButton1Click:Connect(function() adjustFlySpeed(1) end)
SpeedPlus10Btn.MouseButton1Click:Connect(function() adjustFlySpeed(10) end)

do
    local Weapons = { "Melee", "Sword", "Blox Fruit" }
    local WpIdx = 1
    for i, w in ipairs(Weapons) do if w == Config.SelectWeapon then WpIdx = i; break end end
    local WpBtn
    WpBtn = createActionBtn(PageSettings, "🗡️ Vũ Khí Farm: " .. tostring(Config.SelectWeapon) .. "  —  [Nhấn Đổi]", 3, C.AccentGold, C.Border, function()
        WpIdx = (WpIdx % #Weapons) + 1
        Config.SelectWeapon = Weapons[WpIdx]
        WpBtn.Text = "🗡️ Vũ Khí Farm: " .. Config.SelectWeapon .. "  —  [Nhấn Đổi]"
        if updateDashboardUI then pcall(updateDashboardUI) end
        saveConfig()
    end)
end

createToggleRow(PageSettings, "⚡ Fast Attack Đa Nhịp (Đánh Siêu Nhanh & Chống Kẹt)", Config.FastAttack, 4, function(v)
    Config.FastAttack = v
end)

do
    local FaModeOrder = { "SuperFast", "HyperBurst", "SafeHuman" }
    local FaModeIdx = 1
    for i, m in ipairs(FaModeOrder) do if m == Config.FastAttackMode then FaModeIdx = i; break end end
    Config.FastAttackMode = FaModeOrder[FaModeIdx]
    local FaModeBtn
    FaModeBtn = createActionBtn(
        PageSettings,
        "🚀 Chế Độ Đánh Nhanh: " .. (FastAttackModes[Config.FastAttackMode] and FastAttackModes[Config.FastAttackMode].Label or Config.FastAttackMode),
        5, C.AccentGreen, C.Border,
        function()
            FaModeIdx = (FaModeIdx % #FaModeOrder) + 1
            Config.FastAttackMode = FaModeOrder[FaModeIdx]
            local mInfo = FastAttackModes[Config.FastAttackMode]
            FaModeBtn.Text = "🚀 Chế Độ Đánh Nhanh: " .. (mInfo and mInfo.Label or Config.FastAttackMode)
            if updateStatusUI then
                updateStatusUI("Đã đổi Fast Attack -> " .. (mInfo and mInfo.Label or Config.FastAttackMode), C.AccentGreen)
            end
            saveConfig()
        end
    )
end

createToggleRow(PageSettings, "🧲 Bring Mob (Gom Quái & Khóa Mỏ Neo Phẳng)", Config.BringMob, 6, function(v)
    Config.BringMob = v
end)

addSectionHeader(PageSettings, "GENERAL & TEAM", 7)

createToggleRow(PageSettings, "💾 Auto Lưu Config (Tự Động Lưu Mọi Chức Năng)", Config.AutoSaveConfig, 8, function(v)
    Config.AutoSaveConfig = v
    if v then saveConfig() end
end)

createToggleRow(PageSettings, "🏴‍☠️ Auto Chọn Phe (Tự Vào Hải Tặc / Hải Quân)", Config.AutoSelectTeam, 9, function(v)
    Config.AutoSelectTeam = v
    if v then
        pcall(ensureSelectedTeam, true)
        local tLabel = (Config.SelectedTeam == "Marines") and "Hải Quân (Marines)" or "Hải Tặc (Pirates)"
        updateStatusUI("🏴‍☠️ Đã BẬT Auto Chọn Phe -> " .. tLabel, C.AccentGreen)
    else
        updateStatusUI("Đã tắt Auto Chọn Phe", C.AccentGold)
    end
end)

do
    local SelectTeamBtn
    local function getTeamBtnText()
        if Config.SelectedTeam == "Marines" then
            return "⚓ Phe Đã Chọn: Hải Quân (Marines) — [Nhấn Đổi Phe]", C.AccentBlue
        end
        return "🏴‍☠️ Phe Đã Chọn: Hải Tặc (Pirates) — [Nhấn Đổi Phe]", C.AccentGold
    end
    local initT, initC = getTeamBtnText()
    SelectTeamBtn = createActionBtn(PageSettings, initT, 10, initC, C.Border, function()
        Config.SelectedTeam = (Config.SelectedTeam == "Pirates") and "Marines" or "Pirates"
        local t, c = getTeamBtnText()
        SelectTeamBtn.Text = t
        SelectTeamBtn.TextColor3 = c
        saveConfig()
        if Config.AutoSelectTeam then pcall(ensureSelectedTeam, true) end
        updateStatusUI("Đã chọn phe: " .. Config.SelectedTeam, C.AccentBlue)
    end)
end

-- ============================================================================
-- TAB 3: FARM (Level, Godhuman, Nguyên Liệu, Cake Queen / Katakuri)
-- ============================================================================
addSectionHeader(PageFarm, "MAIN FARMING", 1)

createToggleRow(PageFarm, "🔥 Auto Farm Level (Sea 1 / Sea 2 / Sea 3)", Config.AutoFarmLevel, 2, function(v)
    Config.AutoFarmLevel = v
    State.LastMobSeenClock = os.clock()
    if v then
        State.ActiveMainMode = "Level"
        Config.ActiveMainMode = "Level"
        State.ManualIslandTarget = nil
        HopSystem.cancelHop()
        State.LockedMob = nil
        State.PosMon = nil
        updateStatusUI("Bắt đầu Auto Farm Level...", C.AccentGreen)
    elseif not isAnyAutomationActive() then
        stopTween()
        removeAntiFall()
        updateStatusUI("Đã tạm dừng Auto Farm Level", C.AccentGold)
    end
end)

createToggleRow(PageFarm, "👑 Auto Get Godhuman (Full 9 Võ + Mastery + Tự Farm Beli/F)", Config.AutoGodhuman, 3, function(v)
    Config.AutoGodhuman = v
    State.LastMobSeenClock = os.clock()
    if v then
        State.ActiveMainMode = "Godhuman"
        Config.ActiveMainMode = "Godhuman"
        State.ManualIslandTarget = nil
        HopSystem.cancelHop()
        State.LockedMob = nil
        State.PosMon = nil
        updateStatusUI("Bắt đầu chu trình Auto Godhuman...", C.AccentGold)
    elseif not isAnyAutomationActive() then
        stopTween()
        removeAntiFall()
        updateStatusUI("Đã tạm dừng Auto Godhuman", C.AccentGold)
    end
end)

addSectionHeader(PageFarm, "MATERIAL & KATAKURI", 4)

createToggleRow(PageFarm, "🧪 Auto Farm Nguyên Liệu Đang Chọn", Config.AutoMaterial, 5, function(v)
    Config.AutoMaterial = v
    State.LastMobSeenClock = os.clock()
    if v then
        State.ActiveMainMode = "Material"
        Config.ActiveMainMode = "Material"
        State.ManualIslandTarget = nil
        HopSystem.cancelHop()
        State.LockedMob = nil
        State.PosMon = nil
        State.SpawnPointIndex = 1
        State.ArrivedAtSpawnClock = nil
        updateStatusUI("Bắt đầu Farm nguyên liệu: " .. tostring(Config.SelectedMaterial), C.AccentBlue)
    elseif not isAnyAutomationActive() then
        stopTween()
        removeAntiFall()
        updateStatusUI("Đã tạm dừng Farm nguyên liệu", C.AccentGold)
    end
end)

local updateMaterialSelectorText
do
    local MatNames = {
        "Fish Tail", "Magma Ore", "Mystic Droplet", "Dragon Scale", "Bones", "Ectoplasm",
        "Conjured Cocoa", "Demonic Wisp", "Mini Tusk", "Vampire Fang", "Radioactive Material",
        "Gunpowder", "Scrap Metal", "Leather", "Angel Wings", "Nightmare Catcher",
        "Mirror Fractal", "Meteorite", "Yeti Fur"
    }
    local MatIdx = 1
    for i, m in ipairs(MatNames) do if m == Config.SelectedMaterial then MatIdx = i; break end end
    Config.SelectedMaterial = MatNames[MatIdx]

    local MatSelectBtn = Instance.new("TextButton")
    MatSelectBtn.LayoutOrder = 6
    MatSelectBtn.Size = UDim2.new(1, 0, 0, 36)
    MatSelectBtn.BackgroundColor3 = C.BgCard
    MatSelectBtn.Text = ""
    MatSelectBtn.TextColor3 = C.AccentBlue
    MatSelectBtn.Font = Enum.Font.GothamBold
    MatSelectBtn.TextSize = 11
    MatSelectBtn.Parent = PageFarm
    Instance.new("UICorner", MatSelectBtn).CornerRadius = UDim.new(0, 8)
    local mSt = Instance.new("UIStroke", MatSelectBtn)
    mSt.Color = C.Border
    mSt.Thickness = 1
    attachPageSwipe(PageFarm, MatSelectBtn)

    local MatPrevBtn = Instance.new("TextButton")
    MatPrevBtn.Size = UDim2.new(0, 32, 1, -8)
    MatPrevBtn.Position = UDim2.new(0, 5, 0, 4)
    MatPrevBtn.BackgroundColor3 = C.BgTabActive
    MatPrevBtn.Text = "◀"
    MatPrevBtn.TextColor3 = C.AccentGold
    MatPrevBtn.Font = Enum.Font.GothamBold
    MatPrevBtn.TextSize = 11
    MatPrevBtn.Parent = MatSelectBtn
    Instance.new("UICorner", MatPrevBtn).CornerRadius = UDim.new(0, 6)

    local MatNextBtn = Instance.new("TextButton")
    MatNextBtn.Size = UDim2.new(0, 32, 1, -8)
    MatNextBtn.Position = UDim2.new(1, -37, 0, 4)
    MatNextBtn.BackgroundColor3 = C.BgTabActive
    MatNextBtn.Text = "▶"
    MatNextBtn.TextColor3 = C.AccentGreen
    MatNextBtn.Font = Enum.Font.GothamBold
    MatNextBtn.TextSize = 11
    MatNextBtn.Parent = MatSelectBtn
    Instance.new("UICorner", MatNextBtn).CornerRadius = UDim.new(0, 6)

    updateMaterialSelectorText = function()
        local curMat = Config.SelectedMaterial or "Fish Tail"
        local vnName = MaterialVietnameseNames[curMat] or curMat
        local curCount = State.InventoryCounts[curMat] or 0
        MatSelectBtn.Text = string.format("📦 [%d/%d] %s — %s [Có: %d]", MatIdx, #MatNames, curMat, vnName, curCount)
    end
    updateMaterialSelectorText()

    local function stepSelectedMaterial(delta)
        MatIdx = ((MatIdx - 1 + delta) % #MatNames) + 1
        Config.SelectedMaterial = MatNames[MatIdx]
        State.LockedMob = nil
        State.PosMon = nil
        State.SpawnPointIndex = 1
        State.ArrivedAtSpawnClock = nil
        State.LastMobSeenClock = os.clock()
        if updateDashboardUI then pcall(updateDashboardUI) end
        if Config.AutoMaterial and updateStatusUI then
            updateStatusUI("Đổi nguyên liệu -> " .. Config.SelectedMaterial, C.AccentBlue)
        end
        saveConfig()
    end
    MatSelectBtn.MouseButton1Click:Connect(function() stepSelectedMaterial(1) end)
    MatNextBtn.MouseButton1Click:Connect(function() stepSelectedMaterial(1) end)
    MatPrevBtn.MouseButton1Click:Connect(function() stepSelectedMaterial(-1) end)
end

createToggleRow(PageFarm, "🍰 Auto Farm Cake Queen / Kata (Đảo Bánh)", Config.AutoFarmKata, 7, function(v)
    Config.AutoFarmKata = v
    State.LastMobSeenClock = os.clock()
    if v then
        State.ActiveMainMode = "Kata"
        Config.ActiveMainMode = "Kata"
        State.ManualIslandTarget = nil
        HopSystem.cancelHop()
        State.LockedMob = nil
        State.PosMon = nil
        State.SpawnPointIndex = 1
        State.ArrivedAtSpawnClock = nil
        updateStatusUI("Bắt đầu Farm Đảo Bánh & Đánh Kata / Cake Queen...", C.AccentGold)
    elseif not isAnyAutomationActive() then
        stopTween()
        removeAntiFall()
        updateStatusUI("Đã tạm dừng Auto Farm Kata", C.AccentGold)
    end
end)

createToggleRow(PageFarm, "🔔 Tự Động Triệu Hồi Kata (Mở Cổng Khi Đủ 500 Quái)", Config.AutoSummonKata, 8, function(v)
    Config.AutoSummonKata = v
    if v then
        pcall(trySummonKataPortal, 0)
        updateStatusUI("Đã BẬT Tự Động Triệu Hồi Kata", C.AccentGreen)
    else
        updateStatusUI("Đã TẮT Tự Động Triệu Hồi Kata", C.AccentGold)
    end
end)

-- ============================================================================
-- TAB 4: RACE V4 & MOON (Train V4, Buy Gear, Trial V4, V3/V4 Ability, Moon Hop)
-- ============================================================================
addSectionHeader(PageRaceV4, "FULL MOON FINDER", 1)

local HopNearFullMoonBtn, MoonBtnStroke = createActionBtn(
    PageRaceV4,
    "🌔 Hop Trăng Mục Tiêu — [Bấm Tìm]",
    2, C.AccentGold, C.AccentGold
)

updateMoonButtonText = function()
    local moon = getMoonPhaseInfo()
    if Config.AutoHopNearFullMoon then
        HopNearFullMoonBtn.Text = string.format("🌔 Đang Tìm Trăng... [%s | %s] — [Bấm Dừng]", moon.ShortName, moon.TimeStr)
        HopNearFullMoonBtn.TextColor3 = C.AccentGreen
        MoonBtnStroke.Color = C.AccentGreen
    elseif moon.IsTargetMoon then
        HopNearFullMoonBtn.Text = string.format("🌔 Hop Trăng Mục Tiêu [Đạt: %s | %s] — [Bấm Đổi]", moon.ShortName, moon.TimeStr)
        HopNearFullMoonBtn.TextColor3 = C.AccentGreen
        MoonBtnStroke.Color = C.AccentGreen
    else
        HopNearFullMoonBtn.Text = string.format("🌔 Hop Trăng Mục Tiêu [Hiện: %s | %s] — [Bấm Tìm]", moon.ShortName, moon.TimeStr)
        HopNearFullMoonBtn.TextColor3 = C.AccentGold
        MoonBtnStroke.Color = C.BorderFocus
    end
end
updateMoonButtonText()

HopNearFullMoonBtn.MouseButton1Click:Connect(function()
    if Config.AutoHopNearFullMoon then
        Config.AutoHopNearFullMoon = false
        HopSystem.cancelHop("🛑 Đã dừng tìm Server Trăng Mục Tiêu")
        saveConfig()
        updateMoonButtonText()
        return
    end
    local moon = getMoonPhaseInfo()
    if moon.IsTargetMoon then
        if not State.LastGoodMoonClickClock or (os.clock() - State.LastGoodMoonClickClock) > 6.0 then
            State.LastGoodMoonClickClock = os.clock()
            Config.AutoHopNearFullMoon = false
            saveConfig()
            updateMoonButtonText()
            updateStatusUI("🎉 Server hiện tại ĐÃ ĐẠT " .. moon.Name .. " (" .. moon.TimeStr .. ")! (Bấm lại nếu muốn đổi)", C.AccentGreen)
            return
        end
        State.LastGoodMoonClickClock = nil
    end
    Config.AutoHopNearFullMoon = true
    saveConfig()
    updateMoonButtonText()
    hopToServer("Normal", "Tìm Trăng Mục Tiêu (" .. moon.ShortName .. ")", true)
end)

do
    local MoonModeOrder = { "Moon4SetAndSun5", "Moon4SetSun5AndFM", "FullMoonOnly" }
    local MoonModeLabels = {
        ["Moon4SetAndSun5"]   = "🌔 T4 Đang Lặn (00-05h) + ☀️ Trời T5 Lên (05:15-18h)",
        ["Moon4SetSun5AndFM"] = "🌔 T4 Lặn + ☀️ Trời T5 + 🌕 Đầu Đêm FM",
        ["FullMoonOnly"]      = "🌕 Chỉ Chiều T5 & Đầu Đêm Full Moon (5/5)"
    }
    local mIdx = 1
    for i, m in ipairs(MoonModeOrder) do if m == Config.MoonTargetMode then mIdx = i; break end end
    Config.MoonTargetMode = MoonModeOrder[mIdx]

    local MoonModeBtn
    MoonModeBtn = createActionBtn(PageRaceV4, "🎯 Lọc Trăng: " .. (MoonModeLabels[Config.MoonTargetMode] or Config.MoonTargetMode), 3, C.TextWhite, C.Border, function()
        mIdx = (mIdx % #MoonModeOrder) + 1
        Config.MoonTargetMode = MoonModeOrder[mIdx]
        MoonModeBtn.Text = "🎯 Lọc Trăng: " .. (MoonModeLabels[Config.MoonTargetMode] or Config.MoonTargetMode)
        saveConfig()
        updateMoonButtonText()
        updateStatusUI("Đã đổi bộ lọc Trăng -> " .. (MoonModeLabels[Config.MoonTargetMode] or Config.MoonTargetMode), C.AccentGold)
    end)
end

addSectionHeader(PageRaceV4, "RACE V4 AUTOMATION", 4)

createToggleRow(PageRaceV4, "🚪 Auto Hoàn Thành Trial Tộc V4 (Đủ 6 Tộc)", Config.AutoTrialRaceV4, 5, function(v)
    Config.AutoTrialRaceV4 = v
    State.LastMobSeenClock = os.clock()
    if v then
        State.ActiveMainMode = "TrialV4"
        Config.ActiveMainMode = "TrialV4"
        HopSystem.cancelHop()
        State.IsHoveringV4Sky = false
        State.LockedMob = nil
        State.PosMon = nil
        updateStatusUI("Bắt đầu Auto Trial Tộc V4 (" .. getPlayerRaceName() .. ")...", C.AccentGold)
    elseif not isAnyAutomationActive() then
        stopTween()
        removeAntiFall()
        updateStatusUI("Đã tạm dừng Auto Trial Tộc V4", C.AccentGold)
    end
end)

createToggleRow(PageRaceV4, "⚙️ Auto Bay Tới NPC Mua Gear V4 (Ancient One)", Config.AutoFlyBuyGear, 6, function(v)
    Config.AutoFlyBuyGear = v
    State.LastMobSeenClock = os.clock()
    if v then
        State.ActiveMainMode = "BuyGear"
        Config.ActiveMainMode = "BuyGear"
        HopSystem.cancelHop()
        State.IsHoveringV4Sky = false
        State.VisitedAncientOneNpc = false
        State.LockedMob = nil
        State.PosMon = nil
        updateStatusUI("🌳 Bay lên Great Tree -> Vào Temple -> Mua Gear V4...", C.AccentGreen)
    elseif not isAnyAutomationActive() then
        stopTween()
        removeAntiFall()
        updateStatusUI("Đã tạm dừng Auto Mua Gear", C.AccentGold)
    end
end)

createToggleRow(PageRaceV4, "🍫 Auto Train Tộc V4 (Đảo Cacao: Đủ Nộ Bật V4 Bay Lên)", Config.AutoTrainRaceV4, 7, function(v)
    Config.AutoTrainRaceV4 = v
    State.LastMobSeenClock = os.clock()
    if v then
        State.ActiveMainMode = "TrainV4"
        Config.ActiveMainMode = "TrainV4"
        HopSystem.cancelHop()
        State.IsHoveringV4Sky = false
        State.LockedMob = nil
        State.PosMon = nil
        State.SpawnPointIndex = 1
        State.ArrivedAtSpawnClock = nil
        updateStatusUI("Bắt đầu Auto Train Tộc V4 tại Đảo Cacao...", C.AccentBlue)
    else
        State.IsHoveringV4Sky = false
        if not isAnyAutomationActive() then
            stopTween()
            removeAntiFall()
            updateStatusUI("Đã tạm dừng Auto Train Tộc V4", C.AccentGold)
        end
    end
end)

createToggleRow(PageRaceV4, "🧬 Auto Bật Tộc V3 (Tự Kích Hoạt Kỹ Năng Tộc)", Config.AutoRaceV3, 8, function(v)
    Config.AutoRaceV3 = v
    if v then pcall(executeRaceAbilities) end
end)

createToggleRow(PageRaceV4, "🔥 Auto Bật Tộc V4 (Tự Thức Tỉnh Khi Đầy Nộ)", Config.AutoRaceV4, 9, function(v)
    Config.AutoRaceV4 = v
    if v then pcall(executeRaceAbilities) end
end)

-- ============================================================================
-- TAB 5: SERVER & HOP (Bấm Hop 1 lần, Chế độ Hop, Chờ InCombat, Sea 1/2/3, Rejoin, Copy JobId)
-- ============================================================================
addSectionHeader(PageServer, "SERVER HOP (BẤM 1 LẦN - KHÔNG TỰ HOP LIÊN TỤC)", 1)

local HopServerClickBtn, HopClickStroke = createActionBtn(
    PageServer,
    "🌐 Hop Sang Server Khác — [Bấm Để Hop]",
    2, C.AccentBlue, C.BorderFocus
)

HopServerClickBtn.MouseButton1Click:Connect(function()
    if State.IsHopping then
        Config.AutoHopNearFullMoon = false
        HopSystem.cancelHop("🛑 Đã hủy Hop Server")
        if updateMoonButtonText then pcall(updateMoonButtonText) end
        return
    end
    Config.AutoHopWhenEmpty = false
    Config.AutoHopNearFullMoon = false
    if updateMoonButtonText then pcall(updateMoonButtonText) end
    hopToServer("Normal", "Bấm Hop thủ công", true)
end)

do
    local HopModeOrder = { "Smart", "LowPlayers", "LowPing", "Normal", "Fastest" }
    local HopModeLabels = {
        ["Smart"]      = "🧠 Tự Động Theo Chức Năng (Khuyên Dùng)",
        ["LowPlayers"] = "👥 Ít Người (2-6 Player - Tránh KS)",
        ["LowPing"]    = "📶 Ping Thấp Nhất (Mượt Nhất)",
        ["Normal"]     = "🌐 Cân Bằng (Ổn Định 2-10 Player)",
        ["Fastest"]    = "⚡ Siêu Tốc (Nhảy Phòng Nhanh Nhất)"
    }
    local hIdx = 1
    for i, m in ipairs(HopModeOrder) do if m == Config.HopServerMode then hIdx = i; break end end
    Config.HopServerMode = HopModeOrder[hIdx]

    local HopModeBtn
    HopModeBtn = createActionBtn(PageServer, "🎛️ Chế Độ Hop: " .. (HopModeLabels[Config.HopServerMode] or Config.HopServerMode), 3, C.TextWhite, C.Border, function()
        hIdx = (hIdx % #HopModeOrder) + 1
        Config.HopServerMode = HopModeOrder[hIdx]
        HopModeBtn.Text = "🎛️ Chế Độ Hop: " .. (HopModeLabels[Config.HopServerMode] or Config.HopServerMode)
        saveConfig()
        updateStatusUI("Đã đổi chế độ Hop -> " .. (HopModeLabels[Config.HopServerMode] or Config.HopServerMode), C.AccentBlue)
    end)
end

createToggleRow(PageServer, "🛡️ Chờ Thoát InCombat Trước Khi Hop (Chống Lỗi / Mất Điểm)", Config.WaitOutCombatBeforeHop, 4, function(v)
    Config.WaitOutCombatBeforeHop = v
end)

addSectionHeader(PageServer, "TRAVEL SEA & SERVER TOOLS", 5)

local QuickRow = Instance.new("Frame")
QuickRow.LayoutOrder = 6
QuickRow.Size = UDim2.new(1, 0, 0, 36)
QuickRow.BackgroundTransparency = 1
QuickRow.Parent = PageServer

local function makeQuickBtn(parent, txt, size, pos, col, bg)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos
    b.BackgroundColor3 = bg or C.BgCard
    b.Text = txt
    b.TextColor3 = col or C.TextWhite
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke", b)
    st.Color = C.Border
    st.Thickness = 1
    return b
end

local Sea1Btn   = makeQuickBtn(QuickRow, "🚢 Sea 1",   UDim2.new(0.24, -4, 1, 0), UDim2.new(0, 0, 0, 0),    C.TextWhite)
local Sea2Btn   = makeQuickBtn(QuickRow, "🚢 Sea 2",   UDim2.new(0.24, -4, 1, 0), UDim2.new(0.25, 0, 0, 0), C.AccentBlue)
local Sea3Btn   = makeQuickBtn(QuickRow, "🚢 Sea 3",   UDim2.new(0.24, -4, 1, 0), UDim2.new(0.50, 0, 0, 0), C.AccentGold)
local HopNowBtn = makeQuickBtn(QuickRow, "🌐 Hop Ngay",UDim2.new(0.25, 0, 1, 0),  UDim2.new(0.75, 0, 0, 0), C.TextWhite, C.ToggleOn)

Sea1Btn.MouseButton1Click:Connect(function() travelToSea(1) end)
Sea2Btn.MouseButton1Click:Connect(function() travelToSea(2) end)
Sea3Btn.MouseButton1Click:Connect(function() travelToSea(3) end)

HopSystem.updateHopNowBtnText = function()
    if State.IsHopping then
        HopNowBtn.Text = "🛑 Hủy Hop"
        HopNowBtn.BackgroundColor3 = C.AccentRed
        HopServerClickBtn.Text = "🛑 Đang Hop Server... — [Bấm Để Hủy]"
        HopServerClickBtn.TextColor3 = C.TextWhite
        HopClickStroke.Color = C.AccentRed
    else
        HopNowBtn.Text = "🌐 Hop Ngay"
        HopNowBtn.BackgroundColor3 = C.ToggleOn
        HopServerClickBtn.Text = "🌐 Hop Sang Server Khác — [Bấm Để Hop]"
        HopServerClickBtn.TextColor3 = C.AccentBlue
        HopClickStroke.Color = C.BorderFocus
    end
end
HopSystem.updateHopNowBtnText()

HopNowBtn.MouseButton1Click:Connect(function()
    if State.IsHopping then
        Config.AutoHopNearFullMoon = false
        HopSystem.cancelHop("🛑 Đã hủy Hop Server theo yêu cầu")
        if updateMoonButtonText then pcall(updateMoonButtonText) end
        return
    end
    hopToServer("Normal", "Hop thủ công", true)
end)

local ServerToolsRow = Instance.new("Frame")
ServerToolsRow.LayoutOrder = 7
ServerToolsRow.Size = UDim2.new(1, 0, 0, 34)
ServerToolsRow.BackgroundTransparency = 1
ServerToolsRow.Parent = PageServer

local RejoinBtn       = makeQuickBtn(ServerToolsRow, "🔄 Rejoin",         UDim2.new(0.32, -4, 1, 0), UDim2.new(0, 0, 0, 0),    C.AccentBlue)
local CopyJobBtn      = makeQuickBtn(ServerToolsRow, "📋 Copy JobId",     UDim2.new(0.34, -4, 1, 0), UDim2.new(0.33, 0, 0, 0), C.TextWhite)
local ClearVisitedBtn = makeQuickBtn(ServerToolsRow, "🧹 Xóa Lịch Sử Hop",UDim2.new(0.33, 0, 1, 0),  UDim2.new(0.67, 0, 0, 0), C.AccentGold)

RejoinBtn.MouseButton1Click:Connect(function() HopSystem.rejoinCurrentServer() end)
CopyJobBtn.MouseButton1Click:Connect(function()
    local clipFn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if clipFn then
        pcall(clipFn, tostring(CurrentJobId))
        updateStatusUI("📋 Đã sao chép JobId: " .. tostring(CurrentJobId), C.AccentGreen)
    else
        updateStatusUI("📋 JobId: " .. tostring(CurrentJobId), C.AccentGold)
    end
end)
ClearVisitedBtn.MouseButton1Click:Connect(function()
    HopSystem.clearVisitedServers()
    updateStatusUI("🧹 Đã xóa lịch sử Server đã vào", C.AccentBlue)
end)

-- ============================================================================
-- TAB 6: DỊCH CHUYỂN ĐẢO (TỰ ĐỘNG HIỂN THỊ TOÀN BỘ ĐẢO THEO SEA 1 / SEA 2 / SEA 3)
-- ============================================================================
do
    local IslandLocationsBySea = {
        [1] = {
            { Name = "🏝️ Starter Island (Tân Thủ)",     CFrame = CFrame.new(1059, 22, 1549) },
            { Name = "⚓ Marine Starter (Hải Quân)",    CFrame = CFrame.new(-2710, 28, 2104) },
            { Name = "🏘️ Middle Town (Thị Trấn Giữa)",  CFrame = CFrame.new(-655, 16, 1436) },
            { Name = "🌴 Jungle (Đảo Khỉ)",             CFrame = CFrame.new(-1598, 42, 153) },
            { Name = "🏴‍☠️ Pirate Village (Làng Buggy)",  CFrame = CFrame.new(-1140, 18, 3829) },
            { Name = "🏜️ Desert (Sa Mạc)",              CFrame = CFrame.new(894, 20, 4392) },
            { Name = "❄️ Frozen Village (Làng Tuyết)",  CFrame = CFrame.new(1389, 92, -1298) },
            { Name = "🏰 Marine Fortress (Pháo Đài)",   CFrame = CFrame.new(-5039, 34, 4324) },
            { Name = "☁️ Skylands (Đảo Trời Hạ)",       CFrame = CFrame.new(-4839, 722, -2617) },
            { Name = "⛓️ Prison (Nhà Tù Impel Down)",   CFrame = CFrame.new(5308, 16, 474) },
            { Name = "🏛️ Colosseum (Đấu Trường)",       CFrame = CFrame.new(-1580, 16, -2986) },
            { Name = "🌋 Magma Village (Dung Nham)",    CFrame = CFrame.new(-5313, 22, 8515) },
            { Name = "🐟 Underwater City (Người Cá)",   CFrame = CFrame.new(61122, 24, 1569), EntranceVec = Vector3.new(61163.85, 11.68, 1819.78), PortalFlyCFrame = CFrame.new(3876, 35, -1939), EntranceDist = 3500 },
            { Name = "⛅ Upper Skylands (Trời Thượng)", CFrame = CFrame.new(-7859, 5550, -381), EntranceVec = Vector3.new(-7894.62, 5547.14, -380.29), EntranceDist = 2500 },
            { Name = "⛲ Fountain City (Đài Phun Nước)",CFrame = CFrame.new(5259, 44, 4050) }
        },
        [2] = {
            { Name = "☕ Kingdom of Rose (Quán Cafe)",  CFrame = CFrame.new(-380, 78, 297) },
            { Name = "🏰 Swan Mansion (Dinh Thự)",      CFrame = CFrame.new(-390, 336, 673) },
            { Name = "🏭 Factory (Nhà Máy)",            CFrame = CFrame.new(448, 204, -441) },
            { Name = "🏛️ Colosseum (Đấu Trường S2)",    CFrame = CFrame.new(-1836, 48, 1360) },
            { Name = "🌿 Green Zone (Khu Rừng Xanh)",   CFrame = CFrame.new(-2440, 78, -3216) },
            { Name = "🪦 Graveyard (Nghĩa Trang)",      CFrame = CFrame.new(-5497, 52, -795) },
            { Name = "🏔️ Snow Mountain (Núi Tuyết)",    CFrame = CFrame.new(609, 405, -5372) },
            { Name = "🔥 Hot and Cold (Nóng & Lạnh)",   CFrame = CFrame.new(-5800, 26, -5100) },
            { Name = "🚢 Cursed Ship (Tàu Ma)",         CFrame = CFrame.new(1037, 130, 32911), EntranceVec = Vector3.new(923.21, 125.06, 32852.83), EntranceDist = 2500 },
            { Name = "❄️ Ice Castle (Lâu Đài Băng)",    CFrame = CFrame.new(5667, 32, -6486) },
            { Name = "🌊 Forgotten Island (Lãng Quên)", CFrame = CFrame.new(-3054, 240, -10142) },
            { Name = "🌑 Dark Arena (Đấu Trường Tối)",  CFrame = CFrame.new(3780, 28, -3498) }
        },
        [3] = {
            { Name = "⚓ Port Town (Thị Trấn Cảng)",     CFrame = CFrame.new(-290, 48, 5581) },
            { Name = "🐍 Hydra Island (Đảo Rắn Hydra)",  CFrame = CFrame.new(5448, 606, 751) },
            { Name = "🌳 Great Tree (Cây Đại Thụ)",      CFrame = CFrame.new(2180, 34, -6741) },
            { Name = "🐢 Floating Turtle (Đảo Rùa)",     CFrame = CFrame.new(-13234, 336, -7625) },
            { Name = "🏡 Mansion (Dinh Thự Đảo Rùa)",    CFrame = CFrame.new(-12550, 342, -7480) },
            { Name = "🏰 Castle on the Sea (Lâu Đài)",   CFrame = CFrame.new(-5075, 318, -3150) },
            { Name = "👻 Haunted Castle (Lâu Đài Ma)",   CFrame = CFrame.new(-9516, 178, 6078) },
            { Name = "🥜 Peanut Land (Đảo Đậu Phộng)",   CFrame = CFrame.new(-2104, 44, -10194) },
            { Name = "🍦 Ice Cream Land (Đảo Kem)",      CFrame = CFrame.new(-820, 70, -10965) },
            { Name = "🍰 Cake Land (Đảo Bánh / Kata)",   CFrame = CFrame.new(-2021, 44, -12028) },
            { Name = "🍫 Chocolate Land (Đảo Cacao)",    CFrame = CFrame.new(233, 35, -12200) },
            { Name = "🍬 Candy Cane Land (Đảo Kẹo)",     CFrame = CFrame.new(-1150, 26, -14446) },
            { Name = "🗿 Tiki Outpost (Đảo Tiki)",       CFrame = CFrame.new(-16547, 60, -173) },
            { Name = "⏳ Temple of Time (Đền Thời Gian)",CFrame = CFrame.new(28286, 14896, 102), IsTempleOfTime = true }
        }
    }

    addSectionHeader(PageTeleport, "CHUYỂN SEA & ĐIỀU KHIỂN BAY", 1)

    local TpCtrlRow = Instance.new("Frame")
    TpCtrlRow.LayoutOrder = 2
    TpCtrlRow.Size = UDim2.new(1, 0, 0, 34)
    TpCtrlRow.BackgroundTransparency = 1
    TpCtrlRow.Parent = PageTeleport

    local TpS1Btn   = makeQuickBtn(TpCtrlRow, "🚢 Sea 1",    UDim2.new(0.24, -4, 1, 0), UDim2.new(0, 0, 0, 0),    CurrentSea == 1 and C.AccentGreen or C.TextWhite)
    local TpS2Btn   = makeQuickBtn(TpCtrlRow, "🚢 Sea 2",    UDim2.new(0.24, -4, 1, 0), UDim2.new(0.25, 0, 0, 0), CurrentSea == 2 and C.AccentGreen or C.AccentBlue)
    local TpS3Btn   = makeQuickBtn(TpCtrlRow, "🚢 Sea 3",    UDim2.new(0.24, -4, 1, 0), UDim2.new(0.50, 0, 0, 0), CurrentSea == 3 and C.AccentGreen or C.AccentGold)
    local StopTpBtn = makeQuickBtn(TpCtrlRow, "🛑 Dừng Bay", UDim2.new(0.25, 0, 1, 0),  UDim2.new(0.75, 0, 0, 0), C.TextWhite, C.AccentRed)

    TpS1Btn.MouseButton1Click:Connect(function() travelToSea(1) end)
    TpS2Btn.MouseButton1Click:Connect(function() travelToSea(2) end)
    TpS3Btn.MouseButton1Click:Connect(function() travelToSea(3) end)
    StopTpBtn.MouseButton1Click:Connect(function()
        State.ManualIslandTarget = nil
        stopTween()
        removeAntiFall()
        updateStatusUI("🛑 Đã dừng bay dịch chuyển đảo", C.AccentGold)
    end)

    local currentIslands = IslandLocationsBySea[CurrentSea] or IslandLocationsBySea[1]
    addSectionHeader(PageTeleport, string.format("DANH SÁCH ĐẢO TẠI SEA %d (%d ĐẢO — BẤM ĐỂ BAY TỚI)", CurrentSea, #currentIslands), 3)

    local rowsNeeded = math.ceil(#currentIslands / 2)
    local IslandGridFrame = Instance.new("Frame")
    IslandGridFrame.LayoutOrder = 4
    IslandGridFrame.Size = UDim2.new(1, 0, 0, rowsNeeded * 38 + math.max(0, rowsNeeded - 1) * 7)
    IslandGridFrame.BackgroundTransparency = 1
    IslandGridFrame.Parent = PageTeleport

    local IslandGrid = Instance.new("UIGridLayout")
    IslandGrid.CellSize = UDim2.new(0.5, -4, 0, 38)
    IslandGrid.CellPadding = UDim2.new(0, 8, 0, 7)
    IslandGrid.SortOrder = Enum.SortOrder.LayoutOrder
    IslandGrid.Parent = IslandGridFrame

    for idx, island in ipairs(currentIslands) do
        local iBtn = Instance.new("TextButton")
        iBtn.Name = "IslandBtn_" .. tostring(idx)
        iBtn.LayoutOrder = idx
        iBtn.BackgroundColor3 = C.BgCard
        iBtn.Text = island.Name
        iBtn.TextColor3 = C.TextWhite
        iBtn.Font = Enum.Font.GothamSemibold
        iBtn.TextSize = 11
        iBtn.TextTruncate = Enum.TextTruncate.AtEnd
        iBtn.Parent = IslandGridFrame
        Instance.new("UICorner", iBtn).CornerRadius = UDim.new(0, 8)
        local iSt = Instance.new("UIStroke", iBtn)
        iSt.Color = C.Border
        iSt.Thickness = 1
        attachPageSwipe(PageTeleport, iBtn)

        iBtn.MouseButton1Click:Connect(function()
            HopSystem.cancelHop()
            State.LockedMob = nil
            State.PosMon = nil
            State.ManualIslandTarget = island
            updateStatusUI("🗺️ Bắt đầu bay tới: " .. tostring(island.Name) .. "...", C.AccentBlue)
        end)
    end
end

-- ============================================================================
-- TAB 7: FRUIT (RANDOM 1 LẦN, AUTO RANDOM, AUTO NHẶT TRÁI, AUTO CẤT TRÁI)
-- ============================================================================
do
    addSectionHeader(PageFruit, "RANDOM TRÁI ÁC QUỶ (BLOX FRUIT GACHA)", 1)

    createActionBtn(
        PageFruit,
        "🎲 Random Trái Ác Quỷ Ngay — [Bấm 1 Lần]",
        2, C.AccentGold, C.BorderFocus,
        function()
            task.spawn(function()
                State.FruitSystem.randomFruitOnce(true)
            end)
        end
    )

    createToggleRow(PageFruit, "🔄 Auto Random Trái Ác Quỷ (Tự Random Khi Hết Cooldown)", Config.AutoRandomFruit, 3, function(v)
        Config.AutoRandomFruit = v
        if v then
            State.LastAutoRandomFruitClock = 0
            updateStatusUI("🔄 Đã BẬT Auto Random Trái Ác Quỷ", C.AccentGreen)
        else
            updateStatusUI("Đã tắt Auto Random Trái Ác Quỷ", C.AccentGold)
        end
    end)

    addSectionHeader(PageFruit, "NHẶT & CẤT TRÁI ÁC QUỶ", 4)

    createToggleRow(PageFruit, "🍏 Tự Động Nhặt Trái Ác Quỷ (Bay Tới Nhặt Trên Bản Đồ)", Config.AutoCollectFruit, 5, function(v)
        Config.AutoCollectFruit = v
        if v then
            HopSystem.cancelHop()
            updateStatusUI("🍏 Đã BẬT Tự Động Nhặt Trái Ác Quỷ", C.AccentGreen)
        else
            State.TargetWorldFruit = nil
            if not isAnyAutomationActive() then
                stopTween()
                removeAntiFall()
            end
            updateStatusUI("Đã tắt Tự Động Nhặt Trái Ác Quỷ", C.AccentGold)
        end
    end)

    createToggleRow(PageFruit, "📦 Tự Động Cất Trái Ác Quỷ Vào Kho (Auto Store Fruit)", Config.AutoStoreFruit, 6, function(v)
        Config.AutoStoreFruit = v
        if v then
            State.LastAutoStoreFruitClock = 0
            task.spawn(function()
                pcall(State.FruitSystem.storeAllFruits, false)
            end)
            updateStatusUI("📦 Đã BẬT Tự Động Cất Trái Ác Quỷ", C.AccentGreen)
        else
            updateStatusUI("Đã tắt Tự Động Cất Trái Ác Quỷ", C.AccentGold)
        end
    end)

    createActionBtn(
        PageFruit,
        "📥 Cất Toàn Bộ Trái Trong Balo Ngay — [Bấm 1 Lần]",
        7, C.AccentBlue, C.Border,
        function()
            task.spawn(function()
                State.FruitSystem.storeAllFruits(true)
            end)
        end
    )
end

-- ============================================================================
-- LIVE STATUS & DASHBOARD UPDATERS
-- ============================================================================
updateStatusUI = function(msg, col)
    local txt = tostring(msg or "")
    FooterStatus.Text = txt
    FooterStatus.TextColor3 = col or C.AccentGreen
    HomeStatusLabel.Text = "Blox Fruits  •  Sea " .. tostring(CurrentSea) .. "  •  " .. txt
    HomeStatusLabel.TextColor3 = col or C.TextMuted
end

updateDashboardUI = function()
    local ft = State.InventoryCounts["Fish Tail"] or 0
    local mo = State.InventoryCounts["Magma Ore"] or 0
    local md = State.InventoryCounts["Mystic Droplet"] or 0
    local ds = State.InventoryCounts["Dragon Scale"] or 0
    CardMat1.Text = string.format("%d/20  |  %d/20", ft, mo)
    CardMat2.Text = string.format("%d/10  |  %d/10", md, ds)

    local charTool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
    local mas = charTool and charTool:FindFirstChild("Level") and charTool.Level.Value or "--"
    local tName = charTool and charTool.Name or "Chưa cầm"
    CardWeaponMas.Text = string.format("%s (%s)", tName, tostring(mas))

    local moon = getMoonPhaseInfo()
    CardMoonStatus.Text = string.format("%s  (%s)", moon.ShortName, moon.TimeStr)
    CardCakePrince.Text = State.KataRemainingMobs and (tostring(State.KataRemainingMobs) .. " Mobs Left") or "N/A"
    CardFlySpeed.Text = string.format("%d  |  Sea %d", Config.TweenSpeed, CurrentSea)

    CardSessionTime.Text = formatDurationText(os.clock() - (State.ScriptStartClock or os.clock()))
    CardServerAge.Text = formatDurationText(workspace.DistributedGameTime or 0)

    if updateMaterialSelectorText then pcall(updateMaterialSelectorText) end
    if updateMoonButtonText then pcall(updateMoonButtonText) end
end

-- Vòng lặp nhẹ cập nhật Session Time / Server Age / Moon Status mỗi 1 giây trên Home
task.spawn(function()
    while State.Running do
        task.wait(1.0)
        if MainFrame and MainFrame.Visible then
            pcall(updateDashboardUI)
        end
    end
end)

-- ============================================================================
-- WINDOW CONTROLS (Minimize, Resize, Close, RightControl Keybind)
-- ============================================================================
local function toggleUI()
    MainFrame.Visible = not MainFrame.Visible
end
MinBtn.MouseButton1Click:Connect(toggleUI)
CloseBtn.MouseButton1Click:Connect(toggleUI)
FloatBtn.MouseButton1Click:Connect(toggleUI)
KeybindPill.MouseButton1Click:Connect(toggleUI)

ResizeBtn.MouseButton1Click:Connect(function()
    isWideMode = not isWideMode
    if isWideMode then
        MainFrame.Size = UDim2.new(0, 620, 0, 420)
        MainFrame.Position = UDim2.new(0.5, -310, 0.5, -210)
    else
        MainFrame.Size = UDim2.new(0, 480, 0, 360)
        MainFrame.Position = UDim2.new(0.5, -240, 0.5, -180)
    end
end)

table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Config.ToggleKey then
        toggleUI()
    end
end))

task.spawn(function()
    pcall(refreshInventoryCounts)
    pcall(updateMasteryFromEquipped)
    pcall(updateDashboardUI)
end)

end
buildMaidHubUI()

local function cleanupMaidHub()
    State.Running = false
    HopSystem.cancelHop()
    Config.AutoFarmLevel = false
    Config.AutoGodhuman = false
    Config.AutoMaterial = false
    Config.AutoFarmKata = false
    Config.AutoSummonKata = false
    Config.AutoTrainRaceV4 = false
    Config.AutoFlyBuyGear = false
    Config.AutoTrialRaceV4 = false
    State.IsHoveringV4Sky = false
    State.ManualIslandTarget = nil
    State.TargetWorldFruit = nil
    stopTween()
    removeAntiFall()
    for _, c in ipairs(State.Connections) do
        pcall(function() c:Disconnect() end)
    end
    pcall(function()
        if ScreenGui then
            ScreenGui:Destroy()
        end
    end)
end

env.__MaidHubCleanup = cleanupMaidHub
env.__StarHubV4Cleanup = cleanupMaidHub
