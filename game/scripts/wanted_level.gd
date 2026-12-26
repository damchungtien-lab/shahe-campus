extends RefCounted
## A single cause can report sound, a collision and multiple reactions in
## one physics tick. The strongest report replaces the earlier credit in
## the same short interval. The score is never a direct number of stars.
const EPS=.00001
const GROUP_SECONDS=3.25
const VALUE=[0,12,35,96]
const FLOOR=[0,1,34,96,258,680]
const MINOR_CEILING=60
const SERIOUS_GAP=32.
const FOUR_SPAN=40.
const FIVE_SPAN=150.
const FOUR_HOLD=65.
var level:=0
var score:=.0
var window:=.0
var strongest:=0
var credited:=.0
var serious:=0
var span:=.0
var quiet:=.0
var since_major:=.0
var fourth_age:=.0
var at_four:=0

func reset(to:=0):
    level=clampi(to,0,5)
    score=FLOOR[level]
    window=.0
    strongest=0
    credited=.0
    quiet=.0
    clear_streak()

func clear_streak():
    serious=0
    span=.0
    since_major=.0
    at_four=0
    fourth_age=.0

func tick(dt:float):
    if level==0:return
    window=maxf(.0,window-dt)
    quiet+=dt
    if serious>0:
        span+=dt
        since_major+=dt
        if level==4:fourth_age+=dt
        if since_major>=SERIOUS_GAP-EPS:clear_streak()
    # Interest decays within the current band. Only the search countdown,
    # returning a vehicle or completing a stop can remove a star.
    if quiet>12.:
        score=maxf(FLOOR[level],score-minf(dt,quiet-12.)*1.25)

func record(severity:int)->bool:
    if severity<=0:return false
    severity=mini(3,severity)
    if window<=EPS:
        window=GROUP_SECONDS
        strongest=0
        credited=.0
    quiet=.0
    if severity<=strongest:return false
    if severity>=2 and strongest<2:
        serious+=1
        if level==4:at_four+=1
        since_major=.0
    strongest=severity
    var extra=VALUE[severity]-credited
    if severity==1:extra=clampf(extra,.0,maxf(.0,MINOR_CEILING-score))
    var previous=score
    var ceiling=3
    # Passing time or repeating minor infractions cannot unlock the high
    # bands. A fresh serious event has to cross each band separately.
    if severity>=2 and level>=3 and serious>=6 and span>=FOUR_SPAN-EPS:ceiling=4
    if severity>=2 and level==4 and serious>=18 and span>=FIVE_SPAN-EPS and fourth_age>=FOUR_HOLD-EPS and at_four>=8:ceiling=5
    ceiling=maxi(level,ceiling)
    var cap=FLOOR[ceiling+1]-1 if ceiling<5 else FLOOR[5]
    score=minf(cap,score+extra)
    credited+=score-previous
    while level<ceiling and score>=FLOOR[level+1]:level+=1
    return true

func snapshot()->Dictionary:
    if not level:return {}
    return {"score":score,"window":window,"strongest":strongest,"credited":credited,
        "serious":serious,"span":span,"quiet":quiet,"since_major":since_major,
        "fourth_age":fourth_age,"at_four":at_four}

func number(d:Dictionary,key:String,low:float,high:float)->float:
    var v=d.get(key,low)
    if not (v is float or v is int) or not is_finite(v):return low
    return clampf(v,low,high)

func restore(stars:int,data):
    reset(stars)
    if not level or not data is Dictionary:return
    var cap=FLOOR[level+1]-1 if level<5 else FLOOR[5]
    score=number(data,"score",FLOOR[level],cap)
    window=number(data,"window",.0,GROUP_SECONDS)
    strongest=int(number(data,"strongest",.0,3.))
    credited=number(data,"credited",.0,VALUE[strongest])
    serious=int(number(data,"serious",.0,9999.))
    quiet=number(data,"quiet",.0,86400.)
    if serious>0:
        span=number(data,"span",.0,86400.)
        since_major=number(data,"since_major",.0,SERIOUS_GAP)
        if level==4:
            fourth_age=number(data,"fourth_age",.0,span)
            at_four=int(number(data,"at_four",.0,serious))
