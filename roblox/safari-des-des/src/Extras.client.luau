--!strict
-- EFFETS DU MONDE : Golem de Dés, roue, animaux qui suivent, ligne-guide, gemmes. Rien ici ne donne d'argent.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local C = require(RS:WaitForChild("Config"))
local Animaux = require(RS:WaitForChild("Animaux"))
local Remotes = RS:WaitForChild("Remotes")
local BossState = RS:WaitForChild("Boss")
local World = workspace:WaitForChild("Carte")
local player = Players.LocalPlayer
local rnd = Random.new()

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local x = Instance.new(class) :: any
	for k, v in props do
		x[k] = v
	end
	x.Parent = parent
	return x
end
local function rootOf(p: Player): BasePart?
	local char = p.Character
	return if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
local function fx(): boolean
	return player:GetAttribute("ShowFx") ~= false
end
local WHITE, INK, RED, GOLD = Color3.fromRGB(255, 253, 246), Color3.fromRGB(20, 35, 28), Color3.fromRGB(216, 37, 63), Color3.fromRGB(255, 201, 51)

-- ---------- Un dé en 3D (face avant = n) ----------
local PIPS: { { number } } = { { 5 }, { 1, 9 }, { 1, 5, 9 }, { 1, 3, 7, 9 }, { 1, 3, 5, 7, 9 }, { 1, 3, 4, 6, 7, 9 } }
type Bits = { { part: BasePart, off: CFrame } }
local function die(size: number, color: Color3, n: number, off: CFrame, parent: Instance, bits: Bits)
	local function add(o: CFrame, s: Vector3, c: Color3, neon: boolean?)
		local p = make("Part", { Name = "De", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = s, Color = c, Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic }, parent)
		table.insert(bits, { part = p, off = off * o })
	end
	add(CFrame.new(), Vector3.new(size, size, size), color)
	for f, turn in { CFrame.new(), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(-math.pi / 2, 0, 0), CFrame.Angles(0, -math.pi / 2, 0) } do
		for _, i: number in PIPS[(n + f - 2) % 6 + 1] do
			add(turn * CFrame.new(((i - 1) % 3 - 1) * size * 0.27, (1 - (i - 1) // 3) * size * 0.27, size / 2), Vector3.new(size * 0.18, size * 0.18, 0.3), if color == WHITE then INK else WHITE)
		end
	end
end
local function place(bits: Bits, at: CFrame)
	for _, b in bits do
		b.part.CFrame = at * b.off
	end
end

-- ---------- Golem de Dés ----------
local gui = make("ScreenGui", { Name = "GolemBarre", ResetOnSpawn = false, DisplayOrder = 2, Enabled = false }, player:WaitForChild("PlayerGui"))
local back = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.new(0.74, 0, 0, 24), BackgroundColor3 = INK }, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(420, 24) }, back)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, back)
make("UIStroke", { Thickness = 2, Color = WHITE }, back)
local hpFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = RED, BorderSizePixel = 0 }, back)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, hpFill)
make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.FredokaOne, TextSize = 15, TextColor3 = WHITE, Text = "🎲 Golem de Dés : touche l'écran !", ZIndex = 2 }, back)

local golem: Model? = nil
local limbs: { { bits: Bits, at: (number) -> CFrame } } = {}
local hitAt = 0
local function buildGolem()
	local m = make("Model", { Name = "Golem" }, nil)
	table.clear(limbs)
	local function limb(size: number, color: Color3, n: number, at: (number) -> CFrame)
		local bits: Bits = {}
		die(size, color, n, CFrame.new(), m, bits)
		table.insert(limbs, { bits = bits, at = at })
	end
	limb(11, RED, 5, function(t: number)
		return CFrame.new(0, 13 + math.sin(t * 2) * 0.5, 0) * CFrame.Angles(0, math.sin(t) * 0.12, 0)
	end)
	limb(7.5, WHITE, 6, function(t: number)
		return CFrame.new(0, 23 + math.sin(t * 2 + 0.6) * 0.7, 0.5) * CFrame.Angles(0, math.sin(t * 1.3) * 0.35, 0)
	end)
	for _, s in { -1, 1 } do
		limb(5, WHITE, 3, function(t: number)
			return CFrame.new(s * 9.5, 14 + math.sin(t * 3 + s) * 2.4, 2) * CFrame.Angles(math.sin(t * 3 + s) * 0.6, 0, 0)
		end)
		limb(5, RED, 2, function(t: number)
			return CFrame.new(s * 3.6, 3.2 + math.max(0, math.sin(t * 3 + s * 1.57)) * 1.6, 0)
		end)
		local eye: Bits = {}
		table.insert(eye, { part = make("Part", { Name = "Oeil", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.new(1.6, 0.7, 0.3), Color = GOLD, Material = Enum.Material.Neon }, m), off = CFrame.Angles(0, 0, s * 0.3) })
		table.insert(limbs, { bits = eye, at = function(t: number)
			return CFrame.new(0, 23 + math.sin(t * 2 + 0.6) * 0.7, 0.5) * CFrame.Angles(0, math.sin(t * 1.3) * 0.35, 0) * CFrame.new(s * 1.1, 0.2, 4)
		end })
	end
	golem = m
end
local function bossStep()
	local alive = BossState:GetAttribute("Alive") == true
	local shooting = player:GetAttribute("Shooting") == true
	gui.Enabled = alive and not shooting and player:GetAttribute("Panel") ~= true
	if alive and not golem then
		buildGolem()
	elseif not alive and golem then
		if fx() then -- il explose en petits dés
			for i = 1, 16 do
				local s = rnd:NextNumber(1.2, 3)
				local p = make("Part", { Size = Vector3.new(s, s, s), Color = if i % 2 == 0 then WHITE else RED, Position = C.BOSS.pos + Vector3.new(rnd:NextNumber(-5, 5), rnd:NextNumber(6, 22), 0), CanCollide = false }, workspace)
				p.AssemblyLinearVelocity = Vector3.new(rnd:NextNumber(-40, 40), rnd:NextNumber(30, 70), rnd:NextNumber(-20, 40))
				Debris:AddItem(p, 2)
			end
		end
		golem:Destroy()
		golem = nil
	end
	local m = golem
	if not m then
		return
	end
	-- pendant un tir, il ne doit pas cacher les animaux
	local parent = if shooting then nil else workspace
	if m.Parent ~= parent then
		m.Parent = parent
	end
	local t = workspace:GetServerTimeNow() - ((BossState:GetAttribute("Start") :: number?) or 0)
	local rise = math.min(0, t / 2.5 - 1) * 30 -- il sort du sol
	local shake = if os.clock() - hitAt < 0.15 then 0.5 else 0
	local base = CFrame.new(C.BOSS.pos + Vector3.new(rnd:NextNumber(-shake, shake), rise, 0))
	for _, l in limbs do
		place(l.bits, base * l.at(t))
	end
	local max = (BossState:GetAttribute("Max") :: number?) or 1
	hpFill.Size = UDim2.fromScale(math.clamp(((BossState:GetAttribute("Hp") :: number?) or 0) / max, 0, 1), 1)
end

local flying: { { bits: Bits, model: Model, from: Vector3, start: number, hurt: number } } = {};
(Remotes:WaitForChild("BossHit") :: RemoteEvent).OnClientEvent:Connect(function(userId, face, hurt)
	local who = Players:GetPlayerByUserId(userId)
	local root = who and rootOf(who)
	if not root or #flying > 12 or (who ~= player and not fx()) then
		return
	end
	local m = make("Model", { Name = "DeLance" }, workspace)
	local bits: Bits = {}
	die(2, if face == 6 then GOLD else WHITE, face, CFrame.new(), m, bits)
	table.insert(flying, { bits = bits, model = m, from = root.Position + Vector3.new(0, 2, 0), start = os.clock(), hurt = hurt })
end)
local function flyStep()
	for i = #flying, 1, -1 do
		local f = flying[i]
		local u = (os.clock() - f.start) / 0.45
		local goal = C.BOSS.pos + Vector3.new(0, 14, 5)
		if u >= 1 then
			f.model:Destroy()
			table.remove(flying, i)
			hitAt = os.clock()
			local p = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1, 1, 1), Position = goal + Vector3.new(rnd:NextNumber(-7, 7), rnd:NextNumber(0, 8), 3) }, workspace)
			local b = make("BillboardGui", { Size = UDim2.new(6, 0, 3, 0), AlwaysOnTop = true, Adornee = p }, p)
			local l = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = if f.hurt > 6 then GOLD else WHITE, Text = if f.hurt > 6 then `6 ! -{f.hurt}` else `-{f.hurt}` }, b)
			make("UIStroke", { Thickness = 2, Color = INK }, l)
			Debris:AddItem(p, 0.7)
		else
			place(f.bits, CFrame.new(f.from:Lerp(goal, u) + Vector3.new(0, math.sin(u * math.pi) * 7, 0)) * CFrame.Angles(u * 12, u * 9, 0))
		end
	end
end

-- ---------- Roue de la chance ----------
local rotor = World:WaitForChild("Roue"):WaitForChild("Rotor") :: Model
local hub = rotor:WaitForChild("Moyeu") :: BasePart
local home = hub.CFrame
local rotorBits: Bits = {}
for _, p in rotor:GetDescendants() do
	if p:IsA("BasePart") then
		table.insert(rotorBits, { part = p, off = home:ToObjectSpace(p.CFrame) })
	end
end
local angle, spinFrom, spinTo, spinStart = 0, 0, 0, -99;
(Remotes:WaitForChild("Wheel") :: RemoteEvent).OnClientEvent:Connect(function(i)
	spinFrom = angle % (2 * math.pi)
	spinTo = 12 * math.pi - (i - 1) * math.pi / 4 -- la part gagnante s'arrête sous la flèche
	spinStart = os.clock()
end)
local function wheelStep()
	local u = (os.clock() - spinStart) / 4.2
	if u < 1.1 then
		u = math.min(1, u)
		angle = spinFrom + (spinTo - spinFrom) * (1 - (1 - u) ^ 3)
		place(rotorBits, home * CFrame.Angles(angle, 0, 0))
	end
end

-- ---------- Animaux qui suivent leur maître ----------
type Follow = { tag: string, list: { { model: Model, bits: Bits, pos: Vector3 } } }
local follows: { [Player]: Follow } = {}
local function clearFollow(p: Player)
	local f = follows[p]
	if f then
		for _, x in f.list do
			x.model:Destroy()
		end
		follows[p] = nil
	end
end
Players.PlayerRemoving:Connect(clearFollow)
local function buildFollow(p: Player, tag: string, from: Vector3)
	clearFollow(p)
	local f: Follow = { tag = tag, list = {} }
	for _, part in string.split(tag, ",") do
		local q = string.split(part, "-")
		local z, a, fin = tonumber(q[1]), tonumber(q[2]), tonumber(q[3])
		if z and a and fin and #f.list < (if p == player then 7 else 3) then
			local m = Animaux.build(z, a, fin, CFrame.new(), 0.5)
			local bits: Bits = {}
			for _, b in m:GetDescendants() do
				if b:IsA("BasePart") then
					b.CanQuery = false
					b.CanTouch = false
					b.CastShadow = false
					table.insert(bits, { part = b, off = b.CFrame })
				end
			end
			m.Parent = workspace
			table.insert(f.list, { model = m, bits = bits, pos = from })
		end
	end
	follows[p] = f
end
local function followStep(dt: number)
	local mine = rootOf(player)
	for _, p in Players:GetPlayers() do
		local root = rootOf(p)
		local tag = p:GetAttribute("Team")
		local near = root and mine and (root.Position - mine.Position).Magnitude < 110
		if not root or not near or type(tag) ~= "string" or tag == "" or player:GetAttribute("ShowPets") == false or player:GetAttribute("Shooting") == true then
			clearFollow(p)
			continue
		end
		if not follows[p] or follows[p].tag ~= tag then
			buildFollow(p, tag, root.Position)
		end
		for i, x in follows[p].list do
			local col, line = (i - 1) % 3 - 1, (i - 1) // 3
			local goal = (root.CFrame * CFrame.new(col * 3.4, 0, 5 + line * 3.6)).Position
			local gap = goal - x.pos
			x.pos = if gap.Magnitude > 60 then goal else x.pos + gap * math.min(1, dt * 7)
			local moving = gap.Magnitude > 0.6
			local hop = if moving then math.abs(math.sin(os.clock() * 11 + i)) * 0.8 else 0
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			local yaw = math.atan2(look.X, look.Z)
			place(x.bits, CFrame.new(x.pos.X, root.Position.Y - 3 + hop, x.pos.Z) * CFrame.Angles(0, yaw, 0))
		end
	end
end

-- ---------- Ligne jaune : montre où aller au début ----------
local dots = {}
for i = 1, 12 do
	dots[i] = make("Part", { Name = "Guide", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(1.3, 0.2, 1.3), Color = GOLD, Material = Enum.Material.Neon }, nil)
end
local shots, guns = 0, 1;
(Remotes:WaitForChild("State") :: RemoteEvent).OnClientEvent:Connect(function(s)
	shots, guns = s.shots, #s.own
end)
local function guideGoal(): Vector3?
	local range, cash = player:GetAttribute("Range"), player:GetAttribute("Cash")
	if type(range) ~= "number" or type(cash) ~= "number" then
		return nil
	elseif shots == 0 then
		return if range < 5 then C.PADS.train else C.PADS.shoot
	elseif guns == 1 and cash >= C.GUNS[2].cost then
		return C.PADS.shop
	end
	return nil
end
local function guideStep()
	local root, goal = rootOf(player), guideGoal()
	local on = root and goal and not C.onPad(root.Position, goal) and player:GetAttribute("Shooting") ~= true
	for i, d in dots do
		if on and root and goal then
			local u = (i - 1 + os.clock() * 2 % 1) / #dots
			local at = root.Position:Lerp(goal, u)
			d.CFrame = CFrame.new(at.X, 0.35, at.Z)
			d.Parent = workspace
		else
			d.Parent = nil
		end
	end
end

-- ---------- Gemmes cachées ----------
local gems = {}
for i, g in C.GEMS do
	gems[i] = make("Part", { Name = "Gemme", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.new(1.3, 1.3, 1.3), Color = Color3.fromRGB(80, 220, 255), Material = Enum.Material.Neon, CFrame = CFrame.new(g) }, workspace)
end
(Remotes:WaitForChild("State") :: RemoteEvent).OnClientEvent:Connect(function(s)
	for i, p in gems do
		p.Transparency = if s.gems[tostring(i)] then 1 else 0
	end
end)

RunService.Heartbeat:Connect(function(dt)
	bossStep()
	flyStep()
	wheelStep()
	followStep(dt)
	guideStep()
	for i, p in gems do
		p.CFrame = CFrame.new(C.GEMS[i] + Vector3.new(0, math.sin(os.clock() * 2 + i) * 0.4, 0)) * CFrame.Angles(0.6, os.clock() * 1.5, 0.6)
	end
end)
