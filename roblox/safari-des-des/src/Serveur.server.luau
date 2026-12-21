--!strict
-- SERVEUR : c'est lui qui décide de tout (argent, chance, animaux), donc un tricheur ne peut rien s'ajouter.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local C = require(RS:WaitForChild("Config"))
local Remotes = RS:WaitForChild("Remotes")
local StateEvent = Remotes:WaitForChild("State") :: RemoteEvent
local ShotEvent = Remotes:WaitForChild("Shot") :: RemoteEvent
local ActionEvent = Remotes:WaitForChild("Action") :: RemoteEvent

type Data = {
	cash: number, range: number, gun: number, own: { number }, pets: { C.Pet },
	team: { number }, album: { [string]: boolean }, shots: number, nextId: number, t: number,
}
type Session = { data: Data, canSave: boolean, inc: number, lastTap: number, lastTrain: number, busyUntil: number, tokens: number, lastAct: number }

local sessions: { [Player]: Session } = {}
local rng = Random.new()

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("SafariDes_v1")
end)

local function newData(): Data
	return { cash = 0, range = 0, gun = 1, own = { 1 }, pets = {}, team = {}, album = {}, shots = 0, nextId = 1, t = os.time() }
end

local function teamPets(d: Data): { C.Pet }
	local h = {}
	for _, id in d.team do
		for _, c in d.pets do
			if c.id == id then
				table.insert(h, c)
			end
		end
	end
	return h
end

local function publish(p: Player, s: Session)
	local d = s.data
	p:SetAttribute("Cash", d.cash)
	p:SetAttribute("Range", d.range)
	p:SetAttribute("Income", s.inc)
	local stats = p:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Argent") :: StringValue).Value = C.fmt(d.cash) .. " $";
		(stats:FindFirstChild("Portée") :: StringValue).Value = C.dist(d.range)
	end
end

local function sync(p: Player, s: Session)
	s.inc = C.income(teamPets(s.data))
	publish(p, s)
	local d = s.data
	StateEvent:FireClient(p, { gun = d.gun, own = d.own, pets = d.pets, team = d.team, album = d.album, shots = d.shots, canSave = s.canSave })
end

-- ---------- Arme tenue en main ----------
local function giveGun(p: Player)
	local s, char = sessions[p], p.Character
	if not s or not char then
		return
	end
	local old = char:FindFirstChild("Arme")
	if old then
		old:Destroy()
	end
	local g = C.GUNS[s.data.gun]
	local tool = Instance.new("Tool")
	tool.Name = "Arme"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = g.name
	local handle: Part? = nil
	local function part(name: string, size: Vector3, offset: Vector3, color: Color3)
		local x = Instance.new("Part")
		x.Name = name
		x.Size = size
		x.Color = color
		x.Material = Enum.Material.SmoothPlastic
		x.CanCollide = false
		x.CanQuery = false
		x.Massless = true
		if handle then
			x.CFrame = handle.CFrame * CFrame.new(offset)
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = x
			w.Parent = x
		else
			handle = x
		end
		x.Parent = tool
	end
	local L = g.len * 1.5
	part("Handle", Vector3.new(0.35, 0.9, 0.45), Vector3.zero, g.a)
	part("Corps", Vector3.new(0.4, 0.6, 1.8), Vector3.new(0, 0.6, -0.3), g.a)
	part("Canon", Vector3.new(0.24, 0.24, L), Vector3.new(0, 0.7, -1.2 - L / 2), g.b)
	part("Bout", Vector3.new(0.4, 0.4, 0.3), Vector3.new(0, 0.7, -1.2 - L), g.a)
	if g.len > 1.4 then
		part("Lunette", Vector3.new(0.3, 0.3, 1.3), Vector3.new(0, 1.15, -0.4), g.b)
	end
	tool.Parent = char
end

-- ---------- Sauvegarde ----------
local function load(p: Player): (Data, boolean)
	local st = store
	if not st then
		return newData(), false
	end
	for try = 1, 3 do
		local ok, res = pcall(function()
			return st:GetAsync("p" .. p.UserId)
		end)
		if ok then
			local d: any = newData()
			if type(res) == "table" then
				for k, v in res :: any do
					d[k] = v
				end
			end
			return d, true
		end
		task.wait(try)
	end
	return newData(), false -- chargement raté : on ne sauvegardera pas, pour ne rien écraser
end

local function save(p: Player)
	local s, st = sessions[p], store
	if not s or not s.canSave or not st then
		return
	end
	s.data.t = os.time()
	local ok, err = pcall(function()
		st:SetAsync("p" .. p.UserId, s.data)
	end)
	if not ok then
		warn("Sauvegarde ratée :", err)
	end
end

-- ---------- Tir ----------
local function rootPos(p: Player): Vector3?
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return if root then (root :: BasePart).Position else nil
end

local function onPad(p: Player, pad: Vector3): boolean
	local pos = rootPos(p)
	return pos ~= nil and C.onPad(pos, pad)
end

local function gain(s: Session, pet: C.Pet)
	local d = s.data
	table.insert(d.pets, pet)
	d.shots += 1
	d.album[pet.z .. "-" .. pet.a .. "-" .. pet.f] = true
	if #d.team < C.TEAM then
		table.insert(d.team, pet.id)
	end
	if #d.pets > C.CAP then
		local worst: number? = nil
		for i, c in d.pets do
			if not table.find(d.team, c.id) and (not worst or C.worth(c) < C.worth(d.pets[worst])) then
				worst = i
			end
		end
		if worst then
			d.cash += C.worth(d.pets[worst]) * C.SELL
			table.remove(d.pets, worst)
		end
	end
end

local function shoot(p: Player, s: Session)
	local d = s.data
	local g = C.GUNS[d.gun]
	local z = C.zoneAt(d.range)
	local dice, total = C.roll(rng, g.n)
	local luck = total * g.luck
	local pet: C.Pet = { id = d.nextId, z = z, a = C.pick(rng, z), f = C.finish(rng, luck) }
	d.nextId += 1
	local new = not d.album[z .. "-" .. pet.a .. "-" .. pet.f]
	local delay = C.aimTime(g.n) + C.FLY + C.EGG
	s.busyUntil = os.clock() + delay + C.REVEAL
	ShotEvent:FireClient(p, { dice = dice, base = g.luck, luck = luck, pet = pet, new = new })
	task.delay(delay, function()
		if sessions[p] == s and onPad(p, C.PADS.shoot) then
			gain(s, pet)
			sync(p, s)
		end
	end)
end

local function train(p: Player, s: Session)
	s.data.range += C.GUNS[s.data.gun].tr
	publish(p, s)
end

-- ---------- Demandes des joueurs (toujours vérifiées) ----------
local actions: { [string]: (Player, Session, any) -> () } = {}

function actions.ready(p, s)
	sync(p, s)
end

function actions.tap(p, s)
	if os.clock() - s.lastTap > 0.12 and onPad(p, C.PADS.train) then
		s.lastTap = os.clock()
		train(p, s)
	end
end

function actions.quit(p)
	local char = p.Character
	if char and onPad(p, C.PADS.shoot) then
		char:PivotTo(CFrame.new(C.PADS.shoot + Vector3.new(0, 4, 12)))
	end
end

function actions.gun(p, s, i)
	local g = C.GUNS[i]
	local d = s.data
	if not g then
		return
	end
	if not table.find(d.own, i) then
		if d.cash < g.cost then
			return
		end
		d.cash -= g.cost
		table.insert(d.own, i)
	end
	d.gun = i
	giveGun(p)
	sync(p, s)
end

function actions.toggle(p, s, id)
	local d = s.data
	local at = table.find(d.team, id)
	if at then
		table.remove(d.team, at)
	else
		local owned = false
		for _, c in d.pets do
			owned = owned or c.id == id
		end
		if not owned then
			return
		end
		if #d.team >= C.TEAM then
			local h = teamPets(d)
			table.sort(h, function(a, b)
				return C.worth(a) < C.worth(b)
			end)
			table.remove(d.team, table.find(d.team, h[1].id))
		end
		table.insert(d.team, id)
	end
	sync(p, s)
end

function actions.best(p, s)
	local best = C.bestTeam(s.data.pets)
	if C.income(best) > s.inc then
		table.clear(s.data.team)
		for _, c in best do
			table.insert(s.data.team, c.id)
		end
	end
	sync(p, s)
end

function actions.sell(p, s)
	local d = s.data
	for i = #d.pets, 1, -1 do
		if not table.find(d.team, d.pets[i].id) then
			d.cash += C.worth(d.pets[i]) * C.SELL
			table.remove(d.pets, i)
		end
	end
	sync(p, s)
end

ActionEvent.OnServerEvent:Connect(function(p: Player, name: any, arg: any)
	local s = sessions[p]
	if not s or type(name) ~= "string" or (arg ~= nil and type(arg) ~= "number") then
		return
	end
	-- au plus 15 demandes par seconde et par joueur
	local now = os.clock()
	s.tokens = math.min(15, s.tokens + (now - s.lastAct) * 15)
	s.lastAct = now
	if s.tokens < 1 then
		return
	end
	s.tokens -= 1
	local f = actions[name]
	if f then
		f(p, s, arg)
	end
end)

-- ---------- Arrivée et départ ----------
local function join(p: Player)
	if sessions[p] then
		return
	end
	local d, canSave = load(p)
	if not p.Parent or sessions[p] then
		return
	end
	local s: Session = { data = d, canSave = canSave, inc = 0, lastTap = 0, lastTrain = 0, busyUntil = 0, tokens = 15, lastAct = os.clock() }
	sessions[p] = s
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, n in { "Argent", "Portée" } do
		local v = Instance.new("StringValue")
		v.Name = n
		v.Parent = stats
	end
	stats.Parent = p
	s.inc = C.income(teamPets(d))
	local away = math.clamp(os.time() - d.t, 0, 7200) * s.inc -- 2 h d'absence payées au maximum
	d.cash += away
	p:SetAttribute("Away", away)
	sync(p, s)
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart")
		task.wait(0.3)
		giveGun(p)
	end)
	giveGun(p)
end

Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	sessions[p] = nil
end)
game:BindToClose(function()
	local left = 0
	for p in sessions do
		left += 1
		task.spawn(function()
			save(p)
			left -= 1
		end)
	end
	local limit = os.clock() + 20
	while left > 0 and os.clock() < limit do
		task.wait(0.1)
	end
end)

-- ---------- Boucles ----------
task.spawn(function()
	local lastPay, lastSave = os.clock(), os.clock()
	while true do
		task.wait(0.1)
		local now = os.clock()
		local pay = now - lastPay >= 1
		for p, s in sessions do
			if pay then
				s.data.cash += s.inc * (now - lastPay)
				publish(p, s)
			end
			if onPad(p, C.PADS.train) and now - s.lastTrain >= C.TRAIN_EVERY then
				s.lastTrain = now
				train(p, s)
			end
			if now >= s.busyUntil and onPad(p, C.PADS.shoot) then
				shoot(p, s)
			end
		end
		if pay then
			lastPay = now
		end
		if now - lastSave > 90 then
			lastSave = now
			for p in sessions do
				task.spawn(save, p)
			end
		end
	end
end)
