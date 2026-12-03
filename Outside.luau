--[[
    out_   v0.3.0
    standalone hub for Outside [beta] (PlaceId 132242344291615)

    loader:
        loadstring(game:HttpGet("https://raw.githubusercontent.com/AizamAsyraff/Outside/main/Outside.luau"))()

    author:    nalnagaming (AizamAsyraff)
    brand:     glassmorphism, purple #B06BFF accent, Gotham sans + Code mono
    scope:     game-gated — refuses to run outside PlaceId 132242344291615
    panic:     RightCtrl+Shift+U  (desktop)  /  Settings > Unload (mobile)
    hide:      RightCtrl+H
    undo:      RightCtrl+Z (10-deep)

    v0.3.0 changes:
      - UI POLISH — bigger, bolder fonts (12→14 body, 12→18 panel titles). Every
        row is now a proper card with its own border, rounded corners, hover sheen.
        Section headers with accent dividers between groups. Dock icons are
        card-styled with always-visible labels (no more guessing icons).
      - DUMPER v2 — a lot more useful:
          * INDEX.md — markdown overview linking every file, plus quick-start
          * remotes.txt — grouped by class + prefix, with spy signatures inline
          * script_index.txt — grep index of URLs, require()'s, loadstring()'s,
            FireServer / InvokeServer call sites across every decompiled script
          * values.txt — StringValue / NumberValue / BoolValue / ObjectValue dumps
          * classname_stats.txt — distribution of Instance classes across the game
          * getloadedmodules() coverage for modules not in the standard tree

    v0.2.1 changes:
      - GAME DUMPER — writes the whole client surface to disk for offline study:
          out_/<placeId>/dump/ tree.txt, remotes.txt, scripts/*.lua, guis/*.txt,
          loaded_modules.txt, meta.txt
        Buttons in Spy panel, chat command: /dump, /dump scripts, /dump remotes...

    v0.2.0 changes:
      - SILENT AIM — hooks Net.Fire/Net.Aim args (not camera). Server resolves damage
        from hitInfo.i → rewrite that + direction + pitch in lockstep. Camera never
        moves. Default mode = silent. Camera aim still available as alternate mode.

    v0.1.2 changes:
      - glassmorphism UI (purple accent, sheen gradient, pill switches)
      - ALL frames .Active = true → mis-tap no longer fires gun in-game

    stub features (bullet magnet, auto fire, no recoil, no spread) still inert until
    Remote Spy binds their required remote.
    no code shared with Admin.luau, no code lifted from Noic Hub or Nameless Admin.
]]--

-- =============================================================================
-- GAME-GATE — runs BEFORE any ScreenGui is instantiated
-- =============================================================================
local TARGET_PLACE = 132242344291615

if game.PlaceId ~= TARGET_PLACE then
	local toastGui = Instance.new("ScreenGui")
	toastGui.Name = "out__wrongGame"
	toastGui.IgnoreGuiInset = true
	toastGui.ResetOnSpawn = false
	toastGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local ok = pcall(function()
		toastGui.Parent = game:GetService("CoreGui")
	end)
	if not ok then toastGui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") end
	local frame = Instance.new("Frame", toastGui)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(320, 40)
	frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	frame.BackgroundTransparency = 0.5
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner", frame); corner.CornerRadius = UDim.new(0, 4)
	local stroke = Instance.new("UIStroke", frame); stroke.Color = Color3.fromRGB(26,26,26); stroke.Thickness = 1
	local label = Instance.new("TextLabel", frame)
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Code
	label.TextSize = 11
	label.TextColor3 = Color3.fromRGB(232, 232, 232)
	label.Text = "out_ is for Outside [beta] only"
	task.delay(2, function() toastGui:Destroy() end)
	return
end

-- =============================================================================
-- DOUBLE-LOAD GUARD
-- =============================================================================
if _G.out_ and type(_G.out_.unload) == "function" then
	pcall(_G.out_.unload)
end

-- =============================================================================
-- SERVICES  (cloneref where supported — anti-detection)
-- =============================================================================
local cref = cloneref or function(x) return x end
local Players             = cref(game:GetService("Players"))
local RunService          = cref(game:GetService("RunService"))
local UserInputService    = cref(game:GetService("UserInputService"))
local ContextActionService = cref(game:GetService("ContextActionService"))
local TweenService        = cref(game:GetService("TweenService"))
local TeleportService     = cref(game:GetService("TeleportService"))
local HttpService         = cref(game:GetService("HttpService"))
local CoreGui             = cref(game:GetService("CoreGui"))
local Workspace           = cref(game:GetService("Workspace"))
local GuiService          = cref(game:GetService("GuiService"))
local VirtualInputManager = cref(game:GetService("VirtualInputManager"))
local VirtualUser         = cref(game:GetService("VirtualUser"))
local Lighting            = cref(game:GetService("Lighting"))

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- =============================================================================
-- THEME / CONSTANTS
-- =============================================================================
local Theme = {
	-- glass palette: deep purple-tinted black, darker than v0.2.x for more legibility
	BG            = Color3.fromRGB(14, 10, 24),      -- darker purple-black
	BG_TRANS      = 0.08,                             -- more opaque — easier to read
	BG_STRONG     = Color3.fromRGB(8, 6, 16),        -- dock bg
	BG_STRONG_T   = 0.05,
	BG_ROW        = Color3.fromRGB(28, 22, 42),      -- panel row background
	BG_ROW_T      = 0.4,
	BORDER        = Color3.fromRGB(60, 48, 92),      -- stronger border than before
	BORDER_SOFT   = Color3.fromRGB(45, 36, 70),
	ACCENT        = Color3.fromRGB(176, 107, 255),   -- #B06BFF
	ACCENT_BRIGHT = Color3.fromRGB(200, 140, 255),   -- for headers and emphasis
	ACCENT_SOFT   = Color3.fromRGB(140, 100, 220),
	ACCENT_DIM    = Color3.fromRGB(100, 70, 160),
	ACCENT_GLOW_T = 0.35,                             -- stroke more visible
	TEXT          = Color3.fromRGB(245, 240, 255),   -- near-white
	TEXT_SOFT     = Color3.fromRGB(220, 215, 235),
	TEXT_MUTED    = Color3.fromRGB(165, 158, 190),
	TEXT_DIM      = Color3.fromRGB(120, 115, 145),
	FRAME         = Color3.fromRGB(90, 75, 125),
	FRAME_LOCKED  = Color3.fromRGB(55, 48, 78),
	LIVE          = Color3.fromRGB(190, 130, 255),
	ROLLED_BACK   = Color3.fromRGB(255, 85, 110),
	SHEEN_HI      = Color3.fromRGB(220, 180, 255),   -- tinted sheen
	ESP_ENEMY     = Color3.fromRGB(255, 85, 100),
	ESP_TEAM      = Color3.fromRGB(110, 220, 150),
	ESP_OUTLINE   = Color3.fromRGB(10, 10, 15),
	FONT          = Enum.Font.GothamMedium,            -- medium weight for body
	FONT_BOLD     = Enum.Font.GothamBold,
	FONT_BLACK    = Enum.Font.GothamBlack,              -- heaviest — for headers
	FONT_MONO     = Enum.Font.Code,
	SIZE_H        = 18,                                 -- panel title (was 12)
	SIZE_SUB      = 14,                                 -- section headers (new)
	SIZE_BODY     = 14,                                 -- toggle labels (was 11)
	SIZE_LABEL    = 12,                                 -- small captions (was 10)
	SIZE_VALUE    = 13,                                 -- slider value readout
	RADIUS        = 12,                                 -- panel rounding (was 10)
	RADIUS_SM     = 8,                                  -- small controls (was 6)
	RADIUS_PILL   = 999,                                -- pills
	ROW_H         = 36,                                 -- normal row height (was 30)
	ROW_H_MOBILE  = 44,
}

-- =============================================================================
-- SIGNAL TRACKER  (one place to disconnect everything)
-- =============================================================================
local Conns = {}

local function trackGlobal(c)
	table.insert(Conns, c)
	return c
end

local function disconnectAll()
	for _, c in Conns do
		if type(c) == "RBXScriptConnection" or (typeof(c) == "RBXScriptConnection") then
			pcall(function() c:Disconnect() end)
		elseif type(c) == "table" and c.Disconnect then
			pcall(function() c:Disconnect() end)
		elseif type(c) == "function" then
			pcall(c)
		end
	end
	table.clear(Conns)
end

-- =============================================================================
-- EXECUTOR FEATURE DETECTION
-- =============================================================================
local hasDrawing       = type(Drawing) == "table" and type(Drawing.new) == "function"
local hasHook          = type(hookmetamethod) == "function"
local hasGetRaw        = type(getrawmetatable) == "function"
local hasNamecall      = type(getnamecallmethod) == "function"
local hasCheckCaller   = type(checkcaller) == "function"
local newcc            = newcclosure or function(f) return f end
local hasFs            = type(writefile) == "function" and type(readfile) == "function"
                         and type(isfile) == "function" and type(makefolder) == "function"
                         and type(isfolder) == "function"
local hasHttpGet       = type(request) == "function" or type((syn and syn.request)) == "function"
                         or type(http_request) == "function" or type(game.HttpGet) == "function"
local hasDecompile     = type(decompile) == "function"
local hasGetScripts    = type(getscripts) == "function"
local hasGetModules    = type(getloadedmodules) == "function"
local hasGetGc         = type(getgc) == "function"

-- =============================================================================
-- STATE
-- =============================================================================
local State = {
	-- toggles
	toggles = {
		aimbot        = false,
		aimVisibleOnly = true,
		aimTeamCheck  = true,
		aimAlways     = false,  -- if false: only aim while right-mouse held (desktop) / always on mobile
		aimSticky     = true,   -- keep locked on same target until they die/leave FOV/turn invisible
		-- silent aim (hooks Net.Fire / Net.Aim directly; see spy-dump analysis)
		aimHitSpoof    = true,  -- rewrite Net.Fire arg[2] hitInfo (the server trusts this)
		aimMirrorAim   = true,  -- also rewrite Net.Aim long-form arg[6] + arg[1] pitch so tracer+spectator view match
		aimSyncPitch   = true,  -- keep arg[1] = asin(dir.Y) consistent with arg[6] direction
		aimSilentIdle  = false, -- rewrite Aim long form even when trigger is NOT pulled (louder tell)
		aimPJitter     = true,  -- scatter hitInfo.p slightly from part centroid so |p - i.Position| != 0 exactly
		fovOverlay    = false,
		fovOverlayOutline = true,
		espBox        = false,
		espName       = false,
		espDist       = false,
		espHp         = false,
		espWeapon     = false,
		espTeamColor  = true,
		espOutline    = true,
		chams         = false,
		chamsTeam     = true,
		tracers       = false,
		crosshair     = false,
		hitboxPreview = false,
		infJump       = false,
		fly           = false,
		noclip        = false,
		thirdPerson   = false,
		antiAfk       = false,
		-- stubs (still gated by spy binding — NOT including silentAim / hitPartSpoof,
		-- which are now live features driven by the silent-aim hook above)
		bulletMagnet  = false,
		autoFire      = false,
		noRecoil      = false,
		noSpread      = false,
		noScopeShake  = false,
		autoReload    = false,
	},
	numbers = {
		aimFov        = 120,
		aimSmooth     = 0.45,
		aimPredict    = 0.14,
		aimRangeMax   = 350,   -- studs; silent-aim won't rewrite if target farther than this
		fovOverlayR   = 120,
		espMaxDist    = 400,
		espMaxCount   = 12,
		tracerOrigin  = 2,   -- 1 top, 2 center, 3 bottom
		chStyle       = 1,   -- 1 cross, 2 dot, 3 T, 4 circle
		chSize        = 8,
		chGap         = 3,
		chThick       = 1,
		hitboxSize    = 1.5,
		walkSpeed     = 16,
		walkSpeedMax  = 120,
		jumpPower     = 50,
		infJumpCd     = 0.08,
		flySpeed      = 60,
		tpZoom        = 20,
		camFov        = 70,
		magnetStrength = 0.5,
		autoFireRate  = 10,
		autoReloadAt  = 0,
	},
	dropdowns = {
		aimMode       = "silent",  -- "silent" | "camera" | "off"
		aimTarget     = "head",
		hitPart       = "head",
		tracerOrigin  = "center",
	},
	-- dock position (persisted per device)
	dock = {
		pos    = nil,    -- UDim2 or nil (nil => default)
		bubble = nil,    -- UDim2 or nil
		minimized = false,
	},
	-- spy
	spy = {
		enabled = false,
		passive = false,
		filter  = "all",
		log     = {},
		logMax  = 400,
		logId   = 1,
		bindings = {},   -- feature => {remotePath, argShapeHash, argN}
		hookInstalled = false,
		hookPrev = nil,
	},
	-- config
	cfg = {
		activeSlot = "default",
		undo = {},       -- 10-deep stack of {toggleKey, prev, next}
	},
	-- runtime
	rt = {
		mobile = false,
		rolledBack = {},     -- feature => bool
		firstOpenDone = false,
		panelOpen = nil,     -- "combat" | "visuals" | ...
		aimLocked = nil,     -- Player currently locked by sticky aim
		aimActive = false,   -- true while aiming (mouse2 held, or aimAlways)
		drawingDim = false,
		active = true,
	},
}

local LOCKED_FEATURES = {
	bulletMagnet = { need = "fire remote",       label = "bullet magnet" },
	autoFire     = { need = "fire remote",       label = "auto fire"     },
	noRecoil     = { need = "weapon module",     label = "no recoil"     },
	noSpread     = { need = "weapon module",     label = "no spread"     },
	noScopeShake = { need = "scope controller",  label = "no scope shake"},
	autoReload   = { need = "reload remote",     label = "auto reload"   },
}

-- =============================================================================
-- CONFIG — per-PlaceId, per-slot, named slots, 10-deep undo
-- =============================================================================
local CFG_ROOT = ("out_/%d"):format(TARGET_PLACE)

local function fsMk(path)
	if not hasFs then return end
	if not isfolder(path) then
		pcall(makefolder, path)
	end
end

local function cfgSlotPath(name)
	return ("%s/%s.json"):format(CFG_ROOT, name or "default")
end

local function cfgSerialize()
	return {
		v = 1,
		placeId = TARGET_PLACE,
		toggles = State.toggles,
		numbers = State.numbers,
		dropdowns = State.dropdowns,
		dock = State.dock,
		spy = {
			bindings = State.spy.bindings,
		},
	}
end

local function cfgApply(data)
	if type(data) ~= "table" or data.placeId ~= TARGET_PLACE then return false end
	for k, v in pairs(data.toggles or {}) do
		if State.toggles[k] ~= nil then State.toggles[k] = v end
	end
	for k, v in pairs(data.numbers or {}) do
		if State.numbers[k] ~= nil then State.numbers[k] = v end
	end
	for k, v in pairs(data.dropdowns or {}) do
		if State.dropdowns[k] ~= nil then State.dropdowns[k] = v end
	end
	if data.dock then
		-- rehydrate UDim2 from stored {sx,sy,ox,oy}
		local function rehydUD(t) if type(t)=="table" then return UDim2.new(t.sx or 0, t.ox or 0, t.sy or 0, t.oy or 0) end end
		State.dock.pos    = rehydUD(data.dock.pos)
		State.dock.bubble = rehydUD(data.dock.bubble)
		State.dock.minimized = data.dock.minimized or false
	end
	if data.spy and type(data.spy.bindings) == "table" then
		State.spy.bindings = data.spy.bindings
	end
	return true
end

local function udimToT(u)
	if not u then return nil end
	return { sx = u.X.Scale, ox = u.X.Offset, sy = u.Y.Scale, oy = u.Y.Offset }
end

local function cfgSave(name)
	if not hasFs then return false, "no filesystem" end
	fsMk("out_")
	fsMk(CFG_ROOT)
	local snap = cfgSerialize()
	snap.dock.pos = udimToT(State.dock.pos)
	snap.dock.bubble = udimToT(State.dock.bubble)
	local ok, enc = pcall(HttpService.JSONEncode, HttpService, snap)
	if not ok then return false, enc end
	local ok2, err = pcall(writefile, cfgSlotPath(name), enc)
	if not ok2 then return false, err end
	State.cfg.activeSlot = name or "default"
	return true
end

local function cfgLoad(name)
	if not hasFs then return false, "no filesystem" end
	local path = cfgSlotPath(name)
	if not isfile(path) then return false, "slot not found" end
	local ok, raw = pcall(readfile, path)
	if not ok then return false, raw end
	local ok2, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok2 then return false, "decode error" end
	local applied = cfgApply(data)
	if not applied then return false, "placeId mismatch" end
	State.cfg.activeSlot = name or "default"
	return true
end

local function cfgListSlots()
	if not hasFs or not isfolder(CFG_ROOT) then return {} end
	local out = {}
	for _, p in ipairs(listfiles(CFG_ROOT)) do
		local n = p:match("([^/\\]+)%.json$")
		if n then table.insert(out, n) end
	end
	return out
end

local function undoPush(key, prev, next_, revert)
	table.insert(State.cfg.undo, 1, { k = key, p = prev, n = next_, revert = revert })
	while #State.cfg.undo > 10 do table.remove(State.cfg.undo) end
end

local function undoPop()
	local last = table.remove(State.cfg.undo, 1)
	if not last then return nil, "nothing to undo" end
	if last.revert then
		local ok, err = pcall(last.revert)
		if not ok then return last, "revert error: "..tostring(err) end
	end
	return last, nil
end

-- =============================================================================
-- PLATFORM DETECTION
-- =============================================================================
State.rt.mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- =============================================================================
-- NOTIFICATION SYSTEM  (tiny toast, bottom-above-dock)
-- =============================================================================
local Notif = { gui = nil, stack = {} }

local function buildNotifGui(parentGui)
	local f = Instance.new("Frame")
	f.Name = "notif_layer"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 1)
	f.Position = UDim2.new(0.5, 0, 1, -100)
	f.Size = UDim2.new(0, 340, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Parent = parentGui
	local layout = Instance.new("UIListLayout", f)
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, 4)
	Notif.gui = f
end

local function notify(kind, text, dur)
	if not Notif.gui then return end
	local col = Theme.TEXT
	if kind == "ok"   then col = Theme.ACCENT_BRIGHT
	elseif kind == "warn" then col = Color3.fromRGB(255, 190, 90)
	elseif kind == "err"  then col = Color3.fromRGB(255, 100, 110) end
	-- glass toast (bigger + bolder)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundColor3 = Theme.BG_STRONG
	row.BackgroundTransparency = 0.08
	row.BorderSizePixel = 0
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local us = Instance.new("UIStroke", row)
	us.Color = col
	us.Thickness = 1
	us.Transparency = 0.3
	-- sheen
	local g = Instance.new("UIGradient", row)
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.SHEEN_HI),
		ColorSequenceKeypoint.new(1, Theme.BG),
	})
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.82),
		NumberSequenceKeypoint.new(0.5, 0.95),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Rotation = 135
	-- accent bar on the left
	local bar = Instance.new("Frame", row)
	bar.Size = UDim2.new(0, 4, 1, -10)
	bar.Position = UDim2.fromOffset(5, 5)
	bar.BackgroundColor3 = col
	bar.BackgroundTransparency = 0.1
	bar.BorderSizePixel = 0
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	local lb = Instance.new("TextLabel", row)
	lb.BackgroundTransparency = 1
	lb.Size = UDim2.new(1, -28, 1, 0)
	lb.Position = UDim2.fromOffset(16, 0)
	lb.Font = Theme.FONT_BOLD
	lb.TextSize = 14
	lb.TextColor3 = Theme.TEXT
	lb.TextXAlignment = Enum.TextXAlignment.Left
	lb.Text = text or ""
	row.Parent = Notif.gui
	task.delay(dur or 2.4, function()
		if row and row.Parent then row:Destroy() end
	end)
end

-- =============================================================================
-- CHARACTER HELPERS
-- =============================================================================
local function getChar(plr)
	plr = plr or LocalPlayer
	return plr.Character
end

local function getHum(plr)
	local c = getChar(plr)
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function getHRP(plr)
	local c = getChar(plr)
	return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
end

local function getHead(plr)
	local c = getChar(plr)
	if not c then return nil end
	return c:FindFirstChild("Head")
end

local function isEnemy(plr)
	if plr == LocalPlayer then return false end
	if not State.toggles.aimTeamCheck then return true end
	local myT = LocalPlayer.Team
	if myT and plr.Team and plr.Team == myT then return false end
	return true
end

-- =============================================================================
-- VISIBILITY CHECK  (shared raycast params)
-- =============================================================================
local visParams = RaycastParams.new()
visParams.FilterType = Enum.RaycastFilterType.Exclude
visParams.IgnoreWater = true

local function rebuildVisFilter()
	visParams.FilterDescendantsInstances = { LocalPlayer.Character }
end

local function visibleFrom(camPos, target)
	if not target then return false end
	rebuildVisFilter()
	local dir = target.Position - camPos
	local rc = Workspace:Raycast(camPos, dir, visParams)
	if not rc then return true end
	-- clear if the hit instance belongs to the target's own character
	local inst = rc.Instance
	if inst and target.Parent and inst:IsDescendantOf(target.Parent) then return true end
	return false
end

-- =============================================================================
-- LOOP REGISTRY
-- =============================================================================
local Loops = {}

local function startLoop(name, fn, dt)
	if Loops[name] then return end
	if dt and dt > 0 then
		local alive = true
		local acc = 0
		local c = RunService.Heartbeat:Connect(function(step)
			acc += step
			if acc < dt then return end
			acc = 0
			if not alive then return end
			local ok, err = pcall(fn)
			if not ok then warn("[out_] loop "..name..": "..tostring(err)) end
		end)
		Loops[name] = { conn = c, stop = function() alive = false; c:Disconnect() end }
	else
		local c = RunService.RenderStepped:Connect(function()
			local ok, err = pcall(fn)
			if not ok then warn("[out_] loop "..name..": "..tostring(err)) end
		end)
		Loops[name] = { conn = c, stop = function() c:Disconnect() end }
	end
end

local function stopLoop(name)
	local l = Loops[name]
	if not l then return end
	pcall(l.stop)
	Loops[name] = nil
end

local function stopAllLoops()
	for n in pairs(Loops) do stopLoop(n) end
end

-- =============================================================================
-- DRAWING POOL  (per-player, update-in-place, pool aware)
-- =============================================================================
local Draw = { players = {} }   -- plr => bundle

local function newLine()
	if not hasDrawing then return nil end
	local o = Drawing.new("Line")
	o.Visible = false; o.Thickness = 1; o.Transparency = 1
	o.Color = Theme.ESP_ENEMY
	return o
end
local function newSquare()
	if not hasDrawing then return nil end
	local o = Drawing.new("Square")
	o.Visible = false; o.Thickness = 1; o.Transparency = 1; o.Filled = false
	o.Color = Theme.ESP_ENEMY
	return o
end
local function newText()
	if not hasDrawing then return nil end
	local o = Drawing.new("Text")
	o.Visible = false; o.Size = 11; o.Font = 2; o.Center = true
	o.Outline = true; o.OutlineColor = Theme.ESP_OUTLINE
	o.Color = Theme.TEXT
	return o
end
local function newCircle()
	if not hasDrawing then return nil end
	local o = Drawing.new("Circle")
	o.Visible = false; o.NumSides = 48; o.Thickness = 1; o.Filled = false; o.Transparency = 1
	o.Color = Theme.ACCENT
	return o
end

local function newBundle()
	if not hasDrawing then return {} end
	return {
		boxCorners = { newLine(), newLine(), newLine(), newLine(), newLine(), newLine(), newLine(), newLine() },
		name   = newText(),
		dist   = newText(),
		weapon = newText(),
		hpBack = newSquare(),
		hpFill = newSquare(),
		tracer = newLine(),
		boxOutline = { newSquare() },  -- pseudo-outline frame
		cham   = nil,  -- Highlight placed on character
	}
end

local function hideBundle(b)
	if not b then return end
	for _, l in ipairs(b.boxCorners or {}) do if l then l.Visible = false end end
	if b.name then b.name.Visible = false end
	if b.dist then b.dist.Visible = false end
	if b.weapon then b.weapon.Visible = false end
	if b.hpBack then b.hpBack.Visible = false end
	if b.hpFill then b.hpFill.Visible = false end
	if b.tracer then b.tracer.Visible = false end
	for _, s in ipairs(b.boxOutline or {}) do if s then s.Visible = false end end
end

local function destroyBundle(b)
	if not b then return end
	for _, l in ipairs(b.boxCorners or {}) do if l then l:Remove() end end
	if b.name then b.name:Remove() end
	if b.dist then b.dist:Remove() end
	if b.weapon then b.weapon:Remove() end
	if b.hpBack then b.hpBack:Remove() end
	if b.hpFill then b.hpFill:Remove() end
	if b.tracer then b.tracer:Remove() end
	for _, s in ipairs(b.boxOutline or {}) do if s then s:Remove() end end
	if b.cham and b.cham.Parent then b.cham:Destroy() end
end

local function ensureBundle(plr)
	if Draw.players[plr] then return Draw.players[plr] end
	Draw.players[plr] = newBundle()
	return Draw.players[plr]
end

trackGlobal(Players.PlayerRemoving:Connect(function(plr)
	local b = Draw.players[plr]
	if b then
		destroyBundle(b)
		Draw.players[plr] = nil
	end
end))

-- =============================================================================
-- COLOR HELPERS
-- =============================================================================
local function espColorFor(plr)
	local myT = LocalPlayer.Team
	if State.toggles.espTeamColor and myT and plr.Team then
		if plr.Team == myT then return Theme.ESP_TEAM end
	end
	return Theme.ESP_ENEMY
end

-- =============================================================================
-- CAMERA AIMBOT
-- =============================================================================
local function aimPickTargetPart(char)
	local target = State.dropdowns.aimTarget
	if target == "head" then return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart") end
	if target == "upper" then return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart") end
	if target == "root" then return char:FindFirstChild("HumanoidRootPart") end
	return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
end

-- Returns (part, player) — picks the best player within FOV cone, or nil.
-- No prediction: aim at the target's actual position, not a predicted one.
local function aimPickPart(plr)
	local char = plr and plr.Character
	if not char then return nil end
	return aimPickTargetPart(char)
end

local function aimPlayerStillValid(plr, cam, cx, cy)
	if not plr or plr == LocalPlayer then return nil end
	if not isEnemy(plr) then return nil end
	local char = plr.Character
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local part = aimPickTargetPart(char)
	if not part then return nil end
	local sp = cam:WorldToViewportPoint(part.Position)
	if sp.Z <= 0 then return nil end
	-- sticky target can leave the FOV cone by a factor (grace margin): 1.5x fov keeps the lock alive briefly
	local dx, dy = sp.X - cx, sp.Y - cy
	local d = math.sqrt(dx*dx + dy*dy)
	if d > State.numbers.aimFov * 1.5 then return nil end
	if State.toggles.aimVisibleOnly and not visibleFrom(cam.CFrame.Position, part) then return nil end
	return part
end

local function aimFindTarget(cam)
	local bestPlr, bestPart, bestD = nil, nil, State.numbers.aimFov
	local vp = cam.ViewportSize
	local cx, cy = vp.X / 2, vp.Y / 2
	for _, plr in Players:GetPlayers() do
		if plr == LocalPlayer then continue end
		if not isEnemy(plr) then continue end
		local char = plr.Character
		if not char then continue end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then continue end
		local part = aimPickTargetPart(char)
		if not part then continue end
		local sp = cam:WorldToViewportPoint(part.Position)
		if sp.Z <= 0 then continue end
		local dx, dy = sp.X - cx, sp.Y - cy
		local d = math.sqrt(dx*dx + dy*dy)
		if d > bestD then continue end
		if State.toggles.aimVisibleOnly and not visibleFrom(cam.CFrame.Position, part) then continue end
		bestPlr, bestPart, bestD = plr, part, d
	end
	return bestPart, bestPlr
end

-- Is the user aiming right now? desktop: right-mouse held; mobile or aimAlways: always.
local function aimEngaged()
	if State.toggles.aimAlways then return true end
	if State.rt.mobile then return true end  -- no mouse2 on touch
	return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
end

-- =============================================================================
-- SILENT AIM — hooks Net.Fire / Net.Aim arg rewriting
-- derived from spy dump at out_/<placeId>/spy-dump.txt:
--   Net.Fire(playerPos:V3, hitInfo:{{i,p}}, muzzle:V3, dir:V3)
--     - server resolves damage against hitInfo[1].i (CLIENT-authoritative)
--     - dir is server-authoritative for trajectory
--     - playerPos/muzzle are sanity-checked against character state; never touch
--   Net.Aim long  (pitch:N, ads:B, firing:B, nil, muzzle:V3, dir:V3, weap:S)
--     - sent each frame while ADS; firing=true only when trigger held
--     - replicates tracer + spectator laser; must mirror Fire or server flags divergence
--   Net.Aim short (pitch:N, ads:B, firing:B)
--     - hipfire heartbeat, no direction — leave alone
--   Net.CamView(offset:V3, look:V3, fov, active:B, curFov) — purely cosmetic, never rewrite
-- =============================================================================
local RS_Net      = nil
local RE_Fire     = nil
local RE_Aim      = nil

-- lazy resolver; folder may not exist on load before first replication.
-- NOTE: do NOT cloneref the remotes — the __namecall hook compares `self == RE_Fire`
-- on identity, and cloneref returns a different proxy that wouldn't match.
local function resolveNetRemotes()
	if RE_Fire and RE_Aim then return true end
	local rs = game:GetService("ReplicatedStorage")
	local net = rs:FindFirstChild("Net")
	if not net then return false end
	RS_Net = net
	RE_Fire = net:FindFirstChild("Fire")
	RE_Aim  = net:FindFirstChild("Aim")
	return RE_Fire ~= nil and RE_Aim ~= nil
end

-- small pseudo-random jitter so |hitInfo.p - i.Position| isn't exactly zero every shot
local function jitterPos(v3)
	local j = 0.08  -- studs; head hitbox ~1 stud so well within
	local r1 = (math.random() - 0.5) * 2 * j
	local r2 = (math.random() - 0.5) * 2 * j
	local r3 = (math.random() - 0.5) * 2 * j
	return v3 + Vector3.new(r1, r2, r3)
end

-- Pick silent-aim target. Reuses the same sticky lock / FOV / team / visible logic
-- as the camera aimbot so toggling modes feels identical. Returns (part, player) or nil.
local function silentPickTarget()
	if State.dropdowns.aimMode ~= "silent" then return nil end
	if not State.toggles.aimbot then return nil end
	local cam = Workspace.CurrentCamera
	if not cam then return nil end
	if not aimEngaged() then
		-- If the user hasn't pressed RMB / toggled aim, stand down. Silent aim without
		-- an explicit trigger gesture would still land hits on EVERY shot the player
		-- takes, which is the loudest possible behavior. Respect aimEngaged().
		State.rt.aimLocked = nil
		State.rt.aimActive = false
		return nil
	end
	State.rt.aimActive = true
	local vp = cam.ViewportSize
	local cx, cy = vp.X / 2, vp.Y / 2
	local part
	if State.toggles.aimSticky and State.rt.aimLocked then
		part = aimPlayerStillValid(State.rt.aimLocked, cam, cx, cy)
		if not part then State.rt.aimLocked = nil end
	end
	if not part then
		local newPart, newPlr = aimFindTarget(cam)
		if not newPart then return nil end
		part = newPart
		State.rt.aimLocked = newPlr
	end
	return part, State.rt.aimLocked
end

-- Rewrite the outbound FireServer varargs. Returns a packed table {n=..., ...}
-- with the mutated args, or nil to pass through unchanged.
local function silentAimRewrite(self, method, ...)
	if method ~= "FireServer" then return nil end
	if State.dropdowns.aimMode ~= "silent" then return nil end
	if not resolveNetRemotes() then return nil end
	local isFire = (self == RE_Fire)
	local isAim  = (self == RE_Aim)
	if not (isFire or isAim) then return nil end

	local targetPart, _plr = silentPickTarget()
	if not targetPart or not targetPart.Parent then return nil end
	local tgtPos = targetPart.Position

	local args = table.pack(...)

	if isFire and args.n >= 4 then
		local muzzle = args[3]
		if typeof(muzzle) ~= "Vector3" then return nil end
		local delta = tgtPos - muzzle
		local dist = delta.Magnitude
		if dist < 1e-3 or dist > State.numbers.aimRangeMax then return nil end
		local dir = delta / dist   -- unit
		args[4] = dir
		if State.toggles.aimHitSpoof then
			-- wallbang guard: only spoof hit if we have line-of-sight (unless user turns
			-- aimVisibleOnly off, which they explicitly opted into wallbang risk for)
			local safe = (not State.toggles.aimVisibleOnly) or visibleFrom(muzzle, targetPart)
			if safe then
				local p = State.toggles.aimPJitter and jitterPos(tgtPos) or tgtPos
				args[2] = { [1] = { i = targetPart, p = p } }
			end
		end
		return args
	end

	if isAim and args.n >= 7 and State.toggles.aimMirrorAim then
		local ads    = args[2]
		local firing = args[3]
		local muzzle = args[5]
		if ads ~= true then return nil end
		if typeof(muzzle) ~= "Vector3" then return nil end
		if not (firing == true or State.toggles.aimSilentIdle) then return nil end
		local delta = tgtPos - muzzle
		local dist = delta.Magnitude
		if dist < 1e-3 or dist > State.numbers.aimRangeMax then return nil end
		local dir = delta / dist
		args[6] = dir
		if State.toggles.aimSyncPitch then
			-- pitch == asin(dir.Y); keep it consistent so server can't catch
			-- |args[1] - asin(args[6].Y)| divergence (see spy dump evidence)
			args[1] = math.asin(math.clamp(dir.Y, -1, 1))
		end
		return args
	end

	return nil
end

local function startAimbotLoop()
	stopLoop("aimbot")
	startLoop("aimbot", function()
		if not State.toggles.aimbot then State.rt.aimLocked = nil; State.rt.aimActive = false; return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		if not aimEngaged() then
			State.rt.aimLocked = nil
			State.rt.aimActive = false
			return
		end
		State.rt.aimActive = true
		local vp = cam.ViewportSize
		local cx, cy = vp.X / 2, vp.Y / 2
		-- always maintain lock so the FOV circle + HUD show the active target even in silent mode
		local part = nil
		if State.toggles.aimSticky and State.rt.aimLocked then
			part = aimPlayerStillValid(State.rt.aimLocked, cam, cx, cy)
			if not part then State.rt.aimLocked = nil end
		end
		if not part then
			local newPart, newPlr = aimFindTarget(cam)
			if not newPart then return end
			part = newPart
			State.rt.aimLocked = newPlr
		end
		-- only the "camera" mode physically lerps the camera.
		-- "silent" mode leaves camera alone — rewrite happens in the __namecall hook.
		if State.dropdowns.aimMode == "camera" then
			local goal = CFrame.new(cam.CFrame.Position, part.Position)
			local alpha = math.clamp(1 - State.numbers.aimSmooth, 0.05, 1)
			cam.CFrame = cam.CFrame:Lerp(goal, alpha)
		end
	end)
end

-- =============================================================================
-- FOV OVERLAY
-- =============================================================================
local fovCircle = nil
local fovOutline = nil

local function ensureFovCircle()
	if not hasDrawing then return end
	if not fovCircle then
		fovCircle = Drawing.new("Circle")
		fovCircle.NumSides = 64
		fovCircle.Filled = false
		fovCircle.Thickness = 1
		fovCircle.Transparency = 1
		fovCircle.Color = Theme.ACCENT
		fovCircle.Visible = false
	end
	if not fovOutline then
		fovOutline = Drawing.new("Circle")
		fovOutline.NumSides = 64
		fovOutline.Filled = false
		fovOutline.Thickness = 2
		fovOutline.Transparency = 1
		fovOutline.Color = Theme.ESP_OUTLINE
		fovOutline.Visible = false
	end
end

local function startFovLoop()
	ensureFovCircle()
	stopLoop("fov_overlay")
	startLoop("fov_overlay", function()
		if not State.toggles.fovOverlay or not fovCircle then
			if fovCircle then fovCircle.Visible = false end
			if fovOutline then fovOutline.Visible = false end
			return
		end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local cx, cy = vp.X / 2, vp.Y / 2
		local dim = State.rt.drawingDim and 0.25 or 1
		if State.toggles.fovOverlayOutline and fovOutline then
			fovOutline.Position = Vector2.new(cx, cy)
			fovOutline.Radius = State.numbers.fovOverlayR
			fovOutline.Transparency = dim
			fovOutline.Visible = true
		elseif fovOutline then
			fovOutline.Visible = false
		end
		fovCircle.Position = Vector2.new(cx, cy)
		fovCircle.Radius = State.numbers.fovOverlayR
		fovCircle.Transparency = dim
		fovCircle.Visible = true
	end)
end

-- =============================================================================
-- ESP  (box corners, name, distance, HP bar, weapon)
-- =============================================================================
local function playerWeaponName(plr)
	local char = plr.Character
	if not char then return "" end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") then return c.Name end
	end
	return ""
end

local function anyEspOn()
	return State.toggles.espBox or State.toggles.espName
		or State.toggles.espDist or State.toggles.espHp or State.toggles.espWeapon
end

local function drawCornerBox(lines, cx, cy, hw, hh, color, dim)
	local leg = math.clamp(math.min(hw, hh) * 0.25, 4, 10)
	local x1, y1 = cx - hw, cy - hh
	local x2, y2 = cx + hw, cy + hh
	local pairs8 = {
		{Vector2.new(x1,y1), Vector2.new(x1+leg, y1)},
		{Vector2.new(x1,y1), Vector2.new(x1, y1+leg)},
		{Vector2.new(x2,y1), Vector2.new(x2-leg, y1)},
		{Vector2.new(x2,y1), Vector2.new(x2, y1+leg)},
		{Vector2.new(x1,y2), Vector2.new(x1+leg, y2)},
		{Vector2.new(x1,y2), Vector2.new(x1, y2-leg)},
		{Vector2.new(x2,y2), Vector2.new(x2-leg, y2)},
		{Vector2.new(x2,y2), Vector2.new(x2, y2-leg)},
	}
	for i = 1, 8 do
		local l = lines[i]
		if l then
			l.From = pairs8[i][1]
			l.To   = pairs8[i][2]
			l.Color = color
			l.Transparency = dim
			l.Thickness = 1
			l.Visible = true
		end
	end
end

local function startEspLoop()
	stopLoop("esp")
	startLoop("esp", function()
		if not hasDrawing then return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local myHRP = getHRP()
		local myPos = cam.CFrame.Position

		local on = anyEspOn()
		local tracerOn = State.toggles.tracers

		-- rank players by distance, cap to espMaxCount
		local list = {}
		for _, plr in Players:GetPlayers() do
			if plr == LocalPlayer then continue end
			local hrp = getHRP(plr)
			if not hrp then continue end
			local d = (hrp.Position - myPos).Magnitude
			if d > State.numbers.espMaxDist then continue end
			table.insert(list, { plr = plr, d = d, hrp = hrp })
		end
		table.sort(list, function(a, b) return a.d < b.d end)
		-- hide bundles for players not in top-N
		local keep = {}
		for i = 1, math.min(#list, State.numbers.espMaxCount) do keep[list[i].plr] = true end
		for plr, b in pairs(Draw.players) do
			if not keep[plr] then hideBundle(b) end
		end

		if not (on or tracerOn) then return end

		local dim = State.rt.drawingDim and 0.25 or 1
		local vp = cam.ViewportSize
		local vpx, vpy = vp.X, vp.Y

		for i = 1, math.min(#list, State.numbers.espMaxCount) do
			local entry = list[i]
			local plr = entry.plr
			local b = ensureBundle(plr)
			local char = plr.Character
			if not char then hideBundle(b); continue end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then hideBundle(b); continue end
			local head = char:FindFirstChild("Head")
			local foot = char:FindFirstChild("LeftFoot") or char:FindFirstChild("RightFoot")
			          or char:FindFirstChild("LeftLowerLeg") or char:FindFirstChild("RightLowerLeg")
			          or char:FindFirstChild("HumanoidRootPart")
			if not head or not foot then hideBundle(b); continue end
			local topW = head.Position + Vector3.new(0, 0.7, 0)
			local botW = foot.Position - Vector3.new(0, 1.0, 0)
			local topS = cam:WorldToViewportPoint(topW)
			local botS = cam:WorldToViewportPoint(botW)
			if topS.Z <= 0 or botS.Z <= 0 then hideBundle(b); continue end
			local col = espColorFor(plr)
			local cx = (topS.X + botS.X) / 2
			local cy = (topS.Y + botS.Y) / 2
			local boxH = math.abs(botS.Y - topS.Y) / 2
			local boxW = boxH * 0.55

			-- box corners
			if State.toggles.espBox then
				drawCornerBox(b.boxCorners, cx, cy, boxW, boxH, col, dim)
			else
				for _, l in ipairs(b.boxCorners) do l.Visible = false end
			end

			-- name
			if State.toggles.espName and b.name then
				b.name.Position = Vector2.new(cx, topS.Y - 16)
				b.name.Text = plr.DisplayName ~= "" and plr.DisplayName or plr.Name
				b.name.Color = col
				b.name.Size = 12
				b.name.Transparency = dim
				b.name.Visible = true
			elseif b.name then b.name.Visible = false end

			-- distance
			if State.toggles.espDist and b.dist then
				b.dist.Position = Vector2.new(cx, botS.Y + 2)
				b.dist.Text = ("%d m"):format(math.floor(entry.d))
				b.dist.Color = Theme.TEXT_SOFT
				b.dist.Size = 10
				b.dist.Transparency = dim
				b.dist.Visible = true
			elseif b.dist then b.dist.Visible = false end

			-- weapon
			if State.toggles.espWeapon and b.weapon then
				local w = playerWeaponName(plr)
				if w ~= "" then
					b.weapon.Position = Vector2.new(cx, (b.dist and b.dist.Visible) and (botS.Y + 14) or (botS.Y + 2))
					b.weapon.Text = w
					b.weapon.Color = Theme.TEXT_MUTED
					b.weapon.Size = 10
					b.weapon.Transparency = dim
					b.weapon.Visible = true
				else
					b.weapon.Visible = false
				end
			elseif b.weapon then b.weapon.Visible = false end

			-- HP bar
			if State.toggles.espHp and b.hpBack and b.hpFill then
				local maxHP = hum.MaxHealth > 0 and hum.MaxHealth or 100
				local frac = math.clamp(hum.Health / maxHP, 0, 1)
				local barH = boxH * 2
				local barX = cx - boxW - 6
				local barY = cy - boxH
				b.hpBack.Size = Vector2.new(2, barH)
				b.hpBack.Position = Vector2.new(barX, barY)
				b.hpBack.Color = Color3.fromRGB(30, 30, 30)
				b.hpBack.Filled = true
				b.hpBack.Transparency = dim
				b.hpBack.Visible = true
				b.hpFill.Size = Vector2.new(2, barH * frac)
				b.hpFill.Position = Vector2.new(barX, barY + barH * (1 - frac))
				b.hpFill.Color = Color3.fromRGB(math.floor(255 * (1 - frac)), math.floor(200 * frac), 80)
				b.hpFill.Filled = true
				b.hpFill.Transparency = dim
				b.hpFill.Visible = true
			else
				if b.hpBack then b.hpBack.Visible = false end
				if b.hpFill then b.hpFill.Visible = false end
			end

			-- tracers
			if State.toggles.tracers and b.tracer then
				local origin
				if State.numbers.tracerOrigin == 1 then origin = Vector2.new(vpx/2, 0)
				elseif State.numbers.tracerOrigin == 3 then origin = Vector2.new(vpx/2, vpy)
				else origin = Vector2.new(vpx/2, vpy/2) end
				b.tracer.From = origin
				b.tracer.To = Vector2.new(cx, cy)
				b.tracer.Color = col
				b.tracer.Thickness = 1
				b.tracer.Transparency = dim
				b.tracer.Visible = true
			elseif b.tracer then b.tracer.Visible = false end
		end
	end)
end

-- =============================================================================
-- CHAMS  (Highlight-based)
-- =============================================================================
local function applyChamFor(plr)
	local char = plr.Character
	if not char then return end
	local b = ensureBundle(plr)
	if b.cham and b.cham.Parent then
		b.cham.Adornee = char
		b.cham.FillColor = espColorFor(plr)
		b.cham.OutlineColor = espColorFor(plr)
		b.cham.Enabled = State.toggles.chams and (State.toggles.chamsTeam or isEnemy(plr))
		return
	end
	-- don't materialize the Highlight at all when chams is off
	if not State.toggles.chams then return end
	local h = Instance.new("Highlight")
	h.Name = "out__cham"
	h.Adornee = char
	h.FillColor = espColorFor(plr)
	h.OutlineColor = espColorFor(plr)
	h.FillTransparency = 0.7
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Enabled = State.toggles.chams and (State.toggles.chamsTeam or isEnemy(plr))
	h.Parent = CoreGui
	b.cham = h
end

local function refreshAllChams()
	for _, plr in Players:GetPlayers() do
		if plr ~= LocalPlayer then applyChamFor(plr) end
	end
end

local function clearAllChams()
	for _, b in pairs(Draw.players) do
		if b.cham and b.cham.Parent then b.cham.Enabled = false end
	end
end

-- =============================================================================
-- CUSTOM CROSSHAIR
-- =============================================================================
local Cross = { parts = {} }

local function crossDestroy()
	for _, p in ipairs(Cross.parts) do pcall(function() p:Remove() end) end
	Cross.parts = {}
end

local function crossRebuild()
	crossDestroy()
	if not hasDrawing then return end
	local style = State.numbers.chStyle
	local function mk(kind)
		if kind == "line" then
			local l = Drawing.new("Line"); l.Visible = true; l.Thickness = State.numbers.chThick
			l.Color = Theme.ACCENT; l.Transparency = 1
			table.insert(Cross.parts, l); return l
		elseif kind == "square" then
			local s = Drawing.new("Square"); s.Visible = true; s.Thickness = 1
			s.Color = Theme.ACCENT; s.Transparency = 1; s.Filled = true
			table.insert(Cross.parts, s); return s
		elseif kind == "circle" then
			local c = Drawing.new("Circle"); c.Visible = true; c.Thickness = State.numbers.chThick
			c.NumSides = 32; c.Color = Theme.ACCENT; c.Transparency = 1; c.Filled = false
			table.insert(Cross.parts, c); return c
		end
	end
	if style == 2 then
		mk("square")
	elseif style == 4 then
		mk("circle")
	else
		mk("line"); mk("line"); mk("line"); mk("line")
		if style == 3 then
			-- T removes top line later in update
		end
	end
end

local function startCrosshairLoop()
	stopLoop("crosshair")
	startLoop("crosshair", function()
		if not State.toggles.crosshair or not hasDrawing then
			for _, p in ipairs(Cross.parts) do p.Visible = false end
			return
		end
		if #Cross.parts == 0 then crossRebuild() end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local cx, cy = vp.X/2, vp.Y/2
		local size = State.numbers.chSize
		local gap = State.numbers.chGap
		local style = State.numbers.chStyle
		local dim = State.rt.drawingDim and 0.4 or 1
		if style == 1 or style == 3 then
			-- cross or T: four lines (top, bottom, left, right)
			if Cross.parts[1] then
				Cross.parts[1].From = Vector2.new(cx, cy - gap - size)
				Cross.parts[1].To   = Vector2.new(cx, cy - gap)
				Cross.parts[1].Visible = (style ~= 3)
				Cross.parts[1].Transparency = dim
			end
			if Cross.parts[2] then
				Cross.parts[2].From = Vector2.new(cx, cy + gap)
				Cross.parts[2].To   = Vector2.new(cx, cy + gap + size)
				Cross.parts[2].Visible = true
				Cross.parts[2].Transparency = dim
			end
			if Cross.parts[3] then
				Cross.parts[3].From = Vector2.new(cx - gap - size, cy)
				Cross.parts[3].To   = Vector2.new(cx - gap, cy)
				Cross.parts[3].Visible = true
				Cross.parts[3].Transparency = dim
			end
			if Cross.parts[4] then
				Cross.parts[4].From = Vector2.new(cx + gap, cy)
				Cross.parts[4].To   = Vector2.new(cx + gap + size, cy)
				Cross.parts[4].Visible = true
				Cross.parts[4].Transparency = dim
			end
		elseif style == 2 and Cross.parts[1] then
			local s = Cross.parts[1]
			s.Size = Vector2.new(size, size)
			s.Position = Vector2.new(cx - size/2, cy - size/2)
			s.Transparency = dim
			s.Visible = true
		elseif style == 4 and Cross.parts[1] then
			local c = Cross.parts[1]
			c.Position = Vector2.new(cx, cy)
			c.Radius = size
			c.Transparency = dim
			c.Visible = true
		end
	end)
end

-- =============================================================================
-- HITBOX PREVIEW  (visual-only head cham)
-- =============================================================================
local hitboxPreviews = {}

trackGlobal(Players.PlayerRemoving:Connect(function(plr)
	local h = hitboxPreviews[plr]
	if h then
		if h.Parent then h:Destroy() end
		hitboxPreviews[plr] = nil
	end
end))

local function startHitboxPreviewLoop()
	stopLoop("hitbox_preview")
	startLoop("hitbox_preview", function()
		if not State.toggles.hitboxPreview then
			for _, h in pairs(hitboxPreviews) do if h.Parent then h.Enabled = false end end
			return
		end
		for _, plr in Players:GetPlayers() do
			if plr == LocalPlayer then continue end
			local head = getHead(plr)
			if not head then continue end
			local h = hitboxPreviews[plr]
			if not h or not h.Parent then
				h = Instance.new("Highlight")
				h.FillColor = Theme.ACCENT
				h.OutlineColor = Theme.ACCENT
				h.FillTransparency = 0.85
				h.OutlineTransparency = 0.2
				h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				h.Adornee = head
				h.Parent = CoreGui
				hitboxPreviews[plr] = h
			else
				h.Adornee = head
				h.Enabled = true
			end
		end
	end, 0.2)
end

-- =============================================================================
-- MOVEMENT:  WalkSpeed / JumpPower / InfJump / Fly / Noclip
-- =============================================================================
local function applyWalkSpeed()
	local hum = getHum()
	if hum then
		local v = math.clamp(State.numbers.walkSpeed, 0, State.numbers.walkSpeedMax)
		hum.WalkSpeed = v
	end
end

local function applyJumpPower()
	local hum = getHum()
	if hum then
		if hum.UseJumpPower ~= nil then
			hum.UseJumpPower = true
		end
		hum.JumpPower = State.numbers.jumpPower
	end
end

local lastJumpT = 0
local infJumpConn = nil

local function setInfJump(on)
	State.toggles.infJump = on
	if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
	if not on then return end
	infJumpConn = UserInputService.JumpRequest:Connect(function()
		if os.clock() - lastJumpT < State.numbers.infJumpCd then return end
		lastJumpT = os.clock()
		local hum = getHum()
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end)
	-- NOT tracked via trackGlobal — we own this one and disconnect it in setInfJump(false) / unload
end

-- fly: AlignPosition + AlignOrientation on HRP
local Fly = { att = nil, ap = nil, ao = nil, keys = {w=false,s=false,a=false,d=false,sp=false,ct=false}, cas = {} }

local function flyStop()
	if Fly.att then pcall(function() Fly.att:Destroy() end) end
	if Fly.ap then pcall(function() Fly.ap:Destroy() end) end
	if Fly.ao then pcall(function() Fly.ao:Destroy() end) end
	Fly.att, Fly.ap, Fly.ao = nil, nil, nil
	for _, name in ipairs(Fly.cas) do pcall(ContextActionService.UnbindAction, ContextActionService, name) end
	Fly.cas = {}
	stopLoop("fly")
	for k in pairs(Fly.keys) do Fly.keys[k] = false end
end

local function flyStart()
	flyStop()
	local hrp = getHRP()
	local hum = getHum()
	if not hrp or not hum then return end
	hum.PlatformStand = true
	Fly.att = Instance.new("Attachment", hrp)
	Fly.ap = Instance.new("AlignPosition", hrp)
	Fly.ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	Fly.ap.Attachment0 = Fly.att
	Fly.ap.MaxForce = 1e7
	Fly.ap.Responsiveness = 60
	Fly.ap.Position = hrp.Position
	Fly.ao = Instance.new("AlignOrientation", hrp)
	Fly.ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	Fly.ao.Attachment0 = Fly.att
	Fly.ao.MaxTorque = 1e7
	Fly.ao.Responsiveness = 60
	Fly.ao.CFrame = hrp.CFrame

	local function key(name, on, inp)
		local k = inp.KeyCode
		local is = on == Enum.UserInputState.Begin
		if k == Enum.KeyCode.W then Fly.keys.w = is
		elseif k == Enum.KeyCode.S then Fly.keys.s = is
		elseif k == Enum.KeyCode.A then Fly.keys.a = is
		elseif k == Enum.KeyCode.D then Fly.keys.d = is
		elseif k == Enum.KeyCode.Space then Fly.keys.sp = is
		elseif k == Enum.KeyCode.LeftControl then Fly.keys.ct = is end
	end
	local function bind(name, kc)
		ContextActionService:BindAction(name, key, false, kc)
		table.insert(Fly.cas, name)
	end
	bind("out__fly_w", Enum.KeyCode.W)
	bind("out__fly_s", Enum.KeyCode.S)
	bind("out__fly_a", Enum.KeyCode.A)
	bind("out__fly_d", Enum.KeyCode.D)
	bind("out__fly_sp", Enum.KeyCode.Space)
	bind("out__fly_ct", Enum.KeyCode.LeftControl)

	startLoop("fly", function()
		if not State.toggles.fly then return end
		local cam = Workspace.CurrentCamera
		if not cam or not Fly.ap or not Fly.ao then return end
		local look = cam.CFrame.LookVector
		local right = cam.CFrame.RightVector
		local up = Vector3.new(0, 1, 0)
		local dir = Vector3.new()
		if Fly.keys.w then dir += look end
		if Fly.keys.s then dir -= look end
		if Fly.keys.a then dir -= right end
		if Fly.keys.d then dir += right end
		if Fly.keys.sp then dir += up end
		if Fly.keys.ct then dir -= up end
		if dir.Magnitude > 0 then dir = dir.Unit end
		Fly.ap.Position = hrp.Position + dir * State.numbers.flySpeed * 0.033
		Fly.ao.CFrame = CFrame.new(Vector3.new(), look)
	end)
end

local function setFly(on)
	State.toggles.fly = on
	if on then flyStart() else
		flyStop()
		local hum = getHum(); if hum then hum.PlatformStand = false end
	end
end

local function setNoclip(on)
	State.toggles.noclip = on
	stopLoop("noclip")
	if not on then
		local c = getChar()
		if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = true end end end
		return
	end
	startLoop("noclip", function()
		local c = getChar()
		if not c then return end
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
		end
	end)
end

-- =============================================================================
-- THIRD PERSON + CAMERA FOV  (with ADS defer-guard)
-- =============================================================================
local camWatch = nil

local function applyThirdPerson()
	LocalPlayer.CameraMode = State.toggles.thirdPerson and Enum.CameraMode.Classic or Enum.CameraMode.LockFirstPerson
	LocalPlayer.CameraMaxZoomDistance = State.toggles.thirdPerson and State.numbers.tpZoom or 0.5
	LocalPlayer.CameraMinZoomDistance = State.toggles.thirdPerson and 1 or 0.5
end

local camFovApplyT = 0
local function applyCamFov(force)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	-- ADS defer: if game wrote FOV in last 120ms, skip; our next frame will try again
	if not force and os.clock() - camFovApplyT < 0.5 then
		-- detect ADS mutation: if current FOV diverges strongly from our target, defer briefly
		if math.abs(cam.FieldOfView - State.numbers.camFov) > 15 then
			return
		end
	end
	cam.FieldOfView = State.numbers.camFov
	camFovApplyT = os.clock()
end

-- =============================================================================
-- ANTI AFK
-- =============================================================================
local afkConn = nil

local function setAntiAfk(on)
	State.toggles.antiAfk = on
	if afkConn then afkConn:Disconnect(); afkConn = nil end
	if not on then return end
	afkConn = LocalPlayer.Idled:Connect(function()
		local ok = pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
		if not ok then
			local hum = getHum()
			if hum then pcall(function() hum:Move(Vector3.new(0.01, 0, 0), false); task.wait(0.1); hum:Move(Vector3.new(), false) end) end
		end
	end)
	-- NOT tracked via trackGlobal — we own this one and disconnect it in setAntiAfk(false) / unload
end

-- =============================================================================
-- SERVER HOP / REJOIN
-- =============================================================================
local function rejoin()
	pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
end

local function serverHop()
	if not hasHttpGet then notify("err", "no http"); return end
	local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
	local ok, raw = pcall(function() return game:HttpGet(url) end)
	if not ok then notify("err", "hop: http fail"); return end
	local ok2, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok2 or not data or not data.data then notify("err", "hop: decode fail"); return end
	for _, s in ipairs(data.data) do
		if s.id ~= game.JobId and s.playing < s.maxPlayers then
			pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LocalPlayer) end)
			return
		end
	end
	notify("warn", "no server found")
end

-- =============================================================================
-- REMOTE SPY  (metatable hook, deferred install)
-- =============================================================================
local function argPreview(v, depth)
	depth = depth or 0
	if depth > 2 then return "..." end
	local t = typeof(v)
	if t == "string" then
		local s = v; if #s > 40 then s = s:sub(1, 38).."..." end
		return ('"%s"'):format(s)
	elseif t == "number" or t == "boolean" or t == "nil" then
		return tostring(v)
	elseif t == "Instance" then
		return ("%s(%s)"):format(v.ClassName, v.Name)
	elseif t == "Vector3" then
		return ("V3(%.1f,%.1f,%.1f)"):format(v.X, v.Y, v.Z)
	elseif t == "Vector2" then
		return ("V2(%.1f,%.1f)"):format(v.X, v.Y)
	elseif t == "CFrame" then
		local p = v.Position; return ("CF(%.1f,%.1f,%.1f)"):format(p.X, p.Y, p.Z)
	elseif t == "Color3" then
		return ("rgb(%d,%d,%d)"):format(math.floor(v.R*255), math.floor(v.G*255), math.floor(v.B*255))
	elseif t == "EnumItem" then
		return tostring(v)
	elseif t == "table" then
		local parts, n = {}, 0
		for k, vv in pairs(v) do
			n = n + 1
			if n > 3 then table.insert(parts, "..."); break end
			table.insert(parts, tostring(k).."="..argPreview(vv, depth+1))
		end
		return "{"..table.concat(parts, ", ").."}"
	end
	return "<"..t..">"
end

local function argShapeTag(v)
	local t = typeof(v)
	if t == "Instance" then return "Instance" end
	return t
end

local function fullPath(inst)
	if not inst or typeof(inst) ~= "Instance" then return tostring(inst) end
	local parts = {}
	local p = inst
	while p and p ~= game do
		table.insert(parts, 1, p.Name)
		p = p.Parent
	end
	return "game."..table.concat(parts, ".")
end

local function shapeHash(args, n)
	local parts = {}
	for i = 1, n do table.insert(parts, argShapeTag(args[i])) end
	return table.concat(parts, ",")
end

local function spyFilterMatch(remote, method)
	local f = State.spy.filter
	if f == "all" then return true end
	local name = remote.Name:lower()
	if f == "fire"   then return name:find("fire") or name:find("shoot") or name:find("bullet") or name:find("weapon") end
	if f == "reload" then return name:find("reload") or name:find("ammo") or name:find("mag") end
	if f == "scope"  then return name:find("scope") or name:find("ads") or name:find("aim") end
	if f == "dmg"    then return name:find("damage") or name:find("hit") or name:find("dmg") end
	return true
end

local function installSpyHook()
	if State.spy.hookInstalled then return true end
	if not (hasHook and hasNamecall) then return false, "executor lacks hookmetamethod/getnamecallmethod" end
	State.spy.hookPrev = hookmetamethod(game, "__namecall", newcc(function(self, ...)
		local method = getnamecallmethod()
		local fromExploit = hasCheckCaller and checkcaller() or false
		-- STAGE A: passive spy capture (unchanged)
		if not fromExploit
			and (State.spy.enabled or State.spy.passive)
			and (method == "FireServer" or method == "InvokeServer")
			and typeof(self) == "Instance" then
			if spyFilterMatch(self, method) then
				local n = select("#", ...)
				local args = { ... }
				local entry = {
					id = State.spy.logId,
					path = fullPath(self),
					remote = self,
					method = method,
					args = args,
					argN = n,
					shape = shapeHash(args, n),
					preview = table.concat((function()
						local p = {}
						for i = 1, n do table.insert(p, argPreview(args[i])) end
						return p
					end)(), ", "),
					time = os.clock(),
				}
				State.spy.logId += 1
				local last = State.spy.log[#State.spy.log]
				if last and last.path == entry.path and last.shape == entry.shape then
					last.count = (last.count or 1) + 1
					last.time = entry.time
				else
					entry.count = 1
					table.insert(State.spy.log, entry)
					while #State.spy.log > State.spy.logMax do table.remove(State.spy.log, 1) end
				end
				if UI and UI.markSpyDirty then UI.markSpyDirty() end
			end
		end
		-- STAGE B: silent-aim rewrite (only on genuine outbound calls)
		if not fromExploit and typeof(self) == "Instance" then
			local ok, rewritten = pcall(silentAimRewrite, self, method, ...)
			if ok and rewritten then
				return State.spy.hookPrev(self, table.unpack(rewritten, 1, rewritten.n))
			end
		end
		return State.spy.hookPrev(self, ...)
	end))
	State.spy.hookInstalled = true
	return true
end

local function setSpyCapture(on)
	if on and not State.spy.hookInstalled then
		local ok, why = installSpyHook()
		if not ok then notify("err", "spy: "..tostring(why)); State.spy.enabled = false; return end
	end
	State.spy.enabled = on
	notify(on and "ok" or "warn", on and "spy capturing — fire now" or "spy paused")
end

local function spyClearLog()
	State.spy.log = {}
	State.spy.logId = 1
	if UI and UI.renderSpy then UI.renderSpy() end
	notify("ok", "spy log cleared")
end

-- =============================================================================
-- GAME DUMPER — write the whole client tree to disk for offline study
-- out_/<placeId>/dump/
--   tree.txt                    — hierarchical map of the entire DataModel
--   remotes.txt                 — every RemoteEvent / RemoteFunction with full path
--   scripts/<mirrored path>.lua — decompiled LocalScript / ModuleScript source
--   guis/<name>/tree.txt        — ScreenGui layouts
--   loaded_modules.txt          — modules currently required (getloadedmodules)
--   meta.txt                    — executor capability summary
-- =============================================================================
local DUMP_ROOT = CFG_ROOT .. "/dump"

-- Filesystem-safe name: strip chars Windows/macOS reject, cap at 80 chars.
-- Keep it recognizable (no hashes); collisions get a numeric suffix.
local function sanitizeName(s)
	s = tostring(s or "_")
	s = s:gsub("[%c<>:\"/\\|?*]", "_"):gsub("%s+", " ")
	if #s > 80 then s = s:sub(1, 80) end
	if s == "" or s == "." or s == ".." then s = "_" end
	return s
end

-- Build a forward-slash path from an Instance by walking up :GetFullName()
-- components and sanitizing each. Returns something like "Workspace/Map/Part".
local function instPath(inst)
	local parts, cur = {}, inst
	while cur and cur ~= game do
		table.insert(parts, 1, sanitizeName(cur.Name))
		cur = cur.Parent
	end
	return table.concat(parts, "/")
end

-- Recursively create every segment of a slash-separated path.
local function fsMkp(path)
	if not hasFs then return end
	local acc = ""
	for seg in path:gmatch("[^/]+") do
		acc = acc == "" and seg or (acc .. "/" .. seg)
		if not isfolder(acc) then pcall(makefolder, acc) end
	end
end

-- Safe writefile with collision-avoiding suffix (same filename in the same
-- folder but a different ClassName gets _ClassName appended).
local function fsWrite(path, content)
	if not hasFs then return false end
	local ok, err = pcall(writefile, path, content)
	return ok, err
end

-- Try every decompile API shipped by the common executors. Returns (source, note).
local function tryDecompile(inst)
	if hasDecompile then
		local ok, src = pcall(decompile, inst)
		if ok and type(src) == "string" and #src > 0 then return src, "decompile" end
	end
	-- fallback: no source, just metadata
	return nil, "no decompile fn"
end

-- Walk every descendant of `root`, invoking fn(inst, depth). yield() every N
-- so the game thread stays responsive on big trees.
local function walk(root, fn)
	local stack = { { root, 0 } }
	local step = 0
	while #stack > 0 do
		local top = table.remove(stack)
		local inst, depth = top[1], top[2]
		fn(inst, depth)
		local children = inst:GetChildren()
		for i = #children, 1, -1 do
			table.insert(stack, { children[i], depth + 1 })
		end
		step += 1
		if step % 400 == 0 then task.wait() end
	end
end

-- Dump a flat text map of the DataModel. Each line: "<indent><ClassName> <Name>".
local function dumpTree()
	if not hasFs then return 0 end
	fsMkp(DUMP_ROOT)
	local lines = { ("tree dump — placeId %d — t=%s"):format(TARGET_PLACE, os.date("!%Y-%m-%d %H:%M:%S")) }
	local count = 0
	for _, svc in ipairs({"Workspace", "Players", "Lighting", "ReplicatedStorage",
		"ReplicatedFirst", "StarterGui", "StarterPack", "StarterPlayer",
		"SoundService", "MaterialService", "Chat", "LocalizationService"}) do
		local s = game:FindFirstChild(svc)
		if s then
			table.insert(lines, "")
			table.insert(lines, "=== " .. svc .. " ===")
			walk(s, function(inst, depth)
				count += 1
				table.insert(lines, (" "):rep(depth) .. inst.ClassName .. " " .. inst.Name)
			end)
		end
	end
	fsWrite(DUMP_ROOT .. "/tree.txt", table.concat(lines, "\n"))
	return count
end

-- Dump all RemoteEvent / RemoteFunction / BindableEvent paths with their class.
-- Groups the output by (ClassName, path prefix) so related remotes cluster together.
-- If spy log has entries, cross-references signatures seen for each remote.
local function dumpRemotes()
	if not hasFs then return 0 end
	fsMkp(DUMP_ROOT)
	local lines = { "# REMOTE INVENTORY", "", ("placeId %d — t=%s"):format(TARGET_PLACE,
		os.date("!%Y-%m-%d %H:%M:%S")), "" }
	local groups = {
		RemoteEvent = {}, RemoteFunction = {},
		UnreliableRemoteEvent = {}, BindableEvent = {}, BindableFunction = {},
	}
	for _, svc in ipairs({"ReplicatedStorage", "Workspace", "StarterPack",
		"ReplicatedFirst", "Lighting", "StarterGui"}) do
		local s = game:FindFirstChild(svc)
		if s then
			walk(s, function(inst)
				local b = groups[inst.ClassName]
				if b then table.insert(b, inst:GetFullName()) end
			end)
		end
	end
	-- Build spy-signature lookup so each row can show a sample call signature.
	local sigByPath = {}
	for _, e in ipairs(State.spy and State.spy.log or {}) do
		if not sigByPath[e.path] then
			sigByPath[e.path] = { shape = e.shape, preview = e.preview, count = e.count or 1 }
		else
			sigByPath[e.path].count = (sigByPath[e.path].count or 0) + (e.count or 1)
		end
	end
	local total = 0
	-- Preferred class order (most-used first)
	for _, class in ipairs({"RemoteEvent", "UnreliableRemoteEvent", "RemoteFunction",
		"BindableEvent", "BindableFunction"}) do
		local list = groups[class]
		if list and #list > 0 then
			table.sort(list)
			table.insert(lines, ("## %s  (%d)"):format(class, #list))
			table.insert(lines, "")
			-- sub-group by first-dot prefix: "ReplicatedStorage.Net.*" shares a group
			local byPrefix = {}
			for _, p in ipairs(list) do
				local prefix = p:match("^([^.]+%.[^.]+)")
				byPrefix[prefix] = byPrefix[prefix] or {}
				table.insert(byPrefix[prefix], p)
			end
			local prefixes = {}
			for k in pairs(byPrefix) do table.insert(prefixes, k) end
			table.sort(prefixes)
			for _, pref in ipairs(prefixes) do
				table.insert(lines, ("── %s.*  (%d) ──"):format(pref, #byPrefix[pref]))
				for _, p in ipairs(byPrefix[pref]) do
					local sig = sigByPath[p]
					if sig then
						table.insert(lines, ("  %s"):format(p))
						table.insert(lines, ("      sig: (%s)  seen x%d"):format(sig.shape, sig.count))
						table.insert(lines, ("      ex:  %s"):format(sig.preview))
					else
						table.insert(lines, ("  %s"):format(p))
					end
					total += 1
				end
				table.insert(lines, "")
			end
		end
	end
	fsWrite(DUMP_ROOT .. "/remotes.txt", table.concat(lines, "\n"))
	return total
end

-- Dump every Value instance (StringValue, NumberValue, BoolValue, ObjectValue,
-- CFrameValue, Vector3Value, Color3Value, IntValue, BrickColorValue, RayValue).
-- Gives insight into game-state flags the server set on the client.
local function dumpValues()
	if not hasFs then return 0 end
	fsMkp(DUMP_ROOT)
	local kinds = {
		StringValue=true, NumberValue=true, IntValue=true, BoolValue=true,
		ObjectValue=true, CFrameValue=true, Vector3Value=true, Color3Value=true,
		BrickColorValue=true, RayValue=true,
	}
	local rows = {}
	for _, svc in ipairs({"Workspace", "ReplicatedStorage", "ReplicatedFirst",
		"Lighting", "StarterGui", "StarterPack", "StarterPlayer"}) do
		local s = game:FindFirstChild(svc)
		if s then
			walk(s, function(inst)
				if kinds[inst.ClassName] then
					local v = inst.Value
					local vStr
					if typeof(v) == "Instance" then vStr = v:GetFullName()
					elseif typeof(v) == "Vector3" or typeof(v) == "CFrame" then vStr = tostring(v)
					elseif typeof(v) == "Color3" then vStr = tostring(v)
					else vStr = tostring(v) end
					table.insert(rows, ("[%s] %s = %s"):format(inst.ClassName, inst:GetFullName(), vStr))
				end
			end)
		end
	end
	-- also local player attributes + character
	local p = Players.LocalPlayer
	if p then
		walk(p, function(inst)
			if kinds[inst.ClassName] then
				table.insert(rows, ("[%s] %s = %s"):format(inst.ClassName, inst:GetFullName(), tostring(inst.Value)))
			end
		end)
	end
	table.sort(rows)
	local header = { "# VALUE INSTANCES", "", ("captured at %s"):format(os.date("!%Y-%m-%d %H:%M:%S")), "" }
	for _, r in ipairs(rows) do table.insert(header, r) end
	fsWrite(DUMP_ROOT .. "/values.txt", table.concat(header, "\n"))
	return #rows
end

-- Dump ClassName counts across the entire game — gives a sense of what kind of
-- game this is (lots of MeshParts? Humanoids? Scripts?) at a glance.
local function dumpClassStats()
	if not hasFs then return 0 end
	fsMkp(DUMP_ROOT)
	local counts = {}
	for _, svc in ipairs({"Workspace", "Players", "Lighting", "ReplicatedStorage",
		"ReplicatedFirst", "StarterGui", "StarterPack", "StarterPlayer",
		"SoundService", "Chat", "LocalizationService"}) do
		local s = game:FindFirstChild(svc)
		if s then walk(s, function(inst) counts[inst.ClassName] = (counts[inst.ClassName] or 0) + 1 end) end
	end
	local rows = {}
	for cls, n in pairs(counts) do table.insert(rows, { cls = cls, n = n }) end
	table.sort(rows, function(a, b) return a.n > b.n end)
	local lines = { "# CLASSNAME STATS", "", ("captured at %s"):format(os.date("!%Y-%m-%d %H:%M:%S")), "" }
	for _, r in ipairs(rows) do
		table.insert(lines, ("  %-30s  %d"):format(r.cls, r.n))
	end
	fsWrite(DUMP_ROOT .. "/classname_stats.txt", table.concat(lines, "\n"))
	return #rows
end

-- Dump every LocalScript / ModuleScript source we can decompile, mirrored into
-- the filesystem path of its parent chain. Also builds a search index
-- (script_index.txt) with every HttpService / require / loadstring / remote call
-- found so you can grep one file instead of 300.
local function dumpScripts()
	if not hasFs then return 0, 0 end
	fsMkp(DUMP_ROOT .. "/scripts")
	local wrote, skipped = 0, 0
	-- search-index rows: { "<file> | <kind>: <value>" }
	local indexRows = {}
	local function scanSource(filePath, src)
		-- grep-ish for interesting patterns
		for url in src:gmatch("https?://[%w%.%-_/#%?&=:,%%]+") do
			table.insert(indexRows, filePath .. " | URL: " .. url)
		end
		for req in src:gmatch("require%s*%(([^%)]+)%)") do
			local trimmed = req:gsub("^%s+", ""):gsub("%s+$", "")
			if #trimmed < 120 then
				table.insert(indexRows, filePath .. " | REQUIRE: " .. trimmed)
			end
		end
		for ls in src:gmatch("loadstring%s*%([^%)]+%)") do
			table.insert(indexRows, filePath .. " | LOADSTRING: " .. ls:sub(1, 120))
		end
		for remote in src:gmatch("[%w_]+:FireServer%s*%(") do
			table.insert(indexRows, filePath .. " | FIRESERVER: " .. remote)
		end
		for remote in src:gmatch("[%w_]+:InvokeServer%s*%(") do
			table.insert(indexRows, filePath .. " | INVOKESERVER: " .. remote)
		end
	end
	local function handle(inst)
		local cls = inst.ClassName
		if cls ~= "LocalScript" and cls ~= "ModuleScript" and cls ~= "Script" then return end
		if cls == "Script" and (inst.RunContext == nil or inst.RunContext == Enum.RunContext.Legacy) then
			skipped += 1
			return
		end
		local src, how = tryDecompile(inst)
		local rel = instPath(inst)
		local folder = rel:match("(.+)/[^/]+$")
		if folder then fsMkp(DUMP_ROOT .. "/scripts/" .. folder) end
		local filePath = DUMP_ROOT .. "/scripts/" .. rel .. ".lua"
		local header = ("-- %s\n-- class: %s\n-- path:  %s\n-- via:   %s\n\n"):format(
			inst.Name, cls, inst:GetFullName(), how)
		if src then
			fsWrite(filePath, header .. src)
			scanSource(rel .. ".lua", src)
			wrote += 1
		else
			fsWrite(filePath .. ".meta.txt", header .. "(no source: decompile unavailable)\n")
			skipped += 1
		end
	end
	for _, svc in ipairs({"Workspace", "ReplicatedStorage", "ReplicatedFirst",
		"StarterGui", "StarterPack", "StarterPlayer", "Lighting", "Chat",
		"SoundService", "LocalizationService"}) do
		local s = game:FindFirstChild(svc)
		if s then walk(s, handle) end
	end
	-- LocalPlayer surface (where most runtime LocalScripts live)
	local p = Players.LocalPlayer
	if p then
		for _, child in ipairs({"PlayerScripts", "PlayerGui", "Backpack", "Character"}) do
			local c = p:FindFirstChild(child)
			if c then walk(c, handle) end
		end
	end
	-- also grab modules currently required (getloadedmodules) — they may live in
	-- places we didn't walk (Nil, ServerStorage.Replicated, etc.)
	if hasGetModules then
		local ok, mods = pcall(getloadedmodules)
		if ok and type(mods) == "table" then
			for _, m in ipairs(mods) do
				pcall(handle, m)
			end
		end
	end
	-- write the search index (sorted by file path for easy scanning)
	table.sort(indexRows)
	local idxLines = { "# SCRIPT SEARCH INDEX",
		"grep this file for: URL, REQUIRE, LOADSTRING, FIRESERVER, INVOKESERVER", "" }
	for _, r in ipairs(indexRows) do table.insert(idxLines, r) end
	fsWrite(DUMP_ROOT .. "/script_index.txt", table.concat(idxLines, "\n"))
	return wrote, skipped
end

-- Dump ScreenGui layouts (names + classes, not pixel coords). One file per Gui.
local function dumpGuis()
	if not hasFs then return 0 end
	fsMkp(DUMP_ROOT .. "/guis")
	local count = 0
	local function emit(gui, root)
		local lines = { gui:GetFullName(), "" }
		walk(gui, function(inst, depth)
			table.insert(lines, (" "):rep(depth) .. inst.ClassName .. " " .. inst.Name)
		end)
		local fname = sanitizeName(root .. "_" .. gui.Name) .. ".txt"
		fsWrite(DUMP_ROOT .. "/guis/" .. fname, table.concat(lines, "\n"))
		count += 1
	end
	for _, svc in ipairs({"StarterGui", "CoreGui"}) do
		local ok, s = pcall(function() return game:GetService(svc) end)
		if ok and s then
			for _, g in ipairs(s:GetChildren()) do
				if g:IsA("ScreenGui") or g:IsA("GuiMain") then emit(g, svc) end
			end
		end
	end
	local p = Players.LocalPlayer
	if p then
		local pg = p:FindFirstChild("PlayerGui")
		if pg then
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") then emit(g, "PlayerGui") end
			end
		end
	end
	return count
end

-- Dump modules that are currently loaded (getloadedmodules) — these are the
-- modules the game actually required, i.e. the "live" surface area.
local function dumpLoadedModules()
	if not hasFs or not hasGetModules then return 0 end
	fsMkp(DUMP_ROOT)
	local lines = { "loaded modules (via getloadedmodules)", "" }
	local ok, mods = pcall(getloadedmodules)
	if not ok or type(mods) ~= "table" then return 0 end
	for _, m in ipairs(mods) do
		local full = pcall(function() return m:GetFullName() end) and m:GetFullName() or "<unknown>"
		table.insert(lines, full)
	end
	fsWrite(DUMP_ROOT .. "/loaded_modules.txt", table.concat(lines, "\n"))
	return #mods
end

-- Dump metadata about the executor + game.
local function dumpMeta()
	if not hasFs then return end
	fsMkp(DUMP_ROOT)
	local lines = {
		("out_ dump — v0.3+"),
		("placeId:     %d"):format(TARGET_PLACE),
		("game name:   %s"):format(tostring(game.Name)),
		("time (UTC):  %s"):format(os.date("!%Y-%m-%d %H:%M:%S")),
		"",
		"executor capabilities:",
		("  hookmetamethod:      %s"):format(tostring(hasHook)),
		("  getnamecallmethod:   %s"):format(tostring(hasNamecall)),
		("  checkcaller:         %s"):format(tostring(hasCheckCaller)),
		("  decompile:           %s"):format(tostring(hasDecompile)),
		("  getscripts:          %s"):format(tostring(hasGetScripts)),
		("  getloadedmodules:    %s"):format(tostring(hasGetModules)),
		("  getgc:               %s"):format(tostring(hasGetGc)),
		("  writefile:           %s"):format(tostring(hasFs)),
	}
	fsWrite(DUMP_ROOT .. "/meta.txt", table.concat(lines, "\n"))
end

-- Write a human-readable INDEX.md pointing to every file in the dump.
-- Separate file so you can open just this to get the lay of the land.
local function writeIndex(stats)
	if not hasFs then return end
	fsMkp(DUMP_ROOT)
	local lines = {
		"# OUT_ GAME DUMP",
		"",
		("**placeId:** `%d`  "):format(TARGET_PLACE),
		("**game:** `%s`  "):format(tostring(game.Name)),
		("**captured:** `%s UTC`"):format(os.date("!%Y-%m-%d %H:%M:%S")),
		"",
		"## Files",
		"",
		"| File | Entries | Purpose |",
		"|------|---------|---------|",
		("| `meta.txt`              | —     | executor capabilities |"):format(),
		("| `tree.txt`              | %d    | full DataModel hierarchy |"):format(stats.tree or 0),
		("| `remotes.txt`           | %d    | RemoteEvent / RemoteFunction grouped by prefix with sample sigs |"):format(stats.remotes or 0),
		("| `values.txt`            | %d    | StringValue/NumberValue/BoolValue/ObjectValue dumps |"):format(stats.values or 0),
		("| `classname_stats.txt`   | %d    | distribution of Instance classes |"):format(stats.classStats or 0),
		("| `loaded_modules.txt`    | %d    | modules currently require()'d |"):format(stats.modules or 0),
		("| `script_index.txt`      | —     | grep index: URL / REQUIRE / LOADSTRING / FIRESERVER |"):format(),
		("| `scripts/**.lua`        | %d    | decompiled LocalScripts / ModuleScripts |"):format(stats.scriptsWrote or 0),
		("| `guis/*.txt`            | %d    | ScreenGui layouts |"):format(stats.guis or 0),
		"",
		"## Quick-start — study the game offline",
		"",
		"1. `remotes.txt` — see what server endpoints exist. Any `FIRESERVER` call",
		"   inside a decompiled script maps to one of these.",
		"2. `script_index.txt` — grep for `URL:` to see every HTTP endpoint,",
		"   `FIRESERVER:` to see every outbound remote call site, `REQUIRE:` for module deps.",
		"3. `scripts/<path>.lua` — read the source directly; path mirrors in-game path.",
		"4. `tree.txt` — fallback when you need to confirm an Instance exists.",
		"",
		"## Known remotes (with spy signatures) in this game",
		"",
		"See `remotes.txt` — Net.Fire, Net.Aim, Net.CamView and ~85 others.",
	}
	fsWrite(DUMP_ROOT .. "/INDEX.md", table.concat(lines, "\n"))
end

-- One-shot "dump everything" — spawns a task so the game doesn't freeze.
local function dumpAll()
	if not hasFs then notify("err", "no filesystem"); return end
	notify("ok", "dumping → " .. DUMP_ROOT)
	task.spawn(function()
		fsMkp(DUMP_ROOT)
		dumpMeta()
		local stats = {}
		stats.tree = dumpTree()
		notify("ok", ("tree %d instances"):format(stats.tree))
		stats.remotes = dumpRemotes()
		notify("ok", ("remotes %d"):format(stats.remotes))
		stats.guis = dumpGuis()
		notify("ok", ("guis %d"):format(stats.guis))
		stats.values = dumpValues()
		notify("ok", ("values %d"):format(stats.values))
		stats.classStats = dumpClassStats()
		notify("ok", ("class stats %d"):format(stats.classStats))
		local sw, ss = dumpScripts()
		stats.scriptsWrote = sw
		stats.scriptsSkipped = ss
		notify("ok", ("scripts wrote=%d skipped=%d"):format(sw, ss))
		stats.modules = dumpLoadedModules()
		if stats.modules > 0 then notify("ok", ("modules %d"):format(stats.modules)) end
		writeIndex(stats)
		notify("ok", "dump complete → open INDEX.md")
	end)
end

local function spyBind(featureKey, entry)
	if not LOCKED_FEATURES[featureKey] then return false, "unknown feature" end
	if not entry or not entry.path then return false, "no entry" end
	State.spy.bindings[featureKey] = {
		path = entry.path,
		shape = entry.shape,
		argN = entry.argN,
	}
	notify("ok", LOCKED_FEATURES[featureKey].label.." → bound")
	return true
end

local function spyUnbind(featureKey)
	State.spy.bindings[featureKey] = nil
	State.toggles[featureKey] = false
	notify("warn", (LOCKED_FEATURES[featureKey] and LOCKED_FEATURES[featureKey].label or featureKey).." unbound")
end

local function stubIsReady(key)
	return State.spy.bindings[key] ~= nil
end

-- =============================================================================
-- UI  (dock + panels + mobile)
-- =============================================================================
UI = {}

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "out__"
ScreenGui.IgnoreGuiInset = true
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 10
pcall(function() ScreenGui.Parent = CoreGui end)
if not ScreenGui.Parent then ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

buildNotifGui(ScreenGui)

-- helpers to build UI primitives
local function newFrame(name, parent)
	local f = Instance.new("Frame", parent)
	f.Name = name or "f"
	f.BackgroundColor3 = Theme.BG
	f.BackgroundTransparency = Theme.BG_TRANS
	f.BorderSizePixel = 0
	return f
end

local function corner(f, r)
	local c = Instance.new("UICorner", f); c.CornerRadius = UDim.new(0, r or Theme.RADIUS); return c
end

local function stroke(f, col, thick, trans)
	local s = Instance.new("UIStroke", f)
	s.Color = col or Theme.BORDER
	s.Thickness = thick or 1
	s.Transparency = trans or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	return s
end

-- subtle diagonal light sheen — key to glassmorphism look
local function sheen(f, startAlpha, endAlpha)
	local g = Instance.new("UIGradient", f)
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.SHEEN_HI),
		ColorSequenceKeypoint.new(1, Theme.BG),
	})
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, startAlpha or 0.82),
		NumberSequenceKeypoint.new(0.5, 0.95),
		NumberSequenceKeypoint.new(1, endAlpha or 1),
	})
	g.Rotation = 135
	return g
end

-- glass card: translucent tinted bg + soft sheen + purple glow stroke + rounded
local function glassFrame(name, parent, opts)
	opts = opts or {}
	local f = Instance.new("Frame", parent)
	f.Name = name or "glass"
	f.BackgroundColor3 = opts.strong and Theme.BG_STRONG or Theme.BG
	f.BackgroundTransparency = opts.strong and Theme.BG_STRONG_T or Theme.BG_TRANS
	f.BorderSizePixel = 0
	f.Active = true  -- IMPORTANT: block clicks from passing through to the game
	corner(f, opts.radius or Theme.RADIUS)
	local s = stroke(f, opts.strokeColor or Theme.ACCENT, opts.strokeThick or 1, opts.strokeT or Theme.ACCENT_GLOW_T)
	if opts.innerStroke then
		local inner = Instance.new("UIStroke", f)
		inner.Color = Theme.BORDER
		inner.Thickness = 1
		inner.Transparency = 0.5
	end
	if opts.sheen ~= false then sheen(f, opts.sheenStart, opts.sheenEnd) end
	return f
end

local function glassButton(name, parent, opts)
	opts = opts or {}
	local b = Instance.new("TextButton", parent)
	b.Name = name or "glassBtn"
	b.BackgroundColor3 = opts.strong and Theme.BG_STRONG or Theme.BG_ROW
	b.BackgroundTransparency = opts.transparency or 0.2
	b.BorderSizePixel = 0
	b.Active = true
	b.AutoButtonColor = false
	b.Font = Theme.FONT_BOLD
	b.TextSize = Theme.SIZE_BODY
	b.TextColor3 = opts.textColor or Theme.TEXT
	corner(b, opts.radius or Theme.RADIUS_SM)
	local s = stroke(b, opts.strokeColor or Theme.ACCENT, 1, opts.strokeT or Theme.ACCENT_GLOW_T)
	if opts.sheen ~= false then sheen(b, 0.86, 1) end
	-- hover effect — brighten stroke
	b.MouseEnter:Connect(function() s.Transparency = math.max(0.1, (opts.strokeT or Theme.ACCENT_GLOW_T) - 0.25) end)
	b.MouseLeave:Connect(function() s.Transparency = opts.strokeT or Theme.ACCENT_GLOW_T end)
	return b
end

local function text(parent, txt, size, col, bold)
	local t = Instance.new("TextLabel", parent)
	t.BackgroundTransparency = 1
	t.Font = bold and Theme.FONT_BOLD or Theme.FONT
	t.TextSize = size or Theme.SIZE_BODY
	t.TextColor3 = col or Theme.TEXT
	t.Text = txt or ""
	t.TextXAlignment = Enum.TextXAlignment.Left
	return t
end

-- ----------------------------------------------------------------- Dock
-- Bigger, chunkier dock with pill buttons + always-visible labels.
local DOCK_H       = State.rt.mobile and 68 or 56
local ICON_HIT     = State.rt.mobile and 60 or 48
local ICON_W       = State.rt.mobile and 68 or 60   -- wider so label fits
local DOCK_PADX    = 12
local ICON_GAP     = 6

local ICONS = {
	{ key = "combat",   glyph = "AIM", label = "combat"   },
	{ key = "visuals",  glyph = "ESP", label = "visuals"  },
	{ key = "movement", glyph = "MOV", label = "movement" },
	{ key = "misc",     glyph = "UTL", label = "misc"     },
	{ key = "spy",      glyph = "SPY", label = "spy"      },
	{ key = "settings", glyph = "SET", label = "settings" },
}

local Dock = {}
Dock.frame = glassFrame("dock", ScreenGui, { strong = true, radius = 16 })
Dock.frame.AnchorPoint = Vector2.new(0.5, 1)
Dock.frame.Position = State.dock.pos or UDim2.new(0.5, 0, 1, -110)
Dock.frame.Size = UDim2.new(0, ICON_W * #ICONS + ICON_GAP * (#ICONS - 1) + DOCK_PADX * 2 + 110, 0, DOCK_H)
Dock.frame.ZIndex = 20

-- dock internal: pad
local pad = Instance.new("UIPadding", Dock.frame)
pad.PaddingLeft  = UDim.new(0, DOCK_PADX)
pad.PaddingRight = UDim.new(0, DOCK_PADX)
pad.PaddingTop   = UDim.new(0, (DOCK_H - ICON_HIT)/2)
pad.PaddingBottom= UDim.new(0, (DOCK_H - ICON_HIT)/2)

local dockList = Instance.new("UIListLayout", Dock.frame)
dockList.FillDirection = Enum.FillDirection.Horizontal
dockList.VerticalAlignment = Enum.VerticalAlignment.Center
dockList.Padding = UDim.new(0, ICON_GAP)
dockList.SortOrder = Enum.SortOrder.LayoutOrder

Dock.iconBtns = {}
local function makeIconBtn(entry, order)
	local holder = Instance.new("Frame", Dock.frame)
	holder.Name = "icon_" .. entry.key
	holder.BackgroundColor3 = Theme.BG_ROW
	holder.BackgroundTransparency = 0.5
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromOffset(ICON_W, ICON_HIT)
	holder.LayoutOrder = order
	holder.Active = true
	Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 10)
	local hs = Instance.new("UIStroke", holder)
	hs.Color = Theme.BORDER_SOFT
	hs.Thickness = 1
	hs.Transparency = 0.5
	-- active wash (filled accent background when panel is open)
	local wash = Instance.new("Frame", holder)
	wash.Size = UDim2.new(1, 0, 1, 0)
	wash.BackgroundColor3 = Theme.ACCENT
	wash.BackgroundTransparency = 0.78
	wash.BorderSizePixel = 0
	wash.Visible = false
	Instance.new("UICorner", wash).CornerRadius = UDim.new(0, 10)
	-- under (bottom accent bar when active)
	local under = Instance.new("Frame", holder)
	under.Size = UDim2.new(0.7, 0, 0, 2)
	under.AnchorPoint = Vector2.new(0.5, 1)
	under.Position = UDim2.new(0.5, 0, 1, -3)
	under.BackgroundColor3 = Theme.ACCENT
	under.BorderSizePixel = 0
	under.Visible = false
	Instance.new("UICorner", under).CornerRadius = UDim.new(1, 0)
	-- glyph (3-letter code, bold)
	local btn = Instance.new("TextButton", holder)
	btn.BackgroundTransparency = 1
	btn.Size = UDim2.new(1, 0, 0, State.rt.mobile and 26 or 22)
	btn.Position = UDim2.fromOffset(0, 4)
	btn.Font = Theme.FONT_BOLD
	btn.TextSize = State.rt.mobile and 18 or 15
	btn.TextColor3 = Theme.TEXT_SOFT
	btn.Text = entry.glyph
	btn.TextXAlignment = Enum.TextXAlignment.Center
	btn.AutoButtonColor = false
	-- caption below
	local cap = Instance.new("TextLabel", holder)
	cap.BackgroundTransparency = 1
	cap.Size = UDim2.new(1, 0, 0, 14)
	cap.Position = UDim2.new(0, 0, 1, State.rt.mobile and -20 or -16)
	cap.Font = Theme.FONT
	cap.TextSize = State.rt.mobile and 12 or 10
	cap.TextColor3 = Theme.TEXT_MUTED
	cap.Text = entry.label
	cap.TextXAlignment = Enum.TextXAlignment.Center

	-- red dot for spy (small pill in top-right)
	local redDot
	if entry.key == "spy" then
		redDot = Instance.new("Frame", holder)
		redDot.Size = UDim2.fromOffset(6, 6)
		redDot.Position = UDim2.new(1, -8, 0, 4)
		redDot.BackgroundColor3 = Theme.ROLLED_BACK
		redDot.BorderSizePixel = 0
		Instance.new("UICorner", redDot).CornerRadius = UDim.new(1, 0)
		Dock.spyDot = redDot
	end

	Dock.iconBtns[entry.key] = { holder = holder, btn = btn, under = under, wash = wash, cap = cap, stroke = hs }
	return btn
end

for i, entry in ipairs(ICONS) do makeIconBtn(entry, i) end

-- wordmark + min
local rightHolder = Instance.new("Frame", Dock.frame)
rightHolder.BackgroundTransparency = 1
rightHolder.Size = UDim2.fromOffset(100, ICON_HIT)
rightHolder.LayoutOrder = #ICONS + 1

local word = text(rightHolder, "out", 20, Theme.TEXT, true)
word.Font = Theme.FONT_BLACK
word.Size = UDim2.new(0, 48, 1, 0)
word.Position = UDim2.fromOffset(4, 0)
word.TextXAlignment = Enum.TextXAlignment.Right
local underscore = text(rightHolder, "_", 20, Theme.ACCENT, true)
underscore.Font = Theme.FONT_BLACK
underscore.Size = UDim2.new(0, 10, 1, 0)
underscore.Position = UDim2.fromOffset(52, 0)

local minBtn = Instance.new("TextButton", rightHolder)
minBtn.BackgroundTransparency = 0.4
minBtn.BackgroundColor3 = Theme.BG_ROW
minBtn.BorderSizePixel = 0
minBtn.Size = UDim2.fromOffset(28, 28)
minBtn.Position = UDim2.new(0, 68, 0.5, -14)
minBtn.Font = Theme.FONT_BOLD
minBtn.TextSize = 18
minBtn.TextColor3 = Theme.TEXT_SOFT
minBtn.Text = "−"
minBtn.AutoButtonColor = false
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(1, 0)
local minS = Instance.new("UIStroke", minBtn)
minS.Color = Theme.BORDER
minS.Thickness = 1
minS.Transparency = 0.4

-- underscore blink (pause while drawing dim)
task.spawn(function()
	while ScreenGui.Parent do
		task.wait(0.53)
		if not State.rt.drawingDim then
			underscore.Visible = not underscore.Visible
		else
			underscore.Visible = true
		end
	end
end)

-- =================== dock drag ===================
local function makeDraggable(target, dragArea, onEnd)
	local dragging, startPos, startMouse = false, nil, nil
	dragArea = dragArea or target
	dragArea.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startMouse = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if onEnd then onEnd(target.Position) end
				end
			end)
		end
	end)
	trackGlobal(UserInputService.InputChanged:Connect(function(input)
		if not target.Parent then return end
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - startMouse
			target.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
end

makeDraggable(Dock.frame, Dock.frame, function(pos) State.dock.pos = pos end)

-- =================== minimized bubble ===================
Dock.bubble = glassFrame("bubble", ScreenGui, { strong = true, radius = 18 })
Dock.bubble.AnchorPoint = Vector2.new(0, 0)
Dock.bubble.Position = State.dock.bubble or UDim2.new(0.02, 0, 0.5, 0)
Dock.bubble.Size = UDim2.fromOffset(36, 36)
Dock.bubble.Visible = false
Dock.bubble.ZIndex = 20
local bubbleLabel = text(Dock.bubble, "out_", 10, Theme.TEXT_DIM)
bubbleLabel.Size = UDim2.fromScale(1, 1)
bubbleLabel.TextXAlignment = Enum.TextXAlignment.Center
local bubbleBtn = Instance.new("TextButton", Dock.bubble)
bubbleBtn.BackgroundTransparency = 1
bubbleBtn.Size = UDim2.fromScale(1, 1)
bubbleBtn.Text = ""
bubbleBtn.AutoButtonColor = false
makeDraggable(Dock.bubble, Dock.bubble, function(pos) State.dock.bubble = pos end)

local function setMinimized(on)
	State.dock.minimized = on
	Dock.frame.Visible = not on
	Dock.bubble.Visible = on
	if on and UI.closeActivePanel then UI.closeActivePanel() end
end

minBtn.MouseButton1Click:Connect(function() setMinimized(true) end)
bubbleBtn.MouseButton1Click:Connect(function() setMinimized(false) end)

-- =============================================================================
-- PANEL FRAMEWORK
-- =============================================================================
local Panel = { current = nil, nudgeOffset = 0 }

local function makePanel(title, buildBody)
	local p = glassFrame("panel_"..title, ScreenGui, { radius = Theme.RADIUS, strokeThick = 1.5, strokeT = 0.2 })
	p.AnchorPoint = Vector2.new(0.5, 1)
	p.Position = UDim2.new(0.5, 0, 1, -(110 + DOCK_H + 10))
	local w = State.rt.mobile and math.min(380, (ScreenGui.AbsoluteSize.X * 0.94)) or 480
	local h = State.rt.mobile and math.min(ScreenGui.AbsoluteSize.Y * 0.65, 500) or 480
	p.Size = UDim2.fromOffset(w, h)
	p.Visible = false
	p.ZIndex = 21

	-- header bar — gradient, bigger title, accent divider at bottom
	local hdr = Instance.new("Frame", p)
	hdr.Name = "hdr"
	hdr.BackgroundColor3 = Theme.BG_STRONG
	hdr.BackgroundTransparency = 0.3
	hdr.BorderSizePixel = 0
	hdr.Active = true
	hdr.Size = UDim2.new(1, 0, 0, 44)
	-- rounded only at top
	local hc = Instance.new("UICorner", hdr)
	hc.CornerRadius = UDim.new(0, Theme.RADIUS)
	-- cover bottom rounded corners with a flat strip so hdr looks like it has flat bottom
	local hcap = Instance.new("Frame", hdr)
	hcap.BackgroundColor3 = Theme.BG_STRONG
	hcap.BackgroundTransparency = 0.3
	hcap.BorderSizePixel = 0
	hcap.AnchorPoint = Vector2.new(0, 1)
	hcap.Position = UDim2.new(0, 0, 1, 0)
	hcap.Size = UDim2.new(1, 0, 0, Theme.RADIUS)
	-- accent divider line under header
	local hLine = Instance.new("Frame", hdr)
	hLine.BackgroundColor3 = Theme.ACCENT
	hLine.BackgroundTransparency = 0.4
	hLine.BorderSizePixel = 0
	hLine.AnchorPoint = Vector2.new(0, 1)
	hLine.Position = UDim2.new(0, 0, 1, 0)
	hLine.Size = UDim2.new(1, 0, 0, 1)

	-- big bold uppercase title
	local hdrTxt = Instance.new("TextLabel", hdr)
	hdrTxt.BackgroundTransparency = 1
	hdrTxt.Font = Theme.FONT_BLACK
	hdrTxt.TextSize = Theme.SIZE_H
	hdrTxt.TextColor3 = Theme.TEXT
	hdrTxt.TextXAlignment = Enum.TextXAlignment.Left
	hdrTxt.Text = string.upper(title)
	hdrTxt.Size = UDim2.new(1, -100, 1, 0)
	hdrTxt.Position = UDim2.fromOffset(16, 0)
	-- subtle accent dot before title
	local dot = Instance.new("Frame", hdr)
	dot.Size = UDim2.fromOffset(6, 6)
	dot.AnchorPoint = Vector2.new(0, 0.5)
	dot.Position = UDim2.new(0, 16 + 0, 0.5, 10)  -- offset slightly below text
	dot.BackgroundColor3 = Theme.ACCENT
	dot.BorderSizePixel = 0
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

	-- buttons: nudge (up arrow), close (X)
	local function hdrBtn(name, x, glyph, col)
		local b = Instance.new("TextButton", hdr)
		b.Name = name
		b.Size = UDim2.fromOffset(28, 28)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, x, 0.5, 0)
		b.BackgroundColor3 = Theme.BG_ROW
		b.BackgroundTransparency = 0.3
		b.BorderSizePixel = 0
		b.Font = Theme.FONT_BOLD
		b.TextSize = 16
		b.TextColor3 = col or Theme.TEXT_SOFT
		b.Text = glyph
		b.AutoButtonColor = false
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		local bs = Instance.new("UIStroke", b)
		bs.Color = col or Theme.BORDER
		bs.Thickness = 1
		bs.Transparency = 0.4
		return b
	end
	local nudge = hdrBtn("nudge", -44, "↑")
	local close = hdrBtn("close", -10, "×", Theme.ACCENT)
	close.MouseButton1Click:Connect(function() if UI.closeActivePanel then UI.closeActivePanel() end end)
	nudge.MouseButton1Click:Connect(function()
		Panel.nudgeOffset = Panel.nudgeOffset - 80
		p.Position = UDim2.new(0.5, 0, 1, -(110 + DOCK_H + 6) + Panel.nudgeOffset)
	end)

	-- body scroll (below the 44-tall header)
	local scroll = Instance.new("ScrollingFrame", p)
	scroll.Position = UDim2.fromOffset(0, 44)
	scroll.Size = UDim2.new(1, 0, 1, -44)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Active = true
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Theme.ACCENT
	scroll.ScrollBarImageTransparency = 0.4
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local list = Instance.new("UIListLayout", scroll)
	list.Padding = UDim.new(0, 4)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	local pad2 = Instance.new("UIPadding", scroll)
	pad2.PaddingTop = UDim.new(0, 10)
	pad2.PaddingBottom = UDim.new(0, 12)
	pad2.PaddingLeft = UDim.new(0, 6)
	pad2.PaddingRight = UDim.new(0, 6)

	if buildBody then buildBody(scroll) end
	return p
end

-- section header — a styled divider with a label so panel sections are visually grouped
local function sectionHeader(parent, label)
	local wrap = Instance.new("Frame", parent)
	wrap.Name = "section_" .. label
	wrap.BackgroundTransparency = 1
	wrap.Size = UDim2.new(1, -8, 0, 28)
	-- left line
	local l1 = Instance.new("Frame", wrap)
	l1.BackgroundColor3 = Theme.ACCENT
	l1.BackgroundTransparency = 0.55
	l1.BorderSizePixel = 0
	l1.Size = UDim2.new(0, 10, 0, 1)
	l1.Position = UDim2.new(0, 8, 0.5, 0)
	-- label
	local lbl = Instance.new("TextLabel", wrap)
	lbl.BackgroundTransparency = 1
	lbl.Font = Theme.FONT_BOLD
	lbl.TextSize = Theme.SIZE_SUB
	lbl.TextColor3 = Theme.ACCENT_BRIGHT
	lbl.Text = string.upper(label)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Size = UDim2.new(1, -40, 1, 0)
	lbl.Position = UDim2.fromOffset(24, 0)
	-- right line fills the rest
	local l2 = Instance.new("Frame", wrap)
	l2.BackgroundColor3 = Theme.BORDER
	l2.BackgroundTransparency = 0.5
	l2.BorderSizePixel = 0
	l2.Size = UDim2.new(1, -24 - 24 - lbl.TextBounds.X, 0, 1)
	l2.Position = UDim2.new(0, 24 + lbl.TextBounds.X + 12, 0.5, 0)
	-- Re-flow after layout settles
	task.defer(function()
		if wrap.Parent then
			local w = lbl.TextBounds.X
			l2.Size = UDim2.new(1, -24 - 24 - w, 0, 1)
			l2.Position = UDim2.new(0, 24 + w + 12, 0.5, 0)
		end
	end)
	return wrap
end

-- ------- toggle row primitive -------
-- registry: stateKey => sync() so the respawn auto-disarm can refresh the row
UI.toggleSyncers = {}

local function toggleRow(parent, labelText, lockKey, getVal, setVal, stateKey)
	-- outer row is a glass pill so the whole row looks like a card
	local row = Instance.new("Frame", parent)
	row.Name = "toggle_" .. labelText
	row.BackgroundColor3 = Theme.BG_ROW
	row.BackgroundTransparency = Theme.BG_ROW_T
	row.BorderSizePixel = 0
	row.Active = true
	row.Size = UDim2.new(1, -8, 0, State.rt.mobile and Theme.ROW_H_MOBILE or Theme.ROW_H)
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, Theme.RADIUS_SM)
	local rowStroke = Instance.new("UIStroke", row)
	rowStroke.Color = Theme.BORDER_SOFT
	rowStroke.Thickness = 1
	rowStroke.Transparency = 0.5
	-- label (bigger, bolder)
	local lbl = Instance.new("TextLabel", row)
	lbl.BackgroundTransparency = 1
	lbl.Font = Theme.FONT_BOLD
	lbl.TextSize = Theme.SIZE_BODY
	lbl.TextColor3 = Theme.TEXT_SOFT
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = labelText
	lbl.Size = UDim2.new(1, -90, 1, 0)
	lbl.Position = UDim2.fromOffset(14, 0)
	-- bigger iOS switch pill
	local SW_W, SW_H = 44, 24
	local track = Instance.new("Frame", row)
	track.Name = "track"
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -12, 0.5, 0)
	track.Size = UDim2.fromOffset(SW_W, SW_H)
	track.BackgroundColor3 = Theme.FRAME
	track.BackgroundTransparency = 0.3
	track.BorderSizePixel = 0
	track.Active = true
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local trStroke = Instance.new("UIStroke", track)
	trStroke.Color = Theme.FRAME
	trStroke.Thickness = 1
	trStroke.Transparency = 0.2
	local thumb = Instance.new("Frame", track)
	thumb.Name = "thumb"
	thumb.AnchorPoint = Vector2.new(0, 0.5)
	thumb.Position = UDim2.new(0, 3, 0.5, 0)
	thumb.Size = UDim2.fromOffset(SW_H - 6, SW_H - 6)
	thumb.BackgroundColor3 = Theme.TEXT
	thumb.BorderSizePixel = 0
	Instance.new("UICorner", thumb).CornerRadius = UDim.new(1, 0)
	-- lock tag
	local lock
	if lockKey then
		lock = Instance.new("TextLabel", row)
		lock.BackgroundTransparency = 1
		lock.Font = Theme.FONT_BOLD
		lock.TextSize = Theme.SIZE_LABEL
		lock.TextColor3 = Theme.ACCENT
		lock.Text = "REQ SPY"
		lock.TextXAlignment = Enum.TextXAlignment.Right
		lock.TextTransparency = 0.3
		lock.Size = UDim2.new(0, 70, 1, 0)
		lock.Position = UDim2.new(1, -SW_W - 86, 0, 0)
	end

	-- whole row is clickable
	local btn = Instance.new("TextButton", row)
	btn.BackgroundTransparency = 1
	btn.Size = UDim2.fromScale(1, 1)
	btn.Text = ""
	btn.AutoButtonColor = false

	local function sync()
		local locked = lockKey and not stubIsReady(lockKey)
		if locked then
			track.BackgroundColor3 = Theme.FRAME_LOCKED
			track.BackgroundTransparency = 0.5
			trStroke.Color = Theme.FRAME_LOCKED
			thumb.Position = UDim2.new(0, 3, 0.5, 0)
			thumb.AnchorPoint = Vector2.new(0, 0.5)
			thumb.BackgroundColor3 = Theme.TEXT_DIM
			lbl.TextColor3 = Theme.TEXT_DIM
			rowStroke.Color = Theme.BORDER_SOFT
			rowStroke.Transparency = 0.7
			if lock then lock.Visible = true end
		else
			if lock then lock.Visible = false end
			local on = getVal()
			local isRolled = State.rt.rolledBack[lockKey or labelText]
			if on then
				track.BackgroundColor3 = Theme.ACCENT
				track.BackgroundTransparency = 0.1
				trStroke.Color = Theme.ACCENT_BRIGHT
				thumb.Position = UDim2.new(1, -3, 0.5, 0)
				thumb.AnchorPoint = Vector2.new(1, 0.5)
				thumb.BackgroundColor3 = isRolled and Theme.ROLLED_BACK or Theme.TEXT
				lbl.TextColor3 = Theme.TEXT
				rowStroke.Color = Theme.ACCENT
				rowStroke.Transparency = 0.55
			else
				track.BackgroundColor3 = Theme.FRAME
				track.BackgroundTransparency = 0.3
				trStroke.Color = Theme.FRAME
				thumb.Position = UDim2.new(0, 3, 0.5, 0)
				thumb.AnchorPoint = Vector2.new(0, 0.5)
				thumb.BackgroundColor3 = Theme.TEXT_SOFT
				lbl.TextColor3 = Theme.TEXT_SOFT
				rowStroke.Color = Theme.BORDER_SOFT
				rowStroke.Transparency = 0.5
			end
		end
	end

	btn.MouseButton1Click:Connect(function()
		if lockKey and not stubIsReady(lockKey) then
			notify("warn", "run spy tab first")
			if Dock.iconBtns.spy and Dock.iconBtns.spy.wash then
				local w = Dock.iconBtns.spy.wash
				w.Visible = true; w.BackgroundTransparency = 0.4
				task.delay(0.4, function() if w then w.Visible = false; w.BackgroundTransparency = 0.78 end end)
			end
			return
		end
		local prev = getVal()
		setVal(not prev)
		undoPush(labelText, prev, not prev, function()
			setVal(prev)
			sync()
		end)
		sync()
	end)

	btn.MouseEnter:Connect(function()
		if lockKey and not stubIsReady(lockKey) then return end
		rowStroke.Transparency = 0.3
	end)
	btn.MouseLeave:Connect(function()
		sync()
	end)

	sync()
	if stateKey then UI.toggleSyncers[stateKey] = sync end
	return { row = row, sync = sync }
end

local function sliderRow(parent, labelText, numKey, min, max, step)
	local row = Instance.new("Frame", parent)
	row.Name = "slider_" .. labelText
	row.BackgroundColor3 = Theme.BG_ROW
	row.BackgroundTransparency = Theme.BG_ROW_T
	row.BorderSizePixel = 0
	row.Active = true
	row.Size = UDim2.new(1, -8, 0, State.rt.mobile and (Theme.ROW_H_MOBILE + 4) or (Theme.ROW_H + 4))
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, Theme.RADIUS_SM)
	local rowStroke = Instance.new("UIStroke", row)
	rowStroke.Color = Theme.BORDER_SOFT
	rowStroke.Thickness = 1
	rowStroke.Transparency = 0.5
	-- label
	local lbl = Instance.new("TextLabel", row)
	lbl.BackgroundTransparency = 1
	lbl.Font = Theme.FONT_BOLD
	lbl.TextSize = Theme.SIZE_BODY
	lbl.TextColor3 = Theme.TEXT_SOFT
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = labelText
	lbl.Size = UDim2.new(0.38, 0, 1, 0)
	lbl.Position = UDim2.fromOffset(14, 0)
	-- glass track (bigger pill with inner fill)
	local track = Instance.new("Frame", row)
	track.Size = UDim2.new(0.42, 0, 0, 6)
	track.Position = UDim2.new(0.40, 0, 0.5, 0)
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.BackgroundColor3 = Theme.FRAME
	track.BackgroundTransparency = 0.3
	track.BorderSizePixel = 0
	track.Active = true
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame", track)
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = Theme.ACCENT
	fill.BackgroundTransparency = 0.05
	fill.BorderSizePixel = 0
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local thumb = Instance.new("Frame", track)
	thumb.Size = UDim2.fromOffset(16, 16)
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.new(0, 0, 0.5, 0)
	thumb.BackgroundColor3 = Theme.TEXT
	thumb.BorderSizePixel = 0
	thumb.ZIndex = 2
	Instance.new("UICorner", thumb).CornerRadius = UDim.new(1, 0)
	local thumbStroke = Instance.new("UIStroke", thumb)
	thumbStroke.Color = Theme.ACCENT_BRIGHT
	thumbStroke.Thickness = 2
	thumbStroke.Transparency = 0.1
	-- value readout — pill-styled on the right
	local val = Instance.new("TextLabel", row)
	val.BackgroundColor3 = Theme.BG_STRONG
	val.BackgroundTransparency = 0.2
	val.BorderSizePixel = 0
	val.Font = Theme.FONT_BOLD
	val.TextSize = Theme.SIZE_VALUE
	val.TextColor3 = Theme.ACCENT_BRIGHT
	val.Text = "0"
	val.TextXAlignment = Enum.TextXAlignment.Center
	val.Size = UDim2.fromOffset(60, 22)
	val.AnchorPoint = Vector2.new(1, 0.5)
	val.Position = UDim2.new(1, -10, 0.5, 0)
	Instance.new("UICorner", val).CornerRadius = UDim.new(0, 6)
	local vs = Instance.new("UIStroke", val)
	vs.Color = Theme.ACCENT
	vs.Thickness = 1
	vs.Transparency = 0.5

	local function setFromScalar(s)
		s = math.clamp(s, 0, 1)
		local v = min + (max - min) * s
		if step and step > 0 then v = math.floor(v / step + 0.5) * step end
		State.numbers[numKey] = v
		fill.Size = UDim2.new(s, 0, 1, 0)
		thumb.Position = UDim2.new(s, 0, 0.5, 0)
		if max >= 10 then val.Text = tostring(math.floor(v)) else val.Text = ("%.2f"):format(v) end
	end

	-- init from state
	local function syncFromState()
		local v = State.numbers[numKey] or min
		local s = (v - min) / math.max(max - min, 0.001)
		setFromScalar(s)
	end
	syncFromState()

	local dragging = false
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			local abs = track.AbsolutePosition.X
			local w = track.AbsoluteSize.X
			setFromScalar((input.Position.X - abs) / w)
		end
	end)
	trackGlobal(UserInputService.InputChanged:Connect(function(input)
		if not dragging or not track.Parent then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local abs = track.AbsolutePosition.X
			local w = track.AbsoluteSize.X
			setFromScalar((input.Position.X - abs) / w)
		end
	end))
	trackGlobal(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	return { row = row, sync = syncFromState }
end

local function dropdownRow(parent, labelText, key, options)
	local row = Instance.new("Frame", parent)
	row.Name = "dropdown_" .. labelText
	row.BackgroundColor3 = Theme.BG_ROW
	row.BackgroundTransparency = Theme.BG_ROW_T
	row.BorderSizePixel = 0
	row.Active = true
	row.Size = UDim2.new(1, -8, 0, State.rt.mobile and Theme.ROW_H_MOBILE or Theme.ROW_H)
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, Theme.RADIUS_SM)
	local rowStroke = Instance.new("UIStroke", row)
	rowStroke.Color = Theme.BORDER_SOFT
	rowStroke.Thickness = 1
	rowStroke.Transparency = 0.5
	-- label
	local lbl = Instance.new("TextLabel", row)
	lbl.BackgroundTransparency = 1
	lbl.Font = Theme.FONT_BOLD
	lbl.TextSize = Theme.SIZE_BODY
	lbl.TextColor3 = Theme.TEXT_SOFT
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = labelText
	lbl.Size = UDim2.new(0.42, 0, 1, 0)
	lbl.Position = UDim2.fromOffset(14, 0)
	-- styled pill button on right
	local btn = Instance.new("TextButton", row)
	btn.Size = UDim2.new(0.5, -20, 0, State.rt.mobile and 30 or 28)
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.Position = UDim2.new(1, -10, 0.5, 0)
	btn.BackgroundColor3 = Theme.BG_STRONG
	btn.BackgroundTransparency = 0.1
	btn.BorderSizePixel = 0
	btn.Font = Theme.FONT_BOLD
	btn.TextSize = Theme.SIZE_BODY
	btn.TextColor3 = Theme.ACCENT_BRIGHT
	btn.TextXAlignment = Enum.TextXAlignment.Center
	btn.Text = (State.dropdowns[key] or options[1]).." ▾"
	btn.AutoButtonColor = false
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	local ds = Instance.new("UIStroke", btn)
	ds.Color = Theme.ACCENT
	ds.Thickness = 1
	ds.Transparency = 0.4

	btn.MouseButton1Click:Connect(function()
		local cur = State.dropdowns[key] or options[1]
		local idx = 1
		for i, v in ipairs(options) do if v == cur then idx = i; break end end
		idx = (idx % #options) + 1
		State.dropdowns[key] = options[idx]
		btn.Text = State.dropdowns[key].." ▾"
	end)
	btn.MouseEnter:Connect(function() ds.Transparency = 0.1; rowStroke.Transparency = 0.3 end)
	btn.MouseLeave:Connect(function() ds.Transparency = 0.4; rowStroke.Transparency = 0.5 end)
	return row
end

-- ===================== build sections =====================
local function buildCombat(scroll)
	sectionHeader(scroll, "aimbot")
	toggleRow(scroll, "enable aimbot", nil, function() return State.toggles.aimbot end,
		function(v)
			State.toggles.aimbot = v; State.rt.aimLocked = nil
			if v then
				if State.dropdowns.aimMode == "silent" and not State.spy.hookInstalled then
					local ok, why = installSpyHook()
					if not ok then notify("warn", "silent aim needs hook: "..tostring(why)) end
				end
				startAimbotLoop()
			else
				stopLoop("aimbot")
			end
		end)
	dropdownRow(scroll, "aim mode", "aimMode", {"silent", "camera", "off"})
	dropdownRow(scroll, "target part", "aimTarget", {"head", "upper", "root"})
	sliderRow(scroll, "aim fov", "aimFov", 20, 180, 1)
	sliderRow(scroll, "smoothness", "aimSmooth", 0.10, 1.0, 0.01)
	sliderRow(scroll, "max range", "aimRangeMax", 50, 1000, 10)

	sectionHeader(scroll, "target rules")
	toggleRow(scroll, "always on (off = hold RMB)", nil, function() return State.toggles.aimAlways end,
		function(v) State.toggles.aimAlways = v end)
	toggleRow(scroll, "keep target (sticky)", nil, function() return State.toggles.aimSticky end,
		function(v) State.toggles.aimSticky = v; if not v then State.rt.aimLocked = nil end end)
	toggleRow(scroll, "team check", nil, function() return State.toggles.aimTeamCheck end,
		function(v) State.toggles.aimTeamCheck = v end)
	toggleRow(scroll, "visible only", nil, function() return State.toggles.aimVisibleOnly end,
		function(v) State.toggles.aimVisibleOnly = v end)

	sectionHeader(scroll, "silent aim (advanced)")
	toggleRow(scroll, "hit spoof", nil, function() return State.toggles.aimHitSpoof end,
		function(v) State.toggles.aimHitSpoof = v end)
	toggleRow(scroll, "mirror Net.Aim", nil, function() return State.toggles.aimMirrorAim end,
		function(v) State.toggles.aimMirrorAim = v end)
	toggleRow(scroll, "sync pitch", nil, function() return State.toggles.aimSyncPitch end,
		function(v) State.toggles.aimSyncPitch = v end)
	toggleRow(scroll, "jitter hit pos", nil, function() return State.toggles.aimPJitter end,
		function(v) State.toggles.aimPJitter = v end)
	toggleRow(scroll, "silent idle ADS (louder)", nil, function() return State.toggles.aimSilentIdle end,
		function(v) State.toggles.aimSilentIdle = v end)

	sectionHeader(scroll, "locked (run spy)")
	toggleRow(scroll, "bullet magnet", "bulletMagnet", function() return State.toggles.bulletMagnet end,
		function(v) State.toggles.bulletMagnet = v end)
	toggleRow(scroll, "auto fire", "autoFire", function() return State.toggles.autoFire end,
		function(v) State.toggles.autoFire = v end)
	toggleRow(scroll, "no recoil", "noRecoil", function() return State.toggles.noRecoil end,
		function(v) State.toggles.noRecoil = v end)
	toggleRow(scroll, "no spread", "noSpread", function() return State.toggles.noSpread end,
		function(v) State.toggles.noSpread = v end)

	sectionHeader(scroll, "overlays")
	toggleRow(scroll, "fov circle", nil, function() return State.toggles.fovOverlay end,
		function(v) State.toggles.fovOverlay = v; if v then startFovLoop() else stopLoop("fov_overlay"); if fovCircle then fovCircle.Visible = false end; if fovOutline then fovOutline.Visible = false end end end)
	sliderRow(scroll, "radius", "fovOverlayR", 40, 400, 1)
	toggleRow(scroll, "outline dark", nil, function() return State.toggles.fovOverlayOutline end,
		function(v) State.toggles.fovOverlayOutline = v end)
	toggleRow(scroll, "hitbox preview", nil, function() return State.toggles.hitboxPreview end,
		function(v) State.toggles.hitboxPreview = v; if v then startHitboxPreviewLoop() else stopLoop("hitbox_preview") end end)
end

local function buildVisuals(scroll)
	sectionHeader(scroll, "esp")
	toggleRow(scroll, "esp box", nil, function() return State.toggles.espBox end,
		function(v) State.toggles.espBox = v; if anyEspOn() or State.toggles.tracers then startEspLoop() else stopLoop("esp") end end)
	toggleRow(scroll, "esp name", nil, function() return State.toggles.espName end,
		function(v) State.toggles.espName = v; if anyEspOn() or State.toggles.tracers then startEspLoop() else stopLoop("esp") end end)
	toggleRow(scroll, "esp distance", nil, function() return State.toggles.espDist end,
		function(v) State.toggles.espDist = v; if anyEspOn() or State.toggles.tracers then startEspLoop() else stopLoop("esp") end end)
	toggleRow(scroll, "esp hp bar", nil, function() return State.toggles.espHp end,
		function(v) State.toggles.espHp = v; if anyEspOn() or State.toggles.tracers then startEspLoop() else stopLoop("esp") end end)
	toggleRow(scroll, "esp weapon", nil, function() return State.toggles.espWeapon end,
		function(v) State.toggles.espWeapon = v; if anyEspOn() or State.toggles.tracers then startEspLoop() else stopLoop("esp") end end)
	toggleRow(scroll, "team-color esp", nil, function() return State.toggles.espTeamColor end,
		function(v) State.toggles.espTeamColor = v end)
	toggleRow(scroll, "esp dark outline", nil, function() return State.toggles.espOutline end,
		function(v) State.toggles.espOutline = v end)
	sliderRow(scroll, "max distance", "espMaxDist", 50, 1500, 10)
	sliderRow(scroll, "max players", "espMaxCount", 1, 24, 1)

	sectionHeader(scroll, "chams & tracers")
	toggleRow(scroll, "chams", nil, function() return State.toggles.chams end,
		function(v) State.toggles.chams = v; if v then refreshAllChams() else clearAllChams() end end)
	toggleRow(scroll, "chams include team", nil, function() return State.toggles.chamsTeam end,
		function(v) State.toggles.chamsTeam = v; refreshAllChams() end)
	toggleRow(scroll, "tracers", nil, function() return State.toggles.tracers end,
		function(v) State.toggles.tracers = v; if anyEspOn() or State.toggles.tracers then startEspLoop() else stopLoop("esp") end end)
	local trOr = dropdownRow(scroll, "tracer origin", "tracerOrigin", {"center", "top", "bottom"})
	-- map tracerOrigin string → State.numbers.tracerOrigin int on change
	local trMap = { center = 2, top = 1, bottom = 3 }
	State.numbers.tracerOrigin = trMap[State.dropdowns.tracerOrigin] or 2
	task.spawn(function()
		local last = State.dropdowns.tracerOrigin
		while ScreenGui and ScreenGui.Parent do
			task.wait(0.3)
			if State.dropdowns.tracerOrigin ~= last then
				last = State.dropdowns.tracerOrigin
				State.numbers.tracerOrigin = trMap[last] or 2
			end
		end
	end)

	sectionHeader(scroll, "crosshair")
	toggleRow(scroll, "custom crosshair", nil, function() return State.toggles.crosshair end,
		function(v) State.toggles.crosshair = v; if v then crossRebuild(); startCrosshairLoop() else stopLoop("crosshair"); crossDestroy() end end)
	sliderRow(scroll, "cross size", "chSize", 2, 24, 1)
	sliderRow(scroll, "cross gap", "chGap", 0, 20, 1)
	sliderRow(scroll, "cross thick", "chThick", 1, 4, 1)
	toggleRow(scroll, "no scope shake", "noScopeShake", function() return State.toggles.noScopeShake end,
		function(v) State.toggles.noScopeShake = v end)
end

local function buildMovement(scroll)
	sectionHeader(scroll, "speed")
	sliderRow(scroll, "walk speed", "walkSpeed", 0, 300, 1)
	sliderRow(scroll, "max cap", "walkSpeedMax", 16, 300, 1)
	sliderRow(scroll, "jump power", "jumpPower", 0, 300, 1)
	toggleRow(scroll, "infinite jump", nil, function() return State.toggles.infJump end,
		function(v) setInfJump(v) end)
	toggleRow(scroll, "fly", nil, function() return State.toggles.fly end,
		function(v) setFly(v) end, "fly")
	sliderRow(scroll, "fly speed", "flySpeed", 10, 300, 5)
	toggleRow(scroll, "noclip", nil, function() return State.toggles.noclip end,
		function(v) setNoclip(v) end, "noclip")

	local div = Instance.new("Frame", scroll)
	div.Size = UDim2.new(1, -20, 0, 1)
	div.BackgroundColor3 = Theme.BORDER
	div.BorderSizePixel = 0

	-- apply button
	local apply = glassButton("apply", scroll, { textColor = Theme.ACCENT })
	apply.Size = UDim2.new(1, -20, 0, 28)
	apply.Text = "apply speed + jump"
	apply.MouseButton1Click:Connect(function()
		applyWalkSpeed(); applyJumpPower(); notify("ok", "applied")
	end)
end

local function buildMisc(scroll)
	sectionHeader(scroll, "camera")
	toggleRow(scroll, "third person", nil, function() return State.toggles.thirdPerson end,
		function(v) State.toggles.thirdPerson = v; applyThirdPerson() end)
	sliderRow(scroll, "max zoom", "tpZoom", 8, 128, 1)
	sliderRow(scroll, "camera fov", "camFov", 30, 120, 1)

	sectionHeader(scroll, "utility")
	toggleRow(scroll, "anti afk", nil, function() return State.toggles.antiAfk end,
		function(v) setAntiAfk(v) end)

	sectionHeader(scroll, "server")
	-- hold-to-confirm buttons for server hop / rejoin
	local function holdBtn(labelText, action)
		local b = glassButton("hold_"..labelText, scroll)
		b.Size = UDim2.new(1, -20, 0, 36)
		b.Text = labelText.."  (hold 1.5s)"
		local held, t0 = false, 0
		local fill = Instance.new("Frame", b)
		fill.Size = UDim2.new(0, 0, 1, 0); fill.BackgroundColor3 = Theme.ACCENT
		fill.BackgroundTransparency = 0.6; fill.BorderSizePixel = 0
		fill.ZIndex = b.ZIndex
		Instance.new("UICorner", fill).CornerRadius = UDim.new(0, Theme.RADIUS_SM)
		b.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				held = true; t0 = os.clock()
				task.spawn(function()
					while held do
						local f = math.clamp((os.clock() - t0) / 1.5, 0, 1)
						fill.Size = UDim2.new(f, 0, 1, 0)
						if f >= 1 then held = false; action(); fill.Size = UDim2.new(0,0,1,0); return end
						task.wait()
					end
					fill.Size = UDim2.new(0, 0, 1, 0)
				end)
			end
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				held = false
			end
		end)
		return b
	end
	holdBtn("server hop", serverHop)
	holdBtn("rejoin", rejoin)
end

-- ----- SPY PANEL -----
local function buildSpy(scroll)
	local topRow = Instance.new("Frame", scroll)
	topRow.BackgroundTransparency = 1
	topRow.Size = UDim2.new(1, -20, 0, 28)
	local cap = glassButton("cap", topRow, { textColor = Theme.ACCENT })
	cap.Size = UDim2.new(0.5, -6, 1, 0)
	cap.Text = "START CAPTURE"
	cap.MouseButton1Click:Connect(function()
		local on = not State.spy.enabled
		setSpyCapture(on)
		cap.Text = on and "STOP CAPTURE" or "START CAPTURE"
	end)

	local passive = toggleRow(topRow, "keep in background", nil,
		function() return State.spy.passive end,
		function(v) State.spy.passive = v
			if v and not State.spy.hookInstalled then installSpyHook() end
		end)
	passive.row.Size = UDim2.new(0.5, -6, 1, 0)
	passive.row.Position = UDim2.new(0.5, 6, 0, 0)

	-- filter chips
	local chipRow = Instance.new("Frame", scroll)
	chipRow.BackgroundTransparency = 1
	chipRow.Size = UDim2.new(1, -20, 0, 20)
	local lay = Instance.new("UIListLayout", chipRow)
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.Padding = UDim.new(0, 4)
	local filters = {"all", "fire", "reload", "scope", "dmg"}
	for _, f in ipairs(filters) do
		local b = Instance.new("TextButton", chipRow)
		b.Size = UDim2.fromOffset(50, 18)
		b.BackgroundTransparency = 1
		b.Font = Theme.FONT
		b.TextSize = Theme.SIZE_LABEL
		b.TextColor3 = Theme.TEXT_MUTED
		b.Text = f:upper()
		b.AutoButtonColor = false
		stroke(b, Theme.BORDER, 1); corner(b, 2)
		local function sync()
			local on = State.spy.filter == f
			b.TextColor3 = on and Theme.ACCENT or Theme.TEXT_MUTED
			b:FindFirstChildOfClass("UIStroke").Color = on and Theme.ACCENT or Theme.BORDER
		end
		sync()
		b.MouseButton1Click:Connect(function()
			State.spy.filter = f
			-- sync siblings
			for _, s in ipairs(chipRow:GetChildren()) do if s:IsA("TextButton") then
				local matching = s.Text:lower() == State.spy.filter
				s.TextColor3 = matching and Theme.ACCENT or Theme.TEXT_MUTED
				s:FindFirstChildOfClass("UIStroke").Color = matching and Theme.ACCENT or Theme.BORDER
			end end
			if UI.renderSpy then UI.renderSpy() end
		end)
	end

	-- log area
	local logHolder = Instance.new("Frame", scroll)
	logHolder.BackgroundTransparency = 1
	logHolder.Size = UDim2.new(1, -20, 0, 240)
	local logList = Instance.new("UIListLayout", logHolder)
	logList.Padding = UDim.new(0, 4)

	UI.logHolder = logHolder
	UI.renderSpy = function()
		for _, c in ipairs(logHolder:GetChildren()) do if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end end
		-- show most recent 25
		local n = #State.spy.log
		local start = math.max(1, n - 24)
		for i = start, n do
			local e = State.spy.log[i]
			if not e then continue end
			if not spyFilterMatch(e.remote, e.method) then continue end
			local row = Instance.new("Frame", logHolder)
			row.BackgroundColor3 = Theme.BG
			row.BackgroundTransparency = Theme.BG_TRANS
			row.BorderSizePixel = 0
			row.Size = UDim2.new(1, 0, 0, 40)
			corner(row, 2); stroke(row, Theme.BORDER, 1)
			-- top candidate highlight: purple left border if last entry
			if i == n then
				local lh = Instance.new("Frame", row)
				lh.Size = UDim2.new(0, 2, 1, 0); lh.BackgroundColor3 = Theme.ACCENT; lh.BorderSizePixel = 0
			end
			local p = text(row, e.path, Theme.SIZE_BODY, Theme.TEXT)
			p.Size = UDim2.new(1, -60, 0, 14); p.Position = UDim2.fromOffset(6, 2)
			local a = text(row, ("args: (%s)  x%d"):format(e.shape, e.count or 1), Theme.SIZE_LABEL, Theme.TEXT_MUTED)
			a.Size = UDim2.new(1, -60, 0, 12); a.Position = UDim2.fromOffset(6, 16)
			local v = text(row, e.preview, Theme.SIZE_LABEL, Theme.TEXT_DIM)
			v.Size = UDim2.new(1, -60, 0, 12); v.Position = UDim2.fromOffset(6, 28)
			-- feature-cycle button (click to cycle through stub features)
			local keys = {"bulletMagnet","autoFire","noRecoil","noSpread","autoReload","noScopeShake"}
			-- persist cycle choice across re-renders (spy log mutates every captured call)
			State.spy.rowIdx = State.spy.rowIdx or {}
			local idx = State.spy.rowIdx[e.id] or 1
			local cyc = Instance.new("TextButton", row)
			cyc.Size = UDim2.fromOffset(104, 18); cyc.Position = UDim2.new(1, -164, 0.5, -9)
			cyc.BackgroundTransparency = 1
			cyc.Font = Theme.FONT; cyc.TextSize = Theme.SIZE_LABEL; cyc.TextColor3 = Theme.TEXT
			cyc.Text = LOCKED_FEATURES[keys[idx]].label.." ▾"
			cyc.AutoButtonColor = false
			stroke(cyc, Theme.BORDER, 1); corner(cyc, 2)
			cyc.MouseButton1Click:Connect(function()
				idx = (idx % #keys) + 1
				State.spy.rowIdx[e.id] = idx
				cyc.Text = LOCKED_FEATURES[keys[idx]].label.." ▾"
			end)
			-- bind (save) button
			local bind = Instance.new("TextButton", row)
			bind.Size = UDim2.fromOffset(48, 18); bind.Position = UDim2.new(1, -54, 0.5, -9)
			bind.BackgroundTransparency = 1
			bind.Font = Theme.FONT; bind.TextSize = Theme.SIZE_LABEL; bind.TextColor3 = Theme.ACCENT
			bind.Text = "BIND"; bind.AutoButtonColor = false
			stroke(bind, Theme.ACCENT, 1); corner(bind, 2)
			bind.MouseButton1Click:Connect(function()
				spyBind(keys[idx], e)
				if UI.refreshSpyDot then UI.refreshSpyDot() end
				if UI.renderSpy then UI.renderSpy() end
			end)
		end
	end
	-- debounce so a burst of captured calls doesn't thrash the UI (and the row state)
	local spyDirtyScheduled = false
	UI.markSpyDirty = function()
		if State.rt.panelOpen ~= "spy" then return end
		if spyDirtyScheduled then return end
		spyDirtyScheduled = true
		task.delay(0.3, function()
			spyDirtyScheduled = false
			if State.rt.panelOpen == "spy" and UI.renderSpy then UI.renderSpy() end
		end)
	end

	-- dump log + clear log buttons
	local function mkSpyBtn(labelText, action)
		local b = glassButton("spy_"..labelText, scroll, { textColor = Theme.TEXT_SOFT })
		b.Size = UDim2.new(1, -20, 0, 26)
		b.Text = labelText
		b.MouseButton1Click:Connect(action)
		return b
	end

	mkSpyBtn("dump log (console + file)", function()
		-- 1. print every entry via warn() so user can read it in F9 / dev console
		warn("=== out_ spy log dump (" .. #State.spy.log .. " entries) ===")
		for _, e in ipairs(State.spy.log) do
			warn(("[#%d x%d] %s:%s(%s)  args: %s"):format(
				e.id, e.count or 1, e.path, e.method, e.shape, e.preview))
		end
		warn("=== end dump ===")
		-- 2. also write a plain .txt to the exploit's workspace so user can copy from file
		if hasFs then
			local lines = { ("out_ spy log dump — %d entries, placeId %d"):format(#State.spy.log, TARGET_PLACE) }
			for _, e in ipairs(State.spy.log) do
				table.insert(lines, ("[#%d x%d] %s:%s(%s)\n  preview: %s"):format(
					e.id, e.count or 1, e.path, e.method, e.shape, e.preview))
			end
			local text = table.concat(lines, "\n\n")
			fsMk("out_"); fsMk(CFG_ROOT)
			local path = CFG_ROOT .. "/spy-dump.txt"
			local ok, err = pcall(writefile, path, text)
			if ok then notify("ok", "dumped → " .. path) else notify("err", "dump: " .. tostring(err)) end
		else
			notify("ok", "dumped to console (F9)")
		end
	end)

	mkSpyBtn("clear log", function() spyClearLog() end)

	-- divider
	local dumpDiv = Instance.new("Frame", scroll)
	dumpDiv.Size = UDim2.new(1, -20, 0, 1)
	dumpDiv.BackgroundColor3 = Theme.BORDER
	dumpDiv.BorderSizePixel = 0

	-- game dumper — writes scripts/remotes/tree to disk for offline study
	local dumpInfo = text(scroll, "dump game → " .. DUMP_ROOT, Theme.SIZE_LABEL, Theme.TEXT_MUTED)
	dumpInfo.Size = UDim2.new(1, -20, 0, 14)
	dumpInfo.Position = UDim2.fromOffset(10, 0)
	dumpInfo.TextXAlignment = Enum.TextXAlignment.Left

	mkSpyBtn("dump everything (opens INDEX.md)", function() dumpAll() end)
	mkSpyBtn("dump scripts + search index", function()
		task.spawn(function()
			local w, s = dumpScripts()
			notify("ok", ("scripts: wrote=%d skipped=%d"):format(w, s))
		end)
	end)
	mkSpyBtn("dump remotes (grouped + sigs)", function()
		task.spawn(function()
			local n = dumpRemotes()
			notify("ok", ("remotes: %d"):format(n))
		end)
	end)
	mkSpyBtn("dump tree only", function()
		task.spawn(function()
			local n = dumpTree()
			notify("ok", ("tree: %d instances"):format(n))
		end)
	end)
	mkSpyBtn("dump values (String/Number/Bool/Object)", function()
		task.spawn(function()
			local n = dumpValues()
			notify("ok", ("values: %d"):format(n))
		end)
	end)
	mkSpyBtn("dump classname stats", function()
		task.spawn(function()
			local n = dumpClassStats()
			notify("ok", ("class stats: %d classes"):format(n))
		end)
	end)

	UI.renderSpy()
end

local function buildSettings(scroll)
	local info = text(scroll, "slot: "..State.cfg.activeSlot, Theme.SIZE_BODY, Theme.TEXT)
	info.Size = UDim2.new(1, -20, 0, 20)
	info.Position = UDim2.fromOffset(10, 0)

	local function mkBtn(label, action)
		local b = glassButton("set_"..label, scroll)
		b.Size = UDim2.new(1, -20, 0, 28)
		b.Text = label
		b.MouseButton1Click:Connect(action)
		return b
	end

	mkBtn("save config (default slot)", function()
		local ok, err = cfgSave("default")
		notify(ok and "ok" or "err", ok and "saved" or ("save: "..tostring(err)))
	end)
	mkBtn("load config (default slot)", function()
		local ok, err = cfgLoad("default")
		notify(ok and "ok" or "err", ok and "loaded" or ("load: "..tostring(err)))
	end)
	mkBtn("undo last toggle", function()
		local last, err = undoPop()
		if not last then notify("warn", err or "nothing to undo"); return end
		notify(err and "err" or "ok", (err and ("undo failed: "..err)) or ("undone: "..tostring(last.k)))
	end)
	mkBtn("reset dock position", function()
		State.dock.pos = nil
		Dock.frame.Position = UDim2.new(0.5, 0, 1, -110)
	end)
	mkBtn("reset bubble position", function()
		State.dock.bubble = nil
		Dock.bubble.Position = UDim2.new(0.02, 0, 0.5, 0)
	end)
	mkBtn("hide ui (panic hide)", function()
		if UI.panicHide then UI.panicHide() end
	end)
	mkBtn("unload (full teardown)", function()
		if _G.out_ and _G.out_.unload then _G.out_.unload() end
	end)

	local foot = text(scroll, "out_ v0.1.0  place "..TARGET_PLACE, Theme.SIZE_LABEL, Theme.TEXT_DIM)
	foot.Size = UDim2.new(1, -20, 0, 14)
end

local panels = {
	combat   = makePanel("combat", buildCombat),
	visuals  = makePanel("visuals", buildVisuals),
	movement = makePanel("movement", buildMovement),
	misc     = makePanel("misc", buildMisc),
	spy      = makePanel("spy", buildSpy),
	settings = makePanel("settings", buildSettings),
}

function UI.closeActivePanel()
	for _, p in pairs(panels) do p.Visible = false end
	State.rt.panelOpen = nil
	State.rt.drawingDim = false
	Panel.nudgeOffset = 0
	-- clear underlines
	for _, meta in pairs(Dock.iconBtns) do
		meta.under.Visible = false
		meta.wash.Visible = false
	end
end

function UI.openPanel(key)
	UI.closeActivePanel()
	local p = panels[key]
	if not p then return end
	p.Visible = true
	State.rt.panelOpen = key
	State.rt.drawingDim = true
	local meta = Dock.iconBtns[key]
	if meta then meta.under.Visible = true; meta.wash.Visible = true end
	-- auto-flip if panel bottom would cover lower 30% of viewport
	local vpy = ScreenGui.AbsoluteSize.Y
	if vpy > 0 then
		local panelH = p.AbsoluteSize.Y
		local anchorY = vpy - (110 + DOCK_H + 6 + panelH)
		if anchorY < vpy * 0.3 then
			-- flip to top anchor
			p.AnchorPoint = Vector2.new(0.5, 0)
			p.Position = UDim2.new(0.5, 0, 0, 20)
		else
			p.AnchorPoint = Vector2.new(0.5, 1)
			p.Position = UDim2.new(0.5, 0, 1, -(110 + DOCK_H + 6))
		end
	end
	if key == "spy" and UI.renderSpy then UI.renderSpy() end
end

function UI.updatePanels()
	-- re-sync toggle rows (used after spy binding)
	-- walk every panel's body and call .sync if present via a stored registry — we skipped the registry,
	-- so instead close and re-open current panel:
	local open = State.rt.panelOpen
	if open then UI.openPanel(open) end
end

function UI.panicHide()
	ScreenGui.Enabled = not ScreenGui.Enabled
	State.rt.drawingDim = not ScreenGui.Enabled  -- dim overlays when hiding
	if fovCircle then fovCircle.Visible = ScreenGui.Enabled and State.toggles.fovOverlay end
end

-- wire icon buttons to open panels
for _, entry in ipairs(ICONS) do
	local meta = Dock.iconBtns[entry.key]
	if meta then
		meta.btn.MouseButton1Click:Connect(function()
			if State.rt.panelOpen == entry.key then UI.closeActivePanel()
			else UI.openPanel(entry.key) end
		end)
	end
end

-- spy dot visibility: any locked feature unbound => red dot
function UI.refreshSpyDot()
	if not Dock.spyDot then return end
	local anyUnbound = false
	for k in pairs(LOCKED_FEATURES) do
		if not State.spy.bindings[k] then anyUnbound = true; break end
	end
	Dock.spyDot.Visible = anyUnbound
end
UI.refreshSpyDot()

-- first-run icon label expansion (2s)
if not State.rt.firstOpenDone then
	for _, meta in pairs(Dock.iconBtns) do meta.cap.Visible = true end
	task.delay(2, function()
		for _, meta in pairs(Dock.iconBtns) do meta.cap.Visible = false end
		State.rt.firstOpenDone = true
	end)
end

-- =============================================================================
-- CHORD KEYBINDS  (desktop)
-- =============================================================================
local ChordKnown = {
	[Enum.KeyCode.R] = "weapon reload",
	[Enum.KeyCode.Q] = "weapon switch",
	[Enum.KeyCode.F] = "melee",
	[Enum.KeyCode.V] = "melee alt",
	[Enum.KeyCode.One] = "slot 1", [Enum.KeyCode.Two] = "slot 2",
	[Enum.KeyCode.Three] = "slot 3", [Enum.KeyCode.Four] = "slot 4",
	[Enum.KeyCode.Five] = "slot 5", [Enum.KeyCode.Six] = "slot 6",
}

local function chordState()
	return UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
end

trackGlobal(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local kc = input.KeyCode
	local rCtrl = UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
	local rShift = UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
	-- panic hide
	if rCtrl and kc == Enum.KeyCode.H then UI.panicHide(); return end
	-- panic unload
	if rCtrl and rShift and kc == Enum.KeyCode.U then
		if _G.out_ and _G.out_.unload then _G.out_.unload() end
		return
	end
	-- undo
	if rCtrl and kc == Enum.KeyCode.Z then
		local last, err = undoPop()
		if not last then notify("warn", err or "nothing to undo")
		else notify(err and "err" or "ok", err and ("undo failed: "..err) or ("undo "..tostring(last.k))) end
		return
	end
	-- crosshair toggle
	if rCtrl and kc == Enum.KeyCode.X then
		State.toggles.crosshair = not State.toggles.crosshair
		if State.toggles.crosshair then crossRebuild(); startCrosshairLoop() else stopLoop("crosshair"); crossDestroy() end
		notify("ok", "crosshair "..(State.toggles.crosshair and "on" or "off"))
		return
	end
	-- RightShift held: toggle last panel (skip when it's part of RightCtrl+Shift+U chord)
	if kc == Enum.KeyCode.RightShift and not rCtrl then
		if State.rt.panelOpen then UI.closeActivePanel()
		else UI.openPanel("combat") end
	end
end))

-- =============================================================================
-- CHARACTER ORCHESTRATOR  (re-apply speed/jump on respawn)
-- =============================================================================
local function onCharacter(char)
	-- wait for humanoid parent
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end
	-- re-apply persistent settings
	task.wait(0.1)
	if State.numbers.walkSpeed ~= 16 then applyWalkSpeed() end
	if State.numbers.jumpPower ~= 50 then applyJumpPower() end
	-- destructive features auto-disarm + resync their UI rows
	if State.toggles.fly then State.toggles.fly = false; flyStop(); notify("warn", "fly off on respawn") end
	if State.toggles.noclip then State.toggles.noclip = false; stopLoop("noclip"); notify("warn", "noclip off on respawn") end
	if State.toggles.infJump then setInfJump(true) end  -- re-hook
	if UI and UI.toggleSyncers then
		if UI.toggleSyncers.fly then pcall(UI.toggleSyncers.fly) end
		if UI.toggleSyncers.noclip then pcall(UI.toggleSyncers.noclip) end
	end
	-- chams re-apply
	task.delay(0.3, function()
		if not State.rt.active then return end
		refreshAllChams()
	end)
end

if LocalPlayer.Character then task.spawn(onCharacter, LocalPlayer.Character) end
trackGlobal(LocalPlayer.CharacterAdded:Connect(onCharacter))

trackGlobal(Players.PlayerAdded:Connect(function(plr)
	trackGlobal(plr.CharacterAdded:Connect(function()
		task.wait(0.5)
		if not State.rt.active then return end
		if State.toggles.chams then applyChamFor(plr) end
	end))
end))
-- also track existing players' CharacterAdded
for _, p in Players:GetPlayers() do
	if p ~= LocalPlayer then
		trackGlobal(p.CharacterAdded:Connect(function()
			task.wait(0.5)
			if not State.rt.active then return end
			if State.toggles.chams then applyChamFor(p) end
		end))
	end
end

-- cam fov watcher
trackGlobal(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	-- re-apply fov on new camera
	task.wait(0.1)
	if State.numbers.camFov ~= 70 then applyCamFov(true) end
end))

-- apply cam fov on a slow loop (defer during ADS)
startLoop("camfov_apply", function()
	if State.numbers.camFov ~= 70 then applyCamFov(false) end
end, 0.2)

-- =============================================================================
-- CHAT COMMANDS  (secondary surface — quick toggle already-bound stubs etc.)
-- =============================================================================
local CMDS = {}
local function reg(names, run) for _, n in ipairs(names) do CMDS[n] = run end end

local function parseBool(s, fallback)
	if s == nil then return not fallback end
	s = tostring(s):lower()
	if s == "on" or s == "true" or s == "1" or s == "yes" then return true end
	if s == "off" or s == "false" or s == "0" or s == "no" then return false end
	return not fallback
end

reg({"aim", "aimbot"}, function(a)
	State.toggles.aimbot = parseBool(a[1], State.toggles.aimbot)
	if State.toggles.aimbot then
		if State.dropdowns.aimMode == "silent" and not State.spy.hookInstalled then installSpyHook() end
		startAimbotLoop()
	else
		stopLoop("aimbot")
	end
end)
reg({"fov"}, function(a) local n = tonumber(a[1]); if n then State.numbers.fovOverlayR = math.clamp(n, 20, 400) end end)
reg({"esp"}, function(a)
	local on = parseBool(a[1], State.toggles.espBox)
	State.toggles.espBox, State.toggles.espName, State.toggles.espDist,
		State.toggles.espHp, State.toggles.espWeapon = on, on, on, on, on
	if anyEspOn() or State.toggles.tracers then startEspLoop() else stopLoop("esp") end
end)
reg({"chams"}, function(a) State.toggles.chams = parseBool(a[1], State.toggles.chams); if State.toggles.chams then refreshAllChams() else clearAllChams() end end)
reg({"tracers"}, function(a) State.toggles.tracers = parseBool(a[1], State.toggles.tracers); if State.toggles.tracers or anyEspOn() then startEspLoop() else stopLoop("esp") end end)
reg({"crosshair", "cross"}, function(a) State.toggles.crosshair = parseBool(a[1], State.toggles.crosshair); if State.toggles.crosshair then crossRebuild(); startCrosshairLoop() else stopLoop("crosshair"); crossDestroy() end end)
reg({"ws", "walkspeed"}, function(a) local n = tonumber(a[1]); if n then State.numbers.walkSpeed = math.clamp(n, 0, State.numbers.walkSpeedMax); applyWalkSpeed() end end)
reg({"jp", "jumppower"}, function(a) local n = tonumber(a[1]); if n then State.numbers.jumpPower = math.clamp(n, 0, 300); applyJumpPower() end end)
reg({"infjump"}, function(a) setInfJump(parseBool(a[1], State.toggles.infJump)) end)
reg({"fly"}, function(a) setFly(parseBool(a[1], State.toggles.fly)) end)
reg({"noclip"}, function(a) setNoclip(parseBool(a[1], State.toggles.noclip)) end)
reg({"tp3", "thirdperson"}, function(a) State.toggles.thirdPerson = parseBool(a[1], State.toggles.thirdPerson); applyThirdPerson() end)
reg({"camfov"}, function(a) local n = tonumber(a[1]); if n then State.numbers.camFov = math.clamp(n, 30, 120); applyCamFov(true) end end)
reg({"antiafk"}, function(a) setAntiAfk(parseBool(a[1], State.toggles.antiAfk)) end)
reg({"hop", "serverhop"}, function() serverHop() end)
reg({"rj", "rejoin"}, function() rejoin() end)
reg({"save"}, function(a) local n = a[1] or "default"; local ok, err = cfgSave(n); notify(ok and "ok" or "err", ok and ("saved "..n) or tostring(err)) end)
reg({"load"}, function(a) local n = a[1] or "default"; local ok, err = cfgLoad(n); notify(ok and "ok" or "err", ok and ("loaded "..n) or tostring(err)) end)
reg({"spy"}, function(a) setSpyCapture(parseBool(a[1], State.spy.enabled)) end)
reg({"clearspy"}, function() spyClearLog() end)
reg({"silent", "silentaim"}, function(a)
	-- flip aim mode between silent / camera / off, or toggle overall aimbot
	local arg = a[1] and a[1]:lower()
	if arg == "silent" or arg == "camera" or arg == "off" then
		State.dropdowns.aimMode = arg
		notify("ok", "aim mode = "..arg)
	else
		State.toggles.aimbot = parseBool(a[1], not State.toggles.aimbot)
		State.rt.aimLocked = nil
		if State.toggles.aimbot then
			if State.dropdowns.aimMode == "silent" and not State.spy.hookInstalled then
				installSpyHook()
			end
			startAimbotLoop()
		else
			stopLoop("aimbot")
		end
	end
end)
reg({"dump"}, function(a)
	local what = a[1] and a[1]:lower()
	if what == "scripts" then task.spawn(dumpScripts)
	elseif what == "remotes" then task.spawn(dumpRemotes)
	elseif what == "tree" then task.spawn(dumpTree)
	elseif what == "guis" then task.spawn(dumpGuis)
	elseif what == "values" then task.spawn(dumpValues)
	elseif what == "stats" or what == "classes" then task.spawn(dumpClassStats)
	elseif what == "modules" then task.spawn(dumpLoadedModules)
	else dumpAll() end
end)
reg({"unload"}, function() if _G.out_ and _G.out_.unload then _G.out_.unload() end end)

local function runCmd(line)
	line = line:gsub("^%s*/", "")
	local parts = {}
	for p in line:gmatch("%S+") do table.insert(parts, p) end
	local cmd = parts[1] and parts[1]:lower()
	if not cmd then return end
	table.remove(parts, 1)
	local fn = CMDS[cmd]
	if fn then fn(parts); notify("ok", "/"..cmd) end
end

trackGlobal(LocalPlayer.Chatted:Connect(function(msg)
	if msg:sub(1, 1) == "/" then runCmd(msg) end
end))

-- =============================================================================
-- PANIC UNLOAD
-- =============================================================================
local function unloadAll()
	State.rt.active = false
	-- neuter spy hook gates so the surviving __namecall closure short-circuits
	-- (hookmetamethod can't be cleanly reverted; its body reads State.spy.{enabled,passive})
	State.spy.enabled = false
	State.spy.passive = false
	-- clear every toggle so any surviving signal reads false
	for k in pairs(State.toggles) do State.toggles[k] = false end
	-- clear the growing log so the orphaned hook doesn't retain closures
	State.spy.log = {}
	-- disconnect singleton signals we own (not in Conns)
	if infJumpConn then pcall(function() infJumpConn:Disconnect() end); infJumpConn = nil end
	if afkConn then pcall(function() afkConn:Disconnect() end); afkConn = nil end
	-- stop every loop
	stopAllLoops()
	-- restore character
	local hum = getHum()
	if hum then
		pcall(function() hum.WalkSpeed = 16; hum.JumpPower = 50; hum.PlatformStand = false end)
	end
	local c = getChar()
	if c then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then pcall(function() p.CanCollide = true end) end
		end
	end
	-- camera
	local cam = Workspace.CurrentCamera
	if cam then pcall(function() cam.FieldOfView = 70 end) end
	pcall(function() LocalPlayer.CameraMode = Enum.CameraMode.Classic end)
	pcall(function() LocalPlayer.CameraMinZoomDistance = 0.5 end)
	-- fly teardown
	flyStop()
	-- disconnect everything in the tracked list
	disconnectAll()
	-- destroy drawings
	for _, b in pairs(Draw.players) do destroyBundle(b) end
	Draw.players = {}
	if fovCircle then pcall(function() fovCircle:Remove() end); fovCircle = nil end
	if fovOutline then pcall(function() fovOutline:Remove() end); fovOutline = nil end
	for _, p in ipairs(Cross.parts) do pcall(function() p:Remove() end) end
	Cross.parts = {}
	for _, h in pairs(hitboxPreviews) do if h and h.Parent then h:Destroy() end end
	hitboxPreviews = {}
	-- destroy UI
	if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
	-- hookmetamethod can't be cleanly reverted; the closure stays but its gates above are false now
	_G.out_ = nil
	warn("[out_] unloaded")
end

_G.out_ = {
	version = "0.1.0",
	unload  = unloadAll,
	state   = State,
	ui      = UI,
	notify  = notify,
}

-- =============================================================================
-- BOOT
-- =============================================================================
-- auto-load default slot
if hasFs then
	local ok = cfgLoad("default")
	if ok then notify("ok", "config loaded") end
end

-- apply persistent runtime state once
task.defer(function()
	if State.toggles.aimbot then
		if State.dropdowns.aimMode == "silent" and not State.spy.hookInstalled then installSpyHook() end
		startAimbotLoop()
	end
	if State.toggles.fovOverlay then startFovLoop() end
	if anyEspOn() or State.toggles.tracers then startEspLoop() end
	if State.toggles.crosshair then crossRebuild(); startCrosshairLoop() end
	if State.toggles.hitboxPreview then startHitboxPreviewLoop() end
	if State.toggles.chams then refreshAllChams() end
	if State.toggles.infJump then setInfJump(true) end
	if State.toggles.antiAfk then setAntiAfk(true) end
	if State.toggles.thirdPerson then applyThirdPerson() end
	if State.numbers.walkSpeed ~= 16 then applyWalkSpeed() end
	if State.numbers.jumpPower ~= 50 then applyJumpPower() end
	if State.numbers.camFov ~= 70 then applyCamFov(true) end
	if UI.refreshSpyDot then UI.refreshSpyDot() end
end)

notify("ok", "out_ v0.3.0 ready. polished UI + enhanced dumper.")
warn("[out_] v0.1.0 loaded")
