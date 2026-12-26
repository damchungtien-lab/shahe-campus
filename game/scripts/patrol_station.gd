extends Node3D
## Fictional South Wind station. World coordinates of the apron are also
## the origins of the four duty routes, independent of the player's camera.
const SITE=Vector3(26.,0.,515.)
const BAYS=4
const BLUE="174473"
const WHITE="e9ede8"
const INK="192b3b"
const GLASS="365569"
const GOLD="ffc566"
const Art=preload("res://scripts/club_art.gd")
var art=Art.new()
var solids=StaticBody3D.new()
var font
var night=[]
var windows=[]
var dusk:=-1.

static func berth(i:int)->Vector3:
    return Vector3(18.1+2.68*i,.108,503.2)

func block(p:Vector3,size:Vector3,color:String,solid:=false,shine:=.56,glow:=.0):
    var obj=art.box(self,p,size,color,shine,glow)
    if solid:collision(p,size)
    return obj

func collision(p:Vector3,size:Vector3):
    var col=CollisionShape3D.new()
    col.shape=BoxShape3D.new()
    col.shape.size=size
    col.position=p
    solids.add_child(col)

func sign_at(words:String,p:Vector3,h:float,color:String,face:=PI):
    var title=art.letters(self,words,p,h,color,face)
    title.font=font
    title.shaded=false
    title.visibility_range_end=155.
    return title

func lamp(p:Vector3,radius:float,color:String,energy:float):
    var light=OmniLight3D.new()
    light.position=p
    light.light_color=Color(color)
    light.omni_range=radius
    light.light_energy=energy
    light.distance_fade_enabled=true
    light.distance_fade_begin=65.
    light.distance_fade_length=26.
    light.visible=false
    add_child(light)
    night.append(light)

func setup(root):
    position=SITE
    font=root.font
    solids.name="StationSolids"
    solids.collision_mask=0
    add_child(solids)
    # Apron, driveway, contrasting lane edges and numbered stands.
    block(Vector3(0,.038,-7.),Vector3(22.4,.124,26.),"868b91")
    block(Vector3(-3.8,.061,-21.25),Vector3(11.95,.08,3.),"8a9096")
    for x in [-9.53,1.94]:
        block(Vector3(x,.104,-19.),Vector3(.095,.008,6.4),"e9d393")
    for k in BAYS+1:
        var x=berth(k).x-SITE.x-1.34
        block(Vector3(x,.104,-11.64),Vector3(.061,.008,3.9),WHITE)
        if k>=BAYS:continue
        block(Vector3(x+1.34,.104,-9.69),Vector3(2.66,.008,.067),WHITE)
        var num=sign_at("0%d"%(k+1),Vector3(x+1.34,.113,-13.22),.36,"fce1a5")
        num.rotation=Vector3(-PI*.5,PI,0.)
        for t in [-1.,1.]:
            block(Vector3(x+1.34+t*.143,.105,-15.62),Vector3(.068,.009,.46),"e2e5dc").rotation.y=t*.71
        block(Vector3(x+1.34,.105,-15.01),Vector3(.07,.01,1.02),"e2e5dc")
    # Masonry, recessed blue glazing, deep mullions and continuous coping.
    block(Vector3(0,3.65,0),Vector3(18.66,7.18,9.68),"cbd3d2",true)
    block(Vector3(0,.34,0),Vector3(18.87,.53,9.91),"59636d")
    block(Vector3(0,7.28,0),Vector3(19.34,.22,10.38),INK)
    block(Vector3(0,7.46,0),Vector3(19.46,.16,10.53),WHITE)
    block(Vector3(0,3.8,0),Vector3(19.05,.26,10.04),"829099")
    for s in [-1.,1.]:
        for upper in [false,true]:
            var y=5.64 if upper else 2.07
            var z=s*4.91
            for k in 8:
                var x=(k-3.5)*2.22
                if s<0 and not upper and k>=5:continue
                var window=block(Vector3(x,y,z),Vector3(2.11,2.28,.135),GLASS,false,.18)
                if (k+int(upper)*2)%4!=0:windows.append(window)
                block(Vector3(x,y-.99,z+s*.1),Vector3(2.07,.08,.1),"70899a")
                block(Vector3(x,y+.68,z+s*.103),Vector3(2.12,.061,.113),INK)
                block(Vector3(x-.42,y,z+s*.086),Vector3(.068,2.3,.102),INK)
                block(Vector3(x+1.09,y,z+s*.101),Vector3(.147,2.77,.25),WHITE)
            block(Vector3(0,y-1.2,z),Vector3(18.92,.125,.52),WHITE)
            for i in 4:
                var p=Vector3(s*9.39,y,(i-1.5)*2.2)
                block(p,Vector3(.17,2.21,1.83),GLASS,false,.22)
                block(p+Vector3(.1*s,.52,0),Vector3(.1,.074,1.84),INK)
                block(p+Vector3(.1*s,0,.32),Vector3(.1,2.22,.055),INK)
        block(Vector3(9.38*s,3.69,0),Vector3(.32,.39,9.88),BLUE)
    # Main entrance, pull bars and a cantilevered fascia.
    block(Vector3(5.55,1.83,-4.98),Vector3(6.72,3.48,.34),INK,true)
    for k in 4:
        var x=3.12+k*1.61
        block(Vector3(x,1.67,-5.162),Vector3(1.54,2.94,.055),"54758b",false,.18)
        block(Vector3(x,1.31,-5.2),Vector3(1.54,.18,.02),"adc9d7")
    for s in [-1.,1.]:
        var x=5.54+s*.18
        art.pipe(self,Vector3(x,.9,-5.29),Vector3(x,1.8,-5.29),.032,WHITE)
    block(Vector3(.02,3.83,-5.94),Vector3(19.88,1.13,2.32),BLUE,true)
    block(Vector3(.02,4.44,-5.94),Vector3(20.03,.111,2.45),WHITE)
    block(Vector3(.02,3.248,-5.95),Vector3(19.8,.056,2.18),INK)
    block(Vector3(.02,3.31,-7.109),Vector3(19.66,.048,.023),"87d8ff",false,.32,.72)
    sign_at("南 风 巡 警 局",Vector3(4.55,3.91,-7.128),.672,WHITE)
    sign_at("SOUTHWIND     /     PATROL    01",Vector3(-4.16,3.85,-7.13),.41,"e0f1ff")
    for x in [-7.,-1.,5.56]:
        block(Vector3(x,3.205,-6.13),Vector3(2.81,.056,.11),"ffebd2",false,.36,1.3)
        lamp(Vector3(x,2.72,-6.15),6.8,"ffddad",1.42)
    for x in [-9.24,1.98,9.21]:
        block(Vector3(x,1.69,-6.63),Vector3(.245,3.17,.245),INK,true)
        block(Vector3(x,.48,-6.63),Vector3(.342,.76,.342),"89979b")
    # Roof plant, antenna stays, small illuminated corner mast.
    block(Vector3(-3.5,8.04,.95),Vector3(5.68,1.16,4.14),"89959b",true)
    for k in 9:
        block(Vector3(-3.5,7.64+k*.11,-1.15),Vector3(5.21,.046,.124),INK)
    art.pipe(self,Vector3(6.,7.5,1.1),Vector3(6.,11.8,1.1),.065,"899197")
    for s in [-1.,1.]:
        art.pipe(self,Vector3(6.,10.,1.1),Vector3(6.+s*1.84,7.51,2.4),.018,INK)
    art.oval(self,Vector3(6.,11.8,1.1),Vector3(.104,.17,.104),"ff6241",1.8)
    block(Vector3(7.2,1.88,-15.97),Vector3(1.73,3.57,.5),BLUE,true)
    block(Vector3(7.2,3.78,-15.97),Vector3(1.77,.18,.52),"82caff",false,.4,1.21)
    block(Vector3(7.2,.42,-15.97),Vector3(1.94,.65,.7),"526675",true)
    sign_at("01",Vector3(7.2,2.84,-16.245),.89,WHITE)
    sign_at("巡 警",Vector3(7.2,1.85,-16.244),.38,WHITE)
    sign_at("PATROL",Vector3(7.2,1.4,-16.244),.215,"a7cce6")
    lamp(Vector3(7.2,3.96,-16.15),5.25,"87c5ff",1.1)
    for i in range(4):
        var p=Vector3(3.64+1.11*i,.52,-9.51)
        art.pipe(self,p-Vector3.UP*.46,p+Vector3.UP*.46,.088,INK)
        art.pipe(self,p+Vector3.UP*.21,p+Vector3.UP*.33,.089,GOLD)
        collision(p,Vector3(.184,.92,.184))
    lighting(root.atmosphere.darkness)

func lighting(dark:float):
    if absf(dark-dusk)<.055:return
    dusk=dark
    for light in night:light.visible=dark>.25
    var tint=art.paint("b79771",.36,.95) if dark>.48 else art.paint(GLASS,.18)
    for pane in windows:pane.material_override=tint

func livery(ride,id:int)->Array:
    var flash=[]
    art.box(ride,Vector3(.0,.822,-.697),Vector3(.47,.33,.331),BLUE)
    art.box(ride,Vector3(.0,.98,-.697),Vector3(.485,.05,.348),WHITE)
    art.box(ride,Vector3(.0,.832,-.877),Vector3(.425,.073,.012),WHITE)
    for s in [-1.,1.]:
        art.box(ride,Vector3(.154*s,.819,.551),Vector3(.093,.088,.054),INK)
        var lens=art.box(ride,Vector3(.154*s,.819,.589),Vector3(.087,.068,.027),"67b7ff",.14,2.95)
        var back=art.box(ride,Vector3(.134*s,1.035,-.7),Vector3(.146,.068,.131),"67b7ff",.14,2.5)
        flash.append([lens,back])
        var label=art.letters(ride,"P0%d"%(id+1),Vector3(.241*s,.819,-.694),.113,WHITE,s*PI*.5)
        label.shaded=false
    return flash
