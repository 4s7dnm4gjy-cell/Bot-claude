local R=require("@lune/roblox") local fs=require("@lune/fs") local luau=require("@lune/luau") local task=require("@lune/task") local serde=require("@lune/serde")
local RAW={LocalTransparencyModifier=1,AssemblyLinearVelocity=1,AssemblyAngularVelocity=1,CurrentCamera=1,ViewportSize=1,Position3=1,Character=1,LocalPlayer=1,UserId=1,Part0=1,Part1=1}
local SIG={Activated=1,OnClientEvent=1,OnServerEvent=1,PlayerAdded=1,PlayerRemoving=1,CharacterAdded=1,InputBegan=1,Heartbeat=1}
local isW={} setmetatable(isW,{__mode="k"}) local wrap local M={} local mt={}
local function signal() local l={} return {Connect=function(_,f) table.insert(l,f) return {} end,fire=function(...) for _,f in l do task.spawn(f,...) end end} end
local function D(w) return isW[w] end
mt.__index=function(w,k) local d=D(w) if M[k] then return M[k] end
 if SIG[k] then d.sig[k]=d.sig[k] or signal() return d.sig[k] end
 if k=="Parent" then return d.parent end if d.raw[k]~=nil then return d.raw[k] end if k=="ClassName" then return d.real.ClassName end
 for _,c in d.kids do if c.Name==k then return c end end if RAW[k] then return nil end
 if k=="Position" and d.real:IsA("BasePart") then return d.real.CFrame.Position end return d.real[k] end
mt.__newindex=function(w,k,v) local d=D(w)
 if k=="Parent" then if d.dead and v then error("Parent verrouillé : objet détruit "..w.Name) end if d.parent then local t=D(d.parent).kids table.remove(t,table.find(t,w)) end d.parent=v if v then table.insert(D(v).kids,w) end return end
 if RAW[k] then d.raw[k]=v return end if k=="Position" and d.real:IsA("BasePart") then d.real.CFrame=R.CFrame.new(v.X,v.Y,v.Z) return end
 if k=="CFrame" and d.real.ClassName=="Camera" then d.raw[k]=v return end
 d.real[k]=v local _=d.real[k] end
wrap=function(real) local w=setmetatable({},mt) isW[w]={real=real,kids={},sig={},raw={},attr={}} return w end
local function tree(real,parent) local w=wrap(real) for _,c in real:GetChildren() do tree(c,w) end if parent then w.Parent=parent end return w end
function M.FindFirstChild(w,n) for _,c in D(w).kids do if c.Name==n then return c end end return nil end
function M.FindFirstChildOfClass(w,n) for _,c in D(w).kids do if c.ClassName==n then return c end end return nil end
function M.WaitForChild(w,n) return M.FindFirstChild(w,n) or error("WaitForChild introuvable : "..n) end
function M.GetChildren(w) return table.clone(D(w).kids) end
function M.GetDescendants(w,o) o=o or {} for _,c in D(w).kids do table.insert(o,c) M.GetDescendants(c,o) end return o end
function M.IsA(w,c) return D(w).real:IsA(c) end
function M.Destroy(w) w.Parent=nil D(w).dead=true for _,c in M.GetChildren(w) do c:Destroy() end end
function M.ClearAllChildren(w) for _,c in M.GetChildren(w) do c:Destroy() end end
function M.Clone(w) local n=wrap(D(w).real:Clone()) for _,c in D(w).kids do M.Clone(c).Parent=n end return n end
function M.SetAttribute(w,k,v) local d=D(w) if d.attr[k]==v then return end d.attr[k]=v if d.sig["@"..k] then d.sig["@"..k].fire() end end
function M.GetAttribute(w,k) return D(w).attr[k] end
function M.GetAttributeChangedSignal(w,k) local d=D(w) d.sig["@"..k]=d.sig["@"..k] or signal() return d.sig["@"..k] end
function M.GetPivot(w) if D(w).real:IsA("BasePart") then return D(w).real.CFrame end if D(w).piv then return D(w).piv end
 local ok,v=pcall(function() return D(w).real.WorldPivot end) if ok and v then return v end
 local lo,hi=R.Vector3.new(1e9,1e9,1e9),R.Vector3.new(-1e9,-1e9,-1e9) for _,p in M.GetDescendants(w) do if p:IsA("BasePart") then local c=p.CFrame.Position lo=lo:Min(c-p.Size/2) hi=hi:Max(c+p.Size/2) end end D(w).piv=R.CFrame.new((lo+hi)/2) return D(w).piv end
function M.PivotTo(w,cf) local o=M.GetPivot(w):Inverse() for _,p in M.GetDescendants(w) do if p:IsA("BasePart") then p.CFrame=cf*(o*p.CFrame) end end if w:IsA("Model") then D(w).piv=cf end end
function M.Play() end
local function copy(v) if type(v)=="table" and not isW[v] then local o={} for k,x in v do o[k]=copy(x) end return o end return v end
-- jeu
local g=R.deserializePlace(fs.readFile("SafariDesDes.rbxl")) local svc={}
for _,s in g:GetChildren() do svc[s.ClassName]=tree(s) end
for _,n in {"SoundService","StarterGui","Players"} do svc[n]=svc[n] or wrap(R.Instance.new("Folder")) end
local cam=wrap(R.Instance.new("Camera")) cam.ViewportSize=R.Vector2.new(390,760) svc.Workspace.CurrentCamera=cam
local Pl=wrap(R.Instance.new("Folder")) svc.Players=Pl local saved={}
svc.StarterGui={SetCoreGuiEnabled=function() end} svc.Debris={AddItem=function(_,x,t) task.delay(t,function() x:Destroy() end) end}
svc.TweenService={Create=function(_,x,_,goal) return {Play=function() for k,v in goal do x[k]=v end end} end}
local steps={} local HB=signal() svc.RunService={Heartbeat=HB,BindToRenderStep=function(_,n,_,f) assert(not steps[n],"déjà lié") steps[n]=f end,UnbindFromRenderStep=function(_,n) steps[n]=nil end}
local IB=signal() svc.UserInputService={InputBegan=IB}
svc.DataStoreService={GetDataStore=function() return {GetAsync=function(_,k) return saved[k] and serde.decode("json",saved[k]) end,SetAsync=function(_,k,v) saved[k]=serde.encode("json",v) end} end}
local St,Sh,Ac=svc.ReplicatedStorage.Remotes.State,svc.ReplicatedStorage.Remotes.Shot,svc.ReplicatedStorage.Remotes.Action
local shots=0 local lastShot
M.FireClient=function(w,p,...) local a=copy({...}) if w==Sh then shots+=1 lastShot=a[1] end task.delay(.03,function() w.OnClientEvent.fire(table.unpack(a)) end) end
local player=wrap(R.Instance.new("Folder")) player.Name="Joueur" player.UserId=1 local pg=wrap(R.Instance.new("Folder")) pg.Name="PlayerGui" pg.Parent=player
M.FireServer=function(w,...) local a={...} task.delay(.03,function() w.OnServerEvent.fire(player,table.unpack(a)) end) end
Pl.LocalPlayer=player M.GetPlayers=function() return {} end
local char=wrap(R.Instance.new("Model")) local root=wrap(R.Instance.new("Part")) root.Name="HumanoidRootPart" root.CFrame=R.CFrame.new(0,3,32) root.Parent=char char.Parent=svc.Workspace player.Character=char
local bad=0
local env env={game={GetService=function(_,n) return svc[n] or error("service "..n) end,BindToClose=function() end},workspace=svc.Workspace,Instance={new=function(c,p) local w=wrap(R.Instance.new(c)) if p then w.Parent=p end return w end},
 task=task,Random={new=function() return {NextInteger=function(_,a,b) return math.random(a,b) end,NextNumber=function(_,a,b) return (a or 0)+math.random()*((b or 1)-(a or 0)) end} end},TweenInfo={new=function() return {} end},warn=function(...) print("WARN",...) bad+=1 end}
for _,n in {"Vector3","Vector2","CFrame","Color3","ColorSequence","ColorSequenceKeypoint","UDim","UDim2","Enum","NumberSequence"} do env[n]=R[n] end
local function LA(a,b) local z=(a-b).Unit local x=R.Vector3.new(0,1,0):Cross(z).Unit local y=z:Cross(x) return R.CFrame.new(a.X,a.Y,a.Z,x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z) end
env.CFrame=setmetatable({lookAt=LA},{__index=R.CFrame}) local mods={} env.require=function(m) if not mods[m] then local e=table.clone(env) e.script=m mods[m]=luau.load(m.Source,{environment=e,debugName=m.Name})() end return mods[m] end
Pl.PlayerAdded.fire() -- crée le signal
local function run(s) local e=table.clone(env) e.script=s luau.load(s.Source,{environment=e,debugName=s.Name})() end
run(svc.ServerScriptService.Serveur) player.Parent=Pl Pl.PlayerAdded.fire(player) task.wait(.1) run(svc.StarterPlayer.StarterPlayerScripts.Client)
task.spawn(function() while true do task.wait(1/30) HB.fire(1/30) for _,f in steps do f() end end end)
local C=env.require(svc.ReplicatedStorage.Config)
-- photo de l'écran
local function val(v) local t=typeof(v) if t=="UDim2" then return {v.X.Scale,v.X.Offset,v.Y.Scale,v.Y.Offset} elseif t=="Color3" then return "#"..v:ToHex() elseif t=="Vector2" then return {v.X,v.Y} elseif t=="UDim" then return {v.Scale,v.Offset} elseif t=="EnumItem" then return v.Name elseif t=="ColorSequence" then return {"#"..v.Keypoints[1].Value:ToHex(),"#"..v.Keypoints[#v.Keypoints].Value:ToHex()} elseif t=="CFrame" then return {v:GetComponents()} elseif t=="Vector3" then return {v.X,v.Y,v.Z} end return v end
local K={"Name","Size","Position","AnchorPoint","Visible","Enabled","BackgroundColor3","BackgroundTransparency","Text","TextSize","TextColor3","TextScaled","TextXAlignment","TextWrapped","TextTransparency","CornerRadius","Thickness","Color","ApplyStrokeMode","AspectRatio","MaxSize","Padding","PaddingLeft","PaddingRight","PaddingTop","PaddingBottom","CellSize","CellPadding","FillDirection","HorizontalAlignment","AutomaticSize","LayoutOrder","ZIndex","Rotation","Scale","CFrame","DisplayOrder"}
local function dump(w) local o={C=w.ClassName,k={}} for _,k in K do local ok,v=pcall(function() return D(w).raw[k] or D(w).real[k] end) if ok and v~=nil and typeof(v)~="Instance" then o[k]=val(v) end end for _,c in D(w).kids do table.insert(o.k,dump(c)) end return o end
local n=0 local function shot(name) local world={} local wk=svc.Workspace for _,p in wk:GetDescendants() do if p:IsA("BasePart") and p.Transparency<1 and (p.LocalTransparencyModifier or 0)<1 then local mesh=p:FindFirstChildOfClass("SpecialMesh") table.insert(world,{m=val(p.CFrame),s=val(p.Size),c=p.Color:ToHex(),b=mesh~=nil,cyl=p.ClassName=="Part" and p.Shape==R.Enum.PartType.Cylinder}) end end
 local cf=cam.CFrame if cam.CameraType~=R.Enum.CameraType.Scriptable then local q=root.CFrame.Position cf=LA(q+R.Vector3.new(0,9,17),q+R.Vector3.new(0,2,0)) end
 fs.writeFile("shot_"..name..".json",serde.encode("json",{ui=dump(pg),world=world,cam=val(cf),fov=cam.FieldOfView})) end
local function click(t) for _,x in pg:GetDescendants() do if x.ClassName=="TextButton" and string.find(x.Text,t,1,true) then x.Activated.fire() return end end error("bouton introuvable : "..t) end
local function go(x,z) root.CFrame=R.CFrame.new(x,3,z) end local function A(k) return player:GetAttribute(k) end
local function check(n,b) print((b and "OK   " or "ECHEC ")..n) if not b then bad+=1 end end
task.wait(.6) shot("1_depart")
check("arme en main",char:FindFirstChild("Arme")~=nil)
go(-20,14) task.wait(1.5) local r=A("Range") check("entrainement automatique "..r,r>=3)
IB.fire({UserInputType=R.Enum.UserInputType.Touch,KeyCode=R.Enum.KeyCode.Unknown},false) for i=1,30 do Ac:FireServer("tap") end task.wait(.05) shot("2_entrainement") task.wait(.2) check("triche au clic bloquee "..A("Range"),A("Range")-r<=4)
go(0,-4) task.wait(1.2) shot("3_des") task.wait(2.1) shot("4_oeuf") task.wait(1) shot("5_animal")
check("tir : animal gagne, revenu "..A("Income"),A("Income")>0) check("chance = produit",(function() local q=1 for _,x in lastShot.dice do q*=x end return q*lastShot.base==lastShot.luck end)())
local s0=shots task.wait(2.2) check("tir suivant automatique",shots>s0)
click("Quitter le tir") task.wait(.3) check("quitter remet la camera",cam.CameraType==R.Enum.CameraType.Custom) check("sorti du carre",root.CFrame.Position.Z>4)
local cash=A("Cash") Ac:FireServer("gun",7) Ac:FireServer("gun","x") Ac:FireServer("gun",0/0) Ac:FireServer("toggle",999) Ac:FireServer("n'importe quoi") task.wait(.2)
check("arme trop chere refusee",char:FindFirstChild("Arme").ToolTip==C.GUNS[1].name)
go(20,14) task.wait(.3) shot("6_armes")
Pl.PlayerRemoving.fire(player) task.wait(.2) local d=serde.decode("json",saved.p1) check("sauvegarde ecrite, animaux "..#d.pets,#d.pets>=1)
-- partie avancée rechargée
d.cash=5e6 d.range=3000 d.gun=1 d.t=os.time()-600 d.pets={} d.team={} d.album={} d.nextId=100 for i=1,24 do table.insert(d.pets,{id=i,z=(i-1)%6+1,a=(i-1)//6%3+1,f=(i*5)%8+1}) d.album[((i-1)%6+1).."-"..((i-1)//6%3+1).."-"..((i*5)%8+1)]=true end d.team={1,2,3,4,5} saved.p1=serde.encode("json",d)
click("Fermer") go(0,32) for _,k in {"leaderstats"} do player:FindFirstChild(k):Destroy() end Pl.PlayerAdded.fire(player) task.wait(.4)
check("argent d'absence "..C.fmt(A("Cash")),A("Cash")>5e6)
click("Armes") task.wait(.1) click("1,5 M $") task.wait(.2) check("achat de l'arme",char:FindFirstChild("Arme").ToolTip==C.GUNS[4].name)
click("Fermer") click("Équipe") task.wait(.1) local i0=A("Income") click("Meilleure équipe") task.wait(.2) check("meilleure equipe "..C.fmt(i0).." -> "..C.fmt(A("Income")),A("Income")>i0) shot("7_equipe") click("Vendre le reste") task.wait(.2) click("Fermer") click("Album") task.wait(.1) shot("8_album") click("Fermer")
go(0,-4) task.wait(2.7) shot("9_des4") task.wait(2.75) shot("a_animal") go(0,20) task.wait(.2) check("partir en marchant arrete le tir",cam.CameraType==R.Enum.CameraType.Custom and not next(steps))
print("problemes :",bad) require("@lune/process").exit(bad)
