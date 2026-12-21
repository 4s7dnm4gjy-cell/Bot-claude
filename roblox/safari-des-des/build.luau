-- Fabrique SafariDesDes.rbxl : la carte 3D + les scripts
local R=require("@lune/roblox") local fs=require("@lune/fs") local luau=require("@lune/luau") local serde=require("@lune/serde")
local I,V,CF,E,U=R.Instance,R.Vector3,R.CFrame,R.Enum,R.UDim2
local C=luau.load(fs.readFile("src/Config.luau"),{environment={Color3=R.Color3,Vector3=V}})()
local An=luau.load(fs.readFile("src/Animaux.luau"),{environment={Color3=R.Color3,Vector3=V,CFrame=CF,Enum=E,Instance=I,script={Parent={WaitForChild=function() return C end}},require=function(x) return x end}})()
local g=I.new("DataModel") local ws=g:GetService("Workspace") ws.StreamingEnabled=false ws.Gravity=196.2
local map=I.new("Model") map.Name="Carte"
local dump={} local cur=map
local function folder(n) local f=I.new("Folder") f.Name=n f.Parent=map return f end
local function hex(c) return R.Color3.fromHex(c) end
local function P(x,y,z,a,b,c,col,o)
 o=o or {} local p=I.new("Part") p.Name=o.name or "Bloc" p.Anchored=true p.Size=V.new(a,b,c) p.CFrame=CF.new(x,y,z)*(o.rot or CF.new()) p.Color=hex(col) p.Material=o.mat or E.Material.SmoothPlastic
 p.TopSurface=E.SurfaceType.Smooth p.BottomSurface=E.SurfaceType.Smooth
 if o.shape then p.Shape=o.shape end if o.ghost then p.Transparency=1 end if o.solid==false then p.CanCollide=false end if o.shadow==false then p.CastShadow=false end
 p.Parent=o.parent or cur
 local m={p.CFrame:GetComponents()} table.insert(dump,{m=m,s={a,b,c},c=col,g=o.ghost or false,cyl=o.shape~=nil}) return p end
local function label(t,x,y,z,w,col,parent)
 local p=P(x,y,z,1,1,1,"ffffff",{ghost=true,solid=false,name="Panneau",parent=parent})
 local b=I.new("BillboardGui") b.Size=U.new(w,0,w/4,0) b.LightInfluence=0 b.MaxDistance=420 b.Parent=p
 local l=I.new("TextLabel") l.BackgroundTransparency=1 l.Size=U.new(1,0,1,0) l.FontFace=R.Font.new("rbxasset://fonts/families/FredokaOne.json") l.TextScaled=true l.Text=t l.TextColor3=hex(col or "ffffff") l.Parent=b
 local s=I.new("UIStroke") s.Thickness=3 s.Color=hex("0a1a12") s.Parent=l end
local G={{"35c653","2aae47"},{"f2b950","e39a35"},{"8fe6f5","62cdea"},{"5a3434","472727"},{"1b2f6b","152456"},{"c9ccd6","aeb2c0"}}
local W={"8a5b4b","b5633a","3f8fd8","2f1d1f","0f1a45","5d6274"} local T={"4bd13f","e8c069","f4fdff","ff6a2b","ff3fa4","e9ebf2"}
local PK={"d8253f","d8253f","2f6fd0","ff6a2b","ff3fa4","17191c"}
local seed=7 local function rnd() seed=seed*16807%2147483647 return seed/2147483647 end
local function floor(z0,z1,cols,parent) local n=0 for z=z0,z1+1,-15 do n+=1 for i=0,5 do local d=math.min(15,z-z1) P(-40+i*16,-1,z-d/2,16,2,d,cols[(i+n)%2+1],{parent=parent,name="Sol"}) end end end
local function tree(x,z) cur=cur P(x,2.2,z,1.6,4.4,1.6,"8a4f2a") P(x,6.2,z,7.5,3.4,7.5,"2fae3f") P(x,9.4,z,5,3,5,"43c94c") P(x,12,z,2.4,2.2,2.4,"6ce05a") end
-- place centrale
cur=folder("Place") floor(60,-24,G[1])
for _,s in {-1,1} do for k=0,10 do local h=6+math.floor(rnd()*3)*3 local z=56-k*7.5 P(s*47,h/2,z,10,h,7.5,W[1]) P(s*47,h+.9,z,11,2.2,7.8,k%2==0 and "3cbf39" or "4bd13f") end end
for k=0,12 do local h=7+math.floor(rnd()*3)*3 P(-45+k*7.5,h/2,63,7.5,h,9,W[1]) P(-45+k*7.5,h+.9,63,7.8,2.2,10,k%2==0 and "3cbf39" or "4bd13f") end
for _,q in {{-33,45},{-14,50},{15,50},{33,44},{-35,-12},{35,-12}} do tree(q[1],q[2]) end
for x=-36,36,6 do if math.abs(x)>6 then P(x,1.2,-17,5.2,2.4,.9,"b0713c",{name="Barriere"}) end end
-- murs invisibles : on ne marche pas sur le terrain de tir
P(0,20,-17.5,96,40,1,"ffffff",{ghost=true,name="Mur"}) P(-42,20,20,1,40,80,"ffffff",{ghost=true,name="Mur"}) P(42,20,20,1,40,80,"ffffff",{ghost=true,name="Mur"}) P(0,20,58.5,96,40,1,"ffffff",{ghost=true,name="Mur"})
-- dés géants
local PIP={{5},{1,9},{1,5,9},{1,3,7,9},{1,3,5,7,9},{1,3,4,6,7,9}}
local function die(x,y,z,sz,rot,col,n) local base=CF.new(x,y,z)*rot local function add(cf,a,b,c,co) local q=P(0,0,0,a,b,c,co,{name="De"}) q.CFrame=cf dump[#dump].m={cf:GetComponents()} end
 add(base,sz,sz,sz,col)
 for f,t in {CF.new(),CF.Angles(0,math.pi/2,0),CF.Angles(-math.pi/2,0,0),CF.Angles(0,-math.pi/2,0)} do for _,i in PIP[(n+f-2)%6+1] do add(base*t*CF.new(((i-1)%3-1)*sz*.27,(1-(i-1)//3)*sz*.27,sz/2),sz*.18,sz*.18,.3,col=="fffdf6" and "14231c" or "fffdf6") end end end
die(-30,5.1,32,10,CF.Angles(0,.8,0),"fffdf6",6) die(30,5.1,32,10,CF.Angles(0,-.7,0),"d8253f",5) die(23.5,2.6,40,5,CF.Angles(0,.3,0),"ffc933",3)
-- carrés
local function pad(v,col,t) P(v.X,.1,v.Z,11.5,.3,11.5,"fffdf6",{name="Bord"}) P(v.X,.16,v.Z,9.6,.3,9.6,col,{name=t}) label(t,v.X,t=="Armes" and 12.5 or 10,v.Z,11) end
pad(C.PADS.train,"2f6fd0","Entraînement") pad(C.PADS.shoot,"ff9d2e","Pas de tir") pad(C.PADS.shop,"d8253f","Armes")
-- stand d'armes (derrière le carré rouge)
for _,x in {13.5,26.5} do P(x,4,4.5,.8,8,.8,"8a4f2a") end for i=0,4 do P(14+i*3,8.3,5.5,3,.7,7,i%2==0 and "d8253f" or "fffdf6") end
P(20,1.5,4.5,13,3,2,"b0713c") P(18,3.3,4.5,4.5,.7,.6,"58bff2",{solid=false}) P(23,3.3,4.5,3,.7,.6,"ffc933",{solid=false})
-- nuages
for i=1,22 do local x,z,y=(rnd()-.5)*420,70-rnd()*620,75+rnd()*35 for k=0,2 do P(x+k*8,y+(k%2)*2.5,z,14,6,10,"ffffff",{solid=false,shadow=false,name="Nuage"}) end end
-- cible
local tm=I.new("Model") tm.Name="Cible" tm.Parent=map
for i,q in {{"fffdf6",5.6},{"d8253f",4.3},{"fffdf6",3},{"d8253f",1.6}} do P(-20,5,-5+i*.12,.4,q[2],q[2],q[1],{shape=E.PartType.Cylinder,rot=CF.Angles(0,math.pi/2,0),parent=tm,name="Cercle"}) end P(-20,1.6,-5.3,.6,3.2,.5,"8a4f2a",{parent=tm,name="Pied"})
tm.WorldPivot=CF.new(-20,0,-5)
local pks=folder("Animaux")
for i,z in C.ZONES do cur=folder("Zone "..i.." "..z.name) local z0=C.LANE_START-C.ZONE_LEN*(i-1) floor(z0,z0-C.ZONE_LEN,G[i])
 for _,s in {-1,1} do for k=0,11 do local h=7+math.floor(rnd()*4)*3+i*1.5 local zz=z0-3.75-k*7.5 local x=s*(40+rnd()*3) P(x,h/2,zz,13,h,7.5,W[i]) P(x,h+.9,zz,14,2.4,7.8,T[i],{mat=(i==4 or i==5) and E.Material.Neon or nil})
  if k%3==1 then local px=s*(23+rnd()*6)
   if i==1 then tree(px,zz) elseif i==2 then P(px,4,zz,2,8,2,"3c9a4c") P(px+2.4,4.2,zz,3,1.5,1.5,"3c9a4c") P(px+3.3,5.8,zz,1.4,3,1.5,"48ad58")
   elseif i==3 then P(px,3,zz,3.6,6,3.6,"d8f7ff") P(px+2.4,1.8,zz+1.5,2.2,3.6,2.2,"a9e4fb") P(px,7.2,zz,1.7,3,1.7,"ffffff")
   elseif i==4 then P(px,2.2,zz,6,4.4,6,"3a2224") P(px,5.2,zz,3.8,2,3.8,"6b2c22") P(px,6.5,zz,2.4,.9,2.4,"ffb02e",{mat=E.Material.Neon})
   elseif i==5 then P(px,4.5,zz,.8,9,.8,"28e0d0",{mat=E.Material.Neon}) P(px,9.3,zz,5,.8,.8,"ff3fa4",{mat=E.Material.Neon}) P(px,.6,zz,3,1.2,3,"0f1a45")
   else P(px,.8,zz,7.5,1.6,7.5,"8f94a6") P(px,10+rnd()*5,zz,3,3,3,"e9ebf2") end end end end
 label(z.name..", "..C.dist(z.at),0,20+i*1.5,z0-6,24)
 local mid=z0-C.ZONE_LEN/2
 die(-21,4.1,mid-28,8,CF.Angles(0,.5,0),"fffdf6",i) die(21,4.1,mid-28,8,CF.Angles(0,-.5,0),"d8253f",7-i)
 for a,x in {-12,12,0} do local k=a==3 and 1.7 or 1.35 local m=An.build(i,a,1,CF.new(x,0,mid+(a==3 and -8 or 6)),k) m.Name=i.."_"..a m.Parent=pks
  for _,p in m:GetChildren() do table.insert(dump,{m={p.CFrame:GetComponents()},s={p.Size.X,p.Size.Y,p.Size.Z},c=p.Color:ToHex(),g=false,cyl=false}) end end end
P(0,-1,C.LANE_START-C.ZONE_LEN*6-1,96,2,2,"5d6274")
map.Parent=ws
local sp=I.new("SpawnLocation") sp.Name="Depart" sp.Anchored=true sp.Size=V.new(12,.3,12) sp.CFrame=CF.new(0,.02,32) sp.Color=hex("fffdf6") sp.Material=E.Material.SmoothPlastic sp.Neutral=true sp.Duration=0 sp.TopSurface=E.SurfaceType.Smooth sp.Parent=ws
-- lumière
local L=g:GetService("Lighting") L.ClockTime=14 L.Brightness=2.6 L.OutdoorAmbient=hex("93a5b5") L.Ambient=hex("6b7a86") L.GlobalShadows=true
local at=I.new("Atmosphere") at.Density=.22 at.Color=hex("c7e6ff") at.Decay=hex("8fc3ee") at.Haze=.6 at.Parent=L
-- scripts
local RS=g:GetService("ReplicatedStorage")
local function scr(class,name,file,parent) local s=I.new(class) s.Name=name s.Source=fs.readFile("src/"..file) s.Parent=parent return s end
scr("ModuleScript","Config","Config.luau",RS) scr("ModuleScript","Animaux","Animaux.luau",RS)
local rf=I.new("Folder") rf.Name="Remotes" rf.Parent=RS for _,n in {"State","Shot","Action"} do local e=I.new("RemoteEvent") e.Name=n e.Parent=rf end
scr("Script","Serveur","Serveur.server.luau",g:GetService("ServerScriptService"))
local spl=g:GetService("StarterPlayer") local sps=I.new("StarterPlayerScripts") sps.Name="StarterPlayerScripts" sps.Parent=spl
scr("LocalScript","Client","Client.client.luau",sps)
g:GetService("Players").CharacterAutoLoads=true
fs.writeFile("SafariDesDes.rbxl",R.serializePlace(g)) fs.writeFile("dump.json",serde.encode("json",dump))
-- relecture
local b=R.deserializePlace(fs.readFile("SafariDesDes.rbxl")) local n=0 for _,x in b:GetDescendants() do n+=1 end print("objets",n,"blocs",#dump)
for _,x in b:GetDescendants() do if x:IsA("LuaSourceContainer") then print(x:GetFullName(),#x.Source) end end
