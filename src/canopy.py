"""Build branch spray textures and hierarchical tree meshes from scan samples.
All source imagery is CC0, see licences in docs. The atlas gives every twig a
real silhouette and an independent leaf pattern while keeping alpha overdraw low.
"""
from mesh import *
from assets import cache
from PIL import Image, ImageDraw, ImageEnhance
import cv2
from scipy.ndimage import distance_transform_edt
OUT=Path('game/world/flora')
OUT.mkdir(exist_ok=True,parents=True)
def scan(name,uv,part=''):
    base=cache/name
    tex=base/(part+'_diff.png') if part else base/'textures'/(name+'_diff_2k.jpg')
    a=base/(part+'_alpha.png') if part else base/'Alpha.png'
    image=Image.open(tex).convert('RGBA')
    image.putalpha(Image.open(a).convert('L'))
    return image.crop(tuple(round(t*image.width/300.) for t in uv))
def spray(rng,leaf,count,span,conifer=False,droop=0,small=1):
    n=768; im=Image.new('RGBA',(n,n));pen=ImageDraw.Draw(im)
    def twig(a,b,wd):
        pen.line([a,b],(102,89,54,255),wd)
    def apply(x,y,angle,size,c):
        # Source blade points up. Angles run clockwise from up.
        l=leaf.resize((max(1,int(size*leaf.width/leaf.height)),int(size)),Image.Resampling.BICUBIC)
        l=ImageEnhance.Brightness(l).enhance(c)
        l=l.rotate(-degrees(angle),Image.Resampling.BICUBIC,expand=True)
        im.alpha_composite(l,(int(x-l.width*.5),int(y-l.height*.5)))
    prev=(n*.5,n*.99)
    for j in range(1,count+1):
        a=j/count
        pt=(n*(.5+.018*sin(a*11)),n*(.98-.81*a))
        twig(prev,pt,max(2,int((1-a)*10)));prev=pt
        for side in [-1,1]:
            ang=side*rng.uniform(.7,1.45)
            length=n*span*(.48+.52*(1-a)**.5)*rng.uniform(.67,1.14)
            end=(pt[0]+sin(ang)*length,pt[1]-cos(ang)*length+droop*length)
            twig(pt,end,int(2+(1-a)*2))
            for l in range(2 if conifer else 6):
                f=(l+1)/(2.22 if conifer else 6.3)
                dx=lin(pt[0],end[0],f);dy=lin(pt[1],end[1],f)
                for i in [-1,1]:
                    beta=ang+i*rng.uniform(.4,1.31)
                    size=rng.uniform(.093,.167)*n*small
                    if conifer:size*=1.42
                    ox=dx+sin(beta)*size*.39
                    oy=dy-cos(beta)*size*.39
                    apply(ox,oy,beta,size,rng.uniform(.65,1.23)*(.79+.21*a))
    apply(n*.5,n*.106,.25,n*.16,.96)
    return im
def grass(rng,stem,flower=None):
    im=Image.new('RGBA',(768,768));pen=ImageDraw.Draw(im)
    for j in range(36):
        a=rng.uniform(-.62,.62);h=rng.uniform(.25,.87)*768
        x=rng.uniform(.26,.74)*768;y=755
        dx=x+sin(a)*.52*h;dy=y-cos(a)*h*.49
        q=stem.resize((int(h*stem.width/stem.height),int(h)))
        q=ImageEnhance.Brightness(q).enhance(rng.uniform(.69,1.32)).rotate(-degrees(a),Image.Resampling.BICUBIC,expand=True)
        im.alpha_composite(q,(round(dx-q.width/2),round(dy-q.height/2)))
    if flower:
        for j in range(8):
            x=rng.randint(74,700);y=rng.randint(90,496)
            pen.line([(x,y),((x+380)*.5,745)],(79,95,25),4)
            k=rng.randint(67,138);q=flower.resize((k,k)).rotate(rng.randint(0,360),Image.Resampling.BICUBIC)
            im.alpha_composite(q,(x-k//2,y-k//2))
    return im
def atlas():
    leaf=scan('shrub_01',(128,0,210,122))
    wide=scan('shrub_01',(59,121,145,242))
    narrow=scan('shrub_04',(35,27,71,100))
    fir=scan('pine_tree_01',(4,5,68,131),'twig')
    stem=scan('shrub_02',(153,91,203,271))
    daisy=scan('flower_gazania',(3,190,105,297))
    fern=scan('jacaranda_tree',(0,3,300,149),'leaves').rotate(90,expand=True)
    atlas=Image.new('RGBA',(2048,2048))
    rng=random.Random(472)
    for i in range(16):
        if i in [14,15]:
            q=grass(rng,stem,daisy if i==15 else None)
        elif i in [8,9]: q=spray(rng,fir,7,.32,True,small=1.3)
        elif i in [10,11]:q=spray(rng,narrow,7,.24,droop=.06,small=1.25)
        elif i in [12,13]:q=spray(rng,wide,8,.37,small=1.55)
        elif i in [6,7]:q=spray(rng,fern,7,.31,True,small=1.4)
        else:q=spray(rng,[leaf,wide,narrow][i%3],6+i%2,.314,small=rng.uniform(1.06,1.32))
        # Inset the cell and extrude opaque edge colours through transparency,
        # to avoid dark seams under anisotropic filtering and mipmapping.
        dst=Image.new('RGBA',(512,512))
        dst.alpha_composite(q.resize((496,496),Image.Resampling.LANCZOS),(8,8))
        a=np.array(dst);idx=distance_transform_edt(a[:,:,3]<74,return_indices=True,return_distances=False)
        a[:,:,:3]=a[idx[0],idx[1],:3]
        atlas.paste(Image.fromarray(a),(i%4*512,i//4*512))
    atlas.save('game/art/botany.png')

def card(m,base,direction,width,side,index,color,center=(0,0,0),tilt=.0,weight=1):
    edge=mul(unit(cross(direction,side)),width*.5)
    if length(edge)<.002:return
    base2=add(base,direction)
    points=[sub(base,edge),add(base,edge),add(base2,mul(edge,.93)),sub(base2,mul(edge,.93))]
    norms=[unit(add(unit(sub(p,center)),(0,.58,0))) for p in points]
    uv=[((index%4+x)/4.,(index//4+y)/4.) for x,y in [(0.,1.),(1.,1.),(1.,0.),(0.,0.)]]
    m.face(points,index,color,uv=uv,ns=norms,kind=4,param=weight)
def tube(m,nodes,r,tex,col,sides=6):
    prev=None;olda=None;v=0
    for j,p in enumerate(nodes):
        axis=unit(sub(nodes[min(j+1,len(nodes)-1)],nodes[max(j-1,0)]))
        a=unit(cross(axis,Z if abs(axis[2])<.9 else X)) if olda is None else unit(sub(olda,mul(axis,dot(olda,axis))))
        olda=a;b=cross(axis,a)
        normals=[add(mul(a,cos(i*tau/sides)),mul(b,sin(i*tau/sides))) for i in range(sides)]
        ring=[add(p,mul(n,r[j])) for n in normals]
        if prev is not None:
            prev_pts,pn=prev;u=v;v+=length(sub(p,nodes[j-1]))*.52
            for k in range(sides):
                k1=(k+1)%sides
                uv=[(k/sides,-u),((k+1)/sides,-u),((k+1)/sides,-v),(k/sides,-v)]
                m.face([prev_pts[k],prev_pts[k1],ring[k1],ring[k]],tex,col,uv=uv,ns=[pn[k],pn[k1],normals[k1],normals[k]])
        prev=(ring,normals)
def broad(m,kind,variant,lod):
    rng=random.Random(3961+kind*157+variant)
    U=rng.uniform
    # Broad plane, fastigiate aspen, ginkgo, weeping willow, cedar, smaller maple.
    H=[10.9,14.,10.,8.,11.6,6.8][kind]
    crown=[3.96,2.23,2.80,4.24,3.21,3.28][kind]
    radius=[.258,.214,.183,.28,.203,.18][kind]
    fork=[.29,.20,.21,.32,.12,.32][kind]
    h0=H*fork
    turns=(U(-.25,.25),U(-.25,.25))
    def trunk(t):return (t*turns[0]+.053*sin(9*t),H*t,t*turns[1]+.042*sin(t*12))
    n=[12,7,4][lod]
    center=(0,(H+h0)*.52,0)
    nodes=[trunk(i/n) for i in range(n+1)];nodes.insert(1,(.01,.37,.01))
    radii=[radius*(1-j/(n+1))**.86 for j in range(n+2)];radii[0]*=1.63;radii[-1]=.014
    tube(m,nodes,radii,19 if kind in [3,4] else 10,'ddd1c1',[10,6,4][lod])
    if lod==0:
        for i in range(5):
            a=tau*i/5;d=(cos(a),0,sin(a))
            tube(m,[(0,.49,0),mul(d,radius),add(mul(d,2.8*radius),(0,-.03,0))],[.14,.12,.018],10,'c6baae',5)
    tiers=[18,27,22,14,42,15][kind]
    palette=['f6edba','b4d390','ffce52','a4bc65','668465','ed8444'][kind]
    # Colour in the cards is a reference autumn hue. Seasonal shift in shader.
    start=U(-3,3)
    for i in range(tiers):
        # Derive a local random stream per bough so tree outlines match across LODs.
        rnd=random.Random((variant+7)*3411+kind*31271+i);R=rnd.uniform
        f=(i+.36)/tiers;ang=start+i*2.39996+R(-.20,.20)
        spread=crown*R(.67,1.08)
        if kind in [2,4]:spread*=1.-f*.88
        elif kind==1:spread*=1.-f**2*.75
        else:spread*=(1.-f**2.35)**.68
        up=H*(1.-fork)*R(.13,.37)*(1.-f**2.)
        if kind==4:up=-spread*R(.07,.26)
        if kind==3:up*=.68
        dir=(cos(ang),0,sin(ang));lat=cross(dir,Y)
        p=trunk(fork+f*(1.-fork)*.94)
        knee=add(p,add(mul(dir,spread*.43),(.0,up*.62,0)))
        q=add(p,add(mul(dir,spread*.92),(0,up,0)))
        c=shade(palette,R(.78,1.07))
        if lod<2:
            r=radius*(1.-f*.84)*(.24 if kind==4 else .48)
            tube(m,[p,knee,q],[r,r*.58,.014],10,'b5a898',5 if lod==0 else 3)
        leaves= [0,2,3,10,8,0][kind]
        if lod==2 and (i%2) and kind==4:continue
        if lod==2:
            for j in [-1,1]:
                corner=add(knee,mul(lat,.11*j))
                axis=add(mul(dir,spread*.73),(.0,(.85 if kind==4 else 1.69)*(1-f*.4),.0))
                if kind in [0,3,5]:axis=add(axis,(0,.46,0))
                card(m,sub(corner,mul(axis,.3)),mul(axis,1.51),[4.75,3.25,3.72,4.44,2.84,3.66][kind],add(mul(lat,j*.52),(.13,1,.28)),leaves+j%2,c,center)
                if kind==3:card(m,q,(.04,-3.24,.01),2.37,dir,10,c,center)
            continue
        count=5 if lod==0 else 2
        if kind==4:count=4 if lod==0 else 2
        for j in range(count):
            t=(j+.64)/count
            b=add(knee,mul(sub(q,knee),t))
            side=1 if (i+j)%2 else -1
            L=R(.72,1.15)*[1.35,1.12,1.03,1.19,.76,1.07][kind]*(1.-.35*f)
            ax=unit(add(add(mul(lat,side*R(.32,.82)),mul(dir,t*.78)),(0,R(.03,.92) if kind!=4 else R(-.15,.13),0)))
            tip=add(b,mul(ax,L*.93))
            if lod==0:
                tube(m,[b,tip],[.027,.007],10,'a09b80',3)
            for k in range(4 if lod==0 else 3):
                angle=k*2.112+ang+j*.45
                skew=(cos(angle),R(-.41,1.),sin(angle))
                a=add(mul(ax,.58),mul(skew,.76))
                corner=add(b,mul(ax,L*(k/5-.07)))
                if kind==3 and k>=2:
                    corner=tip
                    a=add(mul(skew,.178),(0,-R(1.2,2.6),0))
                if kind==4:a=add(mul(a,.84),mul(dir,.33))
                scale=1. if lod==0 else 1.6
                card(m,corner,mul(a,L*scale),L*R(1.02,1.52)*scale,add(mul(lat,R(-1.,1.)),(R(-.71,.71),R(-1.,1.),R(-.71,.71))),leaves+rng.randrange(2),shade(c,R(.78,1.1)),center)
def patch(m,kind):
    rng=random.Random(2560+kind)
    for i in range([20,6,8][kind]):
        t=2.4*i;d=.34*rng.random();x,z=cos(t)*d,sin(t)*d
        direction=unit((x*1.8,.61,z*1.8))
        color=['8eb357','a3b256','dbd492'][kind]
        if kind==0:
            m.pipe((0,.03,0),(x,.48,z),.016,10,.7,4,.007,False)
            card(m,(x,.19,z),mul(direction,.78),.77,(sin(t),rng.random()-.5,-cos(t)),12+i%2,shade(color,rng.uniform(.65,1)),(0,.32,0))
        else:
            card(m,(x,.005,z),mul(direction,rng.uniform(.22,.46)),.47,(sin(t),.04,-cos(t)),13+kind,shade(color,rng.uniform(.67,1)),(0,.1,0))
if __name__=='__main__':
    atlas()
    for kind in range(6):
        for v in range(2):
            for lod in range(3):
                m=Mesh();m.cell=0
                broad(m,kind,v,lod)
                m.dump(OUT/f't{kind}_{v}_{lod}.bin')
    for k in range(3):
        m=Mesh();m.cell=0
        patch(m,k);m.dump(OUT/f'p{k}.bin')
