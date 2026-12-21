--!strict
-- RÈGLES DU JEU : change les chiffres ici, tout le reste suit.
local C = {}

-- z = zone, a = animal dans la zone, f = finition
export type Pet = { id: number, z: number, a: number, f: number }

-- n = nombre de dés, luck = chance de base, tr = mètres gagnés par tir d'entraînement
C.GUNS = {
	{ name = "Petit pistolet", n = 1, luck = 1, tr = 1, cost = 0, len = 1, a = Color3.fromRGB(138, 90, 52), b = Color3.fromRGB(92, 102, 112) },
	{ name = "Carabine bleue", n = 2, luck = 1, tr = 4, cost = 400, len = 1.5, a = Color3.fromRGB(47, 111, 208), b = Color3.fromRGB(223, 232, 242) },
	{ name = "Pompe rouge", n = 3, luck = 1, tr = 15, cost = 2e4, len = 1.6, a = Color3.fromRGB(216, 37, 63), b = Color3.fromRGB(255, 243, 224) },
	{ name = "Sniper de glace", n = 4, luck = 1, tr = 60, cost = 1.5e6, len = 2.3, a = Color3.fromRGB(88, 191, 242), b = Color3.fromRGB(242, 251, 255) },
	{ name = "Sniper rubis", n = 5, luck = 2, tr = 250, cost = 1.5e8, len = 2.4, a = Color3.fromRGB(168, 15, 47), b = Color3.fromRGB(255, 201, 51) },
	{ name = "Canon jade", n = 6, luck = 3, tr = 1200, cost = 2e10, len = 2.6, a = Color3.fromRGB(28, 127, 90), b = Color3.fromRGB(255, 201, 51) },
	{ name = "Rayon cosmique", n = 8, luck = 5, tr = 6000, cost = 3e11, len = 3, a = Color3.fromRGB(23, 25, 28), b = Color3.fromRGB(255, 201, 51) },
}

-- at = portée nécessaire (m), base = argent de la zone
-- pets : val = valeur, w = chance de le viser, c = couleurs { principale, secondaire, détail }
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
C.ZONES = {
	{ name = "Prairie", at = 0, base = 1, pets = {
		{ name = "Poule", kind = "bird", val = 2, w = 60, crest = true, c = { rgb(255, 250, 240), rgb(240, 225, 200), rgb(230, 60, 50) } },
		{ name = "Vache", kind = "quad", val = 4, w = 30, c = { rgb(250, 250, 250), rgb(60, 50, 50), rgb(60, 50, 50) } },
		{ name = "Renard", kind = "quad", val = 8, w = 10, big = true, c = { rgb(240, 120, 40), rgb(255, 245, 230), rgb(255, 245, 230) } },
	} },
	{ name = "Désert", at = 100, base = 6, pets = {
		{ name = "Fennec", kind = "quad", val = 2, w = 60, big = true, c = { rgb(240, 205, 150), rgb(255, 240, 215), rgb(120, 85, 60) } },
		{ name = "Chameau", kind = "quad", val = 4, w = 30, neck = true, hump = true, c = { rgb(205, 150, 90), rgb(170, 115, 65), rgb(110, 70, 40) } },
		{ name = "Lion", kind = "quad", val = 8, w = 10, mane = true, c = { rgb(245, 190, 90), rgb(255, 225, 160), rgb(165, 85, 30) } },
	} },
	{ name = "Glacier", at = 500, base = 40, pets = {
		{ name = "Pingouin", kind = "bird", val = 2, w = 60, c = { rgb(35, 45, 75), rgb(255, 255, 255), rgb(255, 170, 40) } },
		{ name = "Ours polaire", kind = "quad", val = 4, w = 30, c = { rgb(248, 252, 255), rgb(215, 230, 240), rgb(248, 252, 255) } },
		{ name = "Orque", kind = "fish", val = 8, w = 10, c = { rgb(25, 30, 45), rgb(255, 255, 255), rgb(25, 30, 45) } },
	} },
	{ name = "Volcan", at = 2500, base = 300, pets = {
		{ name = "Salamandre", kind = "quad", val = 2, w = 60, neon = true, c = { rgb(45, 35, 40), rgb(230, 80, 30), rgb(255, 170, 40) } },
		{ name = "Phénix", kind = "bird", val = 4, w = 30, crest = true, wings = true, neon = true, c = { rgb(225, 55, 30), rgb(255, 190, 60), rgb(255, 150, 30) } },
		{ name = "Dragon", kind = "quad", val = 8, w = 10, neck = true, horn = true, wings = true, c = { rgb(170, 25, 35), rgb(250, 190, 90), rgb(60, 20, 30) } },
	} },
	{ name = "Néon", at = 12000, base = 2500, pets = {
		{ name = "Chat néon", kind = "quad", val = 2, w = 60, neon = true, c = { rgb(30, 40, 95), rgb(70, 235, 220), rgb(255, 63, 164) } },
		{ name = "Paon néon", kind = "bird", val = 4, w = 30, crest = true, wings = true, neon = true, c = { rgb(20, 90, 150), rgb(255, 63, 164), rgb(40, 224, 208) } },
		{ name = "Requin néon", kind = "fish", val = 8, w = 10, neon = true, c = { rgb(35, 60, 150), rgb(70, 235, 220), rgb(255, 63, 164) } },
	} },
	{ name = "Espace", at = 60000, base = 20000, pets = {
		{ name = "Alien", kind = "bird", val = 2, w = 60, neon = true, c = { rgb(120, 225, 110), rgb(215, 255, 190), rgb(70, 235, 220) } },
		{ name = "Licorne", kind = "quad", val = 4, w = 30, neck = true, horn = true, mane = false, neon = true, c = { rgb(245, 240, 255), rgb(200, 185, 245), rgb(255, 201, 51) } },
		{ name = "Baleine", kind = "fish", val = 8, w = 10, wings = true, neon = true, c = { rgb(50, 60, 130), rgb(190, 205, 255), rgb(255, 201, 51) } },
	} },
}

-- odds = 1 dans…, mul = bonus d'argent, c1 et c2 = couleurs du dégradé
C.FIN = {
	{ name = "Classique", odds = 1, mul = 1, c1 = rgb(255, 255, 255), c2 = rgb(240, 238, 228), dark = false },
	{ name = "Bronze", odds = 8, mul = 3, c1 = rgb(240, 178, 122), c2 = rgb(181, 106, 51), dark = false },
	{ name = "Argent", odds = 50, mul = 8, c1 = rgb(255, 255, 255), c2 = rgb(160, 174, 184), dark = false },
	{ name = "Or", odds = 400, mul = 25, c1 = rgb(255, 241, 168), c2 = rgb(242, 178, 0), dark = false },
	{ name = "Rubis", odds = 4000, mul = 90, c1 = rgb(255, 107, 129), c2 = rgb(170, 10, 40), dark = true },
	{ name = "Diamant", odds = 5e4, mul = 350, c1 = rgb(235, 253, 255), c2 = rgb(76, 196, 238), dark = false },
	{ name = "Galaxie", odds = 1e6, mul = 1500, c1 = rgb(11, 42, 91), c2 = rgb(190, 55, 125), dark = true },
	{ name = "Légende noire", odds = 2.5e7, mul = 8000, c1 = rgb(60, 60, 60), c2 = rgb(5, 5, 5), dark = true },
}

---------------------------------------------------------------------
-- 💰 BOUTIQUE ROBUX : crée chaque objet sur create.roblox.com (Monetization),
-- puis colle son ID à la place du 0. Tant que c'est 0, le bouton dit « Bientôt ».
---------------------------------------------------------------------
C.SHOP = {
	{ kind = "pass", key = "DOUBLE_CASH", id = 0, price = 99, icon = "💎", name = "Argent x2", desc = "Tout ton argent doublé pour toujours" },
	{ kind = "pass", key = "LUCKY", id = 0, price = 149, icon = "🍀", name = "Chance x2", desc = "Ta chance aux dés est doublée" },
	{ kind = "pass", key = "FAST", id = 0, price = 99, icon = "⚡", name = "Tir rapide", desc = "Tu tires 2 fois plus vite" },
	{ kind = "pass", key = "TEAM_SLOTS", id = 0, price = 129, icon = "🐾", name = "+2 animaux", desc = "7 animaux dans ton équipe au lieu de 5" },
	{ kind = "pass", key = "AUTO_TRAIN", id = 0, price = 149, icon = "🤖", name = "Entraînement partout", desc = "Ta portée monte même quand tu marches" },
	{ kind = "pass", key = "VIP", id = 0, price = 199, icon = "👑", name = "VIP", desc = "+50 % d'argent et des étincelles dorées" },
	{ kind = "product", key = "CASH_S", id = 0, price = 25, icon = "💵", name = "Sac d'argent", desc = "30 minutes de gains d'un coup", minutes = 30 },
	{ kind = "product", key = "CASH_M", id = 0, price = 99, icon = "💰", name = "Coffre d'argent", desc = "3 heures de gains d'un coup", minutes = 180 },
	{ kind = "product", key = "BOOST", id = 0, price = 49, icon = "🚀", name = "Boost x3", desc = "Argent x3 pendant 15 minutes" },
}

-- ♻️ Renaissance : on repart de zéro (argent, portée, armes) mais on garde ses animaux
function C.rebirthCost(n: number): number
	return 2e6 * 12 ^ n
end
function C.rebirthCash(n: number): number
	return 1 + n * 0.5
end
function C.rebirthTrain(n: number): number
	return 1 + n
end
function C.rebirthLuck(n: number): number
	return 1 + n * 0.25
end

-- 🎡 Roue de la chance (gratuite). minutes = minutes de gains
C.SPIN_EVERY = 900
C.WHEEL = {
	{ label = "2 min de gains", w = 28, minutes = 2 },
	{ label = "5 min de gains", w = 20, minutes = 5 },
	{ label = "Chance x2 (3 min)", w = 14, luck = 180 },
	{ label = "10 min de gains", w = 12, minutes = 10 },
	{ label = "Argent x3 (3 min)", w = 10, boost = 180 },
	{ label = "3 min de gains", w = 8, minutes = 3 },
	{ label = "30 min de gains", w = 6, minutes = 30 },
	{ label = "Animal en or", w = 2, gold = true },
} :: { { [string]: any } }

-- 🎁 Cadeaux de temps de jeu (at = secondes en jeu)
C.GIFTS = {
	{ at = 120, minutes = 3 }, { at = 300, minutes = 5 }, { at = 600, luck = 300 }, { at = 1200, minutes = 15 },
	{ at = 1800, boost = 300 }, { at = 2700, minutes = 40 }, { at = 3600, gold = true },
} :: { { [string]: any } }

-- 📅 Récompense des 7 jours
C.DAILY = {
	{ minutes = 5 }, { minutes = 10 }, { luck = 600 }, { minutes = 20 }, { boost = 600 }, { minutes = 45 }, { gold = true },
} :: { { [string]: any } }

-- 🎟️ Codes à donner dans tes vidéos
C.CODES = {
	SAFARI = { minutes = 10 }, DES = { luck = 600 }, ROBLOX = { boost = 300 },
} :: { [string]: { [string]: any } }

-- 📋 Défis du jour
C.QUESTS = {
	{ key = "shots", name = "Tire 25 fois", goal = 25, minutes = 10 },
	{ key = "trains", name = "Entraîne-toi 200 fois", goal = 200, minutes = 10 },
	{ key = "rares", name = "Gagne 3 animaux argent ou mieux", goal = 3, luck = 300 },
	{ key = "boss", name = "Bats le Golem de Dés", goal = 1, boost = 300 },
} :: { { [string]: any } }

-- Texte d'une récompense
function C.rewardText(w: { [string]: any }): string
	if w.minutes then
		return if w.minutes >= 60 then `{w.minutes // 60} h de gains` else `{w.minutes} min de gains`
	elseif w.luck then
		return `🍀 Chance x2 ({w.luck // 60} min)`
	elseif w.boost then
		return `🚀 Argent x3 ({w.boost // 60} min)`
	end
	return "🌟 Animal en or"
end

-- 🎲 Le Golem de Dés : tout le monde lui lance des dés
C.BOSS = { first = 150, every = 420, stay = 80, hp = 220, hpPlayer = 160, throw = 0.3, minutes = 8, pos = Vector3.new(0, 0, -44) }

-- 💎 Gemmes cachées sur la place (posées par build.luau, même ordre)
C.GEMS = {
	Vector3.new(-36, 2, 88), Vector3.new(36, 2, 88), Vector3.new(-33, 2, -11), Vector3.new(33, 2, -11), Vector3.new(20, 2, 1),
	Vector3.new(-38, 2, 34), Vector3.new(38, 2, 34), Vector3.new(0, 5, 84), Vector3.new(-26, 2, 72), Vector3.new(26, 2, 72),
}
C.GEM_MINUTES = 3

-- 🕺 Personnages de la place : say = bulle, anim = dance ou wave
C.NPCS = {
	{ pos = Vector3.new(-6, 4, 82), look = 0, anim = "dance1", shirt = Color3.fromRGB(216, 37, 63), pants = Color3.fromRGB(35, 45, 75), skin = Color3.fromRGB(234, 184, 146), say = "On danse !" },
	{ pos = Vector3.new(0, 4, 84), look = 0, anim = "dance2", shirt = Color3.fromRGB(255, 201, 51), pants = Color3.fromRGB(60, 40, 40), skin = Color3.fromRGB(141, 85, 54), say = "" },
	{ pos = Vector3.new(6, 4, 82), look = 0, anim = "dance3", shirt = Color3.fromRGB(47, 111, 208), pants = Color3.fromRGB(240, 240, 240), skin = Color3.fromRGB(255, 219, 172), say = "Trop fort !" },
	{ pos = Vector3.new(9, 3, 10), look = 90, anim = "wave", shirt = Color3.fromRGB(28, 127, 90), pants = Color3.fromRGB(90, 60, 40), skin = Color3.fromRGB(198, 134, 66), say = "Une meilleure arme = plus de dés !" },
	{ pos = Vector3.new(-10, 3, 16), look = -90, anim = "wave", shirt = Color3.fromRGB(47, 111, 208), pants = Color3.fromRGB(35, 45, 75), skin = Color3.fromRGB(234, 184, 146), say = "Entraîne-toi pour tirer plus loin !" },
}

C.TEAM = 5 -- animaux qui rapportent de l'argent en même temps
C.CAP = 24 -- animaux gardés au maximum
C.SELL = 30 -- un animal se vend 30 secondes de son revenu
C.TRAIN_EVERY = 0.45 -- secondes entre deux tirs d'entraînement
C.FLY = 0.95 -- durée du vol de la balle
C.EGG = 0.8 -- durée où l'œuf tremble
C.REVEAL = 1.9 -- durée d'affichage de l'animal gagné

-- Repères du terrain (en studs). Doivent rester d'accord avec la carte.
C.PADS = {
	train = Vector3.new(-20, 0, 14),
	shoot = Vector3.new(0, 0, -4),
	shop = Vector3.new(20, 0, 14),
}
C.PAD_HALF = 5
C.GO = { -- où les boutons « Aller » te déposent
	train = CFrame.new(-20, 4, 16), shoot = CFrame.new(0, 4, -4), boss = CFrame.new(0, 4, 6), wheel = CFrame.lookAt(Vector3.new(-20, 4, 34), Vector3.new(-34, 4, 34)), spawn = CFrame.new(0, 4, 50),
} :: { [string]: CFrame }
C.LANE_START = -24
C.ZONE_LEN = 90

function C.aimTime(n: number): number
	return 1.8 + n * 0.22
end

function C.onPad(pos: Vector3, pad: Vector3): boolean
	return math.max(math.abs(pos.X - pad.X), math.abs(pos.Z - pad.Z)) < C.PAD_HALF
end

-- Lance n dés : la chance est le produit des faces (6 × 6 × 5 × 4 = 720).
function C.roll(rng: Random, n: number): ({ number }, number)
	local dice, total = {}, 1
	for i = 1, n do
		dice[i] = rng:NextInteger(1, 6)
		total *= dice[i]
	end
	return dice, total
end

-- Choisit l'animal visé dans la zone, selon son poids w.
function C.pick(rng: Random, z: number): number
	local x = rng:NextInteger(1, 100)
	for a, p in C.ZONES[z].pets do
		x -= p.w
		if x <= 0 then
			return a
		end
	end
	return 1
end

function C.finish(rng: Random, luck: number): number
	for f = #C.FIN, 2, -1 do
		if rng:NextNumber() < luck / C.FIN[f].odds then
			return f
		end
	end
	return 1
end

function C.worth(p: Pet): number
	return C.ZONES[p.z].base * C.ZONES[p.z].pets[p.a].val * C.FIN[p.f].mul
end

function C.petName(p: Pet): string
	local n = C.ZONES[p.z].pets[p.a].name
	return if p.f == 1 then n else n .. " " .. C.FIN[p.f].name:lower()
end

function C.income(team: { Pet }): number
	local sum = 0
	for _, p in team do
		sum += C.worth(p)
	end
	return sum
end

function C.bestTeam(pets: { Pet }, size: number): { Pet }
	local a = table.clone(pets)
	table.sort(a, function(x, y)
		return C.worth(x) > C.worth(y)
	end)
	while #a > size do
		table.remove(a)
	end
	return a
end

function C.zoneAt(range: number): number
	local z = 1
	while C.ZONES[z + 1] and range >= C.ZONES[z + 1].at do
		z += 1
	end
	return z
end

-- Position Z du drapeau de portée
function C.spot(range: number): number
	local z = C.zoneAt(range)
	local a = C.ZONES[z].at
	local b = if C.ZONES[z + 1] then C.ZONES[z + 1].at else a * 5
	return C.LANE_START - C.ZONE_LEN * (z - 1 + math.min(1, (range - a) / (b - a)))
end

local function decimals(n: number, d: number): string
	local s = string.format("%." .. d .. "f", n)
	if d > 0 then
		s = s:gsub("0+$", ""):gsub("%.$", "")
	end
	return (s:gsub("%.", ","))
end

function C.fmt(n: number): string
	for _, u in { { 1e15, " P" }, { 1e12, " T" }, { 1e9, " Md" }, { 1e6, " M" } } :: { { any } } do
		if n >= u[1] then
			return decimals(n / u[1], if n / u[1] < 10 then 2 else 1) .. u[2]
		end
	end
	if n >= 1e4 then
		return decimals(n / 1e3, 1) .. " k"
	end
	return tostring(math.floor(n))
end

function C.dist(m: number): string
	return if m < 1000 then math.floor(m) .. " m" else decimals(m / 1000, 2) .. " km"
end

return C
