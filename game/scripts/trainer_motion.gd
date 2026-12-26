extends RefCounted
## Lightweight three-axis flight trainer. All lengths in metres, speeds in
## m/s and angles in radians. The free remote glider retains its own controls.
const G=9.81
const Q=.0153 # 0.5 * sea-level air density * wing area / mass
const FLOOR=.17
const HEIGHT=1.085
const CENTER=550.
const HALF=191.
const WIDTH=11.
const SPAWN=Vector3(-166.,FLOOR+HEIGHT,CENTER)
const ROTATE=23.
var pos:=SPAWN
var heading:=PI*.5
var pitch:=.0
var bank:=.0
var speed:=.0
var climb:=.0
var power:=.0
var lift:=.0
var alpha:=.0
var yaw_rate:=.0
var pitch_rate:=.0
var roll_rate:=.0
var flaps:=false
var grounded:=true
var stall:=false
var brake:=false
var failed:=""
var took_off:=false
var landed:=false
var contact_speed:=.0
var stop_done:=false
var seconds:=.0
var airborne:=.0
var peak:=.0

func frame()->Basis:
    return Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.BACK,bank)

func velocity()->Vector3:
    return Vector3(sin(heading)*speed,climb,cos(heading)*speed)

func altitude()->float:
    return maxf(.0,pos.y-FLOOR-HEIGHT)

func gear_height()->float:
    var sag=cos(pitch)*cos(bank)
    var main=(HEIGHT-.213)*sag+.213+.46*sin(pitch)+.858*absf(sin(bank))*cos(pitch)
    var nose=(HEIGHT-.168)*sag+.168-1.46*sin(pitch)
    return maxf(main,nose)

func on_strip()->bool:
    return absf(pos.x)<HALF and absf(pos.z-CENTER)<WIDTH-.94

func final_approach():
    pos=Vector3(-396.,17.5,CENTER)
    speed=26.
    climb=-1.69
    power=.23
    flaps=true
    grounded=false
    took_off=true
    pitch=.006

func end(reason:String):
    failed=reason
    power=.0
    speed=.0
    climb=.0
    stall=false
    brake=false

func step(dt:float,stick:float,roll:float,throttle:float,wheel_brake:bool,grip:float):
    if failed!="":return
    seconds+=dt
    brake=wheel_brake and grounded
    power=clampf(power+throttle*dt*.75,.0,1.)
    var v=sqrt(speed*speed+climb*climb)
    var q=Q*v*v
    var flight_path=atan2(climb,maxf(1.,speed))
    var base=.285+(.347 if flaps else .0)
    var trim=clampf((G/maxf(1.,q*(.28+.72*cos(bank)))-base)/4.68,-.055,.165)
    if grounded:
        var turn=smoothstep(.1,4.1,speed)
        yaw_rate=-roll*turn*lerpf(.56,.146,smoothstep(4.,24.,speed))
        bank=.0
        roll_rate=.0
        var response=smoothstep(13.,ROTATE,speed)
        var desired=maxf(.0,stick)*.211*response
        pitch=move_toward(pitch,desired,dt*.42)
        pitch_rate=.0
        stall=false
    else:
        airborne+=dt
        # Spring-loaded controls trim toward a level attitude. There is no
        # direct command for height. Under-speed the nose loses authority.
        var desired_bank=roll*1.03
        roll_rate+=dt*((desired_bank-bank)*11.-roll_rate*5.)
        bank=clampf(bank+roll_rate*dt,-1.12,1.12)
        var authority=smoothstep(10.,23.,v)
        var desired=trim+stick*(.237 if stick>=.0 else .27)
        if flaps:
            # Approach trim trades power for descent rate. The pilot can
            # override it throughout the glide and flare with the stick.
            desired=trim+clampf((power-.46)*.26,-.09,.038)+stick*.14
        elif stick>.0:
            desired=minf(desired,.215+.19*smoothstep(1.2,4.5,airborne))
        desired=lerpf(-.44,desired,authority)
        if stall:desired=minf(desired,flight_path+.07)
        pitch_rate+=((desired-pitch)*11.8-pitch_rate*5.35)*dt
        pitch=clampf(pitch+pitch_rate*dt,-.57,.49)
    alpha=clampf(pitch-flight_path,-.66,.68)
    var separated=smoothstep(.247,.405,absf(alpha))
    var cl=clampf(base+4.68*alpha,-1.21,1.454)
    cl=lerpf(cl,signf(alpha)*.43,separated)
    var cd=.044+.058*cl*cl+.48*separated+(.034 if flaps else .0)
    lift=q*cl
    var drag=q*cd
    var thrust=power*4.42/(1.+v*.020)
    var vertical=lift*cos(bank)
    var ax=thrust*cos(pitch)-drag*cos(flight_path)-vertical*sin(flight_path)
    var ay=thrust*sin(pitch)-G+vertical*cos(flight_path)-drag*sin(flight_path)
    if grounded and not brake and ay>.02 and speed>16.:
        grounded=false
        took_off=true
        landed=false
        airborne=.0
    if grounded:
        var load=clampf(1.-lift/G,.12,1.)
        var oppose=load*(.245+(6.8*grip if brake else .0))
        speed=maxf(.0,speed+dt*(ax-oppose))
        climb=.0
    else:
        yaw_rate=-lift*sin(bank)/maxf(speed,8.)
        speed=maxf(.0,speed+ax*dt)
        climb+=ay*dt
        stall=alpha>.267 or (v<20.6 and alpha>.14) or (stall and v<22.7 and alpha>.074)
    heading=wrapf(heading+yaw_rate*dt,-PI,PI)
    pos+=velocity()*dt
    peak=maxf(peak,altitude())
    if not grounded and climb>.0 and on_strip() and airborne<.54:
        # Ground reaction still supports the mains while rotating onto them.
        pos.y=maxf(pos.y,FLOOR+gear_height())
    if not grounded and pos.y<=FLOOR+gear_height() and climb<=.0:
        contact_speed=-climb
        if not on_strip():
            end("偏离跑道")
            return
        if absf(bank)>.119 or absf(cos(heading))>.229 or pitch<-.087:
            end("接地姿态不稳")
            return
        if contact_speed>3.28 or speed>36.:
            end("接地速度过大")
            return
        grounded=true
        landed=took_off and peak>3.
        stall=false
        climb=.0
        bank=.0
    if grounded:
        pos.y=FLOOR+gear_height()
        if not on_strip():end("冲出跑道")
        elif landed and speed<.36 and power<.12:stop_done=true
    elif absf(pos.x)>1210. or absf(pos.z)>1210. or altitude()>336.:
        end("超出训练空域")
