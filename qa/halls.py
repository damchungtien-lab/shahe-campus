"""Tests for things one can actually do inside different campus buildings."""
from wings import *
all_checks=[]
def offer(id_,k=0,keys=None,tail=None):
    h=houses[id_]
    x,z=place(h,h['size'][0]/2-5.026,.54)
    a=math.degrees(h['pose'][3])
    all_checks.extend([stage(id_,k,'terminal',{'action':'hall','wing':id_,'tier':k},True,24,pos=[x,h['pose'][1]+.11+k*h['step'],z],heading=a),
        stage(id_,k,'page',{'screen':'talk'},True,14,key='E')])
    if keys is not None:all_checks.append(stage(id_,k,'result',tail,True,42,keylist=keys))
offer(10,0,['Enter'],{'screen':'talk'})
all_checks.append({'ticks':13,'key':'Escape','expect':{'screen':'play'}})
offer(48,0,['Enter'],{'screen':'play'})
offer(53,1,['S','Enter'],{'screen':'play'})
offer(50,0,['Enter'],{'screen':'play'})
offer(85,0,['Enter'],{'screen':'play','tier':10})
offer(88,0,['Enter'],{'screen':'play','wing':88})
offer(55,0,['Enter'],{'screen':'play'})
offer(51,0,['Enter'],{'screen':'play','pin':True})
write('halls',all_checks)

