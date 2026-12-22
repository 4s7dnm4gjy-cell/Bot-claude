--!strict
-- JOUEUR : affichage, caméra, sons et boutons. Les gains sont calculés par le serveur.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local C = require(RS:WaitForChild("Config"))
local Animaux = require(RS:WaitForChild("Animaux"))
local Remotes = RS:WaitForChild("Remotes")
local StateEvent = Remotes:WaitForChild("State") :: RemoteEvent
local ShotEvent = Remotes:WaitForChild("Shot") :: RemoteEvent
local ActionEvent = Remotes:WaitForChild("Action") :: RemoteEvent
local NoteEvent = Remotes:WaitForChild("Note") :: RemoteEvent
local BossState = RS:WaitForChild("Boss")

local player = Players.LocalPlayer
local World = workspace:WaitForChild("Carte")
local Herd = World:WaitForChild("Animaux")
local Target = World:WaitForChild("Cible") :: Model

local GREEN, DEEP, RED, GOLD = Color3.fromRGB(15, 107, 70), Color3.fromRGB(8, 61, 42), Color3.fromRGB(216, 37, 63), Color3.fromRGB(255, 201, 51)
local INK, PAPER, WHITE, GREY = Color3.fromRGB(20, 35, 28), Color3.fromRGB(255, 253, 246), Color3.new(1, 1, 1), Color3.fromRGB(125, 139, 132)
local FONT = Enum.Font.FredokaOne

local state: any = { gun = 1, own = { 1 }, pets = {}, team = {}, album = {}, shots = 0, canSave = true, teamMax = C.TEAM, passes = {}, rebirths = 0, boostUntil = 0, luckUntil = 0,
	spinAt = 0, daily = { day = 0, last = 0 }, gems = {}, quests = { day = 0, count = {}, done = {} }, gifts = {}, joined = workspace:GetServerTimeNow(), settings = { sound = true, pets = true, fx = true }, luck = 1, weekend = false }

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local x = Instance.new(class) :: any
	for k, v in props do
		x[k] = v
	end
	x.Parent = parent
	return x
end

-- ---------- Sons (fichiers fournis avec Roblox) ----------
local ping = make("Sound", { Name = "Ping", SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.35 }, SoundService)
local shotSound = make("Sound", { Name = "Tir", SoundId = "rbxasset://sounds/snap.mp3", Volume = 0.7, PlaybackSpeed = 0.7 }, SoundService)
local function beep(speed: number)
	if not state.settings.sound then
		return
	end
	local s = ping:Clone()
	s.PlaybackSpeed = speed
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 2)
end
local function shotFx()
	if state.settings.sound then
		shotSound:Play()
	end
end
local function tune(n: number)
	task.spawn(function()
		local notes = { 0, 4, 7, 12, 16, 19, 24, 28 }
		for i = 1, math.clamp(n, 1, 8) do
			beep(0.8 * 2 ^ (notes[i] / 12))
			task.wait(0.08)
		end
	end)
end

-- ---------- Interface ----------
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)
local gui = make("ScreenGui", { Name = "SafariDes", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local full = make("ScreenGui", { Name = "Lunette", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

local function round(parent: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end
local function text(props: { [string]: any }, parent: Instance, outline: boolean?): TextLabel
	local t = make("TextLabel", { BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextSize = 18 }, nil)
	for k, v in props do
		t[k] = v
	end
	if outline then
		make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(10, 26, 18) }, t)
	end
	t.Parent = parent
	return t
end
local function button(label: string, color: Color3, props: { [string]: any }, parent: Instance, onClick: () -> ()): TextButton
	local b = make("TextButton", { Text = label, Font = FONT, TextSize = 18, TextColor3 = WHITE, BackgroundColor3 = color, AutoButtonColor = true }, nil)
	for k, v in props do
		b[k] = v
	end
	round(b, 12)
	b.Parent = parent
	b.Activated:Connect(onClick)
	return b
end

-- Une face de dé
local PIPS = { { 5 }, { 1, 9 }, { 1, 5, 9 }, { 1, 3, 7, 9 }, { 1, 3, 5, 7, 9 }, { 1, 3, 4, 6, 7, 9 } }
local function setFace(die: Instance, n: number)
	for i = 1, 9 do
		(die:FindFirstChild("P" .. i) :: Frame).Visible = table.find(PIPS[n], i) ~= nil
	end
end
local function dieUI(parent: Instance): any
	local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = PAPER }, parent)
	make("UIAspectRatioConstraint", {}, f)
	make("UICorner", { CornerRadius = UDim.new(0.2, 0) }, f)
	make("UIStroke", { Thickness = 3, Color = INK }, f)
	for i = 1, 9 do
		local x, y = (i - 1) % 3, (i - 1) // 3
		local p = make("Frame", { Name = "P" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.24 + x * 0.26, 0.24 + y * 0.26), Size = UDim2.fromScale(0.19, 0.19), BackgroundColor3 = INK, BorderSizePixel = 0 }, f)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, p)
	end
	return f
end

-- Un animal en 3D dans une case ; la couleur du fond montre la finition
local function petUI(p: any, size: UDim2, parent: Instance, class: string?): (any, Model)
	local fin = C.FIN[p.f]
	local f = make(class or "Frame", { Name = "Animal", Size = size, BackgroundColor3 = WHITE, BorderSizePixel = 0 }, nil)
	if class == "TextButton" then
		f.Text = ""
	end
	make("UICorner", { CornerRadius = UDim.new(0.12, 0) }, f)
	make("UIAspectRatioConstraint", {}, f)
	make("UIGradient", { Rotation = 50, Color = if p.f == 1 then ColorSequence.new(Color3.fromRGB(190, 228, 250), Color3.fromRGB(150, 205, 240)) else ColorSequence.new(fin.c1:Lerp(WHITE, 0.45), fin.c2:Lerp(WHITE, 0.25)) }, f)
	make("UIStroke", { Thickness = 3, Color = if p.f == 1 then Color3.fromRGB(70, 110, 140) else fin.c2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	local view = make("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(170, 170, 170), LightColor = WHITE, LightDirection = Vector3.new(-1, -1.5, -1) }, f)
	local m = Animaux.build(p.z, p.a, p.f, CFrame.new(), 1)
	m.Parent = view
	local cam = make("Camera", { FieldOfView = 40, CFrame = CFrame.lookAt(Vector3.new(6.5, 6, 10.5), Vector3.new(0, 2.9, 0)) }, view)
	view.CurrentCamera = cam
	f.Parent = parent
	return f, m
end

-- Argent et progression
local cashL = text({ Text = "0 $", TextSize = 32, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(14, 6), Size = UDim2.fromOffset(240, 34) }, gui, true)
local rateL = text({ Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(14, 40), Size = UDim2.fromOffset(240, 20) }, gui, true)
local progL = text({ Text = "", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(14, 62), Size = UDim2.fromOffset(240, 20) }, gui, true)
local bar = make("Frame", { Position = UDim2.fromOffset(14, 84), Size = UDim2.fromOffset(210, 12), BackgroundColor3 = DEEP }, gui)
round(bar, 6)
make("UIStroke", { Thickness = 2, Color = WHITE }, bar)
local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = RED, BorderSizePixel = 0 }, bar)
round(fill, 6)

-- Messages en haut (2 au maximum, le plus ancien s'en va)
local bubbles = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 108), Size = UDim2.new(1, -20, 0, 90), ZIndex = 20 }, gui)
make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, bubbles)
local shown: { TextLabel } = {}
local sayId = 0
local function say(t: string, seconds: number)
	sayId += 1
	local b = text({ Text = t, TextSize = 18, TextWrapped = true, BackgroundTransparency = 0.1, BackgroundColor3 = DEEP, AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = sayId, ZIndex = 20 }, bubbles)
	round(b, 12)
	make("UISizeConstraint", { MaxSize = Vector2.new(420, 80) }, b)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, b)
	table.insert(shown, b)
	if #shown > 2 then
		(table.remove(shown, 1) :: TextLabel):Destroy()
	end
	task.delay(seconds, function()
		local at = table.find(shown, b)
		if at then
			table.remove(shown, at)
			b:Destroy()
		end
	end)
end
NoteEvent.OnClientEvent:Connect(function(t)
	tune(3)
	say(t, 4)
end)

-- Lunette de tir : un rond transparent, tout le reste en noir
local BLACK = Color3.fromRGB(4, 19, 12)
local hole = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), BackgroundTransparency = 1 }, full)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, hole)
local mask = make("UIStroke", { Color = BLACK, Thickness = 100 }, hole)
local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), BackgroundTransparency = 1, ZIndex = 3 }, full)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
make("UIStroke", { Color = Color3.fromRGB(159, 216, 255), Thickness = 5 }, ring)
make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = INK, BorderSizePixel = 0 }, ring)
make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = INK, BorderSizePixel = 0 }, ring)
local sides = {}
for i = 1, 4 do
	sides[i] = make("Frame", { BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 2 }, full)
end
local function layoutScope()
	local v = (workspace.CurrentCamera :: Camera).ViewportSize
	local d = math.floor(math.min(v.X * 0.74, v.Y * 0.66))
	hole.Size = UDim2.fromOffset(d, d)
	ring.Size = UDim2.fromOffset(d, d)
	mask.Thickness = d * 0.22 -- couvre les coins du carré autour du rond
	local x, y = v.X / 2 - d / 2, v.Y * 0.48 - d / 2
	sides[1].Size = UDim2.fromOffset(v.X, y + 1)
	sides[2].Position, sides[2].Size = UDim2.fromOffset(0, y + d - 1), UDim2.fromOffset(v.X, v.Y - y - d + 1)
	sides[3].Size = UDim2.fromOffset(x + 1, v.Y)
	sides[4].Position, sides[4].Size = UDim2.fromOffset(x + d - 1, 0), UDim2.fromOffset(v.X - x - d + 1, v.Y)
end

-- Résultat du tir, au milieu de l'écran
local mid = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
local quitB: TextButton
local nav = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.44, 0), Size = UDim2.fromOffset(112, 232) }, gui)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, nav)

-- Boutons « Aller » à gauche
local goBar = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 190), Size = UDim2.fromOffset(112, 88) }, gui)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, goBar)

-- ---------- Panneaux ----------
local shade = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = BLACK, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 10 }, gui)
local box = make("TextButton", { Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.92), BackgroundColor3 = PAPER }, shade)
make("UISizeConstraint", { MaxSize = Vector2.new(620, 580) }, box)
round(box, 20)
make("UIStroke", { Thickness = 5, Color = GREEN, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
local title = text({ TextColor3 = INK, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -140, 0, 44) }, box)
local list = make("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -24, 1, -74), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = GREEN }, box)
make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 3) }, list)

local order = 0
local function row(h: number, props: { [string]: any }?): any
	order += 1
	local f = make("Frame", { Name = "Ligne", LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h) }, nil)
	for k, v in (props or {}) :: { [string]: any } do
		f[k] = v
	end
	f.Parent = list
	return f
end
local function line(t: string, size: number, h: number): TextLabel
	local f = row(h)
	return text({ Text = t, TextSize = size, TextColor3 = INK, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromScale(1, 1) }, f)
end

local function attr(name: string): number
	local v: any = player:GetAttribute(name)
	return if type(v) == "number" then v else 0
end
local function cash(): number
	return attr("Cash")
end
local function range(): number
	return attr("Range")
end
local function teamPets(): { any }
	local h = {}
	for _, id in state.team do
		for _, c in state.pets do
			if c.id == id then
				table.insert(h, c)
			end
		end
	end
	return h
end
local function act(name: string, arg: any?)
	ActionEvent:FireServer(name, arg)
end

local open = ""
local refreshers: { () -> () } = {}
local views: { [string]: () -> () } = {}

function views.guns()
	title.Text = "Armes"
	for i, g in C.GUNS do
		local r = row(74, { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(236, 241, 234) })
		round(r, 12)
		local pic = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 22), Size = UDim2.fromOffset(84, 40) }, r)
		make("UIScale", { Scale = 0.74 }, pic)
		local L = 12 + g.len * 12
		for _, q in { { 0, 8, 12, 24, g.a }, { 8, 6, 34, 13, g.a }, { 40, 9, L, 6, g.b }, { 39 + L, 7, 4, 10, g.a } } :: { { any } } do
			make("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(q[1], q[2]), Size = UDim2.fromOffset(q[3], q[4]), BackgroundColor3 = q[5] }, pic)
		end
		if g.len > 1.4 then
			make("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(16, -2), Size = UDim2.fromOffset(20, 6), BackgroundColor3 = g.a }, pic)
		end
		text({ Text = g.name, TextColor3 = INK, TextSize = 18, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(80, 8), Size = UDim2.new(1, -178, 0, 22) }, r)
		text({ Text = `{g.n} {if g.n > 1 then "dés" else "dé"}{if g.luck > 1 then ", chance ×" .. g.luck else ""}\n+{C.dist(g.tr)} par tir`, TextColor3 = INK, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(80, 32), Size = UDim2.new(1, -178, 0, 34) }, r)
		local owned = table.find(state.own, i) ~= nil
		local b = button("", GREEN, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(86, 46), TextSize = 16 }, r, function()
			if state.gun ~= i and (owned or cash() >= g.cost) then
				tune(4)
				act("gun", i)
			end
		end)
		table.insert(refreshers, function()
			b.Text = if state.gun == i then "En main" elseif owned then "Prendre" else C.fmt(g.cost) .. " $"
			b.BackgroundColor3 = if state.gun == i or (not owned and cash() < g.cost) then GREY elseif owned then GREEN else RED
		end)
	end
end

function views.team()
	title.Text = "Mon équipe"
	local h = teamPets()
	local top = row(96, { BackgroundTransparency = 0, BackgroundColor3 = GREEN })
	round(top, 14)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.02, 0) }, top)
	local w = 0.88 / state.teamMax
	for i = 1, state.teamMax do
		local p = h[i]
		if p then
			petUI(p, UDim2.fromScale(w, 0.84), top, "TextButton").Activated:Connect(function()
				beep(1.2)
				act("toggle", p.id)
			end)
		else
			local e = make("Frame", { BackgroundColor3 = DEEP, Size = UDim2.fromScale(w, 0.84) }, top)
			make("UIAspectRatioConstraint", {}, e)
			round(e, 8)
		end
	end
	line(`Tu gagnes {C.fmt(attr("Income"))} $ par seconde`, 20, 28)
	local rest, value = {}, 0
	for _, p in state.pets do
		if not table.find(state.team, p.id) then
			table.insert(rest, p)
			value += C.worth(p) * C.SELL
		end
	end
	local b = row(46)
	button("Meilleure équipe", RED, { Size = UDim2.new(0.5, -5, 1, 0), TextSize = 16 }, b, function()
		tune(3)
		act("best")
	end)
	button(`Vendre le reste\n({C.fmt(value)} $)`, if #rest > 0 then GREEN else GREY, { Size = UDim2.new(0.5, -5, 1, 0), Position = UDim2.new(0.5, 5, 0, 0), TextSize = 16 }, b, function()
		if #rest > 0 then
			tune(2)
			act("sell")
		end
	end)
	line(if #rest > 0 then `Touche un animal pour le mettre dans ton équipe. {#state.pets} / {C.CAP} animaux : quand c'est plein, le plus faible est vendu.` else "Tes autres animaux arriveront ici. Va tirer pour en gagner.", 14, 36)
	table.sort(rest, function(x, y)
		return C.worth(x) > C.worth(y)
	end)
	if #rest > 0 then
		local grid = row(0, { AutomaticSize = Enum.AutomaticSize.Y })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(76, 112), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for i, p in rest do
			local cell = make("Frame", { BackgroundTransparency = 1, LayoutOrder = i }, grid)
			petUI(p, UDim2.fromOffset(74, 74), cell, "TextButton").Activated:Connect(function()
				beep(1.4)
				act("toggle", p.id)
			end)
			text({ Text = `{C.petName(p)}\n{C.fmt(C.worth(p))} $/s`, TextColor3 = INK, TextSize = 13, TextScaled = true, Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 0, 32) }, cell)
		end
	end
end

function views.album()
	local n, total = 0, 0
	for _ in pairs(state.album :: { [string]: boolean }) do
		n += 1
	end
	for z, zone in C.ZONES do
		line(zone.name, 20, 26)
		for a, pet in zone.pets do
			total += #C.FIN
			local r = row(30)
			text({ Text = pet.name, TextColor3 = INK, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0, 88, 1, 0) }, r)
			for f, fin in C.FIN do
				local got = state.album[z .. "-" .. a .. "-" .. f]
				local c = make("Frame", { Position = UDim2.new((f - 1) / 8, 92 - 92 * (f - 1) / 8, 0, 0), Size = UDim2.new(1 / 8, -16, 1, 0), BackgroundColor3 = if got then WHITE else Color3.fromRGB(216, 224, 217) }, r)
				round(c, 7)
				if got then
					make("UIGradient", { Rotation = 50, Color = ColorSequence.new(fin.c1, fin.c2) }, c)
					make("UIStroke", { Thickness = 2, Color = INK }, c)
				end
			end
		end
	end
	title.Text = `Album {n} / {total}`
	line("De gauche à droite, du plus commun au plus rare :", 15, 24)
	for _, f in C.FIN do
		line(`{f.name} : 1 dans {C.fmt(f.odds)}`, 15, 20)
	end
end

local function now(): number
	return workspace:GetServerTimeNow()
end
local function clock(sec: number): string
	sec = math.max(0, math.ceil(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end
local function today(): number
	return math.floor(now()) // 86400
end
local function questCount(q: any): number
	return if state.quests.day == today() then state.quests.count[q.key] or 0 else 0
end
local function questDone(q: any): boolean
	return state.quests.day == today() and state.quests.done[q.key] == true
end

-- une ligne avec un titre, un détail et un bouton à droite ; refresh() rend le texte du bouton et s'il est actif
local function offer(head: string, sub: string, refresh: () -> (string, boolean), click: () -> ())
	local r = row(62, { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(236, 241, 234) })
	round(r, 12)
	text({ Text = head, TextColor3 = INK, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -122, 0, 22) }, r)
	local d = text({ Text = sub, TextColor3 = INK, TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -122, 0, 26) }, r)
	make("UITextSizeConstraint", { MaxTextSize = 14 }, d)
	local b = button("", GREEN, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(96, 46), TextSize = 16 }, r, function()
		local _, on = refresh()
		if on then
			tune(3)
			click()
		else
			beep(0.6)
		end
	end)
	table.insert(refreshers, function()
		local t, on = refresh()
		b.Text = t
		b.BackgroundColor3 = if on then RED else GREY
	end)
end

local show: (string) -> ()
local function spinLeft(): number
	return state.spinAt + C.SPIN_EVERY - now()
end
local function giftReady(i: number): boolean
	return not state.gifts[tostring(i)] and now() - state.joined >= C.GIFTS[i].at
end

function views.gifts()
	title.Text = "Cadeaux"
	local daily = state.daily
	local got = daily.last == today()
	local day = if got then daily.day elseif daily.last == today() - 1 then daily.day % 7 + 1 else 1
	offer(`📅 Récompense du jour {day} / 7`, if got then `Reviens demain : {C.rewardText(C.DAILY[day % 7 + 1])}` else C.rewardText(C.DAILY[day]), function()
		return if got then "Pris" else "Prendre", not got
	end, function()
		act("daily")
	end)
	offer("🎡 Roue de la chance", "Un tour gratuit toutes les 15 minutes", function()
		local left = spinLeft()
		return if left > 0 then clock(left) else "Tourner", left <= 0
	end, function()
		show("")
		act("spin")
	end)
	line("Reste dans le jeu pour ouvrir ces cadeaux", 17, 24)
	for i, g in C.GIFTS do
		offer(`🎁 Cadeau {i}`, C.rewardText(g), function()
			if state.gifts[tostring(i)] then
				return "Pris", false
			end
			local left = g.at - (now() - state.joined)
			return if left > 0 then clock(left) else "Ouvrir", left <= 0
		end, function()
			act("gift", i)
		end)
	end
	line("Défis du jour", 17, 24)
	for i, q in C.QUESTS do
		offer(q.name, C.rewardText(q), function()
			local n = questCount(q)
			if questDone(q) then
				return "Pris", false
			end
			return if n >= q.goal then "Prendre" else `{n} / {q.goal}`, n >= q.goal
		end, function()
			act("quest", i)
		end)
	end
	line("Code secret", 17, 24)
	local r = row(46)
	local input = make("TextBox", { PlaceholderText = "Écris ton code", Text = "", ClearTextOnFocus = false, Font = FONT, TextSize = 18, TextColor3 = INK, BackgroundColor3 = WHITE, Size = UDim2.new(1, -112, 1, 0) }, r)
	round(input, 12)
	make("UIStroke", { Thickness = 2, Color = GREEN, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, input)
	button("Valider", RED, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 102, 1, 0) }, r, function()
		act("code", string.sub(input.Text, 1, 24))
	end)
	local n = 0
	for _ in pairs(state.gems :: { [string]: boolean }) do
		n += 1
	end
	line(`💎 Gemmes cachées sur la place : {n} / {#C.GEMS}. Trouve-les toutes pour un animal en or.`, 15, 38)
	line("Chances de la roue", 17, 24)
	for _, w in C.WHEEL do
		line(`{w.label} : {w.w} %`, 15, 18)
	end
end

function views.shop()
	title.Text = "Boutique"
	for i, item in C.SHOP :: { any } do
		offer(`{item.icon} {item.name}`, item.desc, function()
			if state.passes[item.key] then
				return "Activé", false
			end
			return if item.id == 0 then "Bientôt" else `{item.price} R$`, item.id ~= 0
		end, function()
			act("buy", i)
		end)
	end
end

function views.rebirth()
	title.Text = "Renaissance"
	local n = state.rebirths
	line("Tu recommences à zéro (argent, portée, armes), mais tu gardes tes animaux et ton album, et tu progresses bien plus vite.", 16, 62)
	line(`Argent ×{C.rebirthCash(n)}  →  ×{C.rebirthCash(n + 1)}\nEntraînement ×{C.rebirthTrain(n)}  →  ×{C.rebirthTrain(n + 1)}\nChance ×{C.rebirthLuck(n)}  →  ×{C.rebirthLuck(n + 1)}`, 19, 76)
	offer(`♻️ Renaissance {n + 1}`, `Prix : {C.fmt(C.rebirthCost(n))} $`, function()
		return "Renaître", cash() >= C.rebirthCost(n)
	end, function()
		show("")
		act("rebirth")
	end)
end

function views.more()
	title.Text = "Plus"
	for _, x in { { "Album", "album" }, { "♻️ Renaissance", "rebirth" } } do
		button(x[1], GREEN, { Size = UDim2.fromScale(1, 1) }, row(48), function()
			show(x[2])
		end)
	end
	line("Réglages", 20, 28)
	for _, x in { { "Sons", "sound", "Les bruits de tir et de dés" }, { "Animaux", "pets", "Voir les animaux qui suivent les joueurs" }, { "Effets", "fx", "À couper si ton téléphone rame" } } do
		offer(x[1], x[3], function()
			return if state.settings[x[2]] then "Oui" else "Non", true
		end, function()
			act("set", x[2])
		end)
	end
end

local function draw()
	for _, x in list:GetChildren() do
		if x:IsA("GuiObject") then
			x:Destroy()
		end
	end
	table.clear(refreshers)
	order = 0
	if open ~= "" then
		views[open]()
		for _, f in refreshers do
			f()
		end
	end
end
show = function(name: string)
	open = name
	shade.Visible = name ~= ""
	player:SetAttribute("Panel", name ~= "")
	bubbles.Position = UDim2.new(0.5, 0, if name ~= "" then 1 else 0, if name ~= "" then -96 else 108) -- jamais sur le titre du panneau
	list.CanvasPosition = Vector2.zero
	draw()
end
button("Fermer", GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 10), Size = UDim2.fromOffset(100, 44) }, box, function()
	show("")
end)
shade.Activated:Connect(function()
	show("")
end)
button("Armes", RED, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 40) }, nav, function()
	show("guns")
end)
local teamB = button("Équipe", GREEN, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 40) }, nav, function()
	show("team")
end)
local ORANGE = Color3.fromRGB(179, 107, 0)
local giftB = button("Cadeaux", GREEN, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 40) }, nav, function()
	show("gifts")
end)
button("Boutique", GREEN, { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 40) }, nav, function()
	show("shop")
end)
button("Plus", GREEN, { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 40) }, nav, function()
	show("more")
end)
button("S'entraîner", Color3.fromRGB(47, 111, 208), { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 40), TextSize = 16 }, goBar, function()
	act("go", "train")
end)
button("Tirer", ORANGE, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 40), TextSize = 16 }, goBar, function()
	act("go", "shoot")
end)
-- chaque seconde : minuteries du panneau ouvert et pastille « cadeau prêt »
task.spawn(function()
	while true do
		task.wait(1)
		local ready = state.daily.last ~= today() or spinLeft() <= 0
		for i in C.GIFTS do
			ready = ready or giftReady(i)
		end
		for _, q in C.QUESTS do
			ready = ready or (questCount(q) >= q.goal and not questDone(q))
		end
		giftB.Text = if ready then "Cadeaux !" else "Cadeaux"
		giftB.BackgroundColor3 = if ready then ORANGE else GREEN
		for _, f in refreshers do
			f()
		end
	end
end)

-- ---------- Argent, portée, drapeau ----------
local flag = make("Model", { Name = "Drapeau" }, workspace)
local pole = make("Part", { Anchored = true, CanCollide = false, Size = Vector3.new(0.4, 10, 0.4), Color = PAPER, Material = Enum.Material.SmoothPlastic }, flag)
local cloth = make("Part", { Anchored = true, CanCollide = false, Size = Vector3.new(4, 2.6, 0.2), Color = RED, Material = Enum.Material.SmoothPlastic }, flag)
local rnd = Random.new()

local function hud()
	local r = range()
	cashL.Text = C.fmt(cash()) .. " $"
	local tags = ""
	if state.weekend then tags ..= ", week-end ×2" end
	if state.boostUntil > now() then tags ..= " 🚀" end
	if state.luckUntil > now() then tags ..= " 🍀" end
	rateL.Text = `+{C.fmt(attr("Income"))} $ par seconde{tags}`
	local z = C.zoneAt(r)
	local a, n = C.ZONES[z], C.ZONES[z + 1]
	progL.Text = if n then `{C.dist(r)} / {C.dist(n.at)} : {n.name}` else C.dist(r) .. " : portée maximale atteinte"
	fill.Size = UDim2.fromScale(if n then (r - a.at) / (n.at - a.at) else 1, 1)
	pole.Position = Vector3.new(18, 5, C.spot(r))
	cloth.Position = Vector3.new(20.2, 8.5, C.spot(r))
end

local lastRange: number? = nil
local targetHome = Target:GetPivot()
local function onRange()
	local r, old = range(), lastRange
	lastRange = r
	hud()
	if not old or r <= old then
		return
	end
	local pos = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not pos or not C.onPad(pos.Position, C.PADS.train) then
		return -- entraînement automatique en marchant : pas de bruit
	end
	-- un tir d'entraînement vient d'être compté
	shotFx()
	Target:PivotTo(targetHome * CFrame.Angles(math.rad(-22), 0, 0))
	task.delay(0.1, function()
		Target:PivotTo(targetHome)
	end)
	local t = text({ Text = "+" .. C.dist(r - old), TextSize = 26, TextColor3 = GOLD, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(160, 30), Position = UDim2.fromScale(rnd:NextNumber(0.38, 0.62), rnd:NextNumber(0.4, 0.5)) }, gui, true)
	TweenService:Create(t, TweenInfo.new(0.8), { Position = t.Position - UDim2.fromOffset(0, 90), TextTransparency = 1 }):Play()
	Debris:AddItem(t, 0.8)
	if C.zoneAt(r) > C.zoneAt(old) then
		tune(8)
		say(`Nouvelle zone : {C.ZONES[C.zoneAt(r)].name} !`, 4)
	end
end
player:GetAttributeChangedSignal("Range"):Connect(onRange)
player:GetAttributeChangedSignal("Income"):Connect(hud)
player:GetAttributeChangedSignal("Cash"):Connect(function()
	hud()
	for _, f in refreshers do
		f()
	end
end)

local first = true
StateEvent.OnClientEvent:Connect(function(s)
	state = s
	player:SetAttribute("ShowPets", s.settings.pets)
	player:SetAttribute("ShowFx", s.settings.fx)
	local better = #s.pets > #s.team and C.income(C.bestTeam(s.pets, s.teamMax)) > C.income(teamPets()) * 1.001
	teamB.Text = if better then "Équipe +" else "Équipe"
	teamB.BackgroundColor3 = if better then Color3.fromRGB(179, 107, 0) else GREEN
	hud()
	if open ~= "" then
		draw()
	end
	if first then
		first = false
		local away = attr("Away")
		if away >= 1 then
			say(`Pendant ton absence : +{C.fmt(away)} $`, 6)
		elseif not s.canSave then
			say("Sauvegarde inactive (normal dans Studio). Suis la ligne jaune", 8)
		else
			say(if s.shots == 0 then "Bienvenue au safari ! Suis la ligne jaune" else "Content de te revoir !", 6)
		end
	end
end)

-- ---------- Tir ----------
local CAM = "SafariDesCam"
local shotId = 0 -- change à chaque tir ou départ : arrête l'animation précédente
local shooting = false
local egg: Model? = nil
local spin: Model? = nil
local bullet = make("Part", { Name = "Balle", Anchored = true, CanCollide = false, CastShadow = false, Size = Vector3.new(0.7, 0.7, 2.4), Color = GOLD, Material = Enum.Material.Neon }, nil)

local function position(): Vector3?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return if root then (root :: BasePart).Position else nil
end

local function stopShot()
	shotId += 1
	shooting = false
	RunService:UnbindFromRenderStep(CAM)
	local cam = workspace.CurrentCamera :: Camera
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	full.Enabled = false
	bullet.Parent = nil
	if egg then
		egg:Destroy()
		egg = nil
	end
	spin = nil
	mid:ClearAllChildren()
	nav.Visible = true
	goBar.Visible = true
	bubbles.Visible = true
	player:SetAttribute("Shooting", false)
	quitB.Visible = false
	for _, p in Herd:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 0
		end
	end
end
quitB = button("Quitter le tir", RED, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(170, 48), Visible = false }, gui, function()
	act("quit")
	stopShot()
end)

local function hideAnimal(pack: Model, hidden: boolean)
	for _, p in pack:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function burst(at: Vector3)
	if not state.settings.fx then
		return
	end
	local colors = { PAPER, RED, GOLD, INK }
	for i = 1, 28 do
		local p = make("Part", { Size = Vector3.new(1.1, 1.6, 0.12), Color = colors[i % 4 + 1], CanCollide = false, Position = at, Material = Enum.Material.SmoothPlastic }, workspace)
		p.AssemblyLinearVelocity = Vector3.new(rnd:NextNumber(-28, 28), rnd:NextNumber(25, 65), rnd:NextNumber(-10, 24))
		p.AssemblyAngularVelocity = Vector3.new(rnd:NextNumber(-15, 15), rnd:NextNumber(-15, 15), rnd:NextNumber(-15, 15))
		Debris:AddItem(p, 1.6)
	end
end

local function pop(x: GuiObject)
	local s = make("UIScale", { Scale = 0.3 }, x)
	TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

ShotEvent.OnClientEvent:Connect(function(shot)
	stopShot()
	local pos = position()
	if not pos or not C.onPad(pos, C.PADS.shoot) then
		return
	end
	show("")
	shooting = true
	local sp = shot.speed or 1
	local id = shotId
	local function alive(): boolean
		return id == shotId
	end
	nav.Visible = false
	goBar.Visible = false
	bubbles.Visible = false
	player:SetAttribute("Shooting", true)
	quitB.Visible = true

	local pack = Herd:WaitForChild(shot.pet.z .. "_" .. shot.pet.a) :: Model
	local goal = pack:GetPivot().Position
	local eye = C.PADS.shoot + Vector3.new(0, 7, -5)
	local cam = workspace.CurrentCamera :: Camera
	local phase, start = 0, os.clock()
	cam.CameraType = Enum.CameraType.Scriptable
	layoutScope()
	full.Enabled = true
	RunService:BindToRenderStep(CAM, Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock()
		if phase == 0 then
			local zoom = if cam.ViewportSize.X < cam.ViewportSize.Y then 14 else 20
			cam.FieldOfView = math.clamp(math.deg(2 * math.atan(zoom / (goal - eye).Magnitude)), 4, 70)
			cam.CFrame = CFrame.lookAt(eye, goal + Vector3.new(math.sin(t * 1.6) * 0.8, math.cos(t * 1.2) * 0.5, 0))
		else
			local u = if phase == 1 then math.min(1, (t - start) * sp / C.FLY) else 1
			local at = eye:Lerp(goal, u * u)
			bullet.CFrame = CFrame.lookAt(at, goal + Vector3.new(0, 0, -1))
			cam.FieldOfView = 65
			cam.CFrame = CFrame.lookAt(at + Vector3.new(2, 4, if phase == 1 then 12 else 18), at)
			if egg then
				local grow = math.min(1, (t - start) * sp / C.EGG)
				egg:PivotTo(CFrame.new(goal) * CFrame.Angles(0, 0, math.sin(t * 38) * 0.28 * grow))
			end
			if spin then
				spin:PivotTo(CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.sin(t * 2) * 0.6, 0))
			end
		end
	end)

	-- 1. les dés roulent puis s'arrêtent un par un ; leurs faces se multiplient
	local n = #shot.dice
	local box2 = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.new(1, -24, 0.18, 0) }, mid)
	make("UISizeConstraint", { MaxSize = Vector2.new(n * 84, 76) }, box2)
	local dice = {}
	for i = 1, n do
		local cell = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale((i - 1) / n, 0), Size = UDim2.new(1 / n, -8, 1, 0) }, box2)
		dice[i] = dieUI(cell)
	end
	local lucky = text({ Text = "", TextSize = 52, TextColor3 = GOLD, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.49), Size = UDim2.new(1, -20, 0, 58) }, mid, true)
	local stopped = 0
	task.spawn(function()
		while alive() and stopped < n do
			for i = stopped + 1, n do
				setFace(dice[i], rnd:NextInteger(1, 6))
				dice[i].Rotation = rnd:NextInteger(-18, 18)
			end
			task.wait(0.06)
		end
	end)
	task.wait(0.5 / sp)
	local product = shot.base
	for i, face in shot.dice do
		if not alive() then return end
		stopped = i
		setFace(dice[i], face)
		dice[i].Rotation = 0
		pop(dice[i])
		product *= face
		lucky.Text = `×{C.fmt(product)}`
		beep(0.8 + i * 0.12)
		task.wait(0.22 / sp)
	end
	if not alive() then return end
	lucky.Text = `×{C.fmt(shot.luck)} chance`
	pop(lucky)
	tune(math.floor(math.log10(math.max(1, shot.luck))) + 2)
	task.wait(math.max(0, start + C.aimTime(n) / sp - os.clock()))

	-- 2. la balle part
	if not alive() then return end
	mid:ClearAllChildren()
	full.Enabled = false
	phase, start = 1, os.clock()
	bullet.Parent = workspace
	shotFx()
	task.wait(C.FLY / sp)

	-- 3. l'animal laisse un œuf qui tremble
	if not alive() then return end
	local pet = shot.pet
	local fin = C.FIN[pet.f]
	phase, start = 2, os.clock()
	bullet.Parent = nil
	hideAnimal(pack, true)
	local e = make("Model", { Name = "Oeuf" }, nil)
	local colors = C.ZONES[pet.z].pets[pet.a].c
	local shell = make("Part", { Anchored = true, CanCollide = false, Size = Vector3.new(5, 6.6, 5), Color = colors[1], Material = Enum.Material.SmoothPlastic, Position = goal }, e)
	make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, shell)
	for i = 1, 7 do
		local dir = CFrame.Angles(0, i * 0.9 - 3.2, 0) * CFrame.Angles(math.sin(i * 2.1) * 0.6, 0, 0)
		local spot = make("Part", { Anchored = true, CanCollide = false, Size = Vector3.new(1.5, 1.5, 0.7), Color = colors[2], Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(goal) * dir * CFrame.new(0, 0, -2.25) }, e)
		make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, spot)
	end
	e.WorldPivot = CFrame.new(goal)
	e.Parent = workspace
	egg = e
	local odds = text({ Text = `[1 dans {C.fmt(fin.odds)}]`, TextSize = 36, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.new(1, -20, 0, 40) }, mid, true)
	pop(odds)
	task.wait(C.EGG / sp)

	-- 4. l'œuf éclot
	if not alive() then return end
	e:Destroy()
	egg = nil
	burst(goal)
	local won, model = petUI(pet, UDim2.fromScale(0.62, 0.42), mid)
	won.AnchorPoint = Vector2.new(0.5, 0.5)
	won.Position = UDim2.fromScale(0.5, 0.43)
	spin = model
	pop(won)
	local nameL = text({ Text = C.petName(pet) .. (if shot.new then ", nouveau !" else ""), TextScaled = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.665), Size = UDim2.new(1, -20, 0, 34) }, mid, true)
	make("UITextSizeConstraint", { MaxTextSize = 30 }, nameL)
	text({ Text = `+{C.fmt(C.worth(pet))} $ par seconde`, TextSize = 20, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.665, 36), Size = UDim2.new(1, -20, 0, 24) }, mid, true)
	tune(pet.f + 1)
	task.wait(C.REVEAL + 1.5) -- normalement, le tir suivant arrive avant et reprend la main
	if alive() then
		stopShot()
	end
end)

-- ---------- Zones et touches ----------
UIS.InputBegan:Connect(function(input, processed)
	if processed or open ~= "" then
		return
	end
	local ty = input.UserInputType
	if ty == Enum.UserInputType.Touch or ty == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		local pos = position()
		if pos and C.onPad(pos, C.PADS.train) then
			act("tap")
		elseif pos and not shooting and BossState:GetAttribute("Alive") then
			act("throw")
		end
	end
end)

local inShop, inTrain = false, false
RunService.Heartbeat:Connect(function()
	local pos = position()
	if not pos then
		if shooting then
			stopShot()
		end
		return
	end
	if shooting and not C.onPad(pos, C.PADS.shoot) then
		stopShot()
	end
	local shop, training = C.onPad(pos, C.PADS.shop), C.onPad(pos, C.PADS.train)
	if shop and not inShop then
		show("guns")
	end
	if training and not inTrain then
		say("Touche l'écran pour aller plus vite", 3)
	end
	inShop, inTrain = shop, training
end)

hud()
act("ready")

-- demande « ajouter aux favoris », une seule fois, après 15 tirs
player:GetAttributeChangedSignal("AskFavorite"):Connect(function()
	if game.PlaceId ~= 0 then
		pcall(function()
			game:GetService("AvatarEditorService"):PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
		end)
	end
end)
