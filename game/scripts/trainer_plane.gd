extends "res://scripts/vehicle.gd"
## Original two-tone low-wing club trainer. Each section describes the
## centre and radii of a station along the fuselage, tail to spinner.
const Art=preload("res://scripts/club_art.gd")
const CREAM="f4ede1"
const BLUE="134463"
const INK="102636"
const GOLD="efa539"
const METAL="92a3aa"
const TYRE="182128"
const STATIONS=[
    [-3.67,.19,.015,.024],[-3.48,.18,.10,.125],[-2.56,.115,.163,.213],
    [-1.96,.082,.243,.285],[-1.22,.057,.371,.363],[-.67,.015,.478,.418],
    [-.26,.006,.537,.434],[.32,.01,.55,.444],[.96,.012,.496,.421],
    [1.32,.014,.438,.396],[1.86,.047,.391,.35],[2.12,.066,.35,.32],[2.17,.065,.31,.275]]
var art=Art.new()
var rotor=Node3D.new()
var ailerons=[]
var tires=[]
var elevator=Node3D.new()
var lamps_tip=[]
var cabin=Node3D.new()
var pointers=[]
var stick=Node3D.new()
var rpm:=.0
var flashing
var blur

func assemble_trainer():
    type=PLANE
    source="club_trainer"
    source_id="club-S52"
    registration="SH-52"
    body=hull()
    for side in [-1.,1.]:
        wing(side)
        gear(side)
    tail()
    cabin_parts()
    engine()
    shadow=Shapes.drop_shadow(self,5.6,4.3,.55)

func hull():
    var rings=[]
    var colors=[]
    for station in STATIONS:
        var points=[]
        var band=[]
        for j in 48:
            var theta=TAU*j/48.
            var high=sin(theta)
            var w=station[2]*cos(theta)
            var z=station[0]
            var y=station[1]+station[3]*high
            if z>=-.67 and z<=.96 and high>.5:y=minf(y,.243)
            points.append(Vector3(w,y,z))
            var h=sin(theta+PI/48.)
            var color=CREAM
            if h<-.22:color=BLUE
            elif h<-.08:color=GOLD
            elif h<.08:color=INK
            if z>=1.86:color=GOLD
            band.append(color)
        rings.append(points)
        colors.append(band)
    var shell=art.skin(self,rings,colors)
    for s in [-1.,1.]:
        art.pipe(self,Vector3(.298*s,-.146,1.64),Vector3(.42*s,-.34,1.38),.058,INK)
        for i in 4:
            art.box(self,Vector3((.436-.014*i)*s,-.002,1.37+i*.091),Vector3(.018,.156,.031),INK).rotation.x=-.29
    return shell

func wing(s:float):
    # Rounded leading edge, thin trailing edge, tapered tips and 3.8° dihedral.
    var rings=[]
    var colors=[]
    var ribs=[.19,.68,1.32,2.74,3.02,3.18,3.28,3.49,4.29,4.48,4.62,4.69,4.72]
    for d in ribs:
        var t=d/4.72
        var chord=lerpf(1.66,1.04,t)*sqrt(maxf(.0006,1.-pow(smoothstep(4.39,4.72,d),2.)))
        var points=[]
        var band=[]
        for j in 38:
            var theta=TAU*j/38.
            var u=(1.-cos(theta))*.5
            var thick=.63*(.2969*sqrt(u)-.126*u-.3516*u*u+.2843*u*u*u-.1036*pow(u,4.))
            var y=chord*(signf(sin(theta))*thick+.086*u*(1.-u))+.064*d-.233
            var z=.114-.217*t+chord*(.5-u)
            points.append(Vector3(s*d,y,z))
            var color=CREAM
            if d>=4.29:color=GOLD
            elif d>=3.49:color=BLUE
            elif d>=3.28 or (d>=3.02 and d<3.18):color=GOLD
            elif u<.047:color=BLUE
            if u>.84 and d>=1.32 and d<4.29:color="a9bcc2"
            band.append(color)
        rings.append(points)
        colors.append(band)
    art.skin(self,rings,colors)
    # Hinges follow the same local roll input as the canopy and control stick.
    var flap=Node3D.new()
    add_child(flap)
    flap.position=Vector3(3.2*s,-.033,-.626)
    flap.rotation.z=s*.064
    art.box(flap,Vector3(0,0,-.092),Vector3(1.92,.037,.19),BLUE)
    ailerons.append(flap)
    art.pipe(self,Vector3(.77*s,-.19,-.59),Vector3(2.14*s,-.085,-.61),.014,INK)
    var tip=art.oval(self,Vector3(s*4.675,.088,.017),Vector3(.075,.054,.115),"eb462c" if s>0 else "37dea5",2.4)
    lamps_tip.append(tip)
    # A flush circular fuel cap and nonslip wing walk.
    art.pipe(self,Vector3(s*1.51,-.02,.23),Vector3(s*1.51,-.006,.23),.067,METAL,16)
    var walk=art.box(self,Vector3(.775*s,-.091,-.172),Vector3(.288,.018,.76),"263843",.89)
    walk.rotation.z=.064*s
    walk.rotation.x=-.088
    var mark=art.letters(self,"SH-52",Vector3(s*2.19,.035,.018),.39,BLUE)
    mark.rotation=Vector3(-PI*.5,0.,s*.064)
    mark.rotate_object_local(Vector3.BACK,PI if s>0 else .0)

func tail():
    var fin=[]
    for row in [[.14,-3.09,1.2,.095],[.4,-3.14,.86,.083],[1.11,-3.42,.51,.044],[1.31,-3.46,.391,.034],[1.36,-3.46,.302,.012]]:
        var arc=[]
        for j in 18:
            var t=TAU*j/18.
            arc.append(Vector3(row[3]*sin(t),row[0],row[1]+row[2]*cos(t)*.5))
        fin.append(arc)
    art.skin(self,fin,[BLUE,BLUE,GOLD,CREAM])
    for s in [-1.,1.]:
        art.letters(self,"52",Vector3(.072*s,.829,-3.31),.321,CREAM,s*PI*.5)
        art.pipe(self,Vector3(.04*s,.41,-3.51),Vector3(.032*s,1.21,-3.588),.01,INK)
    flashing=art.oval(self,Vector3(0,1.391,-3.535),Vector3(.046,.043,.049),"ff5632",4.2)
    add_child(elevator)
    elevator.position=Vector3(0,.235,-3.095)
    art.oval(elevator,Vector3.ZERO,Vector3(1.78,.074,.512),CREAM)
    for s in [-1.,1.]:
        art.oval(elevator,Vector3(1.408*s,0.,0.),Vector3(.385,.054,.267),GOLD)
        art.pipe(elevator,Vector3(.164*s,.061,-.237),Vector3(1.396*s,.024,-.246),.011,BLUE)

func gear(s:float):
    for front in ([false,true] if s>0. else [false]):
        var x=.0 if front else .858*s
        var z=1.46 if front else -.46
        var r=.168 if front else .213
        var axle=Vector3(x,-1.085+r,z)
        var leg=Vector3(.0 if front else .31*s,-.21,z+.10)
        art.pipe(self,leg,axle,.044,METAL)
        art.pipe(self,leg,leg.lerp(axle,.62),.063,CREAM)
        art.pipe(self,leg+Vector3(0,0,.283),axle+Vector3.UP*.06,.025,INK)
        var tire=Node3D.new()
        add_child(tire)
        tire.position=axle
        var torus=TorusMesh.new()
        torus.inner_radius=r*.39
        torus.outer_radius=r
        torus.rings=24
        torus.ring_segments=12
        art.mesh(tire,torus,Vector3.ZERO,art.paint(TYRE,.86)).rotation.z=PI*.5
        art.pipe(tire,Vector3.LEFT*.058,Vector3.RIGHT*.058,r*.547,METAL,16)
        art.pipe(tire,Vector3.LEFT*.064,Vector3.RIGHT*.064,r*.246,INK,12)
        tires.append([tire,r])

func cabin_parts():
    var frames=[]
    var material=[]
    var hoops=[[-1.24,.092,.278],[-.82,.338,.457],[-.41,.439,.71],[-.07,.467,.873],[.41,.476,.896],[.76,.439,.781],[1.15,.391,.459],[1.27,.29,.343]]
    for spec in hoops:
        var row=[]
        for j in 17:
            var angle=PI*j/16.
            row.append(Vector3(spec[1]*cos(angle),.201+sin(angle)*(spec[2]-.201),spec[0]))
        frames.append(row)
        material.append("9bccdb")
        if spec[0] in [-.41,.76]:
            for j in 16:art.pipe(self,row[j],row[j+1],.019,BLUE,6)
    var canopy=art.skin(self,frames,material,true)
    canopy.name="Canopy"
    for j in 2:
        var i=j*16
        for r in frames.size()-1:
            art.pipe(self,frames[r][i],frames[r+1][i],.033,CREAM,8)
    art.box(self,Vector3(0.,.236,-.045),Vector3(.505,.75,.092),INK,.68).rotation.x=-.1
    art.oval(self,Vector3(0.,.524,-.11),Vector3(.149,.128,.09),TYRE)
    add_child(cabin)
    cabin.position=Vector3(0,.361,.91)
    art.box(cabin,Vector3.ZERO,Vector3(.803,.334,.126),"19252c",.83)
    art.box(cabin,Vector3(0,.172,.01),Vector3(.851,.041,.202),"0c1921",.82)
    for i in 3:
        var axis=Node3D.new()
        cabin.add_child(axis)
        axis.position=Vector3((i-1)*.199,.045,-.073)
        art.pipe(axis,Vector3.ZERO,Vector3.FORWARD*.019,.085,METAL,32)
        art.pipe(axis,Vector3.FORWARD*.019,Vector3.FORWARD*.021,.079,"0d1e27",32)
        for k in 19:
            var a=2.26-k*.25
            var mark=Vector3(sin(a),cos(a),0.)*.063-Vector3.BACK*.023
            var tick=art.box(axis,mark,Vector3(.003,.01 if k%3 else .017,.002),CREAM,.5,.6)
            tick.rotation.z=-a
        var needle=Node3D.new()
        axis.add_child(needle)
        art.box(needle,Vector3(0.,.029,-.027),Vector3(.0045,.065,.002),GOLD,.38,1.4)
        pointers.append(needle)
        var caption=art.letters(axis,["km/h","m","m/s"][i],Vector3(0,-.037,-.026),.016,CREAM,PI)
        caption.shaded=false
    art.box(cabin,Vector3(0.,-.106,-.068),Vector3(.5,.049,.015),"09151e")
    for i in 9:
        art.box(cabin,Vector3(.037*(i-4),-.106,-.085),Vector3(.022,.023,.021),"67efc8" if i<3 else "8da9ad",.58,.42 if i<3 else .0)
    add_child(stick)
    stick.position=Vector3(0,.201,.591)
    art.pipe(stick,Vector3.ZERO,Vector3.UP*.158,.022,INK)
    art.pipe(stick,Vector3(-.18,.162,.0),Vector3(.18,.162,.0),.015,INK)
    for s in [-1.,1.]:
        art.pipe(stick,Vector3(.182*s,.12,.0),Vector3(.182*s,.226,.0),.027,TYRE)
        art.oval(stick,Vector3(.182*s,.228,0),Vector3(.019,.008,.016),GOLD)
    # The cockpit-only markings are near enough for proper perspective.
    art.letters(cabin,"S 52",Vector3(.321,.078,-.069),.026,CREAM,PI)

func engine():
    art.pipe(self,Vector3(0,.067,2.123),Vector3(0,.067,2.183),.307,INK,24)
    for s in [-1.,1.]:
        art.oval(self,Vector3(.17*s,.16,2.179),Vector3(.105,.081,.021),TYRE)
    add_child(rotor)
    rotor.position=Vector3(0.,.061,2.271)
    art.pipe(rotor,Vector3.FORWARD*.1,Vector3.BACK*.268,.18,CREAM,28,.027)
    for i in 3:
        var blade=Node3D.new()
        rotor.add_child(blade)
        blade.rotation.z=i*TAU/3.
        art.oval(blade,Vector3(0,.484,.0),Vector3(.078,.467,.019),INK).rotation.y=.34
        art.oval(blade,Vector3(0,.876,.0),Vector3(.046,.078,.021),GOLD).rotation.y=.34
    blur=art.pipe(self,Vector3(0,.061,2.268),Vector3(0,.061,2.273),.94,"24374728",48)
    blur.hide()

func pose_plane(m,hero,dt:float,cockpit:bool):
    rpm=lerpf(rpm,0. if m.failed else .14+.86*m.power,1.-exp(-dt*4.5))
    if rpm>.005:rotor.rotate_z(dt*(2.+rpm*123.))
    blur.visible=rpm>.32
    flashing.visible=fmod(m.seconds,1.41)<.164
    for j in ailerons.size():ailerons[j].rotation.x=(.25 if m.flaps else .0)+m.bank*(.317 if j else -.317)
    for entry in tires:
        if m.grounded:entry[0].rotate_x(dt*m.speed/entry[1])
    elevator.rotation.x=m.pitch*.61
    stick.rotation.z=m.bank*.26
    stick.rotation.x=-m.pitch*.32
    pointers[0].rotation.z=2.3-clampf(m.speed/62.,.0,1.)*4.64
    pointers[1].rotation.z=2.3-clampf(m.altitude()/340.,.0,1.)*4.64
    pointers[2].rotation.z=-clampf(m.climb*.159,-2.3,2.3)
    hero.figure.visible=not cockpit
    if not cockpit:
        hero.figure.animate(dt,.0,"drive")
        for left in [true,false]:
            var hand=stick.to_global(Vector3(.182 if left else -.182,.168,-.02))
            hero.figure.reach_world(hand,1.,left)
    shadow.visible=m.altitude()<5. and m.on_strip()
    if shadow.visible:
        var axis=Basis(Vector3.UP,m.heading)
        shadow.global_transform=Transform3D(axis,Vector3(m.pos.x,m.FLOOR+.018,m.pos.z))
        shadow.material_override.set_shader_parameter("density",.47*(1.-smoothstep(.0,5.,m.altitude())))
