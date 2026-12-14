extends MultiMeshInstance3D
## Local +Z is the nose. The fish are individually steered in the lake
## polygon. Fin oscillation, scale glints and spine flex are drawn on the GPU.
const CENTRES=[
    Vector3(1.,-2.31,129.),Vector3(13.8,-1.53,114.),Vector3(7.9,-3.71,119.),
    Vector3(25.,-2.86,99.),Vector3(36.5,-2.77,116.),Vector3(29.8,-4.11,133.),
    Vector3(19.3,-1.46,87.1),Vector3(46.7,-2.29,109.)]
const SIZE=11
var shoals=[]
var points=PackedVector3Array()
var speeds=PackedVector3Array()
var tints=PackedFloat32Array()
var scale_k=PackedFloat32Array()
var beat=PackedFloat32Array()
var phase=PackedFloat32Array()
var offsets=PackedVector3Array()
var radius=PackedFloat32Array()
var noise=RandomNumberGenerator.new()
var shore=PackedVector2Array()
var world
var time=.0
var left=.0
var wiggle=.0
var startled=0

func triangle(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color):
    var n=(b-a).cross(c-a).normalized()
    for q in [a,b,c]:
        s.set_color(tint)
        s.set_normal(n)
        s.add_vertex(q)

func carp():
    var s=SurfaceTool.new()
    s.begin(Mesh.PRIMITIVE_TRIANGLES)
    var sections=[[-.347,.009,.026,.012],[-.27,.031,.049,.012],[-.168,.062,.088,.017],[-.05,.085,.118,.021],[.115,.097,.125,.013],[.215,.086,.101,.006],[.276,.061,.077,-.001],[.34,.027,.029,-.017],[.348,.0,.0,-.021]]
    var last=[]
    for entry in sections:
        var ring=[]
        for j in 12:
            var t=j*TAU/12.
            ring.append(Vector3(entry[1]*cos(t),entry[3]+entry[2]*sin(t),entry[0]))
        if last.size():
            for j in 12:
                triangle(s,last[j-1],last[j],ring[j],Color.WHITE)
                if entry[1]>.0:triangle(s,last[j-1],ring[j],ring[j-1],Color.WHITE)
        last=ring
    var fin=Color(.72,.56,.2,.42)
    var tail=Vector3(.0,.014,-.314)
    var mid=Vector3(.0,.026,-.485)
    triangle(s,tail,Vector3(0,.161,-.56),mid,fin)
    triangle(s,tail,mid,Vector3(.0,-.124,-.538),fin)
    triangle(s,Vector3(.0,.116,-.087),Vector3(.0,.185,-.149),Vector3(.0,.128,.112),fin)
    for side in [-1.,1.]:
        triangle(s,Vector3(side*.064,-.046,.161),Vector3(side*.19,-.132,.016),Vector3(side*.051,-.06,.026),fin)
        triangle(s,Vector3(side*.025,-.048,-.11),Vector3(side*.111,-.099,-.205),Vector3(side*.022,-.048,-.176),fin)
        var eye=Vector3(side*.068,.026,.267)
        for j in 9:
            var t=j*TAU/9.
            var u=(j+1)*TAU/9.
            var d=Vector3(0.,cos(t),sin(t))
            var e=Vector3(0.,cos(u),sin(u))
            triangle(s,eye,eye+d*.021,eye+e*.021,Color(.73,.67,.34))
            var at=eye+Vector3(side*.005,0,.002)
            triangle(s,at,at+d*.015,at+e*.015,Color(.011,.012,.016))
        var pt=eye+Vector3(side*.008,.004,.005)
        triangle(s,pt,pt+Vector3(.0,.006,.001),pt+Vector3(.0,.001,.006),Color(.72,.79,.82))
    return s.commit()

func initialize(root):
    world=root
    physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    noise.seed=180593
    for p in root.metadata.lake:shore.append(Vector2(p[0],p[1]))
    multimesh=MultiMesh.new()
    multimesh.transform_format=MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data=true
    multimesh.mesh=carp()
    multimesh.instance_count=CENTRES.size()*SIZE
    multimesh.custom_aabb=AABB(Vector3(-19.,-8.,73.),Vector3(84.,10.,76.))
    var m=ShaderMaterial.new()
    m.shader=preload("res://shaders/carp.gdshader")
    material_override=m
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    layers=2
    for j in CENTRES.size():
        var p=CENTRES[j]
        for i in SIZE:
            var a=noise.randf_range(.0,TAU)
            var d=noise.randf_range(.79,3.9)
            var scale_x=noise.randf_range(.33,.95)
            if j%3==0:scale_x*=1.19
            if i==0:scale_x=1.18
            var delta=Vector3(d*cos(a),noise.randf_range(-.91,.91),d*sin(a))
            points.append(p+delta)
            speeds.append(Vector3(.42*sin(i),.0,.46*cos(i)))
            tints.append(noise.randf() if j%3!=1 else noise.randf_range(.59,.99))
            scale_k.append(scale_x)
            beat.append(noise.randf()*TAU)
            phase.append(a)
            radius.append(noise.randf_range(.74,1.38))
            offsets.append(delta)
    hide()

func call_fish():
    left=9.
    world.sound.emit("wade",.185,1.26)
    world.announce("轻拍水面   ·   放慢动作，等一等它们")

func deep(x:Vector3)->bool:
    return Geometry2D.is_point_in_polygon(Vector2(x.x,x.z),shore)

func _process(dt:float):
    var eye=world.camera.global_position
    visible=eye.z>41. and eye.z<181. and eye.x> -54. and eye.x<89. and eye.y<11.
    if not visible or world.frozen:return
    time+=dt
    left=maxf(.0,left-dt)
    var hero=world.player
    var swim=hero!=null and hero.water.active and hero.water.zone==2
    var pos=hero.global_position+Vector3.UP*1.32 if swim else Vector3.INF
    if not swim:left=.0
    var disturbance=hero.ground_speed if swim else .0
    material_override.set_shader_parameter("tick",time)
    material_override.set_shader_parameter("dark",world.atmosphere.darkness)
    var slow=1.-exp(-dt*1.87)
    for j in CENTRES.size():
        var center=CENTRES[j]
        var orbit=time*(.183+.05*sin(j*9.1))+j*6.7
        var target=center+Vector3(4.3*sin(orbit),.463*cos(orbit*2.4),3.43*cos(orbit))
        var called=left>.01 and target.distance_squared_to(pos)<472.
        if called:target=pos+hero.forward(hero.view_yaw)*1.85+Vector3.UP*.07
        for k in SIZE:
            var i=j*SIZE+k
            var v=speeds[i]
            var pt=points[i]
            var dir=offsets[i].rotated(Vector3.UP,-orbit*.75)*(.47 if called else 1.)
            var destination=target+dir+Vector3(.33*sin(beat[i]+time),.256*sin(phase[i]+1.16*time),.47*cos(.73*time+phase[i]))
            destination.y=clampf(destination.y,-4.89,-.43)
            var goal=(destination-pt).limit_length((2.58 if called else 1.25)*radius[i])
            var away=pt-pos
            var dist=away.length_squared()
            var rush=.0
            if dist<14. and swim:
                var danger=clampf(disturbance*.44,0.,1.)
                rush=(1.-smoothstep(.46,1.73+10.77*danger,dist))*(.41+.59*danger)
                goal=goal.lerp(away.normalized()*3.48,rush)
                if rush>.74:startled+=1
            for n in SIZE:
                if k==n:continue
                var delta=pt-points[j*SIZE+n]
                var l=delta.length_squared()
                if l<.225:goal+=delta.normalized()*(.225-l)*4.84
            if not deep(pt+goal*.77):goal=(center-pt).normalized()*1.31
            v=v.lerp(goal,maxf(slow,rush*.31))
            v.y=clampf(v.y,-.69,.68)
            var next=pt+v*dt
            if not deep(next):
                next=pt
                v=(center-pt).normalized()*.63
            next.y=clampf(next.y,-5.41,-.265)
            points[i]=next
            speeds[i]=v
            var vel=maxf(.06,v.length())
            var angle=atan2(v.x,v.z)
            var pitch=clampf(asin(clampf(v.y/vel,-1.,1.)),-.58,.58)
            var basis=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,-pitch)
            multimesh.set_instance_transform(i,Transform3D(basis.scaled(Vector3.ONE*scale_k[i]),next))
            beat[i]=fposmod(beat[i]+dt*(vel*3.88+1.03),TAU)
            multimesh.set_instance_custom_data(i,Color(tints[i],phase[i],beat[i],minf(1.,vel*.69)))

