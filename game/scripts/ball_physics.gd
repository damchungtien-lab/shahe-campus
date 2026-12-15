extends RefCounted
## Lightweight sports ball in the court's local frame. Analytic damped flight
## between contact impulses keeps the shooting guide and simulation in sync.
const UP=Vector3.UP
const G=Vector3.DOWN*9.81
const BALLS={
    "basket":[.1195,.766,.073,.55],
    "soccer":[.1104,.623,.134,.69],
    "tennis":[.0335,.73,.267,.52],
    "volley":[.106,.59,.233,.61]}
var kind=""
var radius=.1
var bounce=.7
var drag=.0
var friction=.5
var p=Vector3.ZERO
var v=Vector3.ZERO
var omega=Vector3.ZERO
var turn=Basis.IDENTITY
var previous=Vector3.ZERO
var flight_time:=.0
var rolling=false
var bounces=0
var surface_hits=0
var rim_hits=0
var board_hits=0
var post_hits=0
var net_hits=0
var ground_timer=.0
var rim_timer=.0
var after_score=.0

func use(type:String):
    kind=type
    var opt=BALLS[type]
    radius=opt[0]
    bounce=opt[1]
    drag=opt[2]
    friction=opt[3]
    v=Vector3.ZERO
    omega=Vector3.ZERO
    turn=Basis.IDENTITY
    rolling=false
    flight_time=.0
    surface_hits=0
    rim_hits=0
    board_hits=0
    post_hits=0
    net_hits=0
    after_score=.0

func launch(origin:Vector3,speed:Vector3,spin:Vector3=Vector3.ZERO):
    p=origin
    v=speed
    omega=spin
    rolling=false
    bounces=0
    flight_time=.0
    ground_timer=.0
    rim_timer=.0
    after_score=.0

func hold(point:Vector3):
    previous=p
    p=point
    v=Vector3.ZERO
    flight_time=.0
    bounces=0

func rotate_ball(dt:float):
    var n=omega.length()
    if n>.01:turn=(Basis(omega/n,n*dt)*turn).orthonormalized()

func factor(t:float)->float:
    return (1.-exp(-drag*t))/drag

func ballistic(a:Vector3,dest:Vector3,t:float)->Vector3:
    var s=factor(maxf(.035,t))
    return (dest-a-G*((t-s)/drag))/s

func future(a:Vector3,speed:Vector3,t:float)->Vector3:
    var s=factor(t)
    return a+speed*s+G*((t-s)/drag)

func reflect(normal:Vector3,restitution:float,grip:float)->float:
    var n_speed=v.dot(normal)
    if n_speed>=0.:return .0
    var impact=-(1.+restitution)*n_speed
    var arm=-normal*radius
    var slip=(v+omega.cross(arm)).slide(normal)
    var tangential=(-slip*.39).limit_length(grip*impact)
    v+=normal*impact+tangential
    omega+=arm.cross(tangential)/(.625*radius*radius)
    omega=omega.limit_length(296.)
    return -n_speed

func cylinder(axis:Vector3,r:float,elasticity:float)->float:
    var delta=p-axis
    var length=delta.length()
    if length>=r+radius or length<.000002:return .0
    var n=delta/length
    p+=n*(r+radius-length+.00007)
    return reflect(n,elasticity,.23)

func basketball(game):
    if absf(p.z)<game.half_z-2.74 or absf(p.x)>1.31 or p.y<2.11 or p.y>4.27:return
    var sign_z=signf(p.z)
    var center=game.target(sign_z)
    var board_z=(game.half_z-1.17)*sign_z
    var wall=Vector3(clampf(p.x,-.91,.91),clampf(p.y,center.y-.10,center.y+.98),board_z)
    var board=cylinder(wall,.028,.718)
    if board>.16:
        game.impact("court_board",board)
        board_hits+=1
    var ring=p-center
    var radial=Vector3(ring.x,0.,ring.z)
    var r=radial.length()
    if r>.0001 and absf(r-.239)<radius+.025:
        var hit=cylinder(center+radial*.239/r,.022,.63)
        if hit>.093 and rim_timer<=.0:
            rim_timer=.065
            rim_hits+=1
            game.impact("court_rim",hit)
    if after_score<=.0 and previous.y>=center.y and p.y<center.y and v.y<.0:
        var alpha=(previous.y-center.y)/maxf(.00001,previous.y-p.y)
        var crossing=previous.lerp(p,alpha)
        if crossing.distance_to(center)<.154:
            after_score=.56
            game.basket_good(sign_z)
    if after_score>.0 and r<.235 and ring.y<.0 and ring.y>-.466:
        # Tangential net drag loosens after the ball pulls through the cord.
        var q=1.-(-ring.y/.466)
        v.x*=.925
        v.z*=.925
        v-=radial*.16*q
        v.y=maxf(v.y,-4.21)

func soccer(game):
    var dist=absf(p.z)-game.half_z
    if dist<-.46 or absf(p.x)>4.16:return
    var sign_z=signf(p.z)
    var goal=sign_z*game.half_z
    var crossbar=Vector3(clampf(p.x,-3.66,3.66),game.goal_height,goal)
    var bar=cylinder(crossbar,.065,.59)
    var post=cylinder(Vector3(signf(p.x)*3.66,clampf(p.y,.0,game.goal_height),goal),.065,.634)
    if maxf(bar,post)>.4:
        post_hits+=1
        game.impact("court_rim",maxf(bar,post)*.72)
    if dist>=radius and absf(previous.z)<game.half_z+radius and absf(p.x)<3.66-radius and p.y<game.goal_height-radius and after_score<=.0:
        after_score=1.4
        game.goal(sign_z)
    if dist<.0 or dist>1.69 or p.y>game.goal_height+.061:return
    if dist>1.27 and absf(p.x)<3.78:
        p.z=sign_z*(game.half_z+1.269)
        if reflect(Vector3.FORWARD*sign_z,.19,.44)>1.:
            net_hits+=1
            game.impact("court_net",6.1)
    if absf(absf(p.x)-3.66)<radius and absf(previous.x)<3.66:
        p.x=signf(p.x)*(3.66-radius)
        reflect(Vector3.LEFT*signf(p.x),.14,.366)

func net(game):
    if absf(p.z)>.22+radius or absf(p.x)>game.half_x+.602:return
    if previous.z*p.z<=.0 and previous.z!=p.z and p.y>=game.net_height+radius:
        game.crossed_net()
    if absf(p.z)<radius+.026 and p.y<game.net_height+radius:
        var n=signf(previous.z)
        if absf(n)<.001:n=-signf(v.z)
        p.z=n*(radius+.027)
        v.z=absf(v.z)*n*.119
        v.x*=.43
        v.y=minf(.3,v.y*.31)
        net_hits+=1
        game.impact("court_net",4.7)
        game.net_fault()

func floor_hit(game,dt:float):
    if p.y>radius+.00011:
        rolling=false
        return
    p.y=radius
    if v.y<-.46:
        var energy=reflect(UP,bounce,.267)
        if ground_timer<=.0:
            surface_hits+=1
            ground_timer=.066
            bounces+=1
            game.ground_touch(energy)
            if v.y<.31:v.y=.0
    if absf(v.y)<=.46:
        rolling=true
        v.y=.0
        var slip=v+omega.cross(-UP*radius)
        var adjust=(-slip*.39).limit_length(dt*9.81*friction)
        v+=adjust
        omega+=(-UP*radius).cross(adjust)/(.625*radius*radius)
        v=v.move_toward(Vector3.ZERO,dt*(.61 if kind=="soccer" else .84))
        omega=omega.move_toward(Vector3.ZERO,dt*2.3)
    else:rolling=false

func step(dt:float,game):
    var count=clampi(ceili(dt*v.length()/(radius*.49)),3,20)
    var h=dt/count
    var damp=exp(-h*drag)
    var advance=(1.-damp)/drag
    for i in count:
        previous=p
        flight_time+=h
        ground_timer-=h
        rim_timer-=h
        after_score=maxf(.0,after_score-h)
        # Off-axis rotation is visible on long shots. Use the familiar drag
        # solution for free flight and bound the spin term at high speed.
        var magnus=omega.cross(v).limit_length(970.)*{"basket":.00018,"soccer":.00191,"tennis":.00136,"volley":.00063}[kind]
        var accel=G+magnus
        p+=v*advance+accel*((h-advance)/drag)
        v=v*damp+accel*advance
        omega*=exp(-.22*h)
        match kind:
            "basket":basketball(game)
            "soccer":soccer(game)
            _:net(game)
        floor_hit(game,h)
        if game.owner_id!=-1:break
    rotate_ball(dt)

