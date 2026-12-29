do
	local g = getgenv()
	if type(g.__BF_Shutdown) == "function" then
		pcall(g.__BF_Shutdown)
	end
	local realEnv = (getfenv and getfenv(1)) or _G
	local realTask = task
	local rt = { alive = true, ui = {}, conns = {}, threads = setmetatable({}, { __mode = "k" }), main = coroutine.running() }
	g.__BF_RT = rt
	function rt.track(c)
		if c then
			rt.conns[#rt.conns + 1] = c
		end
		return c
	end
	g.__BF_Track = rt.track
	local STALE = {
		"BananaCatMainLoop", "__DSAuraRunning", "__SeaEventDSAuraRunning", "__KillAuraRaidRunning",
		"LoadScript", "LoadScriptJob", "LoadScriptAt", "__BF_LOADED", "__BF_RESULT", "ToshiroXzkHub", "QuestTrainer",
		"QuestHunterDragon", "QuestDraco", "KilledTerroshark", "DesIdk", "DesIdk2", "DaBringMob", "KillMobRaid",
		"GoCollectChest", "PathSeaBeast", "PathTerrorshark", "PathSpinBoat", "AimPos", "noclip",
		"BuddhaRemoteHold", "Sky3Climbing", "FarmingTabActive", "DodgeSkillMobActive", "DodgeCakePrinceMob",
		"RepairShipHoldUntil", "ReadyToDodge", "Doding", "__BF_TELEPORTING",
	}
	local function destroyGuis()
		local names = { RedzFarmSwitch = true, ToshiroXzkHubStatusUI = true, BananaCatStatusUI = true, ToshiroXzkDiscordCard = true, SB_UI = true, ScreenGuiFly = true, SCGUI = true }
		local parents = {}
		pcall(function() parents[#parents + 1] = game:GetService("CoreGui") end)
		pcall(function() parents[#parents + 1] = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui") end)
		pcall(function() if gethui then parents[#parents + 1] = gethui() end end)
		for _, p in ipairs(parents) do
			pcall(function()
				for _, c in ipairs(p:GetChildren()) do
					if names[c.Name] then
						c:Destroy()
					end
				end
			end)
		end
	end
	local function shutdown()
		if not rt.alive then
			return
		end
		rt.alive = false
		if g.__BF_Shutdown == shutdown then
			g.__BF_Shutdown = nil
		end
		if g.__BF_RT == rt then
			g.__BF_RT = nil
		end
		for _, k in ipairs({ "TweenBoat", "TweenBoatBack", "TweenBoatToFrozen" }) do
			pcall(function()
				if g[k] then
					g[k]:Pause()
					g[k]:Cancel()
				end
				g[k] = nil
			end)
		end
		pcall(function() g.BoatTween.Reset() end)
		pcall(function() g.TweenManager.CancelTweenOnly() end)
		pcall(function()
			if getgenv().__BaconBringRelease then getgenv().__BaconBringRelease() end
		end)
		for _, c in ipairs(rt.conns) do
			pcall(function() c:Disconnect() end)
		end
		rt.conns = {}
		for _, k in ipairs({ "__BF_MainConn", "__NOCLIP_STEPPED" }) do
			pcall(function()
				if g[k] then
					g[k]:Disconnect()
				end
				g[k] = nil
			end)
		end
		for _, k in ipairs(STALE) do
			g[k] = nil
			pcall(function() realEnv[k] = nil end)
		end
		pcall(function()
			local lp = game:GetService("Players").LocalPlayer
			local char = lp.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hrp then
				local ff = hrp:FindFirstChild("FloatForce")
				if ff then ff:Destroy() end
				hrp.Anchored = false
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				pcall(function() game:GetService("CollectionService"):RemoveTag(hrp, "Teleporting") end)
			end
			if hum then
				hum.PlatformStand = false
			end
			if char then
				for _, p in ipairs(char:GetDescendants()) do
					if p:IsA("BasePart") then
						p.CanCollide = true
					end
				end
			end
			local ww = workspace:FindFirstChild("WaterWalk")
			if ww then ww:Destroy() end
		end)
		pcall(function() game:GetService("RunService"):Set3dRenderingEnabled(true) end)
		pcall(function() if cleardrawcache then cleardrawcache() end end)
		pcall(function()
			local L = rt.ui.Library
			if L then
				if type(L.Unload) == "function" then
					L:Unload()
				elseif type(L.Destroy) == "function" then
					L:Destroy()
				end
			end
		end)
		pcall(function() if rt.ui.Gui then rt.ui.Gui:Destroy() end end)
		destroyGuis()
		local me = coroutine.running()
		for th in pairs(rt.threads) do
			if th ~= me then
				pcall(realTask.cancel, th)
			end
		end
		if rt.main and rt.main ~= me then
			pcall(realTask.cancel, rt.main)
		end
	end
	rt.shutdown = shutdown
	g.__BF_Shutdown = shutdown
	if setfenv then
		local function wrap(f, ...)
			if type(f) ~= "function" then
				return f, ...
			end
			return function(...)
				if rt.alive then
					return f(...)
				end
			end, ...
		end
		local function track(th)
			if type(th) == "thread" then
				rt.threads[th] = true
			end
			return th
		end
		local shimTask = setmetatable({
			spawn = function(f, ...) if not rt.alive then return end return track(realTask.spawn(wrap(f, ...))) end,
			defer = function(f, ...) if not rt.alive then return end return track(realTask.defer(wrap(f, ...))) end,
			delay = function(t, f, ...) if not rt.alive then return end return track(realTask.delay(t, wrap(f, ...))) end,
		}, { __index = realTask })
		local function legacySpawn(f, ...)
			if not rt.alive then return end
			return track(realTask.delay(0, wrap(f, ...)))
		end
		local shim = setmetatable({
			task = shimTask,
			spawn = legacySpawn,
			delay = shimTask.delay,
		}, { __index = realEnv, __newindex = realEnv })
		setfenv(1, shim)
	else
		warn("[BF] executor khong co setfenv: logic cu co the khong dung het khi xoa UI")
	end
end
repeat
	wait()
until game:IsLoaded() and game.Players.LocalPlayer
LPH_ATTRIBUTES = LPH_ATTRIBUTES or function(...)
	return ...
end
VM = VM or function(...)
	return ...
end
function ElevateIdentity()
	pcall(function()
		local f = setthreadidentity or setidentity or set_thread_identity or (syn and syn.set_thread_identity) or setthreadcontext
		if f then
			f(8)
		end
	end)
end
ElevateIdentity()
if type(getgenv().limit_type) ~= "function" then
	getgenv().limit_type = function() end
end
getgenv().__BF_TELEPORTING = false
local __streamOrig = {}
pcall(function()
	__streamOrig.min = workspace.StreamingMinRadius
	__streamOrig.target = workspace.StreamingTargetRadius
end)
task.spawn(function()
	local lp = game.Players.LocalPlayer
	repeat
		task.wait(1)
	until lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	task.wait(15)
	if getgenv().__BF_TELEPORTING then
		return
	end
	pcall(function()
		workspace.StreamingMinRadius = 4000
		workspace.StreamingTargetRadius = 6000
	end)
end)
pcall(function()
	game.Players.LocalPlayer.OnTeleport:Connect(function()
		getgenv().__BF_TELEPORTING = true
		pcall(function()
			if __streamOrig.min then
				workspace.StreamingMinRadius = __streamOrig.min
			end
			if __streamOrig.target then
				workspace.StreamingTargetRadius = __streamOrig.target
			end
		end)
	end)
end)
task.spawn(function()
	local env = getgenv()
	local need = {
		"getconnections", "fireclickdetector", "fireproximityprompt", "firetouchinterest", "newcclosure",
		"getrawmetatable", "getnamecallmethod", "setclipboard", "isfolder", "makefolder", "writefile",
		"readfile", "delfile", "sethiddenproperty", "getupvalues", "getupvalue", "setupvalue",
		"queue_on_teleport", "getnilinstances", "Drawing", "hookmetamethod", "request",
	}
	local miss = {}
	for _, n in ipairs(need) do
		if env[n] == nil then
			table.insert(miss, n)
		end
	end
	if not (env.setthreadidentity or env.setidentity or env.set_thread_identity) then
		table.insert(miss, "setthreadidentity")
	end
	local ok, name = pcall(function()
		return identifyexecutor and identifyexecutor() or "unknown"
	end)
	print("[BananaFix] executor:", ok and name or "unknown", "| thieu ham:", #miss > 0 and table.concat(miss, ", ") or "khong")
end)
local function uiStub()
	return setmetatable({}, {
		__index = function()
			return function() end
		end,
		__call = function() end,
	})
end
local function guardUI(obj, label)
	if type(obj) ~= "table" then
		return obj
	end
	return setmetatable({}, {
		__index = function(_, k)
			local v = obj[k]
			if type(v) ~= "function" then
				return v
			end
			return function(...)
				local res = table.pack(pcall(v, ...))
				if not res[1] then
					ElevateIdentity()
					res = table.pack(pcall(v, ...))
				end
				if not res[1] then
					warn(("[BananaFix] %s.%s failed: %s"):format(label, tostring(k), tostring(res[2])))
					return uiStub()
				end
				return guardUI(res[2], label .. "." .. tostring(k)), unpack(res, 3, res.n)
			end
		end,
		__newindex = function(_, k, v)
			obj[k] = v
		end,
	})
end
local function readText(inst)
	if not inst then
		return nil
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		return inst.Text ~= "" and inst.Text or nil
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" then
			return d.Text
		end
	end
	return nil
end
local function getHudQuestWindow(pg)
	local ok, w = pcall(function()
		return pg.HUDRoot.Root.HUD.CoreSafeArea.QuestWindow
	end)
	if not ok or not w then
		return nil
	end
	local on = true
	if w:IsA("GuiObject") then
		on = w.Visible
	elseif w:IsA("ScreenGui") then
		on = w.Enabled
	end
	return on and w or nil
end
function GetQuestTitle()
	local lp = game:GetService("Players").LocalPlayer
	local pg = lp and lp:FindFirstChild("PlayerGui")
	if not pg then
		return nil
	end
	local main = pg:FindFirstChild("Main") or pg:FindFirstChild("Main (minimal)")
	local q = main and main:FindFirstChild("Quest")
	if q and q.Visible then
		local c = q:FindFirstChild("Container")
		local qt = c and c:FindFirstChild("QuestTitle")
		local txt = readText(qt and qt:FindFirstChild("Title"))
		if txt then
			return txt
		end
	end
	local tr = pg:FindFirstChild("TrackedQuestFrame")
	if tr then
		local on = (tr:IsA("ScreenGui") and tr.Enabled) or (tr:IsA("GuiObject") and tr.Visible)
		local fr = tr:FindFirstChild("Frame")
		if on and fr and fr.Visible then
			return readText(fr:FindFirstChild("header"))
		end
	end
	local hq = getHudQuestWindow(pg)
	if hq then
		local txt = readText(hq)
		if txt then
			return txt
		end
	end
	return nil
end
local _rawHasQuest = function()
	return GetQuestTitle() ~= nil
end
local _questSeenUntil = 0
function HasQuest()
	if _rawHasQuest() then
		_questSeenUntil = tick() + 1
		return true
	end
	return tick() < _questSeenUntil
end
local function collectText(root)
	local out = {}
	if not root then
		return out
	end
	local function add(i)
		if (i:IsA("TextLabel") or i:IsA("TextButton") or i:IsA("TextBox")) and i.Text ~= "" then
			out[#out + 1] = i.Text
		end
	end
	add(root)
	for _, d in ipairs(root:GetDescendants()) do
		add(d)
	end
	return out
end
function GetQuestText()
	local lp = game:GetService("Players").LocalPlayer
	local pg = lp and lp:FindFirstChild("PlayerGui")
	if not pg then
		return ""
	end
	local parts = {}
	local main = pg:FindFirstChild("Main") or pg:FindFirstChild("Main (minimal)")
	local q = main and main:FindFirstChild("Quest")
	if q and q.Visible then
		for _, t in ipairs(collectText(q)) do
			parts[#parts + 1] = t
		end
	end
	local tr = pg:FindFirstChild("TrackedQuestFrame")
	if tr then
		local on = (tr:IsA("ScreenGui") and tr.Enabled) or (tr:IsA("GuiObject") and tr.Visible)
		if on then
			for _, t in ipairs(collectText(tr)) do
				parts[#parts + 1] = t
			end
		end
	end
	local hq = getHudQuestWindow(pg)
	if hq then
		for _, t in ipairs(collectText(hq)) do
			parts[#parts + 1] = t
		end
	end
	return table.concat(parts, " | ")
end
function QuestHas(name)
	if not name then
		return false
	end
	name = tostring(name):lower()
	if GetQuestText():lower():find(name, 1, true) then
		return true
	end
	if GetQuestTitle() and GetQuestTitle():lower():find(name, 1, true) then
		return true
	end
	return false
end
local _lastEliteTake = 0
function EnsureEliteQuest(name)
	if QuestHas(name) then
		return true
	end
	if tick() - _lastEliteTake < 6 then
		return true
	end
	_lastEliteTake = tick()
	local CF = game:GetService("ReplicatedStorage").Remotes.CommF_
	pcall(function()
		if HasQuest() then
			CF:InvokeServer("AbandonQuest")
		end
		CF:InvokeServer("EliteHunter")
	end)
	task.wait(1)
	return QuestHas(name)
end
Settings = {}
HttpService = game:GetService("HttpService")
FolderName = "Banana Cat Hub"
SaveFileNameGame = "-BloxFruitBNNC.json"
SaveFileName = game.Players.LocalPlayer.Name .. SaveFileNameGame
function SaveSettings(b, t, A)
	if A ~= nil then
		Settings[b] = Settings[b] or {}
		Settings[b][t] = A
	elseif b ~= nil then
		Settings[b] = t
	end
	if not isfolder(FolderName) then
		makefolder(FolderName)
	end
	writefile(FolderName .. "/" .. SaveFileName, HttpService:JSONEncode(Settings))
end
if getgenv().Config then
	Settings = getgenv().Config
	SaveSettings()
end
function ReadSetting(tries)
	tries = tries or 0
	local b, t = pcall(function()
		if not isfolder(FolderName) then
			makefolder(FolderName)
		end
		return HttpService:JSONDecode(readfile(FolderName .. "/" .. SaveFileName))
	end)
	if b and type(t) == "table" then
		return t
	else
		if tries >= 3 then
			return {}
		end
		SaveSettings()
		return ReadSetting(tries + 1)
	end
end
Settings = ReadSetting()
getgenv().Settings = Settings
BuyMeleeSecretForce = false
function IsSecretQuestOn()
	return (Settings and Settings["Auto Secret Quest"]) or BuyMeleeSecretForce
end
function IsRepairHold()
	if not (Settings and Settings["Auto Repair Ur Ship"]) then
		return false
	end
	if tick() >= (getgenv().RepairShipHoldUntil or 0) then
		return false
	end
	local c = game:GetService("Players").LocalPlayer.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and not hum.Sit
end
function BuddhaFarmOn()
	return Settings ~= nil
		and Settings["Use Buddha with farming"] == true
		and getgenv().FarmingTabActive == true
		and tick() - (getgenv().BuddhaBossAt or 0) > 1.5
		and not getgenv().BuddhaRemoteHold
end
function TRexAuraOn()
	return Settings ~= nil and Settings["Aura T-rex"] == true
end
function FruitFarmY()
	return 20
end
function BuddhaFarmY()
	if TRexAuraOn() then
		return 20
	end
	local ch = t and (workspace:FindFirstChild("Characters") and workspace.Characters:FindFirstChild(t.Name) or t.Character)
	if ch then
		if ch:FindFirstChild("FakeHead") then
			return 30
		end
		local bc = ch:FindFirstChild("Body Colors")
		if bc then
			local ok, yellow = pcall(function()
				local function isYellow(c)
					return typeof(c) == "Color3"
						and math.floor(c.R * 255 + 0.5) == 255
						and math.floor(c.G * 255 + 0.5) == 255
						and math.floor(c.B * 255 + 0.5) == 0
				end
				return isYellow(bc.HeadColor3) and isYellow(bc.TorsoColor3)
					and isYellow(bc.LeftArmColor3) and isYellow(bc.RightArmColor3)
					and isYellow(bc.LeftLegColor3) and isYellow(bc.RightLegColor3)
			end)
			if ok and yellow then
				return 20
			end
		end
	end
	return BuddhaFarmOn() and 30 or 20
end
-- Vi tri dung farm theo toa do the gioi: X/Z = X/Z cua mob, Y = Y that cua mob + yOffset
function FarmCF(root, yOffset)
	local p = root.Position
	if Settings and Settings["Jitter Farm"] ~= false then
		local s = tonumber(Settings["Jitter Strength"]) or 2
		p = p + Vector3.new((math.random() - 0.5) * 2 * s, (math.random() - 0.5) * s, (math.random() - 0.5) * 2 * s)
	end
	return CFrame.new(p.X, p.Y + yOffset, p.Z)
end
function BuddhaOffBeforeRemote(keepAlive)
	local f = getgenv().BuddhaOffForRemote
	if f then
		pcall(f, keepAlive)
	end
end
function PrepareMultiSelectList(b, t, A)
	local a = {}
	for s in pairs(b) do
		local b = t and t[s]
		if b == nil then
			a[s] = A and true or false
		else
			a[s] = b
		end
	end
	return a
end
function EnsureAllTrueDefaults(b, t)
	if type(Settings[b]) ~= "table" then
		Settings[b] = {}
	end
	local A = false
	for a, a in ipairs(t) do
		if Settings[b][a] == nil then
			Settings[b][a] = true
			A = true
		end
	end
	if A then
		for t, A in pairs(Settings[b]) do
			SaveSettings(b, t, A)
		end
	end
end
repeat
	wait()
until game:FindFirstChild("CoreGui")
do
	local tw = tick()
	repeat
		wait()
	until not game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("LoadingScreen") or tick() - tw > 60
	tw = tick()
	repeat
		wait()
	until game:IsLoaded() and (game.Players.LocalPlayer:FindFirstChild("DataLoaded")) or tick() - tw > 90
end
function FireButton(b)
	b.Selectable = true
	game:GetService("GuiService").SelectedObject = b
	game:GetService("VirtualInputManager"):SendKeyEvent(true, "Return", false, b)
	game:GetService("VirtualInputManager"):SendKeyEvent(false, "Return", false, b)
	b.Activated:Connect(function()
		game:GetService("GuiService").SelectedObject = nil
	end)
end
local function HasTeam()
	local t = game:GetService("Players").LocalPlayer.Team
	return t ~= nil and (t.Name == "Pirates" or t.Name == "Marines")
end
do
	local t0 = tick()
	repeat
		wait(0.25)
	until HasTeam() or tick() - t0 > 1
end
if not HasTeam() then
	local tMain = tick()
	repeat
		wait()
	until game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Main (minimal)")
		or (game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Main"))
		or tick() - tMain > 30
	local b = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Main (minimal)")
		or (game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Main"))
		or Instance.new("Folder")
	local waitUI = tick()
	repeat
		wait()
	until b:FindFirstChild("ChooseTeam") or HasTeam() or tick() - waitUI > 15
	local tTeam = tick()
	repeat
		task.wait()
		pcall(function()
			local choose = b:FindFirstChild("ChooseTeam")
			if choose and not HasTeam() then
				local isPirate = Settings["Select Team"] == "Pirate"
				FireButton(choose.Container[isPirate and "Pirates" or "Marines"].Frame.TextButton)
				wait(1)
			end
		end)
	until HasTeam() or not b.Parent or not b:FindFirstChild("ChooseTeam") or not b.ChooseTeam.Visible or tick() - tTeam > 25
	if not HasTeam() then
		pcall(function()
			local isPirate = Settings["Select Team"] == "Pirate"
			game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("SetTeam", isPirate and "Pirates" or "Marines")
		end)
		local t1 = tick()
		repeat
			wait(0.25)
		until HasTeam() or tick() - t1 > 5
	end
	game:GetService("GuiService").SelectedObject = nil
end
repeat
	wait()
until game:IsLoaded() and game.Players.LocalPlayer
repeat
	wait()
until game:FindFirstChild("CoreGui")
getgenv().ExploitReq = (syn and syn.request)
	or (identifyexecutor and identifyexecutor() == "Fluxus" and request)
	or http_request
	or (http and http.request)
	or request
	or requests
getgenv().request = getgenv().request or getgenv().ExploitReq
getgenv().CheckPlaceId = game.PlaceId == 100117331123089 and 100117331123089 or 7449423635
getgenv().CheckPlaceId2 = game.PlaceId == 4442272183 and 4442272183 or 79091703265657
getgenv().CheckPlaceId3 = game.PlaceId == 2753915549 and 2753915549 or 85211729168715
getgenv().LoadScript = true
getgenv().LoadScriptJob = game.JobId
getgenv().LoadScriptAt = tick()
local t = game.Players.LocalPlayer
getgenv().getupvalue = debug.getupvalue
getgenv().getupvalues = debug.getupvalues
wOrigin = game:GetService("Workspace"):WaitForChild("_WorldOrigin")
CommF = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_")
vu = game:GetService("VirtualUser")
getgenv().__BF_Track(game:GetService("Players").LocalPlayer.Idled:Connect(function()
	vu:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
	wait(1)
	vu:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
end))
function BF_LoadUILibrary()
	local URL = "https://raw.githubusercontent.com/newredzv3/Library/refs/heads/main/Redz-V5-remake/main.luau"
	local CACHE = "Banana Cat Hub/redz_lib_cache.lua"
	local lastErr = "unknown"
	local function build(src)
		if type(src) ~= "string" or #src < 200 then
			lastErr = "empty/short response"
			return nil
		end
		local head = src:sub(1, 300):lower()
		if head:find("<!doctype", 1, true) or head:find("<html", 1, true) then
			lastErr = "html response (rate limit / challenge)"
			return nil
		end
		local fn, cerr = loadstring(src)
		if not fn then
			lastErr = "compile: " .. tostring(cerr)
			return nil
		end
		local ok, lib = pcall(fn)
		if ok and lib then
			return lib
		end
		lastErr = "run: " .. tostring(lib)
		return nil
	end
	for attempt = 1, 6 do
		
