extends CharacterBody3D
## A resident taking part in play. Uses the live floor and barriers so the
## defender cannot run straight through a net or stand inside the player.
const Person=preload("res://scripts/person.gd")
const Shapes=preload("res://scripts/objects.gd")
const Pose=preload("res://scripts/sport_pose.gd")
var body=Person.new()
var motion=Pose.new()
var slot=-1
var timer:=.0
var target=Vector3.ZERO
var look=Vector3.ZERO
var grace=.0
var shadow
var role=""
var jump_velocity=.0
var fast=.0

func make(i:int,at:Vector3,type:String):
    slot=i
    role=["hero","ally","rival","goalie"][i]
    name=role
    collision_layer=4
    collision_mask=5
    floor_snap_length=.232
    safe_margin=.005
    var c=CollisionShape3D.new()
    c.shape=CapsuleShape3D.new()
    c.shape.radius=.29
    c.shape.height=1.706
    c.position.y=.853
    add_child(c)
    add_child(body)
    body.wear(["lin","cheng","lu","shu"][i],[0,2,3,6][i])
    motion.setup(body,type if i==2 else "")
    shadow=Shapes.drop_shadow(self,.92,1.2,.54)
    position=at+Vector3.UP*.046
    rotation.y=.0 if i==1 else PI
    target=position
    grace=.48
    reset_physics_interpolation()

func jog(dt:float,field,pace:float):
    timer+=dt
    grace=maxf(.0,grace-dt)
    var before=position
    var delta=target-position
    delta.y=.0
    var run=delta.normalized()*minf(pace,delta.length()*5.1)
    var body_v=Vector3(velocity.x,0,velocity.z).rotated(Vector3.UP,-field.rotation.y)
    body_v=body_v.move_toward(run,dt*18.1)
    var y=-.29 if is_on_floor() else maxf(-11.,velocity.y-9.81*dt)
    if jump_velocity>.0 and is_on_floor():y=jump_velocity
    jump_velocity=.0
    velocity=Vector3(body_v.x,y,body_v.z).rotated(Vector3.UP,field.rotation.y)
    move_and_slide()
    if position.y<-.36:
        position=Vector3(position.x,.06,position.z)
        velocity.y=.0
    var face=look-position
    if face.x*face.x+face.z*face.z>.001:
        rotation.y=rotate_toward(rotation.y,atan2(face.x,face.z),dt*11.5)
    var v=position-before
    fast=Vector2(v.x,v.z).length()/dt
    body.animate(dt,fast,"walk" if is_on_floor() else "jump")
    shadow.visible=position.y<.123
    shadow.position.y=maxf(.01,.018-position.y)
    if body.movement.foot_hits and fast>3. and grace<=.0 and position.distance_to(field.local_hero())<9. and field.age-last_sound>.53:
        last_sound=field.age
        field.world.sound.at("court_step" if field.kind!="soccer" else "court_turf",global_position,.028,1.+sin(timer)*.17,13.)

var last_sound=-1.

func animate_game(dt:float,field):
    motion.animate(dt,field.kind,field.to_global(field.ball.p),field.owner_id==slot,.0,
        field.is_net() and field.ball.v.z>.0,.0)

