--!strict
-- Fabrique les animaux en blocs (terrain, œufs, équipe, album).
local C = require(script.Parent:WaitForChild("Config"))
local A = {}

local LOOK: { [number]: Enum.Material } = {
	[2] = Enum.Material.Metal, [3] = Enum.Material.Metal, [4] = Enum.Material.Metal,
	[5] = Enum.Material.Glass, [6] = Enum.Material.Ice, [7] = Enum.Material.Neon, [8] = Enum.Material.SmoothPlastic,
}

-- z = zone, a = animal, f = finition. L'animal regarde vers +Z, les pieds sur origin.
function A.build(z: number, a: number, f: number, origin: CFrame, k: number): Model
	local d: any = C.ZONES[z].pets[a]
	local fin = C.FIN[f]
	local main: Color3 = if f == 1 then d.c[1] else fin.c2
	local second: Color3 = if f == 1 then d.c[2] else fin.c1
	local accent: Color3 = if f == 8 then Color3.fromRGB(255, 201, 51) else d.c[3]
	local dark = Color3.fromRGB(20, 24, 28)
	local m = Instance.new("Model")
	m.Name = d.name
	local function b(x: number, y: number, zz: number, w: number, h: number, l: number, col: Color3, rot: CFrame?)
		local p = Instance.new("Part")
		p.Name = "Bloc"
		p.Anchored = true
		p.CanCollide = false
		p.Size = Vector3.new(w * k, h * k, l * k)
		p.CFrame = origin * CFrame.new(x * k, y * k, zz * k) * (rot or CFrame.new())
		p.Color = col
		p.Material = if f > 1 and (col == main or col == second) then LOOK[f] elseif d.neon and col == accent then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
	end
	local function eyes(x: number, y: number, zz: number)
		for _, s in { -1, 1 } do
			b(s * x, y, zz, 0.4, 0.5, 0.12, Color3.new(1, 1, 1))
			b(s * x, y, zz + 0.05, 0.22, 0.34, 0.12, dark)
		end
	end
	if d.kind == "quad" then
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				b(sx * 0.7, 0.8, sz * 1.2, 0.7, 1.6, 0.7, second)
			end
		end
		b(0, 2.4, 0, 2.2, 1.9, 3.6, main)
		local up = if d.neck then 1.6 else 0
		if d.neck then
			b(0, 4, 1.7, 0.9, 2.6, 0.9, main)
		end
		b(0, 3.7 + up, 2.1, 1.9, 1.8, 1.7, main)
		b(0, 3.3 + up, 3.1, 1.1, 0.8, 0.6, second)
		b(0, 3.6 + up, 3.42, 0.4, 0.25, 0.12, dark)
		eyes(0.55, 4 + up, 2.96)
		for _, s in { -1, 1 } do
			if d.horn then
				b(s * 0.7, 5 + up, 2, 0.3, 1.1, 0.3, accent, CFrame.Angles(0, 0, -s * 0.35))
			elseif d.big then
				b(s * 0.75, 5.1 + up, 2, 0.75, 1.4, 0.25, main)
			else
				b(s * 0.65, 4.8 + up, 2, 0.6, 0.6, 0.3, main)
			end
		end
		b(0, 2.9, -2.4, 0.5, 0.5, 1.6, accent, CFrame.Angles(0.5, 0, 0))
		if d.mane then
			b(0, 3.7, 1.5, 3, 2.9, 0.9, accent)
		end
		if d.hump then
			b(0, 3.8, -0.4, 1.3, 1.1, 1.5, main)
		end
	elseif d.kind == "bird" then
		for _, s in { -1, 1 } do
			b(s * 0.55, 0.3, 0.2, 0.7, 0.6, 1.1, accent)
			b(s * 1.4, 2.3, -0.1, 0.45, 2.1, 1.3, main, CFrame.Angles(0, 0, s * 0.2))
		end
		b(0, 2.1, 0, 2.4, 3, 2, main)
		b(0, 1.9, 0.98, 1.7, 2.3, 0.2, second)
		b(0, 4.2, 0, 1.8, 1.6, 1.7, main)
		b(0, 3.9, 1.15, 0.7, 0.45, 0.8, accent)
		eyes(0.5, 4.4, 0.88)
		if d.crest then
			b(0, 5.2, -0.2, 0.35, 0.8, 1.3, accent)
			b(0, 2.6, -1.5, 1.2, 0.5, 1.6, accent, CFrame.Angles(0.7, 0, 0))
		end
	else -- poisson, orque, baleine
		b(0, 2.6, 0, 2.6, 2.4, 5.4, main)
		b(0, 1.6, 0.2, 2.66, 0.9, 5.1, second)
		b(0, 2.6, -3.3, 1.3, 1.2, 1.6, main)
		b(0, 2.8, -4.4, 3.8, 0.4, 1.2, main)
		b(0, 4.4, -0.3, 0.4, 1.7, 1.2, accent, CFrame.Angles(-0.35, 0, 0))
		for _, s in { -1, 1 } do
			b(s * 1.8, 1.7, 1, 1.4, 0.3, 1.1, main, CFrame.Angles(0, 0, -s * 0.4))
			b(s * 1.32, 3, 1.7, 0.12, 0.6, 1, second)
		end
		eyes(0.8, 2.9, 2.7)
	end
	if d.wings then
		for _, s in { -1, 1 } do
			b(s * 2.2, 3.9, -0.3, 2.8, 0.25, 1.8, accent, CFrame.Angles(0, 0, s * 0.45))
		end
	end
	m.WorldPivot = origin * CFrame.new(0, 2.6 * k, 0)
	return m
end

return A
