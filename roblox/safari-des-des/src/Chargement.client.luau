-- Chargement (LocalScript dans ReplicatedFirst) : joli écran de chargement
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.new(1, 1, 1)
bg.Parent = gui
local grad = Instance.new("UIGradient")
grad.Color = ColorSequence.new(Color3.fromRGB(15, 107, 70), Color3.fromRGB(90, 200, 110))
grad.Rotation = 35
grad.Parent = bg

local function text(str, size, pos, color)
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = pos
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = str
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Parent = bg
	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Parent = t
	return t
end

local title = text("🎲 SAFARI DES DÉS 🎲", UDim2.fromScale(0.8, 0.16), UDim2.fromScale(0.5, 0.34), Color3.fromRGB(255, 220, 60))
text("Tire • Lance les dés • Attrape des animaux", UDim2.fromScale(0.7, 0.06), UDim2.fromScale(0.5, 0.47))
local tip = text("", UDim2.fromScale(0.7, 0.05), UDim2.fromScale(0.5, 0.78))
local barBack = Instance.new("Frame")
barBack.Size = UDim2.fromScale(0.5, 0.035)
barBack.Position = UDim2.fromScale(0.5, 0.66)
barBack.AnchorPoint = Vector2.new(0.5, 0.5)
barBack.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
barBack.Parent = bg
Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)
local bar = Instance.new("Frame")
bar.Size = UDim2.fromScale(0, 1)
bar.BackgroundColor3 = Color3.fromRGB(255, 220, 60)
bar.Parent = barBack
Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

gui.Parent = player:WaitForChild("PlayerGui")


local tips = {
	"Astuce : les faces des dés se multiplient, vise les 6 !",
	"Astuce : une meilleure arme lance plus de dés",
	"Astuce : tes animaux gagnent de l'argent même quand tu n'es pas là",
	"Astuce : 10 gemmes 💎 sont cachées sur la place…",
	"Astuce : la roue est gratuite toutes les 15 minutes 🎡",
	"Astuce : attaque le Golem de Dés avec les autres joueurs",
}
local done = false
task.spawn(function()
	local i = math.random(#tips)
	while not done do
		tip.Text = tips[i]
		i = i % #tips + 1
		task.wait(2.2)
	end
end)
task.spawn(function()
	local t = 0
	while not done do
		t += 0.05
		title.Rotation = math.sin(t * 3) * 3
		task.wait(0.03)
	end
end)

local start = os.clock()
TweenService:Create(bar, TweenInfo.new(4, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(0.9, 1) }):Play()
if not game:IsLoaded() then
	game.Loaded:Wait()
end
ReplicatedStorage:WaitForChild("Remotes", 30)
workspace:WaitForChild("Carte", 30)
while os.clock() - start < 2.5 do
	task.wait(0.1)
end
TweenService:Create(bar, TweenInfo.new(0.4), { Size = UDim2.fromScale(1, 1) }):Play()
task.wait(0.5)
done = true
local fade = TweenInfo.new(0.6)
TweenService:Create(bg, fade, { BackgroundTransparency = 1 }):Play()
for _, d in ipairs(bg:GetDescendants()) do
	if d:IsA("TextLabel") then
		TweenService:Create(d, fade, { TextTransparency = 1 }):Play()
	elseif d:IsA("UIStroke") then
		TweenService:Create(d, fade, { Transparency = 1 }):Play()
	elseif d:IsA("Frame") then
		TweenService:Create(d, fade, { BackgroundTransparency = 1 }):Play()
	end
end
task.wait(0.7)
gui:Destroy()
