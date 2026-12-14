"""DOWN THE AVENUE | Wind Letters story reel. All rails in game metres.
Run from the project root. Shots are captured from live scenes and normal
player input. Durations are beats at 96 bpm. One bar equals 2.5 seconds.
"""
from pathlib import Path
import json,sys,math,argparse
ROOT=Path(__file__).resolve().parents[1]
BEAT=60/96
clips={}
def shot(key,beats,t,camera,weather=0,actor=None,**kw):
    spec=dict(id=key,beats=beats,time=t,weather=weather)
    spec["rail" if actor is None else "orbit"]=camera
    if actor is not None:
        spec.update(hero=True,heading=actor[3] if len(actor)>3 else 180,pos=actor[:3])
    clips[key]=dict(spec,**kw)

# First movement. The bell before the first class.
shot("ink",4,16.32,[
    [10.05,3.64,264.45,7.01,3.35,253.43,29.1,-2.6],
    [6.91,4.12,264.24,6.94,3.32,253.43,29.1,-1.15],
    [3.32,4.18,264.85,6.93,3.28,253.43,29.1,.25]],
    blur=.077,focus=[8.78,9.92],behind=2.1,front=4.,transition=18.)
shot("letter",4,17.08,[
    [12.,1.41,276.1,6.92,4.81,253.45,48,-.6],
    [5.38,1.51,274.2,6.92,4.77,253.45,46,.2]],
    3,cloud=.135,wet=.87,mist=.035,blur=.027,behind=16.,transition=44.)
shot("threshold",4,16.91,[
    [30.,1.46,450.6,8.,4.38,431.,43.6,-1.75],
    [14.,1.91,451.4,9.,4.12,431.,44.4,0.]],
    3,cloud=.076,mist=.042,wet=.59)
shot("horizon",6,6.74,[
    [-142.,88.,339.,83.,7.,-228.,40.,2.8],
    [-111.,83.,311.,67.,7.,-202.,40.,.9],
    [-82.,73.,278.,31.,7.,-183.,39.,-.6]],0,cloud=.075,mist=.112)
shot("newday",4,8.18,[
    [2.52,.48,337.54,2.02,2.64,286.,34.2,-.9],
    [3.12,1.12,326.77,4.82,3.63,270.,36.2,-.23]],3,cloud=.049,mist=.025,wet=.89)
shot("wheels",4,16.51,[
    [-83.,4.87,.821,1.01,.3,.31,39.45,.54],
    [-125.,5.92,1.32,1.09,1.22,.26,40.1,-1.5]],
    3,[-10.,.195,269.],start="4",init={"keys":["W"]},blur=.042,transition=19.,front=4.8,cloud=.081,mist=.069,preroll=16)
shot("shower",3,14.68,[
    [14.46,1.12,266.63,13.34,1.19,261.05,37,-.64],
    [11.63,1.49,266.13,13.35,1.26,261.05,36,.26]],2,blur=.067,behind=.85,front=4.5,transition=17.)
shot("brew",3,18.97,[
    [183.28,1.42,111.91,188.29,1.32,110.44,45.2,.72],
    [184.81,1.59,112.61,188.57,1.45,110.23,44.,-.11]],2,blur=.043,behind=.63,transition=9.2,front=3.36)
shot("cat",4,15.54,[
    [9.,1.686,.421,.28,.0,-.075,30.41,.18],
    [34.,1.524,.36,.25,.0,.012,31.32,-.42]],0,[-.68,.19,266.1],hero=False,pet=0,relative=False,blur=.091,transition=7.,front=2.4,behind=.156)
# Second movement. A vertical campus.
shot("facade",4,15.88,[
    [-22.,1.63,-51.,-5.,9.,-123.,47.5,1.72],
    [-17.1,1.38,-61.,-.51,11.,-141.,48.9,-.63]],0)
shot("read",4,16.05,[
    [109.1,2.89,-5.76,119.3,7.35,-21.7,67.,-1.83],
    [114.13,1.52,-8.1,119.63,7.64,-24.,70.,.0]],0)
shot("stair",4,16.12,[
    [154,4.95,1.25,1.04,.74,.55,43.2,-1.6],
    [172,5.31,1.47,1.11,.62,.16,42.3,.6]],0,[118.,.232,-22.18],init={"keys":["W"]},blur=.035,transition=14.,preroll=16)
shot("oculus",4,16.22,[
    [118.0,3.91,-10.3,117.88,21.0,-18.39,68.,-41.],
    [117.06,6.57,-12.4,118.,23.84,-18.43,63.5,-23.],
    [116.48,10.23,-16.57,118.,30.27,-18.32,58.,-6.]],0)
shot("books",3,16.84,[
    [143.74,12.16,27.25,131.,12.23,5.65,47.,-.4],
    [142.3,12.29,24.37,131.,12.21,5.63,48.3,.2]],0,blur=.029,front=8.,focus=[10.5,7.2])
shot("skyroom",4,17.34,[
    [98.84,27.28,-5.51,122.,29.38,-25.,48.,-1.5],
    [102.77,27.72,-3.83,122.,29.38,-25.,46.,-.46]],0)
shot("glare",4,17.24,[
    [24.,1.59,30.,-51.8,7.94,-38.56,49.,-1.34],
    [22.74,1.25,15.67,-47.24,6.62,-52.,50.,-.54]],3,cloud=.18,wet=.92,mist=.147)
shot("track",3,15.37,[
    [105.,4.62,.54,1.01,.506,.154,39.,-3.6],
    [77.,5.05,.69,1.,.26,.709,37.2,.8]],0,[380.31,.302,329.46,167.8],init={"keys":["Shift","W"]},preroll=15,blur=.046,transition=23.,behind=2.1)
shot("ring",3,14.32,[
    [177.,4.29,.57,1.08,1.29,.028,47.,.52],
    [168.,5.31,1.44,1.19,1.52,.41,44.2,-2.2]],0,[7.1,.212,373.],init={"keys":["Shift","W"]},preroll=13)
shot("dash",3,16.29,[
    [-105.,4.23,.83,1.035,.83,.32,46.8,-2.9],
    [-64.,4.32,.885,1.12,1.45,.3,48.,-2.1]],0,[1.12,.226,148.28],init={"keys":["W","Shift"]},events=[{"at":.46,"key":"Space"}],preroll=3,blur=.034,transition=22.)
shot("depth",4,14.88,[
    [118.,3.89,1.64,1.27,.33,.22,46.,5.],
    [158.,3.71,1.82,1.19,.54,.61,43.3,-3.6]],0,[.96,.219,147.],init={"keys":["W","Shift"]},warm=[{"ticks":68},{"keys":["W","Shift","Q"],"ticks":85}],events=[{"at":.54,"keys":["W","Shift"]}])
shot("under",4,15.3,[
    [4.51,-2.68,125.5,.2,-1.19,119.41,48.55,3.7],
    [1.21,-2.197,119.91,-2.7,-.087,114.14,54.6,-5.55]],0)
shot("ducks",3,16.44,[
    [-17.,2.45,.375,.183,.0,.064,24.8,-.63],
    [11.,2.31,.247,.146,.0,.12,25.13,.32]],0,[2.65,.15,268.8],duck=0,hero=False,relative=False,blur=.065,behind=.63,front=2.5)


def job(ids,destination,fps=30,quality=3,overrides=None):
    result=[]
    for name in ids or clips:
        spec=clips[name].copy()
        spec.update((overrides or {}).get(name,{}))
        seconds=spec.pop('beats')*BEAT
        spec['frames']=round(seconds*fps)
        spec['events']=[dict(d,f=round(d['at']*fps)) for d in spec.get('events',[])]
        spec['preroll']=max(1,round(spec.get("preroll",16)*fps/30))
        if name in ("hand","go","rush","nightcar","storm","bank","slip","sunrun","wheels"):
            spec["expect_mode"]=1 if name=="wheels" else (3 if name in ("bank","slip","sunrun") else 2)
        result.append(spec)
    return dict(destination=destination,clips=result,fps=fps,dof=True,quality=quality)


# Third movement. Wet asphalt, street traffic and departure.
shot("amber",3,17.27,[
    [24.,.38,276.92,24.,.78,271.12,32.,-3.8],
    [20.95,.74,275.84,24.,.801,271.05,29.72,.88]],
    3,blur=.066,front=3.4,transition=12.,cloud=.076,wet=1.,mist=.042)
shot("rush",3,17.11,[
    [-33.,6.72,.88,.85,.68,-.13,29.7,-1.76],
    [-54.,6.86,.61,.779,.84,-.43,30.92,-2.7]],
    3,[-134,.187,69.63,92.8],carry=True,init={"keys":["W","Shift"]},preroll=2,blur=.046,transition=21.,cloud=.081,mist=.062,wet=.99)
shot("brakes",3,16.94,[
    [69.,4.65,.391,.59,.673,-.18,27.7,.73],
    [106.,5.21,.396,.49,.12,.4,33.,-2.6]],
    3,[-141,.187,69.92,92.8],start="2",init={"keys":["W","Shift"]},events=[{"at":.63,"keys":["D","W","Space"]}],preroll=54,cloud=.078,mist=.034,blur=.038,behind=1.94)
shot("hand",7,15.81,[
    [109.,5.56,1.418,1.09,.07,.22,37.2,2.81],
    [100.,5.03,1.261,1.119,.0,.28,36.47,1.46],
    [117.,5.24,1.668,1.04,-.02,.13,35.1,-.93]],
    0,[2.65,.151,268.8],street={"driver":0,"offset":[1.89,0.,1.76]},car=0,preroll=3,
    events=[{"at":0,"key":"F"}],blur=.051,behind=1.82,transition=10.,front=4.45)
shot("go",4,16.45,[
    [-154.,6.29,1.28,.83,.8,.72,43.7,2.48],
    [-179.,6.54,.94,1.18,2.1,.35,45.,-2.28]],0,[-160,.196,70.84,92.8],
    carry=True,init={"keys":["W","Shift"]},preroll=9,blur=.027,transition=24.,behind=8.)
shot("pursuit",4,16.47,[
    [30.,6.3,1.52,1.14,.16,.4,40.6,.87],
    [17.,5.79,1.88,1.19,.24,.27,38.,1.42],
    [4.,4.33,1.29,1.16,.11,.19,42.,-1.36]],
    0,[.22,.22,268.8],street={"driver":4,"offset":[1.97,.0,2.05]},preroll=3,
    warm=[{"key":"F","ticks":277},{"key":"F","ticks":63}],
    init={},events=[{"at":.06,"keys":["W","Shift"]}],blur=.019,transition=23.,behind=5.5)
shot("lane",3,17.99,[
    [165.,.631,43.2,61.,1.94,55.12,24.,-1.66],
    [154.,1.022,42.4,63.,1.98,55.01,23.,-.37]],3,cloud=.27,wet=.98,mist=.091)
shot("nightcar",3,18.49,[
    [-33.,7.19,.64,.84,.56,.069,31.38,1.83],
    [-54.,6.8,.55,.8,.35,.16,32.4,3.57]],
    3,[154,.187,49.82,-87.2],start="2",init={"keys":["W","Shift"]},preroll=42,blur=.043,transition=20.,cloud=.19,wet=1.,mist=.084)
shot("storm",3,18.67,[
    [164.,7.5,1.18,.89,1.64,-.65,38.,-1.86],
    [182.,6.83,.73,.93,1.91,.51,40.13,.85]],
    2,[154,.187,49.82,-87.2],start="2",init={"keys":["W","Shift"]},preroll=39,cloud=.64,mist=.064,wet=1.,rain=.82)
shot("pedal",3,15.98,[
    [-68.,3.4,.412,.776,1.05,.46,46.72,1.74],
    [-132.,4.13,.754,1.15,1.12,.31,42.51,-1.18]],
    0,[4.2,.21,373.,180],start="1",init={"keys":["W","Shift"]},preroll=51,blur=.033,transition=18.)
shot("feather",3,16.41,[
    [-3.67,.389,252.21,-2.5,.31,247.64,37.,-1.7],
    [-1.74,.524,251.7,-2.88,.297,247.96,33.21,-.81]],0,blur=.041,front=3.6)
shot("exhibit",3,15.72,[
    [366.32,.875,92.56,395.,4.51,79.74,47.,-3.9],
    [382.63,1.679,91.41,395.64,4.87,78.81,51.,-1.76]],0)
shot("bank",5,16.37,[
    [157.,8.15,1.6,-.05,1.36,.42,43.4,-3.4],
    [177.,8.47,1.79,-.633,2.74,.38,47.88,4.4],
    [198.,8.92,1.42,-1.552,3.54,-.77,49.,-8.6]],
    0,[36.,.24,309.41,179.32],start="3",init={"keys":["W","Shift"]},preroll=28,
    events=[{"at":.37,"keys":["Shift"]},{"at":1.62,"keys":["Shift","A"]},{"at":2.25,"keys":["Shift"]}])
shot("slip",4,17.1,[
    [84.,9.07,.57,-.21,.5,.21,36.1,-8.82],
    [137.,8.84,1.07,-.01,.96,.24,42.1,-13.74]],
    0,[263.,.21,146.4,-62.],start="3",init={"keys":["Shift","W"]},preroll=23,events=[{"at":.14,"keys":["Shift"]},{"at":1.65,"keys":["Shift","D"]}])
shot("sunrun",6,17.29,[
    [165.,8.23,.956,-.18,.86,.28,35.6,-4.83],
    [189.,8.17,.96,-.11,1.86,.02,37.85,-.69]],
    0,[367.,.18,94.,-91.],start="3",init={"keys":["Shift"]},preroll=19,cloud=.053,mist=.043)
shot("flyby",4,17.29,[
    [335.,117.,-55.,-320.,12.,132.,58.,-5.93],
    [242.,98.,8.,-228.,17.,103.,47.,-1.72]],
    0,cloud=.083,mist=.085)
# Closing movement. Passing time, continuing journeys.
shot("piano",4,18.37,[
    [273.35,1.35,282.92,272.,1.027,283.2,34.,-.76],
    [273.22,1.19,283.48,272.,1.02,283.14,35.36,1.54]],
    0,pos=[272.,.21,285.02],hero=True,heading=180.,init={"key":"E"},preroll=36,blur=.063,transition=11.,events=[{"at":i*.44,"key":k} for i,k in enumerate("SDGHL")])
shot("blue",4,18.4,[
    [-.69,28.,-121.,.37,4.23,31.,49.,-2.57],
    [.11,11.92,-105.27,.24,5.31,50.66,47.,.32]],0,show=True,mist=.05)
shot("evening",4,18.41,[
    [-4.2,1.56,39.37,0.,10.01,-145.,52.4,.57],
    [1.6,1.36,30.,.0,9.66,-145.,54.56,-.18]],0,show=True,cloud=.08,mist=.03)
shot("seasons",6,16.412,[
    [17.74,1.745,276.22,6.32,3.861,251.14,46.96,1.72],
    [2.81,1.5,272.713,6.92,4.45,253.45,46.19,-.47]],0,sun=[16.412,19.317],mist=.064)
shot("snow",4,16.18,[
    [184.,4.14,1.24,1.44,1.36,.37,37.21,-.58],
    [158.,4.53,1.49,1.41,1.24,.47,39.86,.73]],4,[6.67,.19,276.78,180.],init={"keys":["W"]},preroll=31,blur=.041,transition=36,behind=6.7,cloud=.79,snow=.87)
shot("reflection",5,15.77,[
    [-3.16,.57,41.14,.0,7.12,-145.,55.,-.57],
    [2.35,1.42,31.09,.0,11.,-145.,58.,.47]],0)
shot("post",4,17.44,[
    [26.,1.43,32.,-53.,7.,-39.,45.,-.618],
    [21.,1.298,24.81,-47.,7.,-55.,41.,.0]],3,cloud=.115,mist=.085,wet=.82)
shot("nightwalk",8,18.83,[
    [146.,3.58,.92,1.11,.47,.69,45.,-.86],
    [178.,5.97,1.62,1.48,1.32,.18,43.,0.]],
    3,[5.5,.22,276.5,179.14],init={"keys":["W"]},preroll=48,cloud=.071,mist=.073,blur=.02,transition=24.,behind=6.2)


PICKUPS="wheels ducks hand go rush".split()
A="ink letter threshold horizon newday wheels shower brew cat read stair oculus skyroom glare track ring dash depth ducks".split()
B="hand go rush pursuit storm nightcar exhibit bank slip flyby sunrun piano snow seasons evening nightwalk".split()
CUT=A+B
RATE=48
def timeline():
    b=0
    for k in CUT:
        length=clips[k]["beats"]
        yield k,b,length
        b+=length
    assert b==144

def schedule():
    for label,part in [('negativeA',A),('negativeB',B),('angles',PICKUPS)]:
        yield label,job(part,label,RATE,3)
if __name__=="__main__":
    (ROOT/'.cache').mkdir(exist_ok=True)
    for label,data in schedule():
        (ROOT/'.cache'/(label+'.json')).write_text(json.dumps(data,ensure_ascii=False),encoding='utf8')
    for k,b,n in timeline():print(f"{b:3} {b*BEAT:7.3f}s  {k:12} {n*BEAT:5.3f}s")

