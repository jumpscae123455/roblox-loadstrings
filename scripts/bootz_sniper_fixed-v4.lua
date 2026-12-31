--[[
	BOOTZ SNIPER  ★ PREMIUM  |  SAB RNG (119794319382738)
	Client-side executor script (Mobile Fixed). Running it again closes the old window automatically.
]]

local CONFIG = {
	DELAY = 0.08,      -- seconds from announcement to SUBMIT
	DEDUPE = 2,        -- same announcement repeated within this many seconds = ignored
	WORD_TIMEOUT = 45, -- words sent one by one: how long to wait for the next one
	RESEND = 10,       -- never auto-send the same code again within this many seconds
	NO_SPACES = false, -- set true if the game requires codes without spaces (e.g. BEARBEARBRO)

	-- BLACKLIST: these phrases never reach the textbox
	STRIP = { "THE LAST CODE IS", "THE LAST CODE", "USE CODE", "CODE IS" }, -- only what comes AFTER them is used
	IGNORE = { -- the whole message is ignored
		"BOMBARDINO PLANET 2 BLOP", "BOMBARDIRO PLANET 2 EXPLOSION",
		"INVALID", "REDEEMED", "ALREADY", "EXPIRED", "NOT FOUND", "NOT EXIST", "DOESN'T EXIST", "PLEASE WAIT", "SUCCESS",
		"ROLLED ", "SELL SECRET", "GONE FOREVER", "ARE YOU SURE", "YOU WILL GET", "INVENTORY", "EQUIPPED", "ANIMALS",
	},
}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local env = typeof(getgenv) == "function" and getgenv() or _G
if env.BootzCleanup then pcall(env.BootzCleanup) end

-- Default mode changed to SIGNAL so it never freezes on mobile executors
local State = { listen = false, auto = false, math = false, test = false, words = 3, mode = "SIGNAL" }
local conns, buffer, seen, sent, lastWordAt = {}, {}, {}, {}, 0
local isSubmitting = false

local function bind(signal, fn)
	table.insert(conns, signal:Connect(fn))
end

---------------------------------------------------------------- TEXT / MATH

local function clean(t)
	t = t:gsub("<[^<>]*>", ""):gsub("[\240-\244][\128-\191]*", "") -- rich text + emoji
	t = t:gsub("\226\128[\139-\143]", ""):gsub("\239\187\191", "") -- zero-width / BOM chars
	t = t:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&amp;", "&")
	t = t:gsub("%s+", " ")
	return (t:match("^%s*(.-)%s*$"))
end

-- own calculator: no AI, no loadstring on incoming text
local function calc(expr)
	local s, pos = (expr:gsub("%s+", "")), 1
	local sum, unary

	local function take(c)
		if s:sub(pos, pos) == c then
			pos += 1
			return true
		end
		return false
	end

	local function primary()
		if take("(") then
			local v = sum()
			assert(take(")"))
			return v
		end
		local n = s:match("^%d+%.?%d*", pos) or s:match("^%.%d+", pos)
		assert(n)
		pos += #n
		return tonumber(n)
	end

	function unary()
		if take("-") then return -unary() end
		if take("+") then return unary() end
		local v = primary()
		if take("^") then v = v ^ unary() end
		return v
	end

	local function product()
		local v = unary()
		while true do
			if take("*") then v *= unary()
			elseif take("/") then v /= unary()
			elseif s:sub(pos, pos) == "(" then v *= primary()
			else return v end
		end
	end

	function sum()
		local v = product()
		while true do
			if take("+") then v += product()
			elseif take("-") then v -= product()
			else return v end
		end
	end

	local ok, v = pcall(sum)
	if not ok or pos <= #s or v ~= v or math.abs(v) == math.huge then return nil end
	if v == 0 then return "0" end
	if v == math.floor(v) then return string.format("%.0f", v) end
	return (string.format("%.6f", v):gsub("0+$", ""):gsub("%.$", ""))
end

local function solve(msg)
	local s = msg:lower():gsub("×", "*"):gsub("÷", "/"):gsub("−", "-")
	s = s:gsub("multiplied by", "*"):gsub("divided by", "/"):gsub("times", "*"):gsub("plus", "+"):gsub("minus", "-")
	s = s:gsub("(%d),(%d%d%d)", "%1%2")
	for _ = 1, 2 do
		s = s:gsub("([%d%)]%s*)x(%s*[%d%(%-])", "%1*%2")
	end
	local best
	for run in s:gmatch("[%d%.%s%+%-%*/%^%(%)]+") do
		run = run:match("^[%s%.%+%*/%^%)]*(.-)[%s%.%+%-%*/%^%(]*$")
		if run:find("%d[%s%)]*[%+%-%*/%^][%s%(%-]*[%d%.]") and (not best or #run > #best) then
			best = run
		end
	end
	return best and calc(best)
end

local function getCode(msg)
	local up = msg:upper()
	for _, phrase in CONFIG.STRIP do
		local _, last = up:find(phrase, 1, true)
		if last then
			msg, buffer = msg:sub(last + 1), {}
			break
		end
	end

	local words = {}
	for w in msg:gmatch("%S+") do
		w = w:gsub("^%p+", ""):gsub("%p+$", "")
		if w ~= "" then table.insert(words, w) end
	end

	local n = State.words
	if #words == 0 then return nil end
	if #words > n then
		return nil, string.format("skipped: %d words, WORDS = %d", #words, n)
	end
	if #words == n or os.clock() - lastWordAt > CONFIG.WORD_TIMEOUT then buffer = {} end
	lastWordAt = os.clock()
	for _, w in words do
		-- Keep exact words if message already has full code length; otherwise append
		table.insert(buffer, w)
	end
	if #buffer < n then
		return nil, string.format("collecting %d/%d: %s", #buffer, n, table.concat(buffer, " "))
	end
	local sep = CONFIG.NO_SPACES and "" or " "
	local code = table.concat(buffer, sep, #buffer - n + 1)
	buffer = {}
	return (code:match("^%s*(.-)%s*$"))
end

---------------------------------------------------------------- UI

local C = {
	bg = Color3.fromRGB(11, 13, 20),
	card = Color3.fromRGB(23, 27, 40),
	line = Color3.fromRGB(51, 58, 82),
	text = Color3.fromRGB(242, 244, 250),
	dim = Color3.fromRGB(138, 147, 168),
	gold = Color3.fromRGB(255, 201, 64),
	red = Color3.fromRGB(255, 59, 78),
	green = Color3.fromRGB(53, 229, 138),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end

local function round(o, r)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function outline(o, color, thickness)
	return make("UIStroke", { Color = color, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

local function gradient(o, rotation, a, b, c)
	return make("UIGradient", { Rotation = rotation, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(1, c or a),
	}) }, o)
end

local function box(class, parent, x, y, w, h)
	local o = make(class, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BorderSizePixel = 0, BackgroundColor3 = C.card }, parent)
	round(o, 10)
	outline(o, C.line)
	return o
end

local function button(parent, str, x, y, w, h)
	local b = box("TextButton", parent, x, y, w, h)
	b.Text, b.TextColor3, b.Font, b.TextSize = str, C.text, Enum.Font.GothamBold, 13
	return b
end

local function label(parent, str, x, y, w, h, size, color, font)
	return make("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, Text = str, TextSize = size, TextColor3 = color or C.text,
		Font = font or Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end

local function crosshair(parent)
	local function part(size, color)
		local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = size, BackgroundColor3 = color, BorderSizePixel = 0 }, parent)
		round(f, 100)
		return f
	end
	local ring = part(UDim2.fromOffset(22, 22), C.gold)
	ring.BackgroundTransparency = 1
	outline(ring, C.gold, 2)
	part(UDim2.fromOffset(32, 2), C.gold)
	part(UDim2.fromOffset(2, 32), C.gold)
	part(UDim2.fromOffset(8, 8), C.red).ZIndex = 2
end

local screen = make("ScreenGui", { Name = "BootzSniper", ResetOnSpawn = false, DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
if not pcall(function()
	screen.Parent = typeof(gethui) == "function" and gethui() or game:GetService("CoreGui")
end) then
	screen.Parent = playerGui
end

local W, H = 480, 310
local main = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true }, screen)
round(main, 16)
gradient(main, 90, Color3.fromRGB(32, 30, 48), C.bg, C.bg)
local view = workspace.CurrentCamera.ViewportSize
make("UIScale", { Scale = math.min(1, (view.X - 20) / W, (view.Y - 60) / H) }, main)
local rim = gradient(outline(main, Color3.new(1, 1, 1), 2), 0,
	C.gold, Color3.fromRGB(90, 62, 12), Color3.fromRGB(255, 244, 200))
bind(RunService.RenderStepped, function(dt)
	rim.Rotation = (rim.Rotation + dt * 70) % 360
end)

-- header
local header = make("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Active = true }, main)
local logo = make("Frame", { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1 }, header)
crosshair(logo)
label(header, "BOOTZ SNIPER", 54, 8, 164, 22, 18, C.text, Enum.Font.GothamBlack)
local status = label(header, "ready — turn on LISTEN", 54, 31, 258, 14, 11, C.dim, Enum.Font.Gotham)
local function say(msg)
	status.Text = msg
end

local badge = make("Frame", { Position = UDim2.fromOffset(224, 10), Size = UDim2.fromOffset(88, 19),
	BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, header)
round(badge, 10)
local shine = gradient(badge, 20, C.gold, Color3.fromRGB(255, 250, 228), C.gold)
shine.Offset = Vector2.new(-1, 0)
TweenService:Create(shine, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 1),
	{ Offset = Vector2.new(1, 0) }):Play()
label(badge, "★ PREMIUM", 0, 0, 88, 19, 11, Color3.fromRGB(66, 42, 0), Enum.Font.GothamBlack)
	.TextXAlignment = Enum.TextXAlignment.Center

local minBtn = button(header, "—", W - 72, 12, 28, 28)
local closeBtn = button(header, "✕", W - 38, 12, 28, 28)
closeBtn.TextColor3 = C.red
local modeBtn = button(header, "MODE: " .. State.mode, 318, 12, 84, 28)
modeBtn.TextSize = 11

-- feed: what the owner says
local feedCard = box("Frame", main, 202, 58, 266, 182)
label(feedCard, "Owner says", 10, 4, 240, 18, 12, C.gold)
local scroll = make("ScrollingFrame", { Position = UDim2.fromOffset(8, 24), Size = UDim2.new(1, -16, 1, -30),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y }, feedCard)
local feed = make("TextBox", { Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1, TextEditable = false, ClearTextOnFocus = false, MultiLine = true, TextWrapped = true,
	Font = Enum.Font.Code, TextSize = 12, TextColor3 = C.text, PlaceholderColor3 = C.dim,
	PlaceholderText = "waiting for the owner…", Text = "", TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top }, scroll)

local lines = {}
local function log(tag, msg)
	table.insert(lines, os.date("%H:%M:%S") .. "  " .. tag .. "  " .. msg)
	if #lines > 60 then table.remove(lines, 1) end
	feed.Text = table.concat(lines, "\n")
	task.delay(0.05, function()
		pcall(function()
			scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y))
		end)
	end)
end

-- TEST SENDER row
local testRow = make("Frame", { Position = UDim2.fromOffset(202, 204), Size = UDim2.fromOffset(266, 36),
	BackgroundTransparency = 1, Visible = false }, main)
local input = box("TextBox", testRow, 0, 0, 196, 36)
input.Text, input.PlaceholderText, input.ClearTextOnFocus = "", "type as the owner…", false
input.TextColor3, input.PlaceholderColor3, input.Font, input.TextSize = C.text, C.dim, Enum.Font.Gotham, 13
local send = button(testRow, "SEND", 202, 0, 64, 36)
send.BackgroundColor3, send.TextColor3 = C.gold, C.bg

-- "target lock" code display
local target = make("Frame", { Position = UDim2.fromOffset(202, 246), Size = UDim2.fromOffset(266, 52),
	BackgroundTransparency = 1 }, main)
local reticle = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, target)
local corners = {}
for _, a in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
	for _, size in { UDim2.fromOffset(16, 3), UDim2.fromOffset(3, 16) } do
		table.insert(corners, make("Frame", { AnchorPoint = a, Position = UDim2.fromScale(a.X, a.Y), Size = size,
			BackgroundColor3 = C.gold, BorderSizePixel = 0 }, reticle))
	end
end
local codeBtn = make("TextButton", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -16),
	BackgroundTransparency = 1, Text = "waiting for code", Font = Enum.Font.GothamBlack, TextScaled = true,
	TextColor3 = C.dim }, target)
make("UITextSizeConstraint", { MaxTextSize = 22 }, codeBtn)

local function lock(str, color)
	codeBtn.Text, codeBtn.TextColor3 = str, color
	for _, f in corners do f.BackgroundColor3 = color end
	reticle.Size = UDim2.new(1, 18, 1, 18)
	TweenService:Create(reticle, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromScale(1, 1) }):Play()
end

---------------------------------------------------------------- CODES PANEL

local ui = {}

local function visible(o)
	while o and o:IsA("GuiObject") do
		if not o.Visible then return false end
		o = o.Parent
	end
	while o and not o:IsA("LayerCollector") do o = o.Parent end
	return o ~= nil and o.Enabled
end

local function hasWord(o, word)
	return (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text:lower():find(word, 1, true) ~= nil
end

local function findSubmit(root)
	for _, d in root:GetDescendants() do
		if d:IsA("GuiButton") then
			if d.Name:lower():find("submit") or hasWord(d, "submit") or hasWord(d, "redeem") or hasWord(d, "claim") then return d end
			for _, child in d:GetDescendants() do
				if hasWord(child, "submit") or hasWord(child, "redeem") or hasWord(child, "claim") then return d end
			end
		elseif hasWord(d, "submit") or hasWord(d, "redeem") then
			local b = d.Parent and d.Parent:FindFirstChildWhichIsA("GuiButton")
			if b then return b end
		end
	end
	return nil
end

local function findCodeUI()
	if ui.box and ui.btn and ui.box:IsDescendantOf(playerGui) and ui.btn:IsDescendantOf(playerGui) then
		return ui.box, ui.btn
	end
	local best = -1
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextBox") and not d:IsDescendantOf(screen) then
			local words = (d.PlaceholderText .. " " .. d.Text .. " " .. d.Name):lower()
			if words:find("code") then
				local score = (words:find("code here") and 2 or 0) + (visible(d) and 1 or 0)
				local root = d.Parent
				for _ = 1, 5 do
					if score <= best or not root or root == playerGui then break end
					local btn = findSubmit(root)
					if btn then
						best, ui.box, ui.btn, ui.panel = score, d, btn, root:IsA("GuiObject") and root or nil
						break
					end
					root = root.Parent
				end
			end
		end
	end
	if best >= 0 then return ui.box, ui.btn end
	return nil
end

-- Safe non-blocking signal fire (works on Delta / Arceus X Neo / mobile)
local function fireEvent(ev, ...)
	local args = { ... }
	local fired = false
	if typeof(firesignal) == "function" then
		local ok = pcall(function()
			firesignal(ev, table.unpack(args))
		end)
		if ok then return true end
	end
	if typeof(getconnections) == "function" then
		local ok, list = pcall(getconnections, ev)
		if ok and list then
			for _, c in list do
				if c.Enabled ~= false then
					if c.Function then
						task.spawn(pcall, c.Function, table.unpack(args))
						fired = true
					elseif c.Fire then
						task.spawn(pcall, function() c:Fire(table.unpack(args)) end)
						fired = true
					end
				end
			end
		end
	end
	return fired
end

-- SIGNAL: fire click events + FocusLost without blocking the game thread
local function signal(btn, textbox)
	-- Fire ONLY ONE primary button event to prevent double-submit bugs
	if fireEvent(btn.Activated) then return true end
	if fireEvent(btn.MouseButton1Click) then return true end
	if fireEvent(btn.MouseButton1Up) then return true end
	if textbox and fireEvent(textbox.FocusLost, true) then return true end
	return false
end

-- TAP: non-blocking fallback with safe screen restore
local function tap(obj)
	if not visible(obj) then return false end
	local ok = false
	screen.Enabled = false
	local success = pcall(function()
		local p = obj.AbsolutePosition + obj.AbsoluteSize / 2 + GuiService:GetGuiInset()
		local vim = game:GetService("VirtualInputManager")
		vim:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 1)
		task.wait(0.02)
		vim:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
		ok = true
	end)
	screen.Enabled = true
	return success and ok
end

local function submit(code)
	if isSubmitting then return false, "busy" end
	isSubmitting = true

	local textbox, btn = findCodeUI()
	if not textbox or not btn then
		isSubmitting = false
		return false, "CODES not found — use SET SUBMIT"
	end

	-- Normalize code (trim spaces around it)
	local finalCode = code:match("^%s*(.-)%s*$") or code

	-- Set text safely & give the game's LocalScript a frame to read the new value
	pcall(function()
		textbox.Text = finalCode
	end)
	task.wait(0.05)

	local ok, result = pcall(function()
		if State.mode == "SIGNAL" then
			return signal(btn, textbox)
		else
			local tapped = tap(btn)
			if not tapped then return signal(btn, textbox) end
			return true
		end
	end)

	local fired = ok and result == true
	local err = fired and "ok" or (State.mode == "SIGNAL" and "executor blocked signal — try MODE: TAP" or "tap failed — open CODES panel")

	task.delay(0.2, function()
		isSubmitting = false
	end)
	return fired, err
end

---------------------------------------------------------------- PIPELINE

local function process(raw, isTest)
	local msg = clean(raw)
	if msg == "" or msg:match("^%d+:%d%d") then return end
	local up = msg:upper()
	if not isTest then
		if seen[up] and os.clock() - seen[up] < CONFIG.DEDUPE then return end
		seen[up] = os.clock()
	end
	log(isTest and "TEST" or "OWNER", msg)
	for _, bad in CONFIG.IGNORE do
		if up:find(bad, 1, true) then return say("ignored (blacklist)") end
	end

	local code, note = State.math and solve(msg), nil
	if not code then code, note = getCode(msg) end
	if not code then
		if note then
			say(note)
			log("WAIT", note)
		end
		return
	end
	if not State.auto then
		lock(code, C.gold)
		return say("code found — AUTO SUBMIT is OFF")
	end
	if not isTest and sent[code] and os.clock() - sent[code] < CONFIG.RESEND then return end
	sent[code] = os.clock()

	task.spawn(function()
		local ok, why = submit(code)
		lock(code, ok and C.green or C.red)
		log(ok and "SENT" or "FAIL", ok and ('"' .. code .. '" (' .. State.mode .. ')') or why)
		say(ok and "sent ✓" or why)
	end)
end

---------------------------------------------------------------- LISTEN (global announcement, not chat)

local picked, picking

local function isAnnouncement(l)
	if not l:IsDescendantOf(playerGui) or l:IsDescendantOf(screen) or not visible(l) then return false end
	if picked then return l:GetFullName() == picked end
	if l:FindFirstAncestorWhichIsA("BillboardGui") or l:FindFirstAncestorWhichIsA("SurfaceGui") then return false end
	if l:FindFirstAncestorWhichIsA("GuiButton") then return false end -- ignore buttons like Back / Delete
	if ui.panel and l:IsDescendantOf(ui.panel) then return false end
	local named, a = false, l
	while a and a ~= playerGui do
		local n = a.Name:lower()
		if n:find("chat") or n:find("inventory") or n:find("shop") or n:find("sell")
			or n:find("confirm") or n:find("popup") or n:find("prompt") or n:find("modal")
			or n:find("roll") or n:find("index") or n:find("settings") then
			return false
		end
		if n:find("announc") or n:find("broadcast") or n:find("global") or n:find("owner") or n:find("admin") then
			named = true
		end
		a = a.Parent
	end
	if named then return true end
	local size = workspace.CurrentCamera.ViewportSize
	local mid = l.AbsolutePosition + l.AbsoluteSize / 2
	return mid.X > size.X * 0.25 and mid.X < size.X * 0.75 and mid.Y < size.Y * 0.35 and l.TextBounds.Y >= 18
end

local watched = setmetatable({}, { __mode = "k" })
local function watch(l, fresh)
	if not l:IsA("TextLabel") or watched[l] then return end
	watched[l] = true
	local ticket = 0
	local function changed()
		if not State.listen or l.Text:match("^%s*%d+:%d%d") then return end
		ticket += 1
		local mine = ticket
		local function try()
			if mine ~= ticket or not State.listen then return true end
			if isAnnouncement(l) then
				process(l.Text)
				return true
			end
			return false
		end
		task.delay(CONFIG.DELAY, function()
			if not try() then task.delay(0.3, try) end
		end)
	end
	bind(l:GetPropertyChangedSignal("Text"), changed)
	bind(l:GetPropertyChangedSignal("Visible"), changed)
	if fresh then changed() end
end
for _, d in playerGui:GetDescendants() do watch(d) end
bind(playerGui.DescendantAdded, function(d) watch(d, true) end)

---------------------------------------------------------------- BUTTONS

local function toggle(y, name, key, onChange)
	local b = button(main, "", 12, y, 180, 35)
	label(b, name, 12, 0, 115, 35, 13)
	local track = make("Frame", { Position = UDim2.fromOffset(130, 7), Size = UDim2.fromOffset(40, 21),
		BackgroundColor3 = C.line, BorderSizePixel = 0 }, b)
	round(track, 11)
	local knob = make("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(15, 15),
		BackgroundColor3 = C.text, BorderSizePixel = 0 }, track)
	round(knob, 8)
	local edge = b:FindFirstChildOfClass("UIStroke")
	bind(b.Activated, function()
		State[key] = not State[key]
		local on, info = State[key], TweenInfo.new(0.15)
		TweenService:Create(knob, info, { Position = UDim2.fromOffset(on and 22 or 3, 3) }):Play()
		TweenService:Create(track, info, { BackgroundColor3 = on and C.green or C.line }):Play()
		edge.Color = on and C.green or C.line
		say(name .. (on and " ON" or " OFF"))
		if onChange then onChange(on) end
	end)
end

toggle(58, "LISTEN", "listen", function(on)
	buffer, seen, sent = {}, {}, {}
	if on then findCodeUI() end
end)
toggle(99, "AUTO SUBMIT", "auto", function(on)
	if on and not findCodeUI() then say("open the CODES panel once") end
end)
toggle(140, "MATH QUIZ", "math")

local row = box("Frame", main, 12, 181, 180, 35)
label(row, "WORDS", 12, 0, 70, 35, 13)
local minus = button(row, "−", 86, 4, 27, 27)
local count = label(row, tostring(State.words), 115, 0, 28, 35, 16, C.gold, Enum.Font.GothamBlack)
count.TextXAlignment = Enum.TextXAlignment.Center
local plus = button(row, "+", 145, 4, 27, 27)
local function setWords(n)
	State.words, buffer = math.clamp(n, 1, 20), {}
	count.Text = tostring(State.words)
end
bind(minus.Activated, function() setWords(State.words - 1) end)
bind(plus.Activated, function() setWords(State.words + 1) end)

toggle(222, "TEST SENDER", "test", function(on)
	testRow.Visible = on
	feedCard.Size = UDim2.fromOffset(266, on and 140 or 182)
end)

local pick = button(main, "PICK MSG", 12, 263, 87, 35)
local setSubmit = button(main, "SET SUBMIT", 105, 263, 87, 35)
pick.TextSize, setSubmit.TextSize = 11, 11

local calibrating
local hint = button(screen, "", 0, 0, 290, 34)
hint.AnchorPoint, hint.Position, hint.Visible = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4), false
hint.TextColor3 = C.gold

local function stopCalibrating(msg)
	calibrating, hint.Visible, main.Visible = nil, false, true
	say(msg)
end

bind(setSubmit.Activated, function()
	calibrating, picking, hint.Visible, main.Visible = "box", false, true, false
	if not picked then pick.Text = "PICK MSG" end
	hint.Text = "Tap the code box (tap here to cancel)"
end)
bind(hint.Activated, function() stopCalibrating("calibration cancelled") end)

bind(modeBtn.Activated, function()
	State.mode = State.mode == "TAP" and "SIGNAL" or "TAP"
	modeBtn.Text = "MODE: " .. State.mode
	say("submit mode: " .. State.mode)
end)

bind(pick.Activated, function()
	if picked or picking then
		picked, picking, pick.Text = nil, false, "PICK MSG"
		return say("auto detection")
	end
	picking, pick.Text = true, "tap msg…"
end)

bind(UIS.InputBegan, function(i)
	if not (picking or calibrating) then return end
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local x, y = i.Position.X, i.Position.Y
	local p, s = main.AbsolutePosition, main.AbsoluteSize
	if main.Visible and x >= p.X and x <= p.X + s.X and y >= p.Y and y <= p.Y + s.Y then return end
	for _, o in playerGui:GetGuiObjectsAtPosition(x, y) do
		if o:IsDescendantOf(screen) then continue end
		if calibrating == "box" and o:IsA("TextBox") then
			ui.box, ui.btn, calibrating = o, nil, "button"
			hint.Text = "Now tap the Submit button"
			return
		elseif calibrating == "button" and o:IsA("GuiButton") then
			ui.btn, ui.panel = o, ui.box.Parent:IsA("GuiObject") and ui.box.Parent or nil
			return stopCalibrating("Submit saved ✓")
		elseif picking and o:IsA("TextLabel") and o.Text ~= "" then
			picked, picking, pick.Text = o:GetFullName(), false, "LOCKED ✓"
			return log("PICK", clean(o.Text))
		end
	end
end)

bind(codeBtn.Activated, function()
	buffer, sent, isSubmitting = {}, {}, false
	lock("waiting for code", C.gold)
	say("buffer cleared")
end)

local function sendTest()
	local msg = input.Text
	if msg == "" then return end
	input.Text = ""
	local banner = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(0.7, 0, 0, 34), BackgroundTransparency = 1, Text = msg, TextScaled = true,
		Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0, ZIndex = 10 }, screen)
	task.delay(3, function() banner:Destroy() end)
	task.delay(CONFIG.DELAY, process, msg, true)
end
bind(send.Activated, sendTest)
bind(input.FocusLost, function(enter)
	if enter then sendTest() end
end)

---------------------------------------------------------------- DRAG / MINIMIZE / CLOSE

local orb = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 60, 0.5, 0),
	Size = UDim2.fromOffset(54, 54), BackgroundColor3 = C.bg, Text = "", Visible = false }, screen)
round(orb, 27)
outline(orb, C.gold, 2)
crosshair(orb)

local function draggable(handle, object, onTap)
	local active, start, origin, moved
	bind(handle.InputBegan, function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		active, start, origin, moved = i, i.Position, object.Position, false
		local c
		c = i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then
				c:Disconnect()
				active = nil
				if not moved and onTap then onTap() end
			end
		end)
	end)
	bind(UIS.InputChanged, function(i)
		if not active or (i ~= active and i.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
		local d = i.Position - start
		moved = moved or d.Magnitude > 8
		object.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
	end)
end
draggable(header, main)
draggable(orb, orb, function()
	orb.Visible, main.Visible = false, true
end)
bind(minBtn.Activated, function()
	main.Visible, orb.Visible = false, true
end)

local function cleanup()
	State.listen, State.auto, isSubmitting = false, false, false
	for _, c in conns do c:Disconnect() end
	screen:Destroy()
end
env.BootzCleanup = cleanup
bind(closeBtn.Activated, cleanup)

pcall(findCodeUI)
