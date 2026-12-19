extends Node3D
## Short events use the same simulation clock as the player. Contact marks
## belong to their support, including doors, loose props and moving vehicles.
const Art=preload("res://scripts/kit_art.gd")
const UP=Vector3.UP
var world
var cloud=QuadMesh.new()
var jet=QuadMesh.new()
var arcs=0
const CASINGS=["shell","hull","short_case","swift_case"]
var rng=RandomNumberGenerator.new()
var events=[]
var pits=[]
var injuries=[]
var dropped=0
var hits=0
var plumes=0
var sparks=0
var rings=[]
var droplets=[]
var stains=[]
var blood_events=0
var wet_falls=0
var water_mesh=SphereMesh.new()
var red_mesh=SphereMesh.new()

func setup(root):
    world=root
    rng.seed=414
    jet.size=Vector2.ONE
    jet.material=ShaderMaterial.new()
    jet.material.shader=preload("res://shaders/flare.gdshader")
    cloud.size=Vector2.ONE
    var smoke=ShaderMaterial.new()
    smoke.shader=preload("res://shaders/plume.gdshader")
    cloud.material=smoke
    for m in [water_mesh,red_mesh]:
        m.radius=.5
        m.height=1.
        m.radial_segments=8
        m.rings=4
        var mat=StandardMaterial3D.new()
        mat.albedo_color=Color("b8dfec") if m==water_mesh else Color("811216")
        mat.roughness=.164
        mat.metallic=.14 if m==water_mesh else .0
        mat.emission_enabled=m==water_mesh
        mat.emission=Color("79928c")
        mat.emission_energy_multiplier=.39
        m.material=mat

func reset():
    for e in events:
        if is_instance_valid(e.node):e.node.queue_free()
    for mark in pits:
        if is_instance_valid(mark):mark.queue_free()
    for e in injuries:
        if is_instance_valid(e.mesh):e.mesh.set_instance_shader_parameter("scar_"+str(e.slot),Vector4.ZERO)
    for e in droplets+stains:
        if is_instance_valid(e.node):e.node.queue_free()
    rings.clear()
    droplets.clear()
    stains.clear()
    blood_events=0
    wet_falls=0
    upload_rings()
    events.clear()
    injuries.clear()
    pits.clear()
    dropped=0
    arcs=0
    hits=0
    plumes=0
    sparks=0

func noise3()->Vector3:
    return Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))

func flash(at:Vector3,power:float,radius:float,duration:float,cold:=false):
    var lamp=OmniLight3D.new()
    add_child(lamp)
    lamp.global_position=at
    lamp.light_color=Color("81ddff") if cold else Color("ffbb76")
    lamp.light_energy=power
    lamp.omni_range=radius
    events.append({"node":lamp,"type":0,"time":.0,"ttl":duration,"power":power})

func puff(at:Vector3,drift:Vector3,radius:float,ttl:float,tint:Color):
    var q=MeshInstance3D.new()
    q.mesh=cloud
    q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(q)
    q.global_position=at
    q.scale=Vector3.ONE*radius*.36
    q.set_instance_shader_parameter("seed",rng.randf()*38.)
    q.set_instance_shader_parameter("tint",tint)
    q.reset_physics_interpolation()
    events.append({"node":q,"type":1,"time":.0,"ttl":ttl,"v":drift,"color":tint,"size":radius})
    plumes+=1

func fragment(at:Vector3,motion:Vector3,kind:String):
    var q
    if kind in CASINGS:
        q=Art.attach(self,kind)
        dropped+=1
    else:
        q=MeshInstance3D.new()
        var mesh=BoxMesh.new()
        var m=StandardMaterial3D.new()
        if kind=="spark":
            sparks+=1
            m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
            m.albedo_color=Color(7.,3.1,.55)
            mesh.size=Vector3(.005,.005,.064)
        else:
            m.albedo_color=Color("776d60").lightened(.45*rng.randf())
            mesh.size=Vector3(.021,.013,.016)*rng.randf_range(.45,1.32)
        mesh.material=m
        q.mesh=mesh
        add_child(q)
    q.global_position=at
    q.reset_physics_interpolation()
    events.append({"node":q,"type":2,"time":.0,"ttl":3.9 if kind in CASINGS else rng.randf_range(.29,.73),"v":motion,"spin":noise3()*21.,"kind":kind,"bounces":0})

func flare(at:Vector3,axis:Vector3,across:Vector3,length:float,width:float,cold:bool):
    var q=MeshInstance3D.new()
    q.mesh=jet
    q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    q.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    add_child(q)
    var normal=axis.cross(across).normalized()
    q.global_transform=Transform3D(Basis(axis*length,normal.cross(axis)*width,normal),at+axis*length*.46)
    q.set_instance_shader_parameter("seed",rng.randf()*84.)
    q.set_instance_shader_parameter("cold",1. if cold else .0)
    events.append({"node":q,"type":3,"time":.0,"ttl":.096 if cold else .072})

func arc(at:Vector3,end:Vector3):
    var length=at.distance_to(end)
    if length<.001:return
    arcs+=1
    var axis=at.direction_to(end)
    var side=axis.cross(UP if absf(axis.y)<.96 else Vector3.RIGHT).normalized()
    for core in [true,false]:
        var q=MeshInstance3D.new()
        var beam=CylinderMesh.new()
        beam.radial_segments=10
        beam.rings=0
        beam.height=length
        beam.top_radius=.009 if core else .045
        beam.bottom_radius=.003 if core else .023
        var mat=StandardMaterial3D.new()
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
        mat.albedo_color=Color(1.6,4.,5.,.82) if core else Color(.04,.61,1.,.22)
        beam.material=mat
        q.mesh=beam
        q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        q.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
        add_child(q)
        q.global_transform=Transform3D(Basis(side,axis,side.cross(axis)),(at+end)*.5)
        events.append({"node":q,"type":4,"time":.0,"ttl":.085 if core else .131})
    if length<111.:
        flash(end,.92,1.2,.115,true)
        puff(end-axis*.043,UP*.11,.27,.15,Color(.33,2.44,3.5,.74))

func discharge(at:Vector3,direction:Vector3,eject:Vector3,side:Vector3,slot:int):
    var cold=slot==6
    var scale=[.82,1.06,0.,1.42,.78,0.,.95][slot]*rng.randf_range(.91,1.1)
    var right=side.slide(direction)
    if right.length_squared()<1e-8:
        right=direction.cross(UP if absf(direction.y)<.98 else Vector3.RIGHT)
    right=right.normalized()
    var top=direction.cross(right)
    flash(at,2.28*scale,2.2*scale,.073,cold)
    var hot=Color(.37,3.2,5.,.93) if cold else Color(5.7,2.15,.43,1.1)
    puff(at+direction*.041,direction*.2,.147*scale,.068,hot)
    flare(at,direction,top,.38*scale,.236*scale,cold)
    flare(at,direction,right,.32*scale,.218*scale,cold)
    var ports=[3,2,0,5,4,0,4][slot]
    var angle=rng.randf_range(-.15,.15)
    for i in ports:
        var radial=right.rotated(direction,angle+TAU*i/ports)
        var axis=(radial+direction*(.24 if slot==1 else .66)).normalized()
        flare(at,axis,radial.cross(direction),rng.randf_range(.103,.192)*scale,.066*scale,cold)
    if cold:return
    puff(at+direction*.12,UP*.31+direction*.44,.48*scale,.55,Color(.72,.71,.66,.45))
    for i in (5 if slot==3 else 2):
        fragment(at+direction*.045,direction*3.7+noise3()*2.6,"spark")
    if slot!=3:
        var kind={0:"short_case",1:"shell",4:"swift_case"}[slot]
        fragment(eject,side*1.87+UP*1.82+noise3()*.46,kind)
        puff(eject,side*.31+UP*.37,.153,.29,Color(.62,.63,.59,.31))

# Secondary sound comes from nearby architecture. Keep the direct
# mechanical layer audible even when the camera is pulled back.
func reflect_sound(origin:Vector3,forward:Vector3):
    var side=forward.cross(UP).normalized()
    var wall={}
    var closest=26.
    for v in [side,-side,forward,UP]:
        var hit=world.armory.ray(origin,origin+v*closest)
        if not hit:continue
        var dist=origin.distance_to(hit.position)
        if dist<1.3:continue
        closest=dist
        wall=hit
    if wall:
        var gain=.14 if world.climate.inside(origin) else .081
        world.sound.at("kit_echo",wall.position,gain,rng.randf_range(.87,1.04),54.)

func pulse(at:Vector3,dir:Vector3)->Node3D:
    var q=Node3D.new()
    add_child(q)
    q.global_position=at
    q.basis=Basis.looking_at(-dir,UP)
    for j in 2:
        var streak=MeshInstance3D.new()
        var mesh=SphereMesh.new()
        var mat=StandardMaterial3D.new()
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.albedo_color=Color(6.,2.7,.73) if j==0 else Color(2.5,.38,.052,.41)
        if j:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        mesh.material=mat
        streak.mesh=mesh
        streak.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        streak.scale=Vector3(.033,.033,.44) if j==0 else Vector3(.079,.079,.65)
        streak.position.z=-streak.scale.z*.43
        q.add_child(streak)
    var glow=OmniLight3D.new()
    glow.omni_range=1.82
    glow.light_color=Color("ff7136")
    glow.light_energy=1.68
    q.add_child(glow)
    q.reset_physics_interpolation()
    flash(at,1.65,2.4,.082)
    puff(at,dir*.74,.177,.105,Color(3.5,1.83,.38,1.16))
    return q

func pulse_hit(at:Vector3,normal:Vector3):
    flash(at,.96,1.53,.13)
    puff(at+normal*.12,normal*.26,.32,.23,Color(2.6,1.37,.41,.83))
    for i in 7:fragment(at+normal*.04,(normal+noise3())*2.75,"spark")

func burst(at:Vector3):
    flash(at+UP*.48,3.7,9.,.27)
    for i in 19:
        var d=noise3().normalized()
        d.y=absf(d.y)
        var fire=i<7
        var tint=Color(3.,1.1,.31,1.39) if fire else Color(.095,.081,.069,1.19)
        puff(at+d*.59,d*(3.44 if fire else 1.69)+UP*rng.randf_range(.49,1.87),rng.randf_range(1.76,3.67),rng.randf_range(.32,.61) if fire else rng.randf_range(1.8,3.14),tint)
    for i in 12:
        var out=Vector3.BACK.rotated(UP,TAU*i/12.)
        puff(at+out*.61+UP*.08,out*4.1+UP*.32,1.62,1.57,Color(.38,.306,.215,.73))
    for i in 44:
        var d=noise3().normalized()
        fragment(at+UP*.084,(d+UP*.74)*rng.randf_range(2.67,10.),"spark" if i%3 else "grit")
    var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+UP*.14,at-UP*2.5,5,[world.player.get_rid()]))
    if hit:scar(hit,.86,"soot")

func mark_body(person,bone:int,where:Vector3,direction:Vector3):
    var skeleton=person.rig
    var xf=skeleton.global_transform*skeleton.get_bone_global_pose(bone)
    var slot=int(skeleton.get_meta("next_mark",0))
    skeleton.set_meta("next_mark",(slot+1)%3)
    hits+=1
    for e in injuries:
        if e.rig==skeleton and e.slot==slot:injuries.erase(e);break
    injuries.append({"rig":skeleton,"mesh":person.figure,"slot":slot,"bone":bone,"offset":xf.affine_inverse()*where,"normal":xf.basis.inverse()*direction,"age":.0})
    spray(where,direction,1.)
    world.sound.at("kit_thud",where,.51,rng.randf_range(.92,1.04))

func remove_marks(body):
    if not is_instance_valid(body):return
    for i in range(pits.size()-1,-1,-1):
        var mark=pits[i]
        if not is_instance_valid(mark):pits.remove_at(i)
        elif mark.get_parent()==body:
            mark.queue_free()
            pits.remove_at(i)

func ripple(where:Vector3,amount:float):
    if rings.size()>=16:rings.pop_front()
    rings.append(Vector4(where.x,where.z,.0,amount))

func upload_rings():
    if not world or not world.tide.water:return
    var waves=PackedVector4Array(rings)
    world.tide.water.set_shader_parameter("contact_count",waves.size())
    if not waves.is_empty():
        waves.resize(16)
        world.tide.water.set_shader_parameter("contacts",waves)

func bead(at:Vector3,v:Vector3,width:float,water:bool):
    var q=MeshInstance3D.new()
    q.mesh=water_mesh if water else red_mesh
    q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(q)
    q.global_position=at
    q.scale=Vector3.ONE*width
    q.reset_physics_interpolation()
    droplets.append({"node":q,"v":v,"r":width,"water":water,"age":.0})

func splash(where:Vector3,direction:Vector3,power:float):
    ripple(where,power)
    world.sound.at("kit_spray",where,.43*power,rng.randf_range(.92,1.13),62.)
    var kick=direction.slide(UP)*.73
    for i in int(38*power):
        var out=Vector3.BACK.rotated(UP,rng.randf()*TAU)
        var cone=rng.randf()
        var velocity=out*(.24+cone*1.61)+kick+UP*(4.26-cone*2.42)*rng.randf_range(.51,1.18)
        bead(where+UP*.02+out*.035,velocity*sqrt(power),rng.randf_range(.007,.031)*sqrt(power),true)
    for i in 6:
        var f=Vector3.BACK.rotated(UP,i*TAU/6.)
        puff(where+UP*.062+f*.033,(f*.65+UP*rng.randf_range(.98,2.47)+kick)*power,.27*power,.19+.116*rng.randf(),Color(.72,.85,.915,.87))

func spray(where:Vector3,direction:Vector3,scale_:float):
    blood_events+=1
    var out=-direction.normalized()
    for i in int(42*scale_):
        var small=i%3!=0
        var jitter=noise3().normalized()
        var v=(out*rng.randf_range(.39,1.51)+jitter*.96+UP*.26)*rng.randf_range(.69,2.73)
        var radius=rng.randf_range(.006,.012) if small else rng.randf_range(.012,.024)
        bead(where+out*.021+jitter*.016,v*sqrt(scale_),radius*sqrt(scale_),false)
    for j in 3:
        puff(where+out*.026,out*.91+noise3()*.44,.33*scale_,.21,Color(.19,.006,.004,.79))

func stain(hit,r:float):
    if not is_instance_valid(hit.collider) or hit.normal.length_squared()<.5:return
    var q=MeshInstance3D.new()
    q.mesh=red_mesh
    q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    hit.collider.add_child(q)
    q.global_position=hit.position+hit.normal*.0013
    q.global_basis=Basis.looking_at(-hit.normal,UP if absf(hit.normal.y)<.96 else Vector3.RIGHT)
    q.rotate_object_local(Vector3.BACK,rng.randf()*TAU)
    q.scale=Vector3(r*1.5,r*2.2,.002)
    q.reset_physics_interpolation()
    stains.append({"node":q,"age":.0})
    if stains.size()>168:
        var old=stains.pop_front()
        if is_instance_valid(old.node):old.node.queue_free()

func fluids(dt:float):
    var dirty=not rings.is_empty()
    for j in range(rings.size()-1,-1,-1):
        rings[j].z+=dt
        if rings[j].z>1.74:rings.remove_at(j)
    for i in range(stains.size()-1,-1,-1):
        var e=stains[i]
        if not is_instance_valid(e.node):
            stains.remove_at(i)
            continue
        e.age+=dt
        if e.age>21.:
            e.node.queue_free()
            stains.remove_at(i)
        elif e.age>16.:e.node.transparency=smoothstep(16.,21.,e.age)
    for i in range(droplets.size()-1,-1,-1):
        var e=droplets[i]
        var q=e.node
        e.age+=dt
        e.v.y-=9.81*dt
        e.v*=exp(-dt*(.44 if e.water else .88))
        var next=q.position+e.v*dt
        var hit=world.armory.contact(q.position,next)
        if hit or e.age>1.65:
            if hit.has("water"):
                if e.water:
                    wet_falls+=1
                    if e.r>.021 and wet_falls%5==0:ripple(hit.position,.13)
            elif hit and not e.water and e.r>.010:stain(hit,e.r)
            q.queue_free()
            droplets.remove_at(i)
        else:
            q.position=next
            var v=e.v.normalized()
            if v.is_zero_approx():v=UP
            q.basis=Basis.looking_at(-v,UP if absf(v.y)<.97 else Vector3.RIGHT)
            q.scale=Vector3(e.r,e.r,e.r+minf(.073,e.v.length()*.013))
    if dirty or not rings.is_empty():upload_rings()

func impact(hit,material:String):
    var at=hit.position+hit.normal*.013
    var steel=material=="metal"
    scar(hit,.041 if steel else .064,material)
    world.sound.at("kit_ping" if steel else "kit_chip",at,.43,rng.randf_range(.89,1.15))
    for j in (11 if steel else 6):
        var out=(noise3()+hit.normal*1.17).normalized()
        fragment(at,out*rng.randf_range(1.1,5.9),"spark" if steel else "grit")
    puff(at,hit.normal*.58+UP*.45,.45,.57,Color(.62,.58,.51,.44 if steel else .88))

func scar(hit,radius:float,style:String):
    # Concentric, torn lips around a dark recessed centre. Randomize both
    # the silhouette and individual facets, preserving shared seam vertices.
    var mesh=SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    var steel=style=="metal"
    var c=[Color("0b0808"),Color("211b17"),Color("4f4840"),Color("b8aea2"),Color("867b6b")]
    if steel:c=[Color("07080a"),Color("141619"),Color("414449"),Color("c5c6c4"),Color("757472")]
    if style=="soot":c=[Color("211e1a"),Color("25211e"),Color("302d29"),Color("3e3932"),Color("554f45")]
    var rings=[]
    var count=23
    for i in count:
        var t=TAU*i/count
        var v=Vector3(cos(t),sin(t),.0)
        var raw=rng.randf_range(.69,1.12)
        var group=[]
        for r in 5:
            var z=[.0009,.0014,.0034,.0062,.0011][r]
            var extent=[.0,.23,.37,.54,1.][r]*raw
            group.append(v*extent*radius+Vector3.BACK*z)
        rings.append(group)
    for i in count:
        var next=(i+1)%count
        for k in 4:
            var tone=rng.randf_range(.64,1.11)
            for corner in [[i,k],[i,k+1],[next,k+1],[i,k],[next,k+1],[next,k]]:
                var col=c[corner[1]]*tone
                col.a=.0 if corner[1]==4 else 1.
                mesh.set_color(col)
                mesh.set_normal(Vector3.BACK)
                mesh.add_vertex(rings[corner[0]][corner[1]])
    var q=MeshInstance3D.new()
    q.mesh=mesh.commit()
    var mat=StandardMaterial3D.new()
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.vertex_color_use_as_albedo=true
    mat.vertex_color_is_srgb=true
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.roughness=.36 if steel else .95
    mat.metallic=.42 if steel else .0
    q.material_override=mat
    q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    hit.collider.add_child(q)
    q.global_position=hit.position
    q.global_basis=Basis.looking_at(-hit.normal,UP if absf(hit.normal.y)<.97 else Vector3.RIGHT)
    q.reset_physics_interpolation()
    pits.append(q)
    if pits.size()>120:
        var old=pits.pop_front()
        if is_instance_valid(old):old.queue_free()

func tick(dt:float):
    fluids(dt)
    for i in range(pits.size()-1,-1,-1):
        if not is_instance_valid(pits[i]):pits.remove_at(i)
    for i in range(injuries.size()-1,-1,-1):
        var e=injuries[i]
        if not is_instance_valid(e.rig) or not is_instance_valid(e.mesh):
            injuries.remove_at(i)
            continue
        e.age+=dt
        var bone=e.rig.get_bone_global_pose(e.bone)
        var pt=bone*e.offset
        var dir=bone.basis*e.normal
        var radius=(.041+.024*smoothstep(.0,1.8,e.age))*(1.-smoothstep(27.,36.,e.age))
        e.mesh.set_instance_shader_parameter("scar_"+str(e.slot),Vector4(pt.x,pt.y,pt.z,radius))
        e.mesh.set_instance_shader_parameter("strike_"+str(e.slot),dir)
        if e.age>=36.:injuries.remove_at(i)
    for i in range(events.size()-1,-1,-1):
        var e=events[i]
        var node=e.node
        e.time+=dt
        var t=e.time/e.ttl
        if t>=1.:
            events.remove_at(i)
            node.queue_free()
            continue
        if e.type==0:node.light_energy=e.power*(1.-t)*(1.-t)
        elif e.type==1:
            node.position+=e.v*dt*(1.-t*.78)
            node.scale=Vector3.ONE*e.size*(.36+1.24*sqrt(t))
            var c=e.color
            c.a*=1.-smoothstep(.03,1.,t)
            node.set_instance_shader_parameter("tint",c)
            node.set_instance_shader_parameter("age",t)
        elif e.type==3:node.set_instance_shader_parameter("age",t)
        elif e.type==4:node.transparency=t*t
        elif e.bounces<3:
            e.v.y-=9.81*dt
            var to=node.position+e.v*dt
            var cast=PhysicsRayQueryParameters3D.create(node.position,to,5,[world.player.get_rid()])
            var hit=get_world_3d().direct_space_state.intersect_ray(cast)
            if hit:
                node.position=hit.position+hit.normal*.006
                e.v=e.v.bounce(hit.normal)*.41
                if e.kind in CASINGS and not e.bounces:world.sound.at("kit_ping",hit.position,.063,.82 if e.kind=="hull" else rng.randf_range(1.32,1.64),13.)
                e.bounces+=1
            else:node.position=to
            if e.kind=="spark" and e.v.length_squared()>1e-8:
                var axis=e.v.normalized()
                node.basis=Basis.looking_at(axis,UP if absf(axis.y)<.98 else Vector3.RIGHT)
            else:node.rotation+=e.spin*dt
            if e.bounces>=3:node.rotation=Vector3(0.,node.rotation.y,.0)
