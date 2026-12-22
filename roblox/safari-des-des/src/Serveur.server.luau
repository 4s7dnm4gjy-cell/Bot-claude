--!strict
-- SERVEUR : c'est lui qui décide de tout (argent, chance, animaux), donc un tricheur ne peut rien s'ajouter.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")

local C = require(RS:WaitForChild("Config"))
local World = workspace:WaitForChild("Carte")
local Remotes = RS:WaitForChild("Remotes")
local function remote(name: string): RemoteEvent
	return Remotes:WaitForChild(name) :: RemoteEvent
end
local StateEvent, ShotEvent, ActionEvent = remote("State"), remote("Shot"), remote("Action")
local NoteEvent, WheelEvent, BossEvent = remote("Note"), remote("Wheel"), remote("BossHit")
local BossState = RS:WaitForChild("Boss")

type Session = {
	data: any, canSave: boolean, inc: number, lastTap: number, lastTrain: number, busyUntil: number, tokens: number, lastAct: number,
	passes: { [string]: boolean }, joined: number, gifts: { [string]: boolean }, lastThrow: number, hits: number, spinning: boolean,
}

local sessions: { [Player]: Session } = {}
local rng = Random.new()

local store: DataStore? = nil
local ranking: OrderedDataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("SafariDes_v1")
	ranking = DataStoreService:GetOrderedDataStore("SafariDes_portee")
end)

local function newData(): any
	return {
		cash = 0, range = 0, best = 0, gun = 1, own = { 1 }, pets = {}, team = {}, album = {}, shots = 0, nextId = 1, t = os.time(),
		rebirths = 0, boostUntil = 0, luckUntil = 0, spinAt = 0, daily = { day = 0, last = 0 }, codes = {}, gems = {},
		quests = { day = 0, count = {}, done = {} }, receipts = {}, settings = { sound = true, pets = true, fx = true }, favorite = false,
	}
end

local function note(p: Player, text: string)
	NoteEvent:FireClient(p, text)
end

-- ---------- Calculs ----------
local function today(): number
	return os.time() // 86400
end
local function weekend(): boolean
	local d = tonumber(os.date("!%w")) or 1
	return d == 0 or d == 6
end
local function teamSize(s: Session): number
	return C.TEAM + (if s.passes.TEAM_SLOTS then 2 else 0)
end
local function cashMult(s: Session): number
	local m = C.rebirthCash(s.data.rebirths)
	if s.passes.DOUBLE_CASH then m *= 2 end
	if s.passes.VIP then m *= 1.5 end
	if s.data.boostUntil > os.time() then m *= 3 end
	if weekend() then m *= 2 end
	return m
end
local function luckMult(s: Session): number
	local m = C.rebirthLuck(s.data.rebirths)
	if s.passes.LUCKY then m *= 2 end
	if s.data.luckUntil > os.time() then m *= 2 end
	return m
end

local function teamPets(d: any): { C.Pet }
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
	s.inc = C.income(teamPets(d)) * cashMult(s)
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
	publish(p, s)
	local d = s.data
	-- l'équipe est visible par tout le monde (les animaux suivent leur maître)
	local tags = {}
	for _, x in teamPets(d) do
		table.insert(tags, x.z .. "-" .. x.a .. "-" .. x.f)
	end
	p:SetAttribute("Team", table.concat(tags, ","))
	StateEvent:FireClient(p, {
		gun = d.gun, own = d.own, pets = d.pets, team = d.team, album = d.album, shots = d.shots, canSave = s.canSave,
		teamMax = teamSize(s), passes = s.passes, rebirths = d.rebirths, boostUntil = d.boostUntil, luckUntil = d.luckUntil,
		spinAt = d.spinAt, daily = d.daily, gems = d.gems, quests = d.quests, gifts = s.gifts, joined = s.joined,
		settings = d.settings, luck = luckMult(s), weekend = weekend(), best = d.best,
	})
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
		x.CanTouch = false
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

local function vipGlow(p: Player)
	local s = sessions[p]
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if s and s.passes.VIP and root and not root:FindFirstChild("VIP") then
		local e = Instance.new("ParticleEmitter")
		e.Name = "VIP"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 215, 70))
		e.LightEmission = 0.8
		e.Size = NumberSequence.new(0.35)
		e.Rate = 10
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Parent = root
	end
end

-- ---------- Sauvegarde (réessais + verrou : un seul serveur écrit à la fois) ----------
local LOCK_TIMEOUT = 180
local function withRetry(fn: () -> any): (boolean, any)
	local ok, res = false, nil
	for try = 1, 3 do
		ok, res = pcall(fn)
		if ok then
			return true, res
		end
		task.wait(try * 2)
	end
	return false, res
end
local function lockedByOther(old: any): boolean
	return type(old) == "table" and type(old._lock) == "table" and old._lock.job ~= game.JobId and os.time() - (tonumber(old._lock.t) or 0) < LOCK_TIMEOUT
end

local function load(p: Player): (any, boolean)
	local d, st = newData(), store
	if not st then
		return d, false
	end
	local ok, saved = false, nil :: any
	for attempt = 1, 6 do
		local locked = false
		ok, saved = withRetry(function()
			return st:UpdateAsync("p" .. p.UserId, function(old: any)
				locked = false
				if attempt < 6 and lockedByOther(old) then
					locked = true
					return nil
				end
				old = if type(old) == "table" then old else {}
				old._lock = { job = game.JobId, t = os.time() }
				return old
			end)
		end)
		if not ok or not locked then
			break
		end
		task.wait(4)
	end
	if not ok then
		warn("Sauvegarde indisponible :", saved)
		return d, false -- on ne sauvegardera pas, pour ne rien écraser
	end
	if type(saved) == "table" then
		for k, v in saved do
			if k ~= "_lock" then
				if type(v) == "table" and (k == "daily" or k == "quests" or k == "settings") then
					for k2, v2 in v do
						d[k][k2] = v2
					end
				else
					d[k] = v
				end
			end
		end
	end
	return d, true
end

local function save(p: Player, release: boolean?)
	local s, st = sessions[p], store
	if not s or not s.canSave or not st then
		return
	end
	s.data.t = os.time()
	local ok, err = withRetry(function()
		return st:UpdateAsync("p" .. p.UserId, function(old: any)
			if lockedByOther(old) then
				return nil
			end
			local copy = table.clone(s.data)
			copy._lock = if release then nil else { job = game.JobId, t = os.time() }
			return copy
		end)
	end)
	if not ok then
		warn("Sauvegarde ratée :", err)
	end
	local rk = ranking
	if rk and s.data.best > 0 then
		pcall(function()
			rk:SetAsync(tostring(p.UserId), math.floor(math.min(s.data.best, 1e15)))
		end)
	end
end

-- ---------- Récompenses ----------
local function addPet(s: Session, pet: C.Pet)
	local d = s.data
	table.insert(d.pets, pet)
	d.album[pet.z .. "-" .. pet.a .. "-" .. pet.f] = true
	if #d.team < teamSize(s) then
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

local function newPet(s: Session, z: number, a: number, f: number): C.Pet
	local id = s.data.nextId
	s.data.nextId += 1
	return { id = id, z = z, a = a, f = f }
end

local function minutesOfCash(s: Session, minutes: number): number
	return math.floor(math.max(50 * minutes, s.inc * 60 * minutes))
end

local function reward(p: Player, s: Session, w: { [string]: any }, title: string)
	local d, now = s.data, os.time()
	if w.minutes then
		local sum = minutesOfCash(s, w.minutes)
		d.cash += sum
		note(p, `{title} +{C.fmt(sum)} $`)
	elseif w.luck then
		d.luckUntil = math.max(now, d.luckUntil) + w.luck
		note(p, `{title} 🍀 Chance x2 pendant {w.luck // 60} min !`)
	elseif w.boost then
		d.boostUntil = math.max(now, d.boostUntil) + w.boost
		note(p, `{title} 🚀 Argent x3 pendant {w.boost // 60} min !`)
	elseif w.gold then
		local z = C.zoneAt(d.best)
		local pet = newPet(s, z, C.pick(rng, z), 4)
		addPet(s, pet)
		note(p, `{title} 🌟 {C.petName(pet)} !`)
	end
	sync(p, s)
end

local function questDay(s: Session): any
	local q = s.data.quests
	if q.day ~= today() then
		q.day, q.count, q.done = today(), {}, {}
	end
	return q
end
local function progress(s: Session, key: string)
	local q = questDay(s)
	q.count[key] = (q.count[key] or 0) + 1
end

-- ---------- Tir et entraînement ----------
local function rootOf(p: Player): BasePart?
	local char = p.Character
	return if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
local function onPad(p: Player, pad: Vector3): boolean
	local root = rootOf(p)
	return root ~= nil and C.onPad(root.Position, pad)
end

local function shoot(p: Player, s: Session)
	local d = s.data
	local g = C.GUNS[d.gun]
	local z = C.zoneAt(d.range)
	local dice, total = C.roll(rng, g.n)
	local base = g.luck * luckMult(s)
	local luck = total * base
	local pet = newPet(s, z, C.pick(rng, z), C.finish(rng, luck))
	local new = not d.album[z .. "-" .. pet.a .. "-" .. pet.f]
	local speed = if s.passes.FAST then 2 else 1
	local delay = (C.aimTime(g.n) + C.FLY + C.EGG) / speed
	s.busyUntil = os.clock() + delay + C.REVEAL / speed
	ShotEvent:FireClient(p, { dice = dice, base = base, luck = luck, pet = pet, new = new, speed = speed })
	task.delay(delay, function()
		if sessions[p] == s and onPad(p, C.PADS.shoot) then
			d.shots += 1
			addPet(s, pet)
			progress(s, "shots")
			if pet.f >= 3 then
				progress(s, "rares")
			end
			if d.shots >= 15 and not d.favorite then
				d.favorite = true
				p:SetAttribute("AskFavorite", true)
			end
			sync(p, s)
		end
	end)
end

local function train(p: Player, s: Session)
	local d = s.data
	d.range += C.GUNS[d.gun].tr * C.rebirthTrain(d.rebirths)
	d.best = math.max(d.best, d.range)
	progress(s, "trains")
	publish(p, s)
end

-- ---------- Boutique Robux ----------
local function shopItem(kind: string, id: number): any
	for _, x in C.SHOP :: { any } do
		if x.kind == kind and x.id == id and id ~= 0 then
			return x
		end
	end
	return nil
end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who: any, passId: number, bought: boolean)
	local p = who :: Player
	local item, s = shopItem("pass", passId), sessions[p]
	if bought and item and s then
		s.passes[item.key] = true
		vipGlow(p)
		sync(p, s)
		note(p, `{item.icon} {item.name} activé ! Merci ❤️`)
	end
end)
MarketplaceService.ProcessReceipt = function(info: any): Enum.ProductPurchaseDecision
	local p = Players:GetPlayerByUserId(info.PlayerId)
	local s = p and sessions[p]
	local item = shopItem("product", info.ProductId)
	if not p or not s or not item then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local d = s.data
	if d.receipts[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- jamais donné deux fois
	end
	d.receipts[info.PurchaseId] = os.time()
	local ids: { any } = {}
	for id, t in d.receipts do
		table.insert(ids, { id = id, t = t })
	end
	table.sort(ids, function(a: any, b: any)
		return a.t > b.t
	end)
	for i = 51, #ids do
		d.receipts[ids[i].id] = nil
	end
	reward(p, s, if item.minutes then { minutes = item.minutes } else { boost = 900 }, "Merci ❤️")
	save(p)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- ---------- Boss ----------
local bossEnd = 0
local function bossAlive(): boolean
	return BossState:GetAttribute("Alive") == true
end
local function bossOver(won: boolean)
	BossState:SetAttribute("Alive", false)
	for p, s in sessions do
		if won and s.hits >= 5 then
			progress(s, "boss")
			reward(p, s, { minutes = C.BOSS.minutes }, "🎲 Golem battu !")
			reward(p, s, { luck = 300 }, "🎲 Golem battu !")
		elseif not won then
			note(p, "Le Golem de Dés est reparti… il reviendra !")
		end
		s.hits = 0
	end
end
task.spawn(function()
	task.wait(C.BOSS.first)
	while true do
		local n = math.max(1, #Players:GetPlayers())
		BossState:SetAttribute("Max", C.BOSS.hp + C.BOSS.hpPlayer * (n - 1))
		BossState:SetAttribute("Hp", BossState:GetAttribute("Max"))
		BossState:SetAttribute("Start", workspace:GetServerTimeNow())
		BossState:SetAttribute("Alive", true)
		bossEnd = os.clock() + C.BOSS.stay
		for p in sessions do
			note(p, "🎲 Le Golem de Dés attaque ! Touche l'écran pour lui lancer des dés")
		end
		while bossAlive() and os.clock() < bossEnd do
			task.wait(0.2)
		end
		if bossAlive() then
			bossOver(false)
		end
		task.wait(C.BOSS.every)
	end
end)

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

function actions.throw(p, s)
	local root = rootOf(p)
	if not bossAlive() or os.clock() - s.lastThrow < C.BOSS.throw or not root or (root.Position - C.BOSS.pos).Magnitude > 160 then
		return
	end
	s.lastThrow = os.clock()
	s.hits += 1
	local face = rng:NextInteger(1, 6)
	local hurt = if face == 6 then 18 else face
	BossEvent:FireAllClients(p.UserId, face, hurt)
	local hp = (BossState:GetAttribute("Hp") :: number) - hurt
	BossState:SetAttribute("Hp", math.max(0, hp))
	if hp <= 0 then
		bossOver(true)
	end
end

function actions.go(p, s, where)
	local cf = if type(where) == "string" then C.GO[where] else nil
	if cf and p.Character then
		p.Character:PivotTo(cf)
	end
end

function actions.quit(p)
	if p.Character and onPad(p, C.PADS.shoot) then
		p.Character:PivotTo(CFrame.new(C.PADS.shoot + Vector3.new(0, 4, 12)))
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
		if #d.team >= teamSize(s) then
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
	table.clear(s.data.team)
	for _, c in C.bestTeam(s.data.pets, teamSize(s)) do
		table.insert(s.data.team, c.id)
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

function actions.rebirth(p, s)
	local d = s.data
	local cost = C.rebirthCost(d.rebirths)
	if d.cash < cost then
		return
	end
	d.rebirths += 1
	d.cash, d.range, d.gun, d.own = 0, 0, 1, { 1 }
	giveGun(p)
	sync(p, s)
	note(p, `♻️ Renaissance {d.rebirths} ! Argent ×{C.rebirthCash(d.rebirths)}, entraînement ×{C.rebirthTrain(d.rebirths)}`)
end

function actions.spin(p, s)
	local d = s.data
	if s.spinning or os.time() < d.spinAt + C.SPIN_EVERY then
		return
	end
	s.spinning = true
	d.spinAt = os.time()
	local total = 0
	for _, w in C.WHEEL do
		total += w.w
	end
	local x, pick = rng:NextInteger(1, total), 1
	for i, w in C.WHEEL do
		x -= w.w
		if x <= 0 then
			pick = i
			break
		end
	end
	actions.go(p, s, "wheel")
	WheelEvent:FireClient(p, pick)
	sync(p, s)
	task.delay(4.6, function()
		s.spinning = false
		if sessions[p] == s then
			reward(p, s, C.WHEEL[pick], "🎡")
		end
	end)
end

function actions.gift(p, s, i)
	local g = C.GIFTS[i]
	if g and not s.gifts[tostring(i)] and workspace:GetServerTimeNow() - s.joined >= g.at then
		s.gifts[tostring(i)] = true
		reward(p, s, g, "🎁")
	end
end

function actions.daily(p, s)
	local q = s.data.daily
	if q.last == today() then
		return
	end
	q.day = if q.last == today() - 1 then q.day % 7 + 1 else 1
	q.last = today()
	reward(p, s, C.DAILY[q.day], `📅 Jour {q.day} :`)
end

function actions.code(p, s, text)
	local key = if type(text) == "string" then (string.gsub(string.upper(text), "%s", "")) else ""
	local w = C.CODES[key]
	if not w then
		note(p, "Ce code n'existe pas")
	elseif s.data.codes[key] then
		note(p, "Tu as déjà utilisé ce code")
	else
		s.data.codes[key] = true
		reward(p, s, w, "🎟️")
	end
end

function actions.quest(p, s, i)
	local q, x = questDay(s), C.QUESTS[i]
	if x and not q.done[x.key] and (q.count[x.key] or 0) >= x.goal then
		q.done[x.key] = true
		reward(p, s, x, "📋 Défi réussi !")
	end
end

function actions.set(p, s, key)
	if type(key) == "string" and type(s.data.settings[key]) == "boolean" then
		s.data.settings[key] = not s.data.settings[key]
		sync(p, s)
	end
end

function actions.buy(p, _, i)
	local item = (C.SHOP :: { any })[i]
	if not item then
		return
	end
	if item.id == 0 then
		note(p, "🛒 Bientôt disponible !")
	elseif item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(p, item.id)
	else
		MarketplaceService:PromptProductPurchase(p, item.id)
	end
end

ActionEvent.OnServerEvent:Connect(function(p: Player, name: any, arg: any)
	local s = sessions[p]
	if not s or type(name) ~= "string" then
		return
	end
	if type(arg) == "string" then
		if #arg > 24 then return end
	elseif type(arg) == "number" then
		if arg ~= arg or arg % 1 ~= 0 then return end
	elseif arg ~= nil then
		return
	end
	local now = os.clock() -- au plus 15 demandes par seconde et par joueur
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
	local s: Session = {
		data = d, canSave = canSave, inc = 0, lastTap = 0, lastTrain = 0, busyUntil = 0, tokens = 15, lastAct = os.clock(),
		passes = {}, joined = workspace:GetServerTimeNow(), gifts = {}, lastThrow = 0, hits = 0, spinning = false,
	}
	sessions[p] = s
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, n in { "Argent", "Portée" } do
		local v = Instance.new("StringValue")
		v.Name = n
		v.Parent = stats
	end
	stats.Parent = p
	publish(p, s)
	local away = math.clamp(os.time() - d.t, 0, 7200) * C.income(teamPets(d)) * C.rebirthCash(d.rebirths) -- 2 h d'absence payées au maximum
	d.cash += away
	p:SetAttribute("Away", away)
	sync(p, s)
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.3)
		giveGun(p)
		vipGlow(p)
	end)
	giveGun(p)
	for _, item in C.SHOP :: { any } do
		if item.kind == "pass" and item.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(p.UserId, item.id)
			end)
			if ok and owns then
				s.passes[item.key] = true
			end
		end
	end
	if next(s.passes) then
		vipGlow(p)
		sync(p, s)
	end
end

Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
Players.PlayerRemoving:Connect(function(p)
	save(p, true)
	sessions[p] = nil
end)
game:BindToClose(function()
	local left = 0
	for p in sessions do
		left += 1
		task.spawn(function()
			save(p, true)
			left -= 1
		end)
	end
	local limit = os.clock() + 25
	while left > 0 and os.clock() < limit do
		task.wait(0.1)
	end
end)

-- ---------- Personnages de la place ----------
local EMOTES = { dance1 = "507771019", dance2 = "507776043", dance3 = "507777268", wave = "507770239" }
task.spawn(function()
	for _, n in C.NPCS do
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = n.skin, n.skin, n.skin
		desc.TorsoColor, desc.LeftLegColor, desc.RightLegColor = n.shirt, n.pants, n.pants
		local ok, npc: any = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
		end)
		if ok and npc then
			npc.Name = "PNJ"
			local hum = npc:FindFirstChildOfClass("Humanoid") :: Humanoid
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None;
			(npc:FindFirstChild("HumanoidRootPart") :: BasePart).Anchored = true
			npc:PivotTo(CFrame.new(n.pos) * CFrame.Angles(0, math.rad(n.look), 0))
			npc.Parent = World
			if n.say ~= "" then
				local b = Instance.new("BillboardGui")
				b.Size = UDim2.new(7, 0, 1.6, 0)
				b.StudsOffset = Vector3.new(0, 2.6, 0)
				b.MaxDistance = 60
				b.Adornee = npc:FindFirstChild("Head") :: BasePart
				local t = Instance.new("TextLabel")
				t.Size = UDim2.fromScale(1, 1)
				t.BackgroundColor3 = Color3.new(1, 1, 1)
				t.TextColor3 = Color3.fromRGB(20, 35, 28)
				t.Font = Enum.Font.FredokaOne
				t.TextScaled = true
				t.Text = n.say
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0.3, 0)
				c.Parent = t
				t.Parent = b
				b.Parent = npc
			end
			local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
			local anim = Instance.new("Animation")
			anim.AnimationId = "rbxassetid://" .. (EMOTES :: any)[n.anim]
			pcall(function()
				local track = (animator :: Animator):LoadAnimation(anim)
				track.Looped = true
				track:Play()
			end)
		end
	end
end)

-- ---------- Classement mondial ----------
task.spawn(function()
	local board = World:FindFirstChild("Classement", true)
	local gui = board and board:FindFirstChildOfClass("SurfaceGui")
	while gui do
		local rk = ranking
		if rk then
			pcall(function()
				for i, e in rk:GetSortedAsync(false, 8):GetCurrentPage() do
					local ok, name = pcall(function()
						return Players:GetNameFromUserIdAsync(tonumber(e.key) or 0)
					end)
					local l = gui:FindFirstChild("L" .. i) :: TextLabel?
					if l then
						l.Text = `{i}. {if ok then name else "Joueur"} : {C.dist(e.value)}`
					end
				end
			end)
		end
		task.wait(90)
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
			local root = rootOf(p)
			if pay then
				s.data.cash += s.inc * (now - lastPay)
				publish(p, s)
			end
			if root then
				local shooting = C.onPad(root.Position, C.PADS.shoot)
				local training = C.onPad(root.Position, C.PADS.train)
				if (training or (s.passes.AUTO_TRAIN and not shooting)) and now - s.lastTrain >= C.TRAIN_EVERY then
					s.lastTrain = now
					train(p, s)
				end
				if shooting and now >= s.busyUntil then
					shoot(p, s)
				end
				for i, g in C.GEMS do
					if not s.data.gems[tostring(i)] and (root.Position - g).Magnitude < 5 then
						s.data.gems[tostring(i)] = true
						local n = 0
						for _ in s.data.gems do
							n += 1
						end
						reward(p, s, if n == #C.GEMS then { gold = true } else { minutes = C.GEM_MINUTES }, `💎 Gemme {n}/{#C.GEMS} !`)
					end
				end
			end
		end
		if pay then
			lastPay = now
		end
		if now - lastSave > 90 then
			lastSave = now
			for p in sessions do
				task.spawn(function()
					save(p)
				end)
			end
		end
	end
end)
