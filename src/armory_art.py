"""Build original external game meshes with independent animated parts and synthetic foley."""
from pathlib import Path
import struct
import sys
import numpy as np
import soundfile as sf
from scipy.spatial import ConvexHull
from scipy.spatial.transform import Rotation
from scipy.signal import butter, sosfilt

ROOT = Path(__file__).resolve().parents[1]/"game"
parts = {}
# Swatches in sRGB, metalness, roughness and wood grain weight.
palette = [
    ("252624", .77,.35,0), ("72726c",.83,.29,0), ("171716",.12,.74,0),
    ("8f4b27",.02,.40,1), ("ad8746",.79,.30,0), ("101114",.02,.89,0),
    ("6c624c",.48,.51,0), ("505947",.33,.57,0), ("ede2bc",.12,.41,0),
    ("343737",.09,.64,0), ("b25736",.25,.42,0), ("abb4b7",.85,.26,0),
    ("1d1d1b",.71,.38,0), ("414237",.32,.63,0), ("cda64f",.16,.5,0),
    ("3d413c",.03,.86,0), ("252622",.04,.59,0), ("807460",.02,.71,0),
    ("614136",.01,.47,1), ("29403f",.53,.46,0), ("aa542c",.34,.42,0),
    ("56625e",.03,.78,0), ("262726",.01,.89,0),
    ("e2e5d9",.29,.34,0), ("6cfff0",.22,.23,.4), ("ff823e",.29,.29,.4),
    ("284150",.56,.32,0), ("dd643b",.4,.37,0), ("778994",.75,.34,0),
    ("193147",.02,.82,0), ("121e2b",.05,.43,0), ("a5d4ce",.34,.4,0),
    ("caa464",.61,.35,0), ("d2e2e6",.36,.28,0), ("3a4d61",.72,.265,0),
    ("55dfff",.19,.24,.4), ("c58550",.81,.31,0), ("d4dad6",.21,.44,.6),
    ("518584",.44,.32,0), ("bc4540",.19,.5,0), ("101d24",.55,.37,0)]
def part(name):
    global bucket
    bucket = parts.setdefault(name, [])
def solid(id_, center, vertices, rot=(0,0,0)):
    v = Rotation.from_euler('xyz',rot,degrees=True).apply(vertices) + center
    hull = ConvexHull(v)
    tri = v[hull.simplices].copy()
    norm = hull.equations[:,:3]
    # Faces in Godot have clockwise winding.
    reverse = (np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])*norm).sum(axis=1)>0
    tri[reverse] = tri[reverse,::-1]
    color,metal,rough,wood = palette[id_]
    col = [int(color[j:j+2],16)/255 for j in (0,2,4)]
    # Buffed bevels catch a narrow, brighter rim than the main faces.
    face = np.abs(Rotation.from_euler('xyz',rot,degrees=True).inv().apply(norm))
    wear = ((face.max(axis=1)<.94) & (len(vertices)==24) & (metal>.20))
    cols = np.tile(col+[wood,metal,rough], (len(norm)*3,1))
    cols[np.repeat(wear,3),:3] += .112
    cols[np.repeat(wear,3),5] *= .79
    normals = np.repeat(norm,3,axis=0)
    if len(vertices) in (176,60):
        # Blend normals on organic finger and fabric forms only.
        smooth = np.zeros_like(v)
        for i in range(3):np.add.at(smooth,hull.simplices[:,i],norm)
        smooth /= np.maximum(np.linalg.norm(smooth,axis=1,keepdims=True),1e-7)
        normals = smooth[hull.simplices].copy()
        normals[reverse] = normals[reverse,::-1]
        normals = normals.reshape(-1,3)
    bucket.append(np.c_[tri.reshape(-1,3)*.001, normals,cols])
def box(m,center,dims,r=1,rx=0,rz=0):
    half = np.array(dims)*.5
    signs = np.indices((2,2,2)).reshape(3,-1).T*2-1
    bevel = min(r,min(half)*.9)
    solid(m,center,np.concatenate([signs*(half-bevel+axis*bevel) for axis in np.eye(3)]),(rx,0,rz))
def lathe(m,c,rows,axis='y',n=24):
    a = np.arange(n)*2*np.pi/n
    solid(m,c,[(r*np.cos(s),h,r*np.sin(s)) for h,r in rows for s in a],
          dict(x=(0,0,90),y=(0,0,0),z=(90,0,0))[axis])
def roundel(m,c,w,r,axis='z',n=24):
    lathe(m,c,[(-w*.5,r),(w*.5,r)],axis,n)
def screw(x,y,z):
    roundel(11,(x,y,z),2,3,'x',12)
    box(5,(x+np.sign(x)*1.1,y,z),(.42,.68,4),.2,33)
def hoop(c,r,width,rx=0):
    for j in range(24):
        a = j*2*np.pi/24
        box(11,(c[0],c[1]+np.cos(a)*r,c[2]+np.sin(a)*r),(width,width,2*r*np.pi/23),.4,j*15+rx)
def grip(modern):
    box(12,(0,-4,0),(32,119,53),8,15)
    for sign in (-1,1):
        box(2 if modern else 3,(sign*15,-7,-2),(9,98,44),4,15)
        for j in range(12):
            y = -39+j*5
            box(9 if modern else 3,(sign*19.5,y,y*.26),(1,1.45,32),.45,15)
        for y in [-43,31]:screw(sign*20,y,y*.26)
    box(0,(0,13,57),(14,6,60),2)
    box(0,(0,30,84),(14,37,7),2,7)
    box(1,(0,34,49),(8,24,6),2,18)
    box(1,(0,24,52),(8,5,12),1,-18)
    box(12,(0,-61,-16),(37,10,55),3,10)
part("sable")
grip(False)
box(0,(0,51,47),(35,26,170),5)
box(12,(0,47,10),(36,25,70),5)
roundel(1,(0,76,177),120,9)
roundel(0,(0,76,224),23,11)
roundel(5,(0,76,236),1.5,6.9)
box(0,(0,88,218),(6,11,13),2)
box(8,(0,92,211),(3,2,2),.5)
box(0,(0,73,-35),(14,28,17),3,-31)
hoop((0,88,-47),8,4)
for s in (-1,1):
    for z in (6,26,105):screw(18*s,52,z)
    box(1,(s*18,56,0),(4,5,34),1,-7)
    # Side plates, detents and inset lanyard
    box(12,(s*18,45,49),(1.2,5,39),.5)
    roundel(4,(s*19,43,28),2.5,3.9,'x')
    box(2,(s*19,48,83),(1,2,18),.2)
for j in range(5):roundel(12,(0,76,195+j*4),2,10)
part("sable_slide")
box(0,(0,75,48),(34,31,169),7)
box(1,(0,89,50),(12,4,142))
box(12,(0,94,0),(25,7,49),2,-3)
for s in (-1,1):
    box(0,(8*s,100,-21),(7,10,10))
    box(8,(8*s,102,-26),(2,2,1),.3)
    for i in range(8):box(1,(s*17,75,-25+i*4),(1.3,16,1.6),.5,-15)
    box(12,(s*17,75,63),(2,13,46),.8)
    box(1,(s*18,78,66),(2,6,35),.7)
part("sable_mag")
box(0,(0,20,109),(34,56,50),5)
box(12,(0,-7,109),(36,6,52))
for s in (-1,1):box(1,(s*17,16,110),(1,29,34))
part("kite")
grip(True)
box(12,(0,65,33),(52,52,235),9)
box(6,(0,96,62),(52,50,264),9)
box(9,(0,67,-95),(41,36,81),6)
roundel(1,(0,83,-143),176,15)
box(2,(0,81,-198),(48,49,130),8)
box(9,(0,49,-232),(49,90,71),8,18)
box(12,(0,46,-265),(51,121,19),6,8)
for i in range(11):box(2,(0,-4+i*10,-280+i*1.45),(45,4,4))
box(0,(0,58,118),(55,69,79),5,-7)
box(12,(0,26,122),(58,12,83),3,-7)
box(6,(0,93,283),(56,65,198),10)
roundel(0,(0,95,407),92,12)
roundel(12,(0,95,456),66,17)
roundel(1,(0,95,486),6,18)
roundel(5,(0,95,490),2,11)
for s in (-1,1):
    for i in range(8):
        box(12,(s*28,98,204+i*22),(2,22,13),.9,-15)
        box(9,(s*26,74,200+i*23),(5,9,16),2)
    for i in range(3):box(5,(s*16,95,446+i*12),(3,16,6))
    for z in [-31,33,106,171,366]:screw(27*s,82,z)
    box(12,(s*27,104,66),(4,17,108),1)
    box(10,(s*27,62,8),(2,5,5))
    box(1,(s*29,60,-5),(5,7,22),1,23)
box(12,(0,125,145),(31,8,440))
for i in range(41):box(0,(0,132,-67+i*10.5),(35,8,6),1.8)
box(12,(0,142,43),(52,14,84),3)
for s in (-1,1):
    box(9,(s*21,165,58),(8,41,37),3,11,4*s)
    roundel(1,(s*26,154,46),9,10,'x',16)
    screw(32*s,154,46)
    box(12,(s*9,142,348),(4,22,12))
box(0,(0,185,61),(45,8,34),3,11)
box(10,(0,148,34),(3,3,4))
for s in (-1,1):
    # Hood surround, recessed bolts, knurled brightness selector
    box(12,(s*21,164,38),(6,38,3),1,3,4*s)
    for k in range(4):box(1,(s*21,151+3*k,36),(4,.6,1),.1)
    for j in [-67,-14,26,54]:
        box(12,(s*24,113,j),(3,6,14),1)
    for z in (-36,4,136):
        roundel(12,(s*27,91,z),3,5,'x')
        roundel(1,(s*29,91,z),2,3.2,'x')
roundel(12,(-27,166,58),13,13,'x',36)
roundel(0,(-34,166,58),2,11,'x',36)
for j in range(28):
    a=j*2*np.pi/28
    box(1,(-31,166+13*np.cos(a),58+13*np.sin(a)),(5,1,1),.3)
for j in range(3):box(1,(0,151,39+j*3),(18,1.2,1),.2)
for j in range(10):box(2,(0,94,-78-j*8),(43,40,3),1)

part("kite_slide")
for s in (-1,1):
    box(1,(s*29,104,80),(2,10,49))
    roundel(12,(s*32,104,97),12,4,'x')
part("kite_mag")
box(9,(0,-7,131),(42,98,66),6,-11)
box(9,(0,-72,148),(42,68,66),6,-20)
box(2,(0,-103,160),(48,12,74),4,-20)
for s in (-1,1):
    for z in (114,134,154):
        box(2,(s*21,-17,z),(3,66,6),1,-11)
        box(2,(s*21,-70,z+14),(3,47,6),1,-20)
part("ember")
lathe(7,(0,0,0),[(-50,15),(-44,31),(-30,40),(13,40),(31,34),(40,25)],n=32)
for y in (-21,-7,7,20):roundel(13,(0,y,0),3,40.6 if y<20 else 39,'y',32)
roundel(14,(0,28,0),6,36.5,'y',32)
roundel(0,(0,45,0),15,21,'y')
box(1,(0,55,6),(27,11,53),3)
box(1,(0,36,39),(23,46,6),2,-22)
box(1,(0,-8,47),(23,54,6),2,6)
hoop((14,54,-28),16,2)
# "Gale" has an oiled walnut stock and a separately moving ribbed fore-end.
part("gale")
grip(False)
box(18,(0,23,-94),(48,63,196),12,-11)
box(3,(0,3,-207),(53,91,131),13,-5)
box(18,(0,1,-251),(56,110,59),9,7)
box(4,(0,1,-278),(56,112,4),1,7)
box(2,(0,0,-288),(57,119,15),5,7)
for j in range(13):box(12,(0,j*8-48,-297+j*.96),(50,3,3))
box(0,(0,68,58),(53,63,237),8)
roundel(0,(0,90,342),452,14,n=36)
roundel(12,(0,54,340),392,13,n=32)
for z in (183,502,548):
    roundel(12,(0,90,z),14,17)
    if z<540:box(12,(0,72,z),(28,57,14),4)
for z in (518,525,532):roundel(0,(0,54,z),4,16)
roundel(1,(0,90,568),6,15)
roundel(5,(0,90,571),1,11)
box(12,(0,102,246),(10,5,555))
for i in range(19):box(12,(0,105,12+i*28),(6,3,15))
box(0,(0,108,545),(9,11,26),2)
roundel(10,(0,115,540),17,2.58)
for s in (-1,1):
    box(12,(s*11,111,1),(7,17,21),2)
    roundel(4,(s*11,115,-10),1,1.5)
    box(12,(s*26,66,81),(3,21,127),1)
    box(1,(s*28,68,81),(2,14,118))
    for z in (-33,3,161):screw(s*27,63,z)
part("gale_slide")
box(3,(0,48,283),(61,53,171),11)
for z in range(210,359,8):
    box(18,(0,49,z),(64,57,4),1.6)
for s in (-1,1):box(0,(s*20,46,176),(6,9,116),1)
part("gale_mag")
roundel(10,(0,30,94),61,10)
roundel(4,(0,30,68),13,10.6)
# "Swift" compact burst weapon, jade-grey enamel with a folding wire stock.
part("swift")
grip(True)
box(19,(0,68,53),(49,64,208),8)
box(12,(0,95,47),(45,21,220),7)
roundel(0,(0,77,197),143,18,n=32)
roundel(5,(0,77,269),1.5,10.3)
for j in range(7):roundel(12,(0,77,224+6*j),3,19)
box(2,(0,55,186),(47,50,68),8)
for i in range(6):box(0,(0,49,161+i*10),(50,42,4),1)
box(12,(0,33,110),(46,66,61),8,-6)
box(2,(0,10,113),(51,13,65),3,-6)
for s in (-1,1):
    roundel(0,(19*s,76,-111),165,6)
    roundel(1,(19*s,76,-53),17,10)
    box(0,(s*18,52,-183),(12,71,13),4,-19)
    box(19,(s*24,67,34),(4,39,136),2)
    box(12,(s*26,72,41),(2,17,102))
    for j in range(8):box(5,(s*22,96,82+j*9),(2,11,5))
    for z in (-32,15,106,140):screw(26*s,55,z)
    box(12,(s*13,116,-17),(7,24,24),3,10,s*13)
    roundel(1,(s*14,116,-29),3,2)
    box(0,(s*8,112,148),(4,22,11),2)
box(20,(0,117,154),(3,14,8))
box(2,(0,39,-197),(46,87,17),7,-12)
for j in range(18):box(0,(0,107,-20+9*j),(19,4,5),1)
part("swift_slide")
for s in (-1,1):
    box(1,(s*26,73,71),(3,12,44))
    roundel(0,(s*34,73,78),15,6,'x')
part("swift_mag")
box(0,(0,-57,120),(32,147,47),4,-6)
box(2,(0,-128,128),(41,13,53),3,-6)
for s in (-1,1):
    for z in (109,128):box(1,(s*16,-63,z),(1.2,110,5),.5,-6)
part("mist")
lathe(21,(0,0,0),[(-67,28),(-62,34),(52,34),(59,28)],n=40)
for y in (-61,42,51):roundel(0,(0,y,0),5,36,'y',40)
for i in range(3):roundel(8,(0,16+6*i,0),3,34.5,'y',40)
for j in range(18):
    a=j*np.pi/9
    roundel(12,(34*np.cos(a),-53,34*np.sin(a)),4,2,'y',8)
box(12,(0,65,0),(27,19,47),5)
box(1,(0,75,6),(27,5,64),2)
box(1,(0,24,38),(24,102,5),2,-4)
hoop((13,67,-35),17,2)
# Sculpt procedural gloves around a continuous rounded cross section.
def oval(m,center,radii,rot=(0,0,0)):
    ring=np.linspace(0,2*np.pi,16,endpoint=False)
    verts=[(np.cos(u)*np.cos(v),np.sin(v),np.sin(u)*np.cos(v)) for v in np.linspace(-1.54,1.54,11) for u in ring]
    solid(m,center,np.array(verts)*radii,rot)
def tube(m,a,b,w):
    x,y=np.array(a),np.array(b)
    v=y-x
    n=v/np.linalg.norm(v)
    u=np.cross(n, [0,1,0] if abs(n[1])<.9 else [0,0,1])
    u/=np.linalg.norm(u)
    t=np.cross(n,u)
    points=[(x+k*v+w*r*(np.cos(l)*u+np.sin(l)*t)) for k,r in [(-.09,.4),(.03,.88),(.36,1),(.96,.89),(1.10,.48)] for l in np.arange(12)*np.pi/6]
    solid(m,(0,0,0),points)
for name,side in [('right',-1),('left',1)]:
    part('glove_'+name)
    oval(16,(side*30,-8,-19),(24,49,52),(12,0,side*5))
    oval(22,(side*31,-7,-42),(28,43,42),(-9,0,0))
    oval(15,(side*48,-7,-23),(11,40,36))
    for j in range(4):
        y=22-j*19
        z=23-abs(j-1)*4
        oval(16,(side*46,y,-2),(14,12,17),(8,0,0))
        for k in range(3):box(15,(side*58,y-5+4*k,-3),(2,2,13),.7)
        if j==0 and side<0:z+=16
        tube(16,(side*37,y,2),(side*27,y,z+4),10.6)
        tube(22,(side*27,y,z+4),(side*2,y-1,z+12),10.)
        tube(16,(side*3,y-1,z+12),(-side*17,y-2,z+5),9.6)
        # Fractional alpha labels individual articulated finger segments.
        for seg in bucket[-3:]:seg[:,9]=.1+j*.05
    tube(16,(side*14,27,-47),(-side*21,34,-16),15.)
    tube(15,(-side*21,34,-16),(-side*28,37,12),12.)
    for j in range(12):box(17,(side*54,-32+j*4,-42),(1.3,1.9,1.3),.3)
    lathe(22,(side*26,-14,-71),[(-24,38),(-20,44),(4,41),(14,36)],'z',28)
    roundel(16,(side*26,-14,-85),12,44,'z',32)
    box(15,(side*68,-9,-82),(7,44,19),3)
    for j in range(3):box(17,(side*72,-16+7*j,-82),(1,2,9),.3)
part("sleeve")
# Tailored folds need concave sections. Skin each successive cross-section
# and share normals through the seam, keeping cloth continuous during reach.
def garment():
    steps,sides=91,48
    t,a=np.meshgrid(np.linspace(0,1,steps),np.arange(sides)*2*np.pi/sides,indexing='ij')
    z=-290*t
    sat=np.clip(t*10,0,1)
    phase=41*t+1.55*np.sin(2*a+t*6)+1.13*np.sin(17*t+a)
    fold=2.85*np.sin(phase)+1.25*np.sin(phase*1.97+.68*np.sin(a))
    seam=np.exp(-np.square(np.sin(a-.38)*12))
    r=40+29*np.sqrt(t)+sat*(fold+1.7*seam+2.9*np.cos(5*a+.56*np.sin(phase)))
    verts=np.stack([r*np.cos(a),r*np.sin(a)*.94-2*t,z],axis=2)
    du=np.roll(verts,-1,axis=1)-np.roll(verts,1,axis=1)
    dv=np.gradient(verts,axis=0)
    normals=np.cross(dv,du)
    normals/=np.linalg.norm(normals,axis=2,keepdims=True)
    value=(1+.023*fold-.124*seam-.28*np.exp(-t*12))[:,:,None]
    rgb=np.array([.228,.25,.226])*value
    props=np.broadcast_to([0.,.035,.84],rgb.shape)
    packed=np.concatenate((verts*.001,normals,rgb,props),axis=2).reshape(-1,12)
    x=np.arange(sides*(steps-1))
    y=x-x%sides+(x+1)%sides
    # Godot draws clockwise triangles.
    faces=np.stack([x,y,x+sides,y,y+sides,x+sides],axis=1)
    bucket.append(packed[faces.ravel()])
    for j in range(9,83,3):
        for k in (2,26):
            angle=k*2*np.pi/sides
            pos=verts[j,k]+np.array([np.cos(angle),np.sin(angle),0.])*.77
            box(17,pos,(1.25,1.25,4.7),.42)
garment()
for j in range(6):roundel(22,(0,0,-3-j*3),2,43+j*1.08,'z',40)
roundel(16,(0,0,-22),10,50,'z',40)
for j in range(36):
    a=j*np.pi/18
    box(17,(np.cos(a)*50,np.sin(a)*50,-22),(2,4,1.5),.48,0,j*10)
# Spent casings with a recessed mouth and separately shaded base.
for name,length,r,body,foot in [('shell',35,5,4,4),('short_case',19,5,32,4),
                                ('swift_case',23,5,28,11),('hull',62,10,39,4)]:
    part(name)
    h=length/2
    lathe(body,(0,0,0),[(-h+2,r),(.69*h,r),(h,r*(.78 if name=='shell' else 1.))],'z',24)
    roundel(foot,(0,0,-h+2.3),4,r*1.03)
    roundel(foot,(0,0,-h),1.8,r*1.12)
    roundel(1,(0,0,-h-1),.35,r*.42)
    roundel(5,(0,0,h+.17),.34,r*(.68 if name=='shell' else .9))
    if name=='hull':
        roundel(4,(0,0,-h+7),12,r*1.02)
        for j in range(24):
            a=j*np.pi/12
            roundel(10,(r*np.cos(a),r*np.sin(a),6),45,.34,n=6)
part("box")
box(13,(0,120,0),(970,235,395),24)
box(5,(0,238,0),(926,8,353),4)
for s in (-1,1):
    for i in (-412,-316,-222,222,316,412):box(7,(i,117,s*194),(36,193,20),7)
    for i in (-338,338):
        box(12,(i,204,s*211),(69,88,27),8)
        box(1,(i,206,s*228),(44,56,10),4)
        box(5,(i,186,s*233),(29,12,6))
    box(2,(s*480,141,0),(34,53,203),7)
    box(0,(s*488,141,0),(31,23,147),6)
box(2,(0,163,205),(240,58,22),10)
box(1,(0,163,235),(194,21,30),7)
for x in (-88,88):box(0,(x,163,221),(17,21,43),6)
box(14,(0,72,199),(286,74,5),2)
for i in range(26):box(5,(-81+i*8,68,202),((i*i%5)+1,33,2),.5)
for x in (-416,416):
    box(9,(x,246,0),(83,12,327),3)
    for z in range(-123,126,41):
        roundel(1,(x,253,z),63,13,'x')
        roundel(4,(x+24,253,z),9,14,'x')
for x in (-270,270):
    box(2,(x,246,0),(88,17,312),6)
    for j in range(5):box(9,(x,255,-101+j*51),(91,7,28),2)
for z in (-100,100):box(9,(0,246,z),(373,12,41),4)
part("lid")
box(7,(0,37,195),(970,78,396),17)
for x in (-412,-316,-222,222,316,412):box(13,(x,75,195),(41,24,358),6)
for x in (-163,163):box(37,(x,76,195),(15,4,314))
box(2,(0,76,195),(212,6,134),2)
for i in range(3):box(37,(-49+49*i,80,195),(28,5,82),2)
for side in (-1,1):
    box(5,(side*286,76,195),(53,5,221),2)
    for j in range(9):
        box(12,(side*286,80,102+23*j),(49,5,18),2)
        box(37 if j<3 else 1,(side*286,83,102+23*j),(33,3,6),1)
    for x in (130,445):
        for z in (52,338):
            roundel(1,(x*side,76,z),6,9,'y')
            roundel(12,(x*side,79,z),2,5,'y',6)
    box(37,(side*378,77,195),(13,5,308))
box(40,(0,77,294),(302,8,61),3)
# Fitted foam lining, recessed honeycomb and two hinge bars inside the lid.
box(5,(0,-1,195),(886,9,344),4)
for j in range(5):
    for i in range(14):
        roundel(2,(-399+i*59+(j%2)*28,-7,76+59*j),9,26,'y',6)
for side in (-1,1):
    roundel(1,(side*280,0,0),154,16,'x')
    for x in (-55,55):roundel(12,(side*280+x,0,0),27,19,'x')
# "Lumen" duty impulse projector. Twin porcelain fairings, inset
# conductor strips and a pair of illuminated capacitor drums.
part("lumen")
box(26,(0,-1,0),(37,107,58),10,13)
box(12,(0,53,61),(54,58,217),11)
box(26,(0,77,75),(49,32,225),8)
box(9,(0,15,49),(20,8,66),3)
box(26,(0,29,80),(18,32,9),3,11)
for s in (-1,1):
    for j in range(7):box(2,(19*s,-30+7*j,0),(3,4,46),1,13)
    box(23,(27*s,63,86),(12,49,162),5,2)
    box(26,(33*s,64,90),(4,26,85),2)
    for j in range(6):
        box(24,(35*s,63,63+j*11),(2,17,6),1,-16)
    for z in [20,147]:screw(33*s,57,z)
    box(25,(25*s,80,-18),(4,5,28),1)
    box(23,(s*18,98,74),(11,15,106),3)
for z in [-20,172,206]:roundel(12,(0,65,z),21,31)
roundel(28,(0,65,188),22,26)
for z in [182,190,198]:roundel(24,(0,65,z),3,28)
roundel(26,(0,65,217),4,25)
roundel(24,(0,65,220),3,16)
roundel(23,(0,65,223),3,7)
for j in range(4):box(25,(-10+j*6,69,-48),(4,9,3))
# A common instrument family, each with its own silhouette, light
# signature and fasteners. Leave clear space down the sight line.
for name,y,z,x,n in [('sable_slide',75,51,19,4),('swift',68,-4,27,5),
                     ('gale',67,-13,27,3),('kite',96,33,29,6)]:
    part(name)
    for sign in (-1,1):
        box(26,(sign*x,y,z+10),(5,20,n*7+14),2)
        for j in range(n):
            box(24 if name!='gale' else 25,(sign*(x+3),y,z+10+(j-(n-1)/2)*7),(1,10,3),.45,-23)
part('kite')
for s in (-1,1):
    box(23,(s*27,96,-32),(6,36,63),3,-4)
    box(27,(s*27,102,-61),(7,23,7),2)
    for j in range(3):
        box(26,(30*s,96,-46+13*j),(3,26,4),.7,-14)
        box(23,(29*s,99,215+65*j),(5,58,42),2,-11)
        box(28,(32*s,97,215+65*j),(2,41,15),1,-11)
    box(24,(s*20,164,35),(2,22,2),.5)
    box(25,(s*8,151,36),(5,2,2),.4)
    for z in (-45,18,182,361):screw(30*s,114,z)
box(26,(0,102,-72),(47,34,9),4)
for j in range(6):box(24 if j<5 else 25,(-15+6*j,109,-77),(3,8,2),.6)
part('sable_slide')
for s in (-1,1):
    box(23,(s*12,78,-28),(10,23,26),3)
    box(24,(s*8,102,-27),(3,3,1),.3)
    for j in range(4):box(28,(s*17,78,-34+j*4),(2,15,2),.5,-12)
box(12,(0,78,-38),(26,18,6),3)
for j in range(4):box(24,(-6+4*j,81,-42),(2,5,2),.3)
part('sable')
box(25,(0,94,212),(3,3,4),.6)
part('swift')
for s in (-1,1):
    box(24,(s*14,117,-31),(4,3,2),.4)
    box(23,(s*23,91,129),(7,24,61),3)
    for z in range(107,160,9):box(26,(s*27,95,z),(3,16,4),.6,-17)
for name,rad,accent in [('mist',35,24),('ember',41,25)]:
    part(name)
    for j in range(12):
        a=j*np.pi/6
        for i,m in [(0,26),(2,accent)]:
            box(m,((rad+i)*np.cos(a),1,(rad+i)*np.sin(a)),(3,22 if not i else 12,8 if not i else 3),1)
    roundel(accent,(0,-28,0),3,rad,'y',36)
part('gale')
for s in (-1,1):box(25,(s*11,115,-12),(4,3,2),.6)
part('box')
for s in [-1,1]:
    for j in range(4):box(37,(s*(159+14*j),86,198),(7,22,5),2,-8)
# Nova: ceramic accelerator shroud, paired moving vanes and a detachable cell.
def bezel(m,y,z,r,w,depth,n=32):
    for j in range(n):
        a=j*2*np.pi/n
        box(m,(np.cos(a)*r,y+np.sin(a)*r,z),(w,2*(r+w*.46)*np.tan(np.pi/n),depth),.63,0,np.degrees(a))

# Hero details. Keep engravings attached to the same moving piece as the panel.
part('sable_slide')
for s in (-1,1):
    box(4,(s*17.35,66,48),(1.1,1.5,139),.35)
    box(4,(s*17,85,45),(1.25,.76,136),.3)
    for j in range(6):
        box(12,(s*17.3,77,93+5*j),(1.52,13,2.8),.61,-23)
    roundel(4,(s*18,76,14),2,7,'x',24)
    roundel(12,(s*19.2,76,14),1.4,5,'x',8)
    box(4,(s*20,76,14),(.8,2.1,6),.3,44)
for j in range(12):box(1,(0,91.3,11+6*j),(9,1,1.6),.28)
part('sable')
for s in (-1,1):
    box(18,(s*18,49,65),(2,13,61),1)
    box(4,(s*19,48,98),(2.3,14,4),.8)
    box(4,(s*18,48,124),(2.1,13,4),.8)
    roundel(4,(s*20,8,3),2,10,'x',24)
    roundel(18,(s*21,8,3),1.2,8,'x',16)
    for j in range(3):box(4,(s*22,5+j*3,3),(.8,1,10-2*j),.24,19)
for z in (144,181,213):roundel(4,(0,76,z),3.1,11.2)
part('kite')
box(6,(0,106,-187),(50,15,133),6)
box(12,(0,110,-186),(44,12,128),5)
for j in range(12):
    box(9,(0,116,-238+9*j),(41,2,4),.7)
for s in (-1,1):
    box(6,(s*24,80,-193),(6,33,114),3)
    box(12,(s*27,80,-191),(3,21,93),1)
    for j in range(8):
        box(6 if j<6 else 27,(s*29,80,-227+j*10),(3,19,5),.7,24)
    for z in (-240,-135):screw(s*28,78,z)
    box(27,(s*26,39,-240),(3,53,9),1,18)
    box(27,(s*28,64,279),(3,5,171),1)
    for j in range(9):
        box(12,(s*29,116,193+j*21),(3,8,13),1,-14)
    box(12,(s*27,80,82),(3,12,73),.8)
    box(6,(s*27,52,117),(4,38,66),3,-7)
    for j in range(5):box(12,(s*29,52,99+j*9),(3,24,4),.81,-9)
    box(27,(s*27,138,47),(3,4,74),1)
    for j in range(7):box(1,(s*22,177-j*3,35),(3,1,2),.2)
for j in range(11):box(1,(0,186,44+j*3),(39,2,1),.3)
part('gale')
box(3,(0,47,-154),(51,23,173),9,-6)
box(18,(0,54,-152),(47,15,167),7,-6)
for s in (-1,1):
    box(4,(s*25,21,-199),(4,5,103),1,-5)
    for j in range(9):box(18,(s*26,4,-233+j*8),(2,21,3),.8,23)
    box(4,(s*26,43,59),(2,2,202),.6)
    box(4,(s*26,89,57),(2,1,207),.3)
    for z in (-32,151):
        roundel(4,(s*27,74,z),2,8,'x',24)
        screw(s*28,74,z)
    box(18,(s*27,83,66),(2,10,131),.63)
    for j in range(5):box(4,(s*28,84,9+4*j),(1,6,1.5),.4,31)
    for j in range(7):box(1,(s*15,100,-35+j*8),(8,2,3),.5)
for z in (189,492,539):roundel(4,(0,90,z),5,16)
part('gale_slide')
for z in (204,357):box(4,(0,49,z),(65,57,5),2)
part('swift')
for s in (-1,1):
    for z in (-170,-163,-103,-96,-67):roundel(38,(s*19,76,z),4,7.5)
    box(38,(s*19,43,-188),(14,67,16),3,-14)
    for j in range(5):box(12,(s*26,24+9*j,-191+j*2),(2,4,11),.7,-14)
    box(38,(s*24,92,16),(4,18,122),2)
    for j in range(10):box(40,(s*26,92,-34+j*11),(3,15,6),1,23)
    box(38,(s*24,50,101),(4,21,65),2,-7)
    box(8,(s*26,49,122),(2,15,2),.4,-7)
    roundel(38,(s*26,73,-40),6,12,'x')
    roundel(1,(s*29,73,-40),3,8,'x',12)
    roundel(12,(s*31,73,-40),3,5,'x',8)
    for j in range(3):box(8,(s*26,48,88+j*6),(2,8,3),.51,-7)
box(19,(0,76,-52),(45,39,7),4)
for j in range(6):box(1 if j!=5 else 24,(-13+5*j,87,-56),(3,6,1),.31)
for j in range(7):box(16,(0,16+9*j,-207+j*1.94),(36,3,4),1,-12)

part('nova')
grip(True)
box(40,(0,67,68),(57,86,303),12)
box(34,(0,110,69),(53,33,306),6)
box(12,(0,37,130),(56,57,92),6,-6)
box(33,(0,18,134),(61,17,96),4,-6)
box(34,(0,89,-147),(49,46,178),9)
box(33,(0,95,-157),(54,44,148),10)
box(40,(0,49,-238),(53,123,32),7,6)
for j in range(10):box(9,(0,6+10*j,-258+j),(39,4,6),1)
roundel(34,(0,92,344),336,25,n=40)
box(40,(0,48,265),(53,50,143),10)
for j in range(11):box(34,(0,37,208+11*j),(54,32,5),2)
for j in range(12):
    z=211+j*22
    roundel(12,(0,92,z),15,29,n=40)
    roundel(35,(0,92,z+10),4,27,n=40)
for s in (-1,1):
    box(33,(s*28,91,21),(14,59,192),6,3)
    box(34,(s*34,88,23),(5,33,148),2)
    box(40,(s*37,85,16),(2,17,85),1)
    for j in range(5):box(35,(s*38,85,-14+j*14),(2,11,7),1,-17)
    for z in (-58,92,183):screw(35*s,106,z)
    box(36,(s*30,89,156),(10,67,30),4,-17)
    box(33,(s*28,91,312),(16,74,245),7,-2)
    box(34,(s*36,91,313),(5,36,209),2,-2)
    for j in range(9):
        box(40,(s*38,91,232+j*20),(3,23,12),1,-26)
        box(35,(s*40,91,232+j*20),(1,17,3),.4,-26)
    box(40,(s*27,91,-169),(3,24,107),1,-3)
    for j in range(6):box(34,(s*29,90,-197+12*j),(4,21,7),1,24)
    box(36,(s*28,90,-125),(4,25,9),1,24)
    for z in (-211,-91):screw(28*s,90,z)
    for j in range(5):box(12,(s*20,117,-81-j*5),(8,6,2),.6)
    box(33,(s*18,132,45),(16,20,99),4)
    roundel(34,(s*29,165,55),12,12,'x',32)
    roundel(36,(s*34,165,55),5,9,'x',32)
    roundel(12,(s*37,165,55),3,7,'x',12)
box(40,(0,132,50),(31,12,119),3)
for z in (22,74):
    bezel(33,165,z,26,7,14)
    bezel(34,165,z-8,25,6,4)
    bezel(35,165,z-10,23,1.1,1.3)
bezel(40,165,49,25,6,43)
for z in (33,39,61,67):bezel(34,165,z,28,3,3)
for z in (459,479,504):roundel(34,(0,92,z),14,32,n=40)
roundel(40,(0,92,511),7,25,n=40)
bezel(35,92,515,15,3,2)
part('nova_slide')
for s in (-1,1):
    box(33,(s*22,100,459),(21,42,115),6,-7)
    box(36,(s*32,101,471),(5,35,13),2,-18)
    box(34,(s*25,121,439),(11,7,93),2,-6)
part('nova_mag')
box(34,(0,-33,139),(42,103,67),6,-6)
for s in (-1,1):
    box(33,(s*20,-32,139),(7,92,59),3,-6)
    for j in range(5):box(35,(s*24,-15-j*11,139+j),(2,5,34),1,-6)
box(36,(0,-77,144),(50,10,69),2,-6)
box(40,(0,-87,145),(54,11,75),3,-6)

# Fitted duty cap. An elliptical head band, a curved visor and a wing pin.
part('patrol_cap')
def cap_profile(m,rows,segments=40):
    points=[(rx*np.sin(a),h+tilt*np.cos(a),z+rz*np.cos(a))
            for h,rx,rz,z,tilt in rows for a in np.arange(segments)*2*np.pi/segments]
    solid(m,(0,0,0),points)
cap_profile(29,[(10,95,122,0,0),(38,105,130,2,3),(70,103,130,5,3),
         (91,81,108,1,0),(103,45,71,0,-2),(105,15,20,0,0)])
cap_profile(30,[(0,95,121,0,0),(32,102,129,0,0)])
cap_profile(31,[(16,101,127,0,0),(22,102,129,0,0)])
cap_profile(32,[(29,103,130,0,0),(32,103,130,0,0)])
cap_profile(30,[(-1,91,65,109,-7),(4,95,68,110,-7),(9,90,66,108,-7)])
cap_profile(29,[(6,94,67,110,-7),(10,91,65,108,-7)])
for side in [-1,1]:
    roundel(32,(side*101,19,15),5,6,'x',16)
    for j in range(3):
        box(32,(side*(14-j*2),47-j*5,135),(23-4*j,3.8,3.4),1,0,side*18)
roundel(32,(0,46,136),5,11,'z',8)
roundel(26,(0,46,139),2,8,'z',8)
box(8,(0,46,141),(7,7,2),1,0,45)
part('duty_radio')
box(29,(0,0,-8),(61,82,28),7)
box(30,(0,0,7),(52,68,16),6)
for j in range(6):box(5,(0,13-j*5,15),(35,2,2),.65)
box(31,(9,24,15),(11,4,2),.9)
box(27,(-7,24,15),(7,4,2),.9)
box(28,(0,-23,15),(27,4,2))
roundel(2,(-15,45,0),15,6,'y',16)
roundel(2,(15,56,0),42,3,'y',16)
roundel(12,(15,42,0),16,6,'y',16)
box(29,(164,2,-10),(81,38,22),4)
box(30,(164,2,3),(77,31,6),3)
for j in range(3):
    for side in [-1,1]:box(32,(164+side*11,11-j*8,7),(25,4,2),.8,0,side*14)
# A loose supply sleeve, with a coloured fabric band, folded seam, release
# tab, dimensional end protectors, serial strip and embossed spine.
part("refill")
tint=len(palette)
palette.append(("ffffff",.28,.44,.6))
box(13,(0,42,0),(214,84,137),8)
box(7,(0,44,0),(210,76,142),6)
box(tint,(-41,43,0),(70,87,146),5)
box(30,(40,84,0),(92,6,112),2)
for side in [-1,1]:
    box(2,(side*95,44,0),(13,88,148),4)
    box(11,(side*96,49,0),(15,7,150),2)
    for idx in range(4):
        box(23,(46,89,side*(46-5*idx)),(46+idx*7,2.5,1.9),.4)
    box(5,(2,43,side*72),(183,8,5),1.6)
    box(11,(-42,43,side*74),(24,30,8),1.7)
for q in [-1,0,1]:
    box(2,(-42+q*12,88,0),(7,4,59),1.4)
box(8,(43,88,0),(69,2,39),1.3)
with (ROOT/'art'/'kit.dat').open('wb') as f:
    f.write(b'KIT1')
    f.write(struct.pack('<I',len(parts)))
    for name,arrays in parts.items():
        vertices=np.concatenate(arrays).astype('<f4')
        f.write(struct.pack('<16sI',name.encode(),len(vertices)))
        for a,b in [(0,3),(3,6),(6,10),(10,12)]: f.write(vertices[:,a:b].tobytes())
        print(name,len(vertices)//3,'faces')

if '--meshes-only' in sys.argv:
    sys.exit()

# Impulses, resonances and diffuse early/late reflections. No sample library.
rng = np.random.default_rng(1729)
rate = 44100
def sound(name,length,events,echo=0):
    t=np.arange(int(length*rate))/rate
    mix=np.zeros(len(t))
    for delay,volume,freq,span,decay in events:
        a=t-delay
        if span:
            filt=butter(2,[freq,freq+span],fs=rate,btype="bandpass",output="sos")
            v=sosfilt(filt,rng.normal(size=len(t)))
            v/=v.std()
        else:v=np.sin(2*np.pi*freq*a-1.75*np.exp(-np.maximum(0,a)*120))
        mix+=volume*v*np.exp(-np.abs(a)/decay)*(a>=0)
    if echo:
        for dx,gain in [(.043,.23),(.079,.19),(.137,.12),(.229,.09),(.311,.047),(.427,.03)]:
            j=int(dx*rate)
            mix[j:]+=mix[:-j].copy()*gain*echo
    mix=np.tanh(mix*1.1)*np.clip((length-t)*32,0,1)
    sf.write(ROOT/'sound'/('kit_'+name+'.ogg'),mix*.88,rate)
sound("sable",1.12,[(0,1.9,1800,13000,.009),(.002,.91,180,2600,.032),(.007,.83,96,0,.061),(.01,.51,48,135,.082),(.031,.21,3080,4080,.014),(.056,.17,185,550,.197)],.94)
sound("kite",.94,[(0,1.8,3600,11500,.007),(.001,1.21,390,3300,.024),(.003,.94,136,0,.038),(.006,.77,67,142,.06),(.03,.17,1520,3680,.012),(.049,.11,185,550,.166)],.86)
sound("blast",2.55,[(0,1.5,480,8700,.026),(.002,1.2,55,124,.29),(.009,.75,47,0,.36),(.028,.84,165,930,.153),(.087,.47,28,40,.55),(.22,.21,435,1500,.48)]+[(rng.uniform(.13,1.27),.12,1720,4300,.012) for _ in range(42)],1.21)
sound("reload",1.15,[(delay,volume,freq,bw,decay) for delay,volume in [(.04,.47),(.137,.3),(.617,.64),(.708,.35),(.924,.47),(.977,.56)] for freq,bw,decay in [(2400,6900,.017),(520,800,.025),(265,0,.033)]])
sound("ping",.56,[(0,.45,2100,6700,.024),(.005,.37,3260,0,.084),(.023,.33,1400,0,.056),(.144,.22,910,1600,.047)])
sound("chip",.5,[(0,.62,500,4200,.023),(.004,.57,307,0,.026),(.024,.37,1900,5800,.017)]+[(rng.uniform(.07,.27),.12,940,4100,.009) for _ in range(12)])
sound("thud",.4,[(0,.57,72,265,.045),(.004,.67,127,0,.047),(.009,.39,400,3100,.034)])


sound("gale",1.41,[(0,1.5,1300,12000,.014),(.002,1.2,70,177,.092),(.007,.87,78,0,.092),(.025,.74,180,1010,.12),(.092,.21,215,860,.27)],1.13)
sound("swift",.84,[(0,1.47,2810,12200,.006),(.001,1.1,780,4700,.018),(.005,.8,215,0,.027),(.016,.52,116,159,.046),(.045,.18,440,650,.13)],.69)
sound("pump",.4,[(d,v,f,b,.027) for d,v in [(.0,.36),(.043,.47),(.166,.64),(.208,.32)] for f,b in [(325,0),(510,1540),(2900,8800)]])
sound("spray",.92,[(0,.77,436,7200,.047),(.01,.49,174,600,.05),(.043,.24,1300,7400,.113)]+[(rng.uniform(.15,.7),.109,1110,4000,.013) for _ in range(42)])
sound("hiss",3.85,[(0,.64,1700,6000,.041),(.018,.34,1130,7900,1.71),(.12,.24,280,1570,.85)])

sound("echo",1.37,[(.048,.7,179,1040,.19),(.061,.34,40,260,.26),(.119,.47,640,4900,.095),(.281,.17,72,650,.29)],.68)
sound("pulse",.91,[(0,.98,1560,8100,.019),(.005,.58,142,0,.085),(.014,.43,81,0,.053),(.021,.39,1730,0,.057),(.032,.23,541,0,.08),(.065,.22,110,820,.12)],.8)
sound("nova",1.29,[(0,1.34,1180,10300,.01),(.004,.85,81,0,.077),(.009,.77,129,650,.04),(.013,.45,1504,0,.069),(.032,.32,750,0,.09),(.058,.18,375,0,.16),(.063,.13,176,1120,.28)],.76)
sound("lock",.53,[(d,.23,p,0,.067) for d,p in [(0,615),(.086,922),(.168,1230)]])
